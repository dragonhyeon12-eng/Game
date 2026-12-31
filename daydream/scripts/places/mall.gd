extends Plain
## 11, THE SHOPPING DISTRICT: the roof with the arches turns out to have a whole mall under it, three floors deep and asleep.
## Three bulbs, eight lamps. A lamp with a bulb in keeps one thing awake; take it out and that goes back to sleep.
## You can't shut yourself in: every shutter has a lamp on both sides, or another way round.

const W := 12.0                         # to the shop fronts
const HOLE := Vector2(6.0, 15.0)        # half the size of the drop in the middle
const L := 26.0
const F := [0.0, 5.0, 10.0]
const ROOF := 15.0
const STAFF := [Vector3(W, 8.02, 24.0), Vector3(W, 9.85, 20.9), Vector3(W, 11.90, 17.6)]          # the lamps down the back stairs
const PARK := -5.0
const CREAM := Color(0.95, 0.90, 0.85)
const PINK := Color(0.93, 0.76, 0.74)
const SAGE := Color(0.66, 0.76, 0.68)
const YELLOW := Color(0.96, 0.76, 0.28)
# which bays of the glass have no blind, and from where to where, gutter (0) to ridge (1). The same in tools/bake/mall.py.
const OPEN := [[1, 0.0, 1.0], [3, 0.0, 0.55], [5, 0.35, 1.0], [7, 0.0, 1.0], [8, 0.0, 0.42], [10, 0.0, 1.0], [12, 0.45, 1.0], [13, 0.0, 1.0], [15, 0.0, 0.62], [16, 0.0, 1.0]]
const AT := [Vector3(-2.3, 10, 15.9), Vector3(-7.0, 5, -7.7), Vector3(-7.0, 5, -10.3), Vector3(2.3, 5, -15.9), Vector3(6.9, 0, -5.4)]
var hand := 0
var shelf := [true, true, true]         # the ones that haven't been picked up
var lit := [false, false, false, false, false]
var inside := 0                         # in the lift
var _lamps: Array[Dictionary] = []
var _found: Array = []                  # the bulbs in the shops
var _held: Array = []
var _shut := {}                         # {n, k, to, bar}
var _steps: Array = []                  # the escalators
var _bolt: Node3D
var _bolted := true
var _car: Node3D
var _going := -1.0
var _t := 0.0
var _said := {}
var _part := 0                          # where you are, for what's worth drawing
var _above: Array = []                  # all that's over the car park


func build() -> void:
	var sun := Vector3(-0.72, 0.42, 0.55).normalized(); tune = "arches"; air = "mall"; under = "tile"; bed = 3; haze = Vector4(0.98, 0.80, 0.74, 0.0042); film = {"sat": 0.96, "bloom": 0.45, "key": 0.34}; lowest = -12.0
	# the evening, in at the glass: the plane of the sunny side of the roof, and the bays that are open
	var up := Vector3(12.0, 5.6, 0).normalized(); var n := Vector3(-up.y, up.x, 0); var foot := Vector3(-W, ROOF, 0); var v0 := foot.dot(up); var long := Vector2(12.0, 5.6).length(); var gaps := PackedVector4Array()
	for q in OPEN: gaps.append(Vector4(-L + (q[0] + 0.5) * 3.06, v0 + long * (q[1] + q[2]) * 0.5, 1.47, long * (q[2] - q[1]) * 0.5))
	beams = {"open_at": gaps, "opens": gaps.size(), "pane": Vector4(n.x, n.y, n.z, n.dot(foot)), "pane_u": Vector3(0, 0, 1), "pane_v": up, "air_lo": Vector3(-W, 0, -L), "air_hi": Vector3(W, 20.3, L), "beam": Vector4(1.0, 0.80, 0.55, 0.062), "sun_day": sun, "sun_late": sun}
	around = [Vector3(0, 7.4, -2.0), Vector3(-W, 0, -L), Vector3(W, 19.0, L)]
	light({"age": 0.30, "vary": 0.35, "to_key": Vector3(-0.50, 0.78, 0.36), "key": Vector3(0.36, 0.24, 0.15), "above": Vector3(0.80, 0.69, 0.71), "below": Vector3(0.70, 0.60, 0.59)}); sunny = Vector4(sun.x, sun.y, sun.z, 0.15)
	sky({"top": Vector3(0.45, 0.46, 0.64), "middle": Vector3(0.88, 0.69, 0.70), "low": Vector3(1.0, 0.79, 0.62), "sun": sun, "sun_colour": Vector3(1.0, 0.82, 0.60), "glow": 0.7, "wisp": Kit.grain(), "wisps": 0.75, "disc": 1.0, "hills": 0.02, "hill_near": Vector3(0.62, 0.46, 0.56), "hill_haze": Vector3(0.96, 0.72, 0.66)})
	motes = {"box": 8.0, "amount": 0.8, "colour": Vector3(1.0, 0.90, 0.76)}; bounds = Rect2(-19.0, -26.0, 49.0, 69.4); start = Vector3(0, ROOF + 0.03, 39.5); garden.light = Color(1.0, 0.92, 0.88)
	hand = int(noted("hand", 0)); inside = int(noted("inside", 0)); shelf = Array(noted("shelf", shelf)).map(func(v): return bool(v)); lit = Array(noted("lit", lit)).map(func(v): return bool(v)); _bolted = bool(noted("bolted", true))
	_roof(); _floors(); _shops(); _stairs(); _lift(); _park(); _sockets(); _above = b.done(self, look).filter(func(n): return not n.is_in_group("part_under") and not n.is_in_group("part_shaft") and not n.is_in_group("part_roof")); _bulbs(); words(); _wake(true)
	main.ui.say("mall_0", 4.0)


# ---------------------------------------------------------------- the building

