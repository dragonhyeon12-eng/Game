extends "res://scripts/places/suburbia.gd"
## 14, NOBODY'S HOME: the street with the pink houses again, at night. They've slid, sunk, turned over and piled up; a telephone's ringing in one of them.
## They turn round when you're not looking, to see where you are.

const PIT := Vector3(112, 0, -50)
const DOWN := 11.0                      # how deep it is
const PLANKS := Color(0.48, 0.38, 0.281)
const TARMAC := Color(0.30, 0.30, 0.315)
const DIRT := Color(0.30, 0.235, 0.18)
# the ones just standing about: x, y, z, turn, pitch, roll (degrees)
const ABOUT := [[10, -0.14, -13, 2, 0, 2], [50, -0.12, -13, -3, 1, -1.4], [70, 2.97, -13, 4, 0, 180], [90, 2.95, -13.6, 6, -90, 0], [110, -2.75, -13, 8, 4, -11], [130, -0.12, -13, 0, -2, 1], [49.2, -0.36, 0.6, -90, 0, 4],
	[10, -0.12, -39, 4, 0, 1.2], [30, -2.8, -39, -6, 3, 9], [50.5, 3.62, -39, 0, 0, 90], [132.4, -0.42, -43, 78, 5, 0], [10, -0.10, -65, -2, 0, -1.6], [27.5, -0.35, -66, 90, 2, 3],
	[-10, -0.2, -39, 90, 0, -3], [-10, -0.1, -65, 88, 0, 1], [131, -0.3, -66, -84, 4, 0]]
const HEAP := [[68, -3.5, -34, 0, 0, -12], [77.5, 0, -35, 0, 0, 0], [85.5, 0, -35, 0, 0, 0], [82.2, 10.0, -35.4, 25, 4, 9], [83.2, 15.7, -35.0, -32, 8, 157], [79.6, 16.8, -39.4, 70, -34, 12], [74.0, -1.5, -43.6, 205, 9, -17], [88.6, -1.3, -44.2, -62, 0, 21], [80.8, 2.9, -46.4, 100, -4, 176], [90.2, -1.9, -27.6, 38, 0, 22]]
const FELL := [[116.4, -8.3, -57.0, 32, 6, 171], [101.6, -1.1, -39.4, 48, 10, 4], [104.2, -11.3, -41.8, 160, 20, 8]]
# the ones that turn round
const WATCH := [[30, 0, 13.4], [52, 0, 13.4], [72, 0, 13.6], [92, 0, 13.4], [12, 0, 13.4], [112, 0, 13.4], [20, 0, -92.4], [42, 0, -92.4], [64, 0, -92.4], [86, 0, -92.4], [108, 0, -92.4], [128, 0, -92.4], [147, 0, -20], [147, 0, -48], [147, 0, -74]]
const TOWERS := [Vector3(80, 0, -65), Vector3(68, 0, -65)]          # two in among the hedges, standing on another that's upside down
# the street lamps: where, and which way each leans over
const LAMPS := [[9.0, -4.7, 0.0], [41.7, 4.7, PI], [22.0, -21.3, PI], [62.0, -30.7, 0.0], [96.5, -21.3, PI], [78.0, 4.7, PI], [36.0, -56.7, 0.0], [94.0, -47.3, PI], [30.0, -73.3, PI], [74.0, -82.7, 0.0], [112.0, -82.7, 0.0], [110.0, 4.7, PI], [130.0, -30.0, -PI * 0.5]]
const HEAD := Vector3(0, 5.50, 1.56)
const FALLEN := 13                      # the one in the pit
const SWING := Vector3(64.9, 0, -7.0)
const A := Vector3(30, -0.42, -13)
const C := Vector3(56, 2.93, -65)
const D := Vector3(106.4, -10.98, -51.6)
var stage := 0                          # telephones answered
var _homes := []                        # every house: {t: where it is, w: its first window, n: what turns, body}
var _panes: MultiMesh
var _state := []                        # each window: [on, somebody, number, what sort, wants on, wants somebody]
var _on := []                           # the street lamps
var _want := []
var _halos := []
var _phones := []
var _ring: AudioStreamPlayer3D
var _tick: AudioStreamPlayer3D
var _lit := [1.0, 1.0, 0.0, 0.35, 0.0, 0.0]          # lamps indoors: A, B, C, the yellow door, the television
var _swing := []
var _out := -1.0                        # seconds since somebody rang off
var _gap: Node3D
var _screen: MeshInstance3D
var _steps := 0.0
var _still := 0.0
var _seen_turn := false


static func fr(q: Array) -> Transform3D: return Transform3D(Basis.from_euler(Vector3(deg_to_rad(q[4]) if q.size() > 4 else 0.0, deg_to_rad(q[3]) if q.size() > 3 else 0.0, deg_to_rad(q[5]) if q.size() > 5 else 0.0)), Vector3(q[0], q[1], q[2]))
static func in_a() -> Transform3D: return fr([A.x, A.y, A.z, -2, 0, -7])
static func in_b() -> Transform3D: return fr([81.5, 4.72, -35.0, -90, 0, 0])
static func in_c() -> Transform3D: return fr([C.x, C.y, C.z, 0, 0, 180])
static func in_d() -> Transform3D: return fr([D.x, D.y, D.z, 90, -2, 2.5])


const MOON := Vector3(0.088, 0.112, 0.160)          # (as in night_sky(), shaders/common.gdshaderinc: the sixth of the lamps, and never out)

func build() -> void:
	leafy = {"green": Vector3(0.20, 0.265, 0.12), "green2": Vector3(0.33, 0.36, 0.18)}; tune = "nobody"; air = "nobody"; under = "stone"; bed = 1; lowest = -16.0; lamp = 1.0; stage = clampi(int(noted("rung", 0)), 0, 3)
	film = {"key": 0.30, "bloom": 0.60, "vignette": 0.54, "film": 0.45, "sat": 0.92, "low": Vector3(0.90, 0.98, 1.06), "high": Vector3(1.03, 1.0, 0.94), "exposure": 1.35}
	haze = Vector4(0.158, 0.180, 0.220, 0.018); vapour = {"body": Vector4(0.046, 0.25, 1.0, 0.88), "floor": 0.003, "own": Vector3(0.026, 0.033, 0.048), "drift": Vector3(0.22, 0.0, 0.10)}; motes = {"box": 7.0, "amount": 0.45, "colour": Vector3(0.80, 0.86, 0.95), "drift": Vector3(0.12, 0.02, 0.05)}; shaded = Vector4(-20, -92, 1.0 / 156.0, 1.0 / 97.0); shade_out = Vector3(0.012, 0.015, 0.020)
	sky({"top": Vector3(0.060, 0.076, 0.112), "middle": Vector3(0.124, 0.144, 0.184), "low": Vector3(haze.x, haze.y, haze.z), "sun": Vector3(0.3, 0.8, 0.3), "glow": 0.0, "wisp": Kit.grain(), "wisps": 0.12, "disc": 0.0, "hills": 0.0})
	light({"age": 0.55, "outside": 0.0, "to_key": Vector3(0.2, 1.0, 0.1), "key": Vector3(0.02, 0.02, 0.03), "above": Vector3(0.05, 0.06, 0.08), "below": Vector3(0.02, 0.02, 0.03), "damp": 0.80, "dyed": 1.0, "lots_on": 1.0, "lots": [Vector4(25.5, -16.6, 34.5, -9.4), Vector4(78, -39.5, 85, -31), Vector4(52, -68.4, 60, -61.6), Vector4(94, -56, 109, -47), Vector4.ZERO, Vector4.ZERO],
		"dyes": PackedVector3Array([Vector3(1.0, 0.72, 0.40), Vector3(1.0, 0.80, 0.52), Vector3(1.0, 0.70, 0.38), Vector3(1.0, 0.66, 0.26), Vector3(0.55, 0.72, 1.0), MOON])})
	litter = {"stones": Vector3(0.15, 0.60, 0.15), "flats": Vector3(0.20, 0.62, 0.55), "papers": 0.16, "twigs": Vector3(0.02, 0.45, 0.55), "leaf_a": Vector3(0.30, 0.22, 0.14), "leaf_b": Vector3(0.50, 0.36, 0.20), "wind": Vector2(0.55, 0.22)}; bounds = Rect2(-14.5, -86.0, 150.0, 90.6); start = [Vector3(-9.0, 0.32, -0.4), in_a() * Vector3(1.2, 0.24, 1.2), in_b() * Vector3(1.6, 0.2, 1.2), Vector3(56.0, 0.06, -76.0)][stage]; start_yaw = [-PI * 0.5, PI, -PI * 0.5, -PI * 0.5][stage]; free = 0
	_grass(); _land(); _pit(); halt(Vector3(-10, 0, -0.5), "nobody_sign")
	_crooked(); _heap(); _first(); _second(); _third(); _way_down(); _halves(); _posts(); _maze(); _others(); b.done(self, look)
	_turning(); _windows(); _night(); _things(); _ringing()
	seat(Vector3(-10.05, 0.78, 1.55), PI, Vector3(-10.0, 0.32, 0.6), 1.5) if false else null
	_settle(); main.ui.say(["nobody_0", "nobody_back", "nobody_back", "nobody_back"][stage], 4.0); if stage == 0: main.ui.say("nobody_1", 7.0)
	words()


