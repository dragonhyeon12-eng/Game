extends Place
## THE TERRACE: two chairs, hot tea, one tree on its own round lawn, and an evening in no hurry.

const TREE := Vector3(-1.0, 3.75, -13.0)
var poured := false
var pot: MeshInstance3D
var _steam: Array = []
var _t := 0.0


func build() -> void:
	_ribs()
	tune = "terrace"; air = "shore"; under = "stone"; haze = Vector4(0.99, 0.84, 0.76, 0.0016); bed = 5; dusk_time = 34.0
	beams = {"beam": Vector4(1.0, 0.82, 0.58, 0.0), "sun_day": Vector3(0.88, 0.17, 0.42).normalized(), "sun_late": Vector3(0.93, 0.06, 0.36).normalized()}
	room = {"around": Kit.pic("terrace_pano"), "around2": Kit.later("terrace_pano", "_late"), "taken_at": Vector3(0.4, 1.4, -1.0), "room_min": Vector3(-40, -0.05, -50), "room_max": Vector3(40, 30, 40)}
	motes = {"box": 7.0, "amount": 0.55, "open": 1.0, "colour": Vector3(1.0, 0.84, 0.66), "drift": Vector3(-0.05, 0.01, 0.03)}
	sunny = Vector4(0.88, 0.17, 0.42, 0.5); sunny_late = Vector4(0.93, 0.055, 0.36, 0.7)
	model("terrace", {"rest": "terrace_rest", "floor": "terrace_floor", "palm": "terrace_palm"}, "_late", 0.86, 0.72)
	var sun := Vector3(0.88, 0.17, 0.42).normalized(); var late := Vector3(0.93, 0.055, 0.36).normalized()
	sky({"top": Vector3(0.50, 0.62, 0.80), "middle": Vector3(0.80, 0.80, 0.84), "low": Vector3(1.0, 0.86, 0.74), "top2": Vector3(0.34, 0.36, 0.60), "middle2": Vector3(0.72, 0.52, 0.66), "low2": Vector3(1.0, 0.66, 0.54), "sun": sun, "sun2": late, "sun_colour": Vector3(1.0, 0.80, 0.54), "glow": 0.65, "disc": 1.0, "wisp": Kit.grain(), "wisps": 0.5, "stars": 0.25})
	for c in [[0, Vector3(-260, 66, -520), 150], [2, Vector3(160, 50, -560), 170], [3, Vector3(560, 60, -120), 200], [1, Vector3(470, 96, 330), 170]]: cloud(c[0], c[1], c[2], Vector3(1.0, 0.92, 0.88), Vector3(0.92, 0.60, 0.62), 0.7)
	var sea := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2400, 2400); sea.mesh = pm; sea.position = Vector3(0, -0.45, 0); add_child(sea)
	sea.material_override = Kit.mat("sea", {"ripples": Kit.ripples(), "deep": Vector3(0.48, 0.62, 0.66), "far_c": Vector3(0.98, 0.86, 0.78), "deep2": Vector3(0.36, 0.36, 0.52), "far2": Vector3(0.94, 0.66, 0.62), "sun": sun, "sun2": late, "sun_colour": Vector3(1.0, 0.80, 0.56), "scale": 0.24})
	start = Vector3(1.0, 0.02, 3.6); start_yaw = 0.10; bounds = Rect2(-7.7, -16.7, 11.2, 21.4); garden.light_map = load("res://places/terrace_plan.png"); garden.light_rect = Rect2(-8, -17, 12, 22); garden.evening = Vector3(0.92, 0.66, 0.70)
	_blossom(sun)
	pot = thing("common", "teapot", {"to_key": sun, "key": Vector3(0.62, 0.42, 0.28), "above": Vector3(0.74, 0.66, 0.66), "below": Vector3(0.58, 0.46, 0.42)}); pot.position = Vector3(-0.50, 0.4425, -2.06); pot.rotation.y = 0.8
	for p in [Vector3(-0.58, 0.56, -2.30), Vector3(-0.36, 0.56, -2.08)]: for i in 3: var g := glow(p, 0.05, Vector3(1.0, 0.94, 0.88), 0.0); _steam.append([g, p, i])
	spot(Vector3(-0.45, 0.55, -2.2), 1.7, "tea", _pour, func(): return not poured)
	for c in [[Vector3(-1.75, 0, -1.7), 128.0], [Vector3(-1.15, 0, -3.0), 150.0]]:
		var yaw := deg_to_rad(c[1] - 180.0); var f := Vector3(-sin(yaw), 0, -cos(yaw)); seat(c[0] + f * 0.02 + Vector3(0, 1.14, 0), yaw, c[0] + f * 0.62 + Vector3(0, 0.02, 0), 1.35, -0.05)
	(func():                                                                                     # the lawn
		for i in 640: var a := randf() * TAU; var r := sqrt(randf()) * 2.28; garden.plant(0, Vector3(TREE.x + cos(a) * r, 0.04, TREE.z + sin(a) * r), randf_range(0.6, 1.0), -20.0)
	).call_deferred()
	door(Vector3(-4.6, 1.15, -14.96), 0.0)
	main.ui.say("terrace_0", 5.0)


