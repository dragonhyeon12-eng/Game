extends Place
## THE 0:37. Between one dream and the next. Whatever has grown where you've been grows here too.

const STEPS_Z := [-7.2, -6.7, -4.0, -3.2, -2.4, -1.6, 1.6, 2.4, 3.2, 4.0, 6.7, 7.2]
var speed := 15.0
var gone := 0.0
var _out: ShaderMaterial
var _views: Array = []
var _signs: Array = []
var _ends: Array = []
var _asked := false
var _hang: Array = []                    # the straps and the cards
var _bob: Array = []                     # four pendulums: {a: angle (across, along), v: how fast, was: a moment ago}
var _going := 15.0
var _joint := 0.0
var _time := 0.0
var _parts := {}
var _grass: Array = []                   # the floor's plants' materials
var night := false                       # the one after the last one: nobody's driving it, and nothing's on
var _held: Node3D                        # the lamp somebody's left on a seat
const DIM := 0.68                       # (enough to find the lamp by)
var _spark := 0.0


func build() -> void:
	start = Vector3(0, 0.02, 6.3); bounds = Rect2(-1.06, -7.6, 2.12, 15.2); under = "grass"; tune = "theme"; air = "train"; haze = Vector4(1.0, 0.86, 0.72, 0.003); film = {"key": 0.27, "bloom": 0.42, "low": Vector3(0.95, 0.99, 1.05), "mid": Vector3(1.0, 0.998, 0.985), "high": Vector3(1.03, 1.0, 0.94), "contrast": 1.06}
	var sun := Vector3(0.82, 0.42, 0.34).normalized()
	var w := PackedVector4Array()                                                          # the windows on the sunny side, and the ones in the doors
	for c in [[-7.0, 0.66], [-3.625, 0.835], [-1.775, 0.835], [1.775, 0.835], [3.625, 0.835], [7.0, 0.66]]: w.append(Vector4(c[0], 1.42, c[1], 0.42))
	for d in [-5.4, 0.0, 5.4]: for s in [-0.325, 0.325]: w.append(Vector4(d + s, 1.32, 0.165, 0.42))
	beams = {"open_at": w, "opens": w.size(), "holes_there": 1.0, "holes": Kit.pic("train_holes"), "gobo": Kit.pic("gobo"), "pane": Vector4(1, 0, 0, 1.42), "pane_at": Vector4(-8.0, 0.0, 1.0 / 16.0, 1.0 / 2.26), "air_lo": Vector3(-1.42, 0, -8), "air_hi": Vector3(1.42, 2.26, 8), "beam": Vector4(1.0, 0.86, 0.66, 0.29), "sun_day": sun, "sun_late": sun, "trees": 0.8}
	room = {"around": Kit.pic("train_pano"), "around2": Kit.pic("train_pano"), "taken_at": Vector3(0, 1.25, 0), "room_min": Vector3(-1.42, 0, -8), "room_max": Vector3(1.42, 2.26, 8)}
	motes = {"box": 4.5, "amount": 0.9, "colour": Vector3(1.0, 0.92, 0.78), "drift": Vector3(0.01, -0.010, 0.035)}
	night = Keep.night()
	if night: dark = DIM; tune = "drowned"; haze = Vector4(0.012, 0.016, 0.022, 0.010); vapour = {"body": Vector4(0.030, 0.25, 0.9, 0.8), "floor": 0.008, "own": Vector3(0.006, 0.008, 0.011), "drift": Vector3(0.0, 0.0, -0.25), "near": 0.4, "per": 2.8}; beams.beam = Vector4(0.5, 0.62, 0.8, 0.0); film = {"key": 0.24, "bloom": 0.6, "vignette": 0.52, "film": 0.45, "exposure": 1.9, "sat": 0.84, "low": Vector3(0.94, 1.0, 1.05), "high": Vector3(1.0, 1.0, 0.98)}; lamp = 1.0 if Keep.NIGHT[0] in Keep.done else 0.0
	var parts := model("train", {"shell": "train_shell", "fit": "train_fit"}, "", 0.80)
	for k in parts: parts[k].material_override.set_shader_parameter("brushed", 1.0); parts[k].material_override.set_shader_parameter("slats", Vector4(2.19, 0.312, 0.056, 1.0))
	_parts = parts; parts.fit.material_override.set_shader_parameter("weave", 1.0)
	_straps()
	sky({"top": Vector3(0.62, 0.74, 0.90), "middle": Vector3(0.86, 0.82, 0.86), "low": Vector3(1.0, 0.86, 0.76), "glow": 0.0, "disc": 0.0})
	var view := {"grain": Kit.grain(), "meadow": Kit.pic("meadow"), "trees8": Kit.pic("trees"), "cloud_a": Kit.pic("cloud_0"), "cloud_b": Kit.pic("cloud_2")}
	_out = Kit.mat("passing", view); _views = [_out]
	for s in [-1, 1]:
		var q := QuadMesh.new(); q.size = Vector2(18.0, 3.4); var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = _out; mi.rotation.y = PI * 0.5; mi.position = Vector3(s * 1.95, 1.3, 0); add_child(mi)
	for s in [-1, 1]:                                                                    # (behind the join over the doors)
		var b := BoxMesh.new(); b.size = Vector3(0.02, 0.22, 16.0); var mi := MeshInstance3D.new(); mi.mesh = b; mi.position = Vector3(s * 1.53, 1.99, 0); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.40, 0.36, 0.30); mi.material_override = m; add_child(mi)
	for s in [-1, 1]:
		var q := QuadMesh.new(); q.size = Vector2(3.4, 2.6); var mi := MeshInstance3D.new(); mi.mesh = q; var m := Kit.mat("passing", view.merged({"ahead": -float(s)})); _views.append(m); mi.material_override = m; mi.position = Vector3(0, 1.3, s * 8.3); add_child(mi)
	for s in [-1, 1]:                                                                    # (and round the end doors: their corners didn't quite meet the frame)
		for q in [[Vector3(-0.42, 1.0, 0), Vector3(0.16, 2.1, 0.01)], [Vector3(0.42, 1.0, 0), Vector3(0.16, 2.1, 0.01)], [Vector3(0, 2.0, 0), Vector3(0.9, 0.18, 0.01)], [Vector3(0, 0.02, 0), Vector3(0.9, 0.12, 0.01)]]:
			var b := BoxMesh.new(); b.size = q[1]; var mi := MeshInstance3D.new(); mi.mesh = b; mi.position = q[0] + Vector3(0, 0, s * 8.062); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.24, 0.18, 0.10); mi.material_override = m; add_child(mi)
	garden.light_map = load("res://places/train_plan.png"); garden.light_rect = Rect2(-1.6, -8.2, 3.2, 16.4); garden.gain = 1.0; garden.density = 0.7
	_meadow(Keep.grown()); var to := Keep.next_stop(); var first := not Keep.rode
	for v in _views: v.set_shader_parameter("flowers", 1.0 if to == "suburbia" and not first and not Keep.unlisted() else 0.0)
	if first: _people()
	for z in STEPS_Z:
		for s in [-1, 1]:
			if s > 0 and z > 6.0: continue                                              # (no bench in that bay)
			if _taken.any(func(p): return p.distance_to(Vector2(s, z)) < 0.5): continue
			seat(Vector3(s * 1.02, 1.12, z), s * PI * 0.5, Vector3(s * 0.45, 0.02, z), 1.35, -0.02)
	spot(Vector3(0, 1.2, -7.9), 2.0, _next_words, _off)["pull"] = 0.6
	if night:
		for v in _views: v.set_shader_parameter("night", 1.0)
		if lamp <= 0.0: _held = part_lamp(); _held.position = Vector3(-1.10, 0.505, 4.0); _held.rotation = Vector3(0, 1.25, 0); spot(Vector3(-1.05, 0.56, 4.0), 2.2, "lamp_get", _take, func(): return lamp <= 0.0)["pull"] = 0.4
	for v in _views: v.render_priority = 100               # last of all: most of it is behind the walls, and what can't be seen needn't be worked out
	_map(); words()


