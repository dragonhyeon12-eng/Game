extends Plain
## 10, THE HIGH WIRES: the road from The Wires, after somebody made it taller. Three wires are down, and the way to them is in the fog.
## (The birds know. Whistle, and listen for which side they answer from.)

const TUNE := [3, 4, 6, 5, 3, 2, 1, 2]
const CRANKS := [Vector3(-20, 0, 38), Vector3(18, 0, 8), Vector3(40, 0, -28)]
const FACES := [0.5, -0.9, -1.4]        # which way each is turned
const RAIL := -52.0
const CROSS := 30.0
const DRAIN := Vector3(34.0, 0.0, -68.0)
const FOG := Vector4(0.725, 0.715, 0.785, 0.027)
const HIGH := 30.0                      # how far up the gaps in the cloud are
const LANDS := [Vector4(-51.0, 57.5, 3.2, 2.2), Vector4(-31.0, 50.5, 2.6, 3.2), Vector4(-20.6, 37.0, 2.4, 2.0), Vector4(-9.0, 33.0, 1.5, 2.6), Vector4(3.0, 15.0, 2.6, 1.6), Vector4(17.6, 9.0, 2.6, 2.4), Vector4(5.0, -7.0, 1.5, 2.6), Vector4(13.0, -22.0, 2.2, 1.6), Vector4(38.6, -26.6, 2.8, 2.6), Vector4(30.0, -45.5, 2.4, 1.5), Vector4(33.4, -65.4, 2.6, 2.4), Vector4(-42.0, 40.0, 2.2, 1.4)]
const YELLOW := Color(0.96, 0.76, 0.28)
var _road := Curve3D.new()
var _poles: Array = []                  # beside the road
var _down: Array = []                   # the three: {a, b, up: 0..1, cord, handle, lamp, i}
var _winding := -1
var _creak := 0.0
var _lamps: Array = []                  # on the signal, one for each
var _arm: Array = []                    # the barriers: {n, k, to, bar}
var _button: Node3D
var _wagon: Node3D
var _roll := -1.0
var _passed := false
var _here := {}
var _song := 0
var _since := 99.0
var _answer := -1.0
const STANDING := [[Vector2(-30, 50.5), 4], [Vector2(2.5, 14), 3], [Vector2(20, -31.5), 4]]          # where on the road, and how many
var _about: Array = []
var _took := 0.0
var _flock: Array = []                  # the ones that show you: Fowl.flier, and t, from, to
var _wheel: Array = []                  # the ones going round, a long way up
var _sky: ShaderMaterial
var _fog := 1.0
var _clear := false
var _pipe: Node3D
var _t := 0.0
var _bell := 0.0


