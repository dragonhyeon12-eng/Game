extends Place
## THE WIRES: a road with no cars, five wires, and nobody singing. Until you do.

const RW := 7.0
const HUE := Vector3(0.93, 0.98, 1.0)
const PIPE := -13.0
const TUNE := [3, 4, 6, 5, 3, 2, 1, 2]          # the melody everything here is made of (see tools/sound/music.py)
var birds: Array = []
var _wires: Array = []                          # [{a, b, sag}] between the first two poles, lowest-looking first
var _here := {}
var _flying := 0
var _t := 0.0
var _end: StandardMaterial3D


func build() -> void:
	var sun := Vector3(0.46, 0.78, 0.42).normalized(); tune = "verge"; air = "summer"; under = "stone"; haze = Vector4(0.60, 0.80, 0.98, 0.0022); bed = 2
	field = Field.new(); add_child(field); field.setup("verge", sun, Vector4(-2.0, PIPE + 0.35, 2.1, 1.9), HUE, 0.62, 0.55, 0.70); field.footing(Rect2(-22, -64, 38, 82))
	sunny = Vector4(sun.x, sun.y, sun.z, 0.4); cloudy = 0.8; film = {"sat": 0.90, "high": Vector3(1.02, 1.0, 0.96), "low": Vector3(0.96, 0.99, 1.05)}
	beams = {"beam": Vector4(1.0, 0.96, 0.86, 0.0), "sun_day": sun, "sun_late": sun}
	room = {"around": Kit.plain_sky(Color(0.17, 0.36, 0.78), Color(0.62, 0.82, 0.98), Color(0.34, 0.42, 0.22)), "around2": null, "room_min": Vector3.ONE * -900, "room_max": Vector3.ONE * 900}
	motes = {"box": 8.0, "amount": 0.35, "open": 1.0, "size": 1.3, "colour": Vector3(1.0, 0.98, 0.88), "drift": Vector3(0.16, 0.02, 0.08)}
	var parts := model("verge", {"road": "verge_road", "ground": "verge_ground"}); parts.ground.material_override = Kit.mat("ground_pipe", {"day": Kit.pic("verge_ground"), "grain": Kit.grain(), "relief": Kit.relief(), "gain": HUE, "meadow": Kit.pic("meadow"), "rich": 0.70, "pipe": Vector4(-3.7, 0.40, PIPE + 0.15, 0.61)})
	sky({"top": Vector3(0.15, 0.34, 0.76), "middle": Vector3(0.33, 0.57, 0.90), "low": Vector3(0.62, 0.82, 0.98), "sun": sun, "glow": 0.25, "wisp": Kit.grain(), "wisps": 0.40, "disc": 0.4, "hills": 0.046})
	field.woods([[Vector2(37, 38), Vector2(37, -88), 5.0, 0.34, [0, 1, 5, 2, 4, 4]], [Vector2(2, -87), Vector2(38, -87), 5.0, 0.20, [0, 5, 1, 3]], [Vector2(6, 38), Vector2(38, 38), 5.0, 0.30, [0, 1, 5, 4]]],
		[[27, -11, 7, 9.5], [30, -47, 0, 12.5], [34, 14, 6, 13.0], [25, 24, 1, 10.5]], Vector3(0.96, 1.0, 0.96))
	for c in [[0, Vector3(540, 90, -180), 230], [3, Vector3(470, 150, 260), 240], [2, Vector3(330, 120, -480), 170]]: cloud(c[0], c[1], c[2], Vector3.ONE, Vector3.ONE, 0.92)
	cloud(1, Vector3(-130, 190, -420), 34, Vector3.ONE, Vector3.ONE, 0.95)
	start = Vector3(3.9, 0.05, 6.0); start_yaw = 0.12; bounds = Rect2(-16, -58, 28, 70); garden.light = Color(1.02, 1.0, 0.94)
	# the pipe from outside, where it goes into the bank (the ground is cut away round it)
	var crown := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.612; cy.bottom_radius = 0.612; cy.height = 1.5; cy.cap_top = false; cy.cap_bottom = false; cy.radial_segments = 40; crown.mesh = cy; crown.rotation.z = PI * 0.5; crown.position = Vector3(-2.86, 0.40, PIPE + 0.15)
	var cm := StandardMaterial3D.new(); cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; cm.albedo_texture = Kit.pic("verge_ground"); cm.uv1_scale = Vector3(0.02, 0.01, 1); cm.uv1_offset = Vector3(0.46, 0.55, 0); cm.albedo_color = Color(0.80, 0.86, 0.72); crown.material_override = cm; add_child(crown)
	_string()
	_here = spot(Vector3.ZERO, 99.0, "whistle", _whistle, func(): return birds.size() < 8 and _flying == 0)
	spot(Vector3(-1.5, 0.5, PIPE + 0.2), 2.8, "crawl", func(): main.ride("train"), func(): return finished)
	_drain()
	_glow = glow(Vector3(-1.86, 0.40, PIPE + 0.15), 0.01, Vector3(1.0, 0.88, 0.62), 0.9)
	seat(Vector3(RW + 1.34, 1.20, -20.0), PI * 0.5, Vector3(RW + 0.6, 0.12, -20.0), 1.8, 0.22)
	main.ui.say("verge_0", 5.0)


