class_name Zone
extends Node3D
## A self-contained playable space: geometry, light, sky, audio, characters, anomalies and the dream
## rules that apply inside it. Exactly one zone exists at a time; Game builds it and frees it on exit.
## New realms (THE DEEP, COMPRESSION, ...) are new subclasses. No core system has to change.
##
## Static boxes are batched into one MultiMesh per shape (with per-instance colours) and one
## StaticBody3D, so a whole city costs a handful of draw calls.

# ---- dream rules (override in subclasses)
func zone_id() -> String: return ""
func is_nightmare() -> bool: return false
func allows_manifestation() -> bool: return false
## Whether the draw distance (RangeRender) may cut this area short. Vistas say no.
func range_limited() -> bool: return true
func fear_gain() -> float: return 1.0
func fear_floor() -> float: return 0.0
func fear_decay() -> float: return 1.5
## Footstep sound set: concrete | wood | carpet | grass
func floor_surface() -> String: return "concrete"
func walk_speed() -> float: return 2.6
func sprint_speed() -> float: return 4.3
## True while something is chasing you: the player runs faster for as long as it lasts.
func is_chasing() -> bool: return false
## How hard the view shakes when you run here (0: not at all; 1: running for your life). Player._update_camera.
func run_shake() -> float: return 0.0
## How strong a pictured flashlight is here (dark realms keep it weak, so the dark still counts).
func flashlight_scale() -> float: return 1.0
## Seconds between unobserved changes when stable / unstable. Negative = never.
func anomaly_pacing() -> Vector2: return Vector2(-1, -1)
func player_start() -> Transform3D: return Transform3D.IDENTITY

## Water surface height at a point, or -INF if there is no water there.
func water_level_at(_p: Vector3) -> float: return -INF
## Dream gravity (1 = normal).
func gravity_scale_at(_p: Vector3) -> float: return 1.0
func max_fall_at(_p: Vector3) -> float: return 60.0

func build() -> void: pass
func on_player_entered(_from_save: bool) -> void: pass
## Called every frame by Game with DREAD 0..100.
func on_dread(_dread: float, _stage: int, _delta: float) -> void: pass
## Story hook from effects ("closer" etc).
func observer_event(_event: String) -> void: pass


# ---- builder state
var _batches := {}           # shape|roughness -> Array[[Transform3D, Color]]
var custom_surfaces := {}    # surface name -> [Material, render layers]: a zone's own materials for box(..., name)
var on_custom_copy := Callable()   # told of each per-colour copy of one of those that _tinted makes
var _body: StaticBody3D
var _ambient: Array = []     # [player, base_db]


func _enter_tree() -> void:
	if _body == null:
		_body = StaticBody3D.new()
		_body.name = "Collision"
		_body.collision_layer = 1
		add_child(_body)


func _exit_tree() -> void:
	Anomalies.unregister_owner(self)


## Surface argument: a surface name ("tiles_pool", "wood", ... see Shapes.SURFACES) or a roughness float.
static func _surf(surface) -> String:
	if surface is String:
		return surface
	return "plain@%.2f" % float(surface)


## Model hunting (tests/primitive_census): when on, every built shape notes where in the code it was placed.
static var census_on := false
static var census: Array = []      # [file, function, line, kind, size, collide]


static func _note(kind: String, size: Vector3, collide: bool) -> void:
	for f in get_stack():
		if not String(f.source).ends_with("/zone.gd"):
			census.append([String(f.source).get_file(), String(f.function), int(f.line), kind, size, collide])
			return


## Instanced static shape. Call finish_batches() once after building.
func add_shape(kind: String, xf: Transform3D, color: Color, collide := false, surface: Variant = "plain") -> void:
	if census_on:
		_note(kind, xf.basis.get_scale(), collide)
	var key := "%s|%s" % [kind, _surf(surface)]
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append([xf, color])
	if collide:
		var cs := CollisionShape3D.new()
		match kind:
			"sphere":
				var s := SphereShape3D.new()
				s.radius = 0.5
				cs.shape = s
			"cylinder", "cone", "pipe":
				var c := CylinderShape3D.new()
				c.radius = 0.5
				c.height = 1.0
				cs.shape = c
			_:
				var b := BoxShape3D.new()
				b.size = Vector3.ONE
				cs.shape = b
		# Collision shapes must not be scaled non-uniformly, so bake scale into box size where possible.
		if cs.shape is BoxShape3D:
			cs.shape.size = xf.basis.get_scale()
			cs.transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
		elif cs.shape is CylinderShape3D:
			var sc := xf.basis.get_scale()
			cs.shape.radius = 0.5 * maxf(sc.x, sc.z)
			cs.shape.height = sc.y
			cs.transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
		else:
			cs.shape.radius = 0.5 * xf.basis.get_scale().x
			cs.transform = Transform3D(Basis(), xf.origin)
		_body.add_child(cs)


func box(center: Vector3, size: Vector3, color: Color, collide := true, yaw_deg := 0.0, surface: Variant = "plain") -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Basis.from_scale(size)
	add_shape("box", Transform3D(b, center), color, collide, surface)


func shape_at(kind: String, center: Vector3, scale: Vector3, color: Color, collide := false, rot_deg := Vector3.ZERO, surface: Variant = "plain") -> void:
	var b := Basis.from_euler(rot_deg * (PI / 180.0)) * Basis.from_scale(scale)
	add_shape(kind, Transform3D(b, center), color, collide, surface)


# ---- models from tools/creatures (models/props): placed one by one, or batched

var _scatter := {}     # "slot|mesh|tint|shadow" -> [Mesh, Array[[Transform3D, Color]], cast_shadow]


## A prop model at a position (yaw in degrees, uniform scale). Null if the model is missing.
func prop(slot: String, pos: Vector3, yaw_deg := 0.0, s := 1.0, parent: Node3D = null) -> Node3D:
	var n := Props.instance(slot)
	if n == null:
		return null
	n.position = pos
	n.rotation_degrees.y = yaw_deg
	n.scale = Vector3.ONE * s
	(parent if parent else self).add_child(n)
	tune_meshes(n, s)
	return n


## Performance, by size: small things cast no shadow (on LOW, nothing short of a building does), and every
## mesh stops drawing past a distance that grows with its size: a mug at 15 m, a sofa at ~60 m, a house never.
static func tune_meshes(root: Node, s := 1.0) -> void:
	var low := Settings.quality < 1
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var size := m.get_aabb().size.length() * s
		if size < (2.5 if low else 0.8):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if size < 8.0 and m.visibility_range_end == 0.0:
			m.visibility_range_end = clampf(size * (22.0 if low else 32.0), 12.0, 220.0)
			m.visibility_range_end_margin = 2.0


## Many copies of one mesh in a single draw (grass, building modules). False if the model is missing.
func scatter(slot: String, xf: Transform3D, color := Color.WHITE, mesh_name := "", tint := false, shadows := true) -> bool:
	var key := "%s|%s|%s|%s" % [slot, mesh_name, tint, shadows]
	if not _scatter.has(key):
		var m := Props.mesh(slot, mesh_name, tint)
		if m == null:
			return false
		_scatter[key] = [m, [], shadows]
	_scatter[key][1].append([xf, color])
	return true


## A whole model batched with every other copy of it (one MultiMesh per mesh and area, instead of a node each):
## for things placed by the hundred and never touched, like trees. False if the model is missing.
func scatter_prop(slot: String, pos: Vector3, yaw_deg := 0.0, s := 1.0, shadows := true) -> bool:
	var ps := Props.parts(slot)
	if ps.is_empty():
		return false
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)).scaled(Vector3.ONE * s), pos)
	for i in ps.size():
		var key := "%s|#%d|false|%s" % [slot, i, shadows]
		if not _scatter.has(key):
			_scatter[key] = [ps[i][0], [], shadows]
		_scatter[key][1].append([xf * (ps[i][1] as Transform3D), Color.WHITE])
	if FastLook.on() and Impostor.mesh(slot):
		if not _far_trees.has(slot):
			_far_trees[slot] = []
		_far_trees[slot].append([xf, Color.WHITE])
	return true


