class_name StaticBatch
extends Node
## LOW graphics: draw call batching for everything that isn't a wall. The areas are full of identical things placed
## one by one - thirty-nine lockers, a row of benches, the lamps down a street - and each one was an order of its own
## to the graphics chip (several, for a thing made of several materials). Here every still, identical thing within a
## few metres of the others goes out as one order.
##
## The things themselves stay where they are in the scene, so nothing else in the game knows: only their own drawing
## is switched off. Each is watched, and the moment it moves, hides, goes or changes material (a door opening, a
## chair that wasn't there before) it leaves its batch and draws itself again.

const CELL := 14.0                   # metres: batches no bigger than this, so the camera can still drop what's behind it
const CELL_MIN := 5.0                # ...and smaller for small things, which are only drawn from close by
const EACH := 4                      # every thing is looked at once in this many frames

var zone: Node3D
var batches: Array = []              # MultiMeshInstance3D
var _things: Array = []              # MeshInstance3D
var _xf: Array[Transform3D] = []
var _over: Array = []                # material_override as it was
var _mm: Array = []                  # MultiMesh it's in
var _index := PackedInt32Array()
var _gone := PackedByteArray()
var _at := 0
var _taken := {}


func has(mi: MeshInstance3D) -> bool:
	return _taken.has(mi)


func start(z: Node3D) -> void:
	zone = z
	var groups := {}
	for n in z.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var key := _key(mi)
		if key == "":
			continue
		if not groups.has(key):
			groups[key] = []
		groups[key].append(mi)
	for key in groups:
		var g: Array = groups[key]
		if g.size() >= 2:
			_batch(g)


## What a thing looks like and roughly where it is; "" for one that has to draw itself.
func _key(mi: MeshInstance3D) -> String:
	var mesh := mi.mesh
	if mesh == null or mi.skin != null or mi.layers & ~(1 | FastLook.LAYER) or not mi.is_visible_in_tree() \
			or mi.transparency > 0.0 or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY \
			or mi.material_overlay != null or mi.visibility_range_begin > 0.0:
		return ""
	if mesh is ArrayMesh and (mesh as ArrayMesh).get_blend_shape_count() > 0:
		return ""
	var p := mi.global_position
	var look := ""
	if mi.material_override:
		look = _mat_key(mi.material_override)
		if look == "":
			return ""
	else:
		for i in mesh.get_surface_count():
			var k := _mat_key(mi.get_active_material(i))
			if k == "":
				return ""
			# (a batch can wear one override for everything, or the mesh's own: not one per surface)
			if mi.get_surface_override_material(i) != null:
				if mesh.get_surface_count() > 1:
					return ""
				look = "o" + k
			else:
				look += k
	if _alive(mi):
		return ""
	var c := CELL if mi.visibility_range_end <= 0.0 else clampf(mi.visibility_range_end * 0.3, CELL_MIN, CELL)
	return "%d|%s|%d %d %d|%.0f" % [mesh.get_instance_id(), look, floori(p.x / c), floori(p.y / 6.0), floori(p.z / c), mi.visibility_range_end]


## Plain painted things differ only in colour: that's carried by each copy, so they can share.
static func _mat_key(m: Material) -> String:
	if m == null:
		return ""
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and b.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			return ""                 # (see-through things have to be drawn back to front, one by one)
		if _plain(b):
			return "p%.2f %.2f," % [b.roughness, b.metallic]
	elif m is ShaderMaterial:
		if not FastLook.reads_lamps(m):
			return ""                 # (a shader of its own: leave it alone)
	else:
		return ""
	return "%d," % m.get_instance_id()


static func _plain(b: BaseMaterial3D) -> bool:
	return b is StandardMaterial3D and b.albedo_texture == null and not b.normal_enabled and b.roughness_texture == null and FastLook.of(b) != b \
			and not b.vertex_color_use_as_albedo and b.cull_mode == BaseMaterial3D.CULL_BACK


func _alive(n: Node) -> bool:
	var c: Node = n
	while c != null and c != zone:
		if c is Skeleton3D or c.is_in_group("always_drawn") or c is Mannequin or c is Human:
			return true
		if c != n and c.get_script() != null and (c.is_processing() or c.is_physics_processing()):
			return true
		c = c.get_parent()
	return false


static var _plain_mats := {}


func _batch(g: Array) -> void:
	var first := g[0] as MeshInstance3D
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var mat: Material = first.material_override
	if mat == null and first.mesh.get_surface_count() == 1:
		mat = first.get_surface_override_material(0)
	var plain := mat is BaseMaterial3D and _plain(mat)
	mm.use_colors = plain
	mm.mesh = first.mesh
	mm.instance_count = g.size()
	var box := AABB(first.global_position, Vector3.ZERO)
	for i in g.size():
		var mi := g[i] as MeshInstance3D
		var xf := mi.global_transform
		mm.set_instance_transform(i, xf)
		if plain:
			var own: Material = mi.material_override if mi.material_override else mi.get_surface_override_material(0)
			mm.set_instance_color(i, (own as BaseMaterial3D).albedo_color.srgb_to_linear())
		box = box.expand(mi.global_position)
		_things.append(mi)
		_taken[mi] = true
		_xf.append(xf)
		_over.append(mi.material_override)
		_mm.append(mm)
		_index.append(i)
		_gone.append(0)
		RenderingServer.instance_set_visible(mi.get_instance(), false)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var box_mesh := first.mesh is BoxMesh
	if plain:
		var k := _mat_key(mat) + ("box" if box_mesh else "")
		if not _plain_mats.has(k):
			var m := (FastLook.of_box(mat) if box_mesh else FastLook.of(mat)).duplicate() as ShaderMaterial
			m.set_shader_parameter("albedo", Color.WHITE)
			m.set_shader_parameter("tinted", true)
			FastLook.wants_lamps(m)
			_plain_mats[k] = m
		mmi.material_override = _plain_mats[k]
	elif mat:
		mmi.material_override = FastLook.of_box(mat) if box_mesh else FastLook.of(mat)
	mmi.cast_shadow = first.cast_shadow
	if first.visibility_range_end > 0.0:
		mmi.visibility_range_end = first.visibility_range_end + box.size.length() * 0.5     # (measured to the middle)
		mmi.visibility_range_end_margin = first.visibility_range_end_margin
	add_child(mmi)
	FastLook.sort_layer(mmi)
	batches.append(mmi)


func _process(_delta: float) -> void:
	for i in range(_at, _things.size(), EACH):
		if _gone[i]:
			continue
		var mi = _things[i]
		if is_instance_valid(mi) and mi.is_visible_in_tree() and mi.global_transform == _xf[i] and mi.material_override == _over[i]:
			continue
		_gone[i] = 1
		(_mm[i] as MultiMesh).set_instance_transform(_index[i], Transform3D(Basis.from_scale(Vector3.ZERO), _xf[i].origin))
		if is_instance_valid(mi):
			RenderingServer.instance_set_visible(mi.get_instance(), mi.is_visible_in_tree())
	_at = (_at + 1) % EACH