func _ground(x: float, z: float) -> float: return field.height(x, z)


func _string() -> void:
	var poles := [Vector3(-9.5, 0, 6.1), Vector3(-4.2, 0, -33.9), Vector3(-3.0, 0, -79.9)]
	for i in 3: poles[i].y = _ground(poles[i].x, poles[i].z)
	poles.push_front(Vector3(-13.0, poles[0].y + 0.5, 46.0)); poles.append(Vector3(0.0, poles[3].y, -126.0))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_color(Color(0.17, 0.17, 0.22))
	for o in [[1.15, 8.92], [0.675, 8.92], [-0.675, 8.92], [-1.15, 8.92], [0.92, 7.92], [0.54, 7.92], [-0.54, 7.92], [-0.92, 7.92]]:
		for k in 4:
			var a: Vector3 = poles[k] + Vector3(o[0], o[1], 0); var b: Vector3 = poles[k + 1] + Vector3(o[0], o[1], 0)
			if k == 1: _wires.append({"a": a, "b": b, "sag": 0.55})
			for i in 14:
				var p := _along(a, b, 0.55, i / 14.0); var q := _along(a, b, 0.55, (i + 1) / 14.0)
				for d in [Vector3(0.016, 0, 0), Vector3(0, 0.016, 0)]:
					for v in [p - d, p + d, q + d, p - d, q + d, q - d]: st.add_vertex(v)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.17, 0.17, 0.22); m.cull_mode = BaseMaterial3D.CULL_DISABLED; mi.material_override = m; add_child(mi)
	var eye := Vector3(3.9, 1.6, -4.0)              # sorted by how high they look from the road, like the lines of a stave
	_wires.sort_custom(func(p, q): return _slope(p, eye) < _slope(q, eye))


func _slope(w: Dictionary, eye: Vector3) -> float: var p := _along(w.a, w.b, w.sag, 0.5) - eye; return p.y / Vector2(p.x, p.z).length()
func _along(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)


func _whistle() -> void:
	var i := birds.size(); main.sound.note(TUNE[i], "whistle", -8.0)
	var w: Dictionary = _wires[TUNE[i]]; var perch := _along(w.a, w.b, w.sag, 0.30 + 0.062 * i) + Vector3(0, 0.02, 0)
	var n := Node3D.new(); add_child(n); var body := prop("bird"); body.reparent(n, false); var wings: Array = []
	for s in [-1, 1]:
		var g := prop("wing"); g.reparent(n, false); g.position = Vector3(s * 0.026, 0.083, 0.0); g.scale = Vector3(s, 1, 1); wings.append(g)
	n.scale = Vector3.ONE * 2.5
	var from := perch + Vector3(-34 + i * 5.0, 12 + (i % 3) * 5.0, -26 - (i % 2) * 14.0); var b := {"n": n, "wings": wings, "from": from, "to": perch, "t": 0.0, "hop": 0.0, "i": i, "landed": false}; birds.append(b); _flying += 1; _pose(b)


func _pose(b: Dictionary) -> void:
	var t: float = b.t; var k := 1.0 - pow(1.0 - t, 2.2); var n: Node3D = b.n
	var p: Vector3 = (b.from as Vector3).lerp(b.to, k) + Vector3(sin(t * 5.0) * (1.0 - t) * 3.0, sin(t * PI) * 1.6, 0); var ahead: Vector3 = (b.to as Vector3) - p
	if t < 0.97 and Vector2(ahead.x, ahead.z).length() > 0.05: n.rotation = Vector3(0, atan2(-ahead.x, -ahead.z), 0)
	elif t >= 1.0: n.rotation = Vector3(0, lerp_angle(n.rotation.y, -PI * 0.5 + sin(b.i * 2.1) * 0.35 + sin(_t * 0.4 + b.i) * 0.2, 0.06), 0)
	n.position = p + Vector3(0, b.hop * 0.09, 0)
	var flap := sin(_t * 26.0 + b.i) * 0.95 if t < 1.0 else 0.0; var fold := smoothstep(0.96, 1.0, t)
	for s in 2:
		var g: Node3D = b.wings[s]; var side := -1.0 if s == 0 else 1.0
		g.transform = Transform3D(Basis(Vector3(0, 0, 1), side * lerpf(flap, -1.25, fold)) * Basis(Vector3.UP, side * lerpf(0.0, -1.15, fold)) * Basis.from_scale(Vector3(side * lerpf(1.0, 0.72, fold), 1, 1)), Vector3(side * 0.026, 0.083, -0.008 * fold))


