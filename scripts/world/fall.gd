class_name FallZone
extends Zone
## REMEMBER: the fall. Not down a tunnel - through things. Built along one long vertical line, kilometres deep,
## that you fall down (scripts/world/endings.gd drives the time, the body and the camera):
##   all the way    stars stretched into trails rushing past
##   100 - 800 m    fragments of the places you've been, turning, there and gone
##   700 - 1250     a corridor that folds into itself, turning as it goes, and you fall down the middle of it
##   1300 - 2000    a city hanging upside down, its lit windows rushing up past you
##   2100 - 3000    things with too many dimensions: hypercubes turning through themselves
##   3000 - 4300    a black hole off to one side, clouds of glowing gas, rings you fall through
##   4300 - 5800    colossal slabs and frames, a structure too big to see the edges of
##   at the end     a white doorway, lying open, waiting

const DOOR_T := 41.6

var body: Node3D
var _sk: Skeleton3D
var _spin: Array = []            # [node, axis, speed]
var _tess: Array = []            # [root, size, edges[], verts[]]
var _t := 0.0


func has_dust() -> bool: return false
func age() -> float: return 0.3
func zone_id() -> String: return "fall"
func fear_gain() -> float: return 0.0
func player_start() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 9000, 0))      # (the player's own body is put away: this is a cutscene)


## The end of the dream keeps its glow, even on Low (only the shadows go); and nothing here is culled by distance:
## it's all meant to be seen from far off.
func cheapen() -> void:
	if Settings.quality >= 1:
		return
	for l in find_children("*", "Light3D", true, false):
		if not l is DirectionalLight3D:
			l.shadow_enabled = false
		else:
			l.shadow_enabled = false
	for e in _envs:
		e.ssao_enabled = false


func cull_far() -> void:
	pass


func range_limited() -> bool: return false


static func depth_at(t: float) -> float:
	return 25.0 * t + 3.0 * t * t


func door_pos() -> Vector3:
	return Vector3(0, -depth_at(DOOR_T), 0)


func build() -> void:
	var env := make_env(Color(0.05, 0.05, 0.07), 1.0)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.006)
	env.glow_enabled = true
	env.glow_intensity = 1.2
	env.glow_bloom = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = false
	environment(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.85, 0.88, 1.0)
	sun.light_energy = 0.7
	add_child(sun)
	sun.look_at_from_position(Vector3(10, 10, 6), Vector3.ZERO, Vector3.UP)
	_make_body()
	_streaks()
	_fragments()
	_corridor()
	_city()
	_tesseracts()
	_celestial()
	_megastructure()
	_door()


