extends Place
## THE 0:37. Between one dream and the next. Whatever has grown where you've been grows here too.

const STEPS_Z := [-7.2, -6.7, -4.0, -3.2, -2.4, -1.6, 1.6, 2.4, 3.2, 4.0, 6.7, 7.2]
var speed := 15.0
var gone := 0.0
var _out: ShaderMaterial
var _signs: Array = []
var _ends: Array = []
var _asked := false


func build() -> void:
	start = Vector3(0, 0.02, 6.3); bounds = Rect2(-1.06, -7.6, 2.12, 15.2); under = "grass"; tune = "theme"; air = "train"; haze = Vector4(1.0, 0.86, 0.72, 0.006)
	var sun := Vector3(0.82, 0.42, 0.34).normalized()
	var w := PackedVector4Array()                                                          # the windows on the sunny side, and the ones in the doors
	for c in [[-7.0, 0.66], [-3.625, 0.835], [-1.775, 0.835], [1.775, 0.835], [3.625, 0.835], [7.0, 0.66]]: w.append(Vector4(c[0], 1.42, c[1], 0.42))
	for d in [-5.4, 0.0, 5.4]: for s in [-0.325, 0.325]: w.append(Vector4(d + s, 1.32, 0.165, 0.42))
	beams = {"open_at": w, "opens": w.size(), "holes_there": 1.0, "holes": Kit.pic("train_holes"), "gobo": Kit.pic("gobo"), "pane": Vector4(1, 0, 0, 1.42), "pane_at": Vector4(-8.0, 0.0, 1.0 / 16.0, 1.0 / 2.26), "air_lo": Vector3(-1.42, 0, -8), "air_hi": Vector3(1.42, 2.26, 8), "beam": Vector4(1.0, 0.86, 0.66, 0.46), "sun_day": sun, "sun_late": sun, "trees": 0.8}
	room = {"around": Kit.pic("train_pano"), "around2": Kit.pic("train_pano"), "taken_at": Vector3(0, 1.25, 0), "room_min": Vector3(-1.42, 0, -8), "room_max": Vector3(1.42, 2.26, 8)}
	motes = {"box": 4.5, "amount": 0.9, "colour": Vector3(1.0, 0.92, 0.78), "drift": Vector3(0.01, -0.010, 0.035)}
	model("train", {"shell": "train_shell", "fit": "train_fit"}, "", 0.80)
	sky({"top": Vector3(0.62, 0.74, 0.90), "middle": Vector3(0.86, 0.82, 0.86), "low": Vector3(1.0, 0.86, 0.76), "glow": 0.0, "disc": 0.0})
	_out = Kit.mat("passing", {"grain": Kit.grain()})
	for s in [-1, 1]:
		var q := QuadMesh.new(); q.size = Vector2(18.0, 3.4); var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = _out; mi.rotation.y = PI * 0.5; mi.position = Vector3(s * 1.95, 1.3, 0); add_child(mi)
	for s in [-1, 1]:                                                                    # (behind the join over the doors)
		var b := BoxMesh.new(); b.size = Vector3(0.02, 0.22, 16.0); var mi := MeshInstance3D.new(); mi.mesh = b; mi.position = Vector3(s * 1.53, 1.99, 0); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.40, 0.36, 0.30); mi.material_override = m; add_child(mi)
	for s in [-1, 1]:
		var q := QuadMesh.new(); q.size = Vector2(3.4, 2.6); var mi := MeshInstance3D.new(); mi.mesh = q; var m := Kit.mat("passing", {"grain": Kit.grain(), "ahead": -float(s)}); mi.material_override = m; mi.position = Vector3(0, 1.3, s * 8.3); add_child(mi)
	garden.light_map = load("res://places/train_plan.png"); garden.light_rect = Rect2(-1.6, -8.2, 3.2, 16.4); garden.gain = 1.0; garden.density = 0.7
	_meadow(Keep.grown())
	for z in STEPS_Z:
		for s in [-1, 1]: seat(Vector3(s * 1.02, 1.12, z), s * PI * 0.5, Vector3(s * 0.45, 0.02, z), 1.35, -0.02)
	spot(Vector3(0, 1.2, -7.9), 2.0, _next_words, _off)["pull"] = 0.6
	_map(); words()


func begin() -> void:
	if Keep.done.size() < Keep.STOPS.size(): main.ui.say("train_%d" % Keep.done.size(), 3.0)
	elif not Keep.ended: main.ui.say("end_0", 3.0)
	else: main.ui.say("end_5", 3.0)


func setup() -> void:
	super()
	if main.mode == "play": begin.call_deferred()


func _next_words() -> String:
	var n := Keep.next_stop()
	return Words.t("choose") if n == "" else Words.t("off") + Words.t(n)


