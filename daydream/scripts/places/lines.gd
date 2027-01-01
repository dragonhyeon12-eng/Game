extends Plain
## 15, THE DEAD LINES: the road with the tall poles, at night, after whatever came through. It's raining. One of the wires still hums: it goes from
## the platform to a switch, from that to another down in the drains, and from there to the last, on top of what's left of a train.
## (The poles aren't always where they were the last time it lightened.)

const HALT := Vector3(-60.0, 0, 61.5)
const RAIL := -52.0
const DRAIN := Vector3(34.0, 0.0, -69.0)
const LOW := -4.1                       # the floor of the canal, and of the drains
const COLS := 6
const ROWS := 5
const WAY := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(1, 2), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)]          # through the drains, to the second
const OUT := [Vector2i(4, 3), Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4), Vector2i(1, 4)]          # and out
const MOUTHS := [-44.0, -20.0, 4.0, 28.0, 52.0]
const REAL := [-20.0, 4.0]              # the ones that go anywhere
const SHAFTS := [Vector2i(0, 0), Vector2i(3, 1), Vector2i(1, 3), Vector2i(5, 2), Vector2i(3, 4)]
const AT := [Vector3(46.0, 1.45, 28.36), Vector3(12.0, -2.65, -18.56), Vector3(7.6, 5.15, -53.52)]          # the three switches
const FACES := [0.0, PI, 0.0]
const POST_B := Vector3(7.6, 0, -53.90)
const CON := Color(0.52, 0.51, 0.50)
const WOOD := Color(0.36, 0.32, 0.30)
const RED := Vector3(1.0, 0.10, 0.045)
var stage := 0                          # how many have been thrown
var _road := Curve3D.new()
var _poles: Array = []                  # what's left of the ones along the road: [foot, how they lean, how much of it's left]
var _ways: Array = []                   # the wire that hums, for each stage: PackedVector3Array
var _long: Array = []
var _levers: Array = []
var _beacons: Array = []                # [where, stage it comes on at, its glow, how much it's on, seconds till then]
var _sparks: Array = []
var _gate: Node3D
var _hum: AudioStreamPlayer3D
var _train: AudioStreamPlayer3D
var _walkers: Array = []                # the poles that move: {at, up, body, to}
var _them: Array = []                   # what draws them
var _posts_mesh: Mesh
var _water: MeshInstance3D
var _rose := 0.0
var _sky: MeshInstance3D
var _rain: MultiMeshInstance3D
var _crowd: MultiMeshInstance3D
var _flash := 0.0
var _flashes: Array = []                # seconds from now: [when, how bright]
var _next := 9.0
var _thunder := -1.0
var _far := 0.5
var _after := -1.0
var _passing := -1.0
var _here := {}
var _song := 0
var _since := 99.0
var _reply := -1.0
var _t := 0.0
var _arm: Node3D
var _said := {}
var paths := {}


static func node_(c: Vector2i) -> Vector3: return Vector3(-20.0 + 8.0 * c.x, LOW, 4.0 - 8.0 * c.y)
static func _between(a: Vector2i, c: Vector2i) -> Vector4i: return Vector4i(mini(a.x, c.x), mini(a.y, c.y), maxi(a.x, c.x), maxi(a.y, c.y))
static func leaning(p: Vector3, lean: float, to: float, turn := 0.0) -> Transform3D: return Transform3D(Basis(Vector3(cos(to), 0, -sin(to)), lean) * Basis(Vector3.UP, turn), p)          # (to: which way it leans, as a turn)


const AIR := Vector3(0.186, 0.206, 0.236)          # (a storm's never quite dark: it's what stands in front of it that is)

func build() -> void:
	leafy = {"green": Vector3(0.20, 0.265, 0.12), "green2": Vector3(0.33, 0.36, 0.18)}; tune = "lines"; air = "lines"; under = "stone"; bed = 0; lowest = -14.0; lamp = 1.0; stage = clampi(int(noted("rung", 0)), 0, 3)
	film = {"key": 0.36, "bloom": 0.55, "vignette": 0.54, "film": 0.50, "sat": 0.86, "low": Vector3(0.88, 0.97, 1.08), "high": Vector3(1.0, 1.0, 0.98), "exposure": 1.66}
	haze = Vector4(AIR.x, AIR.y, AIR.z, 0.020); vapour = {"body": Vector4(0.050, 0.3, 2.6, 0.8), "floor": 0.003, "own": Vector3(0.020, 0.026, 0.036), "drift": Vector3(0.9, 0.0, 0.5)}; motes = {}; shaded = Vector4(-78, -78, 1.0 / 156.0, 1.0 / 156.0); shade_out = Vector3.ONE
	_sky = sky({"top": Vector3(0.084, 0.098, 0.122), "middle": Vector3(0.150, 0.170, 0.202), "low": Vector3(haze.x, haze.y, haze.z), "sun": Vector3(0.3, 0.8, 0.3), "glow": 0.0, "wisp": Kit.grain(), "wisps": 0.0, "disc": 0.0, "hills": 0.0, "storm": 1.0})
	light({"age": 0.8, "outside": 0.0, "many": 1.0, "to_key": Vector3(0.2, 1.0, 0.1), "key": Vector3(0.02, 0.02, 0.03), "above": Vector3(0.05, 0.06, 0.08), "below": Vector3(0.02, 0.02, 0.03), "damp": 1.0})
	litter = {"stones": Vector3(0.3, 0.90, 0.35), "flats": Vector3(0.1, 0.35, 0.22), "papers": 0.22, "twigs": Vector3(0.1, 0.60, 0.50), "leaf_a": Vector3(0.26, 0.20, 0.13), "leaf_b": Vector3(0.44, 0.34, 0.20), "wind": Vector2(1.5, 0.8)}; bounds = Rect2(-66.0, -69.4, 134.0, 141.0); start = [Vector3(-59.0, 0.32, 61.6), Vector3(45.0, 0.05, 30.6), node_(Vector2i(4, 3)) + Vector3(0, 0.1, 0.4), Vector3(4.6, 3.8, -52.0)][stage]; start_yaw = [-PI * 0.5, PI * 0.5, 0.0, -PI * 0.5][stage]
	var line := [Vector2(-56, 61.5), Vector2(-44, 60), Vector2(-32, 52), Vector2(-22, 45), Vector2(-11, 37), Vector2(-2, 25), Vector2(3, 12), Vector2(4, -2), Vector2(8, -16), Vector2(17, -28), Vector2(26, -38), Vector2(30, -47), Vector2(30, -57), Vector2(31.5, -62), Vector2(34, -69)]          # (the road as it was)
	for q in line: _road.add_point(Vector3(q.x, 0, q.y))
	for i in range(1, line.size() - 1): var d := (_road.get_point_position(i + 1) - _road.get_point_position(i - 1)) / 6.0; _road.set_point_in(i, -d); _road.set_point_out(i, d)
	_route(); _land(); _canal(); _drains(); _stair(); _railway(); _wreck(); _way_out(); _standing(); halt(HALT, "lines_sign"); b.done(self, look)
	_live(); _switches(); _red(); _moving(); _weather(); _birds()
	_here = spot(Vector3.ZERO, 99.0, "whistle", _whistle, func(): return _reply < 0.0 and stage < 3 and _after < 0.0 and not _busy_here())
	_settle(); main.ui.say(["lines_0", "lines_back", "lines_back", "lines_back"][stage], 4.0); if stage == 0: main.ui.say("lines_1", 7.0)
	words(); if stage == 3: finish.call_deferred()


# ---------------------------------------------------------------- the ground

