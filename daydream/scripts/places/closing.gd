extends Plain
## 16, AFTER CLOSING: the shopping district, from the bottom up. It's shut, and there's still music on, too slow. Three loudspeakers and what they're playing.
## Whatever the music's in keeps going: switch one off and what it kept going stops. All the dummies face whichever's nearest to the way on; they're listening.
## (They're the people from the first station.)

const W := 12.0                         # the old part: the same as it was (scripts/places/mall.gd)
const HOLE := Vector2(6.0, 15.0)
const L := 26.0
const F := [0.0, 5.0, 10.0]
const ROOF := 15.0
const PARK := -5.0
const HALT := Vector3(-21.0, PARK, 6.0)
const TURN := Vector3(38.0, 0.0, 6.0)   # the ramp the cars came down: the middle of it
const IN := 2.9
const OUT := 8.0
const WW := 18.0                        # the well: half as wide as it is, and where it ends
const WN := -70.0
const TOP := 26.0
const ISLE := Vector3(0.0, 10.0, -50.0)
const SHOP := 12.5                      # the floor of the department store
const DEEP := -104.0
const UP := 18.0                        # the floor of the room with the window, and the roof
const LOOPS := [-78.0, -84.0, -90.0, -96.0]          # the coats
const CREAM := Color(0.78, 0.74, 0.69)
const PINK := Color(0.72, 0.56, 0.54)
const SAGE := Color(0.48, 0.55, 0.50)
const CON := Color(0.47, 0.46, 0.46)
const STONE := Color(0.62, 0.58, 0.54)
const AT := [Vector3(-17.12, 1.55, -13.4), Vector3(-1.02, 11.55, -50.0), Vector3(0.0, SHOP + 1.55, DEEP + 0.14), Vector3(1.2, UP + 0.98, WN - 1.05)]          # where each is switched off
const FACES := [PI * 0.5, -PI * 0.5, 0.0, PI]
const HEARD := [Vector3(-16.8, 2.9, -13.4), Vector3(-1.4, 13.2, -50.0), Vector3(0.0, SHOP + 3.0, DEEP + 0.4), Vector3(1.2, UP + 1.0, WN - 1.2)]
const DYES := [Vector3(1.0, 0.78, 0.46), Vector3(1.0, 0.72, 0.40), Vector3(0.78, 0.95, 1.0), Vector3(1.0, 0.68, 0.34), Vector3(1.0, 0.48, 0.09), Vector3(1.0, 0.78, 0.42)]          # the lamps: at each loudspeaker, on the desk, the car's, at the way out
const BULBS := [[Vector3(-16.5, 2.72, -11.0), 0, 0.7], [Vector3(-13.6, 2.72, -13.4), 0, 0.6], [Vector3(0.858, 13.5, -49.413), 1, 1.1], [Vector3(-0.587, 13.5, -49.142), 1, 1.1], [Vector3(-0.858, 13.5, -50.587), 1, 1.1], [Vector3(0.587, 13.5, -50.858), 1, 1.1], [Vector3(0.0, SHOP + 3.80, -102.4), 2, 1.6], [Vector3(-8.0, SHOP + 3.80, -90.0), 2, 1.4], [Vector3(8.0, SHOP + 3.80, -84.0), 2, 1.4], [Vector3(0.0, SHOP + 3.80, -72.4), 2, 1.4], [Vector3(0.74, UP + 1.34, -71.04), 3, 0.7]]
const GREEN_ := Vector3(0.30, 1.0, 0.52)
const SIGNS := [[Vector3(-9.0, PARK + 3.3, 6.0), PI * 0.5], [Vector3(12.2, PARK + 3.3, 6.0), -PI * 0.5], [Vector3(29.6, PARK + 3.3, 6.0), -PI * 0.5], [Vector3(26.0, 2.75, 6.0), PI * 0.5], [Vector3(-9.0, 9.35, -25.9), 0.0], [Vector3(-13.6, 2.95, 12.0), PI * 0.5], [Vector3(14.0, 10.6, -28.1), PI], [Vector3(-16.8, SHOP + 2.55, -98.0), PI * 0.5], [Vector3(-19.0, UP + 2.7, -80.0), 0.0], [Vector3(0.0, 3.8, -26.1), 0.0]]          # the green ones: where, and which way they face
var stage := 0                          # how many are off
var done_ := false
var _levers: Array = []
var _steps: Array = []                  # the escalators that go
var _shut := {}
var _voices: Array = []
var _them: Dummies
var _late: Array = []                   # those that weren't there before
var _coats: Array = []
var _run := 0.0
var _pace := 1.0
var _on := [1.0, 1.0, 1.0, 1.0, 0.0, 0.0]          # each loudspeaker's lamps, the car's, the way out's
var _after := -1.0
var _black := 0.0
var _fire: Node3D
var _way: Node3D
var _disc: Node3D
var _arm: Node3D
var _groups := {}
var _t := 0.0
var _said := {}
var _nodes: Array = []
var _halos: Array = []                  # [glow, whose lamp it is]
var _sign: Label3D
var _blind: Node3D                      # what's in the holes in the wall when the hall isn't drawn: the dark
var _seen := {}                         # which parts are drawn
var _was_in := ""


func build() -> void:
	tune = "closing"; air = "closing"; under = "stone"; bed = 3; lowest = -12.0; lamp = 1.0; stage = clampi(int(noted("rung", 0)), 0, 4)
	film = {"key": 0.34, "bloom": 0.60, "vignette": 0.50, "film": 0.35, "sat": 0.98, "low": Vector3(0.92, 1.0, 1.0), "high": Vector3(1.0, 1.0, 0.97), "exposure": 1.60}
	haze = Vector4(0.046, 0.060, 0.064, 0.020); vapour = {"body": Vector4(0.0085, 0.5, 2.6, 0.85), "floor": 0.0035, "own": Vector3(0.003, 0.004, 0.0045), "drift": Vector3(0.10, 0.0, 0.05)}; motes = {"box": 8.0, "amount": 0.7, "colour": Vector3(0.80, 0.86, 0.84)}
	sky({"top": Vector3(0.030, 0.038, 0.056), "middle": Vector3(0.056, 0.070, 0.092), "low": Vector3(haze.x, haze.y, haze.z), "sun": Vector3(0.3, 0.8, 0.3), "glow": 0.0, "wisp": Kit.grain(), "wisps": 0.10, "disc": 0.0, "hills": 0.0, "storm": 1.0})
	around = [Vector3(0.0, 1.7, 0.0), Vector3(-W, 0, -L), Vector3(W, ROOF, L)]
	var c := around_(3.5, 5.9, 0.0); light({"dyed": 1.0, "dyes": PackedVector3Array(DYES), "lots_on": 1.0, "lots": [Vector4(-17.3, -15.0, -12.2, -9.1), Vector4(-5.0, -55.0, 5.0, -45.0), Vector4(-16.0, -104.0, 17.0, -70.4), Vector4(-5.2, -76.0, 5.2, -70.3), Vector4(c.x - 2.8, c.z - 2.8, c.x + 2.8, c.z + 2.8), Vector4(17.3, -101.6, 20.7, -95.9)], "age": 0.75, "vary": 0.5, "to_key": Vector3(0.1, 1.0, 0.2), "key": Vector3(0.04, 0.05, 0.06), "above": Vector3(0.13, 0.15, 0.16), "below": Vector3(0.06, 0.07, 0.07)}); garden.light = Color(0.80, 0.86, 0.84)
	litter = {"stones": Vector3(0.80, 0.8, 0), "chips": 0.65, "chip": Vector3(0.78, 0.74, 0.68), "flats": Vector3(0.55, 0.5, 0), "papers": 0.62, "twigs": Vector3(0.05, 0.05, 0), "leaf_a": Vector3(0.30, 0.23, 0.15), "leaf_b": Vector3(0.48, 0.36, 0.20)}; bounds = Rect2(-31.0, -104.4, 78.0, 130.8); start = [HALT + Vector3(1.0, 0.32, 0.1), Vector3(-15.2, 0.05, -12.0), ISLE + Vector3(-2.6, 0.05, 0.0), Vector3(0.0, SHOP + 0.05, -101.6), Vector3(-0.6, UP + 0.05, -73.0)][stage]; start_yaw = [-PI * 0.5, PI * 0.5, -PI * 0.5, 0.0, PI][stage]
	_park(); _ramp(); _passage(); _old(); _behind(); _well(); _climbs(); _store(); _upstairs(); _roof(); halt(HALT, "closing_sign", 31.4, 24.4); _nodes = b.done(self, look)
	_moving(); _switches(); _people(); _hang(); _lamps(); _sounds(); words(); _settle()
	main.ui.say(["closing_0", "closing_back", "closing_back", "closing_back", "closing_back"][stage], 4.0); if stage == 0: main.ui.say("closing_1", 6.0)


# ---------------------------------------------------------------- the car park, and the way up from it

