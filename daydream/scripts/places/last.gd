extends "res://scripts/places/metro.gd"
## 12, 0:37. The same station, with hardly any of it left. The train goes without you; the one after it leaves from the other side.
## Three switches along the platform: the power, the track, the signals. Once the track's been thrown a goods train comes in, with a piece of an earlier
## stop on each of its wagons and something on each that belongs here: a letter, a paper boat, a light bulb. When they're all back where they belong, the
## signals will listen; then the way across opens, in the middle.

const POWER := Vector3(-28.6, 0, 6.9)
const POINTS := Vector3(-8.2, 0, 1.6)
const SIGNAL := Vector3(9.6, 0, 1.5)
const CUP := Vector3(12.15, 0.465, 7.0)
const POST := Vector3(6.9, 0, 6.95)
const STAND := Vector3(4.6, 0, 1.25)
const SHORE := Vector3(17.9, 0, 4.9)
const THINGS := [Vector3(1.05, 1.19, -1.47), Vector3(0.35, 0.47, -1.93), Vector3(0.55, 1.50, -2.05)]          # where what you've come for is, on each wagon when it's stopped
const LONG := 8.4                       # from one wagon to the next
var done_ := 0                          # how many switches
var _mine: Node3D                       # your train
var _left := 0.0
var _tubes: Node3D
var _power := 0.0
var _lever: Node3D
var _arms: Array = []
var back := 0                           # how many of the three things are where they belong
var has := -1                           # which one you're carrying
var _goods: Node3D                      # the goods train: three bits of other stops, and then three wagons of earth
var _where_ := ""                         # the goods train: "" not here, come, here, on (to the next wagon), off
var _far := 0.0                         # where it is, was, and how long since
var _was := 0.0
var _since := 0.0
var _carry: Array = []                  # [what's on the wagon, what's in your hand, what's where it belongs]
var _sides: StaticBody3D
var _home := [0.0, 0.0, 0.0]            # seconds since each came home
var _mail: MultiMeshInstance3D
var _string_: Array = []                # the bulbs along the platform
var _fleet: Array = []                  # the paper boats
var _wagon: Node3D
var _bridge: Node3D
var _span: StaticBody3D
var _k := 0.0                           # how far across it is
var _middle: Array = []                 # the gate in the middle: two halves, and what stops you
var _lit: Array = []                    # the signals
var _late := ""                         # come, open, shut, gone
var _s := 0.0
var _t := 0.0
var _x := 0.0


func build() -> void:
	worn = 5; half = 33.0; bed = 3; shell(); haze = Vector4(0.93, 0.93, 0.90, 0.0055); vapour = {"body": Vector4(0.0060, 0.5, 1.6, 0.7), "floor": 0.0007, "own": Vector3(0.52, 0.60, 0.48), "drift": Vector3(0.10, 0.0, 0.04), "lamps": 0.5}; litter = {"stones": Vector3(0.30, 0.5, 0.25), "chips": 0.5, "flats": Vector3(0.35, 0.4, 0.45), "papers": 0.12, "twigs": Vector3(0.1, 0.1, 0.25), "leaf_a": Vector3(0.38, 0.42, 0.17), "leaf_b": Vector3(0.66, 0.52, 0.24)}; bounds = Rect2(-32.4, -16.0, 64.8, 29.0); lowest = -6.0; start = Vector3(-10.0, 0.03, 3.0); start_yaw = -0.35
	air = "summer"; tune = "theme"; motes = {"box": 7.0, "amount": 1.0, "colour": Vector3(1.0, 0.98, 0.88)}; var sun := Vector3(0.35, 0.86, 0.36).normalized(); film = {"key": 0.32, "bloom": 0.5, "low": Vector3(0.96, 0.99, 1.04), "high": Vector3(1.03, 1.0, 0.95), "contrast": 1.05}; done_ = int(noted("done", 0))
	var toward := Vector3(0.35, 0.86, 0.36).normalized(); beams = _shafts(toward); sunny = Vector4(toward.x, toward.y, toward.z, 0.12)
	sky({"top": Vector3(0.44, 0.66, 0.92), "middle": Vector3(0.70, 0.84, 0.96), "low": Vector3(0.95, 0.95, 0.90), "sun": sun, "glow": 0.5, "wisp": Kit.grain(), "wisps": 0.6, "disc": 0.4})
	_ceiling(); _clock(Vector3(-4.8, 3.35, 3.0), PI * 0.5); _clock(Vector3(13.4, 3.35, 3.0), PI * 0.5); _clock(Vector3(0.0, 3.35, -15.52), 0.0, false); _clock(Vector3(-9.0, 3.35, FAR - 3.0), PI * 0.5); clock = 37.0
	_edges(); _switches(); _grown(); b.done(self, look)
	back = 3 if done_ > 2 else int(noted("back", 0))
	_mine = carriages(-1.55, 1.0); _mine.position.x = 0.0; train = carriages(-6.45, -1.0); train.position.x = -140.0; doors(0.0, false); _full(); _freight()
	if done_ > 0: _mine.position.x = -400.0; _left = 99.0; _restore()
	else: main.ui.say("last_0", 3.5)
	words()


## Is this bit of the ceiling down? (3 m by 2.9 m)
func _open(i: int, j: int) -> bool:
	if i < 0 or j < 0 or j > 7 or i >= int(half * 2.0 / 3.0): return false
	return _hash(i * 3.1, j * 7.7) < 0.20 or (absf(-half + i * 3.0 + 1.5) < 4.0 and j in [2, 3, 4, 5] and _hash(i, j) < 0.8)