func _route() -> void:
	var g := 0.035; var a := [Vector3(-55.2, 0.30, 58.6), Vector3(-52.0, g, 57.0), Vector3(-46.5, g, 55.6), Vector3(-41.0, 1.6, 52.4), Vector3(-38.6, g, 47.0), Vector3(-33.0, g, 43.6), Vector3(-26.0, 2.3, 42.4), Vector3(-20.0, g, 46.8), Vector3(-13.0, g, 52.6), Vector3(-4.0, 1.9, 55.2), Vector3(4.0, g, 53.0), Vector3(12.0, g, 49.0), Vector3(19.0, 2.6, 46.0), Vector3(26.0, g, 47.4), Vector3(33.0, g, 45.0), Vector3(38.0, 1.4, 40.0), Vector3(40.6, g, 34.0), Vector3(44.0, g, 30.2), Vector3(45.9, 0.5, 28.5), Vector3(46.0, 1.20, 28.33)]
	var c := [Vector3(46.0, 1.75, 28.33), Vector3(45.6, 2.6, 28.0), Vector3(40.0, g, 25.0), Vector3(33.0, g, 23.0), Vector3(25.0, 1.5, 22.0), Vector3(17.0, g, 21.6), Vector3(9.0, g, 22.8), Vector3(0.0, 1.1, 22.4), Vector3(-8.0, g, 21.2), Vector3(-15.0, g, 20.6), Vector3(-18.6, g, 18.8), Vector3(-19.6, LOW + 0.05, 14.0), Vector3(-19.4, LOW + 0.06, 11.0), Vector3(-19.4, LOW + 1.95, 8.7)]
	var y := Vector3(0.55, 1.99, 0.0); var into := func(l: Array, to: Array) -> void: for q: Vector2i in l: to.append(node_(q) + y + Vector3(0, 0.45, 0.35))
	into.call(WAY, c); c.append(AT[1] + Vector3(0.0, 0.95, 0.0)); c.append(AT[1] + Vector3(0.0, 0.32, 0.0))
	var e := [AT[1] + Vector3(0, -0.3, 0.0), AT[1] + Vector3(0.2, -1.38, -0.1)]; for q: Vector2i in OUT: e.append(node_(q) + Vector3(0.75, 0.08, 0.2 if q.y == 3 else -0.6))
	e += [Vector3(-11.3, LOW + 0.2, -30.0), Vector3(-11.2, 0.06, -37.8), Vector3(-11.4, g, -40.0), Vector3(-14.0, g, -43.6), Vector3(-15.6, 1.2, -46.4), Vector3(-13.4, g, -49.0), Vector3(-9.4, 0.10, -50.0), Vector3(-6.0, 1.45, -50.4), Vector3(-1.2, 3.62, -50.6), Vector3(1.6, 3.86, -51.6), Vector3(5.8, 3.86, -52.6), Vector3(7.5, 4.15, -53.35), AT[2] + Vector3(0, -0.3, -0.02)]
	for l in [a, c, e]:
		var p := PackedVector3Array(l); var s := PackedFloat32Array([0.0]); for i in p.size() - 1: s.append(s[s.size() - 1] + p[i].distance_to(p[i + 1]))
		_ways.append(p); _long.append(s)


## A point along one of them, so many metres from its start.
func along(i: int, s: float) -> Vector3:
	var l: PackedFloat32Array = _long[i]; var p: PackedVector3Array = _ways[i]; s = clampf(s, 0.0, l[l.size() - 1]); var k := clampi(l.bsearch(s) - 1, 0, p.size() - 2); return p[k].lerp(p[k + 1], (s - l[k]) / maxf(l[k + 1] - l[k], 0.001))


## The nearest of it to somewhere: how far along.
func nearest(i: int, at: Vector3) -> float:
	var p: PackedVector3Array = _ways[i]; var best := 1e9; var s := 0.0
	for k in p.size() - 1: var q := Geometry3D.get_closest_point_to_segment(at, p[k], p[k + 1]); var d := q.distance_squared_to(at); if d < best: best = d; s = _long[i][k] + q.distance_to(p[k])
	return s


func _right(s: float) -> Vector3: var d := _road.sample_baked(minf(s + 0.4, _road.get_baked_length())) - _road.sample_baked(maxf(s - 0.4, 0.0)); return Vector3(-d.z, 0, d.x).normalized()


func _land() -> void:
	var long := _road.get_baked_length(); var bare := [Rect2(-68, 50, 14, 19), Rect2(-78, 8.4, 156, 10.4), Rect2(-78, RAIL - 2.8, 156, 5.6), Rect2(-14.2, -38.2, 4.4, 9.2), Rect2(44.8, 27.2, 2.4, 2.6)]; var n := int(long / 0.5)
	for i in n:
		var p := _road.sample_baked(i * 0.5); if sin(i * 0.061) > 0.72 and i > 60: continue
		for k in 7: var r := _right(i * 0.5) * (k - 3) * 0.9; bare.append(Rect2(p.x + r.x - 0.45, p.z + r.z - 0.45, 0.9, 0.9))
	for q in _wreck_at(): var o: Vector3 = q[0].origin; bare.append(Rect2(o.x - 1.8, o.z - 1.4, 3.6, 2.8))
	field = Field.new(); add_child(field); field.level(Rect2(-78, -78, 156, 156), 0.5, bare, Color(0.36, 0.41, 0.25), Vector3(0.2, 0.9, 0.1), 1.25, 0.12)
	var g := Color(0.33, 0.37, 0.22)
	flat(-300, 300, 18.5, 300, 0.0, g, Blocks.GRASS); flat(-300, 300, -29.4, 8.6, 0.0, g, Blocks.GRASS); flat(-300, -13.6, -37.6, -29.4, 0.0, g, Blocks.GRASS); flat(-10.4, 300, -37.6, -29.4, 0.0, g, Blocks.GRASS); flat(-300, 300, RAIL + 2.6, -37.6, 0.0, g, Blocks.GRASS); flat(-300, 300, -300, RAIL - 2.6, 0.0, g, Blocks.GRASS); flat(-300, 300, RAIL - 2.6, RAIL + 2.6, 0.0, Color(0.42, 0.40, 0.39), Blocks.GRAVEL)
	for q in [[-90, 90, 18.5, 90], [-90, 90, -29.4, 9.0], [-90, -13.6, -37.6, -29.4], [-10.4, 90, -37.6, -29.4], [-90, 90, -90, -37.6]]: b.bar(Vector3(q[0], -1.2, q[2]), Vector3(q[1], 0, q[3]))
	# what's left of the road
	var c := Color(0.34, 0.34, 0.36); var m := int(long / 1.6)
	for i in m:
		var a := _road.sample_baked(i * long / m); var e := _road.sample_baked((i + 1) * long / m); if maxf(a.z, e.z) > 8.4 and minf(a.z, e.z) < 18.7: continue
		var ra := _right(i * long / m) * 3.0; var re := _right((i + 1) * long / m) * 3.0; var y := Vector3(0, 0.014, 0); var u := i * long / m; var v := (i + 1) * long / m
		b.quad(a - ra + y, a + ra + y, e + re + y, e - re + y, c, Blocks.ROAD, 1.0, 1.0, [Vector2(-3, -u), Vector2(3, -u), Vector2(3, -v), Vector2(-3, -v)])