func _park() -> void:
	var c := CON; var x0 := -30.0; var x1 := 30.0; var z0 := -20.0; var z1 := 26.0; var y1 := -0.6
	b.span(Vector3(x0, PARK - 0.3, z0), Vector3(x1, PARK, z1), Color(0.34, 0.34, 0.35), Blocks.ROAD, true, "Y"); b.span(Vector3(x0, y1, z0), Vector3(x1, y1 + 0.2, z1), c, Blocks.CONCRETE, false, "y")
	b.wall(Vector3(x0, 0, z0), Vector3(x1, 0, z0), PARK, y1, 0.3, c, Blocks.CONCRETE, [[0.9, 4.3, PARK, PARK + 3.6]]); b.wall(Vector3(x0, 0, z1), Vector3(x1, 0, z1), PARK, y1, 0.3, c, Blocks.CONCRETE, [[0.9, 4.3, PARK, PARK + 3.6]])          # (the train's holes)
	b.wall(Vector3(x0, 0, z1), Vector3(x0, 0, z0), PARK, y1, 0.3, c, Blocks.CONCRETE); b.wall(Vector3(x1, 0, z0), Vector3(x1, 0, z1), PARK, y1, 0.3, c, Blocks.CONCRETE, [[23.6, 28.4, PARK, PARK + 3.0]])
	for z in [z0 - 5.0, z1 + 5.0]: b.span(Vector3(x0 + 0.9, PARK, minf(z, z - 0.1)), Vector3(x0 + 4.3, PARK + 3.6, z), Color(0.012, 0.012, 0.014), Blocks.PLAIN, false)
	for s in [[z0 - 5.0, z0], [z1, z1 + 5.0]]: b.bar(Vector3(x0, PARK, s[0] + (3.6 if s[0] < 0.0 else 0.9)), Vector3(x0 + 5.0, PARK + 4, s[1] - (0.9 if s[0] < 0.0 else 3.6))); for x in [x0 + 0.8, x0 + 4.4]: b.span(Vector3(x - 0.1, PARK, s[0]), Vector3(x + 0.1, PARK + 3.7, s[1]), c.darkened(0.3), Blocks.CONCRETE)
	for s in [[z0 - 5.0, z0], [z1, z1 + 5.0]]: b.span(Vector3(x0 + 0.7, PARK + 3.6, s[0]), Vector3(x0 + 4.5, PARK + 3.8, s[1]), c.darkened(0.3), Blocks.CONCRETE, false); b.span(Vector3(x0 + 0.7, PARK - 0.3, s[0]), Vector3(x0 + 4.5, PARK, s[1]), c.darkened(0.4), Blocks.GRAVEL, false, "Y")
	for x in [-14.0, -6.0, 2.0, 10.0, 18.0, 26.0]:
		b.span(Vector3(x - 0.25, -1.0, z0), Vector3(x + 0.25, y1, z1), c.darkened(0.06), Blocks.CONCRETE, false)
		for z in [-14.0, -5.0, 2.4, 9.6, 18.0]: b.box(Vector3(x, PARK + 2.2, z), Vector3(0.6, 4.4, 0.6), c, Blocks.CONCRETE); b.put("guard", Vector3(x, PARK, z))
	# where the cars were left
	for q in [[-8.0, -10.2, 0.0, 0], [-2.4, -9.4, 0.12, 1], [4.4, -10.0, -0.06, 2], [13.6, -9.6, 0.5, 0], [21.8, -10.6, 0.02, 1], [-10.2, 14.2, PI, 1], [-1.6, 13.6, PI - 0.1, 0], [6.4, 14.6, PI + 0.3, 2], [14.2, 14.0, PI, 0], [22.4, 13.4, PI + 0.05, 1]]: _car(Vector3(q[0], PARK, q[1]), q[2], q[3])


## how: 0 as it was left, 1 under a sheet, 2 with a door open.
func _car(p: Vector3, turn: float, how: int, tilt := Vector2.ZERO) -> void:
	var was := b.here; b.here = Transform3D(Basis(Vector3.UP, turn), p); b.put("car_sheet" if how == 1 else "car", Vector3.ZERO, 0.0, Color(0.52, 0.50, 0.50), tilt); b.bar(Vector3(-0.92, 0, -2.0), Vector3(0.92, 1.35, 2.0)); b.here = was


static func around_(f: float, r: float, y: float) -> Vector3: return Vector3(TURN.x - cos(f) * r, y, TURN.z + sin(f) * r)

func _ramp() -> void:
	var a0 := 0.36; var a1 := TAU - 0.36; var n := 40; var faces := PackedVector3Array(); var road := Color(0.36, 0.36, 0.37)
	for i in n:
		var a := lerpf(a0, a1, i / float(n)); var c := lerpf(a0, a1, (i + 1) / float(n)); var ya := lerpf(PARK, 0.0, i / float(n)); var yc := lerpf(PARK, 0.0, (i + 1) / float(n)); var q := [around_(a, IN, ya), around_(a, OUT, ya), around_(c, OUT, yc), around_(c, IN, yc)]
		b.quad(q[0], q[1], q[2], q[3], road, Blocks.ROAD, 1.0, 1.0, [Vector2(a * 5.5, IN), Vector2(a * 5.5, OUT), Vector2(c * 5.5, OUT), Vector2(c * 5.5, IN)]); faces.append_array([q[0], q[2], q[1], q[0], q[3], q[2]])
		if ya > PARK + 2.0: var d := Vector3(0, -0.3, 0); b.quad(q[1] + d, q[0] + d, q[3] + d, q[2] + d, CON, Blocks.CONCRETE)
	for i in 2:          # where it starts, and where it gets to
		var y: float = [PARK, 0.0][i]; var q := [around_(-a0, IN, y), around_(-a0, OUT, y), around_(a0, OUT, y), around_(a0, IN, y)]; b.quad(q[0], q[1], q[2], q[3], road, Blocks.ROAD); b.quad(around_(-a0, OUT, y), Vector3(29.6, y, q[1].z), Vector3(29.6, y, q[2].z), q[2], road, Blocks.ROAD)
		faces.append_array([q[0], q[2], q[1], q[0], q[3], q[2]]); faces.append_array([q[1], q[2], Vector3(29.6, y, q[2].z), q[1], Vector3(29.6, y, q[2].z), Vector3(29.6, y, q[1].z)])
		if i == 1: for k in [[q[1], q[0], q[3], q[2]], [Vector3(29.6, y, q[1].z), q[1], q[2], Vector3(29.6, y, q[2].z)]]: var d := Vector3(0, -0.3, 0); b.quad(k[0] + d, k[1] + d, k[2] + d, k[3] + d, CON, Blocks.CONCRETE)
	var s := ConcavePolygonShape3D.new(); s.set_faces(faces); s.backface_collision = true; b._shapes.append([s, Transform3D.IDENTITY])
	b.post(Vector3(TURN.x, PARK, TURN.z), Vector3(TURN.x, 4.0, TURN.z), IN, CON, Blocks.CONCRETE, 28, -1.0, true, false)
	for i in 28:                         # the wall round the outside of it, with a gap at the bottom and one at the top
		var a := TAU * i / 28.0; var c := TAU * (i + 1) / 28.0; var gate := absf(angle_difference((a + c) * 0.5, 0.0)) < 0.30; var p := around_(a, OUT + 0.02, 0); var q := around_(c, OUT + 0.02, 0); var bits := [[PARK, 4.0]] if not gate else [[PARK + 3.0, 0.0 - 0.3], [3.0, 4.0]]
		for h in bits: b.wall(p, q, h[0], h[1], 0.24, CON, Blocks.CONCRETE)
		b.tri(Vector3(TURN.x, 4.0, TURN.z), around_(c, OUT + 0.1, 4.0), around_(a, OUT + 0.1, 4.0), CON, Blocks.CONCRETE)
	b.wall(around_(-a0, IN, 0), around_(-a0, OUT + 0.1, 0), PARK, -0.25, 0.24, CON, Blocks.CONCRETE); b.wall(around_(a0, IN, 0), around_(a0, OUT + 0.1, 0), -0.3, 4.0, 0.24, CON, Blocks.CONCRETE)          # (under the end of it; over the start)
	for z in [3.4, 8.6]: b.span(Vector3(28.6, PARK, z - 0.12), Vector3(30.7, 3.2, z + 0.12), CON, Blocks.CONCRETE)
	var f := 3.5; var at_ := around_(f, 5.9, lerpf(PARK, 0.0, (f - a0) / (a1 - a0))); _car(at_, -f + 0.55, 0, Vector2(0.06, -0.15))          # one that didn't get out


## From the top of it into the old part, behind the shops.
func _passage() -> void:
	b.span(Vector3(W, -0.3, 4.4), Vector3(29.8, 0, 7.6), STONE.darkened(0.2), Blocks.CONCRETE, true, "Y"); b.span(Vector3(W, 3.0, 4.4), Vector3(30.2, 3.2, 7.6), CON, Blocks.CONCRETE, false, "y")
	for z in [4.3, 7.7]: b.span(Vector3(W, 0, z - 0.1), Vector3(30.4, 3.2, z + 0.1), CREAM.darkened(0.12), Blocks.PLAIN)
	b.wall(Vector3(29.9, 0, 3.4), Vector3(29.9, 0, 8.6), 0.0, 3.2, 0.2, CON, Blocks.CONCRETE, [[1.0, 4.2, 0.0, 2.6]])
	b.put("street_doors", Vector3(W + 0.6, 0, 6.0), -PI * 0.5, Color(0.7, 0.7, 0.7)); b.put("trolley", Vector3(20.4, 0, 5.1), 0.9); b.put("trolley", Vector3(21.3, 0.32, 5.4), 2.2, Color.WHITE, Vector2(0, 1.45)); b.put("carton_a", Vector3(25.6, 0, 7.1), 0.4); b.put("carton_b", Vector3(25.7, 0.34, 7.1), 0.9)


# ---------------------------------------------------------------- the old part: three floors, as they were left

func _slab(x0: float, x1: float, z0: float, z1: float, y: float, c := STONE) -> void: b.span(Vector3(x0, y - 0.4, z0), Vector3(x1, y, z1), c, Blocks.SLAB)


## A glass edge, some of it broken. Nobody falls off anything here either.
func _rail(a: Vector3, e: Vector3) -> void:
	var d := (e - a).normalized(); var side := Vector3(-d.z, 0, d.x).normalized(); var long := a.distance_to(e); var turn := atan2(-d.z, d.x); var was := b.here; b.here = b.here * Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3(0, 0, 1), asin(clampf(d.y, -1, 1))), a)
	b.box(Vector3(long * 0.5, 0.54, 0), Vector3(long, 0.96, 0.03), Color(0.60, 0.68, 0.68), Blocks.GLASS, 0.0, false); b.box(Vector3(long * 0.5, 1.06, 0), Vector3(long, 0.08, 0.08), Color(0.46, 0.38, 0.30), Blocks.BOARD, 0.0, false); b.bar(Vector3(0, -0.1, -0.05), Vector3(long, 2.6, 0.05)); b.here = was