func build() -> void:
	tune = "verge"; air = "fog"; under = "grass"; haze = FOG; vapour = {"body": Vector4(0.042, 0.15, 0.9, 0.85), "own": Vector3(0.90, 0.88, 1.06), "drift": Vector3(0.35, 0.0, 0.16)}; bed = 0; film = {"sat": 0.92, "bloom": 0.40, "low": Vector3(0.97, 0.98, 1.06), "high": Vector3(1.02, 1.0, 0.97), "lift": 0.015}; var sun := Vector3(-0.6, 0.30, -0.74).normalized()
	# where the sun gets through: shafts of it, down on to the road and the winches (as in tools/bake/wires.py)
	var s := Vector3(-0.35, 0.80, -0.48); var gaps := PackedVector4Array(); for q: Vector4 in LANDS: gaps.append(Vector4(q.x + s.x / s.y * HIGH, q.y + s.z / s.y * HIGH, q.z, q.w))
	beams = {"open_at": gaps, "opens": gaps.size(), "pane": Vector4(0, 1, 0, HIGH), "pane_u": Vector3(1, 0, 0), "pane_v": Vector3(0, 0, 1), "air_lo": Vector3(-96, 0, -108), "air_hi": Vector3(96, HIGH, 96), "beam_fade": HIGH * 0.62, "beam": Vector4(1.0, 0.90, 0.78, 0.105), "sun_day": s.normalized(), "sun_late": s.normalized()}
	around = [Vector3(-22, 3, 41), Vector3(-80, 0, -60), Vector3(60, 60, 90)]; shaded = Vector4(-78, -78, 1.0 / 156.0, 1.0 / 156.0); shade_out = Vector3(0.81, 0.79, 0.86)
	light({"damp": 0.42, "shaft": Vector3(1.0, 0.80, 0.62), "to_key": s.normalized(), "key": Vector3(0.20, 0.17, 0.16), "above": Vector3(0.86, 0.84, 0.90), "below": Vector3(0.70, 0.67, 0.70), "outside": 0.0}); sunny = Vector4(sun.x, sun.y, sun.z, 0.10)
	_sky = sky({"misty": 1.0, "top": Vector3(0.61, 0.625, 0.745), "middle": Vector3(0.69, 0.685, 0.77), "low": Vector3(0.725, 0.715, 0.785), "sun": sun, "sun_colour": Vector3(1.0, 0.80, 0.70), "glow": 0.10, "wisp": Kit.grain(), "wisps": 0.0, "disc": 0.0}).material_override
	motes = {"box": 9.0, "amount": 0.7, "open": 1.0, "size": 1.6, "colour": Vector3(1.0, 0.98, 1.0), "drift": Vector3(0.10, 0.02, 0.06)}
	litter = {"stones": Vector3(0, 0.85, 0.35), "flats": Vector3(0, 0.20, 0.16), "papers": 0.04, "twigs": Vector3(0, 0.30, 0.30), "leaf_a": Vector3(0.44, 0.36, 0.22), "leaf_b": Vector3(0.64, 0.56, 0.34), "wind": Vector2(0.45, 0.20)}; bounds = Rect2(-66.0, -68.4, 134.0, 140.0); start = Vector3(-59.0, 0.32, 61.6); start_yaw = -PI * 0.5; garden.light = Color(0.94, 0.92, 0.96)
	var line := [Vector2(-56, 61.5), Vector2(-44, 60), Vector2(-32, 52), Vector2(-22, 45), Vector2(-11, 37), Vector2(-2, 25), Vector2(3, 12), Vector2(4, -2), Vector2(8, -16), Vector2(17, -28), Vector2(26, -38), Vector2(CROSS, -47), Vector2(CROSS, -57), Vector2(31.5, -62), Vector2(34, -69)]
	for q in line: _road.add_point(Vector3(q.x, 0, q.y))
	for i in range(1, line.size() - 1): var d := (_road.get_point_position(i + 1) - _road.get_point_position(i - 1)) / 6.0; _road.set_point_in(i, -d); _road.set_point_out(i, d)
	_land(); _tall(); halt(Vector3(-60, 0, 61.5), "highwires"); _fallen(); _railway(); _way_out(); b.done(self, look); _birds()
	_here = spot(Vector3.ZERO, 99.0, "whistle", _whistle, func(): return _answer < 0.0 and not _busy_here())
	main.ui.say("highwires_0", 4.0); main.ui.say("highwires_1", 6.0); words()
	if _all(): _go(true)


# ---------------------------------------------------------------- the road

func _land() -> void:
	var long := _road.get_baked_length(); var bare := [Rect2(-68, 50, 14, 19), Rect2(-75, RAIL - 2.6, 160, 5.2), Rect2(CROSS - 4.2, -57, 8.4, 11)]
	for c in CRANKS: bare.append(Rect2(c.x - 1.0, c.z - 1.0, 2.0, 2.0))
	var n := int(long / 0.5)
	for i in n:
		var p := _road.sample_baked(i * 0.5)
		if sin(i * 0.061) > 0.80 and i > 60: continue           # (here and there the grass has it)
		for k in 7: var s := (k - 3) * 0.9; var r := _right(i * 0.5) * s; bare.append(Rect2(p.x + r.x - 0.45, p.z + r.z - 0.45, 0.9, 0.9))
	field = Field.new(); add_child(field); field.level(Rect2(-78, -78, 156, 156), 0.5, bare, Color(0.44, 0.51, 0.29), Vector3(-0.35, 0.80, -0.48), 1.0, 0.6, "highwires_lawn")
	var g := Color(0.44, 0.51, 0.29); flat(-300, 300, RAIL + 2.6, 300, 0.0, g, Blocks.GRASS); flat(-300, 300, -300, RAIL - 2.6, 0.0, g, Blocks.GRASS); flat(-300, 300, RAIL - 2.6, RAIL + 2.6, 0.0, Color(0.62, 0.58, 0.57), Blocks.ROAD); b.bar(Vector3(-90, -1, -90), Vector3(90, 0, 90))
	var c := Color(0.50, 0.49, 0.54); var m := int(long / 1.6)
	for i in m:
		var a := _road.sample_baked(i * long / m); var e := _road.sample_baked((i + 1) * long / m); var ra := _right(i * long / m) * 3.0; var re := _right((i + 1) * long / m) * 3.0; var y := Vector3(0, 0.014, 0); var u := i * long / m; var v := (i + 1) * long / m
		b.quad(a - ra + y, a + ra + y, e + re + y, e - re + y, c, Blocks.ROAD, 1.0, 1.0, [Vector2(-3, -u), Vector2(3, -u), Vector2(3, -v), Vector2(-3, -v)])
		if i % 4 == 1: b.quad(a - ra * 0.03 + y * 1.8, a + ra * 0.03 + y * 1.8, e + re * 0.03 + y * 1.8, e - re * 0.03 + y * 1.8, Color(0.94, 0.93, 0.92))
		for s in [-1, 1]: b.quad(a + ra * (0.92 * s) - ra * 0.02 + y * 1.8, a + ra * (0.92 * s) + ra * 0.02 + y * 1.8, e + re * (0.92 * s) + re * 0.02 + y * 1.8, e + re * (0.92 * s) - re * 0.02 + y * 1.8, Color(0.90, 0.89, 0.90))
	var rng := RandomNumberGenerator.new(); rng.seed = 12; var ts := []; var bs := []
	for i in 90:
		var p := Vector3(rng.randf_range(-72, 72), 0, rng.randf_range(-44, 72)); var near := _road.get_closest_point(p).distance_to(p); var free := near > 7.0 and CRANKS.all(func(q): return q.distance_to(p) > 7.0) and p.distance_to(Vector3(-60, 0, 61)) > 11.0
		if not free: continue
		var t := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (rng.randf() * 0.0 + rng.randf_range(0.8, 1.35))), p)
		if i % 3 == 0: ts.append(t); b.bar(p - Vector3(0.2, 0, 0.2), p + Vector3(0.2, 2.5, 0.2))
		else: bs.append(t)
	Blocks.trees(self, ts, look); Blocks.bushes(self, bs, look)