## The sun comes in where it is: the twelve biggest gaps in it, as oblongs.
func _shafts(sun: Vector3) -> Dictionary:
	var used := {}; var all := []; var n := int(half * 2.0 / 3.0)
	for i in n:
		for j in 8:
			if used.has(Vector2i(i, j)) or not _open(i, j): continue
			var w := 1; var h := 1
			while _open(i + w, j) and not used.has(Vector2i(i + w, j)): w += 1
			while range(w).all(func(q): return _open(i + q, j + h) and not used.has(Vector2i(i + q, j + h))): h += 1
			for a in w: for c in h: used[Vector2i(i + a, j + c)] = true
			all.append(Vector4(-half + (i + w * 0.5) * 3.0, FAR - WIDE + (j + h * 0.5) * 2.9, w * 1.5 - 0.16, h * 1.45 - 0.16))
	all.sort_custom(func(p, q): return p.z * p.w * (1.4 if absf(p.x) < 14.0 else 1.0) > q.z * q.w * (1.4 if absf(q.x) < 14.0 else 1.0)); var gaps := PackedVector4Array(all.slice(0, 12))
	return {"open_at": gaps, "opens": gaps.size(), "pane": Vector4(0, 1, 0, TOP + 0.4), "pane_u": Vector3(1, 0, 0), "pane_v": Vector3(0, 0, 1), "air_lo": Vector3(-half, -1.1, FAR - WIDE), "air_hi": Vector3(half, TOP + 0.4, WIDE), "beam": Vector4(1.0, 0.93, 0.78, 0.15), "sun_day": sun, "sun_late": sun}


func _ceiling() -> void:
	var c := Color(0.80, 0.82, 0.80); var n := int(half * 2.0 / 3.0); var holes := []
	for i in n:
		for j in 8:
			var x := -half + i * 3.0; var z := FAR - WIDE + j * 2.9
			if _open(i, j): holes.append(Vector3(x + 1.5, TOP, z + 1.45)); continue
			b.span(Vector3(x, TOP, z), Vector3(x + 3.0, TOP + 0.24, z + 2.9), c, Blocks.PLAIN, false)
	for k in holes.size():
		var h: Vector3 = holes[k]
		if k % 3 == 0: for i in 4: b.box(Vector3(h.x + cos(i * 1.9 + k) * 1.1, (0.06 if h.z > 0.4 or h.z < FAR - 0.4 else -1.05), h.z + sin(i * 1.9 + k) * 0.9), Vector3(0.5 + 0.2 * (i % 2), 0.14, 0.4), c.darkened(0.12), Blocks.PLAIN, k + i * 0.8, false, "xXyYzZ", Vector3(0.2, 0, 0.12))


## The edges: posts, what glass there still is, and a gate in the middle on each side.
func _edges() -> void:
	for s in 2:
		var z := 0.14 if s == 0 else FAR - 0.14; var n := 26
		for i in n:
			var x := -half + (i + 0.5) * half * 2.0 / n; if absf(x) < 2.2: continue
			var h := _hash(i, 4.0 + s); b.put("old_gatepost", Vector3(x - 1.27, 0, z), PI * (i % 2), Color.WHITE, Vector2((h - 0.5) * 0.12, (h - 0.5) * 0.16), Vector3(1, 0.95 + 0.09 * h, 1))
			if h < 0.62: b.box(Vector3(x, 0.52, z), Vector3(2.3, 0.86, 0.035), Color(0.80, 0.88, 0.90), Blocks.GLASS, 0.0, false, "xXyYzZ", Vector3((h - 0.3) * 0.2, 0, 0))
		for e in [[-half, -1.6], [1.6, half]]: b.bar(Vector3(e[0], -1.2, z - 0.08), Vector3(e[1], 4.0, z + 0.08))
		for x in [-1.62, 1.62]: b.put("old_gatepost", Vector3(x, 0, z), 0.0, Color.WHITE, Vector2.ZERO, Vector3(1.15, 1.08, 1.15))
		var bar := StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(3.2, 4.0, 0.14); c.shape = sh; bar.add_child(c); bar.position = Vector3(0, 1.6, z); add_child(bar)
		var two := []; for q in [-1, 1]: var g := part(func(p: Blocks): p.box(Vector3(q * 0.78, 0.60, 0), Vector3(1.46, 0.98, 0.010), Color(0.80, 0.88, 0.90), Blocks.GLASS, 0.0, false, "zZ"); p.put("old_gate", Vector3.ZERO, 0.0, Color.WHITE, Vector2.ZERO, Vector3(q, 1, 1))); g.position.z = z; two.append(g)
		_middle.append([bar, two])
	# a bridge, folded away under the edge until the signals say
	_bridge = part(func(p: Blocks): for i in 26: p.put("bridge_plank", Vector3(0.02 * sin(i * 3.7), -0.022, -0.15 - i * 0.306), PI * (i % 2) + 0.005 * sin(i * 2.3), Color.WHITE.darkened(0.08 * (i % 3) + 0.04 * (i % 2))); for x in [-1.42, 1.42]: p.box(Vector3(x, 0.02, -4.0), Vector3(0.08, 0.10, 7.96), YELLOW, Blocks.PLAIN, 0.0, false)); _bridge.scale.z = 0.01
	_span = StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(3.2, 0.3, 8.4); c.shape = sh; _span.add_child(c); for x in [-1.62, 1.62]: var e := CollisionShape3D.new(); var eh := BoxShape3D.new(); eh.size = Vector3(0.1, 3.0, 8.0); e.shape = eh; e.position = Vector3(x, 1.5, 0); _span.add_child(e)
	_span.position = Vector3(0, -0.15, -4.0); add_child(_span)