func begin() -> void:
	if main.woke != "": main.ui.say(main.woke, 2.2); main.woke = ""; return          # (something got you)
	var n := Keep.next_stop()
	if not Keep.rode: main.ui.say("train_0", 3.0)
	elif Keep.unlisted(): main.ui.say("train_7", 3.0)
	elif n == "": main.ui.say("end_5", 3.0)
	elif n in Keep.NIGHT: main.ui.say("night_2" if n == "late" else "night_%d" % mini(Keep.NIGHT.find(n), 1), 2.0)
	elif n in Keep.DEEP: main.ui.say("to_" + n, 3.0)
	else: main.ui.say("train_%d" % maxi(Keep.STOPS.find(n), 1), 3.0)


## The one time there's anybody else on it.
var crowd: Crowd = null
var _taken: Array = []                   # which seats somebody's in: (side, z)
func _people() -> void:
	crowd = Crowd.new(); add_child(crowd); crowd.setup(40, {"to_key": Vector3(0.82, 0.62, 0.34), "key": Vector3(0.40, 0.34, 0.24), "above": Vector3(0.62, 0.58, 0.54), "below": Vector3(0.40, 0.36, 0.33)}); var r := RandomNumberGenerator.new(); r.seed = 8
	for z in STEPS_Z:
		for s in [-1, 1]:
			if (s > 0 and z > 6.0) or r.randf() < 0.30: continue
			_taken.append(Vector2(s, z)); crowd.add(Vector3(s * 1.06, 0.0, z), s * PI * 0.5, Crowd.SIT_PHONE if r.randf() < 0.5 else Crowd.SIT)
	for q in [[1.02, 5.1, 1.2], [-1.05, 5.7, -1.7], [1.04, 0.3, 1.8], [-1.02, -0.3, -1.4], [-1.04, 0.35, -1.9], [1.03, -5.2, 1.3], [-1.05, -5.6, -1.2]]: crowd.add(Vector3(q[0], 0, q[1]), q[2], Crowd.PHONE if r.randf() < 0.6 else Crowd.STAND)
	for q in [[-0.50, 3.3, 1.5], [0.50, 1.9, -1.6], [-0.50, -2.3, 1.7], [0.50, -3.6, -1.5]]: crowd.add(Vector3(q[0], 0, q[1]), q[2], Crowd.HOLD)