# ---------------------------------------------------------------- the ground

func _edge() -> PackedVector2Array:
	var out := PackedVector2Array(); for i in 26: var a := TAU * i / 26.0; var r := 14.0 + 1.0 * sin(i * 2.3) + 0.8 * sin(i * 5.1 + 1.0); out.append(Vector2(PIT.x + cos(a) * r, PIT.z + sin(a) * r))
	return out


func _grass() -> void:
	field = Field.new(); add_child(field); var bare := []
	for r in 5: bare.append(Rect2(-30, -26.0 * r - 5.4, 240, 10.8))
	for c in 11: bare.append(Rect2(20.0 * c - 1.7, -112, 3.4, 120))
	bare.append(Rect2(39.6, -73.6, 60.8, 17.2)); bare.append(Rect2(PIT.x - 15.4, PIT.z - 15.4, 30.8, 30.8))
	for q in ABOUT + HEAP + [[A.x, 0, A.z, -2]] + WATCH: _under(bare, fr(q))
	field.level(Rect2(-20, -92, 156, 97), 0.5, bare, Color(0.115, 0.12, 0.070), Vector3(0.3, 0.8, 0.3), 1.55, 0.0, "nobody_lawn")


## The bit of ground something's standing on.
func _under(bare: Array, t: Transform3D) -> void:
	for i in 15:
		for j in 12: var p := t * Vector3(-3.5 + i * 0.5, 0.2, -2.75 + j * 0.5); bare.append(Rect2(p.x - 0.3, p.z - 0.3, 0.6, 0.6))


## Something hard with corners, all of them given.
func _hard(p: Array) -> void: var s := ConvexPolygonShape3D.new(); s.points = PackedVector3Array(p); b._shapes.append([s, b.here])


func _land() -> void:
	var g := Color(0.33, 0.35, 0.21); var x0 := PIT.x - 20.0; var x1 := PIT.x + 20.0; var z0 := PIT.z - 20.0; var z1 := PIT.z + 20.0
	for q in [[-160, x0, -230, 140], [x1, 280, -230, 140], [x0, x1, -230, z0], [x0, x1, z1, 140]]: flat(q[0], q[1], q[2], q[3], 0.0, g, Blocks.TOWN)
	for q in [[-60, x0, -140, 40], [x1, 200, -140, 40], [x0, x1, -140, z0], [x0, x1, z1, 40]]: b.bar(Vector3(q[0], -1.0, q[2]), Vector3(q[1], 0.0, q[3]))
	# and up to the edge of it
	var e := _edge(); var n := e.size(); var far := func(p: Vector2) -> Vector2: var d := p - Vector2(PIT.x, PIT.z); return Vector2(PIT.x, PIT.z) + d * 20.0 / maxf(absf(d.x), absf(d.y))
	for i in n:
		var p := e[i]; var q := e[(i + 1) % n]; var fp: Vector2 = far.call(p); var fq: Vector2 = far.call(q); var m := Vector2(fp.x, fq.y) if absf(fp.x - PIT.x) > absf(fp.y - PIT.z) else Vector2(fq.x, fp.y); var v := func(k: Vector2, y := 0.0) -> Vector3: return Vector3(k.x, y, k.y)
		b.quad(v.call(p), v.call(q), v.call(fq), v.call(fp), g, Blocks.TOWN, 1.0, 1.0, [p, q, fq, fp]); if absf(fp.x - fq.x) > 0.01 and absf(fp.y - fq.y) > 0.01: b.tri(v.call(fp), v.call(fq), v.call(m), g, Blocks.TOWN, [fp, fq, m])
		_hard([v.call(q), v.call(p), v.call(fp), v.call(fq), v.call(m), v.call(q, -0.6), v.call(p, -0.6), v.call(fp, -0.6), v.call(fq, -0.6), v.call(m, -0.6)])


## Where the crossing was. Everything near it's on its way in.
func _pit() -> void:
	var e := _edge(); var n := e.size(); var c := Vector2(PIT.x, PIT.z); var foot := func(p: Vector2, i: int) -> Vector2: return c + (p - c) * (0.86 + 0.04 * sin(i * 3.7))
	for i in n:
		var p := e[i]; var q := e[(i + 1) % n]; var fp: Vector2 = foot.call(p, i); var fq: Vector2 = foot.call(q, (i + 1) % n); var y := -DOWN
		b.quad(Vector3(fp.x, y, fp.y), Vector3(fq.x, y, fq.y), Vector3(q.x, 0, q.y), Vector3(p.x, 0, p.y), DIRT, Blocks.EARTH); b.tri(Vector3(c.x, y, c.y), Vector3(fq.x, y, fq.y), Vector3(fp.x, y, fp.y), DIRT, Blocks.EARTH, [c, fq, fp])
		var o := (p - c).normalized() * 0.8; var o2 := (q - c).normalized() * 0.8; _hard([Vector3(fp.x, y, fp.y), Vector3(fq.x, y, fq.y), Vector3(q.x, -0.3, q.y), Vector3(p.x, -0.3, p.y), Vector3(fp.x + o.x * 3.0, y, fp.y + o.y * 3.0), Vector3(fq.x + o2.x * 3.0, y, fq.y + o2.y * 3.0), Vector3(q.x + o2.x, -0.3, q.y + o2.y), Vector3(p.x + o.x, -0.3, p.y + o.y)])
	for q in [[-15.0, -4.0, -15.0, 15.0], [-4.0, 15.0, -15.0, 15.0]]:          # (not where the stairs go down)
		if q[0] > -15.0: b.bar(Vector3(PIT.x + q[0], -DOWN - 1.0, PIT.z + q[2]), Vector3(PIT.x + q[1], -DOWN, PIT.z + q[3]))
		else: b.bar(Vector3(PIT.x + q[0], -DOWN - 1.0, PIT.z + q[2]), Vector3(PIT.x + q[1], -DOWN, D.z - 1.2)); b.bar(Vector3(PIT.x + q[0], -DOWN - 1.0, D.z + 1.2), Vector3(PIT.x + q[1], -DOWN, PIT.z + q[3]))
	# the road's gone down in tongues: round the east side, and back across
	_tongue(Vector3(113.2, 0.02, -65.4), Vector3(122.2, -4.9, -53.2), 4.0); _tongue(Vector3(122.6, -4.98, -48.6), Vector3(113.6, -10.98, -40.4), 3.6)
	b.span(Vector3(119.6, -5.4, -53.6), Vector3(124.6, -4.95, -47.4), TARMAC, Blocks.ROAD); b.span(Vector3(120.2, -DOWN, -53.0), Vector3(124.4, -5.4, -48.0), DIRT, Blocks.EARTH)