## The tree's leaves, and the ones that come down.
func _blossom(sun: Vector3) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rng := RandomNumberGenerator.new(); rng.seed = 8
	for i in 7:
		var o := Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.075; var a := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(); var b := a.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized(); var s := rng.randf_range(0.045, 0.075); var g := rng.randf_range(0.84, 1.08)
		for v in [[-a, 0.80], [b * 0.55, 1.0], [a, 1.06], [-a, 0.80], [a, 1.06], [-b * 0.55, 0.92]]: st.set_color(Color(g * v[1], g * v[1], g * v[1])); st.add_vertex(o + v[0] * s)
	var cluster := st.commit(); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [[Vector3(-0.045, 0, 0), 0.85], [Vector3(0, 0.022, 0.008), 1.0], [Vector3(0.045, 0, 0), 1.05], [Vector3(-0.045, 0, 0), 0.85], [Vector3(0.045, 0, 0), 1.05], [Vector3(0, -0.022, 0.008), 0.95]]: st.set_color(Color(v[1], v[1], v[1])); st.add_vertex(v[0])
	var one := st.commit(); var tones := [Color(0.97, 0.66, 0.56), Color(1.0, 0.76, 0.58), Color(0.96, 0.60, 0.60), Color(1.0, 0.82, 0.70)]
	var lobes := []                                                                              # (a crown is a few clumps, not a ball)
	for i in 9: var a := i * 2.4; var h: float = [0.55, -0.35, 0.25, 0.9, -0.5, 0.35, 0.0, -0.2, 0.6][i]; lobes.append([Vector3(cos(a) * 1.25 * sqrt(1.0 - h * h * 0.6), h * 0.95, sin(a) * 1.25 * sqrt(1.0 - h * h * 0.6)), rng.randf_range(0.72, 1.0)])
	for l in [Vector3(1.4, -0.35, 0.3), Vector3(0.95, -0.2, -0.95), Vector3(0.1, -0.3, 1.35), Vector3(0.75, 0.15, 0.9)]: lobes.append([l, 0.85])
	for k in 3:
		var n: int = [2300, 60, 130][k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = cluster if k == 0 else one; mm.instance_count = n
		for i in n:
			var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(); var r := pow(rng.randf(), 0.42); var lobe: Array = lobes[i % lobes.size()]; var p: Vector3 = TREE + lobe[0] + d * Vector3(1.0, 0.72, 1.0) * r * lobe[1]
			if k == 1: p = TREE + Vector3(rng.randf_range(-1.7, 1.7), rng.randf_range(-0.8, 0.4), rng.randf_range(-1.7, 1.7))
			var lit := clampf(0.86 + 0.16 * d.dot(sun) + 0.16 * (p - TREE).normalized().dot(sun) + 0.08 * d.y - 0.14 * (1.0 - r), 0.56, 1.12)
			if k == 2: var a := rng.randf() * TAU; var q := sqrt(rng.randf()) * 3.6; p = Vector3(TREE.x + cos(a) * q + 0.3, 0.062 if q < 2.2 else 0.012, TREE.z + sin(a) * q); lit = 0.92
			var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf() * TAU if k != 2 else PI * 0.5); var c: Color = tones[rng.randi() % 4]
			mm.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * rng.randf_range(0.8, 1.35)), p)); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(c.r * lit, c.g * lit, c.b * lit, rng.randf()))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Kit.mat("leaves", {"falling": 1.0 if k == 1 else 0.0}); mi.custom_aabb = AABB(Vector3(-6, 0, -18), Vector3(12, 8, 12)); add_child(mi)


