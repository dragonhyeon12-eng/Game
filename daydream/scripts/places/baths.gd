extends Place
## THE WHITE BATHS: the sun comes in through slots in the wall and lies across the floor in stripes. Stand in one, and it hums the next note of
## the song, and a line of light wakes over the vault. When you know the whole song, it's evening.

const W := 3.6                                  # half the room's width; where the vault starts
const HS := 3.2
const PW := 1.9                                 # the pool: half its width, from, to, the water
const Z0 := 1.0
const ZB := -23.2
const TOP := -0.12
const MANY := 8
const SUN := Vector3(0.922, 0.374, -0.102)
const TUNE := [3, 4, 6, 5, 3, 2, 1, 2]          # (the same song as everywhere)
const BEATS := [0.62, 0.62, 1.05, 0.95, 0.62, 0.62, 0.62, 1.7]
var bands: Array = []                           # {m, note}: one over each stripe. note -1: it hasn't hummed yet
var order: Array = []                           # the stripes, as you found them
var _in := -1
var _playing := false


func build() -> void:
	tune = "baths"; air = "baths"; under = "tile"; haze = Vector4(0.98, 0.97, 0.94, 0.0014); vapour = {"body": Vector4(0.016, -0.30, 0.28, 0.95), "own": Vector3(1.0, 1.25, 1.25), "drift": Vector3(0.05, -0.05, 0.09)}; bed = 1; dusk_time = 22.0
	var w := PackedVector4Array(); for k in MANY: w.append(Vector4(-0.8 - 2.4 * k, 1.506, 0.23, 1.494))
	beams = {"open_at": w, "opens": MANY, "arched": 1.0, "thick": Vector2(0.055, -0.203), "holes_there": 1.0, "holes": Kit.pic("baths_holes"), "pane": Vector4(1, 0, 0, W), "pane_at": Vector4(-21.0, 0.0, 1.0 / 24.0, 1.0 / 3.2), "air_lo": Vector3(-W, TOP, -20.6), "air_hi": Vector3(W, 6.8, 3.2), "beam": Vector4(1.0, 0.95, 0.86, 0.34), "beam_late": 0.0, "sun_day": SUN, "sun_late": SUN}
	room = {"around": Kit.pic("baths_pano"), "around2": Kit.later("baths_pano", "_dusk"), "taken_at": Vector3(0, 0.7, -9.0), "room_min": Vector3(-W, -1.45, ZB), "room_max": Vector3(W, 6.8, 3.2)}
	motes = {"box": 5.0, "amount": 0.6, "colour": Vector3(1.0, 0.98, 0.94)}
	film = {"key": 0.38, "low": Vector3(0.94, 1.01, 1.03), "high": Vector3(1.0, 1.0, 0.985), "contrast": 1.06, "sat": 1.05}
	var m: ShaderMaterial = model("baths", {"room": "baths_room"}, "_dusk", 0.92, 0.90).room.material_override
	var more := {"tiles": Vector4(0.20, 0.20, 0.0028, 0.36), "vault": Vector4(HS, W, 0, 0), "under": Vector4(TOP, 0.16, 1.5, 1.8), "murk": 0.55, "water": Vector4(PW, Z0, ZB, TOP), "waves": 0.17, "ripples": Kit.ripples(), "wet": Vector4(PW, Z0, ZB, 0.35), "sunlit": 1.15, "shiny": 0.55}
	for k in more: m.set_shader_parameter(k, more[k])
	sky({"top": Vector3(0.92, 0.96, 1.0), "middle": Vector3(0.99, 0.99, 1.0), "low": Vector3(1.0, 0.995, 0.97), "top2": Vector3(0.22, 0.27, 0.52), "middle2": Vector3(0.40, 0.43, 0.70), "low2": Vector3(0.58, 0.54, 0.76), "glow": 0.0, "disc": 0.0})
	var water := MeshInstance3D.new(); var wm := PlaneMesh.new(); wm.size = Vector2(PW * 2, Z0 - ZB); water.mesh = wm; water.position = Vector3(0, TOP, (Z0 + ZB) * 0.5); add_child(water); waters.append(water); mirrors = true
	water.material_override = Kit.mat("mirror", {"ripples": Kit.ripples(), "tint": Vector3(0.50, 0.78, 0.75), "body": 0.24, "depth": 1.4, "waves": 0.17, "milk": 0.85, "late": 0.85, "slots": Vector4(-0.8, 2.4, 0.23, 3.0), "slot_many": float(MANY), "slot_late": Vector3(0.44, 0.44, 0.62)})
	for k in MANY: bands.append({"m": _band(-0.8 - 2.4 * k), "note": -1})
	start = Vector3(0.0, 0.02, 2.35); bounds = Rect2(-3.3, -20.25, 6.6, 23.0); garden.light_map = load("res://places/baths_plan.png"); garden.light_rect = Rect2(-4, -24, 8, 28); garden.evening = Vector3(0.98, 0.86, 0.68)
	for s in [-1.0, 1.0]: seat(Vector3(s * (W - 0.28), 1.14, -9.2), s * (PI * 0.5 - 0.62), Vector3(s * (W - 0.80), 0.02, -9.2), 1.3, 0.04)
	door(Vector3(0, 1.15, 3.18), PI)
	main.ui.say("baths_0", 5.0)