## The road went over this. It's most of it at the bottom now.
func _canal() -> void:
	b.quad(Vector3(-76, LOW, 14.0), Vector3(76, LOW, 14.0), Vector3(76, LOW, 9.0), Vector3(-76, LOW, 9.0), CON, Blocks.CONCRETE, 1.0, 1.0, [Vector2(-76, 14), Vector2(76, 14), Vector2(76, 9), Vector2(-76, 9)]); b.bar(Vector3(-90, LOW - 1.0, 8.6), Vector3(90, LOW, 14.6))
	b.quad(Vector3(-76, 0, 18.5), Vector3(76, 0, 18.5), Vector3(76, LOW, 14.0), Vector3(-76, LOW, 14.0), CON.lightened(0.06), Blocks.CONCRETE, 1.0, 1.0, [Vector2(-76, 6.1), Vector2(76, 6.1), Vector2(76, 0), Vector2(-76, 0)]); b.ramp(Vector3(0, LOW, 14.0), Vector3(0, 0, 18.5), 180.0)
	b.wall(Vector3(-76, 0, 8.8), Vector3(76, 0, 8.8), LOW, 0.12, 0.4, CON, Blocks.CONCRETE, MOUTHS.map(func(x): return [x + 76.0 - 1.16, x + 76.0 + 1.16, LOW, LOW + 2.12])); b.span(Vector3(-76, 0.0, 18.4), Vector3(76, 0.10, 18.8), CON, Blocks.CONCRETE, false, "YzZ"); b.bar(Vector3(-90, 0, 8.6), Vector3(90, 1.0, 9.0))
	for x: float in MOUTHS:
		if x in REAL: continue
		b.here = Transform3D(Basis.IDENTITY, Vector3(x, LOW + 0.95, 8.6)); b.arch(Vector3.ZERO, 1.15, 1.66, -4.0, 0.46, CON, Blocks.CONCRETE, 0.0, TAU, 24); b.here = Transform3D.IDENTITY; b.span(Vector3(x - 1.6, LOW - 0.6, 4.4), Vector3(x + 1.6, LOW + 2.6, 4.6), Color(0.012, 0.012, 0.014), Blocks.PLAIN, false, "Z")
		b.put("drain_bars", Vector3(x, LOW + 0.95, 9.02)); b.bar(Vector3(x - 1.2, LOW, 8.9), Vector3(x + 1.2, LOW + 2.1, 9.1))
	for e in [-1, 1]:          # where it goes under: a barred pipe at each end
		b.span(Vector3(e * 76.0 - 0.3, LOW, 8.6), Vector3(e * 76.0 + 0.3, 1.0, 18.8), CON, Blocks.CONCRETE, true, "xXY"); b.here = Transform3D(Basis(Vector3.UP, -e * PI * 0.5), Vector3(e * 75.7, LOW + 1.0, 11.6)); b.arch(Vector3.ZERO, 1.3, 1.8, 0.0, 0.3, CON, Blocks.CONCRETE, 0.0, TAU, 28); b.post(Vector3(0, 0, 0.004), Vector3(0, 0, 0.012), 1.32, Color(0.012, 0.012, 0.014), Blocks.PLAIN, 24); b.put("drain_bars", Vector3(0, 0, 0.2), 0.0, Color.WHITE, Vector2.ZERO, Vector3(1.13, 1.13, 1)); b.here = Transform3D.IDENTITY
	# the other line goes over it, on two girders
	var x := HALT.x - 6.4; b.span(Vector3(x - 1.9, -0.42, 8.0), Vector3(x + 1.9, 0.0, 19.4), CON, Blocks.CONCRETE, true); for e in [-1, 1]: b.span(Vector3(x + e * 1.95 - 0.09, -0.95, 7.6), Vector3(x + e * 1.95 + 0.09, 0.62, 19.8), Color(0.30, 0.22, 0.19), Blocks.METAL, true); for i in 9: b.span(Vector3(x + e * 2.06 - 0.03, -0.93, 7.9 + i * 1.4), Vector3(x + e * 2.06 + 0.03, 0.60, 8.0 + i * 1.4), Color(0.28, 0.20, 0.17), Blocks.METAL, false)
	# the bridge: two pieces of it, in the way they fell
	for q in [[Vector3(3.6, -2.55, 15.0), Vector3(6.4, 0.42, 5.6), Vector3(0.62, 0.10, 0.05)], [Vector3(2.4, -3.62, 11.2), Vector3(6.4, 0.42, 3.4), Vector3(-0.10, 0.22, -0.12)]]: b.box(q[0], q[1], Color(0.34, 0.34, 0.36), Blocks.ROAD, q[2].y, true, "xXyYzZ", Vector3(q[2].x, 0, q[2].z))


# ---------------------------------------------------------------- the drains

func _maze() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 37; var been := {Vector2i(5, 0): true}; var todo := [Vector2i(5, 0)]
	while not todo.is_empty():
		var c: Vector2i = todo[-1]; var to := []; for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var e: Vector2i = c + d; if e.x >= 0 and e.y >= 0 and e.x < COLS and e.y < ROWS - 1 and not been.has(e): to.append(e)
		if to.is_empty(): todo.pop_back(); continue
		var e: Vector2i = to[rng.randi() % to.size()]; been[e] = true; paths[_between(c, e)] = true; todo.append(e)
	for l in [WAY, OUT, [Vector2i(0, 4), Vector2i(1, 4)], [Vector2i(4, 4), Vector2i(5, 4)]]: for i in l.size() - 1: paths[_between(l[i], l[i + 1])] = true


## Pipes you can walk in, if you're not tall; and where they meet, a room the size of a lift.
func _drains() -> void:
	_maze(); var dark := CON.darkened(0.12)
	b.bar(Vector3(-24, LOW - 1.0, -33), Vector3(24, LOW, 8.7))
	for x in COLS: for z in ROWS:
		var c := Vector2i(x, z); var o := node_(c); b.span(o + Vector3(-1.6, -0.3, -1.6), o + Vector3(1.6, 0, 1.6), dark, Blocks.CONCRETE, false, "Y")
		var up: bool = c in SHAFTS
		if up:
			for s in [-1, 1]: b.span(o + Vector3(minf(s * 0.45, s * 1.6), 2.7, -1.6), o + Vector3(maxf(s * 0.45, s * 1.6), 2.9, 1.6), dark, Blocks.CONCRETE, false, "y"); b.span(o + Vector3(-0.45, 2.7, minf(s * 0.45, s * 1.6)), o + Vector3(0.45, 2.9, maxf(s * 0.45, s * 1.6)), dark, Blocks.CONCRETE, false, "y")
			for s in [-1, 1]: b.span(o + Vector3(minf(s * 0.45, s * 0.6), 2.7, -0.6), o + Vector3(maxf(s * 0.45, s * 0.6), 4.0, 0.6), dark, Blocks.BRICK, false, "x" if s > 0 else "X"); b.span(o + Vector3(-0.45, 2.7, minf(s * 0.45, s * 0.6)), o + Vector3(0.45, 4.0, maxf(s * 0.45, s * 0.6)), dark, Blocks.BRICK, false, "z" if s > 0 else "Z")
			b.put("shaft_grate", o + Vector3(0, 4.03, 0))
		else: b.span(o + Vector3(-1.6, 2.7, -1.6), o + Vector3(1.6, 2.9, 1.6), dark, Blocks.CONCRETE, false, "y")
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var to := Vector3(d.x, 0, -d.y); var side := Vector3(-to.z, 0, to.x); var open: bool = paths.has(_between(c, c + d)) or (z == 0 and d.y < 0 and o.x in REAL) or (c == OUT[-1] and d.y > 0)
			b.wall(o + to * 1.7 - side * 1.8, o + to * 1.7 + side * 1.8, LOW, LOW + 2.7, 0.2, dark, Blocks.CONCRETE, [[0.64, 2.96, LOW, LOW + 2.12]] if open else [])
			if not open: continue
			var turn := atan2(to.x, to.z); b.here = Transform3D(Basis(Vector3.UP, turn), o + to * 1.6 + Vector3(0, 0.95, 0)); b.arch(Vector3.ZERO, 1.15, 1.64, -0.07, 0.10, CON, Blocks.CONCRETE, 0.0, TAU, 24); b.here = Transform3D.IDENTITY
			if d.x > 0 or d.y > 0 and c != OUT[-1]: _pipe(o + to * 1.6, o + to * 6.4)
	for x: float in REAL: _pipe(Vector3(x, LOW, 9.08), Vector3(x, LOW, 5.6)); b.here = Transform3D(Basis.IDENTITY, Vector3(x, LOW + 0.95, 9.0)); b.arch(Vector3.ZERO, 1.15, 1.66, 0.0, 0.08, CON, Blocks.CONCRETE, 0.0, TAU, 24); b.here = Transform3D.IDENTITY
	_pipe(node_(OUT[-1]) + Vector3(0, 0, -1.6), Vector3(-12.0, LOW, -30.4))
	_gate = part(func(p: Blocks): p.put("drain_bars")); _gate.position = (node_(OUT[0]) + node_(OUT[1])) * 0.5 + Vector3(0, 0.95, 0); moves(_gate, Vector3(2.1, 2.2, 0.12), Vector3(0, 0.1, 0))