## A length of road, tipped: you can walk on it. From `a` down to `z`.
func _tongue(a: Vector3, z: Vector3, wide: float) -> void:
	var d := z - a; var run := Vector2(d.x, d.z).length(); var was := b.here; b.here = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, -atan2(d.y, run)), (a + z) * 0.5); b.box(Vector3(0, -0.20, 0), Vector3(wide, 0.40, d.length() + 0.5), TARMAC, Blocks.ROAD); b.here = was
	var o := Vector3(cos(atan2(d.x, d.z)), 0, -sin(atan2(d.x, d.z))) * wide * 0.5; var u := Vector3(0, -0.3, 0)
	var foot := func(p: Vector3, s: float) -> Vector3: return Vector3(p.x, -DOWN, p.z) + o * s * (1.0 + 0.14 * (p.y + DOWN))
	_hard([a + o + u, a - o + u, z + o + u, z - o + u, foot.call(a, 1.0), foot.call(a, -1.0), foot.call(z, 1.0), foot.call(z, -1.0)])          # (and the earth under it)


# ---------------------------------------------------------------- the houses

## What you can walk into, and climb on, of a house: its walls as one block, and its roof.
func _block(t: Transform3D, to: Blocks = b) -> void:
	var was := to.here; to.here = t; to.bar(Vector3(-3.5, 0, -2.7), Vector3(3.5, 2.95, 2.7)); _roof(to); to.here = was


func _roof(to: Blocks) -> void:
	for s in [-1, 1]:
		var c := ConvexPolygonShape3D.new(); c.points = PackedVector3Array([Vector3(s * 3.92, 2.66, 3.1), Vector3(s * 3.92, 2.66, -3.1), Vector3(0, 5.70, 3.1), Vector3(0, 5.70, -3.1), Vector3(s * 3.92, 2.78, 3.1), Vector3(s * 3.92, 2.78, -3.1), Vector3(0, 5.40, 3.1), Vector3(0, 5.40, -3.1)]); to._shapes.append([c, to.here])
	to.bar(Vector3(1.25, 3.9, -1.25), Vector3(1.95, 6.0, -0.55))


## What nobody was ever meant to see of a house.
func _bottom(p: Blocks) -> void: p.quad(Vector3(-3.55, 0.0, -2.75), Vector3(3.55, 0.0, -2.75), Vector3(3.55, 0.0, 2.75), Vector3(-3.55, 0.0, 2.75), Color(0.34, 0.27, 0.21), Blocks.BOARD)


func _crooked() -> void:
	var one := Blocks.new(); one.cell = 0.0; one.solid = false; _house(one, false, Color(0.96, 0.95, 0.93)); _bottom(one); var body := one.mesh(); var at := []; var tints := []; set_meta("body", body)
	for q in ABOUT + HEAP + FELL: var t := fr(q); at.append(t); tints.append(Color.WHITE); _block(t); _homes.append({"t": t})
	for p in TOWERS: var t := fr([p.x, 2.95, p.z, 8.0 if p.x > 70 else -11.0, 0, 180]); at.append(t); tints.append(Color.WHITE); b.bar(Vector3(p.x - 3.9, 0, p.z - 3.0), Vector3(p.x + 3.9, 2.95, p.z + 3.0)); _homes.append({"t": t, "dark": true})
	# and past where anybody could get to
	for c in range(-2, 9): for r in [-2, 4, 5]: if r != 4 or c % 2: at.append(fr([10.0 + 20.0 * c, 0.0, -13.0 - 26.0 * r + (3.0 if r == 4 else 0.0), sin(c * 5.0 + r) * 5.0, 0, sin(c * 3.0 + r * 7.0) * 3.0])); tints.append(Color.WHITE)
	var there := not Blocks.made.is_empty(); Blocks.many(self, body, at, look, tints, 30.0 if there else 0.0)
	var far := Blocks.new(); far.cell = 0.0; far.solid = false; far.box(Vector3(0, 1.48, 0), Vector3(7.0, 2.95, 5.4), PINK, Blocks.PLANK, 0.0, false, "xXzZy"); set_meta("far", far)
	for s in [-1, 1]:
		far.quad(Vector3(s * 3.92, 2.66, s * 3.1), Vector3(s * 3.92, 2.66, -s * 3.1), Vector3(0, 5.70, -s * 3.1), Vector3(0, 5.70, s * 3.1), Color(0.56, 0.54, 0.60), Blocks.SHINGLE); far.box(Vector3(s * 2.05, 1.55, 2.72), Vector3(1.0, 1.2, 0.04), Color(0.07, 0.08, 0.10), Blocks.METAL, 0.0, false, "Z"); far.box(Vector3(s * 1.6, 1.55, -2.72), Vector3(1.0, 1.2, 0.04), Color(0.07, 0.08, 0.10), Blocks.METAL, 0.0, false, "z")
	far.tri(Vector3(-3.5, 2.95, 2.7), Vector3(3.5, 2.95, 2.7), Vector3(0, 5.55, 2.7), PINK, Blocks.PLANK); far.tri(Vector3(3.5, 2.95, -2.7), Vector3(-3.5, 2.95, -2.7), Vector3(0, 5.55, -2.7), PINK, Blocks.PLANK); far.box(Vector3(1.6, 5.0, -0.9), Vector3(0.7, 2.0, 0.7), Color(0.72, 0.42, 0.36), Blocks.BRICK, 0.0, false, "xXzZY"); _bottom(far); far.box(Vector3(0, 1.2, 2.72), Vector3(1.0, 2.1, 0.05), Color(0.96, 0.95, 0.93), Blocks.PLAIN, 0.0, false, "Z")
	var m := far.mesh(); set_meta("far", m); if there: Blocks.many(self, m, at, look, tints, 0.0, 30.0)


## The pile of them, and the planks somebody's put across.
func _heap() -> void:
	_plank(Vector3(69.3, 2.24, -34.2), Vector3(73.95, 3.06, -34.2), 1.5); _plank(Vector3(89.1, 2.98, -34.6), Vector3(95.4, 0.06, -34.2), 1.3)


func _plank(a: Vector3, z: Vector3, wide: float) -> void:
	var d := z - a; var run := Vector2(d.x, d.z).length(); var was := b.here; b.here = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, -atan2(d.y, run)), (a + z) * 0.5); b.box(Vector3(0, -0.03, 0), Vector3(wide, 0.06, d.length() + 0.3), PLANKS, Blocks.BOARD); b.here = was


## The first telephone: a house that's tipped, and everything in it's slid down to one side.
func _first() -> void:
	var was := b.here; b.here = in_a(); _house(b, true, Color(0.96, 0.95, 0.93)); _roof(b); _inside()
	for q in [["sofa", Vector3(2.55, 0.165, -0.9), -1.2, Vector3(0.55, 0.7, 0.78)], ["bookcase", Vector3(3.10, 0.165, 1.15), -1.72, Vector3(0.24, 1.85, 0.5)], ["dresser", Vector3(2.55, 0.165, -2.2), 0.12, Vector3(0.66, 0.99, 0.36)]]: b.put(q[0], q[1], q[2]); b.bar(q[1] - Vector3(q[3].x, 0, q[3].z), q[1] + q[3])
	b.put("dining_chair", Vector3(1.45, 0.36, 1.75), 0.6, Color.WHITE, Vector2(0.0, -1.45)); b.put("standard_lamp", Vector3(1.55, 0.30, -1.75), 0.4, Color.WHITE, Vector2(0.10, -1.20)); b.put("round_table", Vector3(-0.9, 0.165, -1.35), 0.2); b.bar(Vector3(-1.2, 0.165, -1.65), Vector3(-0.6, 0.8, -1.05)); b.put("old_phone", Vector3(-0.86, 0.80, -1.33), 0.5)
	b.put("old_tv", Vector3(-2.9, 0.165, 1.2), PI * 0.5 + 0.3); b.bar(Vector3(-3.3, 0.16, 0.8), Vector3(-2.6, 1.1, 1.6)); b.here = was
	_ajar(in_a(), 1.75)


func _ajar(t: Transform3D, turn: float, c := Color(0.96, 0.95, 0.93)) -> void:
	var g := part(func(q: Blocks): _door(q, Vector3(0.52, 0, 0), c)); g.transform = t * Transform3D(Basis(Vector3.UP, turn), Vector3(-0.52, 0, 2.66)); moves(g, Vector3(1.0, 2.1, 0.07), Vector3(0.52, 1.05, 0))