func setup() -> void:
	super()
	if main.mode == "play": begin.call_deferred()


func _next_words() -> String:
	var n := Keep.next_stop()
	return Words.t("off_here") if Keep.unlisted() else Words.t("choose") if n == "" else Words.t("off") + Words.t(n)


func _off() -> void:
	if Keep.unlisted(): _unlisted()
	elif Keep.next_stop() == "": main.ui.choose(main.ride)
	else: main.ride(Keep.next_stop())


## After the seventh stop you sit down; and the train pulls in somewhere that isn't on the map.
func next() -> Array:
	return ["n_lamp_get", Vector3(-1.05, 0.7, 4.0)] if night and lamp <= 0.0 else _next()
func breathed(n: int) -> void:
	if Keep.unlisted() and n == 1 and not _asked:
		_asked = true; main.ui.say("end_0"); await get_tree().create_timer(7.0).timeout
		if is_inside_tree(): _unlisted()


func _unlisted() -> void: main.ride("station")


## A torch, left on in a seat: the only light there is.
func part_lamp() -> Node3D:
	var g := Node3D.new(); add_child(g); var m := MeshInstance3D.new(); m.mesh = Real.shelf_mesh("night", "torch") if ResourceLoader.exists("res://places/m_night.png") else null; g.add_child(m)
	if m.mesh: m.material_override = Kit.mat("model", {"coat": Kit.pic("m_night"), "relief": Kit.pic("m_night_relief"), "grain": Kit.grain(), "lit": 0.0, "shine": 0.0, "key": Vector3(0.10, 0.09, 0.08), "above": Vector3(0.16, 0.15, 0.14), "below": Vector3(0.10, 0.09, 0.08)})
	var h := glow(Vector3.ZERO, 0.30, Vector3(1.0, 0.86, 0.60), 0.55); h.reparent(g); h.position = Vector3(0, 0.02, 0.13); return g


func _take() -> void: lamp = 1.0; _spark = 1.2; _held.visible = false; main.sound.play("click", -4.0); main.ui.say("night_lamp", 0.6)