func _roof() -> void:
	var z0 := L + 0.4; var warm := Color(0.95, 0.83, 0.76)
	b.span(Vector3(-W, ROOF - 0.4, L), Vector3(W, ROOF, 44.0), Color(0.90, 0.80, 0.74), Blocks.SLAB)
	for q in [[Vector3(-W, ROOF, 43.6), Vector3(W, ROOF + 1.1, 44.0)], [Vector3(-W, ROOF, z0), Vector3(-W + 0.4, ROOF + 1.1, 43.6)], [Vector3(W - 0.4, ROOF, z0), Vector3(W, ROOF + 1.1, 43.6)]]: b.span(q[0], q[1], warm, Blocks.PLAIN); b.span(q[0] + Vector3(-0.06, 1.1, -0.06), q[1] + Vector3(0.06, 0.10, 0.06), CREAM, Blocks.PLAIN, false); b.bar(q[0], q[1] + Vector3(0, 2.0, 0))
	# the arches: the middle one goes somewhere
	b.wall(Vector3(-W, 0, L + 0.2), Vector3(W, 0, L + 0.2), 0.0, ROOF, 0.4, CREAM, Blocks.PLAIN)
	b.wall(Vector3(-W, 0, L + 0.2), Vector3(W, 0, L + 0.2), ROOF, ROOF + 6.0, 0.4, warm, Blocks.PLAIN, [[W - 1.5, W + 1.5, ROOF, ROOF + 3.2]])
	for x in [-6.0, 0.0, 6.0]:
		b.here = Transform3D(Basis.IDENTITY, Vector3(x, ROOF + 1.7, L + 0.2)); b.arch(Vector3.ZERO, 1.5, 1.86, -0.24 if x == 0.0 else 0.0, 0.30, CREAM, Blocks.PLAIN, 0.0, PI, 18)
		for s in [-1, 1]: b.span(Vector3(s * 1.5 if s > 0 else -1.86, -1.7, 0.0), Vector3(1.86 if s > 0 else -1.5, 0.0, 0.30), CREAM, Blocks.PLAIN)
		if x != 0.0:
			for k in 18: var a := PI * k / 18; var c := PI * (k + 1) / 18; b.tri(Vector3(0, 0, 0.21), Vector3(cos(a), sin(a), 0) * 1.5 + Vector3(0, 0, 0.21), Vector3(cos(c), sin(c), 0) * 1.5 + Vector3(0, 0, 0.21), Color(0.72, 0.52, 0.58))
			b.box(Vector3(0, -0.85, 0.205), Vector3(3.0, 1.7, 0.02), Color(0.72, 0.52, 0.58), Blocks.PLAIN, 0.0, false, "Z")
		else:                            # (the corners over the middle one)
			for s in [-1, 1]:
				for k in 9:
					var a := PI * 0.5 * k / 9; var c := PI * 0.5 * (k + 1) / 9; var p := Vector3(s * cos(a) * 1.5, sin(a) * 1.5, 0); var q := Vector3(s * cos(c) * 1.5, sin(c) * 1.5, 0); var o := Vector3(s * 1.5, 1.5, 0)
					# both faces
					for z in [0.2, -0.2]:
						var e := Vector3(0, 0, z)
						if (s > 0) == (z > 0): b.tri(p + e, o + e, q + e, warm)
						else: b.tri(o + e, p + e, q + e, warm)
		b.here = Transform3D.IDENTITY
	for x in [-9.0, 9.0]: b.box(Vector3(x, ROOF + 0.35, 34.0), Vector3(1.6, 0.7, 5.0), CREAM, Blocks.PLAIN); sow([[Vector3(x, ROOF + 0.67, 34.0), Vector2(0.7, 2.4)]], 34.0, 0.5, int(x) + 20, 1.1)
	b.box(Vector3(-5.6, ROOF + 0.44, 40.6), Vector3(2.0, 0.08, 0.5), Color(0.80, 0.60, 0.42), Blocks.BOARD); for x in [-6.4, -4.8]: b.box(Vector3(x, ROOF + 0.2, 40.6), Vector3(0.1, 0.40, 0.42), CREAM, Blocks.PLAIN, 0.0, false)
	seat(Vector3(-5.6, ROOF + 1.16, 40.6), 0.25, Vector3(-5.6, ROOF + 0.02, 39.7), 1.6, 0.06)
	# the glass, or where it was: only the frame of it, and all that evening
	var bone := Color(0.97, 0.94, 0.92); var ridge := 20.6; var eave := 15.0
	for i in 18: var z := -L + i * 3.06; for s in [-1, 1]: b.post(Vector3(s * W, eave, z), Vector3(0, ridge, z), 0.07, bone, Blocks.PLAIN, 6, -1.0, false, false)
	for k in 6: var t := k / 6.0; for s in [-1, 1]: b.post(Vector3(s * W * (1.0 - t), lerpf(eave, ridge, t), -L), Vector3(s * W * (1.0 - t), lerpf(eave, ridge, t), L), 0.05, bone, Blocks.PLAIN, 6, -1.0, false, false)
	b.post(Vector3(0, ridge, -L), Vector3(0, ridge, L), 0.12, bone, Blocks.PLAIN, 8); b.wall(Vector3(-W, 0, -L - 0.2), Vector3(W, 0, -L - 0.2), 0.0, eave, 0.4, CREAM, Blocks.PLAIN)
	for i in 5: var x := -W + i * 6.0; b.post(Vector3(x, eave, -L), Vector3(x, lerpf(ridge, eave, absf(x) / W), -L), 0.06, bone, Blocks.PLAIN, 6)


func _slab(x0: float, x1: float, z0: float, z1: float, y: float) -> void: b.span(Vector3(x0, y - 0.4, z0), Vector3(x1, y, z1), Color(0.93, 0.88, 0.84), Blocks.SLAB)


## A glass edge between two points, at y. Nobody falls off anything here.
func _rail(a: Vector3, e: Vector3) -> void:
	var d := (e - a).normalized(); var n := Vector3(-d.z, 0, d.x) * 0.03; var lo := a.min(e) - n.abs(); var hi := a.max(e) + n.abs(); b.span(lo + Vector3(0, 0.06, 0), hi + Vector3(0, 1.02, 0), Color(0.86, 0.90, 0.90), Blocks.GLASS, false); b.span(lo - n.abs() + Vector3(0, 1.02, 0), hi + n.abs() + Vector3(0, 1.10, 0), Color(0.80, 0.66, 0.52), Blocks.METAL, false); b.bar(lo, hi + Vector3(0, 2.7, 0))


func _floors() -> void:
	b.span(Vector3(-W, -0.4, -L), Vector3(W, 0, L), Color(0.93, 0.88, 0.84), Blocks.SLAB)
	for f in [1, 2]:
		var y: float = F[f]; _slab(-W, -HOLE.x, -L, L, y); _slab(-HOLE.x, HOLE.x, HOLE.y, L, y); _slab(-HOLE.x, HOLE.x, -L, -HOLE.y, y)
		if f == 2: _slab(HOLE.x, 9.8, -L, L, y); _slab(9.8, W, -L, 16.9, y)
		else: _slab(HOLE.x, W, -L, L, y)
		var x := HOLE.x; var z := HOLE.y                # (with gaps for the escalators)
		_rail(Vector3(x, y, -z), Vector3(x, y, z))
		if f == 2: _rail(Vector3(-x, y, -z), Vector3(-x, y, z)); _rail(Vector3(-x, y, -z), Vector3(x, y, -z)); _rail(Vector3(-x, y, z), Vector3(-5.6, y, z)); _rail(Vector3(-3.2, y, z), Vector3(x, y, z))
		else:
			_rail(Vector3(-x, y, -z), Vector3(-x, y, 0)); _rail(Vector3(-x, y, 6.4), Vector3(-x, y, z)); _rail(Vector3(-x, y, z), Vector3(x, y, z)); _rail(Vector3(-x, y, -z), Vector3(3.2, y, -z)); _rail(Vector3(5.6, y, -z), Vector3(x, y, -z))
			_slab(-x, -2.8, 0.0, 6.4, y); _rail(Vector3(-2.8, y, 0), Vector3(-2.8, y, 6.4)); _rail(Vector3(-x, y, 0), Vector3(-2.8, y, 0)); _rail(Vector3(-3.2, y, 6.4), Vector3(-2.8, y, 6.4)); _rail(Vector3(-x, y, 6.4), Vector3(-5.6, y, 6.4))
	# up at this end there's nothing but a wall somebody painted
	b.span(Vector3(-W, F[1], HOLE.y - 0.12), Vector3(-HOLE.x, F[2] - 0.4, HOLE.y + 0.12), PINK, Blocks.PLAIN); b.span(Vector3(-W + 0.6, F[1] + 0.8, HOLE.y - 0.14), Vector3(-HOLE.x - 0.6, F[1] + 3.6, HOLE.y - 0.12), CREAM, Blocks.PLAIN, false)
	picture(Vector3(-9.0, F[1] + 2.2, HOLE.y - 0.16), PI, 2.0, 6, "train_cards", false)
	for q in [[Vector3(0, 0, 4.0), 2.4], [Vector3(-9.0, 5, -20.5), 1.4], [Vector3(9.0, 5, 6.0), 1.0], [Vector3(8.6, 10, -6.0), 1.0], [Vector3(-8.6, 10, 5.0), 1.0], [Vector3(0, 10, -21.0), 1.8], [Vector3(8.5, 0, 17), 1.4], [Vector3(-5.0, 0, -15.0), 1.6]]:          # planters
		var c: Vector3 = q[0]; var r: float = q[1]; b.post(c, c + Vector3(0, 0.52, 0), r, CREAM, Blocks.PLAIN, 24, r * 1.06); b.post(c + Vector3(0, 0.50, 0), c + Vector3(0, 0.53, 0), r * 0.92, Color(0.36, 0.44, 0.20), Blocks.GRASS, 24); b.bar(c - Vector3(r * 0.8, 0, r * 0.8), c + Vector3(r * 0.8, 0.52, r * 0.8)); sow([[c + Vector3(0, 0.49, 0), Vector2(r * 0.62, r * 0.62)]], 40.0, 0.45, int(c.x * 7 + c.z), 1.25)
	for q in [[Vector3(8.6, 10, 2.0), PI * 0.5], [Vector3(-9.0, 10, -8.0), -PI * 0.5], [Vector3(8.8, 5, -4.0), PI * 0.5], [Vector3(-9.0, 5, 11.0), -PI * 0.5], [Vector3(3.4, 0, 8.0), 0.9], [Vector3(-7.8, 0, 9.0), -1.3]]:          # somewhere to wait
		var c: Vector3 = q[0]; b.here = Transform3D(Basis(Vector3.UP, q[1]), c); b.box(Vector3(0, 0.44, 0), Vector3(1.9, 0.10, 0.52), Color(0.80, 0.60, 0.42), Blocks.BOARD); b.box(Vector3(0, 0.20, 0), Vector3(1.6, 0.40, 0.40), CREAM, Blocks.PLAIN, 0.0, false); b.here = Transform3D.IDENTITY
		seat(c + Vector3(0, 1.16, 0), q[1], c + Basis(Vector3.UP, q[1]) * Vector3(0, 0.02, -0.85), 1.6)