## The second: up on the pile. Nothing in it but clocks.
func _second() -> void:
	var was := b.here; b.here = in_b(); _house(b, true, Color(0.96, 0.95, 0.93), [[2.55, 4.45, 0.16, 2.45]]); _roof(b); _inside(false, true); var paper := Color(0.97, 0.90, 0.84)
	for q in [[-3.38, -0.95, 0.16, 2.9], [0.95, 3.38, 0.16, 2.9], [-0.95, 0.95, 2.45, 2.9]]: b.quad(Vector3(q[0], q[2], -2.57), Vector3(q[1], q[2], -2.57), Vector3(q[1], q[3], -2.57), Vector3(q[0], q[3], -2.57), paper)
	b.put("dining_chair", Vector3(-1.9, 0.165, -0.6), 0.9); b.bar(Vector3(-2.13, 0.16, -0.83), Vector3(-1.67, 0.63, -0.37)); b.put("old_phone", Vector3(-1.9, 0.625, -0.62), 0.9); b.here = was; _ajar(in_b(), 1.9)


## The third: upside down among the hedges, with its table set.
func _third() -> void:
	var was := b.here; b.here = in_c(); _house(b, true, Color(0.96, 0.95, 0.93)); _bottom(b); _inside(); b.put("rug", Vector3(0.0, 0.166, -0.5), 0.02)
	b.put("table", Vector3(0, 0.165, -0.6)); b.put("teapot", Vector3(0.02, 0.892, -0.72), 0.5); b.put("dresser", Vector3(-2.7, 0.165, -2.1)); b.put("vase", Vector3(-2.7, 0.986, -2.1)); b.put("old_phone", Vector3(0.42, 0.892, -0.40), 0.3)
	for s in [-1, 1]: b.put("dining_chair", Vector3(s * 1.15, 0.165, -0.6), -s * PI * 0.5 + 0.12); b.put("saucer", Vector3(s * 0.40, 0.891, -0.62)); b.put("teacup", Vector3(s * 0.40, 0.897, -0.62), s * 1.2)
	for q in [["bookcase", Vector3(3.19, 0.165, -1.05), -PI * 0.5], ["armchair", Vector3(-2.75, 0.165, 1.75), 2.5], ["standard_lamp", Vector3(-2.05, 0.165, 2.25), 0.6]]: b.put(q[0], q[1], q[2])
	for q in [[Vector3(3.19, 0, -1.05), Vector3(0.18, 1.85, 0.55)], [Vector3(-2.75, 0, 1.75), Vector3(0.4, 0.85, 0.4)], [Vector3(-2.7, 0, -2.1), Vector3(0.63, 1.0, 0.36)]]: b.bar(q[0] - Vector3(q[1].x, 0, q[1].z), q[0] + q[1])
	b.here = was
	# up to where the door starts, and down again inside
	for s in [1, -1]: var z: float = C.z + 2.64 + s * 0.42; b.span(Vector3(C.x - 0.55, 0, minf(z, z + s * 0.44)), Vector3(C.x + 0.55, 0.44, maxf(z, z + s * 0.44)), Color(0.72, 0.70, 0.68), Blocks.BRICK); b.span(Vector3(C.x - 0.50, 0, minf(z + s * 0.44, z + s * 0.88)), Vector3(C.x + 0.50, 0.22, maxf(z + s * 0.44, z + s * 0.88)), Color(0.72, 0.70, 0.68), Blocks.BRICK); b.ramp(Vector3(C.x, 0.0, z + s * 0.95), Vector3(C.x, 0.66, C.z + 2.64 + s * 0.10), 1.0)
	_ajar(in_c(), 1.9)


## The way out, at the bottom: the one with the yellow door.
func _way_down() -> void:
	var was := b.here; b.here = in_d(); _house(b, true, YELLOW); _roof(b); _inside(true); b.stairs(Vector3(0, -3.0, -2.6), Vector3(0, 0.16, 1.4), 2.0, Color(0.80, 0.74, 0.66), Blocks.BOARD, 0.18); var wall := Color(0.94, 0.90, 0.84)
	for s in [-1, 1]: b.span(Vector3(s * 1.0, -3.2, -8.6), Vector3(s * 1.2, 0.0, 1.4), wall, Blocks.TILE); b.span(Vector3(s * 1.0, 0.16, -2.6), Vector3(s * 1.06, 1.05, 1.0), Color(0.97, 0.96, 0.94), Blocks.PLAIN)
	b.span(Vector3(-1.0, -3.2, -8.6), Vector3(1.0, -3.0, -2.6), Color(0.84, 0.81, 0.76), Blocks.SLAB); b.span(Vector3(-1.0, -0.5, -8.6), Vector3(1.0, -0.3, -2.6), wall, Blocks.PLAIN, false); b.span(Vector3(-1.0, -0.3, -2.75), Vector3(1.0, 0.16, -2.6), wall, Blocks.PLAIN); b.span(Vector3(-1.0, -3.0, -8.7), Vector3(1.0, -0.5, -8.6), Color(0.05, 0.05, 0.05), Blocks.PLAIN); b.here = was
	_leaf = part(func(q: Blocks): _door(q, Vector3(0.52, 0, 0), YELLOW)); _leaf.transform = in_d() * Transform3D(Basis.IDENTITY, Vector3(-0.52, 0, 2.66)); moves(_leaf, Vector3(1.0, 2.1, 0.07), Vector3(0.52, 1.05, 0))
	var bar := StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.2, 2.2, 0.2); c.shape = sh; bar.add_child(c); bar.transform = in_d() * Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 2.64)); add_child(bar); _leaf.set_meta("bar", bar)
	_glow = glow(in_d() * Vector3(0, 1.3, 3.0), 2.4, Vector3(1.0, 0.72, 0.30), 0.10)


