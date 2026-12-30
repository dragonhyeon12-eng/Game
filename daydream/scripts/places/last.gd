extends "res://scripts/places/metro.gd"
## 12, 0:37. The same station, with hardly any of it left. The train goes without you; the one after it leaves from the other side.
## Three switches along the platform: the power, the track, the signals. Then the way across opens, in the middle.

const POWER := Vector3(-28.6, 0, 6.9)
const POINTS := Vector3(-8.2, 0, 1.6)
const SIGNAL := Vector3(9.6, 0, 1.5)
const CUP := Vector3(12.15, 0.465, 7.0)
var done_ := 0                          # how many switches
var _mine: Node3D                       # your train
var _left := 0.0
var _tubes: Node3D
var _power := 0.0
var _lever: Node3D
var _arms: Array = []
var _wagon: Node3D
var _roll := -1.0
var _next_roll := 3.0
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
	worn = 5; half = 33.0; bed = 3; shell(); haze = Vector4(0.93, 0.93, 0.90, 0.0055); bounds = Rect2(-32.4, -16.0, 64.8, 29.0); lowest = -6.0; start = Vector3(-10.0, 0.03, 3.0); start_yaw = -0.35
	air = "summer"; tune = "theme"; motes = {"box": 7.0, "amount": 1.0, "colour": Vector3(1.0, 0.98, 0.88)}; var sun := Vector3(0.35, 0.86, 0.36).normalized(); film = {"key": 0.32, "bloom": 0.5}; done_ = int(noted("done", 0))
	var toward := Vector3(0.35, 0.86, 0.36).normalized(); beams = _shafts(toward); sunny = Vector4(toward.x, toward.y, toward.z, 0.12)
	sky({"top": Vector3(0.44, 0.66, 0.92), "middle": Vector3(0.70, 0.84, 0.96), "low": Vector3(0.95, 0.95, 0.90), "sun": sun, "glow": 0.5, "wisp": Kit.grain(), "wisps": 0.6, "disc": 0.4})
	_ceiling(); _clock(Vector3(-4.8, 3.35, 3.0), PI * 0.5); _clock(Vector3(13.4, 3.35, 3.0), PI * 0.5); _clock(Vector3(0.0, 3.35, -15.52), 0.0, false); _clock(Vector3(-9.0, 3.35, FAR - 3.0), PI * 0.5); clock = 37.0
	_edges(); _switches(); _grown(); b.done(self, look)
	_mine = carriages(-1.55, 1.0); _mine.position.x = 0.0; train = carriages(-6.45, -1.0); train.position.x = -140.0; doors(0.0, false); _full()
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
			var h := _hash(i, 4.0 + s); b.box(Vector3(x - 1.27, 0.56, z), Vector3(0.09, 1.12 + 0.1 * h, 0.14), YELLOW, Blocks.METAL, 0.0, false, "xXyYzZ", Vector3((h - 0.5) * 0.12, 0, (h - 0.5) * 0.16))
			if h < 0.62: b.box(Vector3(x, 0.52, z), Vector3(2.3, 0.86, 0.035), Color(0.80, 0.88, 0.90), Blocks.GLASS, 0.0, false, "xXyYzZ", Vector3((h - 0.3) * 0.2, 0, 0))
		for e in [[-half, -1.6], [1.6, half]]: b.bar(Vector3(e[0], -1.2, z - 0.08), Vector3(e[1], 4.0, z + 0.08))
		for x in [-1.6, 1.6]: b.box(Vector3(x, 0.62, z), Vector3(0.12, 1.24, 0.18), YELLOW, Blocks.METAL, 0.0, false)
		var bar := StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(3.2, 4.0, 0.14); c.shape = sh; bar.add_child(c); bar.position = Vector3(0, 1.6, z); add_child(bar)
		var two := []; for q in [-1, 1]: var g := part(func(p: Blocks): p.box(Vector3(q * 0.78, 0.60, 0), Vector3(1.54, 1.0, 0.035), Color(0.80, 0.88, 0.90), Blocks.GLASS, 0.0, false); p.box(Vector3(q * 0.78, 1.12, 0), Vector3(1.54, 0.05, 0.05), YELLOW, Blocks.METAL, 0.0, false)); g.position.z = z; two.append(g)
		_middle.append([bar, two])
	# a bridge, folded away under the edge until the signals say
	_bridge = part(func(p: Blocks): for i in 26: p.box(Vector3(0, -0.06, -0.15 - i * 0.306), Vector3(2.9, 0.12, 0.28), Color(0.80, 0.64, 0.46).darkened(0.08 * (i % 3)), Blocks.BOARD, 0.0, false); for x in [-1.42, 1.42]: p.box(Vector3(x, 0.02, -4.0), Vector3(0.08, 0.10, 7.96), YELLOW, Blocks.PLAIN, 0.0, false)); _bridge.scale.z = 0.01
	_span = StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(3.2, 0.3, 8.4); c.shape = sh; _span.add_child(c); for x in [-1.62, 1.62]: var e := CollisionShape3D.new(); var eh := BoxShape3D.new(); eh.size = Vector3(0.1, 3.0, 8.0); e.shape = eh; e.position = Vector3(x, 1.5, 0); _span.add_child(e)
	_span.position = Vector3(0, -0.15, -4.0); add_child(_span)


