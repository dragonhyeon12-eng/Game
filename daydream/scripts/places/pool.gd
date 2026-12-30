extends Place
## THE LONG POOL: five paper boats, each with a candle, and an evening that waits for them.

const PW := 2.05
const Z0 := 0.6
const Z1 := -15.6
const TOP := -0.14                              # the water
var boats: Array = []                           # {n, twin, glow, light, state, at, t}
var holding := -1
var sent := 0
var _put := {}
var _t := 0.0


func build() -> void:
	tune = "pool"; air = "sea"; under = "stone"; haze = Vector4(0.98, 0.82, 0.76, 0.0012); bed = 3; dusk_time = 26.0
	var w := PackedVector4Array([Vector4(-22.1, 2.15, 4.9, 2.15)])                          # the open end, and the arches
	for z in [-2.2, -5.4, -8.6, -11.8]: w.append(Vector4(z, 1.55, 0.95, 1.55))
	beams = {"open_at": w, "opens": w.size(), "arched": 1.0, "thick": Vector2(0.426, -0.247), "holes_there": 1.0, "holes": Kit.pic("pool_holes"), "pane": Vector4(1, 0, 0, 3.6), "pane_at": Vector4(-27.0, 0.0, 1.0 / 30.0, 1.0 / 4.6), "air_lo": Vector3(-3.6, TOP, -17), "air_hi": Vector3(3.6, 4.6, 3), "beam": Vector4(1.0, 0.86, 0.72, 0.26), "beam_late": 0.0, "sun_day": Vector3(0.80, 0.36, -0.62).normalized(), "sun_late": Vector3(0.80, 0.16, -0.62).normalized()}
	room = {"around": Kit.pic("pool_pano"), "around2": Kit.later("pool_pano", "_dusk"), "taken_at": Vector3(0, 0.6, -7.5), "room_min": Vector3(-3.6, -2.0, -17.0), "room_max": Vector3(3.6, 4.6, 3.0)}
	motes = {"box": 6.0, "amount": 0.75, "colour": Vector3(1.0, 0.90, 0.80)}
	var parts := model("pool", {"room": "pool_room"}, "_dusk", 0.86, 0.60); parts.room.material_override.set_shader_parameter("wet", Vector4(PW, Z0, Z1, 0.85))
	var sun := Vector3(0.80, 0.30, -0.62).normalized(); var late := Vector3(0.80, -0.05, -0.62).normalized()
	sky({"top": Vector3(0.52, 0.62, 0.82), "middle": Vector3(0.84, 0.78, 0.84), "low": Vector3(1.0, 0.84, 0.74), "top2": Vector3(0.20, 0.21, 0.42), "middle2": Vector3(0.52, 0.42, 0.62), "low2": Vector3(0.95, 0.62, 0.62), "sun": sun, "sun2": late, "sun_colour": Vector3(1.0, 0.84, 0.62), "glow": 0.55, "disc": 1.0, "wisp": Kit.grain(), "wisps": 0.45, "stars": 0.8})
	for c in [[0, Vector3(-120, 62, -520), 150], [3, Vector3(190, 44, -500), 190], [1, Vector3(520, 70, -260), 170], [2, Vector3(30, 30, -640), 130]]: cloud(c[0], c[1], c[2], Vector3(1.0, 0.90, 0.86), Vector3(0.66, 0.48, 0.62), 0.75)
	var sea := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1600, 1600); sea.mesh = pm; sea.position = Vector3(400, -0.95, -817.6); add_child(sea)
	sea.material_override = Kit.mat("sea", {"ripples": Kit.ripples(), "deep": Vector3(0.44, 0.58, 0.64), "far_c": Vector3(0.98, 0.84, 0.78), "deep2": Vector3(0.22, 0.24, 0.40), "far2": Vector3(0.78, 0.54, 0.62), "sun": sun, "sun2": Vector3(0.8, 0.05, -0.62).normalized(), "sun_colour": Vector3(1.0, 0.82, 0.62)})
	var side := sea.duplicate(); side.position = Vector3(804.2, -0.96, 780.0 - 17.0); add_child(side)
	var water := MeshInstance3D.new(); var wm := PlaneMesh.new(); wm.size = Vector2(PW * 2, Z0 - Z1); water.mesh = wm; water.position = Vector3(0, TOP, (Z0 + Z1) * 0.5); add_child(water)
	water.material_override = Kit.mat("mirror", {"ripples": Kit.ripples(), "tint": Vector3(0.56, 0.76, 0.74), "body": 0.30, "waves": 0.085, "rich": 0.66, "lift": 0.86})
	start = Vector3(0.0, 0.02, 2.2); bounds = Rect2(-3.3, -17.5, 6.6, 20.2); garden.light_map = load("res://places/pool_plan.png"); garden.light_rect = Rect2(-4, -19, 8, 22.5); garden.evening = Vector3(0.62, 0.55, 0.74)
	for i in 5:
		var p := Vector3(-3.36, 0.845, -3.05 - i * 0.68); var b := prop("boat", Vector3(1.0, 0.92, 0.88), Vector3(0.74, 0.62, 0.76)); b.position = p; b.rotation.y = PI * 0.5 + 0.2 * sin(i * 2.0)
		var twin := prop("boat", Vector3(0.92, 0.84, 0.80), Vector3(0.66, 0.54, 0.66)); twin.visible = false; var g := glow(p + Vector3(0, 0.1, 0), 0.30, Vector3(1.0, 0.70, 0.34), 0.55, 1.0); g.visible = false
		boats.append({"n": b, "twin": twin, "glow": g, "state": 0, "at": p, "t": 0.0, "turn": b.rotation.y}); var k := i
		spot(p, 1.8, "boat", func(): _take(k), func(): return holding < 0 and boats[k].state == 0)
	_put = spot(Vector3.ZERO, 2.4, "float", _float, func(): return holding >= 0 and _water_near() != null)
	door(Vector3(0, 1.15, 2.98), PI)
	seat(Vector3(0.2, 1.02, -16.7), 0.0, Vector3(0.2, 0.02, -16.3), 1.5, -0.02); seat(Vector3(2.55, 0.86, -5.0), PI * 0.5, Vector3(2.8, 0.02, -5.0), 1.1, -0.25)
	main.ui.say("pool_0", 5.0); main.ui.say("pool_1", 5.0)