func _pipe(a: Vector3, z: Vector3) -> void:
	var d := z - a; var l := d.length(); b.here = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), a + Vector3(0, 0.95, 0)); b.arch(Vector3.ZERO, 1.15, 1.18, 0.0, l, CON.darkened(0.05), Blocks.CONCRETE, 0.0, TAU, 24); b.span(Vector3(-0.66, -1.2, 0), Vector3(0.66, -0.95, l), Color(0.20, 0.19, 0.16), Blocks.MOSS, false, "Y")
	for s in [-1, 1]: b.bar(Vector3(s * 0.98, -1.0, 0), Vector3(s * 1.4, 1.3, l))
	b.bar(Vector3(-1.2, 1.12, 0), Vector3(1.2, 1.4, l)); b.here = Transform3D.IDENTITY


## Up out of them: concrete steps between two walls, open to the sky.
func _stair() -> void:
	b.stairs(Vector3(-12, LOW, -30.4), Vector3(-12, 0.0, -37.6), 3.0, CON, Blocks.CONCRETE, 0.171); b.span(Vector3(-13.5, LOW - 0.2, -30.5), Vector3(-10.5, LOW, -29.4), CON, Blocks.CONCRETE, true, "Y")
	for s in [-1, 1]: var x: float = -12.0 + s * 1.65; b.span(Vector3(x - 0.15, LOW - 0.2, -37.6), Vector3(x + 0.15, 0.36, -29.4), CON, Blocks.CONCRETE); b.put("stair_rail", Vector3(-12.0 + s * 1.44, 0, -33.5), 0.0, Color.WHITE, Vector2.ZERO, Vector3(s, 1, 1))
	b.wall(Vector3(-13.8, 0, -29.5), Vector3(-10.2, 0, -29.5), LOW, 0.36, 0.2, CON, Blocks.CONCRETE, [[0.64, 2.96, LOW, LOW + 2.12]]); b.here = Transform3D(Basis(Vector3.UP, PI), Vector3(-12, LOW + 0.95, -29.6)); b.arch(Vector3.ZERO, 1.15, 1.64, -0.9, 0.10, CON, Blocks.CONCRETE, 0.0, TAU, 24); b.here = Transform3D.IDENTITY


# ---------------------------------------------------------------- the railway, and what came off it

func _railway() -> void:
	for s in [-0.72, 0.72]: b.span(Vector3(-140, 0.05, RAIL + s - 0.035), Vector3(140, 0.18, RAIL + s + 0.035), Color(0.40, 0.38, 0.38), Blocks.METAL, false)
	for i in 160: var x := -80.0 + i; if absf(x - 30.0) > 3.4: b.box(Vector3(x, 0.05, RAIL), Vector3(0.26, 0.12, 2.4), Color(0.34, 0.29, 0.26), Blocks.BOARD, 0.0, false, "xXYzZ")
	var z := RAIL + 5.4
	for side in [[-80.0, -27.0], [-9.0, 12.6], [19.8, 26.4], [33.6, 80.0]]:
		var n := int((side[1] - side[0]) / 2.4); for i in n: b.put("fence_bay", Vector3(lerpf(side[0], side[1], float(i) / n), 0, z), 0.0, Color(0.72, 0.72, 0.74), Vector2.ZERO, Vector3((side[1] - side[0]) / n / 2.4, 1, 1))
		b.put("fence_post", Vector3(side[1], 0, z), 0.0, Color(0.72, 0.72, 0.74)); b.bar(Vector3(side[0], 0, z - 0.1), Vector3(side[1], 1.5, z + 0.1))
	b.put("barrier_box", Vector3(26.1, 0, z)); b.bar(Vector3(25.8, 0, z - 0.3), Vector3(26.4, 1.13, z + 0.3)); _arm = part(func(p: Blocks): p.put("barrier")); _arm.position = Vector3(26.3, 1.02, z + 0.32); _arm.rotation.z = 0.62
	b.put("signal_post", Vector3(34.3, 0, z + 1.0), 0.3, Color.WHITE, Vector2(0.10, 0.16)); b.bar(Vector3(34.1, 0, z + 0.7), Vector3(34.6, 3.6, z + 1.3))


## Each: how it lies, its colour. The first three are the way up.
static func _wreck_at() -> Array:
	var side := func(at: Vector3, yaw: float, pitch: float, roll: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch) * Basis(Vector3.RIGHT, roll), at) * Transform3D(Basis.IDENTITY, Vector3(0, -2.1, 0))
	return [[side.call(Vector3(-4.05, 0.80, -51.5), 0.0, 0.415, -PI * 0.5), Color(0.52, 0.30, 0.26)], [side.call(Vector3(4.35, 2.10, -52.0), 0.0, 0.0, 0.0), Color(0.34, 0.42, 0.50)], [side.call(Vector3(15.2, 4.3, -46.6), 0.5, 1.28, 0.3), Color(0.54, 0.46, 0.30)],
		[side.call(Vector3(-18.6, 1.05, -44.4), 1.15, 0.04, PI * 0.5 + 0.10), Color(0.36, 0.44, 0.36)], [side.call(Vector3(-30.6, 1.80, -51.6), 0.28, 0.02, 0.22), Color(0.52, 0.30, 0.26)], [side.call(Vector3(-40.6, 1.95, -52.0), -0.06, 0.0, 0.03), Color(0.40, 0.40, 0.42)], [side.call(Vector3(19.6, 1.2, -56.4), 0.7, 0.10, 1.35), Color(0.34, 0.42, 0.50)], [side.call(Vector3(-13.6, 0.9, -57.0), -0.5, -0.12, 1.75), Color(0.54, 0.46, 0.30)]]


func _wreck() -> void:
	for q in _wreck_at():
		var was := b.here; b.here = q[0]; b.put("boxcar", Vector3.ZERO, 0.0, q[1]); var s := BoxShape3D.new(); s.size = Vector3(8.8, 2.75, 2.46); b._shapes.append([s, b.here * Transform3D(Basis.IDENTITY, Vector3(0, 2.36, 0))]); b.here = was
	b.ramp(Vector3(-8.5, 0.0, -51.5), Vector3(-7.3, 0.52, -51.5), 2.6); b.put("pole_foot", POST_B); b.bar(POST_B - Vector3(0.26, 0, 0.26), POST_B + Vector3(0.26, 6, 0.26))