## A building assembled from the facade kit: window bays on every side (shopfronts on the ground floor
## if `shops`), a cornice, a flat roof. `style` is "brick", "plaster", "modern" or "tower" (curtain wall;
## `lit` mixes in lit office windows). `from_floor` skips the lower floors (for towers that vanish into fog).
## Returns false (nothing built) if the kit is missing.
func facade_building(center: Vector3, w: float, d: float, floors: int, style: String, color: Color,
		shops := false, lit := 0.0, from_floor := 0, rng: RandomNumberGenerator = null) -> bool:
	if not Props.has("facade_kit"):
		return false
	var bay := "bay_" + style
	var ground_h := 4.2 if shops else 3.6
	var total := ground_h + floors * 3.6
	for face in 4:
		var n := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][face] as Vector3
		var length := w if face < 2 else d
		var half_other := (d if face < 2 else w) * 0.5
		var count := maxi(1, roundi(length / 3.0))
		var bw := length / count
		var basis := Basis(Vector3.UP, atan2(n.x, n.z)) * Basis.from_scale(Vector3(bw / 3.0, 1, 1))
		var along := n.cross(Vector3.UP) * -1.0
		for i in count:
			var off: float = -length * 0.5 + bw * (i + 0.5)
			var base: Vector3 = center + n * half_other + along * off
			for f in range(from_floor, floors + 1):
				var y := 0.0 if f == 0 else ground_h + (f - 1) * 3.6
				var module := bay
				if f == 0 and shops:
					module = "shop"
				elif style == "tower" and lit > 0.0 and rng and rng.randf() < lit:
					module = "bay_tower_lit"
				if f == 0 and shops:
					var sb := Basis(Vector3.UP, atan2(n.x, n.z)) * Basis.from_scale(Vector3(bw / 3.0, 1, 1))
					# (the sides' shopfronts sunk 4 mm: at a corner their sills met the front's on one plane)
					scatter("facade_kit", Transform3D(sb, base + Vector3(0, y - (0.004 if face >= 2 else 0.0), 0)), color, "shop", true)
				else:
					scatter("facade_kit", Transform3D(basis, base + Vector3(0, y, 0)), color, module, true)
			if style != "tower":
				# At each corner the front's and the side's cornices fill the same 30 cm square, and the side's end lay
				# on the front's face. So the side's is drawn a touch taller and 4 mm up (their tops, steps and
				# undersides never share a plane), and its end pieces stop 2 cm short of the corner.
				var cb := basis
				var cbase := base + Vector3(0, total, 0)
				if face >= 2:
					var a0 := 0.02 if i == 0 else 0.0
					var a1 := 0.02 if i == count - 1 else 0.0
					cb = Basis(Vector3.UP, atan2(n.x, n.z)) * Basis.from_scale(Vector3((bw - a0 - a1) / 3.0, 1.061 / 1.05, 1))
					cbase += along * ((a0 - a1) * 0.5) + Vector3(0, 0.004, 0)
				scatter("facade_kit", Transform3D(cb, cbase), color, "cornice", true)
	# the solid core (collision, roof), set back behind the modules
	box(center + Vector3(0, total * 0.5, 0), Vector3(w - 0.58, total, d - 0.58), color.darkened(0.3), true, 0.0, "concrete")   # (clear of the shopfronts' 27 cm recesses)
	box(center + Vector3(0, total + 0.6, 0), Vector3(w - 0.1, 0.1, d - 0.1), Color(0.35, 0.35, 0.36), false, 0.0, "concrete")
	return true


const BATCH_CELL := 64.0     # scattered things are split into cells (this size for building modules), so the camera can cull them


## Instances [[Transform3D, Color], ...] grouped by cell.
static func _cells(list: Array, cell := BATCH_CELL) -> Dictionary:
	var out := {}
	for it in list:
		var o: Vector3 = (it[0] as Transform3D).origin
		var k := Vector2i(floori(o.x / cell + 0.5), floori(o.z / cell + 0.5))
		if not out.has(k):
			out[k] = []
		out[k].append(it)
	return out