## A shop front, 6 m of it. how: 0 shut, 1 half shut, 2 open. `sign_`: which name.
func _unit(y: float, s: float, z: float, how: int, sign_: int, c: Color) -> void:
	var was := b.here; b.here = Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * W, y, z)); var metal := Color(0.80, 0.78, 0.78)
	for x in [-2.85, 2.85]: b.box(Vector3(x, 2.3, 0.0), Vector3(0.30, 4.6, 0.36), CREAM, Blocks.PLAIN, 0.0, false)
	b.span(Vector3(-2.7, 3.2, -0.12), Vector3(2.7, 4.6, 0.0), c, Blocks.PLAIN, false); b.box(Vector3(0, 3.88, 0.05), Vector3(4.4, 0.86, 0.10), Color(1.0, 0.97, 0.92), Blocks.PLAIN, 0.0, false); b.box(Vector3(0, 3.24, 0.10), Vector3(5.4, 0.14, 0.30), metal, Blocks.METAL, 0.0, false)
	var low: float = [0.0, 1.05 + 0.5 * absf(sin(z * 3.0 + y)), 2.75][how]; b.span(Vector3(-2.7, low, -0.06), Vector3(2.7, 3.2, -0.01), metal, Blocks.PLANK, false); b.span(Vector3(-2.7, low, -0.08), Vector3(2.7, low + 0.10, 0.02), metal.darkened(0.2), Blocks.METAL, false)
	if how < 2: b.bar(Vector3(-3.0, 0, -0.3), Vector3(3.0, 4.6, 0.0))
	if how > 0:
		var warm := Color(0.96, 0.88, 0.80) if how == 2 else Color(0.58, 0.48, 0.50); b.span(Vector3(-2.9, -0.3, -5.2), Vector3(2.9, 0.0, 0.0), Color(0.80, 0.66, 0.52) if how == 2 else Color(0.46, 0.40, 0.42), Blocks.BOARD, true, "Y")
		b.span(Vector3(-2.9, 0, -5.4), Vector3(2.9, 3.6, -5.2), warm, Blocks.PLAIN); for x in [-1, 1]: b.span(Vector3(x * 2.9 - 0.1, 0, -5.2), Vector3(x * 2.9 + 0.1, 3.6, -0.1), warm, Blocks.PLAIN)
		b.span(Vector3(-2.9, 3.5, -5.2), Vector3(2.9, 3.6, -0.1), warm, Blocks.PLAIN, false, "y")
		if how == 2: b.box(Vector3(0, 3.47, -2.6), Vector3(3.6, 0.04, 0.3), Color(1.0, 0.95, 0.84), Blocks.LIT, 0.0, false)
	b.here = was; var out := Vector3(-s, 0, 0); label(Vector3(s * W, y + 3.88, z) + out * 0.115, -s * PI * 0.5, "", 0.50, Color(0.36, 0.24, 0.30), 4.0, "s_free" if sign_ == 0 else "s_%d" % sign_)


## A shelf along the back of an open shop, in its own terms (x along it).
func _stand(at: Vector3, wide: float, high: float) -> void: b.box(at + Vector3(0, high * 0.5, 0), Vector3(wide, high, 0.6), Color(0.86, 0.72, 0.58), Blocks.BOARD); b.box(at + Vector3(0, high + 0.02, 0), Vector3(wide + 0.1, 0.05, 0.7), CREAM, Blocks.PLAIN, 0.0, false)


func _in_shop(y: float, s: float, z: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * W, y, z))