## The same drain as before. Nobody's looked after it.
func _way_out() -> void:
	var c := DRAIN + Vector3(0, 0.62, 0); var con := CON.lightened(0.05); var z := DRAIN.z - 1.0; var bank := Color(0.33, 0.37, 0.22)
	b.wall(Vector3(c.x - 3.0, 0, z), Vector3(c.x + 3.0, 0, z), 0.0, 2.5, 0.4, con, Blocks.SLAB, [[2.3, 3.7, 0.0, 1.32]]); b.span(Vector3(c.x - 3.2, 2.5, z - 0.3), Vector3(c.x + 3.2, 2.68, z + 0.36), con.lightened(0.1), Blocks.SLAB, false)
	b.here = Transform3D(Basis.IDENTITY, Vector3(c.x, 0.64, z)); b.arch(Vector3.ZERO, 0.60, 1.02, -4.0, 0.32, con.darkened(0.06), Blocks.SLAB, 0.0, TAU, 24); b.put("drain_ring"); b.here = Transform3D.IDENTITY
	for s in [-1, 1]:
		b.span(Vector3(c.x + minf(s * 3.0, s * 3.2), 0, z - 1.2), Vector3(c.x + maxf(s * 3.0, s * 3.2), 2.5, z + 0.2), con, Blocks.SLAB, false)
		var x0: float = c.x + s * 3.0; var x1: float = c.x + s * 220.0; var pts := [Vector3(x0, 0, z + 2.4), Vector3(x1, 0, z + 2.4), Vector3(x1, 2.5, z - 1.2), Vector3(x0, 2.5, z - 1.2)]; if s < 0: pts = [pts[1], pts[0], pts[3], pts[2]]
		b.quad(pts[0], pts[1], pts[2], pts[3], bank, Blocks.GRASS); var side := [Vector3(x0, 0, z + 2.4), Vector3(x0, 0, z - 1.2), Vector3(x0, 2.5, z - 1.2)]; if s > 0: b.tri(side[1], side[0], side[2], con, Blocks.SLAB)
		else: b.tri(side[0], side[1], side[2], con, Blocks.SLAB)
	flat(c.x - 220, c.x + 220, z - 40, z - 1.2, 2.5, bank, Blocks.GRASS); flat(c.x - 3.2, c.x + 3.2, z - 1.2, z - 0.2, 2.5, bank, Blocks.GRASS); b.bar(Vector3(-90, 0, z - 0.5), Vector3(90, 4, z + 0.2)); b.span(Vector3(c.x - 0.7, 0, z - 3.9), Vector3(c.x + 0.7, 1.3, z - 3.8), Color(0.012, 0.012, 0.014), Blocks.PLAIN, false, "Z")


# ---------------------------------------------------------------- the poles

const ARMS := [12.0, 25.0, 38.0]

## `high`: how much of it there is; `broken`: its top's splinters.
func _pole(high: float, broken: bool) -> ArrayMesh:
	var p := Blocks.new(); p.cell = 0.0; p.post(Vector3.ZERO, Vector3(0, high, 0), 0.30, WOOD, Blocks.BOARD, 10, lerpf(0.30, 0.16, high / 46.0))
	for y in ARMS:
		if y > high: continue
		for o in [0.0, -1.0]:
			p.box(Vector3(0, y + o, 0), Vector3(3.4, 0.14, 0.16), WOOD.darkened(0.1), Blocks.BOARD, 0.0, false)
			for x in [-1.5, -0.8, 0.8, 1.5]: p.post(Vector3(x, y + o + 0.07, 0), Vector3(x, y + o + 0.24, 0), 0.05, Color(0.60, 0.64, 0.66), Blocks.PLAIN, 6, 0.03)
	if broken: for i in 5: p.post(Vector3(0.12 * cos(i * 1.3), high - 0.1, 0.12 * sin(i * 1.3)), Vector3(0.16 * cos(i * 1.3), high + 0.4 + 0.25 * sin(i * 2.1), 0.16 * sin(i * 1.3)), 0.07, Color(0.60, 0.48, 0.34), Blocks.BOARD, 5, 0.01)
	return p.mesh()


func _clear_of(q: Vector3, r: float) -> bool:
	if q.z < 21.0 and q.z > 6.5 or (q.z < -45.0) or _road.get_closest_point(q).distance_to(q) < 4.2 or absf(q.x + 12.0) < 4.5 and absf(q.z + 33.5) < 7.0 or Vector2(q.x + 60, q.z - 61.5).length() < 9.0 or Vector2(q.x - 46, q.z - 28).length() < 3.2: return false
	for i in [0, 1, 2]: if i != 1 or q.z > 9.0: var n := along(i, nearest(i, q)); if Vector2(n.x - q.x, n.z - q.z).length() < r: return false
	return true


func _standing() -> void:
	var tall := []; var snapped_ := []; var stump := []; var rng := RandomNumberGenerator.new(); rng.seed = 15; var long := _road.get_baked_length(); var s := 16.0; var k := 0
	while s < long - 26.0:
		var q := _road.sample_baked(s) - _right(s) * (4.9 if k % 7 != 5 else -4.9); var d := _right(s); s += 21.0; k += 1; if q.z < 20.5 and q.z > 7.0: continue
		var how := k % 3; var lean: float = [0.16, 0.34, 0.10][how] * rng.randf_range(0.7, 1.3); var t := leaning(q, lean, rng.randf() * TAU, atan2(-d.z, d.x)); [tall, tall, snapped_][how].append(t); _poles.append([t, 46.0 if how < 2 else 12.8])
	for i in 130:
		var q := Vector3(rng.randf_range(-74, 74), 0, rng.randf_range(-44, 74)); if not _clear_of(q, 2.4) or tall.any(func(t): return t.origin.distance_to(q) < 9.0) or snapped_.any(func(t): return t.origin.distance_to(q) < 7.0): continue
		var how := rng.randf(); var lean := rng.randf_range(0.03, 0.20) if rng.randf() < 0.55 else rng.randf_range(0.20, 0.62); var t := leaning(q, lean, rng.randf() * TAU, rng.randf() * PI)
		if how < 0.55: tall.append(t)
		elif how < 0.85: snapped_.append(t)
		else: stump.append(leaning(q, lean * 0.4, rng.randf() * TAU))
	for i in 9:          # and ones that came all the way down, to be got round
		var q := Vector3(rng.randf_range(-50, 50), 0.24, rng.randf_range(24, 62) if i < 6 else rng.randf_range(-40, 2)); if not _clear_of(q, 1.2): continue
		var a := rng.randf() * TAU; var t := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5 - 0.012), q); var end := t * Vector3(0, 12.0, 0); if range(1, 9).any(func(k): return not _clear_of(q.lerp(end, k / 8.0), 1.1)): continue
		snapped_.append(t); var sh := BoxShape3D.new(); sh.size = Vector3(0.56, 12.6, 0.56); b._shapes.append([sh, t * Transform3D(Basis.IDENTITY, Vector3(0, 6.4, 0))])
	for t: Transform3D in tall + snapped_ + stump: if t.basis.y.y > 0.5: var sh := BoxShape3D.new(); sh.size = Vector3(0.52, 5.0, 0.52); b._shapes.append([sh, t * Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 0))])
	_posts_mesh = _pole(46.0, false); Blocks.many(self, _posts_mesh, tall, look); Blocks.many(self, _pole(12.8, true), snapped_, look); Blocks.many(self, _pole(2.6, true), stump, look)
	# everything they were holding up
	var c := Cord.new(Color(0.10, 0.10, 0.115), 0.022, 0.05, 0.0009, Cord.CABLE); add_child(c); c.lit({"above": Vector3(0.9, 0.9, 0.95), "below": Vector3(0.5, 0.5, 0.55)}); var runs := []; var all := tall.map(func(t): return [t, 38.0]) + snapped_.filter(func(t): return t.basis.y.y > 0.5).map(func(t): return [t, 12.0])
	for i in all.size():
		var t: Transform3D = all[i][0]; var near := range(all.size()).filter(func(j): return j != i and all[j][0].origin.distance_to(t.origin) < 34.0)
		for j in near.slice(0, 3):
			var u: Transform3D = all[j][0]; if j < i and rng.randf() < 0.6: continue
			var ya: float = ARMS[rng.randi() % 3] if all[i][1] > 20.0 else 12.0; var yb: float = ARMS[rng.randi() % 3] if all[j][1] > 20.0 else 12.0; var a := t * Vector3([-1.5, 1.5, 0.8][rng.randi() % 3], ya + 0.24, 0); var z := u * Vector3([-1.5, 1.5, -0.8][rng.randi() % 3], yb + 0.24, 0); runs.append([PackedVector3Array([a, z]), minf(rng.randf_range(1.0, 9.0), minf(a.y, z.y) * 0.72), 0.5])
		if rng.randf() < 0.55: var a := t * Vector3([-1.5, 1.5][i % 2], minf(all[i][1], 25.0) + 0.24, 0); var g := Vector3(a.x + rng.randf_range(-5, 5), 0.03, a.z + rng.randf_range(-5, 5)); if _clear_of(g, 1.0): runs.append([PackedVector3Array([a, Vector3(lerpf(a.x, g.x, 0.7), 1.6, lerpf(a.z, g.z, 0.7)), g, g + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2))]), 0.12, 0.35])
	c.lay(runs, 9)