func _right(s: float) -> Vector3: var d := _road.sample_baked(minf(s + 0.4, _road.get_baked_length())) - _road.sample_baked(maxf(s - 0.4, 0.0)); return Vector3(-d.z, 0, d.x).normalized()


# ---------------------------------------------------------------- the poles

const ARMS := [12.0, 25.0, 38.0]

func _tall() -> void:
	var p := Blocks.new(); p.cell = 0.0; var wood := Color(0.50, 0.44, 0.44); var iron := Color(0.36, 0.36, 0.42)
	p.post(Vector3.ZERO, Vector3(0, 46, 0), 0.30, wood, Blocks.BOARD, 10, 0.16)
	for y in ARMS:
		for o in [0.0, -1.0]:
			p.box(Vector3(0, y + o, 0), Vector3(3.4, 0.14, 0.16), wood.darkened(0.1), Blocks.BOARD, 0.0, false)
			for x in [-1.5, -0.8, 0.8, 1.5]: p.post(Vector3(x, y + o + 0.07, 0), Vector3(x, y + o + 0.24, 0), 0.05, Color(0.86, 0.90, 0.92), Blocks.PLAIN, 6, 0.03)
	for i in 40: p.box(Vector3(0.30 if i % 2 else -0.30, 2.6 + i * 0.75, 0), Vector3(0.26, 0.03, 0.03), iron, Blocks.METAL, 0.0, false)
	p.box(Vector3(0, 1.9, 0.27), Vector3(0.34, 0.44, 0.03), YELLOW, Blocks.PLAIN, 0.0, false)
	var at := []; var long := _road.get_baked_length(); var s := 16.0; var k := 0
	while s < long - 26.0:
		var q := _road.sample_baked(s) - _right(s) * (4.9 if k % 7 != 5 else -4.9); var d := _right(s); _poles.append(q); at.append(Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), q)); s += 21.0; k += 1
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 70:
		var q := Vector3(rng.randf_range(-76, 76), 0, rng.randf_range(-44, 76))
		if _road.get_closest_point(q).distance_to(q) < 9.0 or CRANKS.any(func(c): return c.distance_to(q) < 10.0) or at.any(func(t): return t.origin.distance_to(q) < 13.0): continue
		at.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI), q))
	for i in 3: var c: Vector3 = CRANKS[i]; at.append(Transform3D(Basis(Vector3.UP, FACES[i]), c))
	for t in at: b.bar(t.origin - Vector3(0.26, 0, 0.26), t.origin + Vector3(0.26, 4, 0.26))
	Blocks.many(self, p.mesh(), at, look)
	var c := Cord.new(Color(0.30, 0.29, 0.36), 0.022, 0.04, 0.0009, Cord.CABLE); add_child(c); var runs := []
	for y in ARMS: for x in [-1.5, 1.5, 0.8]:
		var pts := PackedVector3Array(); for i in _poles.size(): var d: Vector3 = at[i].basis.x; pts.append(_poles[i] + d * x + Vector3(0, y + 0.24, 0))
		runs.append([pts, 0.9, 0.2])
	c.lay(runs, 7)
	_top_birds(at)