func _switches() -> void:
	var was := b; b = Blocks.new(); var grey := Color(0.60, 0.66, 0.64); var steel := Color(0.44, 0.46, 0.48)
	b.box(POWER + Vector3(0, 0.95, 0.2), Vector3(1.3, 1.9, 0.5), grey, Blocks.METAL); b.box(POWER + Vector3(0, 1.25, -0.07), Vector3(1.0, 1.1, 0.04), Color(0.26, 0.28, 0.30), Blocks.PLAIN, 0.0, false); b.box(POWER + Vector3(0, 2.02, 0.15), Vector3(1.36, 0.16, 0.6), YELLOW, Blocks.PLAIN, 0.0, false); for i in 3: b.post(POWER + Vector3(-0.4 + i * 0.4, 1.9, 0.3), POWER + Vector3(-0.4 + i * 0.4, TOP, 0.3), 0.045, steel, Blocks.METAL, 8)
	_arms.append(part(func(p: Blocks): p.box(Vector3(0, 0.16, 0), Vector3(0.07, 0.36, 0.05), Color(0.88, 0.36, 0.30), Blocks.PLAIN, 0.0, false); p.post(Vector3(-0.14, 0, 0), Vector3(0.14, 0, 0), 0.05, steel, Blocks.METAL, 10))); _arms[0].position = POWER + Vector3(0, 1.22, -0.12)
	b.box(POINTS + Vector3(0, 0.14, 0), Vector3(0.6, 0.28, 0.9), steel, Blocks.METAL); _arms.append(part(func(p: Blocks): p.post(Vector3.ZERO, Vector3(0, 1.15, 0), 0.03, steel, Blocks.METAL, 8); p.lump(Vector3(0, 1.2, 0), Vector3(0.07, 0.09, 0.07), Color(0.88, 0.36, 0.30), Blocks.PLAIN, 0.0, 6, 10))); _arms[1].position = POINTS + Vector3(0, 0.26, 0); _arms[1].rotation.z = 0.5
	b.box(SIGNAL + Vector3(0, 0.62, 0), Vector3(0.7, 1.24, 0.42), grey, Blocks.METAL); b.box(SIGNAL + Vector3(0, 1.30, 0), Vector3(0.78, 0.12, 0.5), YELLOW, Blocks.PLAIN, 0.0, false); _arms.append(part(func(p: Blocks): p.box(Vector3(0, 0, -0.02), Vector3(0.22, 0.22, 0.05), Color(0.88, 0.36, 0.30), Blocks.PLAIN, 0.0, false))); _arms[2].position = SIGNAL + Vector3(0, 0.98, 0.24); _arms[2].rotation.y = PI
	for i in 3:
		var at: Vector3 = [POWER + Vector3(0, 1.3, -0.1), POINTS + Vector3(0, 1.0, 0), SIGNAL + Vector3(0, 1.1, 0.2)][i]
		spot(at, 2.0, ["power", "points", "signal_on"][i], func(): _pull(i), func(): return done_ <= i)
	for q in [Vector3(-3.0, 0, 0.75), Vector3(3.0, 0, 0.75), Vector3(3.0, 0, FAR - 0.75)]:          # signals by the crossing
		b.post(q, q + Vector3(0, 2.7, 0), 0.05, steel, Blocks.METAL, 8, -1.0, true); b.box(q + Vector3(0, 2.6, 0), Vector3(0.30, 0.66, 0.20), Color(0.20, 0.20, 0.24), Blocks.PLAIN, 0.0, false)
		var f := 1.0 if q.z > 0.0 else -1.0; var l := part(func(p: Blocks): p.post(Vector3(0, 0, 0), Vector3(0, 0, 0.03 * f), 0.10, Color(1.0, 0.42, 0.36), Blocks.LIT, 14)); l.position = q + Vector3(0, 2.76, 0.10 * f); var g := part(func(p: Blocks): p.post(Vector3(0, 0, 0), Vector3(0, 0, 0.03 * f), 0.10, Color(0.50, 0.96, 0.62), Blocks.LIT, 14)); g.position = q + Vector3(0, 2.44, 0.10 * f); l.visible = false; g.visible = false; _lit.append([l, g, glow(q + Vector3(0, 2.76, 0.16 * f), 0.01, Vector3(1.0, 0.40, 0.34), 0.6), glow(q + Vector3(0, 2.44, 0.16 * f), 0.01, Vector3(0.45, 1.0, 0.60), 0.6)])
	b.done(self, clean); b = was
	_tubes = part(func(p: Blocks): for z in [1.7, 5.7, FAR - 1.7, FAR - 5.7]: for i in int(half * 2.0 / 4.5): if _hash(i, z) > 0.35: p.box(Vector3(-half + 2.25 + i * 4.5, TOP - 0.205, z), Vector3(3.0, 0.02, 0.34), Color(1.0, 0.96, 0.84), Blocks.LIT, 0.0, false, "yxXzZ")); _tubes.visible = false
	_wagon = part(func(p: Blocks):
		for i in 3:
			var x := i * -8.4; p.box(Vector3(x, -0.20, 0), Vector3(7.6, 0.24, 2.3), Color(0.30, 0.30, 0.35), Blocks.METAL, 0.0, false); p.box(Vector3(x, 0.62, 0), Vector3(7.4, 1.4, 2.3), [Color(0.72, 0.46, 0.42), Color(0.52, 0.62, 0.70), Color(0.76, 0.66, 0.46)][i], Blocks.PLANK, 0.0, false); p.box(Vector3(x, 1.28, 0), Vector3(7.0, 0.1, 2.0), Color(0.36, 0.44, 0.20), Blocks.GRASS, 0.0, false)
			for q in [-2.8, -1.8, 1.8, 2.8]: for s in [-0.72, 0.72]: p.post(Vector3(x + q, -0.52, s - 0.06), Vector3(x + q, -0.52, s + 0.06), 0.38, Color(0.44, 0.44, 0.48), Blocks.METAL, 14)); _wagon.position = Vector3(-400, 0, -1.55)
	for i in 3: sow([[Vector3(i * -8.4, 1.33, 0), Vector2(3.3, 0.9)]], 14.0, 0.5, 90 + i, 1.2, _wagon)
	var cup := prop("cup"); cup.position = CUP; glow(CUP + Vector3(0, 0.16, 0), 0.30, Vector3(1.0, 0.97, 0.92), 0.22); spot(CUP, 1.9, "warm", func(): set_meta("cup", true); main.sound.note(4, "bell", -12.0); main.ui.say("last_cup"), func(): return not has_meta("cup"))