# ---------------------------------------------------------------- the wire that hums, and the switches

func _live() -> void:
	for i in 3:
		var c := Cord.new(Color(0.20, 0.20, 0.215), 0.019, 0.0, 0.0010, Cord.CABLE); add_child(c); c.lit({"above": Vector3(0.9, 0.9, 0.95), "below": Vector3(0.5, 0.5, 0.55)}); var runs := []; var p: PackedVector3Array = _ways[i]
		for k in p.size() - 1: var low := minf(p[k].y, p[k + 1].y); var out := p[k].z > 9.0 or p[k].z < -36.0; runs.append([PackedVector3Array([p[k], p[k + 1]]), 0.0 if absf(p[k].y - p[k + 1].y) < 0.02 or not out else minf(0.22, maxf(low, 0.0) * 0.3), 0.0])
		c.lay(runs, 6)
		# what holds it up, where it's off the ground
		for k in p.size(): if (p[k].z > 19.0 or p[k].z < -39.0) and p[k].y > 0.9 and p[k].y < 3.4 and k > 0 and k < p.size() - 2: b.here = leaning(Vector3(p[k].x, 0, p[k].z), 0.10 * sin(k * 3.0), k * 1.7); var g := part(func(q: Blocks): q.post(Vector3.ZERO, Vector3(0, p[k].y + 0.05, 0), 0.09, WOOD, Blocks.BOARD, 8, 0.075)); g.transform = b.here; moves(g, Vector3(0.18, p[k].y, 0.18), Vector3(0, p[k].y * 0.5, 0)); b.here = Transform3D.IDENTITY
	for i in 5: _sparks.append(glow(Vector3.ZERO, 0.34 if i < 4 else 1.5, Vector3(0.62, 0.80, 1.0), 0.0))
	_hum = _voice("wire", 2.6, 0.0); _hum.play()


func _voice(n: String, size: float, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); add_child(p); p.stream = main.sound._file(n); p.unit_size = size; p.volume_db = db; p.max_db = 0.0; p.attenuation_filter_cutoff_hz = 20500.0; if p.stream: p.stream.loop = true
	return p


func _switches() -> void:
	var post := part(func(q: Blocks): q.put("pole_foot")); post.position = Vector3(46.0, 0, 27.95); moves(post, Vector3(0.55, 6, 0.55), Vector3(0, 3, 0))
	for i in 3:
		var t := Transform3D(Basis(Vector3.UP, FACES[i]), AT[i]); var g := part(func(q: Blocks): q.put("switch_box")); g.transform = t; moves(g, Vector3(0.17, 0.76, 0.40), Vector3(-0.365, 0, 0.20)); var l := part(func(q: Blocks): q.put("switch_lever")); l.transform = t * Transform3D(Basis(Vector3.RIGHT, _thrown(i)), Vector3(0.0, 0.02, 0.10)); _levers.append([l, t])
		var me := i; spot(AT[i] + t.basis.z * 0.2, 2.1, "throw", func(): _throw(me), func(): return stage == me and _after < 0.0)
	spot(DRAIN + Vector3(0, 0.7, -0.7), 2.8, "crawl", _go, func(): return finished and _passing > 21.0)


func _thrown(i: int) -> float: return -0.75 if i >= stage else 0.75


func _throw(i: int) -> void:
	if stage != i or _after >= 0.0: return
	_after = 0.0; var l: Node3D = _levers[i][0]; var t: Transform3D = _levers[i][1]; main.sound.play("lever", -3.0); create_tween().tween_method(func(v: float): l.transform = t * Transform3D(Basis(Vector3.RIGHT, v), Vector3(0.0, 0.02, 0.10)), -0.75, 0.75, 0.55).set_trans(Tween.TRANS_BACK)
	note("rung", i + 1); _hum.stop(); _strike(1.0, 0.25)


## The red lamps, from each switch on to the next.
func _red() -> void:
	for q in [[1, [Vector3(41.5, 3.4, 26.6), Vector3(29.0, 3.2, 21.0), Vector3(13.0, 3.6, 23.4), Vector3(-4.0, 3.3, 20.6), Vector3(-17.0, 3.2, 20.9)]], [2, [node_(OUT[1]) + Vector3(0, 2.5, 0), node_(OUT[2]) + Vector3(-0.9, 2.5, -0.9), node_(OUT[4]) + Vector3(0, 2.5, 0), Vector3(-13.1, 2.4, -38.6), Vector3(-17.2, 3.4, -45.0), Vector3(-8.6, 4.4, -53.6), Vector3(3.0, 6.4, -54.4)]], [3, [Vector3(13.0, 4.2, -55.2), Vector3(22.0, 4.2, -47.6), Vector3(27.4, 4.2, -56.0), Vector3(36.6, 4.2, -62.0), Vector3(31.0, 3.4, -68.2)]]]:
		for p: Vector3 in q[1]:
			var n := part(func(b_: Blocks): b_.put("red_lamp")); n.position = p
			if p.y > 0.0: var g := part(func(b_: Blocks): b_.post(Vector3(0, -p.y, -0.22), Vector3(0, 0.55, -0.22), 0.10, WOOD, Blocks.BOARD, 8, 0.08)); g.position = p; moves(g, Vector3(0.22, 4.0, 0.22), Vector3(0, 2.0 - p.y, -0.22))
			_beacons.append([p, q[0], glow(p + Vector3(0, -0.10, 0), 2.6, RED, 0.0), 0.0, 0.0])


## Which of them are nearest, for the shaders.
func _lamps(dt: float) -> void:
	var p: Vector3 = main.walker.position; var near := []; var k := 0
	for q in _beacons:
		k += 1; q[4] = maxf(q[4] - dt, 0.0); var on: bool = stage >= q[1] and q[4] <= 0.0; if on and stage == q[1] and q[3] < 0.02: main.sound.play("lamp_out", -15.0 - minf(p.distance_to(q[0]) * 0.3, 18.0), 1.5)
		var to := 1.0 if on else 0.0; if on and hash(Vector2i(int(_t * 9.0), k)) % 47 < 3: to = 0.35
		q[3] = move_toward(q[3], to, dt * 6.0); var beat: float = q[3] * (0.72 + 0.28 * sin(_t * 1.9 - k * 0.55)); q[2].visible = q[3] > 0.01; q[2].material_override.set_shader_parameter("strength", 0.34 * beat); near.append([p.distance_squared_to(q[0]), Vector4(q[0].x, q[0].y - 0.1, q[0].z, beat * 0.34)])
	near.sort_custom(func(x, y): return x[0] < y[0]); var v := near.slice(0, 8).map(func(q): return q[1]); _water.material_override.set_shader_parameter("lamps_", v.slice(0, 4).map(func(q): return Vector4(q.x, q.y, q.z, q.w * 2.4)))
	RenderingServer.global_shader_parameter_set("street_a", Projection(v[0], v[1], v[2], v[3])); RenderingServer.global_shader_parameter_set("street_b", Projection(v[4], v[5], v[6], v[7])); RenderingServer.global_shader_parameter_set("streets", 8.0); RenderingServer.global_shader_parameter_set("street_tint", RED)