func _switches() -> void:
	var was := b; b = Blocks.new(); var steel := Color(0.44, 0.46, 0.48)
	b.put("power_box", POWER + Vector3(0, 0, -0.05), PI); b.bar(POWER + Vector3(-0.65, 0, -0.05), POWER + Vector3(0.65, 1.9, 0.5)); for i in 3: b.post(POWER + Vector3(-0.4 + i * 0.4, 1.9, 0.3), POWER + Vector3(-0.4 + i * 0.4, TOP, 0.3), 0.045, steel, Blocks.METAL, 8)
	_arms.append(part(func(p: Blocks): p.put("knife_lever", Vector3.ZERO, PI))); _arms[0].position = POWER + Vector3(0, 1.22, -0.10)
	b.put("points_frame", POINTS); b.bar(POINTS - Vector3(0.31, 0, 0.46), POINTS + Vector3(0.31, 0.32, 0.46)); _arms.append(part(func(p: Blocks): p.put("long_lever"))); _arms[1].position = POINTS + Vector3(0, 0.26, 0); _arms[1].rotation.z = 0.5
	b.put("signal_desk", SIGNAL); b.bar(SIGNAL - Vector3(0.35, 0, 0.21), SIGNAL + Vector3(0.35, 1.36, 0.21)); _arms.append(part(func(p: Blocks): p.put("square_button", Vector3.ZERO, PI))); _arms[2].position = SIGNAL + Vector3(0, 0.98, 0.225); _arms[2].rotation.y = PI
	for i in 3:
		var at: Vector3 = [POWER + Vector3(0, 1.3, -0.1), POINTS + Vector3(0, 1.0, 0), SIGNAL + Vector3(0, 1.1, 0.2)][i]
		spot(at, 2.0, ["power", "points", "signal_on"][i], func(): _pull(i), func(): return done_ <= i and has < 0)
	for q in [Vector3(-3.0, 0, 0.75), Vector3(3.0, 0, 0.75), Vector3(3.0, 0, FAR - 0.75)]:          # signals by the crossing
		b.put("two_lamps", q, 0.0 if q.z > 0.0 else PI); b.bar(q - Vector3(0.06, 0, 0.06), q + Vector3(0.06, 2.7, 0.06))
		var f := 1.0 if q.z > 0.0 else -1.0; var l := part(func(p: Blocks): p.post(Vector3(0, 0, 0), Vector3(0, 0, 0.03 * f), 0.10, Color(1.0, 0.42, 0.36), Blocks.LIT, 14)); l.position = q + Vector3(0, 2.76, 0.10 * f); var g := part(func(p: Blocks): p.post(Vector3(0, 0, 0), Vector3(0, 0, 0.03 * f), 0.10, Color(0.50, 0.96, 0.62), Blocks.LIT, 14)); g.position = q + Vector3(0, 2.44, 0.10 * f); l.visible = false; g.visible = false; _lit.append([l, g, glow(q + Vector3(0, 2.76, 0.16 * f), 0.01, Vector3(1.0, 0.40, 0.34), 0.6), glow(q + Vector3(0, 2.44, 0.16 * f), 0.01, Vector3(0.45, 1.0, 0.60), 0.6)])
	b.put("teacup", CUP, 0.4)
	b.done(self, clean); b = was
	_tubes = part(func(p: Blocks): for z in [1.7, 5.7, FAR - 1.7, FAR - 5.7]: for i in int(half * 2.0 / 4.5): if _hash(i, z) > 0.35: p.box(Vector3(-half + 2.25 + i * 4.5, TOP - 0.205, z), Vector3(3.0, 0.02, 0.34), Color(1.0, 0.96, 0.84), Blocks.LIT, 0.0, false, "yxXzZ")); _tubes.visible = false
	_wagon = part(func(p: Blocks):
		for i in 3:
			var x := i * -8.4; p.put("wagon", Vector3(x, 0, 0), PI * (i % 2), [Color(0.74, 0.46, 0.40), Color(0.54, 0.64, 0.70), Color(0.80, 0.68, 0.46)][i]); p.box(Vector3(x, 1.20, 0), Vector3(7.2, 0.08, 2.1), Color(0.36, 0.28, 0.21), Blocks.GRASS, 0.0, false, "Y")); _wagon.position = Vector3(-400, 0, -1.55)
	for i in 3: sow([[Vector3(i * -8.4, 1.33, 0), Vector2(3.3, 0.9)]], 14.0, 0.5, 90 + i, 1.2, _wagon)
	glow(CUP + Vector3(0, 0.16, 0), 0.30, Vector3(1.0, 0.97, 0.92), 0.22); spot(CUP, 1.9, "warm", func(): set_meta("cup", true); main.sound.note(4, "bell", -12.0); main.ui.say("last_cup"), func(): return not has_meta("cup"))


## What's climbed in, and up.
func _grown() -> void:
	for x in PILLARS: for s in 2: var c := Vector3(x * (1.0 if s == 0 else -1.0), 0, 4.3 if s == 0 else FAR - 4.3); for k in 5: b.lump(c + Vector3(cos(k * 2.2 + x) * 0.30, 0.3 + k * 0.62, sin(k * 2.2 + x) * 0.30), Vector3(0.34, 0.42, 0.34) * (1.0 - k * 0.09), Color(0.34, 0.50, 0.20).lerp(Color(0.52, 0.66, 0.30), _hash(k, x)), Blocks.LEAF, 0.22, 6, 9, k)
	var ts := [Vector3(20.5, -0.05, 3.2), Vector3(-20.0, -0.05, FAR - 3.4)]; Blocks.trees(self, ts.map(func(q): return Transform3D(Basis.IDENTITY, q)), look, 2)
	for q in ts: b.bar(q - Vector3(0.2, 0, 0.2), q + Vector3(0.2, 2.5, 0.2))
	pond(16.0, half, 0.4, WIDE, 0.02, {"tint": Vector3(0.46, 0.60, 0.50), "body": 0.22, "keen": 3.2, "shore": Vector4(18.4, 1.0, 5.0, 1.0)})
	sow([[Vector3(-14.0, -1.14, -4.0), Vector2(18.0, 0.8)], [Vector3(14.0, -1.14, -4.0), Vector2(18.0, 0.8)]], 7.0, 0.35, 71, 1.4)
	var c := Cord.new(Color(0.20, 0.19, 0.23), 0.010, 0.0, 0.0011, Cord.CABLE); var runs := []; for i in 8: var x := -28.0 + i * 7.4; runs.append([PackedVector3Array([Vector3(x, TOP - 0.05, 1.2 + fmod(i * 2.7, 5.0)), Vector3(x + 6.0, TOP - 0.05, FAR - 1.4 - fmod(i * 1.9, 4.0))]), 0.9 + 0.3 * (i % 3), 0.2])
	c.lay(runs); add_child(c); for q in [[-19.0, 1.17, 0.14, 0.4], [6.0, 1.17, 0.14, 2.2], [6.3, 1.17, 0.14, 2.9]]: bird(Vector3(q[0], q[1], q[2]), q[3], 1.3)


## Every flower you've left anywhere is on it. And one seat's empty.
func _full() -> void:
	var where := []
	for i in 3: var x := (i - 1) * PITCH; where.append([Vector3(x, 0.01, 0), Vector2(7.6, 0.85)]); for s in [-1, 1]: for w in [[-6.85, 0.7], [-2.7, 1.9], [2.7, 1.9], [6.85, 0.7]]: if not (i == 1 and s > 0 and w[0] == 2.7): where.append([Vector3(x + w[0], 0.46, s * 1.12), Vector2(w[1], 0.17)])
	sow(where, 26.0, 0.72, 55, 1.35, train)
	var c := Vector3(2.7, 0.46, 1.10); var h := Blocks.new(); h.cell = 0.0; h.solid = false; h.box(c + Vector3(0, 0.02, -0.05), Vector3(0.52, 0.05, 0.40), Color(0.70, 0.80, 0.76)); h.box(c + Vector3(0, 0.30, 0.18), Vector3(0.52, 0.48, 0.04), Color(0.70, 0.80, 0.76)); h.done(train, clean)