## A shop front, 6 m of it. how: 0 shut, 1 half shut, 2 open (its room's there), 3 with one that goes up (_roller).
func _unit(y: float, s: float, z: float, how: int, sign_: int, c: Color) -> void:
	var was := b.here; b.here = Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * W, y, z)); var metal := Color(0.56, 0.55, 0.55)
	for x in [-2.85, 2.85]: b.box(Vector3(x, 2.3, 0.0), Vector3(0.30, 4.6, 0.36), CREAM, Blocks.PLAIN, 0.0, false)
	b.span(Vector3(-2.7, 3.2, -0.12), Vector3(2.7, 4.6, 0.0), c, Blocks.PLAIN, false); b.box(Vector3(0, 3.88, 0.05), Vector3(4.4, 0.86, 0.10), Color(0.80, 0.77, 0.72), Blocks.PLAIN, 0.0, false)
	var low: float = [0.0, 0.70 + 0.5 * absf(sin(z * 3.0 + y)), 2.75, 2.75][how]; b.span(Vector3(-2.7, low, -0.06), Vector3(2.7, 3.2, -0.01), metal, Blocks.PLANK, false)
	if how < 2: b.bar(Vector3(-3.0, 0, -0.3), Vector3(3.0, 4.6, 0.0))
	if how == 1 or how == 2:
		var warm := Color(0.52, 0.47, 0.44); b.span(Vector3(-2.9, -0.3, -5.2), Vector3(2.9, 0.0, 0.0), Color(0.42, 0.34, 0.28), Blocks.BOARD, true, "Y")
		if not (y == 0.0 and s < 0.0): b.span(Vector3(-2.9, 0, -5.4), Vector3(2.9, 3.6, -5.2), warm, Blocks.PLAIN)
		for x in [-1, 1]: b.span(Vector3(x * 2.9 - 0.1, 0, -5.2), Vector3(x * 2.9 + 0.1, 3.6, -0.1), warm, Blocks.PLAIN)
		b.span(Vector3(-2.9, 3.5, -5.2), Vector3(2.9, 3.6, -0.1), warm, Blocks.PLAIN, false, "y")
	b.here = was; var out := Vector3(-s, 0, 0); label(Vector3(s * W, y + 3.88, z) + out * 0.115, -s * PI * 0.5, "", 0.50, Color(0.17, 0.12, 0.14), 4.0, "c_%d" % sign_)


const KNOWN := {Vector3i(0, -1, 4): [2, 1], Vector3i(0, -1, 0): [3, 2], Vector3i(0, 1, 0): [1, 3], Vector3i(1, 1, 1): [2, 4], Vector3i(1, -1, 3): [1, 5], Vector3i(0, 1, 4): [0, 6], Vector3i(1, 1, 3): [1, 7]}

func _old() -> void:
	b.span(Vector3(-W, -0.4, -L), Vector3(W, 0, L), STONE, Blocks.SLAB); var x := HOLE.x; var z := HOLE.y
	for f in [1, 2]:
		var y: float = F[f]; _slab(-W, -x, -L, L, y); _slab(-x, x, z, L, y); _slab(-x, x, -L, -z, y); _slab(x, W, -L, L, y); _rail(Vector3(x, y, -z), Vector3(x, y, z)); if f == 1: _rail(Vector3(-x, y, z), Vector3(x, y, z))
		if f == 2: _rail(Vector3(-x, y, z), Vector3(-5.6, y, z)); _rail(Vector3(-3.2, y, z), Vector3(x, y, z)); b.span(Vector3(-5.6, y, z + 0.1), Vector3(-3.2, y + 2.7, z + 0.16), Color(0.56, 0.55, 0.55), Blocks.PLANK)
		if f == 2: _rail(Vector3(-x, y, -z), Vector3(-x, y, z)); _rail(Vector3(-x, y, -z), Vector3(x, y, -z))
		else: _rail(Vector3(-x, y, -z), Vector3(-x, y, 0)); _rail(Vector3(-x, y, 6.4), Vector3(-x, y, z)); _rail(Vector3(-x, y, -z), Vector3(3.2, y, -z)); _rail(Vector3(5.6, y, -z), Vector3(x, y, -z)); _slab(-x, -2.8, 0.0, 6.4, y); _rail(Vector3(-2.8, y, 0), Vector3(-2.8, y, 6.4)); _rail(Vector3(-x, y, 0), Vector3(-2.8, y, 0)); _rail(Vector3(-3.2, y, 6.4), Vector3(-2.8, y, 6.4)); _rail(Vector3(-x, y, 6.4), Vector3(-5.6, y, 6.4))
	var tones := [PINK, SAGE, Color(0.64, 0.57, 0.44), Color(0.50, 0.53, 0.60), Color(0.64, 0.51, 0.45)]; var i := 0
	for f in 3: for s in [-1, 1]: for u in 5:
		if f == 0 and (s < 0 and u == 2 or s > 0 and u == 3): continue          # (the lift; the way in from the cars)
		var k: Array = KNOWN.get(Vector3i(f, s, u), [1 if (f * 5 + u * 3 + s) % 4 == 1 and f < 2 else 0, 1 + (i * 5 + 3) % 9]); _unit(F[f], s, -12.0 + u * 6.0, k[0], k[1], tones[(i * 2 + f) % 5]); i += 1
	b.span(Vector3(-W - 0.3, 0, -3.0), Vector3(-W, 4.6, 3.0), CREAM, Blocks.PLAIN); b.put("doorway", Vector3(-W, 0, 0), PI * 0.5, Color(0.6, 0.6, 0.6)); b.put("lift_dial", Vector3(-W + 0.116, 2.82, 0), PI * 0.5)
	b.wall(Vector3(W + 0.15, 0, 9.0), Vector3(W + 0.15, 0, 3.0), 0.0, 4.6, 0.3, CREAM, Blocks.PLAIN, [[1.3, 4.7, 0.0, 2.9]])
	for f in 3: for s in [-1, 1]:
		for q in [[-L, -15.0], [15.0, L]]: b.span(Vector3(s * W - (0.0 if s > 0 else 0.3), F[f], q[0]), Vector3(s * W + (0.3 if s > 0 else 0.0), F[f] + 5.0, q[1]), CREAM, Blocks.PLAIN)
		if f > 0: b.span(Vector3(s * W - 0.05, F[f] - 0.4, -15.0), Vector3(s * W + 0.3, F[f], 15.0), CREAM, Blocks.PLAIN, false)
	for s in [-1, 1]: b.span(Vector3(s * W - 0.05, 14.6, -L), Vector3(s * W + 0.3, 15.2, L), CREAM, Blocks.PLAIN, false)
	b.wall(Vector3(-W, 0, L + 0.2), Vector3(W, 0, L + 0.2), 0.0, 20.8, 0.4, CREAM, Blocks.PLAIN)
	# the far wall had three arches painted on it. Something's gone through
	b.wall(Vector3(-W, 0, -L - 0.2), Vector3(W, 0, -L - 0.2), 0.0, 5.0 - 0.4, 0.4, CREAM, Blocks.PLAIN, [[8.6, 15.8, 0.0, 4.1]]); b.wall(Vector3(-W, 0, -L - 0.2), Vector3(W, 0, -L - 0.2), 4.6, 20.8, 0.4, CREAM, Blocks.PLAIN, [[0.7, 5.6, 5.0, 9.1]])
	for k in 18: var zz := -L + k * 3.06; for s in [-1, 1]: b.post(Vector3(s * W, 15.0, zz), Vector3(0, 20.6, zz), 0.07, Color(0.55, 0.53, 0.52), Blocks.METAL, 6, -1.0, false, false)
	for k in 6: var t := k / 6.0; for s in [-1, 1]: b.post(Vector3(s * W * (1.0 - t), lerpf(15.0, 20.6, t), -L), Vector3(s * W * (1.0 - t), lerpf(15.0, 20.6, t), L), 0.05, Color(0.55, 0.53, 0.52), Blocks.METAL, 6, -1.0, false, false)
	for q in [[Vector3(0, 0, 4.0), 2.4], [Vector3(-9.0, 5, -20.5), 1.4], [Vector3(9.0, 5, 6.0), 1.0], [Vector3(8.5, 0, 17), 1.4], [Vector3(-5.0, 0, -15.0), 1.6], [Vector3(8.6, 10, -6.0), 1.0], [Vector3(-8.6, 10, 5.0), 1.0]]: var c: Vector3 = q[0]; var r: float = q[1]; b.post(c, c + Vector3(0, 0.52, 0), r, CREAM, Blocks.PLAIN, 24, r * 1.06); b.bar(c - Vector3(r * 0.8, 0, r * 0.8), c + Vector3(r * 0.8, 0.52, r * 0.8))
	for q in [[Vector3(8.8, 5, -4.0), PI * 0.5], [Vector3(-9.0, 5, 11.0), -PI * 0.5], [Vector3(3.4, 0, 9.0), 0.9], [Vector3(-7.8, 0, 7.4), -1.3]]: var c: Vector3 = q[0]; b.put("mall_bench", c, q[1], Color(0.7, 0.7, 0.7)); b.here = Transform3D(Basis(Vector3.UP, q[1]), c); b.bar(Vector3(-0.95, 0, -0.26), Vector3(0.95, 0.49, 0.26)); b.here = Transform3D.IDENTITY; seat(c + Vector3(0, 1.16, 0), q[1], c + Basis(Vector3.UP, q[1]) * Vector3(0, 0.02, -0.85), 1.6)
	b.here = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(11.94, 5, -20.5)); b.put("vending", Vector3.ZERO, 0.0); b.bar(Vector3(-0.6, 0, 0), Vector3(0.6, 1.9, 0.85)); b.here = Transform3D.IDENTITY