func _off() -> void:
	if Keep.next_stop() == "": main.ui.choose(main.ride)
	else: main.ride(Keep.next_stop())


func breathed(n: int) -> void:
	if Keep.next_stop() == "" and not Keep.ended and n == 3 and not _asked:
		_asked = true; await main.finale(); _meadow(1.0)


func tick(delta: float) -> void:
	speed = lerpf(speed, 0.0 if main.busy else 15.0, 1.0 - exp(-delta * 1.1)); gone += speed * delta; RenderingServer.global_shader_parameter_set("gone", gone)


## The floor's grass: the more dreams, the more of it. It comes in from the walls and doors, and thins where you walk (a little).
func _meadow(k: float) -> void:
	for n in get_tree().get_nodes_in_group("meadow"): n.queue_free()
	var rng := RandomNumberGenerator.new(); rng.seed = 47; var kinds := Kit.kinds()
	var green := [Color(0.20, 0.31, 0.09), Color(0.62, 0.78, 0.27)]
	var sets := [[Kit.tuft(7, 0.40, 0.06, 0.013, 3, 91, green), 3600, [Color(1, 1, 1), Color(1.06, 1.0, 0.86), Color(0.90, 0.98, 0.92)], 0.0], [Kit.tuft(6, 0.24, 0.07, 0.012, 2, 92, green), 2600, [Color(1, 1, 1), Color(1.08, 1.02, 0.84)], 0.0],
		[kinds[0][0], 760, kinds[0][1], 0.05], [kinds[1][0], 220, kinds[1][1], 0.35], [kinds[2][0], 170, kinds[2][1], 0.45], [kinds[3][0], 150, kinds[3][1], 0.60], [kinds[4][0], 90, kinds[4][1], 0.75]]
	for i in sets.size():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = sets[i][0]; mm.instance_count = sets[i][1]; var n := 0
		for j in sets[i][1]:
			var x := rng.randf_range(-1.36, 1.36); var z := rng.randf_range(-7.85, 7.85); var turn := rng.randf() * TAU; var size := rng.randf_range(0.70, 1.20); var pick := rng.randi(); var r := rng.randf()
			var bay := absf(z) < 0.72 or absf(absf(z) - 5.4) < 0.72             # by the doors it goes right up to them; elsewhere there are benches
			if not bay and absf(x) > 0.86: continue
			var edge := absf(x) / (1.36 if bay else 0.86)
			var drift := 0.5 + 0.5 * sin(z * 1.35 + sin(x * 2.1) * 1.5) * cos(z * 0.55 + 1.0)
			if (1.0 - edge) * 0.42 + drift * 0.30 + r * 0.28 > k * 0.98 + 0.06 - sets[i][3] * 0.55: continue
			if absf(x) < 0.30: size *= 0.72
			var c: Color = sets[i][2][pick % sets[i][2].size()]; var p := Vector3(x, 0.0, z); var l := garden.light_at(p)
			mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size * (1.0 if i < 2 else 1.12)), p)); mm.set_instance_color(n, Color(l.r, l.g, l.b, 1)); mm.set_instance_custom_data(n, Color(c.r, c.g, c.b, -10.0)); n += 1
		mm.visible_instance_count = n
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Kit.mat("sprout", {"wind": 1.25, "now": 0.0}); mi.custom_aabb = AABB(Vector3(-2, 0, -8.5), Vector3(4, 1.5, 17)); mi.add_to_group("meadow"); add_child(mi); share(mi)


## The line map over the windows, and the sign over each end door.
func _map() -> void:
	for s in [-1, 1]:
		for z in [-2.7, 2.7]:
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
	for l in _ends: _sign(l, Words.t("train") if n == "" else Words.t("next") + "\n" + Words.t(n))


func _sign(l: Label3D, s: String) -> void:
	l.text = s; l.line_spacing = -14.0; var most := 0
	for q in s.split("\n"): most = maxi(most, q.length())
	l.pixel_size = minf(0.050 if s.contains("\n") else 0.075, 0.55 / maxf(most * (0.92 if Keep.lang == "ko" else 0.50), 1.0)) / 64.0


func allowed(p: Vector3) -> bool: return absf(p.z) < 7.8 and absf(p.x) < 1.36
func foot_of(p: Vector3) -> Vector3: return Vector3(p.x * 0.6, 0.0, p.z)


func next() -> Array:
	if Keep.next_stop() != "": return ["n_off", Vector3(0, 1.3, -7.85)]
	return [] if Keep.ended else ["n_end", null]


func got_up() -> void: if Keep.next_stop() == "" and not Keep.ended and main.count in [1, 2]: main.ui.say("n_soon")