## A wire that's come down, and the winch at the foot of its pole.
func _fallen() -> void:
	var done := int(noted("wires", 0))
	for i in 3:
		var c: Vector3 = CRANKS[i]; var near: Vector3 = _poles[0]
		for q in _poles: if absf(q.distance_to(c) - 21.0) < absf(near.distance_to(c) - 21.0): near = q
		var f: float = FACES[i]; var was := b.here; b.here = Transform3D(Basis(Vector3.UP, f), c)
		b.put("winch"); b.put("toolbox", Vector3(-0.75, 0, 0.4), 0.4); b.bar(Vector3(-0.55, 0, 0.28), Vector3(0.55, 1.2, 1.22)); b.here = was
		var turn := Transform3D(Basis(Vector3.UP, f), c)
		var h := part(func(p: Blocks): p.put("crank")); h.transform = turn * Transform3D(Basis.IDENTITY, Vector3(0.38, 0.86, 0.75))
		var up := 1.0 if done & (1 << i) else 0.0; var w := {"i": i, "a": c + Vector3(0, 12.2, 0), "b": near + Vector3(0, 12.2, 0), "up": up, "handle": h, "cord": Cord.new(Color(0.44, 0.43, 0.49), 0.030, 0.05, 0.0012, Cord.WIRE), "lamp": _lamp_at(turn * Vector3(0, 1.62, 0.39), 0.085)}; w.lamp.n.basis = (turn.basis * Basis(Vector3.RIGHT, PI * 0.5)).scaled(Vector3.ONE * w.lamp.n.scale.x); add_child(w.cord); _down.append(w); _hang(w); _lit(w.lamp, up >= 1.0)
		spot(turn * Vector3(0, 1.0, 0.8), 2.4, "crank", func(): _winding = i; _creak = 0.0; main.sound.play("crank", -8.0), func(): return w.up < 1.0 and _winding != i)
		b.here = Transform3D(Basis(Vector3.UP, f + 0.5), c + Vector3(sin(f + 1.1), 0, cos(f + 1.1)) * 2.9); b.put("plank_bench"); b.bar(Vector3(-0.85, 0, -0.2), Vector3(0.85, 0.47, 0.2))
		seat(b.here * Vector3(0, 1.14, 0), f + 0.5 + PI, b.here * Vector3(0, 0.03, 0.75), 1.6, 0.12); b.here = was


func _lamp_at(at: Vector3, r: float, lens := false) -> Dictionary:
	var n := shining("lens" if lens else "bulb", r / (0.13 if lens else 0.105)); n.position = at; return {"n": n, "g": glow(at + (Vector3(0, 0, 0.05) if lens else Vector3.ZERO), r * 0.1, Vector3(1.0, 0.82, 0.48), 0.8), "r": r}
func _lit(l: Dictionary, on: bool, c := Color(1.0, 0.86, 0.50)) -> void: shine_on(l.n, 1.0 if on else 0.0, Vector3(c.r, c.g, c.b)); l.g.scale = Vector3.ONE * l.r * (16.0 if on else 0.1); l.g.material_override.set_shader_parameter("colour", Vector3(c.r, c.g, c.b))
func _hang(w: Dictionary) -> void: var k := smoothstep(0.0, 1.0, w.up); w.cord.lay([[PackedVector3Array([w.a, w.b]), lerpf(12.18, 1.0, k), 0.10 + 0.25 * k], [PackedVector3Array([w.a, Vector3(w.a.x, 0.9, w.a.z) + Basis(Vector3.UP, FACES[w.i]) * Vector3(0, 0, 0.62)]), 0.0, 0.0]], 26)
func _all() -> bool: return _down.all(func(w): return w.up >= 1.0)
func _target() -> Vector3:
	for w in _down: if w.up < 1.0: return CRANKS[w.i]
	return Vector3(CROSS, 0, RAIL + 5) if not finished else DRAIN


# ---------------------------------------------------------------- the railway