## While it lies there it lights what's in front of it.
func _hold(delta: float) -> void:
	if _held and _held.visible:
		var f := _held.global_basis.z; RenderingServer.global_shader_parameter_set("torch", Vector4(_held.position.x + f.x * 0.10, _held.position.y + 0.05, _held.position.z + f.z * 0.10, 0.75 + 0.25 * signf(sin(_time * 7.0) + sin(_time * 11.3) + 1.55))); RenderingServer.global_shader_parameter_set("torch_way", Vector4(f.x, f.y + 0.12, f.z, dark).normalized() * Vector4(1, 1, 1, 0) + Vector4(0, 0, 0, dark)); return
	super(delta)


func tick(delta: float) -> void:
	if night: _dead(delta)
	speed = lerpf(speed, 0.0 if main.busy else 15.0, 1.0 - exp(-delta * 1.1)); gone += speed * delta; RenderingServer.global_shader_parameter_set("gone", gone)
	for m in _views: m.set_shader_parameter("speed_", speed)
	_swing(delta)
	var w: Vector3 = main.walker.position
	if crowd: crowd.step(minf(delta, 0.05), w)
	for m in _grass: m.set_shader_parameter("you", Vector4(w.x, w.y, w.z, 0.36))


## Now and then the lamps along the roof try to come on; and what goes past outside isn't a meadow.
var _try := 9.0
func _dead(delta: float) -> void:
	_try -= delta; _spark = maxf(0.0, _spark - delta)
	if _try < 0.0: _try = randf_range(11.0, 24.0); _spark = 0.7; main.sound.play("lamp_out", -15.0, randf_range(1.1, 1.4))
	dark = DIM if _spark <= 0.0 else (0.36 if fposmod(_spark * 9.0, 1.0) < 0.35 else DIM)


## A handle: a loop of webbing over the rail, a buckle, a rounded triangle to hold.
func _strap() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tube := func(pts: Array, r: Vector2, sides: int, c: Color, closed: bool):
		var n := pts.size(); var rings := []
		for i in n:
			var a: Vector3 = pts[(i - 1 + n) % n] if closed or i > 0 else pts[i]; var b: Vector3 = pts[(i + 1) % n] if closed or i < n - 1 else pts[i]
			var t := (b - a).normalized(); var u := Vector3.RIGHT; var w := t.cross(u).normalized(); var ring := []
			for k in sides: var q := TAU * (k + 0.5) / sides; var d := u * cos(q) * r.x + w * sin(q) * r.y; ring.append([pts[i] + d, (u * cos(q) / r.x + w * sin(q) / r.y).normalized()])
			rings.append(ring)
		st.set_color(c)
		for i in (n if closed else n - 1):
			for k in sides:
				var a = rings[i][k]; var b = rings[i][(k + 1) % sides]; var e = rings[(i + 1) % n][(k + 1) % sides]; var f = rings[(i + 1) % n][k]
				for v in [a, b, e, a, e, f]: st.set_normal(v[1]); st.add_vertex(v[0])
	var over := []; for i in 7: var q := PI * i / 6.0; over.append(Vector3(0, sin(q) * 0.0215, cos(q) * 0.0215))
	over.push_front(Vector3(0, -0.165, 0.006)); over.append(Vector3(0, -0.165, -0.006)); tube.call(over, Vector2(0.0135, 0.0022), 4, Color(0.13, 0.13, 0.14, 0.15), false)
	tube.call([Vector3(0, -0.128, 0), Vector3(0, -0.132, 0), Vector3(0, -0.150, 0), Vector3(0, -0.154, 0)], Vector2(0.0175, 0.0135), 10, Color(0.80, 0.79, 0.76, 1.0), false)
	var grip := []; var c := [Vector2(0, -0.172), Vector2(-0.066, -0.282), Vector2(0.066, -0.282)]
	for i in 3:                         # (each corner turned with a few steps)
		var p: Vector2 = c[i]; var from: Vector2 = (c[(i + 2) % 3] - p).normalized(); var to: Vector2 = (c[(i + 1) % 3] - p).normalized(); var k := 0.028
		for j in 4: var t := j / 3.0; var e: Vector2 = (p + from * k).lerp(p, t).lerp(p.lerp(p + to * k, t), t); grip.append(Vector3(0, e.y, e.x))
	tube.call(grip, Vector2(0.0085, 0.0085), 7, Color(0.42, 0.65, 0.73, 0.8), true)
	return st.commit()