## Two that came apart at the edge: half a room, and nothing where the rest was. `side`: which half's left.
func _halves() -> void:
	for q in [[fr([123.4, -0.1, -36.6, -49, 0, 2]), 1], [fr([125.2, -0.15, -57.8, 210, 2, -2]), -1]]:
		var was := b.here; b.here = q[0]; var s: int = q[1]; var w := 3.5; var d := 2.7; var x0 := minf(s * 0.3, s * w); var x1 := maxf(s * 0.3, s * w); var paper := Color(0.97, 0.90, 0.84)
		b.span(Vector3(x0, 0, -d), Vector3(x1, 0.16, d), Color(0.80, 0.62, 0.44), Blocks.BOARD)
		for z in [-d + 0.06, d - 0.06]: b.wall(Vector3(x0, 0, z), Vector3(x1, 0, z), 0.16, 2.95, 0.12, PINK, Blocks.PLANK)
		b.wall(Vector3(s * (w - 0.06), 0, -d + 0.12), Vector3(s * (w - 0.06), 0, d - 0.12), 0.16, 2.95, 0.12, PINK, Blocks.PLANK)
		b.quad(Vector3(x0, 0.16, -2.57), Vector3(x1, 0.16, -2.57), Vector3(x1, 2.9, -2.57), Vector3(x0, 2.9, -2.57), paper); b.quad(Vector3(x1, 0.16, 2.57), Vector3(x0, 0.16, 2.57), Vector3(x0, 2.9, 2.57), Vector3(x1, 2.9, 2.57), paper)
		if s > 0: b.quad(Vector3(3.37, 0.16, -2.57), Vector3(3.37, 0.16, 2.57), Vector3(3.37, 2.9, 2.57), Vector3(3.37, 2.9, -2.57), paper)
		else: b.quad(Vector3(-3.37, 0.16, 2.57), Vector3(-3.37, 0.16, -2.57), Vector3(-3.37, 2.9, -2.57), Vector3(-3.37, 2.9, 2.57), paper)
		b.span(Vector3(x0, 2.9, -2.6), Vector3(x1, 2.96, 2.6), Color(0.93, 0.92, 0.90), Blocks.PLAIN)
		var lo := Vector3(s * 3.92, 2.64, 0); var hi := Vector3(s * 0.15, 5.44, 0); var z3 := Vector3(0, 0, 3.1); var u := Vector3(0, 0.13, 0); var long := lo.distance_to(hi)
		b.quad(lo + z3 * s + u, lo - z3 * s + u, hi - z3 * s + u, hi + z3 * s + u, Color(0.56, 0.54, 0.60), Blocks.SHINGLE, 1.0, 1.0, [Vector2(0, 0), Vector2(6.2, 0), Vector2(6.2, long), Vector2(0, long)]); b.quad(lo - z3 * s, lo + z3 * s, hi + z3 * s, hi - z3 * s, Color(0.50, 0.40, 0.32), Blocks.BOARD)
		for z in [1, -1]:
			var p := [Vector3(s * 0.3, 2.95, z * d), Vector3(s * w, 2.95, z * d), Vector3(s * 0.3, 5.30, z * d)]; if s * z < 0: p.reverse()
			b.tri(p[0], p[1], p[2], PINK, Blocks.PLANK); p.reverse(); b.tri(p[0], p[1], p[2], PINK.darkened(0.3), Blocks.PLANK)
		_hard([lo + z3 + u, lo - z3 + u, hi + z3 + u, hi - z3 + u, lo + z3, lo - z3, hi + z3, hi - z3])
		if s > 0: b.put("sofa", Vector3(2.7, 0.165, 0.2), -PI * 0.5); b.bar(Vector3(2.3, 0.16, -0.6), Vector3(3.2, 0.8, 1.0)); b.put("standard_lamp", Vector3(2.9, 0.165, -1.9), 1.0); b.put("picture1", Vector3(3.36, 1.75, 0.2), -PI * 0.5); b.put("rug", Vector3(1.4, 0.166, 0.2), 0.3)
		else: b.put("dresser", Vector3(-2.6, 0.165, -2.15)); b.bar(Vector3(-3.2, 0.16, -2.5), Vector3(-2.0, 0.99, -1.8)); b.put("table", Vector3(-1.5, 0.165, 0.7), 0.3); b.bar(Vector3(-2.2, 0.16, 0.2), Vector3(-0.8, 0.89, 1.2)); b.put("dining_chair", Vector3(-2.7, 0.165, 0.9), PI * 0.5); b.put("picture2", Vector3(-3.36, 1.75, -0.3), PI * 0.5); b.put("vase", Vector3(-2.6, 0.986, -2.15))
		b.here = was


# ---------------------------------------------------------------- the street lamps

func _head(i: int) -> Vector3:
	if i == FALLEN: return Vector3(116.9, -9.55, -47.6)
	var q: Array = LAMPS[i]; return Vector3(q[0], 0, q[1]) + Basis(Vector3.UP, q[2]) * HEAD


func _posts() -> void:
	for q in LAMPS: var p := Vector3(q[0], 0, q[1]); b.put("street_post", p, q[2]); b.bar(p - Vector3(0.10, 0, 0.10), p + Vector3(0.10, 5.2, 0.10)); var h: Vector3 = p + Basis(Vector3.UP, q[2]) * HEAD; b.box(h + Vector3(0, 0.055, 0), Vector3(0.20, 0.012, 0.42), Color(1.0, 0.78, 0.46), Blocks.LIT, q[2], false, "y")
	b.box(_head(FALLEN) + Vector3(0, 0.08, 0), Vector3(0.20, 0.012, 0.42), Color(1.0, 0.78, 0.46), Blocks.LIT, 0.9, false, "y")
	for i in LAMPS.size() + 1: _on.append(0.0); _want.append(0.0); var g := glow(_head(i), 9.0 if i < FALLEN else 5.0, SODIUM_, 0.0); g.set_meta("baked", true); _halos.append(g)


const SODIUM_ := Vector3(1.0, 0.62, 0.28)
const ON := [[0, 1, 2, 3, 4, 5, 6, 8, 11, 12, 13], [3, 4, 6, 7, 8, 9, 10, 12, 13], [6, 7, 9, 10, 13], [13]]


func _settle() -> void:
	for i in _want.size(): _want[i] = 1.0 if i in ON[stage] else 0.0; _on[i] = _want[i]
	_street(0.0)


## Which are nearest; how much each is on now.
func _street(delta: float) -> void:
	var p: Vector3 = main.walker.position; var near := []
	for i in _on.size():
		var to: float = _want[i]
		if stage == 3 and i < FALLEN and _out < 0.0: to = 1.0 if Vector2(p.x - _head(i).x, p.z - _head(i).z).length() < 13.0 else 0.0          # (it comes on over you, and goes off again behind)
		var off := to < 0.5; if to > 0.5 and i in [3, 8, 12, FALLEN] and hash(Vector2i(int(_t * 11.0), i)) % 41 < 4: to = 0.25          # (they're none of them well)
		if off and _on[i] > 0.9 and delta > 0.0 and stage == 3: main.sound.play("lamp_out", randf_range(-20.0, -16.0), randf_range(0.95, 1.25))
		_on[i] = move_toward(_on[i], to, delta * (14.0 if to < _on[i] else 5.0)); _halos[i].material_override.set_shader_parameter("strength", _on[i] * (0.30 if i < FALLEN else 0.22)); _halos[i].visible = _on[i] > 0.01; near.append([p.distance_squared_to(_head(i)), i])
	near.sort_custom(func(x, y): return x[0] < y[0]); var v := []; for k in 8: var h := _head(near[k][1]); v.append(Vector4(h.x, h.y, h.z, _on[near[k][1]] * (0.55 if near[k][1] == FALLEN else 1.0)))
	RenderingServer.global_shader_parameter_set("street_a", Projection(v[0], v[1], v[2], v[3])); RenderingServer.global_shader_parameter_set("street_b", Projection(v[4], v[5], v[6], v[7])); RenderingServer.global_shader_parameter_set("streets", 8.0)


func _exit_tree() -> void: RenderingServer.global_shader_parameter_set("streets", 0.0)


# ---------------------------------------------------------------- the hedges

const COLS_ := 15
const ROWS_ := 4
const KEEP := [Vector2i(3, 1), Vector2i(4, 1), Vector2i(3, 2), Vector2i(4, 2)]          # where the house is
const SHUT := [Vector2i(6, 1), Vector2i(7, 1), Vector2i(6, 2), Vector2i(7, 2), Vector2i(9, 1), Vector2i(10, 1), Vector2i(9, 2), Vector2i(10, 2)]          # and the two towers
const WAY_IN := 13
var paths := {}                         # which squares you can go between


static func square(c: Vector2i) -> Vector3: return Vector3(42.0 + 4.0 * c.x, 0, -59.0 - 4.0 * c.y)