# ---------------------------------------------------------------- the switches

func _pull(i: int) -> void:
	main.hands.reach(["pull", "pull", "press"][i], [POWER + Vector3(0, 1.3, -0.1), POINTS + Vector3(0, 1.0, 0), SIGNAL + Vector3(0, 0.98, 0.24)][i])
	if i > done_: main.sound.play("click", -10.0); main.ui.say("last_off"); return
	if i == 2 and back < 3: main.sound.play("click", -10.0); main.ui.say("last_wait"); return
	done_ = i + 1; note("done", done_); main.sound.play(["click", "crank", "click"][i], -5.0); for k in 3: main.sound.note(i + k * 2, "bell", -13.0)
	main.ui.say("last_%d" % (i + 2), 0.8); _since = 0.0
	if i == 0: main.sound.play("rush", -18.0, 1.6)
	if i == 2: main.sound.play("rush", -14.0, 0.8)


func _restore() -> void:
	_power = 1.0 if done_ > 0 else 0.0; if done_ > 2: _k = 1.0


func tick(delta: float) -> void:
	var w: Walker = main.walker; var going: bool = main.mode == "play" and not main.busy; _t += delta; if clock < 38.0 and _late in ["", "come", "open"]: clock = 37.0
	_tell(fmod(_t, 2.0) * 0.4 + 37.0 if _late in ["", "come", "open"] else fmod(_s, 60.0))          # (stuck: the second hand keeps trying)
	if _left < 90.0 and going:            # yours goes without you
		_left += delta
		if _left > 2.5: _mine.position.x = -0.55 * (_left - 2.5) * (_left - 2.5)
		if _left > 2.5 and not has_meta("off"): set_meta("off", true); main.sound.play("train_out", -4.0)
		if _left > 6.0 and not has_meta("said"): set_meta("said", true); main.ui.say("last_1")
		if _mine.position.x < -120.0: _mine.position.x = -400.0; _left = 99.0
	_power = move_toward(_power, 1.0 if done_ > 0 else 0.0, delta * 0.5); _tubes.visible = _power > 0.0 and (_power >= 1.0 or fmod(_t * 7.0, 1.0) < _power); for m: ShaderMaterial in [look, clean]: Real.tell(m, "on2", Vector4(_power if _tubes.visible else 0.0, 0, 0, 0))
	_arms[0].rotation.x = lerpf(_arms[0].rotation.x, PI if done_ > 0 else 0.0, 1.0 - exp(-delta * 6.0)); _arms[1].rotation.z = lerpf(_arms[1].rotation.z, -0.5 if done_ > 1 else 0.5, 1.0 - exp(-delta * 5.0)); _arms[2].scale.z = 0.4 if done_ > 2 else 1.0
	for l in _lit: var red := done_ in [1, 2] and fmod(_t, 1.2) < 0.7; var green := done_ > 2; l[0].visible = red; l[1].visible = green; l[2].scale = Vector3.ONE * (0.9 if red else 0.01); l[3].scale = Vector3.ONE * (0.9 if green else 0.01)
	_haul(delta, w, going)
	if done_ > 2 and _where_ == "": _k = move_toward(_k, 1.0, delta * 0.28)
	_bridge.scale.z = maxf(0.01, smoothstep(0.0, 1.0, _k)); _span.collision_layer = 1 if _k >= 1.0 else 0
	for q in 2:
		var open := smoothstep(0.6, 1.0, _k); _middle[q][0].collision_layer = 0 if _k >= 1.0 and not (q == 1 and _late != "") else 1
		if q == 0 and _gate_ > 0.0: open = maxf(open, smoothstep(0.0, 1.0, _gate_)); _middle[0][0].collision_layer = 0 if _gate_ >= 1.0 else 1
		if q == 1 and _late != "": open = 0.0
		for i in 2: _middle[q][1][i].position.x = (-1.0 if i == 0 else 1.0) * open * 1.50
	if p_on(w.position): under = ["grass", "tile", "stone"][back % 3]
	else: under = "stone" if w.position.z < 0.2 and w.position.z > FAR - 0.2 else ("grass" if _gone(int((w.position.x + half) / 1.2), clampi(int(((w.position.z - EDGE) if w.position.z > 0 else (FAR - EDGE - w.position.z)) / 1.2), 0, 5), 0 if w.position.z > 0 else 1) else "tile")
	if going: _ending(delta, w)


## The last train.
func _ending(delta: float, w: Walker) -> void:
	_s += delta
	match _late:
		"": if w.position.z < FAR - 1.4 and done_ > 2: _late = "come"; _s = 0.0; main.sound.play("train_in", -3.0)
		"come":
			var k := clampf(_s / 9.0, 0.0, 1.0); train.position.x = -140.0 * (1.0 - k) * (1.0 - k)
			if k >= 1.0: _late = "open"; _s = 0.0; main.sound.play("doors", -7.0)
		"open":
			doors(clampf((_s - 0.6) / 1.3, 0.0, 1.0), false); var near := 1e9; for d in DOORS: near = minf(near, Vector2(w.position.x - d, w.position.z - FAR).length())
			if _s > 3.0 and near < 2.3 or _s > 14.0: _late = "shut"; _s = 0.0; clock = 38.0; main.sound.play("click", -4.0); main.ui.say("last_5", 0.6); main.sound.play("doors", -7.0)
		"shut":
			doors(1.0 - clampf((_s - 0.8) / 1.2, 0.0, 1.0), false)
			if _s > 3.2: _late = "gone"; _s = 0.0; main.sound.play("train_out", -4.0); main.ui.say("last_6", 2.0)
		"gone":
			train.position.x = 0.5 * _s * _s
			if _s > 10.0 and not finished: finish(); main.home()