func _shops() -> void:
	var tones := [PINK, SAGE, Color(0.90, 0.80, 0.62), Color(0.72, 0.76, 0.86), Color(0.90, 0.72, 0.64)]; var i := 0
	# [floor, side, which along] -> [how, name]
	var known := {Vector3i(2, 1, 1): [2, 1], Vector3i(2, -1, 0): [2, 2], Vector3i(2, 1, 4): [2, 3], Vector3i(1, -1, 3): [2, 4], Vector3i(1, 1, 1): [2, 0], Vector3i(0, 1, 3): [2, 7], Vector3i(0, -1, 4): [2, 9], Vector3i(0, 1, 0): [1, 8], Vector3i(1, 1, 3): [1, 6]}
	for f in 3: for s in [-1, 1]: for u in 5:
		if f == 0 and s < 0 and u == 2: continue             # (the lift)
		var k: Array = known.get(Vector3i(f, s, u), [1 if (f * 5 + u * 3 + s) % 4 == 1 else 0, 1 + (i * 4 + 4) % 9]); _unit(F[f], s, -12.0 + u * 6.0, k[0], k[1], tones[(i * 2 + f) % 5]); i += 1
	for f in 3: for s in [-1, 1]:        # plain wall past the last of them
		for q in [[-L, -15.0], [15.0, L]]: b.span(Vector3(s * W - (0.0 if s > 0 else 0.3), F[f], q[0]), Vector3(s * W + (0.3 if s > 0 else 0.0), F[f] + 5.0, q[1]), CREAM, Blocks.PLAIN)
		if f > 0: b.span(Vector3(s * W - 0.05, F[f] - 0.4, -15.0), Vector3(s * W + 0.3, F[f], 15.0), CREAM, Blocks.PLAIN, false)
	for s in [-1, 1]: b.span(Vector3(s * W - 0.05, 14.6, -L), Vector3(s * W + 0.3, 15.2, L), CREAM, Blocks.PLAIN, false)
	# LAMPS
	b.here = _in_shop(F[2], 1, -6.0); _stand(Vector3(0, 0, -4.6), 4.6, 0.9)
	for k in 6: var x := -2.0 + k * 0.8; if k != 3: b.post(Vector3(x, 0.94, -4.6), Vector3(x, 1.35, -4.6), 0.03, Color(0.80, 0.66, 0.44), Blocks.METAL, 8); b.post(Vector3(x, 1.30, -4.6), Vector3(x, 1.60, -4.6), 0.22, tones[k % 5], Blocks.PLAIN, 14, 0.12)
	for k in 5: var p := Vector3(-2.0 + k * 1.0, 2.5 + 0.3 * sin(k * 2.0), -2.6 - (k % 2)); b.post(p, Vector3(p.x, 3.5, p.z), 0.012, Color(0.4, 0.36, 0.38), Blocks.PLAIN, 5); b.lump(p, Vector3(0.20, 0.20, 0.20), Color(0.98, 0.94, 0.88), Blocks.PLAIN, 0.0, 7, 12)
	# PILLOWS
	b.here = _in_shop(F[2], -1, -12.0); _stand(Vector3(-0.8, 0, -4.5), 3.4, 0.5)
	for k in 11: b.lump(Vector3(-2.2 + (k % 4) * 0.92, 0.66 + (k / 4) * 0.24, -4.5 + 0.06 * sin(k * 5.0)), Vector3(0.40, 0.14, 0.28), tones[k % 5].lightened(0.35), Blocks.PLAIN, 0.0, 6, 10)
	_stand(Vector3(1.9, 0, -2.2), 0.9, 0.9)
	for k in 4: b.lump(Vector3(-1.4 + k * 0.5, 0.16, -1.6 - (k % 2) * 0.6), Vector3(0.44, 0.16, 0.34), tones[(k + 2) % 5].lightened(0.3), Blocks.PLAIN, 0.0, 6, 10)
	# CLOUDS
	b.here = _in_shop(F[2], 1, 12.0); _stand(Vector3(0.6, 0, -4.6), 2.2, 0.8)
	for k in 5: var p := Vector3(-1.9 + k * 0.95, 1.9 + 0.5 * sin(k * 2.3), -3.0 - (k % 2) * 0.9); b.post(p, Vector3(p.x, 3.5, p.z), 0.008, Color(0.8, 0.78, 0.8), Blocks.PLAIN, 4); for j in 5: b.lump(p + Vector3(cos(j * 1.4) * 0.26, 0.06 * sin(j * 2.0), sin(j * 1.4) * 0.12), Vector3(0.24, 0.17, 0.18), Color(1.0, 0.98, 0.99), Blocks.PLAIN, 0.0, 6, 9)
	# TEA
	b.here = _in_shop(F[1], -1, 6.0); _stand(Vector3(0, 0, -4.6), 4.6, 0.9); _stand(Vector3(0, 0, -2.4), 1.6, 0.86)
	for k in 7: b.post(Vector3(-2.0 + k * 0.66, 0.94, -4.6), Vector3(-2.0 + k * 0.66, 1.22, -4.6), 0.12, tones[k % 5], Blocks.PLAIN, 12); b.post(Vector3(-2.0 + k * 0.66, 1.22, -4.6), Vector3(-2.0 + k * 0.66, 1.27, -4.6), 0.13, Color(0.78, 0.66, 0.50), Blocks.METAL, 12)
	var pot := prop("pot"); pot.transform = b.here * Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.2, 0.905, -2.4)); for k in 2: var c := prop("cup"); c.transform = b.here * Transform3D(Basis.IDENTITY, Vector3(0.25 + k * 0.24, 0.905, -2.3 - k * 0.14))
	# SEEDS: they didn't stay in the packets
	b.here = _in_shop(F[0], 1, 6.0); _stand(Vector3(0, 0, -4.6), 4.6, 0.9); for k in 12: b.box(Vector3(-2.0 + k * 0.36, 1.08, -4.55), Vector3(0.22, 0.30, 0.03), tones[k % 5], Blocks.PLAIN, 0.0, false, "xXyYzZ", Vector3(-0.2, 0, 0))
	sow([[Vector3(W + 2.4, 0.01, 6.0), Vector2(1.9, 2.3)]], 26.0, 0.8, 6, 1.5)
	# UMBRELLAS, all open, all on the ceiling
	b.here = _in_shop(F[0], -1, 12.0)
	for k in 6:
		var p := Vector3(-1.9 + (k % 3) * 1.9, 2.55 + 0.15 * sin(k * 2.0), -1.5 - (k / 3) * 2.0); b.post(p, p + Vector3(0, 0.95, 0), 0.015, Color(0.5, 0.42, 0.40), Blocks.PLAIN, 5)
		for j in 8: var a := TAU * j / 8; var c := TAU * (j + 1) / 8; var q := p + Vector3(cos(a) * 0.8, 0.10, sin(a) * 0.8); var r := p + Vector3(cos(c) * 0.8, 0.10, sin(c) * 0.8); var top := p + Vector3(0, 0.42, 0); var col: Color = tones[(k + (j % 2) * 2) % 5]; b.tri(r, q, top, col); b.tri(q, r, top, col.darkened(0.18))
	b.here = Transform3D.IDENTITY; _free()


## The secret: a shop that only sells things you've already had.
func _free() -> void:
	b.here = _in_shop(F[1], 1, -6.0); _stand(Vector3(0, 0, -4.6), 4.6, 0.8); _stand(Vector3(-2.1, 0, -2.4), 0.9, 0.8); _stand(Vector3(2.0, 0, -1.6), 1.0, 0.95); b.box(Vector3(2.0, 1.12, -1.6), Vector3(0.42, 0.26, 0.36), Color(0.44, 0.46, 0.52), Blocks.METAL, 0.0, false); b.box(Vector3(1.9, 1.34, -1.62), Vector3(0.04, 0.18, 0.40), Color(0.20, 0.26, 0.24), Blocks.PLAIN, 0.0, false)
	for q in [["boat", Vector3(-1.7, 0.86, -4.6), 1.6, 0.5], ["cup", Vector3(-0.7, 0.86, -4.5), 1.4, 0.0], ["pot", Vector3(-0.25, 0.86, -4.6), 1.3, 0.6], ["bird", Vector3(0.7, 0.86, -4.5), 2.6, 2.6], ["bird", Vector3(1.05, 0.86, -4.7), 2.6, 3.6], ["kite", Vector3(1.75, 1.55, -4.9), 1.2, 0.0]]:
		var n := prop(q[0]); n.transform = b.here * Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[2]), q[1])
	b.lump(Vector3(-2.1, 0.94, -2.4), Vector3(0.34, 0.12, 0.26), Color(0.98, 0.96, 0.94), Blocks.PLAIN, 0.0, 6, 10); for k in 3: b.post(Vector3(-2.35 + k * 0.1, 0.10 + k * 0.14, -1.7), Vector3(-1.75 + k * 0.1, 0.10 + k * 0.14, -1.7), 0.09, [Color(0.98, 0.98, 0.97), Color(0.80, 0.90, 0.92), Color(0.98, 0.88, 0.84)][k], Blocks.PLAIN, 12)
	var at := b.here * Vector3(0, 0.9, -4.4); b.here = Transform3D.IDENTITY; glow(at + Vector3(0, 1.0, 0), 3.0, Vector3(1.0, 0.86, 0.62), 0.22)
	spot(at + Vector3(0, 0.2, 0), 2.2, "keep_it", func(): _said["kept"] = true; main.sound.play("paper", -8.0); for i in 4: main.sound.note(i * 2, "bell", -13.0), func(): return not _said.has("kept"))


# ---------------------------------------------------------------- up and down