func _multimesh(mesh: Mesh, list: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_color(i, list[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	return mmi


func _finish_scatter() -> void:
	for key in _scatter:
		var e: Array = _scatter[key]
		var mesh: Mesh = e[0]
		# small things (grass, pebbles) fade out with distance; nobody sees a grass clump 80 m away
		var slot := String(key).get_slice("|", 0)
		var ground := slot.begins_with("grass") or slot in ["wildflowers", "fallen_leaves"]
		var small := ground or (mesh != null and mesh.get_aabb().size.length() < 1.6)
		# Cells: big enough that a street isn't hundreds of draws (each cell is one per mesh), small enough to cull.
		# Trees stay in small cells: a cell is kept or dropped by the distance to its middle, and a stand of trees
		# shouldn't vanish while its near edge is beside you. Building modules go in big ones.
		var tree := slot.begins_with("tree") or slot.begins_with("park_")
		# Grass and such: small cells too, since they have a short draw distance.
		for cell in _cells(e[1], 32.0 if tree else (24.0 if small else BATCH_CELL)).values():
			var mmi := _multimesh(mesh, cell)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[2] and not small else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if tree:
				mmi.visibility_range_end = 150.0 if Settings.quality >= 1 else 80.0     # trees: a stand of them per cell
				mmi.visibility_range_end_margin = 10.0
				if _far_trees.has(slot):
					mmi.visibility_range_end = Impostor.SWAP
					mmi.visibility_range_end_margin = 2.0
			elif not small and Settings.quality < 1:
				mmi.visibility_range_end = 135.0      # LOW: building modules etc. are left out far away (the haze hides it)
				mmi.visibility_range_end_margin = 10.0
			if small:
				mmi.visibility_range_end = 70.0 if Settings.quality >= 1 else 40.0
				mmi.visibility_range_end_margin = 10.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_scatter.clear()
	for slot in _far_trees:                   # LOW: further off, the same stands as flat pictures
		for cell in _cells(_far_trees[slot], 32.0).values():
			var mmi := _multimesh(Impostor.mesh(slot), cell)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_begin = Impostor.SWAP
			mmi.visibility_range_begin_margin = 2.0
			mmi.visibility_range_end = Impostor.FAR
	_far_trees.clear()


const CHUNK := 24.0         # static shapes are batched per 24 m square, so the camera culls what's behind it
							# and a lamp only re-draws the shapes near it (the browser renderer draws once per light)


func finish_batches() -> void:
	_finish_scatter()
	_fit_doors()
	_unfight()
	for key in _batches:
		var parts: PackedStringArray = key.split("|", true, 1)
		var mesh := Shapes.mesh(parts[0])
		var custom: Array = custom_surfaces.get(parts[1], [])
		var mat: Material = custom[0] if not custom.is_empty() else (FastLook.of_box(Shapes.surface(parts[1])) if parts[0] == "box" else FastLook.of(Shapes.surface(parts[1])))
		var chunks := {}
		for it in _batches[key]:
			var xf: Transform3D = it[0]
			var sc := xf.basis.get_scale()
			var k := Vector3i(9999, 0, 9999)      # huge things (ground, long walls) stay together
			if maxf(sc.x, maxf(sc.y, sc.z)) < CHUNK:
				k = Vector3i(floori(xf.origin.x / CHUNK), floori(xf.origin.y / (CHUNK * 2.0)), floori(xf.origin.z / CHUNK))
			if not chunks.has(k):
				chunks[k] = []
			chunks[k].append(it)
		for k in chunks:
			var mmi := _multimesh(mesh, chunks[k])
			mmi.material_override = mat
			if not custom.is_empty():
				mmi.layers = custom[1]
			if parts[0] == "box" and _opaque(parts[1], custom):
				for it in chunks[k]:
					_walls.append(it[0])
	_batches.clear()


## Boxes of this surface can hide what's behind them.
static func _opaque(surface: String, custom: Array) -> bool:
	if surface.begins_with("glass") or surface.begins_with("water"):
		return false
	if custom.is_empty():
		return true
	var m: Material = custom[0]
	if m is ShaderMaterial:
		var code := (m as ShaderMaterial).shader.code
		return not code.contains("ALPHA") and not code.contains("discard")
	return m is BaseMaterial3D and (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED


## Z-fighting: where two built boxes have a face on the same plane, facing the same way and overlapping, but
## look different (a wall's top flush with the floor it's sunk into, a slab laid twice), the screen can't tell
## which is in front and the overlap shimmers in stripes. Step the faces apart: on each such plane the biggest face
## stays, the next is pulled back a centimetre, the next two (enough for the depth buffer at a distance, too little
## to see). A face resting against something (a wall's foot on the floor) is never moved - that would open a slit -
## and it's hidden anyway. Only the drawing moves: what you walk on is built separately.
func _unfight() -> void:
	var items := []          # [key, index, aabb]
	for key in _batches:
		if not String(key).begins_with("box|"):
			continue          # (round things: no flat faces to fight)
		var list: Array = _batches[key]
		for i in list.size():
			var b: Basis = list[i][0].basis
			if _aligned(b):
				items.append([key, i, (list[i][0] as Transform3D) * AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)])
	var planes := {}
	for n in items.size():
		var bb: AABB = items[n][2]
		for axis in 3:
			for side in [-1, 1]:
				var c: float = bb.position[axis] + (bb.size[axis] if side > 0 else 0.0)
				var k := Vector3i(axis, side, roundi(c * 1000.0))
				if not planes.has(k):
					planes[k] = []
				planes[k].append(n)
	var pull := {}           # item -> [[axis, side, centimetres], ...]
	for k in planes:
		var list: Array = planes[k]
		if list.size() < 2:
			continue
		var axis: int = k.x
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		# who overlaps whom on this plane, looking different
		var nbrs := {}
		list.sort_custom(func(a, b): return items[a][2].position[u] < items[b][2].position[u])
		var open := []
		for n in list:
			var A: AABB = items[n][2]
			open = open.filter(func(m): return items[m][2].end[u] > A.position[u] + 0.001)
			for m in open:
				if _look(items[n]) != _look(items[m]) and _overlap(A, items[m][2], u, v) > 0.000004:
					if not nbrs.has(n):
						nbrs[n] = []
					if not nbrs.has(m):
						nbrs[m] = []
					nbrs[n].append(m)
					nbrs[m].append(n)
			open.append(n)
		if nbrs.is_empty():
			continue
		# resting faces stay put; then the rest, biggest first, each a step behind any it overlaps
		var opposite: Array = planes.get(Vector3i(axis, -k.y, k.z), [])
		var order: Array = nbrs.keys()
		var fixed := {}
		for n in order:
			# resting = mostly pressed against something (a wall's foot), not just something standing on it
			var touching := 0.0
			for m in opposite:
				if m != n:
					touching += _overlap(items[n][2], items[m][2], u, v)
			if touching > 0.5 * _area(items[n][2], u, v):
				fixed[n] = true
		order.sort_custom(func(a, b):
			if fixed.has(a) != fixed.has(b):
				return fixed.has(a)
			return _area(items[a][2], u, v) > _area(items[b][2], u, v))
		var level := {}
		for n in order:
			var lv := 0
			if not fixed.has(n):
				for m in nbrs[n]:
					if level.has(m):
						lv = maxi(lv, level[m] + 1)
			level[n] = lv
			if lv > 0:
				if not pull.has(n):
					pull[n] = []
				pull[n].append([axis, k.y, mini(lv, 3)])
	for n in pull:
		var key = items[n][0]
		var i: int = items[n][1]
		var xf: Transform3D = _batches[key][i][0]
		for f in pull[n]:
			var axis: int = f[0]
			var side: int = f[1]
			for j in 3:
				var col: Vector3 = xf.basis[j]
				if absf(col.normalized()[axis]) > 0.99:
					var size := col.length()
					var back := minf(0.01 * f[2], size * 0.25)
					if back > 0.0005:
						xf.basis[j] = col * ((size - back) / size)
						var shift := Vector3.ZERO
						shift[axis] = -0.5 * back * side
						xf.origin += shift
					break
		_batches[key][i][0] = xf


static func _overlap(A: AABB, B: AABB, u: int, v: int) -> float:
	var ou := minf(A.end[u], B.end[u]) - maxf(A.position[u], B.position[u])
	var ov := minf(A.end[v], B.end[v]) - maxf(A.position[v], B.position[v])
	return ou * ov if ou > 0.002 and ov > 0.002 else 0.0


static func _area(A: AABB, u: int, v: int) -> float:
	return A.size[u] * A.size[v]


func _look(item: Array) -> String:
	var it: Array = _batches[item[0]][item[1]]
	return "%s|%s" % [item[0], (it[1] as Color).to_html()]


static func _aligned(b: Basis) -> bool:
	for v in [b.x, b.y, b.z]:
		var a: Vector3 = v.normalized().abs()
		if maxf(a.x, maxf(a.y, a.z)) < 0.9999:
			return false
	return true


## Far-off small things aren't drawn. The engine draws everything in front of the camera, walls or no walls, so
## a loose part or a figure two rooms away still costs a draw: give each one a draw distance by its size, as
## props already have. Anything that glows (lamps, signs, beacons) keeps being drawn, and so do creatures.
func cull_far() -> void:
	var low := Settings.quality < 1
	if not low:
		# HIGH: the sun's shadow in two bands, not four (each band draws every shadow-caster in it again)
		for l in find_children("*", "DirectionalLight3D", true, false):
			var sun := l as DirectionalLight3D
			if sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS:
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				sun.directional_shadow_max_distance = minf(sun.directional_shadow_max_distance, 90.0)
	for n in find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.visibility_range_end > 0.0 or g is MultiMeshInstance3D or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if _owned_by_creature(g):
			continue
		var size := 0.0
		if g is Label3D:
			var lb := g as Label3D
			if not lb.shaded:
				continue          # glowing text: read from afar
			# painted text goes when it's too small to read anyway: by the height of its letters
			var letters := lb.font_size * lb.pixel_size * lb.global_transform.basis.get_scale().y
			lb.visibility_range_end = clampf(letters * (220.0 if low else 300.0), 20.0, 140.0)
			lb.visibility_range_end_margin = 2.0
			continue
		elif g is MeshInstance3D:
			var mi := g as MeshInstance3D
			if mi.mesh == null or _glows(mi):
				continue
			size = (mi.get_aabb().size * mi.global_transform.basis.get_scale().abs()).length()
			var fig := _figure_of(mi)
			if fig != null:
				size = 2.2 * fig.scale.y          # a figure goes all at once, not a finger at a time
		else:
			continue
		if size <= 0.0 or size >= 6.0:
			continue
		g.visibility_range_end = clampf(size * (26.0 if low else 40.0), 16.0, 140.0)
		g.visibility_range_end_margin = 2.0


static func _glows(mi: MeshInstance3D) -> bool:
	var mats := [mi.material_override]
	for i in mi.mesh.get_surface_count():
		mats.append(mi.get_surface_override_material(i))
		mats.append(mi.mesh.surface_get_material(i))
	for m in mats:
		if m is ShaderMaterial:
			return true          # (can't tell: leave it)
		if m is BaseMaterial3D and ((m as BaseMaterial3D).emission_enabled or (m as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED):
			return true
	return false


func _figure_of(n: Node) -> Node3D:
	var c := n.get_parent()
	while c != null and c != self:
		if c is Mannequin or c is Human:
			return c
		c = c.get_parent()
	return null


## Things with a will of their own (the Observer, the leviathan...) are seen from wherever they choose to be.
## Figures that only stand there (mannequins, the people on plinths) are just furniture here.
func _owned_by_creature(n: Node) -> bool:
	var c := n.get_parent()
	while c != null and c != self:
		if c.get_script() != null and not (c is Mannequin or c is Human):
			return true
		c = c.get_parent()
	return false


## LOW graphics quality: no shadows from lamps, a smaller shadow budget, lights skipped sooner.
func cheapen() -> void:
	if Settings.quality >= 1:
		return
	var sunny := false
	for l in find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D:
			l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			l.directional_shadow_max_distance = minf(l.directional_shadow_max_distance, 40.0)
			sunny = sunny or l.shadow_enabled
		else:
			l.shadow_enabled = false
			if l.distance_fade_enabled:
				l.distance_fade_begin = minf(l.distance_fade_begin, 30.0)
	if sunny:
		# The sun's shadow draws whatever casts one a second time: 40% of the city's draw calls. Walls, roofs, houses
		# and trees still do (without a roof's shadow the moon shines indoors); furniture and the like don't.
		for n in find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and mi.mesh and mi.get_aabb().size.length() * mi.global_basis.get_scale().x < 7.0:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for e in _envs:
		e.glow_enabled = false
		e.ssao_enabled = false
		e.adjustment_enabled = false
		if e.sky:
			# a moving sky re-lights the scene every frame: do it in small steps, at low resolution
			e.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
			e.sky.radiance_size = Sky.RADIANCE_SIZE_32
			if e.sky.sky_material is ShaderMaterial:
				(e.sky.sky_material as ShaderMaterial).set_shader_parameter("octaves", 3)
	# trees and figures far away: not drawn (there are hundreds of trees, and figures are many parts each)
	for n in find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi.visibility_range_end > 0.0:
			continue
		var far := 0.0
		var a: Node = gi
		while a != null and a != self:
			if a is Mannequin:
				far = 40.0
				break
			if String(a.name).to_lower().begins_with("tree"):
				far = 70.0
				break
			a = a.get_parent()
		if far > 0.0:
			gi.visibility_range_end = far
			gi.visibility_range_end_margin = 6.0


var static_batch: StaticBatch
var lamp_bake: LampBake
var room_map: RoomMap
var occlusion: Occlusion
var _far_trees := {}         # tree -> where they stand, for Impostor
var _walls: Array = []       # where the built boxes are, for Occlusion and RoomMap


## How neglected this place looks: dirt, dust, scuffs, dull patches in the floor (1: nobody's cleaned for years).
func age() -> float: return 1.0
## Skirting boards along the foot of papered and plastered walls, where they weren't built: their colour, and in alpha how tall
## they are in metres (0: none here). Drawn on by look.gdshaderinc: a line of shade and a rounded top, no real thickness.
func skirting() -> Color: return Color(0, 0, 0, 0)
## Does dust hang in the air here? (Not out of doors, or under water.)
func has_dust() -> bool: return true


## The finished area gets its surfaces' look: the shared materials (FastLook) on everything built from plain ones, and the
## plan of the room they read (RoomMap).
func dress() -> void:
	# the air shows the lamps in it: as much as the area's own fog is thick
	var haze := 0.0
	for e in _envs:
		if e.fog_enabled and e.fog_mode == Environment.FOG_MODE_EXPONENTIAL:
			haze = maxf(haze, clampf(e.fog_density, 0.004, 0.03))
	var sk := skirting()
	FastLook.set_params({"age": age(), "haze": haze, "skirting": Vector4(sk.srgb_to_linear().r, sk.srgb_to_linear().g, sk.srgb_to_linear().b, sk.a)})
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin != null or (static_batch and static_batch.has(mi)):
			continue
		var box := mi.mesh is BoxMesh
		if mi.material_override:
			var m := FastLook.of_box(mi.material_override) if box else FastLook.of(mi.material_override)
			if m != mi.material_override:
				mi.material_override = m
		else:
			for i in mi.get_surface_override_material_count():
				var o := mi.get_surface_override_material(i)
				if o and FastLook.of(o) != o:
					mi.set_surface_override_material(i, FastLook.of(o))
	if has_dust() and Game.player:
		add_child(Dust.new())
	if Settings.tier() >= Settings.HIGH and Settings.modern():
		var ls := LampShadows.new()
		ls.name = "LampShadows"
		add_child(ls)
		ls.start(self)
	room_map = RoomMap.new()
	room_map.name = "RoomMap"
	add_child(room_map)
	room_map.start(self, _walls)


## LOW graphics quality, the rest of it: identical still things drawn together (StaticBatch), and the lamps that never
## change painted into a map (LampBake), which everything in a fast material reads.
func lighten() -> void:
	if FastLook.on():
		static_batch = StaticBatch.new()
		static_batch.name = "StaticBatch"
		add_child(static_batch)
		static_batch.start(self)
	dress()
	if FastLook.baked():
		for g in find_children("*", "GeometryInstance3D", true, false):
			FastLook.sort_layer(g)
		lamp_bake = LampBake.new()
		lamp_bake.name = "LampBake"
		lamp_bake.room = room_map
		add_child(lamp_bake)
		lamp_bake.start(self)
	if FastLook.on():
		occlusion = Occlusion.new()
		occlusion.name = "Occlusion"
		add_child(occlusion)
		occlusion.start(self, _walls)
	_walls = []


## An individual mesh (for things that change at runtime).
func part(kind: String, pos: Vector3, scale: Vector3, color: Color, parent: Node3D = null, rot_deg := Vector3.ZERO,
		emission := 0.0, surface: Variant = 0.85) -> MeshInstance3D:
	if census_on:
		_note(kind, scale, false)
	var mi := MeshInstance3D.new()
	mi.mesh = Shapes.mesh(kind)
	if emission > 0.0 or not surface is String:
		mi.material_override = Shapes.material(color, 0.85 if surface is String else float(surface), emission)
	else:
		mi.material_override = Shapes.surface(surface, color)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scale
	(parent if parent else self).add_child(mi)
	return mi


## A model in place of built shapes: `slot` at pos/yaw (scale s); with a `solid` size, an invisible box of that
## size (centred `solid_at` above pos) keeps it solid. False if the model is missing: the caller builds shapes.
func furnish(slot: String, pos: Vector3, yaw_deg := 0.0, solid := Vector3.ZERO, solid_at := Vector3.ZERO, s := 1.0) -> bool:
	if prop(slot, pos, yaw_deg, s) == null:
		return false
	if solid != Vector3.ZERO:
		var b := StaticBody3D.new()
		b.collision_layer = 1
		b.position = pos + solid_at
		b.rotation_degrees.y = yaw_deg
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = solid
		cs.shape = bs
		b.add_child(cs)
		add_child(b)
	return true


## A movable solid box (own body) - for walls that come and go.
func solid_box(pos: Vector3, size: Vector3, color: Color, parent: Node3D = null, surface := "plain") -> StaticBody3D:
	if census_on:
		_note("box", size, true)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = Shapes.mesh("box")
	mi.scale = size
	var custom: Array = custom_surfaces.get(surface, [])
	if custom.is_empty():
		mi.material_override = Shapes.surface(surface, color)
	else:
		mi.material_override = _tinted(custom[0], color)
		mi.layers = custom[1]
	body.add_child(mi)
	(parent if parent else self).add_child(body)
	return body


var _tints := {}


## A zone's own material (custom_surfaces) for a single box: one that takes its colour from vertex colours
## (as batches give it) gets a copy with the colour fixed instead.
func _tinted(mat: Material, color: Color) -> Material:
	if not (mat is ShaderMaterial and (mat as ShaderMaterial).get_shader_parameter("vertex_tint")):
		return mat
	var key := "%d|%s" % [mat.get_instance_id(), color.to_html()]
	if not _tints.has(key):
		var m := mat.duplicate() as ShaderMaterial
		var r = m.get_shader_parameter("ref_tint")
		var ref: Vector3 = r if r is Vector3 else Vector3.ONE
		m.set_shader_parameter("vertex_tint", false)
		m.set_shader_parameter("tint_ratio", Vector3(color.r / maxf(ref.x, 0.01), color.g / maxf(ref.y, 0.01), color.b / maxf(ref.z, 0.01)))
		_tints[key] = m
		if on_custom_copy.is_valid():
			on_custom_copy.call(m)
	return _tints[key]


## A proper door: frame, slab with raised panels, lever handle and kick plate.
## The door faces +Z of its yaw (handle side = +X). Returns the door's root; the moving part is its "Leaf"
## child, hinged at the -X edge of the frame (see open_door).
func door(pos: Vector3, yaw_deg: float, color: Color, width := 0.92, height := 2.05, surface := "wood") -> Node3D:
	var d := group(pos, yaw_deg)
	if _door_model(d, color, width, height):
		return d
	var frame := color.darkened(0.25)
	part("box", Vector3(-width * 0.5 - 0.04, height * 0.5, 0), Vector3(0.08, height + 0.04, 0.14), frame, d, Vector3.ZERO, 0.0, surface)
	part("box", Vector3(width * 0.5 + 0.04, height * 0.5, 0), Vector3(0.08, height + 0.04, 0.14), frame, d, Vector3.ZERO, 0.0, surface)
	part("box", Vector3(0, height + 0.04, 0), Vector3(width + 0.16, 0.08, 0.14), frame, d, Vector3.ZERO, 0.0, surface)
	var leaf := Node3D.new()
	leaf.name = "Leaf"
	leaf.position = Vector3(-width * 0.5, 0, 0)
	d.add_child(leaf)
	var c := width * 0.5    # the leaf's own x runs from the hinge (0) to the latch (width)
	part("box", Vector3(c, height * 0.5, 0), Vector3(width, height, 0.045), color, leaf, Vector3.ZERO, 0.0, surface)
	for row in 2:
		var ph := height * (0.38 if row == 1 else 0.3)
		var py := height * (0.7 if row == 1 else 0.27)
		for col in 2:
			var px := c + (col - 0.5) * width * 0.44
			part("box", Vector3(px, py, 0.026), Vector3(width * 0.34, ph, 0.012), color.lightened(0.04), leaf, Vector3.ZERO, 0.0, surface)
			part("box", Vector3(px, py, -0.026), Vector3(width * 0.34, ph, 0.012), color.lightened(0.04), leaf, Vector3.ZERO, 0.0, surface)
	var brass := Color(0.75, 0.62, 0.35)
	for side in [1.0, -1.0]:
		part("cylinder", Vector3(c + width * 0.38, 1.0, 0.045 * side), Vector3(0.05, 0.03, 0.05), brass, leaf, Vector3(90, 0, 0), 0.0, "metal")
		part("box", Vector3(c + width * 0.38 - 0.05, 1.0, 0.07 * side), Vector3(0.12, 0.022, 0.022), brass, leaf, Vector3.ZERO, 0.0, "metal")
		part("box", Vector3(c, 0.12, 0.027 * side), Vector3(width * 0.9, 0.2, 0.006), brass.darkened(0.3), leaf, Vector3.ZERO, 0.0, "metal")
	return d


var _fitted_doors: Array = []      # [group, frame mesh, width] of each modelled door, fitted to its wall once it's built


## Each door's frame is 20 cm deep, architraves and all; walls are 12 to 30. A frame in a thinner wall stands
## proud of it, but in a 20 cm wall its architraves lay flat on the wall's faces and shimmered there, and in a
## thicker one they sank out of sight. So each frame finds the wall beside its opening (a box) and is stretched
## to stand a centimetre proud of both its faces, centred on it.
func _fit_doors() -> void:
	for entry in _fitted_doors:
		var d: Node3D = entry[0]
		var fm: MeshInstance3D = entry[1]
		var w: float = entry[2]
		if not is_instance_valid(d) or d.get_parent() != self:
			continue
		var b := d.transform.basis.orthonormalized()
		var n := b.z
		var axis := 0 if absf(n.x) > 0.99 else (2 if absf(n.z) > 0.99 else -1)
		if axis < 0:
			continue                       # (a door at an angle: left as it is)
		var wall := AABB()
		var found := false
		for side in [1.0, -1.0]:
			for off in [0.06, 0.15, 0.3]:
				var p: Vector3 = d.position + b.x * side * (w * 0.5 + off) + Vector3(0, 1.0, 0)
				for key in _batches:
					if not String(key).begins_with("box|"):
						continue
					for it in _batches[key]:
						var xf: Transform3D = it[0]
						if not _aligned(xf.basis):
							continue
						var bb: AABB = xf * AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
						if bb.grow(0.002).has_point(p) and bb.size[axis] > 0.05 and bb.size[axis] < 0.6:
							wall = bb
							found = true
							break
					if found:
						break
				if found:
					break
			if found:
				break
		if not found:
			continue
		var t := wall.size[axis]
		var mid := wall.get_center()[axis] - d.position[axis]
		fm.scale.z = (t + 0.02) / 0.2
		fm.position.z = mid * signf(n[axis])


static var _door_scene: PackedScene
static var _door_checked := false


## The door from tools/creatures/items.py: its frame, and its leaf hung on a "Leaf" pivot at the hinge
## (so open_door works the same). Painted the door's colour; the frame a shade darker.
func _door_model(d: Node3D, color: Color, width: float, height: float) -> bool:
	if not _door_checked:
		_door_checked = true
		var path := Models.find("props/door_panel")
		_door_scene = load(path) as PackedScene if path != "" else null
	if _door_scene == null:
		return false
	var src := _door_scene.instantiate()
	var frame_mesh: Mesh = null
	var leaf_mesh: Mesh = null
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Frame"):
			frame_mesh = mi.mesh
		elif String(mi.name).begins_with("Leaf"):
			leaf_mesh = mi.mesh
	src.free()
	if frame_mesh == null or leaf_mesh == null:
		return false
	var sc := Vector3(width / 0.92, height / 2.05, 1.0)
	var paint := FastLook.of(Shapes.material(color, 0.45))
	var frame_paint := FastLook.of(Shapes.material(color.darkened(0.25), 0.5))
	var fm := MeshInstance3D.new()
	fm.mesh = frame_mesh
	fm.scale = sc
	d.add_child(fm)
	_fitted_doors.append([d, fm, width])
	var leaf := Node3D.new()
	leaf.name = "Leaf"
	leaf.position = Vector3(-width * 0.5, 0, 0)
	d.add_child(leaf)
	var lm := MeshInstance3D.new()
	lm.mesh = leaf_mesh
	lm.scale = sc
	leaf.add_child(lm)
	for pair in [[fm, frame_paint], [lm, paint]]:
		var m: MeshInstance3D = pair[0]
		for k in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(k)
			if mat and String(mat.resource_name).contains("paint"):
				m.set_surface_override_material(k, pair[1])
	return true


## Swing a door() open on its hinge. Positive degrees swing it away from the side it faces (its -Z).
func open_door(d: Node3D, degrees := 95.0, seconds := 1.4) -> void:
	var leaf := d.get_node_or_null("Leaf") as Node3D
	if leaf == null:
		return
	create_tween().tween_property(leaf, "rotation_degrees:y", degrees, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func group(pos: Vector3, yaw_deg := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw_deg
	add_child(n)
	return n


func omni(pos: Vector3, color: Color, energy: float, rng: float, shadows := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = lamp_colour(color, pos)
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadows and Settings.quality >= 1
	_fade_with_distance(l, rng)
	add_child(l)
	return l


## No two tubes in an old building match: one's gone a little green, its neighbour's a newer, pinker one. (The same
## lamp always comes out the same. Coloured lights are left as they are.)
static func lamp_colour(c: Color, pos: Vector3) -> Color:
	if c.s > 0.55:
		return c
	var h := fposmod(sin(pos.x * 12.9898 + pos.y * 4.137 + pos.z * 78.233) * 43758.5453, 1.0)
	var k := fposmod(h * 7.31, 1.0) * 0.8 + 0.2
	var shift := Color(0.93, 1.0, 0.92) if h < 0.4 else (Color(1.0, 0.94, 0.95) if h < 0.65 else (Color(0.95, 0.97, 1.0) if h < 0.8 else Color.WHITE))
	return Color(c.r * lerpf(1.0, shift.r, k), c.g * lerpf(1.0, shift.g, k), c.b * lerpf(1.0, shift.b, k), c.a)


## Lights far from the camera are skipped entirely (performance); shadows stop even sooner.
static func _fade_with_distance(l: Light3D, rng: float) -> void:
	l.distance_fade_enabled = true
	l.distance_fade_begin = maxf(40.0, rng * 3.0)
	l.distance_fade_length = 12.0
	l.distance_fade_shadow = 22.0


func spot(pos: Vector3, look_at_pos: Vector3, color: Color, energy: float, rng: float, angle: float, shadows := true) -> SpotLight3D:
	var l := SpotLight3D.new()
	add_child(l)
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.spot_range = rng
	l.spot_angle = angle
	l.shadow_enabled = shadows
	_fade_with_distance(l, rng)
	l.look_at_from_position(pos, look_at_pos, Vector3.UP if absf((look_at_pos - pos).normalized().y) < 0.99 else Vector3.FORWARD)
	return l


func label(pos: Vector3, yaw_deg: float, text: String, size: float, color := Color.WHITE, emissive := true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.rotation_degrees.y = yaw_deg
	l.pixel_size = size / 64.0
	l.font_size = 64
	l.modulate = color
	l.outline_size = 0
	l.shaded = not emissive
	l.double_sided = false
	add_child(l)
	return l


func interactable(pos: Vector3, size: Vector3, prompt: Callable, action: Callable, can := Callable()) -> Interactable:
	var a := Interactable.create(size, prompt, action, can)
	a.position = pos
	add_child(a)
	return a


## An invisible volume that runs `fn` when the player walks into it (once, unless once = false).
## For scares, sounds and story beats placed in the world.
func trigger(center: Vector3, size: Vector3, fn: Callable, once := true) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 2          # the player
	a.monitorable = false
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	a.add_child(cs)
	a.position = center
	add_child(a)
	a.body_entered.connect(func(body):
		if body is Player and not Game.in_sequence:
			fn.call()
			if once:
				a.queue_free())
	return a


## A scare: a sting of sound and a jolt of fear (a stinger name from Sfx, e.g. "screech", "braam", "hit").
func scare(sound: String, fear := 8.0, volume_db := 0.0, jolt := Vector3.ZERO) -> void:
	Sfx.stinger(sound, volume_db)
	if Game.player:
		Game.player.dread.add_fear(fear, "scare")
		if jolt != Vector3.ZERO:
			Game.player.jolt(jolt)


## A level painted as text: rows of characters, '#' = solid, anything else = open floor with the
## ceiling height given for that character. `origin` is the outer corner of cell (0, 0). Walls are
## only built where they touch open space, merged into runs; floors and ceilings are merged too.
func build_grid(rows: Array, origin: Vector3, cell: float, ceilings: Dictionary, wall_h: float,
		wall_col: Color, floor_col: Color, ceil_col: Color, wall_surf := "concrete", floor_surf := "concrete") -> void:
	var h := rows.size()
	var at := func(c: int, r: int) -> String:
		if r < 0 or r >= h or c < 0 or c >= (rows[r] as String).length():
			return "#"
		return (rows[r] as String)[c]
	for r in h:
		var row: String = rows[r]
		var c := 0
		while c < row.length():
			var ch: String = row[c]
			var c1 := c
			while c1 + 1 < row.length() and row[c1 + 1] == ch:
				c1 += 1
			var x0 := origin.x + c * cell
			var x1 := origin.x + (c1 + 1) * cell
			var zc := origin.z + (r + 0.5) * cell
			if ch == "#":
				# only the wall cells that face open space
				var k := c
				while k <= c1:
					var touches := false
					for dr in [-1, 0, 1]:
						for dc in [-1, 0, 1]:
							if at.call(k + dc, r + dr) != "#":
								touches = true
					if touches:
						var k1 := k
						while k1 + 1 <= c1:
							var t2 := false
							for dr in [-1, 0, 1]:
								for dc in [-1, 0, 1]:
									if at.call(k1 + 1 + dc, r + dr) != "#":
										t2 = true
							if not t2:
								break
							k1 += 1
						box(Vector3(origin.x + (k + k1 + 1) * 0.5 * cell, origin.y + wall_h * 0.5, zc), Vector3((k1 - k + 1) * cell, wall_h, cell), wall_col, true, 0.0, wall_surf)
						k = k1 + 1
					else:
						k += 1
			else:
				var ceil_h: float = ceilings.get(ch, wall_h)
				box(Vector3((x0 + x1) * 0.5, origin.y - 0.1, zc), Vector3(x1 - x0, 0.2, cell), floor_col, true, 0.0, floor_surf)
				box(Vector3((x0 + x1) * 0.5, origin.y + (ceil_h + wall_h) * 0.5 + 0.1, zc), Vector3(x1 - x0, wall_h - ceil_h + 0.2, cell), ceil_col, true, 0.0, wall_surf)
			c = c1 + 1


## Slowly drifting particles in the water around the camera ("marine snow").
func marine_snow(amount := 600, color := Color(0.7, 0.85, 0.9, 0.5)) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(14, 8, 14)
	p.direction = Vector3(0.2, -1, 0.1)
	p.spread = 30.0
	p.initial_velocity_min = 0.03
	p.initial_velocity_max = 0.12
	p.gravity = Vector3(0, -0.01, 0)
	p.scale_amount_min = 0.015
	p.scale_amount_max = 0.04
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.albedo_texture = _soft_dot()
	m.disable_receive_shadows = true
	q.material = m
	p.mesh = q
	p.local_coords = false
	add_child(p)
	return p


static var _dot: GradientTexture2D

static func _soft_dot() -> Texture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 32
		_dot.height = 32
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_dot.gradient = g
	return _dot


## A door here into a wing of rooms to search (scripts/world/search_wing.gd), built far off at `wing_at`.
## door_yaw: the door's -Z points into the room you're standing in. Returns the wing.
func search_wing(door_pos: Vector3, door_yaw: float, style: Dictionary, item: Dictionary, wing_at := Vector3(600, 120, 0)) -> SearchWing:
	var w := SearchWing.new()
	w.name = "SearchWing"
	add_child(w)
	var rot := Basis(Vector3.UP, deg_to_rad(door_yaw))
	var back := Transform3D(rot, door_pos + rot * Vector3(0, 0.05, -0.8))
	w.build(self, wing_at, style, item, back, Game.maze_seed + hash(zone_id()))
	door(door_pos, door_yaw, style.get("door", Color(0.5, 0.5, 0.5)))
	var across := absf(sin(deg_to_rad(door_yaw))) > 0.5
	interactable(door_pos + rot * Vector3(0, 1.0, -0.15), Vector3(0.3, 2.0, 1.0) if across else Vector3(1.0, 2.0, 0.3),
		func(): return "Open the door: " + String(style.get("name", "STORES")).capitalize(),
		func(): SearchWing.go(w.entry_xf()))
	label(door_pos + rot * Vector3(0, 2.3, -0.08), door_yaw + 180.0, String(style.get("name", "STORES")), 0.07, Color(0.12, 0.12, 0.12), false)
	return w


## Open-world progression: what the old puzzles made you hunt for (keys, handles, fuses) is simply in hand,
## so a door is a door and a lever is a lever. Set as the zone is entered.
func give(flags: Array) -> void:
	for f in flags:
		Game.set_flag(f)


## Collision with nothing drawn, turned `yaw_deg` about Y (a model's seat, a rail, a slab of rock).
func solid(center: Vector3, size: Vector3, yaw_deg := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), center)
	_body.add_child(cs)


func blocker(center: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = center
	_body.add_child(cs)


func ambient(sound: String, pos: Vector3, positional: bool, volume_db: float, max_distance := 30.0) -> Node:
	var p: Node = Sfx.make_loop(sound, positional, volume_db, max_distance)
	if p is Node3D:
		p.position = pos
	add_child(p)
	return p


## Water you look down on: a pool, a flooded room. On LOW the plain sort, which doesn't look at the screen behind it.
func water_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/world/water.gdshader" if Settings.quality >= 1 else "res://scripts/world/water_lite.gdshader")
	return _wet(m)


static func _wet(m: ShaderMaterial) -> ShaderMaterial:
	m.set_shader_parameter("ripple_tex", load("res://assets/surface/ripple.png"))
	FastLook.wants_lamps(m)              # (the plan of the room and the lamp map, for what shows in it)
	return m


var _level_water: Mirror


## A level surface that shows what's above it (Mirror; its material reads wet.gdshaderinc).
func reflects(mi: MeshInstance3D) -> void:
	if _level_water == null:
		_level_water = Mirror.new()
		_level_water.name = "Mirror"
		add_child(_level_water)
	_level_water.add(mi)


## A puddle: `size` is the patch its outline fits in. Nothing trips on it. `drip`: seconds between drops into it (0: none).
func puddle(pos: Vector3, size: Vector2, drip := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mi.mesh = plane
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/render/puddle.gdshader")
	m.set_shader_parameter("wear_tex", load("res://assets/surface/wear.png"))
	m.set_shader_parameter("half_size", size * 0.5)
	m.set_shader_parameter("drip", drip)
	mi.material_override = _wet(m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0, 0.004, 0)
	mi.visibility_range_end = 45.0
	add_child(mi)
	reflects(mi)
	return mi


## Turn a thin box into the face of an old television (crt.gdshader). `snow`: static, or an empty channel.
func crt(face: MeshInstance3D, power := 1.0, snow := 1.0, tone := Color(0.72, 0.8, 1.0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/render/crt.gdshader")
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("snow", snow)
	m.set_shader_parameter("tone", tone)
	m.set_shader_parameter("calm", 1.0 if Settings.epilepsy_safe else 0.0)
	face.material_override = m
	return m


func environment(env: Environment) -> void:
	var we := WorldEnvironment.new()
	we.environment = env
	if Settings.modern():
		we.compositor = Compositor.new()         # (motion blur, from HIGH up: apply_tier)
		_lenses.append(we.compositor)
	add_child(we)


const EXPOSURE := 1.8      # what AgX needs to put a lit room at the brightness the areas were built for


## Common environment settings, respecting the quality setting.
func make_env(ambient_color: Color, ambient_energy: float) -> Environment:
	var e := Environment.new()
	# One way of turning light into picture everywhere: AgX, which lets bright things go pale the way film does, instead
	# of clipping to flat white or neon. (Two scenes made of pure light, DESTINATION and the fall, keep their own.)
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = EXPOSURE
	e.tonemap_agx_white = 8.0        # (lamps are drawn at 3 to 8 here, not the 16 the default expects: this is where white is)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient_color
	e.ambient_light_energy = ambient_energy
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.05
	# (small and soft: it's for where things touch. The shade of whole corners is the room map's, on every setting)
	e.ssao_enabled = true
	e.ssao_radius = 0.6
	e.ssao_intensity = 1.6
	e.ssao_power = 1.4
	if _envs.is_empty():
		Settings.changed.connect(apply_tier)
		apply_tier.call_deferred()       # after the zone has finished configuring its environments
	_envs.append(e)
	return e


var _lenses: Array[Compositor] = []
var _blur: CompositorEffect             # (one for each area, gone with it: it holds things on the graphics chip that mustn't outlive the renderer)
var _envs: Array[Environment] = []
const _TIER_PROPS := ["glow_intensity", "glow_bloom", "glow_hdr_threshold", "sdfgi_enabled", "ssil_enabled", "ssr_enabled", "ssao_enabled", "ssao_intensity", "ssao_radius",
	"volumetric_fog_enabled", "volumetric_fog_density", "volumetric_fog_albedo", "volumetric_fog_length",
	"volumetric_fog_gi_inject", "volumetric_fog_anisotropy"]


## The effects each graphics setting adds to what the area set up (all of them the desktop renderer's own; the browser's
## has the shade in corners, and simply ignores the rest). Changing the setting takes effect at once.
##   MEDIUM  shade in corners (SSAO)     HIGH  + air that catches the light (volumetric fog)
##   ULTRA   + light bounced between surfaces (SDFGI, SSIL) and reflections of what's on screen (SSR)
func apply_tier() -> void:
	var t := Settings.tier()
	if Settings.modern():
		if t >= Settings.HIGH and _blur == null:
			_blur = load("res://scripts/render/motion_blur.gd").new()
		for c in _lenses:
			c.compositor_effects = [_blur] if t >= Settings.HIGH else []
		if _blur:
			_blur.samples = 14.0 if t >= Settings.ULTRA else 8.0
			_blur.edges = 0.12 if Settings.camera_effects else 0.0
	for e in _envs:
		if not e.has_meta("base"):
			var base := {}
			for k in _TIER_PROPS:
				base[k] = e.get(k)
			e.set_meta("base", base)
		var b: Dictionary = e.get_meta("base")
		for k in _TIER_PROPS:
			e.set(k, b[k])
		if e.tonemap_mode == Environment.TONE_MAPPER_AGX and t >= Settings.MEDIUM:
			# bloom is for lamps and screens, and only just: a lens's glow, not a soft-focus filter
			e.glow_intensity = minf(b.glow_intensity, 1.0) * (0.28 if Settings.modern() else 0.22)
			e.glow_bloom = minf(b.glow_bloom, 0.02)
			e.glow_hdr_threshold = maxf(b.glow_hdr_threshold, 1.3)
		e.ssao_enabled = t >= Settings.MEDIUM and b.ssao_enabled
		if t < Settings.HIGH:                # (some areas ask for these themselves)
			e.ssil_enabled = false
			e.ssr_enabled = false
		if t >= Settings.HIGH and not b.volumetric_fog_enabled and e.fog_enabled:
			# the same haze the distance has, lit by the lamps it hangs under
			e.volumetric_fog_enabled = true
			e.volumetric_fog_density = clampf(e.fog_density * 0.3, 0.002, 0.012)
			e.volumetric_fog_albedo = Color(0.92, 0.92, 0.94)
			e.volumetric_fog_length = 48.0
			e.volumetric_fog_anisotropy = 0.35
			e.volumetric_fog_gi_inject = 0.0
		if t >= Settings.ULTRA:
			e.sdfgi_enabled = true
			e.sdfgi_use_occlusion = true
			e.ssil_enabled = true
			e.ssil_intensity = 0.8
			e.ssr_enabled = true
			e.ssr_max_steps = 64


func ground_y(pos: Vector3, fallback := 0.0) -> float:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 20.0, pos + Vector3.DOWN * 50.0, 1)
	var hit := space.intersect_ray(q)
	return hit.position.y if hit else fallback


## A checkpoint: from now on, dying (or Continue) puts you back on this spot, with the story as it
## stands. Each one only fires once (by id); calling it again with the same id does nothing.
func checkpoint(id: String, pos: Vector3, yaw_deg := 0.0) -> void:
	var key := "cp_" + zone_id()
	var cur = Game.counters.get(key, {})
	if cur is Dictionary and String(cur.get("id", "")) == id:
		return
	Game.counters[key] = {"id": id, "x": pos.x, "y": pos.y, "z": pos.z, "yaw": deg_to_rad(yaw_deg)}
	Game.save_checkpoint()
	Game.hud.show_hint("Checkpoint.", 2.0)


## Where the last checkpoint in this zone put you (null if there's none).
func saved_checkpoint() -> Variant:
	var cp = Game.counters.get("cp_" + zone_id(), null)
	if not cp is Dictionary:
		return null
	var xf := Transform3D(Basis(Vector3.UP, float(cp.get("yaw", 0.0))), Vector3(float(cp.x), float(cp.y), float(cp.z)))
	return xf


func checkpoint_id() -> String:
	var cp = Game.counters.get("cp_" + zone_id(), null)
	return String(cp.get("id", "")) if cp is Dictionary else ""


## A checkpoint from the zone's CHECKPOINTS table: {id: [spawn position, yaw (deg), [flags set by then]]},
## in the order you reach them. Only ever moves forward (walking back past an earlier one doesn't count).
func checkpoint_at(id: String) -> void:
	var table: Dictionary = get("CHECKPOINTS")
	var keys := table.keys()
	if keys.find(checkpoint_id()) >= keys.find(id):
		return
	checkpoint(id, table[id][0], table[id][1])


## A checkpoint you walk into.
func checkpoint_zone(id: String, center: Vector3, size: Vector3, spawn: Vector3, yaw_deg := 0.0) -> void:
	checkpoint_spawns[id] = [spawn, yaw_deg]
	trigger(center, size, func(): checkpoint(id, spawn, yaw_deg))


var checkpoint_spawns := {}      # id -> [spawn, yaw] of every walk-in checkpoint (for tests/spawn_probe)


# ------------------------------------------------------------------ rooms
## An axis-aligned wall from a to b (the same z, or the same x), standing on y = a.y, h high, with openings
## [from, to, top] or [from, to, top, sill] along it: a lintel from `top` up to h, and below a window, wall
## up to its sill. With a `base` colour (alpha > 0), a skirting board along the bottom.
func wall_run(a: Vector3, b: Vector3, h: float, openings: Array, col: Color, surface := "plaster", t := 0.3, base := Color(0, 0, 0, 0)) -> void:
	var along_x := absf(b.x - a.x) >= absf(b.z - a.z)
	var lo := minf(a.x, b.x) if along_x else minf(a.z, b.z)
	var hi := maxf(a.x, b.x) if along_x else maxf(a.z, b.z)
	var fixed := a.z if along_x else a.x
	var cuts := openings.duplicate()
	cuts.sort_custom(func(p, q): return p[0] < q[0])
	var at := lo
	for o in cuts:
		_wall_bit(at, o[0], a.y, a.y + h, fixed, along_x, col, surface, t, base)
		_wall_bit(o[0], o[1], a.y + o[2], a.y + h, fixed, along_x, col, surface, t, Color(0, 0, 0, 0))
		if o.size() > 3:
			_wall_bit(o[0], o[1], a.y, a.y + o[3], fixed, along_x, col, surface, t, base)
		at = o[1]
	_wall_bit(at, hi, a.y, a.y + h, fixed, along_x, col, surface, t, base)


func _wall_bit(p0: float, p1: float, y0: float, y1: float, fixed: float, along_x: bool, col: Color, surface: String, t: float, base: Color) -> void:
	if p1 - p0 < 0.01 or y1 - y0 < 0.01:
		return
	var c := (p0 + p1) * 0.5
	var y := (y0 + y1) * 0.5
	box(Vector3(c, y, fixed) if along_x else Vector3(fixed, y, c), Vector3(p1 - p0, y1 - y0, t) if along_x else Vector3(t, y1 - y0, p1 - p0), col, true, 0.0, surface)
	if base.a > 0.0:
		box(Vector3(c, y0 + 0.06, fixed) if along_x else Vector3(fixed, y0 + 0.06, c), Vector3(p1 - p0, 0.12, t + 0.03) if along_x else Vector3(t + 0.03, 0.12, p1 - p0), base, false)


## Floor, ceiling and the walls named in `sides` of a box room on y = 0. NB the letters name the EDGE, not the
## compass: "s" is the z0 edge (the smaller z), "n" the z1 edge, "w" x0, "e" x1 (in this game north is -z,
## so "s" is actually the north side of a room). Check which edge a wall must go on.
## Walls along x run the full width (past the corners); walls along z fit between them. openings: {side: [...]}.
## opts: floor_s, wall_s, ceil_s, ceil_c, base (skirting colour), floor (false: no floor), t (wall thickness).
func room_shell(x0: float, x1: float, z0: float, z1: float, h: float, sides: String, openings: Dictionary, wall_c: Color,
		floor_c: Color, opts := {}) -> void:
	var t: float = opts.get("t", 0.3)
	var ws: String = opts.get("wall_s", "plaster")
	var base: Color = opts.get("base", Color(0, 0, 0, 0))
	if opts.get("floor", true):
		box(Vector3((x0 + x1) * 0.5, -0.05, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.1, z1 - z0), floor_c, true, 0.0, opts.get("floor_s", "tiles_floor"))
	box(Vector3((x0 + x1) * 0.5, h + 0.05, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.1, z1 - z0), opts.get("ceil_c", Color(0.86, 0.86, 0.84)), true, 0.0, opts.get("ceil_s", "tiles_ceiling"))
	if sides.contains("s"):
		wall_run(Vector3(x0 - t * 0.5, 0, z0), Vector3(x1 + t * 0.5, 0, z0), h, openings.get("s", []), wall_c, ws, t, base)
	if sides.contains("n"):
		wall_run(Vector3(x0 - t * 0.5, 0, z1), Vector3(x1 + t * 0.5, 0, z1), h, openings.get("n", []), wall_c, ws, t, base)
	if sides.contains("w"):
		wall_run(Vector3(x0, 0, z0 + t * 0.5), Vector3(x0, 0, z1 - t * 0.5), h, openings.get("w", []), wall_c, ws, t, base)
	if sides.contains("e"):
		wall_run(Vector3(x1, 0, z0 + t * 0.5), Vector3(x1, 0, z1 - t * 0.5), h, openings.get("e", []), wall_c, ws, t, base)


static var _clear_glass_mat: StandardMaterial3D


## Glass you can see through (windows you look out of).
static func clear_glass() -> StandardMaterial3D:
	if _clear_glass_mat == null:
		_clear_glass_mat = StandardMaterial3D.new()
		_clear_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_clear_glass_mat.albedo_color = Color(0.6, 0.72, 0.78, 0.07)
		_clear_glass_mat.roughness = 0.05
		_clear_glass_mat.metallic_specular = 0.45
		_clear_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _clear_glass_mat


## A sheet of that glass, solid to walk into.
func glass_pane(center: Vector3, size: Vector3) -> void:
	part("box", center, size, Color.WHITE).material_override = clear_glass()
	blocker(center, size)


## A slab over `room` (top at y_top, `thick` deep) with the rectangles in `holes` left open (pools, stairwells).
func slab_with_holes(room: Rect2, holes: Array, y_top: float, thick: float, col: Color, surface := "concrete") -> void:
	var xs := [room.position.x, room.end.x]
	for h in holes:
		xs.append(clampf(h.position.x, room.position.x, room.end.x))
		xs.append(clampf(h.end.x, room.position.x, room.end.x))
	xs.sort()
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		if x1 - x0 < 0.01:
			continue
		var mx := (x0 + x1) * 0.5
		var cut := []
		for h in holes:
			if mx > h.position.x and mx < h.end.x:
				cut.append(h)
		cut.sort_custom(func(a, b): return a.position.y < b.position.y)
		var z := room.position.y
		for h in cut:
			if h.position.y > z + 0.01:
				box(Vector3(mx, y_top - thick * 0.5, (z + h.position.y) * 0.5), Vector3(x1 - x0, thick, h.position.y - z), col, true, 0.0, surface)
			z = maxf(z, h.end.y)
		if room.end.y > z + 0.01:
			box(Vector3(mx, y_top - thick * 0.5, (z + room.end.y) * 0.5), Vector3(x1 - x0, thick, room.end.y - z), col, true, 0.0, surface)