func tick(delta: float) -> void:
	_t += delta; var c: Camera3D = main.walker.cam; _here.at = c.global_position - c.global_basis.z * 1.2
	under = "stone" if main.walker.position.x > -0.35 and main.walker.position.x < RW + 0.35 else "grass"
	for b in birds:
		if b.t < 1.0:
			b.t = minf(1.0, b.t + delta / 3.4)
			if b.t >= 1.0 and not b.landed: b.landed = true; _flying -= 1; b.hop = 1.0; main.sound.note(TUNE[b.i], "chirp", -9.0); _landed()
		b.hop = move_toward(b.hop, 0.0, delta * 4.0); _pose(b)


func _landed() -> void:
	match birds.size():
		1: main.ui.say("verge_1", 0.6)
		4: main.ui.say("verge_2", 0.6)
		8: _sing()


func _sing() -> void:
	await get_tree().create_timer(2.6).timeout
	for turn in 2:
		for i in 8:
			if not is_inside_tree(): return
			birds[i].hop = 1.0; main.sound.note(TUNE[i], "chirp", -8.0); main.sound.note(TUNE[i], "bell", -15.0); await get_tree().create_timer([0.62, 0.62, 1.05, 0.95, 0.62, 0.62, 0.62, 1.7][i]).timeout
	if not is_inside_tree(): return
	main.ui.say("verge_3", 0.4); finish(); create_tween().tween_property(_glow, "scale", Vector3.ONE * 1.5, 4.0); create_tween().tween_property(_end, "albedo_color", Color(1.0, 0.92, 0.72), 4.0); main.ui.say("verge_4", 2.0)


func finish() -> void:
	if finished: return
	finished = true; main.visited(id)


func breathed(n: int) -> void: if n == 2: main.ui.say("verge_sit")
## (on the road too: up through the cracks)
func _where(p: Vector3) -> Variant:
	if p.x > -0.3 and p.x < RW + 0.3: return Vector3(p.x, -0.012, p.z) if randf() < 0.7 else null
	return super(p)


## The inside of the drain: old concrete, going dark.
func _drain() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 28; var c := Vector3(0, 0.40, PIPE + 0.15)
	var near := func(k: int, r: int) -> Array:                          # -> where, what colour
		var a := TAU * k / n; var deep: float = [0.0, 0.35, 0.7, 1.0, 1.0][r]; var low := 0.5 - 0.5 * sin(a); var shade := (0.30 + 0.34 * low) * pow(1.0 - deep, 1.5) + 0.035
		return [c + Vector3(-1.97 - 1.5 * deep, sin(a) * 0.545, cos(a) * 0.545) if r < 4 else c + Vector3(-3.47, 0, 0), Color(shade * 1.04, shade, shade * 0.93)]
	for r in 4:
		for k in n:
			for q in [[k, r], [k + 1, r], [k + 1, r + 1], [k, r], [k + 1, r + 1], [k, r + 1]]: var v: Array = near.call(q[0], q[1]); st.set_color(v[1]); st.add_vertex(v[0])
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; add_child(mi)
	var disc := CylinderMesh.new(); disc.top_radius = 0.52; disc.bottom_radius = 0.52; disc.height = 0.01; _end = StandardMaterial3D.new(); _end.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _end.albedo_color = Color(0.035, 0.034, 0.033)
	var e := MeshInstance3D.new(); e.mesh = disc; e.material_override = _end; e.position = c + Vector3(-3.44, 0, 0); e.rotation.z = PI * 0.5; add_child(e)


func allowed(p: Vector3) -> bool: return p.x < -0.45 or p.x > RW + 0.45


func next() -> Array:
	if finished: return ["n_drain", Vector3(-1.75, 0.55, PIPE + 0.2)]
	if birds.size() >= 8 or _flying > 0: return []
	return ["n_whistle", null] if birds.is_empty() else ["n_more", null]