func _pour() -> void:
	poured = true; main.sound.play("tea", -5.0); var home := pot.transform
	for p in [Vector3(-0.58, 0.51, -2.30), Vector3(-0.36, 0.51, -2.08)]:
		var over: Vector3 = p + Vector3(0.14, 0.115, 0.0); var w := create_tween(); w.tween_property(pot, "transform", Transform3D(Basis.IDENTITY, over + Vector3(0, 0.03, 0)), 1.0).set_trans(Tween.TRANS_SINE); w.tween_property(pot, "transform", Transform3D(Basis(Vector3(0, 0, 1), 0.62), over), 0.5).set_trans(Tween.TRANS_SINE); w.tween_interval(1.2); w.tween_property(pot, "transform", Transform3D(Basis.IDENTITY, over + Vector3(0, 0.03, 0)), 0.5).set_trans(Tween.TRANS_SINE); await w.finished
	create_tween().tween_property(pot, "transform", home, 1.0).set_trans(Tween.TRANS_SINE); main.ui.say("terrace_1", 1.0)


func tick(delta: float) -> void:
	_t += delta
	if not poured: return
	for s in _steam:
		var k := fposmod(_t * 0.16 + s[2] / 3.0 + s[1].x, 1.0); var g: MeshInstance3D = s[0]; g.position = s[1] + Vector3(sin(_t * 0.8 + s[2] * 2.0) * 0.03 * k, k * 0.26, 0); g.scale = Vector3(0.07 + k * 0.10, 0.10 + k * 0.16, 1); g.material_override.set_shader_parameter("strength", sin(k * PI) * 0.13)


func breathed(n: int) -> void:
	dusk_to = maxf(dusk_to, minf(n / 3.0, 1.0))
	if n == 1: main.ui.say("terrace_sit")
	if n == 2 and poured: main.ui.say("terrace_2")
	if n >= 3 and poured and not finished: main.ui.say("terrace_3"); finish()


func allowed(p: Vector3) -> bool: return p.z > -16.5 and p.x < 3.6


func next() -> Array:
	if finished: return ["n_tree", Vector3(-4.6, 1.25, -14.8)]
	return ["n_chair", Vector3(-1.45, 0.75, -2.35)] if poured else ["n_tea", pot.position + Vector3(0, 0.1, 0)]


func got_up() -> void: if poured and not finished and main.count in [1, 2]: main.ui.say("n_soon")


## The palm's ribs. (In the model they're flat ribbons in eight straight pieces: from the side they vanish, and the last leaflets hang on nothing. tools/bake/terrace.py, palm)
func _ribs() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var a := Vector3(7.4, 0.1, 3.4)
	for k in 15:
		var t := TAU * k / 15.0 + 0.2 * (k % 3); var l := 2.3 + 0.35 * ((k * 5) % 4) / 4.0; var up := 0.75 - 0.55 * ((k * 7) % 5) / 5.0; var d := Vector3(cos(t), 0, sin(t)); var side := Vector3(-d.z, 0, d.x)
		var on := func(s: float) -> Vector3: return a + Vector3(0, 3.3 + up * 1.7 * s - 2.1 * s * s, 0) + d * l * s
		for i in 26:
			var p: Vector3 = on.call(i / 26.0); var q: Vector3 = on.call((i + 1) / 26.0); var w := lerpf(0.021, 0.006, i / 26.0); var x := lerpf(0.021, 0.006, (i + 1) / 26.0)
			for e in [[Vector3(0, 1, 0), 0.30], [(side - Vector3.UP * 0.6).normalized(), 0.24], [(-side - Vector3.UP * 0.6).normalized(), 0.26]]:
				st.set_color(Color(e[1], e[1] * 0.92, e[1] * 0.50))
				for v in [p + e[0] * w, p - e[0] * w * 0.5, q + e[0] * x, q + e[0] * x, p - e[0] * w * 0.5, q - e[0] * x * 0.5]: st.add_vertex(v)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