func _straps() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 37; var at := []
	for i in 24:
		var z := -7.4 + i * 0.64
		if minf(minf(absf(z), absf(z - 5.4)), absf(z + 5.4)) < 0.75: continue
		for s in [-1, 1]:
			if [i, s] != [9, 1] and [i, s] != [17, -1]: at.append(Vector3(s * 0.66, 2.0, z + rng.randf_range(-0.05, 0.05)))          # (two have been lost)
	var turns := func(n: int) -> Color: return Color(rng.randi() % 4, rng.randf_range(0.82, 1.15), n, 0)
	_hung(_strap(), at, turns, {})
	var card := SurfaceTool.new(); card.begin(Mesh.PRIMITIVE_TRIANGLES); card.set_normal(Vector3.BACK)          # a card in a rail, on two wires
	var face := func(x0: float, y0: float, x1: float, y1: float, c: Color):
		card.set_color(c)
		for v in [[x0, y0, 0, 0], [x1, y0, 1, 0], [x1, y1, 1, 1], [x0, y0, 0, 0], [x1, y1, 1, 1], [x0, y1, 0, 1]]: card.set_uv(Vector2(v[2], v[3])); card.add_vertex(Vector3(v[0], v[1], 0))
	face.call(-0.17, -0.055, 0.17, -0.315, Color.WHITE); face.call(-0.175, -0.040, 0.175, -0.058, Color(0, 0, 0, 1)); face.call(-0.140, 0.0, -0.136, -0.045, Color(0, 0, 0, 1)); face.call(0.136, 0.0, 0.140, -0.045, Color(0, 0, 0, 1))
	var spots_ := []
	for z in [-5.4, -2.7, 2.7, 5.4]: for s in [-1, 1]: spots_.append(Vector3(s * 0.42, 2.255, z))
	_hung(card.commit(), spots_, turns, {"card": 1.0, "prints": _deck()})
	for i in 4: _bob.append({"a": Vector2(0.01 * i, 0), "v": Vector2.ZERO, "was": Vector2.ZERO})


## The adverts. First one of them is a photograph of the pink house; then all of them are of places you've been; then every one's the same empty station.
func _deck() -> Texture2D:
	var n := Keep.next_stop(); var i := Keep.DEEP.find(n); var more := Kit.pic("train_cards2")
	if i < 1 or more == null: return Kit.pic("train_cards")
	var a := Kit.pic("train_cards").get_image(); var c := more.get_image(); a.convert(Image.FORMAT_RGB8); c.convert(Image.FORMAT_RGB8); a.clear_mipmaps(); c.clear_mipmaps(); var s := Vector2i(a.get_width() / 4, a.get_height() / 2)
	for q in [[], [[2, 0]], [[2, 0], [7, 1], [4, 1], [0, 0]], [[2, 0], [7, 1], [4, 2], [0, 2], [5, 1]], [[0, 4], [1, 5], [2, 4], [3, 5], [4, 4], [5, 5], [6, 4], [7, 5]]][i]: a.blit_rect(c, Rect2i(Vector2i(q[1] % 4, q[1] / 4) * s, s), Vector2i(q[0] % 4, q[0] / 4) * s)
	a.generate_mipmaps(); return ImageTexture.create_from_image(a)


func _hung(mesh: Mesh, at: Array, which: Callable, values: Dictionary) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at[i])); mm.set_instance_color(i, Color.WHITE.darkened(fmod(i * 0.37, 0.16))); mm.set_instance_custom_data(i, which.call(i))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Kit.mat("swing", values); mi.custom_aabb = AABB(Vector3(-1.2, 1.5, -8), Vector3(2.4, 1.0, 16)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); _hang.append(mi.material_override)