func _railway() -> void:
	for s in [-0.72, 0.72]: b.span(Vector3(-140, 0.05, RAIL + s - 0.035), Vector3(140, 0.18, RAIL + s + 0.035), Color(0.62, 0.60, 0.62), Blocks.METAL, false)
	for i in 160: var x := -80.0 + i; if absf(x - CROSS) > 3.4: b.box(Vector3(x, 0.05, RAIL), Vector3(0.26, 0.12, 2.4), Color(0.50, 0.42, 0.38), Blocks.BOARD, 0.0, false, "xXYzZ")
	b.stairs(Vector3(CROSS, 0, RAIL + 2.6), Vector3(CROSS, 0.16, RAIL + 1.3), 6.8, Color(0.56, 0.50, 0.47), Blocks.BOARD, 0.16); b.stairs(Vector3(CROSS, 0, RAIL - 2.6), Vector3(CROSS, 0.16, RAIL - 1.3), 6.8, Color(0.56, 0.50, 0.47), Blocks.BOARD, 0.16); b.span(Vector3(CROSS - 3.4, 0, RAIL - 1.3), Vector3(CROSS + 3.4, 0.16, RAIL + 1.3), Color(0.56, 0.50, 0.47), Blocks.BOARD)
	var z := RAIL + 5.4
	for side in [[-80.0, CROSS - 3.6], [CROSS + 3.6, 80.0]]:
		var n := int((side[1] - side[0]) / 2.4)
		for i in n: b.put("fence_bay", Vector3(lerpf(side[0], side[1], float(i) / n), 0, z), 0.0, Color.WHITE, Vector2.ZERO, Vector3((side[1] - side[0]) / n / 2.4, 1, 1))
		b.put("fence_post", Vector3(side[1], 0, z))
		b.bar(Vector3(side[0], 0, z - 0.1), Vector3(side[1], 2.4, z + 0.1))
	for q in [[z, 1.0], [RAIL - 5.4, -1.0]]:
		b.put("barrier_box", Vector3(CROSS - 3.9, 0, q[0]), 0.0, Color.WHITE, Vector2.ZERO, Vector3(1, 1, q[1])); b.bar(Vector3(CROSS - 4.18, 0, q[0] - 0.28), Vector3(CROSS - 3.62, 1.13, q[0] + 0.28))
		var n := part(func(p: Blocks): p.put("barrier", Vector3.ZERO, 0.0, Color.WHITE, Vector2.ZERO, Vector3(1, 1, q[1]))); n.position = Vector3(CROSS - 3.7, 1.02, q[0] + 0.32 * q[1])
		var bar := StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(7.4, 2.4, 0.2); c.shape = sh; bar.add_child(c); bar.position = Vector3(CROSS, 1.2, q[0]); add_child(bar); _arm.append({"n": n, "k": 0.0 if q[1] > 0 else 1.0, "to": 0.0 if q[1] > 0 else 1.0, "bar": bar})
	# the signal: a lamp for each wire, and the button
	var p := Vector3(CROSS + 4.3, 0, z + 1.0); b.put("signal_post", p); b.bar(p - Vector3(0.2, 0, 0.3), p + Vector3(0.2, 3.6, 0.2))
	for i in 3: _lamps.append(_lamp_at(p + Vector3(0, 3.42 - i * 0.42, 0.142), 0.13, true)); _lit(_lamps[i], _down[i].up >= 1.0)
	_button = part(func(q: Blocks): q.put("big_button")); _button.position = p + Vector3(0, 1.20, 0.20)
	spot(p + Vector3(0, 1.2, 0.2), 2.3, "signal", _press, func(): return _all() and not finished)
	# what comes through: old wagons, on their own
	_wagon = part(func(w: Blocks): for i in 4: w.put("boxcar", Vector3(i * -9.6, 0, 0), PI * (i % 2), [Color(0.74, 0.48, 0.42), Color(0.54, 0.64, 0.72), Color(0.80, 0.68, 0.46), Color(0.58, 0.68, 0.58)][i])); _wagon.position = Vector3(-400, 0, RAIL)


## The bank on the far side, and a drain through it. It's like last time.
func _way_out() -> void:
	var c := DRAIN + Vector3(0, 0.62, 0); var con := Color(0.80, 0.78, 0.80); var z := DRAIN.z - 1.0; var bank := Color(0.50, 0.60, 0.33)
	b.wall(Vector3(c.x - 3.0, 0, z), Vector3(c.x + 3.0, 0, z), 0.0, 2.5, 0.4, con, Blocks.SLAB, [[2.3, 3.7, 0.0, 1.32]]); b.span(Vector3(c.x - 3.2, 2.5, z - 0.3), Vector3(c.x + 3.2, 2.68, z + 0.36), con.lightened(0.1), Blocks.SLAB, false)
	b.here = Transform3D(Basis.IDENTITY, Vector3(c.x, 0.64, z)); b.arch(Vector3.ZERO, 0.60, 1.02, -4.0, 0.32, con.darkened(0.06), Blocks.SLAB, 0.0, TAU, 24); b.put("drain_ring"); b.here = Transform3D.IDENTITY
	for s in [-1, 1]:                    # the bank, sloping away to either side
		b.span(Vector3(c.x + minf(s * 3.0, s * 3.2), 0, z - 1.2), Vector3(c.x + maxf(s * 3.0, s * 3.2), 2.5, z + 0.2), con, Blocks.SLAB, false)          # (the wall turns back into it)
		var x0: float = c.x + s * 3.0; var x1: float = c.x + s * 220.0; var pts := [Vector3(x0, 0, z + 2.4), Vector3(x1, 0, z + 2.4), Vector3(x1, 2.5, z - 1.2), Vector3(x0, 2.5, z - 1.2)]; if s < 0: pts = [pts[1], pts[0], pts[3], pts[2]]
		b.quad(pts[0], pts[1], pts[2], pts[3], bank, Blocks.GRASS); var side := [Vector3(x0, 0, z + 2.4), Vector3(x0, 0, z - 1.2), Vector3(x0, 2.5, z - 1.2)]; if s > 0: b.tri(side[1], side[0], side[2], con, Blocks.SLAB)
		else: b.tri(side[0], side[1], side[2], con, Blocks.SLAB)
	flat(c.x - 220, c.x + 220, z - 40, z - 1.2, 2.5, bank, Blocks.GRASS); flat(c.x - 3.2, c.x + 3.2, z - 1.2, z - 0.2, 2.5, bank, Blocks.GRASS); b.bar(Vector3(-90, 0, z - 0.5), Vector3(90, 4, z + 0.2))
	_pipe = part(func(p: Blocks): p.post(Vector3(0, 0, 0), Vector3(0, 0, 0.02), 0.62, Color(1, 1, 1), Blocks.LIT, 24)); _pipe.position = Vector3(c.x, 0.64, z - 3.9); _pipe.visible = false; var dark := part(func(p: Blocks): p.post(Vector3(0, 0, -0.05), Vector3(0, 0, -0.02), 0.62, Color(0.13, 0.12, 0.15), Blocks.LIT, 24)); dark.position = _pipe.position
	_glow = glow(Vector3(c.x, 0.8, z + 0.5), 0.01, Vector3(1.0, 0.88, 0.62), 0.8); spot(Vector3(c.x, 0.7, z + 0.3), 2.8, "crawl", leave, func(): return finished and _passed)