func _em(col: Color, energy: float, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _mi(mesh: Mesh, mat: Material, xf: Transform3D, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.transform = xf
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(m)
	return m


static func _box() -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	return b


# ------------------------------------------------------------------ you

func _make_body() -> void:
	body = Node3D.new()
	body.name = "Falling"
	add_child(body)
	var model := Models.instance(["player"])
	if model == null:
		return
	body.add_child(model)
	model.position = Vector3(0, -0.95, 0)          # (turning about the middle of the body, not the feet)
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	_sk = found[0]
	# arms out and up a little, elbows soft; legs apart, knees bent back: falling, not diving
	# (skeleton space: +z is the body's back. The left arm hangs down and out to -x; turning it about +z by a
	# negative angle lifts it out sideways. Knees bend back: shins turn about +x by a negative angle.)
	_pose({"upperarm.L": [Vector3.BACK, -62.0], "upperarm.R": [Vector3.BACK, 62.0],
		"forearm.L": [Vector3.BACK, -12.0], "forearm.R": [Vector3.BACK, 12.0],
		"thigh.L": [Vector3.BACK, -9.0], "thigh.R": [Vector3.BACK, 9.0],
		"shin.L": [Vector3.RIGHT, -40.0], "shin.R": [Vector3.RIGHT, -40.0]})


func _pose(spec: Dictionary) -> void:
	for bone in spec:
		var id := _sk.find_bone(bone)
		if id < 0:
			continue
		var b := _sk.get_bone_global_rest(id).basis.get_rotation_quaternion()
		var l := _sk.get_bone_rest(id).basis.get_rotation_quaternion()
		var q := Quaternion(spec[bone][0], deg_to_rad(spec[bone][1]))
		_sk.set_bone_pose_rotation(id, l * (b.inverse() * q * b))


## Where you are, t seconds after the door took you; and how you're turning.
func place_body(t: float) -> Vector3:
	var y := -depth_at(t)
	var p := Vector3(sin(t * 0.45) * 0.6, y, cos(t * 0.37) * 0.6)
	body.position = p
	body.rotation = Vector3(-PI * 0.5 + 0.18 * sin(t * 0.6), t * 0.28, 0.22 * sin(t * 0.43))
	return p


# ------------------------------------------------------------------ the fall

func _streaks() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _box()
	mm.instance_count = 1400
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bottom := depth_at(DOOR_T + 1.0)
	for i in mm.instance_count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(5.0, 160.0)
		var slen := rng.randf_range(6.0, 60.0)
		var w := rng.randf_range(0.03, 0.14) * (1.0 + r / 60.0)
		var y := -rng.randf_range(-20.0, bottom)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(w, slen, w)), Vector3(cos(a) * r, y, sin(a) * r)))
		var c := Color(1, 1, 1).lerp([Color(0.6, 0.75, 1.0), Color(1.0, 0.8, 0.55), Color(0.85, 0.7, 1.0)][rng.randi_range(0, 2)], rng.randf_range(0.2, 0.8))
		mm.set_instance_color(i, c * rng.randf_range(0.5, 2.2))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _fragments() -> void:
	var names := ["bedroom", "city", "remember", "maze", "deep", "seabed", "abyss", "rest", "compression", "tenement", "above",
		"blackout", "stilllife", "openspace", "pattern", "quiet"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 44:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/memories/%s.jpg" % names[k % names.size()])
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(1.15, 1.15, 1.15, rng.randf_range(0.6, 0.95))
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 6.0
		m.distance_fade_max_distance = 22.0
		# a shard, not a square: an irregular polygon of the picture
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := rng.randi_range(4, 7)
		var pts := []
		for i in n:
			var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
			var rr := rng.randf_range(0.6, 1.0)
			pts.append(Vector2(cos(a), sin(a)) * rr)
		for i in n:
			for v in [Vector2.ZERO, pts[i], pts[(i + 1) % n]]:
				st.set_uv(Vector2(0.5 + v.x * 0.5, 0.5 - v.y * 0.5))
				st.add_vertex(Vector3(v.x, v.y, 0))
		var s := rng.randf_range(2.0, 9.0)
		var a2 := rng.randf() * TAU
		var r := rng.randf_range(4.0, 30.0)
		var p := Vector3(cos(a2) * r, -rng.randf_range(90.0, 820.0), sin(a2) * r)
		var mi := _mi(st.commit(), m, Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * s), p))
		_spin.append([mi, Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(), rng.randf_range(-0.6, 0.6)])


func _corridor() -> void:
	var wall := StandardMaterial3D.new()
	wall.albedo_texture = load("res://assets/textures/memories/maze.jpg")
	wall.albedo_color = Color(1.0, 0.95, 0.75)
	wall.emission_enabled = true
	wall.emission = Color(0.55, 0.48, 0.2)
	wall.emission_energy_multiplier = 0.5
	wall.uv1_scale = Vector3(1, 1, 1)
	var strip := _em(Color(1.0, 0.95, 0.8), 5.0)
	var root := Node3D.new()
	root.position = Vector3(0, -700, 0)
	add_child(root)
	var seg := 8.0
	for k in 70:
		var y := -k * seg
		var frame := Node3D.new()
		frame.position = Vector3(0, y, 0)
		frame.rotation = Vector3(0.05 * sin(k * 0.4), k * deg_to_rad(7.0), 0.05 * cos(k * 0.3))
		var half := 3.4 + 0.8 * sin(k * 0.25)
		root.add_child(frame)
		for s in 4:
			var ang := s * PI * 0.5
			var out := Vector3(cos(ang), 0, sin(ang))
			var xf := Transform3D(Basis(Vector3.UP, -ang + PI * 0.5).scaled(Vector3(half * 2.0, seg, 0.3)), out * half)
			_mi(_box(), wall, xf, frame)
			if s % 2 == 0 and k % 2 == 0:
				_mi(_box(), strip, Transform3D(Basis(Vector3.UP, -ang + PI * 0.5).scaled(Vector3(0.6, 2.2, 0.05)), out * (half - 0.2)), frame)
		_spin.append([frame, Vector3.UP, 0.15 * (1 if k % 2 == 0 else -1)])