func breathed(n: int) -> void: if n == 2: main.ui.say("last_sit")
func allowed(p: Vector3) -> bool: return p.z > EDGE or p.z < FAR - EDGE


# ---------------------------------------------------------------- the goods train

func p_on(p: Vector3) -> bool: return p.z < 0.1 and p.z > -3.0


## The sides of the one that's at the gate, and its floor: they're only there while it is.
func _freight() -> void:
	var was := Blocks.swap("wagons"); var coat := clean
	var others := Blocks.leaves          # (what grows on them is lit by their own picture, like the rest of them)
	if not Blocks.made.is_empty(): coat = Kit.twin(clean); _lighten(coat, "wagons"); Blocks.leaves = Kit.twin(others); Blocks.leaves.set_shader_parameter("light", Kit.pic("wagons_light"))
	_goods = Node3D.new(); add_child(_goods); _goods.position = Vector3(0, 0, -1.55); var here := []
	for i in 3: var g := Node3D.new(); _goods.add_child(g); g.position.x = i * -LONG; var p := Blocks.new(); p.cell = 0.0; p.solid = false; [_garden_, _tub, _shop][i].call(p); p.done(g, coat); here.append(g)
	var f := Blocks.new(); f.cell = 0.0; f.solid = false; f.put("post_box", POST, PI); f.put("bulb_stand", STAND, 0.3); var fixed := Node3D.new(); add_child(fixed); f.done(fixed, coat); Blocks.back(was, 4); Blocks.leaves = others
	if Blocks.tape == null: _wagon.reparent(_goods, false); _wagon.position = Vector3(LONG * -3.0, 0, 0)
	for n in _goods.find_children("*", "GeometryInstance3D", true, false):          # (what's small on it isn't drawn from the other end of the platform)
		var z: Vector3 = n.get_aabb().size; var most := 19.0 if z.y < 1.5 and z.z < 2.0 else 30.0 if _wagon.is_ancestor_of(n) else 0.0
		if most > 0.0 and (n.visibility_range_end == 0.0 or n.visibility_range_end > most) and n.visibility_range_begin < most: n.visibility_range_end = most
	_tubwater = pond(-3.70, 3.70, -1.09, -0.11, 0.45, {"tint": Vector3(0.56, 0.86, 0.88), "body": 0.16, "keen": 2.4}); _tubwater.reparent(here[1], false)
	# what there is to walk into, when it's stopped: the floor, the sides, and whatever's on it
	_sides = StaticBody3D.new(); add_child(_sides)
	for q in [[-4.05, -0.5, -2.75, 4.05, 0.0, -0.30], [-1.5, -0.5, -0.5, 1.5, 0.012, 0.2], [-4.2, 0, -2.9, 4.2, 3.0, -2.66], [-4.3, 0, -2.9, -3.9, 3.0, 0.0], [3.9, 0, -2.9, 4.3, 3.0, 0.0], [-4.2, 0, -0.52, -1.5, 3.0, -0.38], [1.5, 0, -0.52, 4.2, 3.0, -0.38], [-1.62, 0, -0.5, -1.5, 3.0, 0.2], [1.5, 0, -0.5, 1.62, 3.0, 0.2]]: _wall(q, -1)
	for q in [[-3.9, 0, -2.66, 3.9, 2.6, -2.34], [0.87, 0, -1.90, 1.23, 1.3, -1.50], [-3.9, 0, -0.75, -1.5, 1.0, -0.5], [1.5, 0, -0.75, 3.9, 1.0, -0.5]]: _wall(q, 0)
	for q in [[-3.72, 0, -2.66, 3.72, 0.60, -1.50]]: _wall(q, 1)
	for q in [[-3.9, 0, -2.66, 3.9, 2.6, -2.34], [0.38, 0, -2.22, 0.72, 1.5, -1.88], [-3.5, 0, -2.3, -1.3, 0.60, -1.2], [1.75, 0, -2.3, 3.7, 0.5, -1.7]]: _wall(q, 2)
	b.bar(POST - Vector3(0.25, 0, 0.25), POST + Vector3(0.25, 1.5, 0.25)) if Blocks.tape != null else _post_bars()
	# the three things: on their wagons, in your hand, and where they belong
	var lit := {"to_key": Vector3(0.35, 0.86, 0.36), "key": Vector3(0.34, 0.32, 0.27), "above": Vector3(0.72, 0.76, 0.76), "below": Vector3(0.50, 0.50, 0.44)}
	for i in 3:
		var three := []
		for k in 3:
			var n: MeshInstance3D = [func(): return thing("freight", "letter", lit), func(): return prop("boat", Vector3(1.45, 1.42, 1.36)), func(): return _bulb_()][i].call(); three.append(n)
		_carry.append(three); var cam: Camera3D = main.walker.cam; three[1].reparent(cam, false); three[1].position = [Vector3(0.17, -0.165, -0.43), Vector3(0.14, -0.175, -0.44), Vector3(0.140, -0.142, -0.37)][i]; three[1].rotation = [Vector3(-0.75, 0.25, 0.10), Vector3(0.0, 0.9, 0.0), Vector3(0.3, 0.0, 2.2)][i]; three[1].scale = Vector3.ONE * [1.0, 0.62, 0.40][i]
		three[0].reparent(here[i], false); three[0].position = THINGS[i] - Vector3(0, 0, -1.55); three[0].rotation = [Vector3(-0.35, 0.2, 0.0), Vector3(0, 0.7, 0), Vector3.ZERO][i]
		if i == 1: three[0].scale = Vector3.ONE * 1.25
		spot(THINGS[i], 2.3, ["take_letter", "boat", "take_bulb"][i], func(): _take_(i), func(): return _where_ == "here" and back == i and has < 0)
		spot([POST + Vector3(0, 1.15, -0.3), SHORE + Vector3(0, 0.3, 0), STAND + Vector3(0, 1.45, 0)][i], 2.2, ["post_it", "float", "fit_bulb"][i], func(): _return(i), func(): return has == i)
	tree_exiting.connect(func(): for c in _carry: if is_instance_valid(c[1]): c[1].queue_free())
	_carry[0][2].visible = false; _carry[1][2].position = Vector3(19.0, 0.03, 4.6); _carry[2][2].position = STAND + Vector3(0, 1.50, 0)
	_kept()