## What the track does to the carriage does it to everything that hangs: long bends, a sway from side to side, a knock at every joint in the
## rail, and a push when it slows or pulls away.
func _swing(delta: float) -> void:
	var dt := minf(delta, 0.05); _time += dt; var k := clampf(speed / 15.0, 0.0, 1.0); var push := (speed - _going) / maxf(delta, 0.001); _going = speed
	var acc := Vector2(sin(gone * 0.021) * 0.42 + sin(gone * 0.36) * 0.34 + sin(gone * 0.227 + 1.0) * 0.28, sin(gone * 0.29 + 2.0) * 0.22 + sin(gone * 0.171) * 0.14) * k
	_joint += speed * dt
	var knock := Vector2.ZERO
	if _joint > 25.0: _joint -= 25.0; knock = Vector2(randf_range(-0.22, 0.22), randf_range(0.10, 0.26)) * k
	acc.y += clampf(push, -6.0, 6.0) * 0.28
	var calm := 0.25 if main.lens and main.lens._still else 1.0; var out := PackedVector4Array()
	for i in _bob.size():
		var b: Dictionary = _bob[i]; var long := 0.235 + i * 0.022; b.v += knock * (0.8 + i * 0.13)
		for j in 2: b.v += (-b.a * 9.8 / long - b.v * 0.95 - acc / long) * dt * 0.5; b.a += b.v * dt * 0.5
		b.a = b.a.limit_length(0.6); b.was = b.was.lerp(b.a, 1.0 - exp(-dt * 16.0)); out.append(Vector4(b.a.x, b.a.y, b.was.x, b.was.y) * calm)
	for m in _hang: m.set_shader_parameter("sway", out)


## Can something grow here? -> how tall it may get (0: no). Under the benches it's short and dark; there's a trunk in the bay without one.
func _room_for(x: float, z: float) -> float:
	if absf(z) < 0.72 or absf(absf(z) - 5.4) < 0.72: return 1.0 if absf(x) < 1.36 else 0.0          # by the doors it goes right up to them
	if x > 0.0 and z > 6.25: return 0.0 if absf(x) > 1.36 or (absf(x - 1.09) < 0.27 and absf(z - 7.10) < 0.47) else 1.0
	return 1.0 if absf(x) < 0.84 else 0.45 if absf(x) < 1.02 else 0.0