func _maze() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 41; var open := {}; var been := {}; var todo := [Vector2i(WAY_IN, 0)]; been[todo[0]] = true
	for c in SHUT + KEEP: been[c] = true
	while not todo.is_empty():
		var c: Vector2i = todo[-1]; var to := []; for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var e: Vector2i = c + d; if e.x >= 0 and e.y >= 0 and e.x < COLS_ and e.y < ROWS_ and not been.has(e): to.append(e)
		if to.is_empty(): todo.pop_back(); continue
		var e: Vector2i = to[rng.randi() % to.size()]; been[e] = true; open[_between(c, e)] = true; todo.append(e)
	open[_between(Vector2i(3, 0), Vector2i(3, 1))] = true; open[_between(Vector2i(4, 0), Vector2i(4, 1))] = true; open[_between(Vector2i(0, 0), Vector2i(0, 1))] = true; open[_between(Vector2i(12, 3), Vector2i(13, 3))] = true; open[_between(Vector2i(2, 3), Vector2i(3, 3))] = true
	for q in [[KEEP[0], KEEP[1]], [KEEP[0], KEEP[2]], [KEEP[1], KEEP[3]], [KEEP[2], KEEP[3]]]: open[_between(q[0], q[1])] = true
	for k in [0, 4]: for q in [[k, k + 1], [k, k + 2], [k + 1, k + 3], [k + 2, k + 3]]: open[_between(SHUT[q[0]], SHUT[q[1]])] = true
	paths = open; var at := []; var put := func(p: Vector3, along: bool): at.append(Transform3D(Basis(Vector3.UP, PI * 0.5 if along else 0.0), p)); var h := Vector3(2.25, 0, 0.40) if along else Vector3(0.40, 0, 2.25); b.bar(p - h, p + h + Vector3(0, 2.7, 0))
	for x in COLS_ + 1: for z in ROWS_: if x == 0 or x == COLS_ or not open.has(_between(Vector2i(x - 1, z), Vector2i(x, z))): put.call(Vector3(40.0 + 4.0 * x, 0, -59.0 - 4.0 * z), false)
	for x in COLS_:
		for z in ROWS_ + 1:
			if (z == 0 and x == WAY_IN) or (z > 0 and z < ROWS_ and open.has(_between(Vector2i(x, z - 1), Vector2i(x, z)))): continue
			if z == ROWS_ and x == 3: continue                                                 # (this one's by itself: it isn't always there)
			put.call(Vector3(42.0 + 4.0 * x, 0, -57.0 - 4.0 * z), true)
	# along some of the lanes, grown up
	for q in [[17.85, -8.5], [17.85, -17.5], [22.15, -8.0], [22.15, -34.5], [22.15, -44.0], [37.85, -8.4], [37.85, -13.0], [42.15, -8.2], [42.15, -17.2], [37.85, -34.0], [42.15, -44.5], [57.85, -8.0], [62.15, -8.0], [62.15, -17.0], [57.85, -44.2], [17.85, -61.0], [22.15, -61.0], [17.85, -70.0], [37.85, -61.0], [37.85, -70.0], [102.15, -8.2], [97.85, -17.0], [102.15, -17.2]]: put.call(Vector3(q[0], 0, q[1]), false)
	for q in [[25.0, -21.0], [45.5, -21.0], [46.5, -5.4], [6.0, -5.6], [125.0, -21.0], [120.4, -5.6]]: put.call(Vector3(q[0], 0, q[1]), true)
	var hedge := Blocks.new(); hedge.cell = 0.0; hedge.box(Vector3(0, 1.35, 0), Vector3(0.84, 2.7, 4.5), Color(0.15, 0.19, 0.09), Blocks.LEAF, 0.0, false, "xXYzZ"); var m := hedge.mesh(); set_meta("hedge", m); Blocks.many(self, m, at, look, [], 36.0 if not Blocks.made.is_empty() else 0.0); var plain := Blocks.new(); plain.cell = 0.0; plain.solid = false; plain.box(Vector3(0, 1.33, 0), Vector3(0.78, 2.66, 4.44), Color(0.12, 0.155, 0.075), Blocks.LEAF, 0.0, false, "xXYzZ"); var pm := plain.mesh(); if not Blocks.made.is_empty(): Blocks.many(self, pm, at, look, [], 0.0, 36.0)
	_gap = Node3D.new(); add_child(_gap); _gap.position = Vector3(54.0, 0, -73.0); _gap.rotation.y = PI * 0.5; Blocks.many(_gap, m, [Transform3D.IDENTITY], look, [], 0.0); moves(_gap, Vector3(0.8, 2.7, 4.5), Vector3(0, 1.35, 0)); if stage == 3: _part_hedge()


static func _between(p: Vector2i, q: Vector2i) -> Array: return [mini(p.x, q.x), mini(p.y, q.y), maxi(p.x, q.x), maxi(p.y, q.y)]
func _part_hedge() -> void: _gap.visible = false; for n in _gap.get_children(): if n is AnimatableBody3D: n.collision_layer = 0


## From one square of it to another, square by square.
func route(from: Vector2i, to: Vector2i) -> Array:
	var was := {from: from}; var l := [from]
	while not l.is_empty():
		var c: Vector2i = l.pop_front(); if c == to: break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var e: Vector2i = c + d; if paths.has(_between(c, e)) and not was.has(e): was[e] = c; l.append(e)
	var out := []; var c := to
	while was.has(c):
		out.push_front(c)
		if c == from: break
		c = was[c]
	return out


func _others() -> void:
	var ts := [[], [], []]; for q in [[5.2, -7.6, 0], [24.0, -30.2, 1], [44.6, -31.5, 2], [57.0, -20.0, 0], [66.4, -18.6, 1], [84.0, -8.0, 2], [15.4, -58.4, 2], [33.4, -60.4, 0], [97.5, -8.4, 0], [104.5, -31.0, 1], [134.0, -57.0, 2], [4.6, -46.0, 1], [14.0, -83.6, 0], [58.0, -83.8, 1], [96.0, -84.0, 2], [121.0, -73.0, 0], [-6.0, -23.0, 2], [-4.0, -72.0, 1]]: var p := Vector3(q[0], 0, q[1]); ts[q[2]].append(Transform3D(Basis(Vector3.UP, q[0]).scaled(Vector3.ONE * (0.95 + 0.25 * sin(q[1]))), p)); b.bar(p - Vector3(0.2, 0, 0.2), p + Vector3(0.2, 2.5, 0.2))
	for k in 3:
		var t := Blocks.new(); t.cell = 0.0; t.post(Vector3(0, -0.1, 0), Vector3(0, 2.6, 0), 0.16, Color(0.30, 0.26, 0.22), Blocks.BARK, 9, 0.11); for i in 5: var a := i * 2.4 + k; t.post(Vector3(0, 1.7 + i * 0.2, 0), Vector3(cos(a) * 1.5, 3.6 + i * 0.35, sin(a) * 1.5), 0.05, Color(0.30, 0.26, 0.22), Blocks.BARK, 5, 0.015)
		Blocks.many(self, t.mesh(), ts[k], look)
	b.put("swing_frame", SWING, 0.16); for s in [-1, 1]: b.bar(SWING + Vector3(s * 1.38 - 0.1, 0, -0.9), SWING + Vector3(s * 1.38 + 0.1, 2.2, 0.9))
	for s in [-1, 1]: var g := part(func(p: Blocks): p.put("swing_seat")); g.transform = Transform3D(Basis(Vector3.UP, 0.16), SWING) * Transform3D(Basis.IDENTITY, Vector3(s * 0.62, 2.150, 0)); _swing.append(g)


# ---------------------------------------------------------------- the ones that turn, and who's in

func _turning() -> void:
	for q in WATCH: _one_of(Transform3D(Basis(Vector3.UP, PI if q[2] < 0 else 0.0) if q[0] < 140 else Basis(Vector3.UP, PI * 0.5), Vector3(q[0], q[1], q[2])), false)
	for p in TOWERS: _one_of(fr([p.x, 2.96, p.z, 90.0 if p.x > 70 else -40.0]), true)


func _one_of(t: Transform3D, hard: bool) -> void:
	var n := Node3D.new(); add_child(n); n.transform = t; var there := not Blocks.made.is_empty(); Blocks.many(n, get_meta("body"), [Transform3D.IDENTITY], look, [Color.WHITE], 30.0 if there else 0.0); if there: Blocks.many(n, get_meta("far"), [Transform3D.IDENTITY], look, [Color.WHITE], 0.0, 30.0)
	_homes.append({"t": t, "n": n, "yaw": t.basis.get_euler().y})


const PANES := [[-2.05, 1.55, 2.42, 0.0, 1.02, 1.26], [2.05, 1.55, 2.42, 0.0, 1.02, 1.26], [-1.6, 1.55, -2.42, PI, 1.02, 1.26], [1.6, 1.55, -2.42, PI, 1.02, 1.26], [3.22, 1.6, 0.9, PI * 0.5, 1.0, 1.2], [-3.22, 1.6, -0.9, -PI * 0.5, 1.0, 1.2], [0.0, 3.95, 2.62, 0.0, 0.86, 0.90]]