func _post_bars() -> void: for q in [[POST.x - 0.25, 0, POST.z - 0.25, POST.x + 0.25, 1.5, POST.z + 0.25], [STAND.x - 0.12, 0, STAND.z - 0.12, STAND.x + 0.12, 1.5, STAND.z + 0.12]]: _wall(q, -2)


## i: on which wagon; -1: on any; -2: on the platform
func _wall(q: Array, i: int) -> void:
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(q[3] - q[0], q[4] - q[1], q[5] - q[2]); c.shape = s; c.position = Vector3(q[0] + q[3], q[1] + q[4], q[2] + q[5]) * 0.5
	if i == -2: var body := StaticBody3D.new(); body.add_child(c); add_child(body)
	else: c.set_meta("wagon", i); _sides.add_child(c)


const PINK := Color(0.93, 0.66, 0.68)
## Eternal Suburbia: a front garden, a front door, and nothing behind it.
func _garden_(p: Blocks) -> void:
	p.put("flatcar"); p.put("dock_plate"); var g := Color(0.42, 0.51, 0.235)
	for s in [[-3.95, -0.62], [0.62, 3.95]]: p.span(Vector3(s[0], 0.0, -0.72), Vector3(s[1], 0.10, 1.05), g, Blocks.GRASS, false, "xXYzZ")
	for i in 4: p.box(Vector3(0.02 * sin(i * 4.0), 0.035, 0.80 - i * 0.44), Vector3(0.92 - 0.06 * (i % 2), 0.07, 0.36), Color(0.78, 0.76, 0.72), Blocks.SLAB, 0.03 * sin(i * 2.7), false)
	# the front of the house, sawn off
	for q in [[-3.3, -2.46, 0.0, 2.75], [-2.46, -1.34, 0.0, 0.86], [-2.46, -1.34, 2.20, 2.75], [-1.34, -0.56, 0.0, 2.75], [-0.56, 0.56, 2.30, 2.75], [0.56, 1.34, 0.0, 2.75], [1.34, 2.46, 0.0, 0.86], [1.34, 2.46, 2.20, 2.75], [2.46, 3.3, 0.0, 2.75]]: p.span(Vector3(q[0], q[2], -0.86), Vector3(q[1], q[3], -0.74), PINK, Blocks.PLANK, false)
	p.span(Vector3(-0.56, 0.0, -0.9), Vector3(0.56, 0.14, -0.5), Color(0.74, 0.72, 0.68), Blocks.CONCRETE, false)
	p.put("doorcase", Vector3(0, 0, -0.74)); p.put("front_door", Vector3(0, 0, -0.78), 0.0, Color(0.95, 0.80, 0.36))
	for s in [-1, 1]: p.put("window", Vector3(s * 1.90, 1.53, -0.74)); p.put("window_box", Vector3(s * 1.90, 0.84, -0.74)); p.put("geraniums", Vector3(s * 1.90, 0.84, -0.66)); p.span(Vector3(s * 1.90 - 0.5, 0.93, -0.87), Vector3(s * 1.90 + 0.5, 2.13, -0.85), Color(0.24, 0.30, 0.36), Blocks.PLAIN, false, "Z")
	p.quad(Vector3(-3.5, 2.62, -0.45), Vector3(3.5, 2.62, -0.45), Vector3(3.5, 3.10, -0.92), Vector3(-3.5, 3.10, -0.92), Color(0.56, 0.54, 0.60), Blocks.SHINGLE); p.quad(Vector3(3.5, 2.60, -0.45), Vector3(-3.5, 2.60, -0.45), Vector3(-3.5, 2.60, -0.86), Vector3(3.5, 2.60, -0.86), Color(0.95, 0.94, 0.92), Blocks.PLAIN); p.box(Vector3(0, 2.60, -0.44), Vector3(7.04, 0.12, 0.03), Color(0.95, 0.94, 0.92), Blocks.PLAIN, 0.0, false)
	# its fence, and the letter box by the path
	for s in [-1, 1]: for k in 2: p.put("pickets", Vector3(s * (2.38 + k * 1.44 - 0.06), 0.02, 0.92), 0.0, Color.WHITE, Vector2(0.02 * sin(k + s), 0)); p.put("picket_post", Vector3(s * (1.60 + k * 1.46), 0, 0.92), 0.2 * k)
	p.put("mailpost", Vector3(1.05, 0.02, -0.17)); p.put("mailbox", Vector3(1.05, 0.02, -0.17), 0.0, Color(0.55, 0.72, 0.84))


## The Pool Complex: a corner of it, with water in.
func _tub(p: Blocks) -> void:
	p.put("flatcar"); p.put("dock_plate"); var white := Color(0.94, 0.96, 0.95); var teal := Color(0.36, 0.66, 0.66)
	p.span(Vector3(-3.95, 0.0, 0.10), Vector3(3.95, 0.035, 1.06), white, Blocks.TILE, false, "YxXzZ")
	p.span(Vector3(-3.72, 0.0, -1.08), Vector3(3.72, 0.06, 0.02), Color(0.62, 0.84, 0.84), Blocks.TILE, false, "Y")
	p.span(Vector3(-3.72, 0.0, -0.10), Vector3(3.72, 0.52, 0.05), white, Blocks.TILE, false); for s in [-1, 1]: p.span(Vector3(s * 3.72, 0.0, -1.10), Vector3(s * 3.92, 0.52, 0.05), white, Blocks.TILE, false)
	p.span(Vector3(-3.95, 0.52, -0.13), Vector3(3.95, 0.58, 0.09), teal, Blocks.TILE, false); for s in [-1, 1]: p.span(Vector3(s * 3.69, 0.52, -1.10), Vector3(s * 3.95, 0.58, -0.13), teal, Blocks.TILE, false)
	# the wall behind, with a round window in it that there's only sky in
	p.span(Vector3(-3.95, 0.0, -1.22), Vector3(-2.3, 2.5, -1.10), white, Blocks.TILE, false); p.span(Vector3(-2.3, 0.0, -1.22), Vector3(-0.9, 0.95, -1.10), white, Blocks.TILE, false); p.span(Vector3(-2.3, 2.2, -1.22), Vector3(-0.9, 2.5, -1.10), white, Blocks.TILE, false); p.span(Vector3(-0.9, 0.0, -1.22), Vector3(3.95, 2.5, -1.10), white, Blocks.TILE, false)
	p.span(Vector3(-3.95, 1.52, -1.10), Vector3(-2.3, 1.72, -1.092), teal, Blocks.TILE, false, "Z"); p.span(Vector3(-0.9, 1.52, -1.10), Vector3(3.95, 1.72, -1.092), teal, Blocks.TILE, false, "Z"); p.span(Vector3(-4.0, 2.5, -1.26), Vector3(4.0, 2.56, -1.06), teal, Blocks.TILE, false)
	p.put("lifebelt", Vector3(2.3, 1.05, -1.09)); p.put("pool_clock", Vector3(0.75, 2.10, -1.09)); p.put("pool_light", Vector3(-3.0, 0.30, -1.09)); p.put("pool_light", Vector3(1.6, 0.30, -1.09)); p.put("duck", Vector3(-2.6, 0.43, -0.62), 0.9); p.put("towel_hung", Vector3(3.3, 1.55, -1.09)); p.put("flipflops", Vector3(2.9, 0.035, 0.62), 0.6)