## What's climbed in, and up.
func _grown() -> void:
	for x in PILLARS: for s in 2: var c := Vector3(x * (1.0 if s == 0 else -1.0), 0, 4.3 if s == 0 else FAR - 4.3); for k in 5: b.lump(c + Vector3(cos(k * 2.2 + x) * 0.30, 0.3 + k * 0.62, sin(k * 2.2 + x) * 0.30), Vector3(0.34, 0.42, 0.34) * (1.0 - k * 0.09), Color(0.34, 0.50, 0.20).lerp(Color(0.52, 0.66, 0.30), _hash(k, x)), Blocks.LEAF, 0.22, 6, 9, k)
	var ts := [Vector3(20.5, -0.05, 3.2), Vector3(-20.0, -0.05, FAR - 3.4)]; Blocks.trees(self, ts.map(func(q): return Transform3D(Basis.IDENTITY, q)), look, 2)
	for q in ts: b.bar(q - Vector3(0.2, 0, 0.2), q + Vector3(0.2, 2.5, 0.2))
	pond(16.0, half, 0.4, WIDE, 0.02, {"tint": Vector3(0.46, 0.60, 0.50), "body": 0.22, "keen": 3.2, "shore": Vector4(18.4, 1.0, 5.0, 1.0)})
	sow([[Vector3(-14.0, -1.14, -4.0), Vector2(18.0, 0.8)], [Vector3(14.0, -1.14, -4.0), Vector2(18.0, 0.8)]], 7.0, 0.35, 71, 1.4)
	var c := Cord.new(Color(0.20, 0.19, 0.23), 0.010); var runs := []; for i in 8: var x := -28.0 + i * 7.4; runs.append([PackedVector3Array([Vector3(x, TOP - 0.05, 1.2 + fmod(i * 2.7, 5.0)), Vector3(x + 6.0, TOP - 0.05, FAR - 1.4 - fmod(i * 1.9, 4.0))]), 0.9 + 0.3 * (i % 3), 0.2])
	c.lay(runs); add_child(c); for q in [[-19.0, 1.17, 0.14, 0.4], [6.0, 1.17, 0.14, 2.2], [6.3, 1.17, 0.14, 2.9]]: bird(Vector3(q[0], q[1], q[2]), q[3], 1.3)