## One escalator from `top` to `foot` (both on their floors). It only looks like steps: they slide one step and start again.
func _escalator(top: Vector3, foot: Vector3) -> void:
	var d := foot - top; var s := signf(d.z); var run := absf(d.z); var n := 24; var rise := -d.y / n; var deep := run / n; var steel := Color(0.72, 0.72, 0.74)
	b.solid = true; var keep := b.here
	for e in [-1.05, 1.05]:
		var a := top + Vector3(e, -0.40, 0); var c := foot + Vector3(e, -0.40, 0); var h := Vector3(0, 1.32, 0); var t := Vector3(0.05, 0, 0)
		for g in [1, -1]:
			var p: Vector3 = a + t * g; var q: Vector3 = c + t * g
			if (g > 0) == (s > 0.0): b.quad(q, p, p + h, q + h, SAGE.lightened(0.2), Blocks.PLAIN)
			else: b.quad(p, q, q + h, p + h, SAGE.lightened(0.2), Blocks.PLAIN)
		b.post(a + h, c + h, 0.055, Color(0.30, 0.28, 0.32), Blocks.PLAIN, 8); b.bar(Vector3(top.x + e - 0.06, foot.y, minf(top.z, foot.z)), Vector3(top.x + e + 0.06, top.y + 2.7, maxf(top.z, foot.z)))
	# underneath
	var ul := top + Vector3(-1.05, -0.42, 0); var ur := top + Vector3(1.05, -0.42, 0); var fl := foot + Vector3(-1.05, -0.42, 0); var fr := foot + Vector3(1.05, -0.42, 0)
	if s > 0.0: b.quad(ul, ur, fr, fl, CREAM.darkened(0.1), Blocks.PLAIN)
	else: b.quad(ur, ul, fl, fr, CREAM.darkened(0.1), Blocks.PLAIN)
	for k in 5: b.bar(Vector3(top.x - 1.0, foot.y - 0.1, minf(foot.z - s * run * k / 5.0, foot.z - s * run * (k + 1) / 5.0)), Vector3(top.x + 1.0, foot.y + 5.0 * k / 5.0 - 0.02, maxf(foot.z - s * run * k / 5.0, foot.z - s * run * (k + 1) / 5.0)))
	b.ramp(foot, top, 2.0); b.here = keep
	var m := part(func(p: Blocks):
		for i in range(-1, n + 1):
			var y := top.y - rise * (i + 1); var z := top.z + s * deep * (i + 0.5); p.box(Vector3(top.x, y - 0.16, z), Vector3(2.0, 0.32, deep), steel.darkened(0.06 * (i & 1)), Blocks.METAL, 0.0, false, "YZz"); p.box(Vector3(top.x, y + 0.002, z + s * deep * 0.46), Vector3(2.0, 0.006, 0.03), YELLOW, Blocks.PLAIN, 0.0, false, "Y"))
	_steps.append({"n": m, "d": Vector3(0, -rise, s * deep), "x": top.x, "z0": minf(top.z, foot.z), "z1": maxf(top.z, foot.z), "y0": foot.y, "y1": top.y, "s": s, "go": 0.0, "t": 0.0})
	for q in [[top, -1.0], [foot, 1.0]]: b.box(q[0] + Vector3(0, 0.006, q[1] * s * 0.55), Vector3(2.0, 0.012, 1.1), steel.darkened(0.12), Blocks.METAL, 0.0, false, "YxXzZ")


## A roller shutter that can move. From `a` to `e` on a floor, `high`.
func _roller(name_: String, a: Vector3, e: Vector3, high: float) -> void:
	var long := a.distance_to(e); var turn := atan2(-(e.z - a.z), e.x - a.x); var n := part(func(p: Blocks): p.span(Vector3(0, 0, -0.03), Vector3(long, high, 0.03), Color(0.80, 0.78, 0.78), Blocks.PLANK, false); p.span(Vector3(0, 0, -0.05), Vector3(long, 0.12, 0.05), YELLOW, Blocks.METAL, false))
	n.position = a; n.rotation.y = turn; var bar := StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(long, high + 1.0, 0.16); c.shape = sh; bar.add_child(c); bar.position = (a + e) * 0.5 + Vector3(0, (high + 1.0) * 0.5, 0); bar.rotation.y = turn; add_child(bar)
	b.here = Transform3D(Basis(Vector3.UP, turn), a); b.box(Vector3(long * 0.5, high + 0.16, 0), Vector3(long + 0.2, 0.36, 0.34), CREAM, Blocks.PLAIN, 0.0, false); for x in [-0.05, long + 0.05]: b.box(Vector3(x, (high + 0.3) * 0.5, 0), Vector3(0.12, high + 0.3, 0.18), CREAM, Blocks.PLAIN, 0.0, false)
	b.here = Transform3D.IDENTITY; _shut[name_] = {"n": n, "k": 0.0, "to": 0.0, "bar": bar, "high": high, "y": a.y}


func _stairs() -> void:
	var stone := Color(0.92, 0.84, 0.78); b.stairs(Vector3(0, F[2], 17.6), Vector3(0, ROOF, L), 3.0, stone, Blocks.SLAB)          # from the arch
	for s in [-1, 1]: b.post(Vector3(s * 1.5, F[2] + 1.0, 17.6), Vector3(s * 1.5, ROOF + 1.0, L), 0.04, Color(0.80, 0.66, 0.52), Blocks.METAL, 8); for k in 6: var p := Vector3(s * 1.5, F[2], 17.6).lerp(Vector3(s * 1.5, ROOF, L), k / 5.0); b.post(p, p + Vector3(0, 1.0, 0), 0.025, Color(0.80, 0.66, 0.52), Blocks.METAL, 6); b.bar(Vector3(s * 1.55 - 0.05, F[2], 17.8), Vector3(s * 1.55 + 0.05, ROOF + 3.0, L))
	_escalator(Vector3(-4.4, F[2], HOLE.y), Vector3(-4.4, F[1], 6.4)); _escalator(Vector3(4.4, F[1], -HOLE.y), Vector3(4.4, F[0], -6.4))
	_roller("first", Vector3(-5.6, F[2], HOLE.y + 0.1), Vector3(-3.2, F[2], HOLE.y + 0.1), 2.6); _roller("second", Vector3(3.2, F[1], -HOLE.y - 0.1), Vector3(5.6, F[1], -HOLE.y - 0.1), 2.6); _roller("across", Vector3(-W, F[1], -9.0), Vector3(-HOLE.x, F[1], -9.0), 3.0)
	b.span(Vector3(-W, F[1] + 3.3, -9.17), Vector3(-HOLE.x, F[2] - 0.4, -8.83), CREAM, Blocks.PLAIN, false)
	# back up, behind a door that's bolted on this side
	b.stairs(Vector3(10.9, F[1], 25.4), Vector3(10.9, F[2], 16.9), 2.2, stone, Blocks.SLAB); b.span(Vector3(9.5, F[2], 16.9), Vector3(9.8, F[2] + 3.0, L), CREAM, Blocks.PLAIN); b.wall(Vector3(9.5, 0, 16.8), Vector3(W, 0, 16.8), F[2], F[2] + 3.0, 0.2, CREAM, Blocks.PLAIN, [[0.8, 2.0, F[2], F[2] + 2.1]]); b.span(Vector3(9.5, F[2] + 3.0, 16.7), Vector3(W, F[2] + 3.12, L), CREAM, Blocks.PLAIN, false)
	b.span(Vector3(9.6, F[1], 16.7), Vector3(9.8, F[2] - 0.4, 24.0), CREAM, Blocks.PLAIN); b.span(Vector3(9.8, F[1], 16.6), Vector3(W, F[2] - 0.4, 16.8), CREAM, Blocks.PLAIN)
	for q in STAFF: b.lump(q - Vector3(0.05, 0, 0), Vector3(0.07, 0.10, 0.17), Color(1.0, 0.95, 0.84), Blocks.LIT, 0.0, 8, 14); glow(q - Vector3(0.12, 0, 0), 1.5, Vector3(1.0, 0.88, 0.70), 0.20)
	_bolt = part(func(p: Blocks): p.box(Vector3(0.6, 1.05, 0), Vector3(1.2, 2.1, 0.07), SAGE, Blocks.PLAIN, 0.0, false); p.box(Vector3(1.0, 1.05, 0.06), Vector3(0.40, 0.07, 0.05), Color(0.44, 0.44, 0.48), Blocks.METAL, 0.0, false); p.box(Vector3(1.0, 1.05, -0.06), Vector3(0.05, 0.20, 0.05), Color(0.80, 0.66, 0.44), Blocks.METAL, 0.0, false)); _bolt.position = Vector3(10.3, F[2], 16.8); var bar := StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.2, 2.3, 0.2); c.shape = sh; bar.add_child(c); bar.position = Vector3(10.9, F[2] + 1.15, 16.8); add_child(bar); _bolt.set_meta("bar", bar)
	if not _bolted: _unbolt(true)
	spot(Vector3(10.9, F[2] + 1.1, 16.95), 2.3, "unbolt", _unbolt, func(): return _bolted and main.walker.position.z > 16.8)
	b.box(Vector3(9.55, F[1] + 2.6, 25.0), Vector3(0.08, 0.5, 1.4), SAGE, Blocks.PLAIN, 0.0, false); b.box(Vector3(9.5, F[1] + 2.6, 25.0), Vector3(0.02, 0.10, 0.7), Color(1, 1, 1), Blocks.LIT, 0.0, false); b.box(Vector3(9.5, F[1] + 2.68, 24.72), Vector3(0.02, 0.09, 0.26), Color(1, 1, 1), Blocks.LIT, 0.0, false, "xXyYzZ", Vector3(0.75, 0, 0)); b.box(Vector3(9.5, F[1] + 2.52, 24.72), Vector3(0.02, 0.09, 0.26), Color(1, 1, 1), Blocks.LIT, 0.0, false, "xXyYzZ", Vector3(-0.75, 0, 0))