## A line of light over the vault, from the slot on the sunny side to the one across.
func _band(z: float) -> ShaderMaterial:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := W - 0.016; var p := [Vector2(r, 3.02)]; const N := 44
	for i in N + 1: p.append(Vector2(cos(PI * i / N) * r, HS + sin(PI * i / N) * r))
	p.append(Vector2(-r, 3.02))
	for i in p.size() - 1:
		var a: Vector2 = p[i]; var b: Vector2 = p[i + 1]; var ua := float(i) / (p.size() - 1); var ub := float(i + 1) / (p.size() - 1)
		for q in [[a, ua, -1], [b, ub, -1], [b, ub, 1], [a, ua, -1], [b, ub, 1], [a, ua, 1]]: st.set_uv(Vector2(q[1], q[2])); st.add_vertex(Vector3(q[0].x, q[0].y, z + q[2] * 0.75))
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := Kit.mat("band"); mi.material_override = m; add_child(mi); return m


## Where the stripe from slot `k` lies, that far across the room.
func stripe(k: int, x: float) -> float: return -0.8 - 2.4 * k + (W - x) * 0.1106 + 0.028


func _stripe_at(p: Vector3) -> int:
	if p.x < -3.3: return -1
	var k := clampi(roundi((stripe(0, p.x) - p.z) / 2.4), 0, MANY - 1)
	return k if absf(p.z - stripe(k, p.x)) < 0.36 else -1


func tick(_delta: float) -> void:
	if main.busy or main.mode != "play": return
	var k := _stripe_at(main.walker.position)
	if k == _in: return
	_in = k
	if k >= 0 and not _playing: _hum(k)


func _hum(k: int) -> void:
	var b: Dictionary = bands[k]
	if b.note >= 0: _pulse(k, -13.0); return
	b.note = TUNE[order.size()]; order.append(k); create_tween().tween_method(func(t: float): b.m.set_shader_parameter("on", t), 0.0, 1.0, 1.8).set_trans(Tween.TRANS_SINE); _pulse(k, -5.0)
	match order.size():
		1: main.ui.say("baths_1", 1.0)
		4: main.ui.say("baths_2", 1.0)
		MANY: _whole()


func _pulse(k: int, db: float) -> void:
	var b: Dictionary = bands[k]; main.sound.note(b.note, "hum", db); create_tween().tween_method(func(t: float): b.m.set_shader_parameter("beat", t), 1.4, 0.0, 1.6)


## All of it: the room gives you the song back, and the evening comes.
func _whole() -> void:
	_playing = true; dusk_to = 1.0; await get_tree().create_timer(2.6).timeout
	main.ui.say("baths_3")
	for i in MANY: _pulse(order[i], -6.0); await get_tree().create_timer(BEATS[i]).timeout
	_playing = false; finish()


func carry(w: Walker, delta: float) -> bool: return swim(w, delta, TOP, func(p: Vector3): return maxf(absf(p.x) - PW, p.z - Z0), "baths_swim")
func breathed(n: int) -> void: if n == 2: main.ui.say("baths_sit")
func allowed(p: Vector3) -> bool: return (absf(p.x) > PW + 0.22 or p.z > Z0 + 0.22) and p.z > -20.4


func next() -> Array:
	if finished: return ["n_back", Vector3(0, 1.25, 3.1)]
	if order.size() >= MANY: return []
	var p: Vector3 = main.walker.position; var x := -2.7 if p.x < 0.0 else 2.7; var best := Vector3.ZERO; var d := 1e9
	for k in MANY:
		var q := Vector3(x, 0.12, stripe(k, x))
		if bands[k].note < 0 and q.distance_to(p) < d: d = q.distance_to(p); best = q
	return ["n_light", best]