## Everything's up: the button works.
func _press() -> void: main.sound.play("click", -6.0); create_tween().tween_property(_button, "position:z", _button.position.z - 0.03, 0.12); _go()


func _go(now := false) -> void:
	_arm[0].to = 1.0; finish(); _pipe.visible = true; create_tween().tween_property(_glow, "scale", Vector3.ONE * 1.9, 4.0)
	for l in _lamps: _lit(l, true, Color(0.55, 0.95, 0.66))
	if now: _arm[0].k = 1.0


# ---------------------------------------------------------------- the birds

func _birds() -> void:
	for i in 6: var q := Fowl.flier(self, "gull", 1.25 + 0.06 * (i % 3)); q.n.visible = false; q.merge({"t": 1.0, "from": Vector3.ZERO, "to": Vector3.ZERO, "at": Vector3.ZERO}); _flock.append(q)
	var rng := RandomNumberGenerator.new(); rng.seed = 8; var m := Fowl.mat("gull", Fowl.light(self)); m.set_shader_parameter("idle", 1.0)
	for k in 3:
		var at := []; for i in 26: var a := rng.randf() * TAU; var r := rng.randf_range(12.0, 22.0); at.append(Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.35), Vector3(cos(a) * r, rng.randf_range(-4, 4), sin(a) * r)).scaled_local(Vector3.ONE * 1.8))
		var mi := Fowl.many(self, "gull", true, at, m, 2); mi.position = [Vector3(30, 52, -34), Vector3(-10, 58, 6), Vector3(58, 56, 10)][k]; _wheel.append(mi)
	# and some that are just standing about on the road, till you come along
	for g in STANDING: for i in g[1]:
		var q := Fowl.flier(self, "gull", rng.randf_range(1.15, 1.35)); var a := rng.randf() * TAU; var at := Vector3(g[0].x + sin(a) * (0.5 + i * 0.55), 0, g[0].y + cos(a) * (0.5 + i * 0.55)); at.y = _floor(at); q.n.position = at; q.n.rotation.y = rng.randf() * TAU; q.sit.visible = true; q.fly.visible = false; q.merge({"t": -1.0, "from": at, "wait": rng.randf() * 0.5, "turn": 0.0, "by": rng.randf_range(-0.5, 0.5)}); q.mat.set_shader_parameter("nosy", 1.0); _about.append(q)


func _floor(at: Vector3) -> float: return field.height(at.x, at.z)


## They let you get so near, and then they go: a hop, hard beats, and off over the wires.
func _stand_about(delta: float, p: Vector3) -> void:
	for q in _about:
		if q.t < 0.0:
			if Vector2(p.x - q.from.x, p.z - q.from.z).length() > 6.5: continue
			q.wait -= delta; if q.wait > 0.0: continue
			q.t = 0.0; q.fly.visible = true; q.sit.visible = false; var off: Vector3 = q.from - p; q.turn = atan2(-off.x, -off.z) + q.by; if _took <= 0.0: _took = 3.0; main.sound.play("paper", -9.0, 0.8); main.sound.note(4 + int(q.from.x) % 3, "chirp", -12.0)
		if q.t > 9.0: if q.n.visible: q.n.visible = false
		if q.t > 9.0: continue
		q.t += delta; var t: float = q.t; var go := Vector3(-sin(q.turn), 0, -cos(q.turn)); q.n.rotation = Vector3(0.75 * exp(-t * 1.1) + 0.16, lerp_angle(q.n.rotation.y, q.turn + 0.25 * t * signf(q.by), 1.0 - exp(-delta * 7.0)), -0.20 * signf(q.by) * smoothstep(0.5, 2.0, t))
		var ahead: Vector3 = -Vector3(sin(q.n.rotation.y), 0, cos(q.n.rotation.y)); q.n.position += (ahead if t > 0.3 else go) * delta * lerpf(1.6, 8.5, smoothstep(0.0, 2.2, t)) + Vector3(0, delta * lerpf(2.6, 2.0, smoothstep(0.0, 3.0, t)), 0)
		q.mat.set_shader_parameter("beat", t * 15.0 + q.by * 9.0); q.mat.set_shader_parameter("flap", lerpf(1.25, 0.75, smoothstep(0.5, 2.5, t))); q.mat.set_shader_parameter("fold", 1.0 - smoothstep(0.0, 0.16, t))