func _take(k: int) -> void: holding = k; boats[k].state = 1; main.sound.play("paper")


func _water_near() -> Variant:
	var w: Walker = main.walker; var f := -w.cam.global_basis.z; var p := w.position + Vector3(f.x, 0, f.z).normalized() * (0.4 if w.in_water else 1.25)
	if absf(p.x) > PW + 0.7 or p.z > Z0 + 0.7 or p.z < Z1 - 0.7: return null
	return Vector3(clampf(p.x, -PW + 0.25, PW - 0.25), TOP, clampf(p.z, Z1 + 0.6, Z0 - 0.3))


func _float() -> void:
	var p = _water_near()
	if p == null: return
	var b: Dictionary = boats[holding]; holding = -1; b.state = 2; b.at = p; b.t = 0.0; b.glow.visible = true; b.twin.visible = true; b["lane"] = [-0.3, 0.75, -1.05, 1.35, 0.2][sent]; b["end"] = -14.7 + [0.0, 1.2, 2.3, 3.3, 4.6][sent]
	sent += 1; dusk_to = sent / 5.0; main.sound.play("plip"); main.sound.note(sent + 2, "bell", -12.0)
	if sent <= 4: main.ui.say("pool_%d" % (sent + 1 if sent < 4 else 4), 2.0) if sent < 4 else main.ui.say("pool_4", 2.0)
	else: main.ui.say("pool_5", 3.0); get_tree().create_timer(6.0).timeout.connect(finish)