## The Shopping District: a counter's worth, a bed with a palm, and the lamp.
func _shop(p: Blocks) -> void:
	p.put("flatcar"); p.put("dock_plate"); var cream := Color(0.93, 0.88, 0.78)
	p.span(Vector3(-3.95, 0.0, -1.10), Vector3(3.95, 0.04, 1.06), Color(0.86, 0.82, 0.76), Blocks.MARBLE, false, "YxXzZ")
	p.span(Vector3(-3.95, 0.04, -1.22), Vector3(3.95, 2.55, -1.10), cream, Blocks.PLAIN, false); p.span(Vector3(-4.0, 2.55, -1.26), Vector3(4.0, 2.68, -1.04), Color(0.95, 0.92, 0.85), Blocks.PLAIN, false); p.span(Vector3(-3.95, 0.04, -1.10), Vector3(3.95, 0.22, -1.08), Color(0.44, 0.34, 0.25), Blocks.PLANK, false, "YZ")
	p.put("awning_a", Vector3(2.55, 2.30, -1.10)); p.put("shop_counter", Vector3(2.72, 0.04, -0.62)); p.put("till", Vector3(3.15, 0.94, -0.62), 0.0); p.put("gumball", Vector3(1.55, 0.04, 0.40), 0.0, Color(0.95, 0.42, 0.36)); p.put("mall_bench", Vector3(-2.55, 0.04, 0.55), 0.0)
	p.put("wall_shelf", Vector3(2.6, 1.5, -1.09)); p.put("blade_sign", Vector3(-1.45, 2.15, -1.10)); p.put("bulb_stand", Vector3(0.55, 0.04, -0.50), 0.0); p.box(Vector3(-2.4, 0.045, -0.55), Vector3(2.1, 0.11, 1.0), Color(0.46, 0.37, 0.28), Blocks.EARTH, 0.0, false, "Y")


## It comes in, and stops with the next wagon at the gate; it goes on by one when what was on it is where it belongs.
func _haul(delta: float, w: Walker, going: bool) -> void:
	_since += delta if going else 0.0
	match _where_:
		"":
			_far = -400.0
			if done_ == 2 and back < 3 and going and _since > 1.6: _where_ = "come"; _since = 0.0; main.sound.play("wagon", -4.0); main.ui.say("last_freight", 1.0)
		"come":
			var k := clampf(_since / 8.5, 0.0, 1.0); _far = lerpf(-78.0, back * LONG, 1.0 - pow(1.0 - k, 2.4))
			if k >= 1.0: _stop()
		"here":
			if back * LONG != _far and w.position.z > 0.5: _where_ = "on" if back < 3 else "off"; _was = _far; _since = -1.4
		"on":
			var k := smoothstep(0.0, 1.0, _since / 4.5); if _since > 0.0 and _since - delta <= 0.0: main.sound.play("wagon", -9.0, 0.8)
			_far = lerpf(_was, back * LONG, k)
			if _since >= 4.5: _stop()
		"off":
			if _since > 0.0 and _since - delta <= 0.0: main.sound.play("wagon", -5.0)
			_far = _was + maxf(_since, 0.0) * maxf(_since, 0.0) * 1.1
			if _far > 120.0: _where_ = ""
	var open := _where_ == "here" and back * LONG == _far
	_gate_ = move_toward(_gate_, 1.0 if open or (_where_ == "here" and w.position.z < 0.5) else 0.0, delta * 1.2)
	_goods.position.x = _far; _goods.visible = _far > -200.0; _sides.collision_layer = 1 if _where_ == "here" else 0
	if _tubwater: _tubwater.visible = _goods.visible
	for i in 3:
		var c: Array = _carry[i]; c[0].visible = back == i and has != i or back < i; c[1].visible = has == i and main.mode == "play" and not main.busy
		if i == 1: c[0].position.y = THINGS[1].y - 0.02 + sin(_t * 1.1) * 0.008; c[0].rotation.y = 0.7 + sin(_t * 0.21) * 0.3
	if has >= 0: main.hands.bear(["letter", "boat", "bulb"][has])
	_kindly(delta)
var _gate_ := 0.0
var _tubwater: MeshInstance3D


func _stop() -> void:
	_where_ = "here"; _far = back * LONG; _since = 0.0; main.sound.play("thump", -12.0); main.ui.say("last_w%d" % back, 0.3)
	for c: CollisionShape3D in _sides.get_children(): c.disabled = not int(c.get_meta("wagon")) in [-1, back]


const GLASS_ := Vector3(1.02, 1.00, 0.94)          # an unlit bulb, by day: milk glass
func _bulb_() -> MeshInstance3D: var mi := shining("bulb"); shine_on(mi, 0.0, Vector3(1.0, 0.86, 0.561), GLASS_); return mi
func _take_(i: int) -> void: has = i; main.hands.reach("take", THINGS[i]); main.sound.play(["paper", "paper", "tap"][i], -6.0); main.ui.say("last_got%d" % i)