## Behind the shops on the west side: a passage nobody was meant to see, and where they keep the spare ones.
func _behind() -> void:
	var g := Color(0.46, 0.47, 0.44); var x0 := -20.2; var x1 := -17.4; var y1 := 3.3
	b.span(Vector3(x0, -0.3, -18.0), Vector3(x1, 0, 15.2), Color(0.38, 0.37, 0.36), Blocks.CONCRETE, true, "Y"); b.span(Vector3(x0, y1, -18.0), Vector3(x1, y1 + 0.2, 15.2), g, Blocks.CONCRETE, false, "y")
	b.wall(Vector3(x1, 0, 15.2), Vector3(x1, 0, -18.0), 0.0, 3.6, 0.2, g, Blocks.PLAIN, [[2.6, 3.8, 0.0, 2.2], [26.4, 27.6, 0.0, 2.2]]); b.wall(Vector3(x0, 0, -18.0), Vector3(x0, 0, 15.2), 0.0, 3.6, 0.2, g, Blocks.PLAIN, [[14.4, 16.4, 0.0, 2.4]])
	b.span(Vector3(x0, 0, 15.1), Vector3(x1, 3.6, 15.3), g, Blocks.PLAIN); b.span(Vector3(x0, 0, -18.1), Vector3(x1, 3.6, -17.9), g, Blocks.PLAIN)
	# the room behind that
	b.span(Vector3(-30.0, -0.3, -9.0), Vector3(x0, 0, 4.0), Color(0.36, 0.35, 0.34), Blocks.CONCRETE, true, "Y"); b.span(Vector3(-30.0, 3.8, -9.0), Vector3(x0, 4.0, 4.0), g, Blocks.CONCRETE, false, "y"); b.span(Vector3(-30.2, 0, -9.0), Vector3(-30.0, 4.0, 4.0), g, Blocks.BRICK)
	for z in [-9.1, 4.1]: b.span(Vector3(-30.2, 0, z - 0.1), Vector3(x0, 4.0, z + 0.1), g, Blocks.BRICK)
	# the shop at the far end, seen from the inside. The one with the shutter down
	var w := Color(0.52, 0.47, 0.44); b.span(Vector3(-17.4, -0.3, -14.9), Vector3(-W, 0, -9.1), Color(0.42, 0.34, 0.28), Blocks.BOARD, true, "Y"); b.span(Vector3(-17.4, 3.5, -14.9), Vector3(-W, 3.6, -9.1), w, Blocks.PLAIN, false, "y"); for z in [-14.9, -9.1]: b.span(Vector3(-17.3, 0, z - 0.1), Vector3(-W - 0.1, 3.6, z + 0.1), w, Blocks.PLAIN)
	for q in [Vector3(-19.7, 0, 6.2), Vector3(-19.8, 0, 7.3), Vector3(-17.9, 0, -5.0)]: b.put("carton_a", q, q.z); b.put("carton_b", q + Vector3(0.02, 0.342, 0), q.z + 0.4); b.bar(q - Vector3(0.28, 0, 0.22), q + Vector3(0.28, 0.6, 0.22))


# ---------------------------------------------------------------- the part that wasn't there: a shaft with floors that don't agree

func _well() -> void:
	var c := CREAM; var z1 := -L - 0.4; _slab(-WW, WW, WN, z1, 0.0)
	for s in [-1, 1]: b.span(Vector3(s * (WW + 0.2) - 0.2, 0, WN), Vector3(s * (WW + 0.2) + 0.2, TOP, z1), c, Blocks.PLAIN); b.span(Vector3(minf(s * W, s * WW), 0, z1 - 0.2), Vector3(maxf(s * W, s * WW), TOP, z1 + 0.2), c, Blocks.PLAIN)
	b.span(Vector3(-W, 20.6, z1 - 0.2), Vector3(W, TOP, z1 + 0.2), c, Blocks.PLAIN); b.span(Vector3(-WW, TOP, WN), Vector3(WW, TOP + 0.3, z1), CON.darkened(0.3), Blocks.CONCRETE, false, "y")
	b.wall(Vector3(-WW, 0, WN - 0.2), Vector3(WW, 0, WN - 0.2), 0.0, SHOP, 0.4, c, Blocks.PLAIN); b.wall(Vector3(-WW, 0, WN - 0.2), Vector3(WW, 0, WN - 0.2), SHOP, UP, 0.4, c, Blocks.PLAIN, [[14.4, 21.6, SHOP, SHOP + 3.4]]); b.wall(Vector3(-WW, 0, WN - 0.2), Vector3(WW, 0, WN - 0.2), UP, TOP, 0.4, c, Blocks.PLAIN, [[13.4, 22.6, UP + 0.85, UP + 2.7]])
	# floors, on three sides, none of them level with another
	_slab(-WW, -9.0, -66.0, z1, 5.0); _slab(10.0, WW, -62.0, -28.0, 7.5); _slab(-WW, WW, WN, -62.6, SHOP); b.post(ISLE - Vector3(0, 0.45, 0), ISLE, 4.6, STONE, Blocks.SLAB, 36); b.post(Vector3(0, 0, ISLE.z), Vector3(0, TOP, ISLE.z), 0.9, c, Blocks.PLAIN, 24, -1.0, true, false)
	var sh := CylinderShape3D.new(); sh.radius = 4.6; sh.height = 0.45; b._shapes.append([sh, Transform3D(Basis.IDENTITY, ISLE - Vector3(0, 0.225, 0))])
	b.span(Vector3(-WW, 4.6, -66.2), Vector3(-9.0, 8.0, -66.0), c, Blocks.PLAIN); b.span(Vector3(10.0, 7.1, -62.2), Vector3(WW, SHOP, -62.0), c, Blocks.PLAIN); b.span(Vector3(10.0, 7.1, -28.0), Vector3(WW, 11.0, -27.8), c, Blocks.PLAIN)
	_rail(Vector3(-9.0, 5, z1), Vector3(-9.0, 5, -36.7)); _rail(Vector3(-9.0, 5, -39.3), Vector3(-9.0, 5, -57.0)); _rail(Vector3(-9.0, 5, -59.4), Vector3(-9.0, 5, -66.0))
	_rail(Vector3(10.0, 7.5, -28.0), Vector3(10.0, 7.5, -36.7)); _rail(Vector3(10.0, 7.5, -39.3), Vector3(10.0, 7.5, -48.9)); _rail(Vector3(10.0, 7.5, -51.1), Vector3(10.0, 7.5, -62.0))
	_rail(Vector3(-WW, SHOP, -62.6), Vector3(-13.1, SHOP, -62.6)); _rail(Vector3(-10.9, SHOP, -62.6), Vector3(12.9, SHOP, -62.6)); _rail(Vector3(15.1, SHOP, -62.6), Vector3(WW, SHOP, -62.6))
	for i in 24: var a := TAU * i / 24.0; var e := TAU * (i + 1) / 24.0; if absf(angle_difference((a + e) * 0.5, 0.0)) > 0.26: _rail(ISLE + Vector3(cos(a), 0, sin(a)) * 4.5, ISLE + Vector3(cos(e), 0, sin(e)) * 4.5)
	# the bridge: it was level, once
	var p := Vector3(-9.0, 5.0, -38.0); var q := Vector3(10.0, 7.5, -38.0); b.quad(p + Vector3(0, 0, 1.3), q + Vector3(0, 0, 1.3), q + Vector3(0, 0, -1.3), p + Vector3(0, 0, -1.3), STONE, Blocks.SLAB); b.quad(p + Vector3(0, -0.4, -1.3), q + Vector3(0, -0.4, -1.3), q + Vector3(0, -0.4, 1.3), p + Vector3(0, -0.4, 1.3), CON, Blocks.CONCRETE)
	for s in [-1, 1]:
		var o := Vector3(0, 0, s * 1.3); var d := Vector3(0, -0.4, 0); var k := [p + o + d, q + o + d, q + o, p + o]
		if s < 0: k = [k[1], k[0], k[3], k[2]]
		b.quad(k[0], k[1], k[2], k[3], CON, Blocks.CONCRETE); _rail(p + o * 0.96, q + o * 0.96)
	b.ramp(p, q, 2.6)
	# shops, up both sides
	var tones := [SAGE, PINK, Color(0.64, 0.57, 0.44), Color(0.50, 0.53, 0.60)]; var i := 0
	for s in [-1, 1]:
		for y in ([0.0, 5.0, 12.0] if s < 0 else [2.2, 7.5, 13.4]):
			for u in 5:
				var was := b.here; b.here = Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * WW, y, -58.0 + u * 6.6)); i += 1; b.span(Vector3(-2.7, 3.2, -0.05), Vector3(2.7, 4.5, 0.05), tones[i % 4], Blocks.PLAIN, false); b.span(Vector3(-2.7, 0.0, -0.05), Vector3(2.7, 3.2, 0.03), Color(0.56, 0.55, 0.55), Blocks.PLANK, false); b.box(Vector3(0, 3.88, 0.07), Vector3(4.2, 0.80, 0.08), Color(0.80, 0.77, 0.72), Blocks.PLAIN, 0.0, false); b.here = was
				label(Vector3(s * (WW - 0.125), y + 3.88, -58.0 + u * 6.6), -s * PI * 0.5, "", 0.50, Color(0.17, 0.12, 0.14), 3.8, "c_%d" % (1 + (i * 4 + 2) % 9))


# ---------------------------------------------------------------- the department store: coats, mostly

func _store() -> void:
	var x := 17.0; var y := SHOP; var c := CREAM.darkened(0.08); b.span(Vector3(-x, y - 0.4, DEEP), Vector3(x, y, WN - 0.4), Color(0.36, 0.27, 0.27), Blocks.CLOTH, true, "Y"); b.span(Vector3(-x, y + 4.0, DEEP), Vector3(x, y + 4.2, WN - 0.4), c, Blocks.PLAIN, false, "y")
	b.wall(Vector3(-x, 0, DEEP), Vector3(-x, 0, WN), y, y + 4.0, 0.3, c, Blocks.PLAIN, [[5.4, 6.6, y, y + 2.1]]); b.wall(Vector3(x, 0, WN), Vector3(x, 0, DEEP), y, y + 4.0, 0.3, c, Blocks.PLAIN, []); b.span(Vector3(-x, y, DEEP - 0.2), Vector3(x, y + 4.0, DEEP), c, Blocks.PLAIN)
	for px in [-10.5, -3.5, 3.5, 10.5]: for pz in [-74.0, -81.0, -87.0, -93.0, -100.0]: b.box(Vector3(px, y + 2.0, pz), Vector3(0.5, 4.0, 0.5), c, Blocks.PLAIN)
	for z in LOOPS:                      # what the coats go round on
		for k in 40: var a := _loop(z, k / 40.0 * LONG); var e := _loop(z, (k + 1) / 40.0 * LONG); b.post(a + Vector3(0, y + 2.02, 0), e + Vector3(0, y + 2.02, 0), 0.028, Color(0.50, 0.50, 0.52), Blocks.METAL, 6, -1.0, false, false)
		for k in 8: var a := _loop(z, k / 8.0 * LONG); b.post(a + Vector3(0, y + 2.02, 0), a + Vector3(0, y + 4.0, 0), 0.018, Color(0.50, 0.50, 0.52), Blocks.METAL, 6)
	b.put("till", Vector3(-6.4, y + 0.90, -72.6), 0.6, Color(0.7, 0.7, 0.7)); b.box(Vector3(-6.6, y + 0.45, -72.6), Vector3(2.4, 0.9, 0.7), Color(0.46, 0.34, 0.26), Blocks.BOARD); _sign = label(Vector3(0, SHOP + 4.55, WN + 0.03), 0.0, "", 1.05, Color(0.75, 0.70, 0.62), 9.0, "c_store")