func tick(delta: float) -> void:
	_t += delta; var c: Camera3D = main.walker.cam
	if holding >= 0:
		var q = _water_near(); _put.at = q if q != null else Vector3.ZERO
	for i in 5:
		var b: Dictionary = boats[i]
		if b.state == 1:
			var to := c.global_transform * Vector3(0.0, -0.235, -0.52); b.at = (b.at as Vector3).lerp(to, 1.0 - exp(-delta * 9.0)); b.n.position = b.at; b.n.rotation = Vector3(0, c.global_rotation.y + 0.35, 0)
		elif b.state == 2:
			b.t += delta; var go := minf(b.t * 0.12, 1.0) * 0.26 * delta; var p: Vector3 = b.at; var near := smoothstep(0.0, 1.4, p.z - b.end)
			p.z = move_toward(p.z, b.end, go * maxf(near, 0.05)); p.x = move_toward(p.x, b.lane + sin(b.t * 0.21 + i) * 0.22, go * 0.4); p.y = TOP - 0.012 + sin(_t * 1.1 + i * 1.7) * 0.007; b.at = p
			b.turn = lerp_angle(b.turn, PI * 0.5 + sin(b.t * 0.17 + i * 2.0) * 0.5, 1.0 - exp(-delta * 0.5)); var r := Vector3(sin(_t * 0.9 + i) * 0.035, b.turn, sin(_t * 1.3 + i * 2.0) * 0.045)
			b.n.position = p; b.n.rotation = r; var inner := Vector3(0.34, 0.17, 0.02) * (0.35 + dusk * 0.65); b.n.material_override.set_shader_parameter("inner", inner)
			b.twin.transform = Transform3D(Basis.from_scale(Vector3(1, -1, 1)) * Basis.from_euler(r), Vector3(p.x, 2.0 * TOP - p.y, p.z)); b.twin.material_override.set_shader_parameter("inner", inner * 0.8)
			b.glow.position = p + Vector3(0, 0.10, 0); b.glow.scale = Vector3.ONE * lerpf(0.34, 0.95, dusk); b.glow.material_override.set_shader_parameter("strength", lerpf(0.35, 0.75, dusk))


## Into the water: you float, with your chin just over it, and climb out wherever you like.
func carry(w: Walker, delta: float) -> bool:
	var p := w.position; var inside := absf(p.x) < PW and p.z < Z0 and p.z > Z1
	if not w.in_water:
		if not inside: return false
		w.in_water = true; main.sound.play("splash", -9.0); main.ui.say("pool_sit", 4.0)
	p += Vector3(w.velocity.x, 0, w.velocity.z) * delta; p.y = lerpf(p.y, TOP - 1.36 + sin(_t * 1.2) * 0.018, 1.0 - exp(-delta * 3.0)); w.velocity.y = 0.0
	if absf(p.x) > PW + 0.22 or p.z > Z0 + 0.22 or p.z < Z1 - 0.22: w.in_water = false; w.cam.position.y += p.y - 0.02; p.y = 0.02; main.sound.play("drip", -12.0)
	w.position = p
	return true


func breathed(n: int) -> void: if n == 2: main.ui.say("pool_4")
func allowed(p: Vector3) -> bool: return (absf(p.x) > PW + 0.36 or p.z > Z0 + 0.36 or p.z < Z1 - 0.36) and p.z > -17.2


func next() -> Array:
	if finished: return ["n_back", Vector3(0, 1.25, 2.9)]
	if sent >= 5: return []
	if holding >= 0: return ["n_float", Vector3(clampf(main.walker.position.x, -PW + 0.4, PW - 0.4), TOP + 0.1, clampf(main.walker.position.z - 1.0, Z1 + 1.0, Z0 - 0.5))]
	for b in boats: if b.state == 0: return ["n_boat", b.at + Vector3(0, 0.12, 0)]
	return []
