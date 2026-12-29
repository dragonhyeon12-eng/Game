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


func build() -> void:
	var sun := Vector3(0.46, 0.78, 0.42).normalized(); tune = "verge"; air = "summer"; under = "stone"; haze = Vector4(0.60, 0.80, 0.98, 0.0022); bed = 2
	field = Field.new(); add_child(field); field.setup("verge", sun, Vector4(-2.0, PIPE + 0.35, 2.1, 1.9), HUE, 0.62, 0.55, 0.70); field.footing(Rect2(-22, -64, 38, 82))
	var parts := model("verge", {"road": "verge_road", "ground": "verge_ground"}); parts.ground.material_override = Kit.mat("ground_pipe", {"day": Kit.pic("verge_ground"), "grain": Kit.grain(), "gain": HUE, "rich": 0.70, "pipe": Vector4(-3.7, 0.40, PIPE + 0.15, 0.56)})
	sky({"top": Vector3(0.15, 0.34, 0.76), "middle": Vector3(0.33, 0.57, 0.90), "low": Vector3(0.62, 0.82, 0.98), "sun": sun, "glow": 0.25, "disc": 0.4})
	cloud(1, Vector3(-130, 190, -420), 34, Vector3.ONE, Vector3.ONE, 0.95)
	start = Vector3(3.9, 0.05, 6.0); start_yaw = 0.12; bounds = Rect2(-16, -58, 28, 70); garden.light = Color(1.02, 1.0, 0.94)
	_string()
	_here = spot(Vector3.ZERO, 99.0, "whistle", _whistle, func(): return birds.size() < 8 and _flying == 0)
	spot(Vector3(-1.5, 0.5, PIPE + 0.2), 2.8, "crawl", func(): main.ride("train"), func(): return finished)
	_glow = glow(Vector3(-3.3, 0.45, PIPE + 0.15), 0.01, Vector3(1.0, 0.88, 0.62), 0.9)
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
	main.ui.say("verge_3", 0.4); finish(); create_tween().tween_property(_glow, "scale", Vector3.ONE * 2.6, 4.0); main.ui.say("verge_4", 2.0)


func finish() -> void:
	if finished: return
	finished = true; main.visited(id)


func breathed(n: int) -> void: if n == 2: main.ui.say("verge_sit")
## (on the road too: up through the cracks)
func _where(p: Vector3) -> Variant:
	if p.x > -0.3 and p.x < RW + 0.3: return Vector3(p.x, -0.012, p.z) if randf() < 0.7 else null
	return super(p)


func allowed(p: Vector3) -> bool: return p.x < -0.45 or p.x > RW + 0.45