const HALF := 12.6                      # half as long as the straight part of a loop, and how far across
const ROUND := 1.15
const LONG := HALF * 4.0 + TAU * ROUND

## Somewhere along the rail the coats hang from. (The same as in shaders/coat.gdshader.)
static func _loop(z: float, s: float) -> Vector3:
	s = fposmod(s, LONG)
	if s < HALF * 2.0: return Vector3(-HALF + s, 0, z + ROUND)
	s -= HALF * 2.0
	if s < PI * ROUND: return Vector3(HALF + sin(s / ROUND) * ROUND, 0, z + cos(s / ROUND) * ROUND)
	s -= PI * ROUND
	if s < HALF * 2.0: return Vector3(HALF - s, 0, z - ROUND)
	s -= HALF * 2.0; return Vector3(-HALF - sin(s / ROUND) * ROUND, 0, z - cos(s / ROUND) * ROUND)


# ---------------------------------------------------------------- upstairs: where it's all coming from

func _upstairs() -> void:
	var c := Color(0.50, 0.50, 0.46); var x0 := -20.6; var x1 := -17.4; var lo := Vector3(-19.0, SHOP, -96.4); var hi := Vector3(-19.0, UP, -84.4)
	b.span(Vector3(x0, SHOP - 0.3, DEEP + 2.0), Vector3(x1 + 0.4, SHOP, lo.z), Color(0.38, 0.37, 0.36), Blocks.CONCRETE, true, "Y"); b.stairs(lo, hi, 3.0, Color(0.50, 0.48, 0.46), Blocks.CONCRETE)
	b.span(Vector3(x0 - 0.2, SHOP, DEEP + 2.0), Vector3(x0, UP + 3.4, -72.0), c, Blocks.PLAIN);
	b.span(Vector3(x0, SHOP, DEEP + 1.8), Vector3(x1 + 0.4, UP + 3.4, DEEP + 2.0), c, Blocks.PLAIN); b.span(Vector3(x1, SHOP + 4.0, DEEP + 2.0), Vector3(x1 + 0.2, UP + 3.4, -76.1), c, Blocks.PLAIN); b.span(Vector3(x0, UP + 3.4, DEEP + 2.0), Vector3(x1 + 0.2, UP + 3.6, -72.0), c, Blocks.PLAIN, false, "y")
	_slab(x0, x1, -84.4, -72.0, UP, Color(0.38, 0.37, 0.36)); _slab(x1, 8.0, -76.0, -72.0 + 0.0, UP, Color(0.38, 0.37, 0.36)); _slab(-5.2, 5.2, -72.0, WN - 0.4, UP, Color(0.40, 0.30, 0.24))
	b.span(Vector3(x1, UP, -76.2), Vector3(8.0, UP + 3.4, -76.0), c, Blocks.PLAIN); b.wall(Vector3(x0, 0, -71.9), Vector3(-5.2, 0, -71.9), UP, UP + 3.4, 0.2, c, Blocks.PLAIN); b.wall(Vector3(5.2, 0, -71.9), Vector3(8.0, 0, -71.9), UP, UP + 3.4, 0.2, c, Blocks.PLAIN); b.span(Vector3(x1, UP + 3.4, -76.0), Vector3(8.0, UP + 3.6, WN - 0.4), c, Blocks.PLAIN, false, "y")
	for x in [-5.2, 5.2]: b.wall(Vector3(x, 0, -76.0), Vector3(x, 0, WN - 0.4), UP, UP + 3.4, 0.2, Color(0.44, 0.35, 0.29), Blocks.BOARD, [[1.4, 2.7, UP, UP + 2.2]])
	b.box(Vector3(0.4, UP + 0.45, WN - 1.0), Vector3(6.2, 0.9, 0.95), Color(0.34, 0.26, 0.21), Blocks.BOARD); b.span(Vector3(-4.6, UP + 0.85, WN - 0.24), Vector3(4.6, UP + 2.7, WN - 0.20), Color(0.60, 0.68, 0.68), Blocks.GLASS)
	b.put("chair", Vector3(1.1, UP, WN - 2.1), 0.7)


## The roof, and the arches again.
func _roof() -> void:
	var y := UP; var x0 := 8.0; var x1 := 30.0; var z0 := -96.0; var z1 := -71.0; var c := CREAM; b.span(Vector3(x0, y - 0.4, z0), Vector3(x1, y, z1), Color(0.56, 0.52, 0.48), Blocks.SLAB)
	b.wall(Vector3(x0, 0, z1), Vector3(x0, 0, z0), y, y + 3.8, 0.3, c, Blocks.PLAIN, [[2.0, 3.6, y, y + 2.3]]); b.span(Vector3(x0, y, z1 - 0.2), Vector3(x1, y + 1.2, z1 + 0.2), c, Blocks.PLAIN); b.span(Vector3(x1 - 0.2, y, z0), Vector3(x1 + 0.2, y + 1.2, z1), c, Blocks.PLAIN); b.bar(Vector3(x0, y, z1 - 0.2), Vector3(x1, y + 4, z1 + 0.2)); b.bar(Vector3(x1 - 0.2, y, z0), Vector3(x1 + 0.2, y + 4, z1))
	b.wall(Vector3(x0, 0, z0 - 0.2), Vector3(x1, 0, z0 - 0.2), y, y + 6.0, 0.4, c, Blocks.PLAIN, [[9.5, 12.5, y, y + 3.2]])
	for x in [13.0, 19.0, 25.0]:
		b.here = Transform3D(Basis.IDENTITY, Vector3(x, y + 1.7, z0)); b.arch(Vector3.ZERO, 1.5, 1.86, -0.44 if x == 19.0 else 0.0, 0.30, c, Blocks.PLAIN, 0.0, PI, 18)
		for s in [-1, 1]: b.span(Vector3(s * 1.5 if s > 0 else -1.86, -1.7, 0.0), Vector3(1.86 if s > 0 else -1.5, 0.0, 0.30), c, Blocks.PLAIN)
		if x != 19.0:
			for k in 18: var a := PI * k / 18; var e := PI * (k + 1) / 18; var o := Vector3(0, 0, 0.02); b.quad(Vector3(cos(e) * 1.5, 0, 0) + o, Vector3(cos(a) * 1.5, 0, 0) + o, Vector3(cos(a), sin(a), 0) * 1.5 + o, Vector3(cos(e), sin(e), 0) * 1.5 + o, PINK.darkened(0.25), Blocks.PLAIN)
			b.box(Vector3(0, -0.85, 0.01), Vector3(3.0, 1.7, 0.02), PINK.darkened(0.25), Blocks.PLAIN, 0.0, false, "Z")
		else:
			for s in [-1, 1]:
				for k in 9:
					var a := PI * 0.5 * k / 9; var e := PI * 0.5 * (k + 1) / 9; var p := Vector3(s * cos(a) * 1.5, sin(a) * 1.5, 0); var q := Vector3(s * cos(e) * 1.5, sin(e) * 1.5, 0); var o := Vector3(s * 1.5, 1.5, 0)
					if s > 0: b.tri(p, o, q, c)
					else: b.tri(o, p, q, c)
		b.here = Transform3D.IDENTITY
	# through it: a short white passage, and a yellow door
	for s in [-1, 1]: b.span(Vector3(19.0 + s * 1.6 - 0.1, y, z0 - 5.0), Vector3(19.0 + s * 1.6 + 0.1, y + 3.4, z0 - 0.4), c, Blocks.TILE)
	b.span(Vector3(17.4, y - 0.3, z0 - 5.0), Vector3(20.6, y, z0 - 0.2), STONE, Blocks.TILE, true, "Y"); b.span(Vector3(17.4, y + 3.3, z0 - 5.0), Vector3(20.6, y + 3.5, z0 - 0.4), c, Blocks.PLAIN, false, "y"); b.span(Vector3(17.4, y, z0 - 5.1), Vector3(20.6, y + 3.4, z0 - 4.9), c, Blocks.PLAIN)
	b.put("roof_trough", Vector3(11.0, y, -84.0), 0.0, Color(0.7, 0.7, 0.7)); b.bar(Vector3(10.2, y, -86.5), Vector3(11.8, y + 0.7, -81.5)); b.put("rooftop_fan", Vector3(26.4, y, -76.0)); b.bar(Vector3(25.6, y, -76.4), Vector3(27.2, y + 1.2, -75.6))
	b.put("mall_bench", Vector3(24.6, y, -88.0), PI * 0.5, Color(0.7, 0.7, 0.7)); b.bar(Vector3(24.34, y, -88.95), Vector3(24.86, y + 0.49, -87.05)); seat(Vector3(24.6, y + 1.16, -88.0), PI * 0.5, Vector3(23.7, y + 0.02, -88.0), 1.6, 0.06)


# ---------------------------------------------------------------- escalators