func _windows() -> void:
	_panes = MultiMesh.new(); _panes.transform_format = MultiMesh.TRANSFORM_3D; _panes.use_custom_data = true; _panes.mesh = QuadMesh.new(); _panes.instance_count = _homes.size() * PANES.size(); var rng := RandomNumberGenerator.new(); rng.seed = 8
	for i in _homes.size():
		_homes[i].w = i * PANES.size(); _homes[i].at = _homes[i].t.origin + _homes[i].t.basis.y * 2.0
		for k in PANES.size(): _state.append([0.0, 0.0, rng.randf(), 1.0 if rng.randf() < 0.12 else 0.0, 0.0, 0.0])
		_hang(i)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = _panes; mi.material_override = Kit.mat("lit_window"); mi.custom_aabb = AABB(Vector3(-60, -20, -140), Vector3(260, 60, 200)); add_child(mi); _look_out(true)


func _hang(i: int) -> void:
	var h: Dictionary = _homes[i]; var t: Transform3D = h.n.transform if h.has("n") else h.t
	for k in PANES.size(): var q: Array = PANES[k]; _panes.set_instance_transform(h.w + k, t * Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3(q[4], q[5], 1.0)), Vector3(q[0], q[1], q[2])))


## Which windows are lit now, and who's at them. Nobody is, once you're near.
func _look_out(now := false) -> void:
	var p: Vector3 = main.walker.position
	for i in _homes.size():
		var h: Dictionary = _homes[i]; var d := p.distance_to(h.at)
		for k in PANES.size():
			var s: Array = _state[h.w + k]; var few: float = [0.022, 0.07, 1.0, 0.0][stage]; var is_: bool = s[2] < few or (stage == 1 and h.has("n") and k == 6 and d < 30.0) or (stage == 2 and h.has("n")); if h.has("dark") and stage != 2: is_ = false
			s[4] = 1.0 if is_ and d > (10.5 if stage == 2 else 14.0) + s[2] * 3.0 else 0.0; s[5] = 1.0 if (stage == 2 and fposmod(s[2] * 17.0, 1.0) < 0.62) or (stage < 2 and s[2] < few * 0.8) else 0.0
			if now: s[0] = s[4]; s[1] = s[5]; _panes.set_instance_custom_data(h.w + k, Color(s[0], s[1], s[2], s[3]))


func _shine(delta: float) -> void:
	for j in _state.size(): var s: Array = _state[j]; if s[0] != s[4] or s[1] != s[5]: s[0] = move_toward(s[0], s[4], delta * (9.0 if s[4] < s[0] else 3.0)); s[1] = s[5] if s[0] < 0.05 else s[1]; _panes.set_instance_custom_data(j, Color(s[0], s[1], s[2], s[3]))


## One of them that you can't see, turned to where you are.
var _round_ := 0
func _watch() -> void:
	var w: Walker = main.walker; var cam := w.cam.global_transform; var with := _homes.filter(func(h): return h.has("n")); _round_ = (_round_ + 1) % with.size(); var i := _homes.find(with[_round_]); var h: Dictionary = _homes[i]; var o: Vector3 = h.at - cam.origin; var flat := Vector2(o.x, o.z).length()
	if stage == 0 and w.position.x < 24.0: return
	if flat < 6.0 or (o.normalized().dot(-cam.basis.z) > 0.35 and flat < 62.0): return          # (you'd see)
	var to := atan2(-o.x, -o.z) + 0.05 * sin(i * 3.0); if absf(angle_difference(h.yaw, to)) < 0.22: return
	h.yaw = to; h.n.rotation = Vector3(0, to, 0.012 * sin(i * 5.0)); _hang(i)
	if flat < 26.0 and not _seen_turn: _seen_turn = true; main.sound.play("thump", -15.0, 0.8); main.ui.say("nobody_turn", 5.0)


## There are a lot of these: they get the night sky that was worked out for one of them, and whichever street lamps are near.
func _night(n: Node = self, twins := {}, in_ := false) -> void:
	for c in n.get_children():
		var is_: bool = in_ or c is MultiMeshInstance3D
		if is_ and c is GeometryInstance3D and c.material_override is ShaderMaterial and Kit.knows(c.material_override.shader, "many"):
			var m: ShaderMaterial = c.material_override; if not twins.has(m): twins[m] = Kit.twin(m); twins[m].set_shader_parameter("many", 1.0); twins[m].set_shader_parameter("on2", Vector4.ZERO); twins[m].set_shader_parameter("on3", Vector4.ZERO); twins[m].set_shader_parameter("damp", 0.0); set_meta("twins", twins)
			c.material_override = twins[m]
		_night(c, twins, is_)


# ---------------------------------------------------------------- the telephones

func _things() -> void:
	_screen = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.44, 0.34); _screen.mesh = q; _screen.material_override = Kit.mat("snow"); add_child(_screen); _screen.transform = in_a() * Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.3), Vector3(-2.9, 0.165, 1.2)) * Transform3D(Basis.IDENTITY, Vector3(-0.075, 0.66, 0.229))
	for q2 in [[in_a(), Vector3(-0.86, 0.80, -1.33), 0.5], [in_b(), Vector3(-1.9, 0.625, -0.62), 0.9], [in_c(), Vector3(0.42, 0.892, -0.40), 0.3]]:
		var t: Transform3D = q2[0] * Transform3D(Basis(Vector3.UP, q2[2]), q2[1]); var g := part(func(p: Blocks): p.put("receiver")); g.transform = t * Transform3D(Basis.IDENTITY, Vector3(0, 0.148, -0.030)); _phones.append({"at": t.origin, "n": g, "t": g.transform})
	var cable := Cord.new(Color(0.05, 0.05, 0.055), 0.004, 0.01, 0.0011, Cord.CABLE); add_child(cable); var c: Transform3D = _phones[2].t; var hang := Vector3(c.origin.x + 0.05, 1.42, c.origin.z + 0.10); _phones[2].n.transform = Transform3D(Basis(Vector3.FORWARD, 1.35), hang); _phones[2].at = hang; cable.lay([[PackedVector3Array([c.origin + Vector3(0.1, 0, 0), hang + Vector3(-0.02, 0.35, 0.02), hang + Vector3(0.0, 0.11, 0)]), 0.0, 0.1]], 8)
	for i in 3: var me := i; spot(_phones[i].at, 2.4, "answer", func(): _answer(me), func(): return stage == me and _out < 0.0)
	spot(in_d() * Vector3(0.2, 1.3, 2.75), 2.6, "yellow", _knock, func(): return not finished and _t - _tried > 1.4)
	_string = Cord.new(RED, 0.012, 0.03, 0.0012); add_child(_string); _string.lit({"above": Vector3(0.9, 0.9, 0.9)}); _thread(); if stage == 3: _leaf_open(true); finish.call_deferred()


## From the third telephone to the yellow door: out through where the hedge was, along the road, over the edge and down.
func _thread() -> void:
	var h := in_d(); var way := [_phones[2].at, Vector3(55.9, 0.75, -64.2), Vector3(56.0, 0.70, -62.3), Vector3(56.1, 0.02, -61.1)]; for c in route(Vector2i(3, 0), Vector2i(3, 3)): way.append(square(c) + Vector3(0.5 * sin(c.x * 3.0 + c.y), 0.02, 0.5 * cos(c.y * 4.0 + c.x)))
	way += [Vector3(54.1, 0.02, -74.4), Vector3(60.0, 0.015, -77.0), Vector3(74.0, 0.015, -78.6), Vector3(90.0, 0.015, -77.2), Vector3(104.0, 0.015, -77.9), Vector3(111.6, 0.02, -72.0), Vector3(113.4, 0.05, -65.6), Vector3(117.6, -2.40, -59.4), Vector3(121.8, -4.70, -53.6), Vector3(122.4, -4.93, -50.4), Vector3(121.6, -5.60, -47.7), Vector3(117.4, -8.40, -43.9), Vector3(113.8, -10.86, -40.7), Vector3(112.2, -10.97, -43.5), Vector3(111.6, -10.97, -49.0), h * Vector3(0.62, 0.16, 3.6), h * Vector3(0.42, 1.10, 2.78)]
	if stage < 3: _string.visible = false
	_string.lay([[PackedVector3Array(way), 0.0, 0.25]], 8)


func _knock() -> void: _tried = _t; main.sound.play("locked", -8.0); main.ui.say("nobody_door")