func _city() -> void:
	var sh := load("res://scripts/world/tower_windows.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for k in 52:
		var a := rng.randf() * TAU
		var r := rng.randf_range(24.0, 120.0)
		var size := Vector3(rng.randf_range(10, 26), rng.randf_range(70, 260), rng.randf_range(10, 26))
		var base := -1300.0 - rng.randf_range(0, 260)                  # its foundations up here...
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("size", size)
		m.set_shader_parameter("seed", rng.randf() * 100.0)
		_mi(_box(), m, Transform3D(Basis().scaled(size), Vector3(cos(a) * r, base - size.y * 0.5, sin(a) * r)))   # ...and the roof hanging down
		var lamp := _em(Color(1.0, 0.3, 0.2), 6.0)
		var sm := SphereMesh.new()
		sm.radius = 0.8
		sm.height = 1.6
		_mi(sm, lamp, Transform3D(Basis(), Vector3(cos(a) * r, base - size.y - 1.0, sin(a) * r)))
	# the streets they stand on, overhead: a dark ground with street lights, upside down
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color(0.03, 0.03, 0.035)
	var pm := PlaneMesh.new()
	pm.size = Vector2(320, 320)
	pm.flip_faces = true
	var g := _mi(pm, ground, Transform3D(Basis(), Vector3(0, -1290, 0)))
	g.visible = true
	var hole := _em(Color(0, 0, 0), 0.0)
	var cm := CylinderMesh.new()
	cm.top_radius = 20.0
	cm.bottom_radius = 20.0
	cm.height = 0.5
	_mi(cm, hole, Transform3D(Basis(), Vector3(0, -1289.5, 0)))   # (a hole in it where you fall through)
	for k in 60:
		var a := TAU * k / 60.0
		var r := 26.0 + (k % 3) * 30.0
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		_mi(sm, _em(Color(1.0, 0.82, 0.5), 8.0), Transform3D(Basis(), Vector3(cos(a) * r, -1292.0, sin(a) * r)))


## Hypercubes: sixteen corners in four dimensions, turning in planes that don't exist here, drawn as they'd
## cast into three. You fall through the middle of each.
func _tesseracts() -> void:
	for spec in [[2300.0, 70.0, Color(0.7, 0.85, 1.0)], [2900.0, 46.0, Color(1.0, 0.85, 0.6)]]:
		var root := Node3D.new()
		root.position = Vector3(0, -spec[0], 0)
		add_child(root)
		var mat := _em(spec[2], 4.0)
		var edges := []
		var verts := []
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 1.0
		cm.radial_segments = 6
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		for i in 16:
			verts.append(_mi(sm, mat, Transform3D(), root))
			for j in range(i + 1, 16):
				var d: int = i ^ j
				if d == 1 or d == 2 or d == 4 or d == 8:
					edges.append([i, j, _mi(cm, mat, Transform3D(), root)])
		_tess.append([root, spec[1], edges, verts])


func _update_tesseracts() -> void:
	for tz in _tess:
		var size: float = tz[1]
		var a := _t * 0.35
		var b := _t * 0.23
		var pts := []
		for i in 16:
			var v := [1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0, 1.0 if i & 8 else -1.0]
			# turn in the xw plane and the yz... and the zw plane
			var x: float = v[0] * cos(a) - v[3] * sin(a)
			var w: float = v[0] * sin(a) + v[3] * cos(a)
			var z: float = v[2] * cos(b) - w * sin(b)
			w = v[2] * sin(b) + w * cos(b)
			var y: float = v[1]
			var k := 2.4 / (3.4 - w)               # perspective from four dimensions into three
			pts.append(Vector3(x, y, z) * k * size * 0.5)
		for i in 16:
			(tz[3][i] as Node3D).transform = Transform3D(Basis().scaled(Vector3.ONE * size * 0.018), pts[i])
		for e in tz[2]:
			var p0: Vector3 = pts[e[0]]
			var p1: Vector3 = pts[e[1]]
			var d := p1 - p0
			var l := d.length()
			var yv := d / maxf(l, 0.001)
			var xv := yv.cross(Vector3.FORWARD if absf(yv.z) < 0.9 else Vector3.RIGHT).normalized()
			var zv := xv.cross(yv)
			var r := size * 0.008
			(e[2] as Node3D).transform = Transform3D(Basis(xv * r, yv * l, zv * r), (p0 + p1) * 0.5)


func _celestial() -> void:
	var bh := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	bh.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/world/black_hole.gdshader")
	m.set_shader_parameter("tilt", -0.12)
	bh.material_override = m
	bh.position = Vector3(380, -3550, -180)
	bh.scale = Vector3.ONE * 900.0
	bh.extra_cull_margin = 1000.0
	add_child(bh)
	# clouds of glowing gas
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var cols := [Color(0.55, 0.3, 0.9), Color(0.25, 0.45, 1.0), Color(1.0, 0.6, 0.3), Color(0.9, 0.35, 0.55)]
	for k in 18:
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		gm.albedo_texture = _soft_dot()
		var c: Color = cols[rng.randi_range(0, cols.size() - 1)]
		gm.albedo_color = Color(c.r, c.g, c.b, rng.randf_range(0.18, 0.4))
		var gq := QuadMesh.new()
		gq.size = Vector2.ONE * rng.randf_range(180, 520)
		var a := rng.randf() * TAU
		var r := rng.randf_range(120, 480)
		_mi(gq, gm, Transform3D(Basis(), Vector3(cos(a) * r, -rng.randf_range(3000, 4300), sin(a) * r)))
	# rings you fall through, bent at angles to each other
	var ring_mat := _em(Color(1.0, 0.88, 0.7), 4.0)
	for spec in [[3150.0, 150.0, Vector3(0.3, 0, 0.1)], [3600.0, 220.0, Vector3(-0.4, 0.5, 0.2)], [4050.0, 120.0, Vector3(0.15, 1.0, -0.5)]]:
		var tm := TorusMesh.new()
		tm.inner_radius = spec[1] - 2.0
		tm.outer_radius = spec[1] + 2.0
		tm.rings = 128
		tm.ring_segments = 8
		var g := Node3D.new()
		g.position = Vector3(0, -spec[0], 0)
		g.rotation = spec[2]
		add_child(g)
		_mi(tm, ring_mat, Transform3D(), g)
		_spin.append([g, Vector3.UP, 0.08])


func _megastructure() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.06, 0.065, 0.08)
	dark.metallic = 0.6
	dark.roughness = 0.35
	var edge := _em(Color(0.8, 0.9, 1.0), 3.0)
	var root := Node3D.new()
	root.position = Vector3(0, -5000, 0)
	add_child(root)
	for k in 16:
		var a := TAU * k / 16.0
		var fin := Node3D.new()
		fin.rotation = Vector3(0, a, 0)
		root.add_child(fin)
		_mi(_box(), dark, Transform3D(Basis().scaled(Vector3(14, 1300, 70)), Vector3(110, 0, 0)), fin)
		_mi(_box(), edge, Transform3D(Basis().scaled(Vector3(14.4, 1300, 0.6)), Vector3(110, 0, 35.2)), fin)
	_spin.append([root, Vector3.UP, 0.05])
	# square frames, a hundred metres across, every two hundred metres, each turned from the last
	for k in 7:
		var f := Node3D.new()
		f.position = Vector3(0, -4400 - k * 200.0, 0)
		f.rotation = Vector3(0, k * PI / 8.0, 0)
		add_child(f)
		for s in 4:
			var ang := s * PI * 0.5
			var out := Vector3(cos(ang), 0, sin(ang)) * 60.0
			_mi(_box(), edge, Transform3D(Basis(Vector3.UP, -ang + PI * 0.5).scaled(Vector3(122, 2.5, 2.5)), out), f)
		_spin.append([f, Vector3.UP, -0.1 if k % 2 else 0.1])