## Every flower you've left anywhere is on it. And one seat's empty.
func _full() -> void:
	var where := []
	for i in 3: var x := (i - 1) * PITCH; where.append([Vector3(x, 0.01, 0), Vector2(7.6, 0.85)]); for s in [-1, 1]: for w in [[-6.85, 0.7], [-2.7, 1.9], [2.7, 1.9], [6.85, 0.7]]: if not (i == 1 and s > 0 and w[0] == 2.7): where.append([Vector3(x + w[0], 0.46, s * 1.12), Vector2(w[1], 0.17)])
	sow(where, 26.0, 0.72, 55, 1.35, train)
	var c := Vector3(2.7, 0.46, 1.10); var h := Blocks.new(); h.cell = 0.0; h.solid = false; h.box(c + Vector3(0, 0.02, -0.05), Vector3(0.52, 0.05, 0.40), Color(0.70, 0.80, 0.76)); h.box(c + Vector3(0, 0.30, 0.18), Vector3(0.52, 0.48, 0.04), Color(0.70, 0.80, 0.76)); h.done(train, clean)


# ---------------------------------------------------------------- the switches

func _pull(i: int) -> void:
	if i > done_: main.sound.play("click", -10.0); main.ui.say("last_off"); return
	done_ = i + 1; note("done", done_); main.sound.play(["click", "crank", "click"][i], -5.0); for k in 3: main.sound.note(i + k * 2, "bell", -13.0)
	main.ui.say("last_%d" % (i + 2), 0.8); _next_roll = 2.0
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
	_power = move_toward(_power, 1.0 if done_ > 0 else 0.0, delta * 0.5); _tubes.visible = _power > 0.0 and (_power >= 1.0 or fmod(_t * 7.0, 1.0) < _power); for m: ShaderMaterial in [look, clean]: m.set_shader_parameter("on2", Vector4(_power if _tubes.visible else 0.0, 0, 0, 0))
	_arms[0].rotation.x = lerpf(_arms[0].rotation.x, PI if done_ > 0 else 0.0, 1.0 - exp(-delta * 6.0)); _arms[1].rotation.z = lerpf(_arms[1].rotation.z, -0.5 if done_ > 1 else 0.5, 1.0 - exp(-delta * 5.0)); _arms[2].scale.z = 0.4 if done_ > 2 else 1.0
	for l in _lit: var red := done_ in [1, 2] and fmod(_t, 1.2) < 0.7; var green := done_ > 2; l[0].visible = red; l[1].visible = green; l[2].scale = Vector3.ONE * (0.9 if red else 0.01); l[3].scale = Vector3.ONE * (0.9 if green else 0.01)
	if _roll >= 0.0:
		_roll += delta; _x = -70.0 + _roll * 15.0; _wagon.position.x = _x
		if _x > 110.0: _roll = -1.0; _next_roll = 9.0; _wagon.position.x = -400.0
	elif done_ == 2 and going:
		_next_roll -= delta
		if _next_roll < 0.0: _roll = 0.0; main.sound.play("wagon", -5.0)
	if done_ > 2 and _roll < 0.0: _k = move_toward(_k, 1.0, delta * 0.28)
	_bridge.scale.z = maxf(0.01, smoothstep(0.0, 1.0, _k)); _span.collision_layer = 1 if _k >= 1.0 else 0
	for q in 2:
		var open := smoothstep(0.6, 1.0, _k); _middle[q][0].collision_layer = 0 if _k >= 1.0 and not (q == 1 and _late != "") else 1
		if q == 1 and _late != "": open = 0.0
		for i in 2: _middle[q][1][i].position.x = (-1.0 if i == 0 else 1.0) * open * 1.50
	under = "stone" if w.position.z < 0.2 and w.position.z > FAR - 0.2 else ("grass" if _gone(int((w.position.x + half) / 1.2), clampi(int(((w.position.z - EDGE) if w.position.z > 0 else (FAR - EDGE - w.position.z)) / 1.2), 0, 5), 0 if w.position.z > 0 else 1) else "tile")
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
			if _s > 10.0 and not finished: finish(); main.finale()


func breathed(n: int) -> void: if n == 2: main.ui.say("last_sit")
func allowed(p: Vector3) -> bool: return p.z > EDGE or p.z < FAR - EDGE


func next() -> Array:
	if _late != "" or _left < 8.0: return []
	return [["n_power", POWER + Vector3(0, 1.3, -0.1)], ["n_points", POINTS + Vector3(0, 1.1, 0)], ["n_lamp", SIGNAL + Vector3(0, 1.1, 0.1)], ["n_cross", Vector3(0, 0.8, 0.0)]][done_]