func _exit_tree() -> void: RenderingServer.global_shader_parameter_set("streets", 0.0); RenderingServer.global_shader_parameter_set("street_tint", Vector3(1.0, 0.60, 0.26)); RenderingServer.global_shader_parameter_set("bolt", Vector4.ZERO)


# ---------------------------------------------------------------- the ones that move

const MANY := 22

func _moving() -> void:
	for m: Mesh in (_posts_mesh.get_meta("all") if _posts_mesh.has_meta("all") else [_posts_mesh]):
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = MANY; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Blocks._coat(m, look); mi.custom_aabb = AABB(Vector3(-120, -5, -120), Vector3(240, 70, 240)); add_child(mi); _them.append(mm)
	for i in MANY:
		var body := AnimatableBody3D.new(); body.sync_to_physics = false; var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(0.5, 5, 0.5); c.shape = sh; c.position.y = 2.5; body.add_child(c); add_child(body); _walkers.append({"t": leaning(Vector3(0, -80, 0), 0.0, 0.0), "body": body}); _place(i, _walkers[i].t)


func _place(i: int, t: Transform3D) -> void: _walkers[i].t = t; _walkers[i].body.transform = t; for mm: MultiMesh in _them: mm.set_instance_transform(i, t)


## In the dark after a flash: nearer, and bending over. Never in your way, and never while you could see it.
func _shift(first := false) -> void:
	var w: Walker = main.walker; var o := w.position; var c := w.cam.global_transform; if o.y < -1.0 or _far <= 0.0: return
	var rng := RandomNumberGenerator.new(); rng.seed = hash(int(_t * 100.0)); var close := lerpf(30.0, 9.5, _far); var moved := 0
	for i in MANY:
		var was: Vector3 = _walkers[i].t.origin; var d := was - c.origin; var flat_ := Vector2(d.x, d.z).length()
		if not first and was.y > -1.0 and (flat_ < 8.0 or (flat_ < 22.0 and d.normalized().dot(-c.basis.z) > 0.80)): continue          # (you'd see)
		for k in 14:
			var a := (i + rng.randf_range(-0.45, 0.45)) / MANY * TAU; var r := close + (absf(sin(i * 2.4)) * 20.0) + k * 1.5; var q := Vector3(o.x + sin(a) * r, 0, o.z + cos(a) * r)
			if absf(q.x) > 74.0 or q.z > 74.0 or not _clear_of(q, 3.4) or _poles.any(func(p): return p[0].origin.distance_to(q) < 2.0): continue
			var to := atan2(o.x - q.x, o.z - q.z); _place(i, leaning(q, lerpf(0.06, 0.30, _far) * rng.randf_range(0.7, 1.2), to, to + rng.randf_range(-0.3, 0.3))); moved += 1; break
	if moved > 3 and _far > 0.35 and not first: main.sound.play("groan", -20.0 + 6.0 * _far, 0.8)


# ---------------------------------------------------------------- the weather

func _weather() -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(1, 1); mm.mesh = q; mm.instance_count = [500, 800, 1300, 2000][Keep.tier()]; var rng := RandomNumberGenerator.new(); rng.seed = 2
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_rain = MultiMeshInstance3D.new(); _rain.multimesh = mm; _rain.material_override = Kit.mat("rain"); _rain.custom_aabb = AABB(Vector3.ONE * -900, Vector3.ONE * 1800); add_child(_rain)
	# what's run down into the canal, and on into the drains
	var pm := PlaneMesh.new(); pm.size = Vector2(152.0, 46.6); _water = MeshInstance3D.new(); _water.mesh = pm; _water.position = Vector3(0, LOW + 0.05, -8.0); _water.material_override = Kit.mat("dark_water", {"ripples": Kit.ripples(), "caustic": Kit.caustic(), "tint": Vector3(0.050, 0.052, 0.042), "body": 0.16, "swell_": 0.22, "rush": 0.8, "now": Vector3(0.02, 0.025, 0.03), "lamps_c": RED, "lamps_n": 4}); _water.material_override.render_priority = 2; add_child(_water); waters.append(_water); rain = 9.0
	# those that are up there. You only ever see them against a flash
	var up := MultiMesh.new(); up.transform_format = MultiMesh.TRANSFORM_3D; up.use_custom_data = true; var h := QuadMesh.new(); h.size = Vector2(1.7, 2.6); h.center_offset = Vector3(0, 1.3, 0); up.mesh = h; var at := []
	for p in _poles: for y in ARMS: if y < p[1]: at.append(p[0] * Vector3(1.1 if int(y) % 2 else -1.0, y + 0.08, 0))
	up.instance_count = at.size(); for i in at.size(): up.set_instance_transform(i, Transform3D(Basis.IDENTITY, at[i])); up.set_instance_custom_data(i, Color(fposmod(i * 0.381, 1.0), fposmod(i * 0.617, 1.0), 0, 0))
	_crowd = MultiMeshInstance3D.new(); _crowd.multimesh = up; _crowd.material_override = Kit.mat("perched"); _crowd.custom_aabb = AABB(Vector3(-90, 0, -90), Vector3(180, 70, 180)); add_child(_crowd)


func _strike(how := 1.0, late := -1.0) -> void:          # (two flickers, never more)
	_flashes = [[0.0, how * 0.75], [0.16, how]]; _thunder = late if late >= 0.0 else randf_range(0.7, 3.2)


func _lightning(delta: float) -> void:
	_next -= delta; if _next < 0.0 and _after < 0.0: _next = randf_range(9.0, 19.0) if stage < 3 else randf_range(5.0, 10.0); _strike(randf_range(0.55, 1.0))
	for q in _flashes: q[0] -= delta; if q[0] <= 0.0: _flash = maxf(_flash, q[1])
	var had := not _flashes.is_empty(); _flashes = _flashes.filter(func(q): return q[0] > 0.0); _flash = _flash * exp(-delta * (5.5 if _flashes.is_empty() else 11.0))
	if had and _flashes.is_empty(): get_tree().create_timer(0.75).timeout.connect(func(): if is_inside_tree(): _shift())
	if _thunder >= 0.0: _thunder -= delta; if _thunder < 0.0: main.sound.play("thunder%d" % (1 + randi() % 3), -5.0 - randf() * 5.0, randf_range(0.88, 1.06))
	var under_: bool = main.walker.position.y < -1.2 and main.walker.position.z < 8.6; var k := _flash * (0.0 if under_ else 1.0); RenderingServer.global_shader_parameter_set("bolt", Vector4(0.35, 0.80, -0.48, k)); var sky_: ShaderMaterial = _sky.material_override; sky_.set_shader_parameter("flash", _flash)
	var h := AIR * (0.45 if under_ else 1.0) + Vector3(0.36, 0.42, 0.54) * k * 0.55; haze = Vector4(h.x, h.y, h.z, 0.030 if under_ else 0.020); RenderingServer.global_shader_parameter_set("haze", haze)
	_crowd.material_override.set_shader_parameter("flash", _flash); _crowd.material_override.set_shader_parameter("many", [0.10, 0.35, 0.65, 1.0][stage]); _rain.visible = not under_; _rain.material_override.set_shader_parameter("roof", 1.0 if under_ else 0.0)


# ---------------------------------------------------------------- the birds