## The second doorway, lying open below, facing up at you.
func _door() -> void:
	var p := door_pos()
	var frame := _em(Color(1.0, 0.98, 0.95), 4.0)
	var light := _em(Color(1.0, 0.99, 0.97), 12.0)
	var g := Node3D.new()
	g.position = p
	g.rotation = Vector3(-PI * 0.5, 0, 0)           # the door's face up
	add_child(g)
	for sx in [-1.42, 1.42]:
		_mi(_box(), frame, Transform3D(Basis().scaled(Vector3(0.44, 5.65, 0.5)), Vector3(sx, 0, 0)), g)
	_mi(_box(), frame, Transform3D(Basis().scaled(Vector3(3.3, 0.44, 0.5)), Vector3(0, 2.83, 0)), g)
	_mi(_box(), frame, Transform3D(Basis().scaled(Vector3(3.3, 0.44, 0.5)), Vector3(0, -2.83, 0)), g)
	var qm := QuadMesh.new()
	qm.size = Vector2(2.4, 5.2)
	_mi(qm, light, Transform3D(Basis(), Vector3(0, 0, 0.05)), g)
	# a glow you can see from a long way up
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.albedo_texture = _soft_dot()
	gm.albedo_color = Color(1.0, 0.96, 0.9, 0.9)
	var gq := QuadMesh.new()
	gq.size = Vector2(60, 60)
	_mi(gq, gm, Transform3D(Basis(), p + Vector3(0, 2.0, 0)))
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.97, 0.92)
	l.light_energy = 6.0
	l.omni_range = 60.0
	l.position = p + Vector3(0, 4, 0)
	add_child(l)


func _process(delta: float) -> void:
	_t += delta
	for s in _spin:
		(s[0] as Node3D).rotate(s[1], s[2] * delta)
	_update_tesseracts()