## From `foot`, up the way `turn` says (0: toward -z). `pace`: metres a second it's running down at, against you; `till`: how many loudspeakers have to be off before it stops.
func _escalator(foot: Vector3, turn: float, rise: float, run: float, pace := 0.0, till := 0) -> void:
	var was := b.here; var at := Transform3D(Basis(Vector3.UP, turn), foot); b.here = at; var n := int(roundf(run / 0.358)); var h := Vector3(0, 1.32, 0); var side := CREAM.darkened(0.12)
	for e in [-1.05, 1.05]:
		var a := Vector3(e, -0.40, 0); var c := Vector3(e, rise - 0.40, -run)
		for g in [1, -1]:
			var o := Vector3(0.05 * g, 0, 0); if g > 0: b.quad(a + o, c + o, c + h + o, a + h + o, side, Blocks.PLAIN)
			else: b.quad(c + o, a + o, a + h + o, c + h + o, side, Blocks.PLAIN)
		b.post(a + h, c + h, 0.055, Color(0.16, 0.15, 0.17), Blocks.PLAIN, 8)
		for k in 6: b.bar(Vector3(e - 0.06, rise * k / 6.0 - 0.4, -run * (k + 1) / 6.0), Vector3(e + 0.06, rise * (k + 1) / 6.0 + 2.4, -run * k / 6.0))
	b.quad(Vector3(1.05, -0.42, 0), Vector3(-1.05, -0.42, 0), Vector3(-1.05, rise - 0.42, -run), Vector3(1.05, rise - 0.42, -run), side.darkened(0.2), Blocks.PLAIN)
	b.ramp(Vector3.ZERO, Vector3(0, rise, -run), 2.0); var up := rise / n; var deep := run / n
	if pace == 0.0: for i in n: b.put("tread", Vector3(0, up * (i + 1), -deep * (i + 0.5)), 0.0, Color.WHITE.darkened(0.25 + 0.05 * (i & 1)))
	b.here = was
	if pace == 0.0: return
	var g := part(func(p: Blocks): for i in range(-1, n + 1): p.put("tread", Vector3(0, up * (i + 1), -deep * (i + 0.5)), 0.0, Color.WHITE.darkened(0.25 + 0.05 * (i & 1))))
	g.transform = at; _steps.append({"n": g, "at": at, "in": at.affine_inverse(), "d": Vector3(0, -up, deep), "rise": rise, "run": run, "pace": pace, "till": till, "go": 0.0 if stage >= till else 1.0, "t": 0.0, "hum": null})


func _climbs() -> void:
	_escalator(Vector3(4.4, 0, -6.4), 0.0, 5.0, 8.6, 4.4, 1); _escalator(Vector3(-4.4, 5, 6.4), PI, 5.0, 8.6); _escalator(Vector3(10.0, 7.5, ISLE.z), PI * 0.5, 2.5, 5.5); _escalator(Vector3(14.0, 7.5, -54.0), 0.0, 5.0, 8.6, 4.4, 2)
	_escalator(Vector3(-0.4, 0, -58.2), PI * 0.5, 5.0, 8.6, 1.6, 2); _escalator(Vector3(-12.0, SHOP, -62.6), PI, 13.6, 23.4)
	_escalator(Vector3(8.0, 0, -40.0), 0.0, 5.0, 8.6); b.bar(Vector3(6.9, 3.4, -48.0), Vector3(9.1, 8.0, -47.8))          # (it doesn't get there)


func _moving() -> void:
	# the shutter of the shop with the first in: from the hall you can only hear it
	var n := part(func(p: Blocks): p.span(Vector3(0, 0, -0.03), Vector3(5.4, 2.75, 0.03), Color(0.56, 0.55, 0.55), Blocks.PLANK, false)); var bar := StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(5.6, 4.6, 0.16); c.shape = sh; bar.add_child(c); bar.position = Vector3(-W - 0.05, 2.3, -12.0); bar.rotation.y = PI * 0.5; add_child(bar)
	n.position = Vector3(-W - 0.05, 0, -9.3); n.rotation.y = PI * 0.5; _shut = {"n": n, "bar": bar, "k": 0.0}
	# the door at the back of the store. It's held shut for as long as there's anything on
	_fire = part(func(p: Blocks): p.box(Vector3(0.6, 1.04, 0), Vector3(1.18, 2.06, 0.06), Color(0.40, 0.42, 0.38), Blocks.METAL, 0.0, false)); _fire.position = Vector3(-17.0, SHOP, -97.4); _fire.rotation.y = PI * 0.5; moves(_fire, Vector3(1.2, 2.1, 0.10), Vector3(0.6, 1.05, 0))
	# what it's all been coming from
	var o: Vector3 = Vector3(AT[3].x, UP + 0.90, AT[3].z); var box := part(func(p: Blocks): p.put("turntable")); box.position = o; box.rotation.y = PI
	_disc = part(func(p: Blocks): p.put("record")); _disc.position = o + Vector3(0.06, 0.1135, 0.0); _arm = part(func(p: Blocks): p.put("tone_arm")); _arm.position = o + Vector3(-0.165, 0.135, 0.10)
	_blind = part(func(p: Blocks): for q in [[-11.4, -6.3, 4.9, 9.2], [-3.5, 3.9, -0.1, 4.2]]: p.box(Vector3((q[0] + q[1]) * 0.5, (q[2] + q[3]) * 0.5, -25.9), Vector3(q[1] - q[0], q[3] - q[2], 0.02), Color(0.010, 0.011, 0.012), Blocks.PLAIN, 0.0, false, "z")); _blind.visible = false; _blind.set_meta("soft", true)
	_way = part(func(p: Blocks): p.put("doorway", Vector3.ZERO, 0.0, Color(1.0, 0.82, 0.30)); p.box(Vector3(0, 1.1, 0.01), Vector3(1.3, 2.2, 0.02), Color(1.0, 0.82, 0.42), Blocks.LIT, 0.0, false)); _way.position = Vector3(19.0, UP, -100.88); _glow = glow(Vector3(19.0, UP + 1.2, -100.4), 0.01, Vector3(1.0, 0.80, 0.42), 0.8)


# ---------------------------------------------------------------- loudspeakers

func _switches() -> void:
	for i in 3:
		var t := Transform3D(Basis(Vector3.UP, FACES[i]), AT[i]); var g := part(func(q: Blocks): q.put("switch_box")); g.transform = t; var l := part(func(q: Blocks): q.put("switch_lever")); l.transform = t * Transform3D(Basis(Vector3.RIGHT, _thrown(i)), Vector3(0.0, 0.02, 0.10)); _levers.append([l, t])
		var s := part(func(q: Blocks): q.put("horn")); s.transform = Transform3D(Basis(Vector3.UP, FACES[i]), HEARD[i])
		var me := i; spot(AT[i] + t.basis.z * 0.2, 2.1, "closing_off", func(): _throw(me), func(): return stage == me and _after < 0.0)
	spot(AT[3] + Vector3(0.05, 0.1, -0.1), 2.2, "needle", func(): _throw(3), func(): return stage == 3 and _after < 0.0)


func _thrown(i: int) -> float: return -0.75 if i >= stage else 0.75


func _throw(i: int) -> void:
	if stage != i or _after >= 0.0: return
	_after = 0.0; note("rung", i + 1)
	if i < 3: var l: Node3D = _levers[i][0]; var t: Transform3D = _levers[i][1]; main.sound.play("lever", -3.0); create_tween().tween_method(func(v: float): l.transform = t * Transform3D(Basis(Vector3.RIGHT, v), Vector3(0.0, 0.02, 0.10)), -0.75, 0.75, 0.55).set_trans(Tween.TRANS_BACK)
	else: main.sound.play("scratch", -3.0); create_tween().tween_property(_arm, "rotation:y", PI, 0.7).set_trans(Tween.TRANS_SINE)


## Once one's been switched off: it goes dark, and when it isn't any more they've all turned round.
func _then(delta: float) -> void:
	var was := _after; _after += delta; var at := func(t: float) -> bool: return was < t and _after >= t
	if at.call(0.05): _voices[stage].stop()
	if at.call(0.30): main.sound.play("lamp_out", -4.0, 0.7)
	if at.call(1.2): stage += 1; _face(); if stage < 4: main.sound.play("creak", -9.0, 0.8)
	if stage == 4 and _after < 9.0: _black = 1.0; if at.call(2.4): main.sound.play("creak", -6.0, 0.7); if at.call(4.2): main.ui.say("closing_5", 0.0)
	else: _black = clampf(smoothstep(0.25, 0.40, _after) - smoothstep(2.3, 2.5, _after), 0.0, 1.0) if stage < 4 else 0.0
	if stage == 1 and at.call(3.0): main.sound.play("shutter", -4.0, 0.8); create_tween().tween_property(_shut.n, "position:y", 2.72, 3.4).set_trans(Tween.TRANS_SINE); _shut.bar.collision_layer = 0
	if stage == 3 and at.call(3.0): _open(false)
	if stage < 4 and at.call(3.4): main.ui.say(["", "closing_2", "closing_3", "closing_4"][stage], 0.4)
	if stage == 4 and at.call(9.1): main.sound.play("lamp_out", -8.0, 1.4); finish(); create_tween().tween_property(_glow, "scale", Vector3(2.8, 3.2, 1.0), 4.0); main.ui.say("closing_6", 2.5)
	if _after > (4.6 if stage < 4 else 12.0): _after = -1.0


func _open(now: bool) -> void:
	if now: _fire.rotation.y = PI * 0.5 + 1.75
	else: main.sound.play("gate", -7.0, 1.1); create_tween().tween_property(_fire, "rotation:y", PI * 0.5 + 1.75, 1.8).set_trans(Tween.TRANS_SINE)


func _settle() -> void:
	for i in 4: if i < stage: _voices[i].stop()
	for i in 3: _levers[i][0].transform = _levers[i][1] * Transform3D(Basis(Vector3.RIGHT, _thrown(i)), Vector3(0.0, 0.02, 0.10))
	for i in 4: _on[i] = 1.0 if i >= stage else 0.0
	if stage >= 1: _shut.n.position.y = 2.72; _shut.bar.collision_layer = 0
	if stage >= 3: _open(true)
	if stage >= 2: _pace = 1.0 if stage < 3 else 0.0
	_arm.rotation.y = PI if stage >= 4 else PI - 0.69; _face()
	if stage == 4: _on[5] = 1.0; _glow.scale = Vector3(2.8, 3.2, 1.0); finish.call_deferred()


# ---------------------------------------------------------------- everybody