## The floor's grass: the more dreams, the more of it. It comes in from the walls and doors in clumps, stays low where people walk, and grows
## round whatever's in its way. What it covers, and how much light its neighbours leave it, is worked out here, once.
func _meadow(k: float) -> void:
	for n in get_tree().get_nodes_in_group("meadow"): n.queue_free()
	_grass.clear()
	var rng := RandomNumberGenerator.new(); rng.seed = 47; var kinds := Kit.kinds(); const CELL := 0.08; const NX := 36; const NZ := 200
	var green := [Color(0.20, 0.31, 0.09), Color(0.62, 0.78, 0.27)]; var over := PackedFloat32Array(); over.resize(NX * NZ); var plants := []
	var sets := [[Kit.tuft(7, 0.40, 0.06, 0.013, 3, 91, green), 3600, [Color(1, 1, 1), Color(1.06, 1.0, 0.86), Color(0.90, 0.98, 0.92), Color(1.16, 1.02, 0.70)], 0.0], [Kit.tuft(6, 0.24, 0.07, 0.012, 2, 92, green), 2600, [Color(1, 1, 1), Color(1.08, 1.02, 0.84), Color(0.84, 0.94, 0.90)], 0.0],
		[kinds[0][0], 760, kinds[0][1], 0.05], [kinds[1][0], 220, kinds[1][1], 0.35], [kinds[2][0], 170, kinds[2][1], 0.45], [kinds[3][0], 150, kinds[3][1], 0.60], [kinds[4][0], 90, kinds[4][1], 0.75]]
	var poles := []
	for q in [-6.25, -4.55, -0.85, 0.85, 4.55, 6.25]: for s in [-0.82, 0.82]: poles.append(Vector2(s, q))
	for i in sets.size():
		var mine := []; plants.append(mine)
		for j in sets[i][1]:
			var x := rng.randf_range(-1.36, 1.36); var z := rng.randf_range(-7.85, 7.85); var turn := rng.randf() * TAU; var size := rng.randf_range(0.70, 1.20); var pick := rng.randi(); var r := rng.randf(); var r2 := rng.randf()
			var tall := _room_for(x, z)
			if tall <= 0.0: continue
			var bay := absf(z) < 0.72 or absf(absf(z) - 5.4) < 0.72 or (x > 0.0 and z > 6.25)
			var edge := minf(absf(x) / (1.36 if bay else 0.86), 1.0)
			var drift := 0.5 + 0.5 * sin(z * 1.35 + sin(x * 2.1) * 1.5) * cos(z * 0.55 + 1.0); var clump := 0.5 + 0.5 * sin(x * 7.3 + 2.0 * sin(z * 3.1)) * sin(z * 6.1 + 1.6 * sin(x * 4.3 + 1.0))
			if (1.0 - edge) * 0.34 + drift * 0.26 + (1.0 - clump) * 0.20 + r * 0.24 > k * 0.98 + 0.06 - sets[i][3] * 0.55: continue
			if tall < 1.0 and r2 < 0.45: continue
			var trod := smoothstep(0.34, 0.14, absf(x - 0.13 * sin(z * 0.8 + 1.0)))                      # where everybody walks: a path that isn't quite straight
			if r2 < trod * 0.40: continue
			size *= lerpf(0.72, 1.28, clump) * lerpf(0.86, 1.12, drift) * lerpf(1.0, 0.58, trod) * (tall if i != 1 else minf(tall * 1.5, 1.0))
			var lean := Vector2(rng.randf_range(-0.10, 0.10), rng.randf_range(-0.10, 0.10)); lean.y += (r2 - 0.5) * trod * 1.3          # (trodden: lying one way or the other)
			if not bay and absf(x) > 0.66: lean.x -= signf(x) * smoothstep(0.66, 0.86, absf(x)) * 0.42 * (1.0 if tall == 1.0 else 0.2)          # the bench hangs over it: it comes out for the light
			if bay and absf(x) > 1.20: lean.x -= signf(x) * 0.22
			for q in poles:
				var o: Vector2 = Vector2(x, z) - q; var d := o.length()
				if d < 0.17: lean += o / maxf(d, 0.02) * (0.17 - d) * 3.2
			if i > 1: lean += Vector2(0.20, 0.08)                                                          # flowers face the sun
			mine.append([x, z, turn, size, pick, lean])
			var a := size * (0.30 if i == 0 else 0.24 if i == 1 else 0.10); var gx := (x + 1.44) / CELL - 0.5; var gz := (z + 8.0) / CELL - 0.5; var ix := int(gx); var iz := int(gz); var fx := gx - ix; var fz := gz - iz
			for e in [[0, 0, (1.0 - fx) * (1.0 - fz)], [1, 0, fx * (1.0 - fz)], [0, 1, (1.0 - fx) * fz], [1, 1, fx * fz]]:
				if ix + e[0] < NX and iz + e[1] < NZ: over[(iz + e[1]) * NX + ix + e[0]] += a * e[2]
	var how := func(x: float, z: float) -> float: return minf(over[clampi(int((z + 8.0) / CELL), 0, NZ - 1) * NX + clampi(int((x + 1.44) / CELL), 0, NX - 1)], 1.0)
	for i in sets.size():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = sets[i][0]; mm.instance_count = plants[i].size()
		for n in plants[i].size():
			var q: Array = plants[i][n]; var p := Vector3(q[0], 0.0, q[1]); var c: Color = sets[i][2][q[4] % sets[i][2].size()]; var l := garden.light_at(p); var h: float = q[3] * (1.0 if i < 2 else 1.12)
			var b := Basis(Vector3(h, 0, 0), Vector3(q[5].x * h, h * (1.0 - 0.32 * minf(q[5].length(), 1.0)), q[5].y * h), Vector3(0, 0, h)) * Basis(Vector3.UP, q[2])
			var dark := clampf(how.call(q[0], q[1]) * 0.55 + how.call(q[0] + 0.12, q[1] + 0.05) * 0.60, 0.0, 1.0)          # its neighbours, most of all the ones between it and the window
			mm.set_instance_transform(n, Transform3D(b, p)); mm.set_instance_color(n, Color(l.r, l.g, l.b, lerpf(0.95, 0.30, dark) if i < 2 else 1.0)); mm.set_instance_custom_data(n, Color(c.r, c.g, c.b, -10.0))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Kit.mat("sprout", {"wind": 1.25, "now": 0.0}); mi.custom_aabb = AABB(Vector3(-2, 0, -8.5), Vector3(4, 1.5, 17)); mi.add_to_group("meadow"); add_child(mi); share(mi); _grass.append(mi.material_override)
	var bytes := PackedByteArray(); bytes.resize(NX * NZ)
	for i in over.size(): bytes[i] = int(minf(over[i], 1.0) * 255.0)
	var map := ImageTexture.create_from_image(Image.create_from_data(NX, NZ, false, Image.FORMAT_R8, bytes))
	for n in _parts: var m: ShaderMaterial = _parts[n].material_override; m.set_shader_parameter("cover", map); m.set_shader_parameter("cover_at", Vector4(-1.44, -8.0, 1.0 / (CELL * NX), 1.0 / (CELL * NZ)))