func _return(i: int) -> void:
	has = -1; back = i + 1; note("back", back); _home[i] = 0.001; main.sound.play(["paper", "drip", "click"][i], -5.0); main.hands.reach("push" if i == 0 else "take", [POST + Vector3(0, 1.16, -0.25), SHORE, STAND + Vector3(0, 1.45, 0)][i])
	for k in 4: main.sound.note([0, 2, 4, 7][k] + i * 2, "bell", -14.0 + k)
	main.ui.say("last_home%d" % i, 0.8); garden.ring([POST + Vector3(0, 0, -0.5), SHORE + Vector3(-0.6, 0, 0), STAND][i], 0.25, 1.1, 30, true, 3)
	if back == 3: main.ui.say("last_all", 4.0)


## What each of them does, once it's home.
func _kept() -> void:
	# the letter: all the others that were waiting to go
	_mail = MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = Real.shelf_mesh("freight", "letter"); m.instance_count = 26; _mail.multimesh = m; _mail.material_override = _carry[0][0].material_override; _mail.custom_aabb = AABB(Vector3(-14, 0, -12), Vector3(36, 30, 26)); _mail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _mail.visible = false; add_child(_mail)
	# the boat: it's not the only one
	for i in 6: var n := prop("boat", Vector3(1.0, 0.98, 0.95)); var g := glow(Vector3(0, 0.10, 0), 0.30, Vector3(1.0, 0.72, 0.36), 0.0, 1.0); g.reparent(n, false); n.scale = Vector3.ONE * (1.25 if i == 0 else 0.9 + 0.2 * (i % 3)); n.position = Vector3(19.0 + i * 2.1, 0.03, [4.6, 6.4, 2.0, 5.2, 3.6, 6.6][i]); n.rotation.y = i * 1.7; n.visible = back > 1; _fleet.append([n, g])
	_carry[1][2].visible = false
	# the bulb: a string of them, all along the platform
	var c := Cord.new(Color(0.16, 0.15, 0.17), 0.011, 0.0, 0.0011, Cord.CABLE); var run := PackedVector3Array()
	for i in 9: run.append(Vector3(-24.0 + i * 6.0, 3.72, 3.6 + 0.5 * (i % 2)))
	c.lay([[run, 0.34, 0.05]]); add_child(c)
	for k in 2: var m2 := MultiMesh.new(); m2.transform_format = MultiMesh.TRANSFORM_3D; var one := shining("bulb"); m2.mesh = one.mesh; m2.instance_count = 16; shine_on(one, float(k)); var mm := MultiMeshInstance3D.new(); mm.multimesh = m2; mm.material_override = one.material_override; mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mm); one.queue_free(); _string_.append(mm)
	for i in 16:
		var t := float(i % 2) * 0.5 + 0.25; var at := run[i / 2].lerp(run[i / 2 + 1], t) - Vector3(0, 0.34 * 4.0 * t * (1.0 - t) + 0.05, 0); _bulbs.append(Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3.ONE * 1.15), at)); _light_one(i, false)
		if i % 2 == 0: var g := glow(at - Vector3(0, 0.05, 0), 0.40, Vector3(1.0, 0.80, 0.50), 0.0); g.visible = false; _string_.append(g)
	for i in 3: if back > i: _home[i] = 60.0


func _kindly(delta: float) -> void:
	for i in 3: if _home[i] > 0.0: _home[i] += delta
	var t: float = _home[0]; _mail.visible = t > 0.0 and t < 16.0
	if _mail.visible:
		for i in 26:
			var u := maxf(0.0, t - 0.4 - i * 0.22); var a := i * 2.4 + u * (0.7 + 0.2 * sin(i)); var r := 0.2 + u * 0.42; var p := POST + Vector3(cos(a) * r - u * 0.5, 1.2 + u * 0.62 + 0.10 * sin(u * 3.0 + i), sin(a) * r * 0.8 - u * 0.62 - 0.2); var big := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(7.5, 9.5, u))
			_mail.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(u * 1.3 + i, a, sin(u * 2.0 + i) * 0.8)).scaled(Vector3.ONE * maxf(big, 0.0001)), p))
	t = _home[1]
	for i in 6:
		var n: MeshInstance3D = _fleet[i][0]; var on := clampf(t - i * 0.9, 0.0, 1.0); n.visible = on > 0.0; if not n.visible: continue
		n.position.y = 0.025 + sin(_t * 1.1 + i * 2.0) * 0.008; n.position.x = 19.0 + i * 2.1 + sin(_t * 0.11 + i) * 0.6 - (1.0 - on) * 0.5; n.rotation.y = i * 1.7 + _t * 0.05; _fleet[i][1].material_override.set_shader_parameter("strength", 0.5 * on)
	t = _home[2]; shine_on(_carry[2][2], clampf(t * 2.0, 0.0, 1.0), Vector3(1.0, 0.86, 0.56), GLASS_); _carry[2][2].visible = back > 2
	for i in 16:
		var on := clampf((t - 0.6 - i * 0.16) * 4.0, 0.0, 1.0); if on > 0.5 and not _lit_[i]: _light_one(i, true)
		if i % 2 == 0: var g: MeshInstance3D = _string_[2 + i / 2]; g.visible = on > 0.0; g.material_override.set_shader_parameter("strength", 0.42 * on)
var _bulbs: Array = []
var _lit_ := []
func _light_one(i: int, on: bool) -> void:
	if _lit_.is_empty(): _lit_.resize(16); _lit_.fill(false)
	_lit_[i] = on; for k in 2: _string_[k].multimesh.set_instance_transform(i, _bulbs[i] if (k == 1) == on else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), _bulbs[i].origin))


func goal() -> Array:
	if _left < 6.5 and done_ == 0: return []
	return ["g_last"] if done_ < 2 else (["g_last_back", back, 3] if back < 3 else (["g_last_lamp"] if done_ < 3 else ["g_last_over"]))


func next() -> Array:
	if _late != "" or _left < 8.0: return []
	if done_ == 2 and back < 3:
		if has >= 0: return ["n_last_put%d" % has, [POST + Vector3(0, 1.16, -0.3), SHORE + Vector3(0, 0.3, 0), STAND + Vector3(0, 1.5, 0)][has]]
		return ["n_last_get", THINGS[back]] if _where_ == "here" else []
	return [["n_power", POWER + Vector3(0, 1.3, -0.1)], ["n_points", POINTS + Vector3(0, 1.1, 0)], ["n_lamp", SIGNAL + Vector3(0, 1.1, 0.1)], ["n_cross", Vector3(0, 0.8, 0.0)]][done_]