func _unbolt(now := false) -> void:
	_bolted = false; _bolt.get_meta("bar").collision_layer = 0
	moves(_bolt, Vector3(1.2, 2.1, 0.08), Vector3(0.6, 1.05, 0))
	if now: _bolt.rotation.y = 1.7; return
	note("bolted", false); main.sound.play("click", -5.0); create_tween().tween_property(_bolt, "rotation:y", 1.7, 1.4).set_trans(Tween.TRANS_SINE).set_delay(0.3)


func _lift() -> void:
	var steel := Color(0.80, 0.78, 0.76); var x0 := -W - 3.4; var c := Color(0.78, 0.72, 0.70)
	b.span(Vector3(x0 - 0.2, PARK, -1.9), Vector3(x0, 5, 1.9), c, Blocks.PLAIN); for s in [-1, 1]: b.span(Vector3(x0, PARK, s * 1.9 - (0.2 if s > 0 else 0.0)), Vector3(-W, 5, s * 1.9 + (0.0 if s > 0 else 0.2)), c, Blocks.PLAIN)
	b.wall(Vector3(-W - 0.15, 0, 3.0), Vector3(-W - 0.15, 0, -3.0), 0.0, 4.6, 0.3, CREAM, Blocks.PLAIN, [[1.6, 4.4, 0.0, 2.7]]); for s in [-1, 1]: b.box(Vector3(-W + 0.03, 1.38, s * 1.5), Vector3(0.10, 2.76, 0.2), YELLOW, Blocks.METAL, 0.0, false)
	b.box(Vector3(-W + 0.03, 2.82, 0), Vector3(0.10, 0.2, 3.2), YELLOW, Blocks.METAL, 0.0, false); b.box(Vector3(-W + 0.06, 3.5, 0), Vector3(0.10, 0.7, 2.2), Color(1.0, 0.97, 0.92), Blocks.PLAIN, 0.0, false); label(Vector3(-W + 0.12, 3.5, 0), PI * 0.5, "", 0.46, Color(0.36, 0.24, 0.30), 1.9, "s_lift"); b.box(Vector3(-W + 0.05, 1.5, -2.25), Vector3(0.12, 1.5, 0.62), SAGE, Blocks.PLAIN, 0.0, false)
	_car = part(func(p: Blocks):
		p.span(Vector3(x0 + 0.08, -0.12, -1.6), Vector3(-W - 0.02, 0.0, 1.6), Color(0.62, 0.54, 0.52), Blocks.SLAB, false); p.span(Vector3(x0 + 0.08, 0, -1.6), Vector3(x0 + 0.14, 2.6, 1.6), steel, Blocks.METAL, false); p.span(Vector3(x0 + 0.08, 2.6, -1.6), Vector3(-W - 0.02, 2.7, 1.6), steel, Blocks.METAL, false); for s in [-1, 1]: p.span(Vector3(x0 + 0.08, 0, s * 1.6 - 0.03), Vector3(-W - 0.02, 2.6, s * 1.6 + 0.03), steel, Blocks.METAL, false); p.span(Vector3(x0 + 0.3, 0.9, s * 1.52 - 0.03), Vector3(-W - 0.3, 0.98, s * 1.52 + 0.03), Color(0.80, 0.66, 0.52), Blocks.METAL, false)
		p.box(Vector3(x0 + 1.6, 2.585, 0), Vector3(1.8, 0.03, 1.8), Color(1.0, 0.95, 0.84), Blocks.LIT, 0.0, false))
	b.bar(Vector3(x0, -0.4, -1.8), Vector3(x0 + 0.1, 3, 1.8)); var fl := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(3.6, 0.3, 3.6); cs.shape = sh; fl.add_child(cs); fl.position = Vector3(-W - 1.8, -0.15, 0); add_child(fl); _car.set_meta("floor", fl)
	spot(Vector3(-W - 1.7, 1.2, 0), 1.9, "lift", _descend, func(): return inside >= 3 and _going < 0.0 and main.walker.position.y > -1.0)


func _descend() -> void: _going = 0.0; _car.get_meta("floor").collision_layer = 0; main.sound.play("shutter", -9.0, 0.8); main.ui.say("mall_7", 4.5)