## The line map over the windows, and the sign over each end door.
func _map() -> void:
	for s in [-1, 1]:
		for z in [-2.7, 2.7]:
			if s > 0 and z > 0: continue
			for i in Keep.STOPS.size():
				var l := _label(0.00088, 40, Color(0.22, 0.17, 0.21)); l.position = Vector3(s * 1.405, 1.956, z + s * (i - (Keep.STOPS.size() - 1) * 0.5) * 0.5); l.rotation.y = -s * PI * 0.5; _signs.append([l, Keep.STOPS[i]])
				var d := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = 0.011; q.height = 0.022; q.radial_segments = 10; q.rings = 5; d.mesh = q; d.position = Vector3(s * 1.408, 1.915, z + s * (i - (Keep.STOPS.size() - 1) * 0.5) * 0.5); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.93, 0.66, 0.16) if Keep.STOPS[i] in Keep.done else Color(0.62, 0.60, 0.58); d.material_override = m; add_child(d)
			var line := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.004, 0.005, (Keep.STOPS.size() - 1) * 0.5); line.mesh = b; line.position = Vector3(s * 1.410, 1.915, z); var lm := StandardMaterial3D.new(); lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lm.albedo_color = Color(0.70, 0.67, 0.64); line.material_override = lm; add_child(line)
	for s in [-1, 1]: var l := _label(0.0011, 64, Color(1.0, 0.72, 0.30)); l.position = Vector3(0, 2.09, s * 7.93); l.rotation.y = 0.0 if s < 0 else PI; _ends.append(l)


func _label(size: float, px: int, c: Color) -> Label3D:
	var l := Label3D.new(); l.font = main.ui.font; l.font_size = px; l.pixel_size = size; l.modulate = c; l.outline_size = 0; l.double_sided = false; l.shaded = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; add_child(l); return l


func words() -> void:
	for s in _signs: s[0].text = Words.t(s[1])
	var n := Keep.next_stop()
	for l in _ends: _sign(l, Words.t("next") + "\n·  ·  ·" if Keep.unlisted() else Words.t("train") if n == "" else Words.t("next") + "\n" + Words.t(n))


func _sign(l: Label3D, s: String) -> void:
	l.text = s; l.line_spacing = -14.0; var most := 0
	for q in s.split("\n"): most = maxi(most, q.length())
	l.pixel_size = minf(0.050 if s.contains("\n") else 0.075, 0.55 / maxf(most * (0.92 if Keep.lang == "ko" else 0.50), 1.0)) / 64.0


func allowed(p: Vector3) -> bool: return absf(p.z) < 7.8 and absf(p.x) < 1.36
func foot_of(p: Vector3) -> Vector3: return Vector3(p.x * 0.6, 0.0, p.z)


func _next() -> Array:
	if Keep.unlisted(): return ["n_end", null]
	return ["n_off", Vector3(0, 1.3, -7.85)] if Keep.next_stop() != "" else []


func got_up() -> void: if Keep.unlisted() and main.count < 1: main.ui.say("n_soon")