## (up where you can't see, unless the fog goes)
func _top_birds(at: Array) -> void:
	var l := []; var rng := RandomNumberGenerator.new(); rng.seed = 21
	for t in at: for y in ARMS: for i in 3: if rng.randf() < 0.55: l.append(t * Transform3D(Basis(Vector3.UP, (0.0 if rng.randf() < 0.5 else PI) + rng.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * 1.6), Vector3(rng.randf_range(-1.6, 1.6), y + 0.05, 0)))
	Fowl.many(self, "gull", false, l, Fowl.mat("gull", Fowl.light(self)), 2)


## Something else within reach, that you're looking at?
func _busy_here() -> bool:
	var c: Camera3D = main.walker.cam; var e := c.global_position; var f := -c.global_basis.z
	return spots.any(func(s): return s != _here and Vector2(s.at.x - e.x, s.at.z - e.z).length() < s.r and f.dot((s.at - e).normalized()) > 0.6 and (not s.when.is_valid() or s.when.call()))


func _whistle() -> void:
	if _since > 14.0: _song = 0
	main.sound.note(TUNE[_song % 8], "whistle", -7.0); _song += 1; _since = 0.0; _answer = 0.0


## From whichever side it is. (And a few of them set off that way, in case you're playing with the sound off.)
func _reply() -> void:
	var w: Walker = main.walker; var to := _target() - w.position; to.y = 0.0; var flat_ := to.normalized(); var f := -w.cam.global_basis.z; f.y = 0.0; f = f.normalized(); var side := f.cross(Vector3.UP).normalized().dot(flat_); var ahead := f.dot(flat_); var i: int = TUNE[(_song - 1) % 8]; var db := -6.0 - clampf(to.length() / 14.0, 0.0, 5.0) - (3.0 if ahead < -0.3 else 0.0)
	main.sound.note(i, "chirp_r" if side > 0.28 else ("chirp_l" if side < -0.28 else "chirp"), db)
	for k in _flock.size(): var b_: Dictionary = _flock[k]; var out := flat_.cross(Vector3.UP); b_.from = w.position + flat_ * (3.0 + k * 0.5) + out * (k - 2.5) * 1.1 + Vector3(0, 3.0 + (k % 3) * 0.7, 0); b_.to = w.position + flat_ * minf(to.length() + 2.0, 34.0) + out * (k - 2.5) * 1.8 + Vector3(0, 7.5 + (k % 2), 0); b_.t = -0.06 * k; b_.n.visible = true; b_.n.rotation = Vector3(0.1, atan2(-flat_.x, -flat_.z), 0)
	if _song == 1: main.ui.say("highwires_2", 0.6)
	if _song >= 8:
		_song = 0
		if w.position.distance_to(CRANKS[2]) < 11.0 and not _clear: _open_sky()


## All eight notes, by the last of the three.
func _open_sky() -> void:
	_clear = true; main.ui.say("highwires_sky", 3.0); for i in 8: get_tree().create_timer(0.35 * i).timeout.connect(func(): if is_inside_tree(): main.sound.note(TUNE[i] + 7, "bell", -14.0))
	var w := create_tween().set_parallel(); w.tween_property(self, "_fog", 0.0, 9.0).set_trans(Tween.TRANS_SINE)
	for q in [["top", Vector3(0.61, 0.625, 0.745), Vector3(0.30, 0.42, 0.76)], ["middle", Vector3(0.69, 0.685, 0.77), Vector3(0.66, 0.62, 0.86)], ["low", Vector3(0.725, 0.715, 0.785), Vector3(1.0, 0.80, 0.74)]]: w.tween_method(func(v: Vector3): _sky.set_shader_parameter(q[0], v), q[1], q[2], 9.0)
	for q in [["wisps", 0.0, 0.7], ["glow", 0.10, 0.6], ["disc", 0.0, 1.0], ["hills", 0.0, 0.05], ["misty", 1.0, 0.55]]: w.tween_method(func(v: float): _sky.set_shader_parameter(q[0], v), q[1], q[2], 9.0)