## Under it all: where they parked the flowers.
func _park() -> void:
	var c := Color(0.86, 0.80, 0.80); var x1 := 24.0
	b.span(Vector3(-16.0, PARK - 0.3, -13.0), Vector3(x1 + 0.02, PARK, 13.0), Color(0.66, 0.62, 0.64), Blocks.ROAD, true, "Y"); b.span(Vector3(x1 + 0.02, PARK - 0.3, -5.1), Vector3(x1 + 6.0, PARK, -2.9), Color(0.66, 0.62, 0.64), Blocks.ROAD, true, "Y"); b.span(Vector3(-W, -0.6, -13.0), Vector3(x1, -0.4, 13.0), c, Blocks.PLAIN, false, "y")
	b.wall(Vector3(-W - 0.15, 0, 13.0), Vector3(-W - 0.15, 0, -13.0), PARK, -0.4, 0.3, c, Blocks.PLAIN, [[11.4, 14.6, PARK, PARK + 2.7]]); b.span(Vector3(-W, PARK, 13.0), Vector3(x1, -0.4, 13.3), c, Blocks.PLAIN); b.span(Vector3(-W, PARK, -13.3), Vector3(x1, -0.4, -13.0), c, Blocks.PLAIN)
	b.wall(Vector3(x1 + 0.15, 0, -13.0), Vector3(x1 + 0.15, 0, 13.0), PARK, -0.4, 0.3, c, Blocks.PLAIN, [[8.0, 10.0, PARK, PARK + 2.4]]); b.span(Vector3(-W, PARK + 0.9, 12.98), Vector3(x1, PARK + 1.5, 13.0), YELLOW, Blocks.PLAIN, false); b.span(Vector3(-W, PARK + 0.9, -13.0), Vector3(x1, PARK + 1.5, -12.98), YELLOW, Blocks.PLAIN, false)
	for x in [-6.0, 2.0, 10.0, 18.0]:
		b.span(Vector3(x - 0.25, -1.0, -13), Vector3(x + 0.25, -0.6, 13), c.darkened(0.06), Blocks.PLAIN, false)
		for z in [-4.4, 4.4]: b.box(Vector3(x, PARK + 2.3, z), Vector3(0.6, 4.6, 0.6), c, Blocks.PLAIN); b.box(Vector3(x, PARK + 0.6, z), Vector3(0.62, 1.2, 0.62), SAGE, Blocks.PLAIN, 0.0, false)
	var beds := []; var hue := [Color(0.90, 0.50, 0.46), Color(0.50, 0.64, 0.78), Color(0.92, 0.80, 0.52), Color(0.94, 0.92, 0.90)]; var k := 0
	for z in [-9.2, 9.2]:
		for i in 11:
			var x := -9.6 + i * 3.0; b.span(Vector3(x - 1.54, PARK, z - 2.6), Vector3(x - 1.46, PARK + 0.012, z + 2.6), Color(0.96, 0.94, 0.92), Blocks.PLAIN, false, "YxXzZ")
			if (i * 5 + int(z)) % 4 == 3: continue
			k += 1
			if k % 4 == 0:               # a car that's mostly garden now
				var h: Color = hue[k / 4 % 4]; b.box(Vector3(x, PARK + 0.55, z), Vector3(1.75, 0.55, 4.0), h, Blocks.PLAIN); b.box(Vector3(x, PARK + 1.02, z + 0.2), Vector3(1.5, 0.50, 2.0), h.lightened(0.15), Blocks.PLAIN); b.box(Vector3(x, PARK + 1.04, z + 0.2), Vector3(1.52, 0.32, 1.8), Color(0.44, 0.52, 0.60), Blocks.GLASS, 0.0, false, "xX"); for e in [-1, 1]: for q in [-1.25, 1.25]: b.post(Vector3(x + e * 0.72, PARK + 0.31, z + q), Vector3(x + e * 0.90, PARK + 0.31, z + q), 0.31, Color(0.26, 0.25, 0.28), Blocks.PLAIN, 14)
				beds.append([Vector3(x, PARK + 0.83, z - 1.4), Vector2(0.8, 0.5)]); beds.append([Vector3(x, PARK + 1.27, z + 0.2), Vector2(0.7, 0.9)])
			else: b.box(Vector3(x, PARK + 0.05, z), Vector3(2.0, 0.10, 4.2), Color(0.42, 0.50, 0.22), Blocks.GRASS, 0.0, false, "YxXzZ"); beds.append([Vector3(x, PARK + 0.10, z), Vector2(0.95, 2.05)])
	sow(beds, 20.0, 0.62, 14, 1.35)
	for x in [-8.0, 0.0, 8.0, 16.0]: for z in [-2.2, 2.2]: b.box(Vector3(x, -0.72, z), Vector3(2.4, 0.06, 0.22), Color(1.0, 0.95, 0.88), Blocks.LIT, 0.0, false)
	for i in 5: b.box(Vector3(-6.0 + i * 6.0, PARK + 0.008, 0), Vector3(1.8, 0.012, 0.16), Color(0.98, 0.90, 0.60), Blocks.PLAIN, 0.0, false, "Y"); for e in [-1, 1]: b.box(Vector3(-5.4 + i * 6.0, PARK + 0.008, e * 0.26), Vector3(0.8, 0.012, 0.15), Color(0.98, 0.90, 0.60), Blocks.PLAIN, e * 0.75, false, "Y")
	# the way out: yellow
	for e in [-5.1, -2.9]: b.box(Vector3(x1 - 0.02, PARK + 1.2, e), Vector3(0.14, 2.5, 0.2), YELLOW, Blocks.PLAIN, 0.0, false)
	b.box(Vector3(x1 - 0.02, PARK + 2.5, -4.0), Vector3(0.14, 0.2, 2.4), YELLOW, Blocks.PLAIN, 0.0, false); b.box(Vector3(x1 - 0.03, PARK + 3.1, -4.0), Vector3(0.08, 0.62, 2.6), Color(0.24, 0.46, 0.38), Blocks.PLAIN, 0.0, false); label(Vector3(x1 - 0.08, PARK + 3.1, -4.0), -PI * 0.5, "", 0.40, Color(0.99, 0.99, 0.97), 2.3, "s_out")
	for e in [-1, 1]: b.span(Vector3(x1 + 0.3, PARK, -4.0 + e * 1.2 - 0.1), Vector3(x1 + 6.0, PARK + 2.6, -4.0 + e * 1.2 + 0.1), CREAM, Blocks.TILE)
	b.span(Vector3(x1 + 0.3, PARK + 2.5, -5.2), Vector3(x1 + 6.0, PARK + 2.7, -2.8), CREAM, Blocks.PLAIN, false); b.box(Vector3(x1 + 6.0, PARK + 1.3, -4.0), Vector3(0.1, 2.6, 2.4), Color(1.0, 0.98, 0.93), Blocks.LIT, 0.0, false); b.bar(Vector3(x1 + 5.8, PARK, -5.2), Vector3(x1 + 6.0, PARK + 3, -2.8)); _glow = glow(Vector3(x1 - 0.4, PARK + 1.3, -4.0), 0.01, Vector3(1.0, 0.86, 0.55), 0.5)


# ---------------------------------------------------------------- bulbs

func _globe(r: float) -> MeshInstance3D: var s := SphereMesh.new(); s.radius = r; s.height = r * 2.2; s.radial_segments = 14; s.rings = 8; var n := MeshInstance3D.new(); n.mesh = s; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.90, 0.60); n.material_override = m; return n


func _sockets() -> void:
	for i in 5:
		var p: Vector3 = AT[i]; b.post(p, p + Vector3(0, 0.06, 0), 0.20, Color(0.44, 0.40, 0.44), Blocks.METAL, 14); b.post(p, p + Vector3(0, 1.36, 0), 0.035, Color(0.44, 0.40, 0.44), Blocks.METAL, 8); b.post(p + Vector3(0, 1.34, 0), p + Vector3(0, 1.42, 0), 0.06, YELLOW, Blocks.METAL, 10, 0.10); b.bar(p - Vector3(0.12, 0, 0.12), p + Vector3(0.12, 1.4, 0.12))
		_lamps.append(_place_for(p + Vector3(0, 1.55, 0))); var at := p + Vector3(0, 1.45, 0)
		spot(at, 2.2, "bulb_in", func(): _put(i), func(): return not lit[i] and hand > 0); spot(at, 2.2, "bulb_out", func(): _take(i), func(): return lit[i])
	for i in 3: var p := Vector3(-W + 0.14, 1.02 + i * 0.46, -2.25); b.box(p + Vector3(-0.02, 0, 0), Vector3(0.06, 0.36, 0.36), Color(0.44, 0.40, 0.44), Blocks.PLAIN, 0.0, false); _lamps.append(_place_for(p + Vector3(0.10, 0, 0)))
	var q := Vector3(-W + 0.2, 1.4, -2.25); spot(q, 2.1, "bulb_in", func(): inside += 1; hand -= 1; _changed(4 + inside), func(): return hand > 0 and inside < 3); spot(q, 2.1, "bulb_out", func(): inside -= 1; hand += 1; _changed(5 + inside), func(): return hand == 0 and inside > 0 and inside < 3)


## A place for a bulb: the glass is always there; the light isn't.
func _place_for(at: Vector3) -> Dictionary: var n := _globe(0.105); n.position = at; add_child(n); return {"n": n, "at": at, "g": glow(at, 0.01, Vector3(1.0, 0.80, 0.46), 0.75), "k": 0.0}