## All of them on the ground, and all of them looking at the platform.
func _birds() -> void:
	var l := []; var rng := RandomNumberGenerator.new(); rng.seed = 6
	for i in 90: var a := rng.randf_range(-0.9, 2.2); var r := rng.randf_range(7.0, 19.0); var q := Vector3(-52.0 + sin(a + PI * 0.5) * r, 0, 58.0 + cos(a + PI * 0.5) * r * 0.9); if q.x > -52.0 and _road.get_closest_point(q).distance_to(q) > 1.0: l.append(Transform3D(Basis(Vector3.UP, atan2(q.x + 57.0, q.z - 60.0) + rng.randf_range(-0.12, 0.12)).scaled(Vector3.ONE * 2.1), q))
	var m := Fowl.mat("small", Fowl.light(self)); m.set_shader_parameter("nosy", 0.06); Fowl.many(self, "small", false, l, m, 1)


func _busy_here() -> bool:
	var c: Camera3D = main.walker.cam; var e := c.global_position; var f := -c.global_basis.z
	return spots.any(func(s): return s != _here and Vector2(s.at.x - e.x, s.at.z - e.z).length() < s.r and absf(s.at.y - e.y) < 3.0 and f.dot((s.at - e).normalized()) > 0.6 and (not s.when.is_valid() or s.when.call()))


const TUNE := [3, 4, 6, 5, 3, 2, 1, 2]          # (it was theirs, once)
func _whistle() -> void:
	if _since > 14.0: _song = 0
	main.sound.note(TUNE[_song % 8], "whistle", -7.0); _song += 1; _since = 0.0; _reply = 0.0


# ---------------------------------------------------------------- what happens

## Once one's been thrown.
func _then(delta: float) -> void:
	var was := _after; _after += delta; var at := func(t: float) -> bool: return was < t and _after >= t
	if at.call(1.6):
		stage += 1; _far = [0.5, 0.75, 1.0, 1.0][stage]; var i := 0; for q in _beacons: if q[1] == stage: q[4] = 0.5 + 0.55 * i; i += 1
	if at.call(2.6): main.ui.say(["", "lines_2", "lines_3", "lines_4"][stage], 0.6)
	if stage == 2 and at.call(3.4): main.sound.play("gate", -5.0, 0.8); create_tween().tween_property(_gate, "position:y", _gate.position.y + 2.15, 3.0).set_trans(Tween.TRANS_SINE)
	if stage == 3 and at.call(3.0): _passing = 0.0; finish()
	if _after > 4.4: _after = -1.0; if stage < 3: _hum.play()


## Something goes by. The rails shake, the lamps swing round to it; there's nothing there.
func _goes_by(delta: float) -> void:
	var was := _passing; _passing += delta; var at := func(t: float) -> bool: return was < t and _passing >= t
	if _passing < 24.0 and int(was / 0.55) != int(_passing / 0.55): main.sound.note(5, "bell", -12.0 - maxf(_passing - 18.0, 0.0) * 2.0)
	_arm.rotation.z = lerpf(0.62, 0.02, smoothstep(0.0, 3.0, _passing)) if _passing < 21.0 else lerpf(0.02, 0.62, smoothstep(21.0, 24.0, _passing))
	if at.call(3.0): _train = _voice("wagon", 9.0, 4.0); _train.play(); main.ui.say("lines_5", 2.0)
	if _train: _train.position = Vector3(-170.0 + (_passing - 3.0) * 19.0, 1.5, RAIL); if _passing > 21.0: _train.queue_free(); _train = null
	if at.call(10.5): _strike(1.0, 0.1)
	if at.call(21.0): main.ui.say("lines_6", 1.0)


func _settle() -> void:
	_far = [0.0, 0.75, 1.0, 1.0][stage]; for q in _beacons: q[3] = 1.0 if stage >= q[1] else 0.0
	for i in 3: _levers[i][0].transform = _levers[i][1] * Transform3D(Basis(Vector3.RIGHT, _thrown(i)), Vector3(0.0, 0.02, 0.10))
	if stage >= 2: _gate.position.y += 2.15
	if stage == 3: _passing = 99.0; _hum.stop()
	_shift(true)


func tick(delta: float) -> void:
	_t += delta; _since += delta; var w: Walker = main.walker; var p := w.position; var dt := minf(delta, 0.05); var c := w.cam; _here.at = c.global_position - c.global_basis.z * 1.2
	if _after >= 0.0: _then(delta)
	if _passing >= 0.0 and _passing < 60.0: _goes_by(delta)
	_lamps(dt); _lightning(dt)
	if stage == 0 and _far < 0.5 and p.x > -40.0: _far = 0.5
	# where the wire's nearest is where you hear it from; and something runs along it, the way to go
	if stage < 3:
		var s := nearest(stage, p); _hum.position = along(stage, s); var bad := fposmod(_t * 0.37, 1.0)
		for i in 4: var at := along(stage, s - 5.0 + fposmod(_t * 7.0 + i * 5.5, 22.0)); _sparks[i].position = at + Vector3(0, 0.03, 0); _sparks[i].material_override.set_shader_parameter("strength", 0.0 if _after >= 0.0 else 0.55 * (0.5 + 0.5 * sin(_t * 31.0 + i * 2.0)) * smoothstep(0.0, 4.0, fposmod(_t * 7.0 + i * 5.5, 22.0)))
		var z: float = _long[stage][_ways[stage].size() - 1]; var q := s + 9.0; _sparks[4].position = along(stage, minf(q - fposmod(q, 13.0) + 6.0, z)); var zap := bad < 0.14 and hash(int(_t * 24.0)) % 3 > 0 and _after < 0.0; _sparks[4].material_override.set_shader_parameter("strength", 0.7 if zap else 0.0)
		if zap and fposmod((_t - delta) * 0.37, 1.0) > 0.14: main.sound.play("zap", -13.0 - clampf(p.distance_to(_sparks[4].position) * 0.5, 0.0, 14.0), randf_range(0.85, 1.2))
	else: for q in _sparks: q.visible = false
	# the water in the drains comes up, once there's power to whatever it is that lets it in
	var to := 0.55 if stage >= 2 else 0.0; _rose = move_toward(_rose, to, dt * 0.012); _water.position.y = LOW + 0.05 + _rose
	if _reply >= 0.0:
		_reply += delta; if _reply > 1.5: _reply = -1.0; main.sound.note(TUNE[(_song - 1) % 8], "whistle", -15.0 if _song < 3 else -9.0); if _song == 1: main.ui.say("lines_whistle", 1.0)
		if _song >= 4 and _reply < 0.0 and not _said.has("w"): _said.w = true; main.ui.say("lines_whistle2", 0.5); _strike(1.0, 0.2)
	if not _said.has("pipe") and p.y < -2.0 and p.z < 8.0: _said.pipe = true; main.ui.say("lines_pipe", 1.0)
	under = "water" if p.y < LOW + 0.3 + _rose and p.y < -2.0 else ("stone" if field.bare_at(p) or p.y < -0.3 else ("wood" if p.y > 0.4 and p.z < -45.0 else "grass"))


var _gone := false
func _go() -> void: if not _gone and not main.busy: _gone = true; main.home()
func leave() -> void: _go()
func breathed(n: int) -> void: if n == 2: main.ui.say("lines_sit")
func allowed(p: Vector3) -> bool: return not field.bare_at(p) and p.y > -0.5


func goal() -> Array: return ["g_lines", stage, 3] if stage < 3 else ["g_lines_out"]


func next() -> Array:
	if _after >= 0.0: return []
	if stage == 3: return ["n_line_out", DRAIN + Vector3(0, 0.8, 0)] if _passing > 22.0 else []
	var s := nearest(stage, main.walker.position); return [["n_wire", "n_pipes", "n_wreck"][stage], along(stage, s + 6.0)]