func tick(delta: float) -> void:
	_t += delta; _since += delta; var w: Walker = main.walker; var c := w.cam; _here.at = c.global_position - c.global_basis.z * 1.2; var p := w.position
	under = "stone" if field.bare_at(p) else "grass"; haze = Vector4(lerpf(0.84, FOG.x, _fog), lerpf(0.78, FOG.y, _fog), lerpf(0.88, FOG.z, _fog), lerpf(0.0045, FOG.w, _fog)); RenderingServer.global_shader_parameter_set("haze", haze)
	if _answer >= 0.0:
		_answer += delta
		if _answer > 0.75: _answer = -1.0; _reply()
	_took -= delta; _stand_about(delta, p)
	for q in _flock:
		if not q.n.visible: continue
		q.t += delta / 2.6; var k := clampf(q.t, 0.0, 1.0); q.n.position = (q.from as Vector3).lerp(q.to, k * k * 0.6 + k * 0.4) + Vector3(0, sin(k * PI) * 0.8, 0)
		var go: Vector3 = q.n.position - q.at; q.at = q.n.position; if go.length() > 0.001 and go.length() < 2.0: q.n.rotation.x = lerpf(q.n.rotation.x, clampf(asin(clampf(go.normalized().y, -1, 1)), -0.3, 0.6), 0.1)
		q.mat.set_shader_parameter("beat", _t * 11.0 + q.from.x); q.mat.set_shader_parameter("flap", 1.0 - 0.75 * smoothstep(0.55, 0.9, k))
		if q.t >= 1.0: q.n.visible = false
	for i in 3: _wheel[i].rotation.y = -_t * (0.12 + i * 0.02)
	_wheel[0].material_override.set_shader_parameter("beat", _t * 9.0)
	if _winding >= 0:
		var u: Dictionary = _down[_winding]; main.hands.work("grip", u.handle.global_transform * Vector3(0.23, 0.34, 0.0))
		if Vector2(p.x - CRANKS[_winding].x, p.z - CRANKS[_winding].z).length() > 3.2: _winding = -1
		else:
			u.up = minf(1.0, u.up + delta / 7.5); u.handle.rotation.x -= delta * 4.2; _hang(u); _creak += delta
			if _creak > 1.45 and u.up < 0.92: _creak = 0.0; main.sound.play("crank", -8.0, 0.96 + u.up * 0.12)
			if u.up >= 1.0:
				var i: int = u.i; _winding = -1; note("wires", int(noted("wires", 0)) | (1 << i)); _lit(u.lamp, true); _lit(_lamps[i], true); main.sound.play("click", -7.0); var n := _down.filter(func(v): return v.up >= 1.0).size(); main.ui.say("highwires_%d" % (n + 2), 0.6); for k in 3: main.sound.note(n + k * 2, "bell", -14.0)
	for a in _arm: a.k = move_toward(a.k, a.to, delta * 0.55); a.n.rotation.z = smoothstep(0.0, 1.0, a.k) * 1.42; a.bar.collision_layer = 0 if a.k > 0.5 else 1
	if finished and not _passed and p.z < RAIL - 5.9: _passed = true; _arm[0].to = 0.0; _arm[1].to = 0.0; _roll = 0.0; main.sound.play("wagon", -4.0); main.ui.say("highwires_6", 6.0)
	if _roll >= 0.0:
		_roll += delta; _wagon.position.x = -72.0 + _roll * 17.0; _bell -= delta
		if _bell < 0.0 and _roll < 8.0: _bell = 0.55; main.sound.note(5, "bell", -13.0); _lit(_lamps[int(_roll * 2.0) % 2], true, Color(1.0, 0.42, 0.36)); _lit(_lamps[1 - int(_roll * 2.0) % 2], false)
		if _wagon.position.x > 190.0: _roll = -1.0; _wagon.position.x = -400.0


func breathed(n: int) -> void: if n == 2: main.ui.say("highwires_sit")
func allowed(p: Vector3) -> bool: return absf(p.z - RAIL) > 3.0
func _where(p: Vector3) -> Variant: return p if p.y > 0.2 and p.y < 0.4 else super(p)


func goal() -> Array: return ["g_highwires_out"] if finished else (["g_highwires_on"] if _all() else ["g_highwires", _down.filter(func(w): return w.up >= 1.0).size(), 3])


func next() -> Array:
	if finished: return ["n_far", DRAIN + Vector3(0, 0.8, 0)]
	if _winding >= 0: return []
	if _all(): return ["n_signal", _button.position]
	var to := _target(); return ["n_wind", to + Vector3(0, 1.0, 0)] if main.walker.position.distance_to(to) < 9.0 else ["n_crank", null]