func _people() -> void:
	_them = Dummies.new(); add_child(_them); _them.setup(90); var rng := RandomNumberGenerator.new(); rng.seed = 7; var hard := StaticBody3D.new(); add_child(hard)
	var put := func(p: Vector3, late := false) -> void:
		var q: Dictionary = _them.add(p, rng.randf() * TAU, [0, 0, 0, 0, 0, 0, 2, 4, 0, 1][rng.randi() % 10]); var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.23; s.height = 1.7; c.shape = s; c.position = p + Vector3(0, 0.85, 0); hard.add_child(c); q.in = part_of(p); if late: _late.append([q, c, p])
	for p in [Vector3(-11.0, PARK, 0.4), Vector3(7.0, PARK, 7.6), Vector3(16.0, PARK, -4.2), Vector3(23.2, PARK, 2.0), Vector3(24.6, 0, 5.0), Vector3(17.6, 0, 7.1)]: put.call(p)
	var a := around_(4.6, 6.9, lerpf(PARK, 0.0, (4.6 - 0.36) / (TAU - 0.72))); put.call(a)
	var keep := [Vector3(0, 0, 4.0), Vector3(8.5, 0, 17), Vector3(-5.0, 0, -15.0), Vector3(3.4, 0, 9.0), Vector3(-7.8, 0, 7.4), Vector3(4.4, 0, -4.2), Vector3(4.4, 0, -8.0), Vector3(4.4, 0, -12.0), Vector3(-11.5, 0, 12), Vector3(-11.4, 0, -12), Vector3(11, 0, 6), Vector3(8.4, 0, 6), Vector3(0, 0, -25), Vector3(9.4, 0, 9.0), Vector3(8.6, 0, 12), Vector3(4.0, 0, 13.4), Vector3(0, 0, 13.6), Vector3(-4, 0, 13), Vector3(-8, 0, 12.6), Vector3(-9, 0, -12), Vector3(-7.6, 0, -8), Vector3(-7.6, 0, -5), Vector3(-3.6, 0, -4.8), Vector3(0, 0, -4.6)]; var taken := []
	var some := func(n: int, r: Rect2, y: float, gap: float) -> void:
		var i := 0; var tries := 0
		while i < n and tries < 400:
			tries += 1; var p := Vector3(rng.randf_range(r.position.x, r.end.x), y, rng.randf_range(r.position.y, r.end.y)); if keep.any(func(k): return Vector3(k.x, y, k.z).distance_to(p) < (3.2 if k.z == 4.0 else 1.9) and absf(k.y - y) < 1.0) or taken.any(func(k): return k.distance_to(p) < gap): continue
			taken.append(p); put.call(p); i += 1
	some.call(20, Rect2(-10.6, -23, 21.2, 46), 0.0, 1.7); some.call(6, Rect2(-10.6, 16.5, 21, 8), 5.0, 2.0); keep.assign([Vector3(4.4, 5, -16.5), Vector3(0, 5, -18), Vector3(-5, 5, -20), Vector3(-9, 5, -24), Vector3(-9, 5, -20.5)]); some.call(5, Rect2(-10.6, -24.6, 20, 8.6), 5.0, 1.8)
	for i in 6: put.call(Vector3(-17.85, 0, 8.6 - i * 3.1))
	for i in 5: for j in 7: if (i * 7 + j * 3) % 9 != 4: put.call(Vector3(-29.0 + i * 1.62 + rng.randf_range(-0.12, 0.12), 0, -7.9 + j * 1.72 + rng.randf_range(-0.1, 0.1)) + Vector3(0, 0, 0))
	keep.assign([]); some.call(24, Rect2(-7.5, -61, 24, 32), 0.0, 1.7); keep.assign([Vector3(-10, 5, -38), Vector3(-10, 5, -58), Vector3(-13.4, 5, -30), Vector3(-13.4, 5, -34), Vector3(-13.4, 5, -38), Vector3(-10, 5, -28)]); some.call(8, Rect2(-17, -64, 7.0, 34), 5.0, 2.2)
	keep.assign([Vector3(11, 7.5, -38), Vector3(11, 7.5, -50), Vector3(14, 7.5, -53), Vector3(14, 7.5, -44), Vector3(13, 7.5, -41), Vector3(13, 7.5, -47)]); some.call(7, Rect2(11, -60, 6.2, 31), 7.5, 2.0)
	for q in [Vector3(2.9, 10, 2.4), Vector3(0.6, 10, 3.4), Vector3(-0.4, 10, -3.2), Vector3(1.9, 10, -2.9)]: put.call(Vector3(q.x, q.y, ISLE.z + q.z))
	keep.assign([Vector3(14, SHOP, -63.4), Vector3(9, SHOP, -65), Vector3(4, SHOP, -66), Vector3(0, SHOP, -68), Vector3(0, SHOP, -66)]); some.call(9, Rect2(-16.5, -69, 33, 5.6), SHOP, 1.8)
	keep.assign([Vector3(0, SHOP, -73), Vector3(-6.6, SHOP, -72.6), Vector3(0, SHOP, -102.6), Vector3(-15.6, SHOP, -98.0), Vector3(-15.6, SHOP, -100), Vector3(0, SHOP, -100.5)])
	for z in [-75.4, -81.0, -87.0, -93.0, -100.0]: some.call(6, Rect2(-14.4, z - (0.9 if z > -99.0 else 0.7), 28.8, 1.8 if z > -99.0 else 1.2), SHOP, 2.6)
	put.call(Vector3(-20.0, UP, -78.6)); put.call(Vector3(-9.0, UP, -72.8)); put.call(Vector3(-5.9, UP, -73.2), true); put.call(Vector3(-2.9, UP, -72.9), true)
	for q in _late: q[0].p = Vector3(0, -60, 0); q[1].disabled = true; _them.show_(q[0])


## They turn to what's still playing. When nothing is, they turn to you.
func _face() -> void:
	_them.attend(HEARD[stage] if stage < 4 else main.walker.position + Vector3(0, 1.6, 0), Callable(), 0.55 if stage < 4 else 0.8)
	if stage == 4: for q in _late: q[0].p = q[2]; q[1].disabled = false; q[0].yaw = atan2(q[2].x - main.walker.position.x, q[2].z - main.walker.position.z); q[0].head = 0.0; _them.show_(q[0])


# ---------------------------------------------------------------- coats