func _bulbs() -> void:
	for i in 3:
		var p: Vector3 = [_in_shop(F[2], 1, -6.0) * Vector3(0.4, 1.06, -4.55), _in_shop(F[2], -1, -12.0) * Vector3(1.9, 1.05, -2.2), _in_shop(F[2], 1, 12.0) * Vector3(0.6, 0.95, -4.55)][i]; var n := _globe(0.10); n.position = p; add_child(n); var g := glow(p, 1.5, Vector3(1.0, 0.80, 0.46), 0.7); _found.append([n, g]); n.visible = shelf[i]; g.visible = shelf[i]
		spot(p, 2.4, "bulb_get", func(): shelf[i] = false; hand += 1; n.visible = false; g.visible = false; main.sound.play("click", -12.0); main.sound.note(shelf.count(false) * 2, "bell", -13.0); _got(); _store(), func(): return shelf[i])
	for i in 3: var n := _globe(0.022); main.walker.cam.add_child(n); n.position = Vector3(0.17 + i * 0.055, -0.20 - 0.010 * (i % 2), -0.42); n.visible = false; _held.append(n)
	tree_exiting.connect(func(): for n in _held: n.queue_free())


func _got() -> void: if shelf.count(false) != 2: main.ui.say("mall_3" if shelf.count(true) == 0 else "mall_2", 0.5)
func _store() -> void: note("hand", hand); note("shelf", shelf); note("lit", lit); note("inside", inside)
func _put(i: int) -> void: lit[i] = true; hand -= 1; _changed(i)
func _take(i: int) -> void: lit[i] = false; hand += 1; _changed(i)


func _changed(i: int) -> void:
	_store(); main.sound.play("click", -7.0); var on: bool = lit[i] if i < 5 else i - 5 < inside
	if on: for k in 3: main.sound.note(i % 5 + k * 2, "bell", -15.0)
	else: main.sound.note(i % 5, "bell", -17.0)
	_wake()
	if i < 5: _once("mall_4" if on else "mall_5")
	else: _once("mall_6")


func _once(k: String) -> void: if not _said.has(k): _said[k] = true; main.ui.say(k, 0.8)


## What's awake, from which lamps are lit.
func _wake(now := false) -> void:
	var want := {"first": lit[0], "across": lit[1] or lit[2], "second": lit[3] or lit[4]}
	for k in want:
		var u: Dictionary = _shut[k]; var to := 1.0 if want[k] else 0.0
		if u.to != to: u.to = to; if not now: main.sound.play("shutter", -6.0)
		if now: u.k = to
	for i in 8: if now: _lamps[i].k = 1.0 if (lit[i] if i < 5 else i - 5 < inside) else 0.0


func carry(w: Walker, delta: float) -> bool:
	if _going < 0.0: return false
	_going += delta; var y := lerpf(0.0, PARK, smoothstep(0.8, 7.5, _going)); _car.position.y = y; w.velocity = Vector3.ZERO; w.position = Vector3(clampf(w.position.x, -W - 2.9, -W - 0.5), y + 0.02, clampf(w.position.z, -1.2, 1.2))
	if _going > 7.6: _going = -1.0; _car.position.y = PARK; finish(); create_tween().tween_property(_glow, "scale", Vector3(2.6, 3.0, 1.0), 4.0); main.sound.note(2, "bell", -10.0); main.sound.note(6, "bell", -12.0)
	return true


func tick(delta: float) -> void:
	_t += delta; var w: Walker = main.walker; var p := w.position; var down := p.y < -0.6; var part := 1 if down and _going < 0.0 else 2 if _going >= 0.0 else 3 if p.y > 12.6 else 4
	if part != _part: _part = part; for q in [["part_under", part <= 2], ["part_roof", part == 3]]: get_tree().set_group(q[0], "visible", q[1]); for n in _above: n.visible = part != 1
	for k in _shut: var u: Dictionary = _shut[k]; u.k = move_toward(u.k, u.to, delta * 0.55); var e := smoothstep(0.0, 1.0, u.k); u.n.scale.y = maxf(1.0 - e, 0.035); u.n.position.y = u.y + u.high * e * 0.965; u.bar.collision_layer = 0 if u.k > 0.8 else 1
	var at := []; var col := []
	for i in 8:
		var l: Dictionary = _lamps[i]; var on: bool = lit[i] if i < 5 else i - 5 < inside; l.k = move_toward(l.k, 1.0 if on else 0.0, delta * 1.6); l.n.material_override.albedo_color = Color(0.66, 0.60, 0.62).lerp(Color(1.0, 0.92, 0.66), l.k); l.g.scale = Vector3.ONE * (0.01 + 1.9 * l.k * (1.0 if i < 5 else 0.6)); at.append(Vector4(l.at.x, l.at.y, l.at.z, 5.5)); col.append(Vector4(0.42, 0.28, 0.12, l.k * (1.0 if i < 5 else 0.5)))
	look.set_shader_parameter("on2", Vector4(_lamps[0].k, _lamps[1].k, _lamps[2].k, 0.0)); look.set_shader_parameter("on3", Vector4(_lamps[3].k, _lamps[4].k, (_lamps[5].k + _lamps[6].k + _lamps[7].k) / 3.0, 0.0)); look.set_shader_parameter("lamps", 8); look.set_shader_parameter("lamp_at", at); look.set_shader_parameter("lamp_c", col)
	for i in 3: _held[i].visible = i < hand; _held[i].position.y = -0.20 - 0.010 * (i % 2) + sin(_t * 1.6 + i) * 0.002
	for i in 2:
		var e: Dictionary = _steps[i]; var on: bool = lit[0] if i == 0 else lit[3] or lit[4]; e.go = move_toward(e.go, 1.0 if on else 0.0, delta * 0.7); e.t = fposmod(e.t + delta * e.go * 1.5, 1.0); e.n.position = e.d * e.t
		if e.go > 0.0 and absf(p.x - e.x) < 1.0 and p.z > e.z0 + 0.1 and p.z < e.z1 - 0.1 and p.y > e.y0 - 0.1 and p.y < e.y1 + 0.3: w.position.z += e.s * delta * e.go * 0.54
	if p.y > ROOF - 1.0 and not _said.has("mall_1"): pass
	elif p.y < ROOF - 3.0: _once("mall_1")
	if absf(p.y - F[1]) < 0.5 and p.x > W + 0.6 and p.z < -3.0: _once("mall_shop")
	if absf(p.y - F[2]) < 0.6 and _bolted and p.z < 16.7 and p.z > 15.4 and p.x > 10.0: _once("mall_bolt")
	if finished and p.x > 26.0: leave()


func breathed(n: int) -> void: if n == 2: main.ui.say("mall_sit")


func next() -> Array:
	var p: Vector3 = main.walker.position; var up := _lamps
	if finished: return ["n_park", Vector3(24.0, PARK + 1.3, -4.0)]
	if p.y > ROOF - 1.5: return ["n_arch", Vector3(0, ROOF + 1.2, L)]
	if p.y > F[2] - 1.0:
		for i in 3: if shelf[i]: return ["n_bulb", _found[i][0].position]
		if _bolted: return ["n_first", up[0].at] if not lit[0] else []
		return ["n_left", up[0].at] if lit[0] else []
	if p.y > F[1] - 1.0:
		if p.x < -2.0 and p.z > -9.0 and p.z < 15.0 and not lit[1] and not lit[2]: return ["n_shut", up[1].at]
		if lit[0]: return ["n_left", Vector3(10.9, F[1] + 1.2, 25.0)]
		if lit[1] or lit[2]: return ["n_shut", up[1 if lit[1] else 2].at]
		return ["n_esc", up[3].at]
	if lit[3] or lit[0] or lit[1] or lit[2] or shelf.has(true): return ["n_esc", up[4].at] if not lit[4] else ["n_esc", up[3].at]
	return ["n_lift", Vector3(-W + 0.2, 1.4, -2.25)]