func _ringing() -> void:
	_ring = _voice("phone_ring", 5.0, 3.0); _tick = _voice("clocks", 2.2, -2.0); _tick.position = in_b() * Vector3(0, 1.6, 0); _place_ring()


func _voice(n: String, size: float, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); add_child(p); p.stream = main.sound._file(n); p.unit_size = size; p.volume_db = db; p.max_db = 0.0; p.attenuation_filter_cutoff_hz = 20500.0; if p.stream: p.stream.loop = true
	return p


func _place_ring() -> void:
	if stage < 3: _ring.position = _phones[stage].at; _ring.play()
	else: _ring.stop()
	if stage < 2: _tick.play()
	else: _tick.stop()


func _answer(i: int) -> void:
	if stage != i or _out >= 0.0: return
	_ring.stop(); main.sound.play("receiver", -5.0); _out = 0.0; note("rung", i + 1); var g: Node3D = _phones[i].n; var w := create_tween()
	if i < 2: w.tween_property(g, "position", g.position + Vector3(0, 0.30, 0), 0.5).set_trans(Tween.TRANS_SINE)
	main.sound.hush(); main.ui.say("nobody_call_%d" % (i + 1), 1.6); main.ui.say("nobody_call_%db" % (i + 1), 6.4); main.ui.say("nobody_call_%dc" % (i + 1), 11.0)


## What happens while you've got it to your ear, and once it's gone dead.
func _after(delta: float) -> void:
	var was := _out; _out += delta; var at := func(t: float) -> bool: return was < t and _out >= t
	if at.call(1.5): main.sound.play("line", -11.0)
	if at.call(5.6): main.sound.play("pips", -9.0)
	if at.call(12.5):
		main.sound.play("receiver", -8.0, 0.92); if stage < 2: create_tween().tween_property(_phones[stage].n, "position", _phones[stage].t.origin, 0.4)
	if _out < 13.6: return
	if at.call(13.6):
		stage += 1; main.sound.arrive(tune, air); main.sound.play("lamp_out", -3.0, 0.7)
		if stage == 1: _lit_to[0] = 0.0
		elif stage == 2: _lit_to[1] = 0.0; _tick.stop()
		else: _string.visible = true; _part_hedge(); main.sound.play("groan", -9.0); finish()
	# the lamps, one after another; the last of them is the one you're nearest
	var go: Array = ON[stage - 1].filter(func(k): return not k in ON[stage] and _want[k] > 0.5); go.sort_custom(func(x, y): return _head(x).distance_squared_to(main.walker.position) > _head(y).distance_squared_to(main.walker.position))
	if not go.is_empty() and int(was / 0.8) != int(_out / 0.8): _want[go[0]] = 0.0; main.sound.play("lamp_out", -7.0, randf_range(0.85, 1.1))
	if go.is_empty() and _out > 17.0:
		for k in ON[stage]: _want[k] = 1.0
		_out = -1.0; _look_out(); _place_ring(); main.ui.say(["", "nobody_1b", "nobody_2", "nobody_3"][stage], 2.0)
		if stage == 2: main.sound.play("windows", -5.0)
		if stage == 3: _leaf_open()


func _leaf_open(now := false) -> void:
	_leaf.get_meta("bar").collision_layer = 0; _lit_to[3] = 1.0; if now: _leaf.rotate_object_local(Vector3.UP, 1.9); return
	var from := _leaf.basis; create_tween().tween_method(func(v: float): _leaf.basis = from * Basis(Vector3.UP, v), 0.0, 1.9, 3.0).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- every moment

var _lit_to := [1.0, 1.0, 1.0, 0.30, 1.0]
func _indoors(delta: float) -> void:
	for i in 5:
		var to: float = _lit_to[i]; if to > 0.4 and i != 1 and hash(Vector2i(int(_t * 10.0), i * 7)) % 53 < 3: to *= 0.4
		if i == 4: to = _lit_to[0] * (0.35 + 0.5 * absf(sin(_t * 9.0) * sin(_t * 5.3)) + 0.15 * float(hash(int(_t * 14.0)) % 2))
		_lit[i] = move_toward(_lit[i], to, delta * 8.0)
	Real.tell(look, "on2", Vector4(_lit[0], _lit[1], _lit[2], 0.0)); Real.tell(look, "on3", Vector4(_lit[3], _lit[4], 1.0, 0.0)); if clean != look: Real.tell(clean, "on2", Vector4(_lit[0], _lit[1], _lit[2], 0.0)); Real.tell(clean, "on3", Vector4(_lit[3], _lit[4], 1.0, 0.0))
	_screen.material_override.set_shader_parameter("on", _lit_to[0]); _glow.material_override.set_shader_parameter("strength", 0.10 + 0.22 * (_lit[3] - 0.3))


func tick(delta: float) -> void:
	_t += delta; var w: Walker = main.walker; var p := w.position; var dt := minf(delta, 0.05)
	if _out >= 0.0: _after(delta)
	_street(dt); _indoors(dt); _shine(dt); if int(_t * 5.0) != int((_t - delta) * 5.0): _look_out()
	if int(_t * 8.0) != int((_t - delta) * 8.0): _watch()
	# the one that's ringing shakes
	if stage < 3 and _out < 0.0 and _ring.playing: var u := fposmod(_ring.get_playback_position(), 4.0); var g: Node3D = _phones[stage].n; g.position = _phones[stage].t.origin + Vector3(0, 0.0016 * sin(_t * 140.0), 0) if u < 2.0 and stage < 2 else g.position
	# one of the swings is going. It stops when you come to see
	var near := p.distance_to(SWING); _sway = move_toward(_sway, 1.0 if near > 8.0 else 0.0, dt * (0.25 if near > 8.0 else 3.0)); _swing[0].basis = Basis(Vector3.UP, 0.16) * Basis(Vector3.RIGHT, sin(_t * 2.35) * 0.55 * _sway); _swing[1].basis = Basis(Vector3.UP, 0.16) * Basis(Vector3.RIGHT, sin(_t * 1.1) * 0.02)
	if _sway > 0.5 and near < 40.0 and int((_t * 2.35 + 1.0) / PI) != int(((_t - delta) * 2.35 + 1.0) / PI): if randf() < 0.72: main.sound.play("creak", clampf(-16.0 - near * 0.45, -40.0, -8.0) - randf() * 5.0, (1.0 if fposmod(_t * 2.35 / TAU, 1.0) < 0.5 else 0.93) * randf_range(0.93, 1.07))
	_follow(delta); under = "stone" if field.bare_at(p) else "grass"; if p.y > 0.12 or p.y < -5.6: under = "grass" if p.y < -10.9 else ("stone" if p.y < -0.5 else "wood")
	if finished and (in_d().affine_inverse() * p).y < -2.4: _go()


var _sway := 1.0
var _gone := false
func _go() -> void: if not _gone and not main.busy: _gone = true; main.sound.play("phone_ring", -13.0); main.home()
func leave() -> void: _go()


## When you stop, sometimes, it's a step or two before the other one does.
func _follow(delta: float) -> void:
	var v: float = Vector2(main.walker.velocity.x, main.walker.velocity.z).length()
	if v > 0.8: _steps += delta; _still = 0.0; return
	var was := _still; _still += delta; if was > 0.0 or _steps < 9.0: return
	_steps = 0.0; if randf() < 0.45 and _out < 0.0: for i in 2 + randi() % 2: await get_tree().create_timer(0.42 + 0.05 * i).timeout; if is_inside_tree(): main.sound.play("step_stone%d" % (1 + randi() % 4), -19.0 - i * 2.0, 0.86)


func breathed(n: int) -> void: if n == 2: main.ui.say("nobody_sit")
func allowed(p: Vector3) -> bool: return not field.bare_at(p)


func goal() -> Array: return ["g_nobody", stage, 3] if stage < 3 else ["g_nobody_out"]


func next() -> Array:
	if _out >= 0.0: return []
	if stage == 3: return ["n_thread", in_d() * Vector3(0, 1.3, 2.9)] if not finished or main.walker.position.y > -7.0 else ["n_thread", null]
	return [["n_ring", "n_heap", "n_hedge"][stage], _phones[stage].at]