func _hang() -> void:
	var made_ := Real.read("coats") if FileAccess.file_exists("res://places/coats.real") else {}; var rng := RandomNumberGenerator.new(); rng.seed = 40
	for z in LOOPS:                      # each rail by itself: the far ones needn't be drawn
		var stuff_ := Kit.mat("coat", {"grain": Kit.grain(), "stuff": Real.stuff("stuff"), "stuff_relief": Real.stuff("stuff_relief"), "half_": HALF, "round_": ROUND}); var n := int(LONG / 0.44); _coats.append([z, stuff_, []])
		var kinds := [[], [], [], []]; for i in n: if rng.randf() > 0.10: kinds[[0, 1, 2, 3, 0, 2, 3][rng.randi() % 7]].append(Color(i * LONG / n + rng.randf_range(-0.08, 0.08), rng.randf(), z, rng.randf()))
		for k in 4:
			var m: Mesh = made_["coat%d" % k][0] if made_.has("coat%d" % k) else null; var l: Array = kinds[k]
			if not m: var bx := BoxMesh.new(); bx.size = Vector3(0.16, 1.15, 0.46); m = bx
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = l.size()
			for i in l.size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, SHOP + 2.0, 0))); mm.set_instance_custom_data(i, l[i])
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = stuff_; mi.custom_aabb = AABB(Vector3(-15, SHOP, z - 2.0), Vector3(30, 3, 4)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.add_to_group("part_store"); add_child(mi); _coats[-1][2].append(mi)


# ---------------------------------------------------------------- light and sound

## The lit front of a sign: green, and somebody white running out of it.
static func _face_of(p: Blocks) -> void:
	var w := Color(0.86, 1.0, 0.92); var g := Color(0.05, 0.62, 0.26); p.box(Vector3(0, 0, 0.030), Vector3(0.40, 0.205, 0.003), g, Blocks.LIT, 0.0, false, "Z")
	var bit := func(a: Vector2, c: Vector2, r: float) -> void: var d := (c - a).normalized() * r; var n := Vector2(-d.y, d.x); var k := [a - d * 0.6 - n, c + d * 0.6 - n, c + d * 0.6 + n, a - d * 0.6 + n].map(func(v: Vector2): return Vector3(v.x, v.y, 0.0325)); p.quad(k[0], k[1], k[2], k[3], w, Blocks.LIT)
	for q in [[Vector2(-0.062, 0.030), Vector2(-0.086, -0.022), 0.013], [Vector2(-0.086, -0.020), Vector2(-0.052, -0.040), 0.0095], [Vector2(-0.052, -0.040), Vector2(-0.066, -0.080), 0.008], [Vector2(-0.088, -0.022), Vector2(-0.112, -0.052), 0.0095], [Vector2(-0.112, -0.052), Vector2(-0.150, -0.050), 0.008], [Vector2(-0.062, 0.030), Vector2(-0.034, 0.006), 0.007], [Vector2(-0.034, 0.006), Vector2(-0.008, 0.020), 0.0065], [Vector2(-0.066, 0.032), Vector2(-0.100, 0.026), 0.007], [Vector2(-0.100, 0.026), Vector2(-0.114, 0.000), 0.0065]]: bit.call(q[0], q[1], q[2])
	for k in 8: var a := TAU * k / 8.0; var e := TAU * (k + 1) / 8.0; p.tri(Vector3(-0.048, 0.062, 0.0325), Vector3(-0.048 + cos(a) * 0.0165, 0.062 + sin(a) * 0.0165, 0.0325), Vector3(-0.048 + cos(e) * 0.0165, 0.062 + sin(e) * 0.0165, 0.0325), w, Blocks.LIT)
	bit.call(Vector2(0.050, 0.0), Vector2(0.120, 0.0), 0.010); p.tri(Vector3(0.112, -0.040, 0.0325), Vector3(0.166, 0.0, 0.0325), Vector3(0.112, 0.040, 0.0325), w, Blocks.LIT)


func _lamps() -> void:
	for q in SIGNS: b.here = Transform3D(Basis(Vector3.UP, q[1]), q[0]); var g := part(func(p: Blocks): p.put("exit_sign"); _face_of(p)); g.transform = b.here; b.here = Transform3D.IDENTITY; glow(q[0] + Vector3(sin(q[1]), 0, cos(q[1])) * 0.2, 1.5, GREEN_, 0.16)
	for q in BULBS: _halos.append([_baked_glow(q[0], q[2], DYES[q[1]], 0.0), q[1]])
	var f := 3.5; var c := around_(f, 5.9, lerpf(PARK, 0.0, (f - 0.36) / (TAU - 0.72))); for x in [-0.72, 0.72]: for z in [-2.3, 2.3]: _halos.append([_baked_glow(c + Basis(Vector3.UP, 0.55 - f) * Vector3(x, 0.72, z), 1.6, DYES[4], 0.0), 4])


func _near_lamps() -> void:
	var p: Vector3 = main.walker.position; var l := SIGNS.map(func(q): return [p.distance_squared_to(q[0]), Vector4(q[0].x + sin(q[1]) * 0.4, q[0].y, q[0].z + cos(q[1]) * 0.4, 1.0)]); l.sort_custom(func(x, y): return x[0] < y[0]); var v := l.map(func(q): return q[1])
	RenderingServer.global_shader_parameter_set("street_a", Projection(v[0], v[1], v[2], v[3])); RenderingServer.global_shader_parameter_set("street_b", Projection(v[4], v[5], v[6], v[7])); RenderingServer.global_shader_parameter_set("streets", 8.0); RenderingServer.global_shader_parameter_set("street_tint", GREEN_ * 0.05 * (1.0 - _black))


## Which part of it somewhere is in. (As in tools/bake/closing_.py, `part_of`: "" is the old hall.)
static func part_of(p: Vector3) -> String:
	if p.y < -0.55 and p.x < 30.2: return "park"
	if p.x > 29.9 and p.z > -10.0: return "ramp"
	if p.y > SHOP - 0.45 and p.y < SHOP + 4.3 and p.z < WN - 0.45 and p.x > -17.2: return "store"
	if p.y > UP - 0.45 and p.z < WN - 0.4 and p.x > 7.9: return "top"
	if p.z < WN - 0.45: return "stair"
	if p.z < -26.35: return "well"
	if p.x < -17.35: return "back"
	return "way" if p.x > 12.45 and p.y < 4.0 and p.z > 4.0 and p.z < 8.0 else ""


## What can be seen from where you are; the rest isn't drawn.
func _look_out(p: Vector3) -> void:
	var at := part_of(p + Vector3(0, 0.5, 0)); var s := {at: true}; var lookout := func(k: String, yes: bool) -> void: if yes: s[k] = true
	match at:
		"park": lookout.call("ramp", p.x > 14.0)
		"ramp": lookout.call("park", p.y < -1.2); lookout.call("way", p.y > -2.6); lookout.call("", p.y > -1.4)
		"way": lookout.call("ramp", true); lookout.call("", true)
		"": lookout.call("way", p.y < 3.0 and p.x > -6.0); lookout.call("back", p.y < 3.0 and p.x < -5.0); lookout.call("well", p.z < -4.0)
		"back": lookout.call("", p.z > 7.0 or p.z < -8.0)
		"well": lookout.call("", p.z > -47.0); lookout.call("store", p.y > 6.0); lookout.call("stair", p.y > 3.0)
		"store": lookout.call("well", p.z > -88.0); lookout.call("stair", p.x < -6.0 and p.z < -88.0)
		"stair": lookout.call("store", p.y < SHOP + 2.6); lookout.call("well", absf(p.x) < 7.0); lookout.call("top", p.x > -6.0)
		"top": lookout.call("stair", p.x < 17.0)
	if s.keys() == _seen.keys(): return
	_seen = s
	for k in ["park", "ramp", "way", "well", "back", "store", "stair", "top"]: get_tree().set_group("part_" + k, "visible", s.has(k))
	_blind.visible = not s.has("")
	for n in _nodes: if n is Node3D and not n.is_queued_for_deletion() and not n.get_groups().any(func(g): return String(g).begins_with("part_")): n.visible = s.has("")


func _exit_tree() -> void: RenderingServer.global_shader_parameter_set("streets", 0.0); RenderingServer.global_shader_parameter_set("street_tint", Vector3(1.0, 0.60, 0.26))


func _voice(n: String, at: Vector3, size: float, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); add_child(p); p.stream = main.sound._file(n); p.position = at; p.unit_size = size; p.volume_db = db; p.max_db = 0.0; p.attenuation_filter_cutoff_hz = 20500.0; if p.stream: p.stream.loop = true
	return p


func _sounds() -> void:
	for i in 4: var v := _voice("pa" if i < 3 else "record", HEARD[i], [7.0, 8.0, 6.0, 3.0][i], -1.0); v.play(); _voices.append(v)
	for e in _steps: if e.pace > 2.0: e.hum = _voice("escalator", e.at * Vector3(0, e.rise * 0.5, -e.run * 0.5), 3.0, -4.0); if e.go > 0.0: e.hum.play()


# ---------------------------------------------------------------- what happens

func tick(delta: float) -> void:
	_t += delta; var w: Walker = main.walker; var p := w.position; var dt := minf(delta, 0.05); if _after >= 0.0: _then(delta)
	var bad := 1.0 if hash(int(_t * 11.0)) % 53 > 1 else 0.3; dark = _black
	for i in 4: _on[i] = move_toward(_on[i], 1.0 if i >= stage and _black < 0.5 else 0.0, dt * 9.0)
	_on[4] = (1.0 if fposmod(_t, 1.15) < 0.55 else 0.0) * (1.0 - _black); _on[5] = move_toward(_on[5], 1.0 if finished else 0.0, dt * 0.6)
	Real.tell(look, "on2", Vector4(_on[0] * bad, _on[1], _on[2] * bad, 0.0)); Real.tell(look, "on3", Vector4(_on[3], _on[4], _on[5], 0.0)); _near_lamps(); for q in _halos: q[0].material_override.set_shader_parameter("strength", 0.42 * _on[q[1]] * (bad if q[1] in [0, 2] else 1.0))
	_sign.modulate = Color(1.0, 0.93, 0.80) * (0.05 + 0.95 * _on[2] * bad); _sign.modulate.a = 1.0; _look_out(p); _them.near(p, _seen)
	_pace = move_toward(_pace, 1.0 if stage < 3 else 0.0, dt * 0.8); _run = fposmod(_run + dt * 0.62 * _pace, LONG); 
	for c in _coats:
		var seen: bool = p.y > SHOP - 5.0 and p.y < SHOP + 3.0 and absf(p.z - c[0]) < 13.0; if seen: c[1].set_shader_parameter("run", _run); c[1].set_shader_parameter("you", p)
		for q in c[2]: q.visible = seen
	if stage < 4 and _after < 0.0: _disc.rotation.y -= dt * 2.1; _arm.rotation.y = PI - 0.69 + 0.012 * sin(_t * 2.1)
	var on_one := false
	for e in _steps:
		var to := 0.0 if stage >= e.till else 1.0; if e.go > 0.0 and to == 0.0 and e.hum: e.hum.pitch_scale = maxf(e.go, 0.1)
		e.go = move_toward(e.go, to, dt * 0.5); if e.hum and e.go <= 0.0 and e.hum.playing: e.hum.stop()
		e.t = fposmod(e.t + dt * e.go * e.pace / e.d.length(), 1.0); e.n.transform = e.at * Transform3D(Basis.IDENTITY, e.d * e.t); var q: Vector3 = e.in * p
		if e.go > 0.0 and absf(q.x) < 1.0 and q.z < 0.15 and q.z > -e.run + 0.1 and q.y > -q.z * e.rise / e.run - 0.5 and q.y < -q.z * e.rise / e.run + 0.9: w.position += e.at.basis * Vector3(0, 0, dt * e.go * e.pace * 0.86); on_one = true
	if on_one: _once("closing_steps")
	var among := p.y > SHOP - 0.5 and p.y < SHOP + 2.0 and p.z < -75.0 and p.z > -99.0; if among and LOOPS.any(func(z): return absf(absf(p.z - z) - ROUND) < 0.3 and absf(p.x) < HALF + 1.0):
		if w.velocity.length() > 0.3 and fposmod(_t, 0.55) < delta: main.sound.play("paper", -17.0, randf_range(0.45, 0.6))
		_once("closing_coats")
	if p.y > -0.5 and p.x < 11.0 and p.z > -26.0: _once("closing_faces")
	if p.x < -21.0 and p.y > -1.0 and p.y < 2.0: _once("closing_room")
	if p.z < -26.8 and p.y < 9.0: _once("closing_well")
	if absf(p.x) < 5.0 and p.y > UP - 0.5 and stage == 3: _once("closing_window")
	under = "wood" if p.y > UP - 0.5 and absf(p.x) < 5.0 and p.z > -76.0 else "stone"
	if finished and p.y > UP - 1.0 and p.z < -99.4: leave()


func _once(k: String) -> void: if not _said.has(k): _said[k] = true; main.ui.say(k, 0.6)


var _gone := false
func leave() -> void: if not _gone and not main.busy: _gone = true; main.home()
func breathed(n: int) -> void: if n == 2: main.ui.say("closing_sit")


func goal() -> Array: return ["g_closing", stage, 4] if not finished else ["g_closing_out"]


func next() -> Array:
	var p: Vector3 = main.walker.position
	if finished: return ["n_cl_arch", Vector3(19.0, UP + 1.6, -96.0)]
	if p.y < -1.0: return ["n_cl_up", Vector3(29.6, PARK + 1.6, 6.0)]
	if stage == 0:
		if p.x > 12.5: return ["n_cl_in", Vector3(11.0, 1.6, 6.0)]
		if p.x > -17.3: return ["n_cl_umb", Vector3(-17.2, 1.4, 12.0)]
		return ["n_cl_off", AT[0]]
	if stage == 1:
		if p.y < 4.0: return ["n_cl_esc", Vector3(4.4, 1.6, -6.4)]
		if p.z > -26.4: return ["n_cl_wall", Vector3(-9.0, 6.6, -26.2)]
		if p.y < 7.0: return ["n_cl_bridge", Vector3(-8.0, 6.4, -38.0)]
		return ["n_cl_isle", AT[1]]
	if stage == 2: return ["n_cl_shop", Vector3(14.0, 9.0, -54.0)] if p.y < SHOP - 0.5 else ["n_cl_coats", AT[2]]
	if p.y > UP - 0.6: return ["n_cl_needle", AT[3]]
	return ["n_cl_fire", Vector3(-17.0, SHOP + 1.4, -98.0)]
