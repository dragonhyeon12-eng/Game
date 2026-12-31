extends Plain
## 8, ETERNAL SUBURBIA: the pink house, for miles. A kite as big as one of them is tied to somebody's yellow door, and its string is caught on three roofs on the way there.

const ROWS := 4
const COLS := 9
const PINK := Color(0.93, 0.70, 0.74)
const OUT := Vector2i(8, 2)             # the house with the way down
const TEA := Vector2i(2, 1)             # and the one with the table set
const KNOTS := [Vector2i(3, 0), Vector2i(4, 1), OUT]          # the roofs the string is caught on; the last is the house it leads to
const WANT := [2, 3, 1]                 # which way each has to be pulled: 0 east, 1 north, 2 west, 3 south (back the way it came)
const WAYS := [Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 0, 1)]
const RED := Color(0.90, 0.30, 0.24)
var kite: MeshInstance3D
var free := 0                           # knots
var _vanes: Array = []                  # {n, k: which knot, i, d: which way, spin}
var _string: Cord
var _pull: Cord
var _tail: Cord
var _at := Vector3.ZERO
var _t := 0.0
var _slip := -1.0                       # a knot coming loose
var _leaf: Node3D                       # the yellow door
var _tie: Cord                          # what holds the yellow door shut
var _last := 0                          # the knot whose vanes were turned last
var _tried := -9.0
var _swung := -9.0


func home_of(c: Vector2i) -> Vector3: return Vector3(10.0 + 20.0 * c.x, 0, -13.0 - 26.0 * c.y)
func stack(c: Vector2i) -> Vector3: return home_of(c) + Vector3(1.6, 6.45, -0.9)          # the top of its chimney


func build() -> void:
	var sun := Vector3(0.60, 0.60, 0.53).normalized(); shaded = Vector4(-30, -114, 1.0 / 240.0, 1.0 / 128.0); shade_out = Vector3(1.57, 1.576, 1.558); tune = "hill"; air = "summer"; under = "grass"; haze = Vector4(0.70, 0.85, 0.98, 0.0026); bed = 1
	light({"age": 0.08, "to_key": sun, "key": Vector3(0.50, 0.47, 0.38), "above": Vector3(0.72, 0.77, 0.86), "below": Vector3(0.60, 0.62, 0.54), "outside": 1.0}); sunny = Vector4(sun.x, sun.y, sun.z, 0.4); cloudy = 0.55; film = {"sat": 0.96}
	sky({"top": Vector3(0.29, 0.49, 0.80), "middle": Vector3(0.48, 0.67, 0.89), "low": Vector3(0.76, 0.87, 0.95), "sun": sun, "glow": 0.35, "wisp": Kit.grain(), "wisps": 0.40, "disc": 0.6, "hills": 0.03})
	for c in [[1, Vector3(-460, 130, -320), 200], [3, Vector3(520, 150, 130), 230], [0, Vector3(-200, 170, 520), 200], [2, Vector3(280, 210, -560), 190], [0, Vector3(420, 120, -420), 150]]: cloud(c[0], c[1], c[2], Vector3.ONE, Vector3.ONE, 0.92)
	motes = {"box": 9.0, "amount": 0.5, "open": 1.0, "size": 1.4, "colour": Vector3(1.0, 1.0, 0.94), "drift": Vector3(0.3, 0.03, 0.0)}
	bounds = Rect2(-14.5, -109.0, 199.0, 113.5); start = Vector3(-9.0, 0.32, -0.4); start_yaw = -PI * 0.5; free = int(noted("free", 0)); lowest = -9.0
	field = Field.new(); add_child(field); var bare := []
	for r in ROWS + 1: bare.append(Rect2(-30, -26.0 * r - 5.4, 240, 10.8))
	for c in COLS + 2: bare.append(Rect2(20.0 * c - 1.7, -112, 3.4, 120))
	for c in COLS: for r in ROWS: var p := home_of(Vector2i(c, r)); bare.append(Rect2(p.x - 3.8, p.z - 3.0, 7.6, 6.0)); bare.append(Rect2(p.x - 0.8, p.z + 2.6, 1.6, 6.0))
	field.level(Rect2(-30, -114, 240, 128), 0.5, bare, Color(0.42, 0.51, 0.235), sun, 0.85, 0.75, "suburbia_lawn")
	_ground(); _houses(); _kerbs(); halt(Vector3(-10, 0, -0.5), "suburbia"); _exit(); _tea(); _signs(); b.done(self, look)
	_string = Cord.new(RED, 0.012, 0.05, 0.0012); add_child(_string); _pull = Cord.new(RED, 0.012, 0.20, 0.0012); add_child(_pull); _tail = Cord.new(Color(0.98, 0.86, 0.50), 0.05, 0.5, 0.0016); add_child(_tail); _tie = Cord.new(RED, 0.012, 0.03, 0.0012); add_child(_tie)
	kite = prop("kite"); kite.scale = Vector3.ONE * 15.0; _at = _wants(); _lay()
	for q in [[0, Vector3(66.0, 0, -7.0), 0], [1, Vector3(84.4, 0, -33.4), 1], [1, Vector3(96.0, 0, -33.6), 0], [2, Vector3(164.2, 0, -59.6), 0], [2, Vector3(176.0, 0, -59.0), 2], [2, Vector3(174.6, 0, -71.4), 3]]: _vane(q[0], q[1], q[2])
	spot(home_of(OUT) + Vector3(0, -1.9, -2.6), 2.4, "down", leave, func(): return finished); spot(home_of(OUT) + Vector3(0.2, 1.3, 2.75), 2.6, "yellow", _try, func(): return free < 3 and _t - _tried > 1.2)
	for x in [-0.86, 0.86]: sow([[home_of(OUT) + Vector3(x, 0, 6.0), Vector2(0.26, 1.7)]], 30.0, 0.85, 8 + int(x * 3.0), 1.15)          # (the only garden with anything planted in it)
	main.ui.say("suburbia_0", 4.0); main.ui.say("suburbia_1", 6.0)
	if free >= 3: finish.call_deferred(); _open(true)
	elif _right(free): _slip = 0.0          # (left just as it was coming loose)
	words()


# ---------------------------------------------------------------- the street, over and over

func _ground() -> void:
	var g := Color(0.43, 0.52, 0.24); var hole := home_of(OUT); var x0 := hole.x - 1.0; var x1 := hole.x + 1.0; var z0 := hole.z - 2.6; var z1 := hole.z + 1.4
	for q in [[-320, x0, -420, 320], [x1, 520, -420, 320], [x0, x1, -420, z0], [x0, x1, z1, 320]]: flat(q[0], q[1], q[2], q[3], 0.0, g, Blocks.TOWN)
	for q in [[-60, x0, -140, 40], [x1, 260, -140, 40], [x0, x1, -140, z0], [x0, x1, z1, 40]]: b.bar(Vector3(q[0], -1.0, q[2]), Vector3(q[1], 0.0, q[3]))


func _kerbs() -> void:
	var c := Color(0.80, 0.78, 0.74)
	for r in ROWS + 1:
		for s in [-1, 1]:
			for i in COLS + 1:          # (they stop where the lanes come out)
				var x := 20.0 * i - 20.0; b.span(Vector3(x + 1.6, 0.0, -26.0 * r + s * 3.5 - 0.09), Vector3(x + 18.4, 0.09, -26.0 * r + s * 3.5 + 0.09), c, Blocks.SLAB, false, "YzZxX")


## One of them, facing +z, on the ground at the origin. `hollow`: you can go in.
func _house(p: Blocks, hollow: bool, door: Color, open := false) -> void:
	var w := 3.5; var d := 2.7; var eave := 2.95; var peak := 5.55; var trim := Color(0.97, 0.96, 0.94); var base := Color(0.72, 0.70, 0.68); var holes := [[2.98, 4.02, 0.16, 2.24]] if hollow else []
	p.span(Vector3(-w - 0.05, 0, -d - 0.05), Vector3(w + 0.05, 0.16, d + 0.05), base, Blocks.BRICK, not hollow, "xXzZ" if hollow else "xXzZY")
	p.wall(Vector3(-w, 0, d - 0.06), Vector3(w, 0, d - 0.06), 0.16, eave, 0.12, PINK, Blocks.PLANK, holes); p.wall(Vector3(-w, 0, -d + 0.06), Vector3(w, 0, -d + 0.06), 0.16, eave, 0.12, PINK, Blocks.PLANK)
	for s in [-1, 1]: p.wall(Vector3(s * (w - 0.06), 0, -d + 0.12), Vector3(s * (w - 0.06), 0, d - 0.12), 0.16, eave, 0.12, PINK, Blocks.PLANK)
	for s in [-1, 1]: var a := Vector3(-w, eave, s * d); var c := Vector3(w, eave, s * d); if s < 0: var h := a; a = c; c = h
	p.tri(Vector3(-w, eave, d), Vector3(w, eave, d), Vector3(0, peak, d), PINK, Blocks.PLANK); p.tri(Vector3(w, eave, -d), Vector3(-w, eave, -d), Vector3(0, peak, -d), PINK, Blocks.PLANK)
	var roof := Color(0.56, 0.54, 0.60); var o := 0.42; var drop := (peak - eave) / w * o
	for s in [-1, 1]:
		var lo := Vector3(s * (w + o), eave - drop, 0); var hi := Vector3(0, peak, 0); var z := d + 0.40; var u := Vector3(0, 0.13, 0); var q := [lo + Vector3(0, 0, s * z), lo - Vector3(0, 0, s * z), hi - Vector3(0, 0, s * z), hi + Vector3(0, 0, s * z)]; var long := lo.distance_to(hi)
		p.quad(q[0] + u, q[1] + u, q[2] + u, q[3] + u, roof, Blocks.SHINGLE, 1.0, 1.0, [Vector2(0, 0), Vector2(z * 2, 0), Vector2(z * 2, long), Vector2(0, long)]); p.quad(q[1], q[0], q[3], q[2], roof.lightened(0.25), Blocks.PLAIN)
		for e in [1, -1]: var a: Vector3 = lo + Vector3(0, 0, e * z); var c: Vector3 = hi + Vector3(0, 0, e * z); p.quad(a if s * e < 0 else c, c if s * e < 0 else a, (c if s * e < 0 else a) + u * 1.3, (a if s * e < 0 else c) + u * 1.3, trim)
		p.quad(q[1], q[0], q[0] + u, q[1] + u, trim) if false else p.quad(q[0], q[1], q[1] + u, q[0] + u, trim)
	p.span(Vector3(-0.10, peak + 0.05, -d - 0.42), Vector3(0.10, peak + 0.19, d + 0.42), roof.darkened(0.12), Blocks.PLAIN, false)
	p.span(Vector3(1.25, 3.7, -1.25), Vector3(1.95, 6.25, -0.55), Color(0.72, 0.42, 0.36), Blocks.BRICK, false, "xXzZY"); p.span(Vector3(1.17, 6.25, -1.33), Vector3(2.03, 6.38, -0.47), Color(0.80, 0.76, 0.72), Blocks.PLAIN, false); p.post(Vector3(1.6, 6.38, -0.9), Vector3(1.6, 6.66, -0.9), 0.15, Color(0.60, 0.36, 0.30), Blocks.PLAIN, 10)
	for s in [-1, 1]: for z in [-d, d]: p.span(Vector3(s * w - 0.07, 0.16, z - 0.07), Vector3(s * w + 0.07, eave, z + 0.07), trim, Blocks.PLAIN, false, "xXzZ")
	var pane := Color(0.52, 0.66, 0.78); var shut := YELLOW if door == YELLOW else Color(0.52, 0.62, 0.72)
	var window := func(c: Vector3, turn: float, ww: float, hh: float, shutters: bool):
		var was := p.here; p.here = p.here * Transform3D(Basis(Vector3.UP, turn), c); p.box(Vector3(0, 0, 0.02), Vector3(ww, hh, 0.04), pane, Blocks.GLASS, 0.0, false, "Z")
		for e in [[Vector3(0, hh * 0.5, 0.04), Vector3(ww + 0.16, 0.09, 0.09)], [Vector3(0, -hh * 0.5, 0.05), Vector3(ww + 0.22, 0.09, 0.14)], [Vector3(-ww * 0.5, 0, 0.04), Vector3(0.09, hh, 0.08)], [Vector3(ww * 0.5, 0, 0.04), Vector3(0.09, hh, 0.08)], [Vector3(0, 0, 0.05), Vector3(0.05, hh, 0.05)], [Vector3(0, 0, 0.05), Vector3(ww, 0.05, 0.05)]]: p.box(e[0], e[1], trim, Blocks.PLAIN, 0.0, false, "xXyYZ")
		if shutters: for s in [-1, 1]: p.box(Vector3(s * (ww * 0.5 + 0.25), 0, 0.03), Vector3(0.36, hh + 0.06, 0.05), shut, Blocks.PLANK, 0.0, false, "xXyYZ")
		p.here = was
	for s in [-1, 1]: window.call(Vector3(s * 2.05, 1.55, d), 0.0, 0.92, 1.15, true); window.call(Vector3(s * 1.6, 1.55, -d), PI, 0.92, 1.15, false); window.call(Vector3(w * s, 1.6, 0.9 * s), s * PI * 0.5, 0.9, 1.1, false)
	window.call(Vector3(0, 3.95, d), 0.0, 0.86, 0.90, false); window.call(Vector3(0, 3.95, -d), PI, 0.86, 0.90, false)
	# the front door, a little roof over it, a step
	for e in [[Vector3(-0.58, 1.2, d + 0.03), Vector3(0.12, 2.16, 0.12)], [Vector3(0.58, 1.2, d + 0.03), Vector3(0.12, 2.16, 0.12)], [Vector3(0, 2.32, d + 0.03), Vector3(1.30, 0.13, 0.14)]]: p.box(e[0], e[1], trim, Blocks.PLAIN, 0.0, false)
	if not hollow or not open:
		if not hollow: _door(p, Vector3(0, 0, d + 0.02), door)
	for s in [-1, 1]: p.quad(Vector3(s * 0.95, 2.42, d + (0.75 if s > 0 else 0.0)), Vector3(s * 0.95, 2.42, d + (0.0 if s > 0 else 0.75)), Vector3(0, 2.92, d + (0.0 if s > 0 else 0.75)), Vector3(0, 2.92, d + (0.75 if s > 0 else 0.0)), roof, Blocks.SHINGLE); p.quad(Vector3(s * 0.95, 2.40, d + (0.0 if s > 0 else 0.75)), Vector3(s * 0.95, 2.40, d + (0.75 if s > 0 else 0.0)), Vector3(0, 2.90, d + (0.75 if s > 0 else 0.0)), Vector3(0, 2.90, d + (0.0 if s > 0 else 0.75)), trim)
	p.tri(Vector3(-0.92, 2.42, d + 0.72), Vector3(0.92, 2.42, d + 0.72), Vector3(0, 2.89, d + 0.72), trim)
	for s in [-1, 1]: p.span(Vector3(s * 0.80 - 0.04, 0.10, d + 0.64), Vector3(s * 0.80 + 0.04, 2.44, d + 0.72), trim, Blocks.PLAIN, false, "xXzZ")
	p.span(Vector3(-0.95, 0, d), Vector3(0.95, 0.12, d + 0.80), Color(0.80, 0.77, 0.73), Blocks.SLAB, true, "xXYZ")


func _door(p: Blocks, at: Vector3, c: Color) -> void:
	p.box(at + Vector3(0, 1.20, 0), Vector3(1.04, 2.08, 0.06), c, Blocks.PLAIN, 0.0, false)
	for x in [-0.25, 0.25]: for y in [0.72, 1.62]: p.box(at + Vector3(x, y, 0.032), Vector3(0.34, 0.62, 0.02), c.darkened(0.12), Blocks.PLAIN, 0.0, false, "Z")
	p.lump(at + Vector3(0.40, 1.12, 0.07), Vector3(0.035, 0.035, 0.035), Color(0.86, 0.78, 0.52), Blocks.METAL, 0.0, 5, 8)


func _houses() -> void:
	var one := Blocks.new(); one.cell = 0.0; one.solid = false; _house(one, false, Color(0.96, 0.95, 0.93)); var body := one.mesh()
	var at := []; var tints := []
	for r in ROWS: for c in COLS:
		var k := Vector2i(c, r); if k == OUT or k == TEA: continue
		var p := home_of(k); at.append(Transform3D(Basis.IDENTITY, p)); var g := 0.95 + 0.07 * sin(c * 2.3 + r * 4.1); tints.append(Color(g, g * (0.99 + 0.02 * sin(c * 5.0 + r)), g, 1.0)); b.bar(p + Vector3(-3.5, 0, -2.7), p + Vector3(3.5, 3.4, 2.7))
	for r in range(-1, ROWS + 1): for c in range(-1, COLS + 1): if r == -1 or c == -1 or r == ROWS or c == COLS: at.append(Transform3D(Basis.IDENTITY, home_of(Vector2i(c, r))))          # (and the ones you only see over the road)
	# the rest of the town: fewer corners, since nobody can get there
	var far := Blocks.new(); far.cell = 0.0; far.solid = false; far.box(Vector3(0, 1.48, 0), Vector3(7.0, 2.95, 5.4), PINK, Blocks.PLANK, 0.0, false, "xXzZ")
	for s in [-1, 1]:
		far.quad(Vector3(s * 3.92, 2.66, s * 3.1), Vector3(s * 3.92, 2.66, -s * 3.1), Vector3(0, 5.70, -s * 3.1), Vector3(0, 5.70, s * 3.1), Color(0.56, 0.54, 0.60), Blocks.SHINGLE); far.box(Vector3(s * 2.05, 1.55, 2.72), Vector3(1.0, 1.2, 0.04), Color(0.52, 0.66, 0.78), Blocks.GLASS, 0.0, false, "Z"); far.box(Vector3(s * 1.6, 1.55, -2.72), Vector3(1.0, 1.2, 0.04), Color(0.52, 0.66, 0.78), Blocks.GLASS, 0.0, false, "z")
	far.tri(Vector3(-3.5, 2.95, 2.7), Vector3(3.5, 2.95, 2.7), Vector3(0, 5.55, 2.7), PINK, Blocks.PLANK); far.tri(Vector3(3.5, 2.95, -2.7), Vector3(-3.5, 2.95, -2.7), Vector3(0, 5.55, -2.7), PINK, Blocks.PLANK); far.box(Vector3(1.6, 5.0, -0.9), Vector3(0.7, 2.6, 0.7), Color(0.72, 0.42, 0.36), Blocks.PLAIN, 0.0, false, "xXzZY"); far.box(Vector3(0, 1.2, 2.72), Vector3(1.0, 2.1, 0.05), Color(0.96, 0.95, 0.93), Blocks.PLAIN, 0.0, false, "Z")
	var m := far.mesh(); var groups := {}; var there := not Blocks.made.is_empty(); Blocks.many(self, body, at, look, tints, 46.0 if there else 0.0)
	if there: Blocks.many(self, m, at, look, tints, 0.0, 46.0)          # (from further off, a plainer one will do)
	for r in range(-9, 14): for c in range(-14, 24):
		if r >= -1 and r <= ROWS and c >= -1 and c <= COLS: continue
		groups.get_or_add(Vector2i(int(floorf(c / 9.0)), int(floorf(r / 6.0))), []).append(Transform3D(Basis.IDENTITY, home_of(Vector2i(c, r))))
	for g in groups: Blocks.many(self, m, groups[g], look)
	# hedges between the gardens, bushes, and a tree here and there
	var hedge := Blocks.new(); hedge.cell = 0.0; hedge.box(Vector3(0, 0.52, 0), Vector3(0.62, 1.04, 5.0), Color(0.34, 0.50, 0.18), Blocks.LEAF, 0.0, false, "xXYzZ"); var hs := []
	var bs := []; var ts := []
	for r in ROWS: for c in COLS + 1:
		var x := 20.0 * c
		for s in [-1, 1]:
			if (c == 0 and s < 0) or (c == COLS and s > 0): continue
			for z in [-8.0, -18.0]:
				if (c * 7 + r * 3 + int(z) + s) % 5 == 0: continue                    # (gaps to go through)
				var p := Vector3(x + s * 2.15, 0, -26.0 * r + z); hs.append(Transform3D(Basis.IDENTITY, p)); b.bar(p + Vector3(-0.31, 0, -2.5), p + Vector3(0.31, 1.04, 2.5))
	for r in ROWS: for c in COLS:
		var p := home_of(Vector2i(c, r)); for s in [-1, 1]: if (c + r * 2 + s) % 3: bs.append(Transform3D(Basis.from_scale(Vector3.ONE * (0.9 + 0.25 * sin(c + r * 3.0 + s))), p + Vector3(s * 2.1 + 0.12 * sin(c * 7.0 + r), 0, 3.42)))
		if (c * 5 + r * 3) % 4 == 1: var q := p + Vector3(-5.6 + (c % 2) * 11.2, 0, 5.4 - (r % 2) * 10.6); ts.append(Transform3D(Basis.from_scale(Vector3.ONE * (0.95 + 0.2 * sin(c * 3.0 + r))), q)); b.bar(q + Vector3(-0.2, 0, -0.2), q + Vector3(0.2, 2.5, 0.2))
	Blocks.many(self, hedge.mesh(), hs, look, [], 0.0); Blocks.bushes(self, bs, look); Blocks.trees(self, ts, look)


# ---------------------------------------------------------------- the places that matter

## The house with the way down: hollow, a flight of stairs where the hall would be, and light at the bottom.
func _exit() -> void:
	var p := home_of(OUT); var was := b.here; b.here = Transform3D(Basis.IDENTITY, p); _house(b, true, YELLOW); _inside(true)
	b.stairs(Vector3(0, -3.0, -2.6), Vector3(0, 0.16, 1.4), 2.0, Color(0.80, 0.74, 0.66), Blocks.BOARD, 0.18)
	var wall := Color(0.94, 0.90, 0.84)
	for s in [-1, 1]: b.span(Vector3(s * 1.0, -3.2, -8.6), Vector3(s * 1.2, 0.0, 1.4), wall, Blocks.TILE); b.span(Vector3(s * 1.0, 0.16, -2.6), Vector3(s * 1.06, 1.05, 1.0), Color(0.97, 0.96, 0.94), Blocks.PLAIN)
	b.span(Vector3(-1.0, -3.2, -8.6), Vector3(1.0, -3.0, -2.6), Color(0.84, 0.81, 0.76), Blocks.SLAB); b.span(Vector3(-1.0, -0.5, -8.6), Vector3(1.0, -0.3, -2.6), wall, Blocks.PLAIN, false); b.span(Vector3(-1.0, -0.3, -2.75), Vector3(1.0, 0.16, -2.6), wall, Blocks.PLAIN); b.span(Vector3(-1.0, -3.0, -8.7), Vector3(1.0, -0.5, -8.6), Color(1.0, 0.98, 0.92), Blocks.LIT)
	b.here = was
	_leaf = part(func(q: Blocks): _door(q, Vector3(0.52, 0, 0), YELLOW)); _leaf.position = p + Vector3(-0.52, 0, 2.66); moves(_leaf, Vector3(1.0, 2.1, 0.07), Vector3(0.52, 1.05, 0))
	var bar := StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.2, 2.2, 0.2); c.shape = sh; bar.add_child(c); bar.position = p + Vector3(0, 1.2, 2.64); add_child(bar); _leaf.set_meta("bar", bar)
	_glow = glow(p + Vector3(0, 1.3, 2.9), 0.01, Vector3(1.0, 0.86, 0.55), 0.45)


const YELLOW := Color(0.96, 0.76, 0.28)


## Papered walls and a floor.
func _inside(hole := false) -> void:
	var paper := Color(0.97, 0.90, 0.84); var y0 := 0.16
	if hole: for q in [[-3.38, -1.0, -2.58, 2.58], [1.0, 3.38, -2.58, 2.58], [-1.0, 1.0, 1.4, 2.58]]: b.span(Vector3(q[0], 0.0, q[2]), Vector3(q[1], y0, q[3]), Color(0.80, 0.62, 0.44), Blocks.BOARD, true, "YzZxX")
	else: b.span(Vector3(-3.38, 0.0, -2.58), Vector3(3.38, y0, 2.58), Color(0.80, 0.62, 0.44), Blocks.BOARD, true, "Y")
	b.quad(Vector3(-3.38, y0, -2.57), Vector3(3.38, y0, -2.57), Vector3(3.38, 2.9, -2.57), Vector3(-3.38, 2.9, -2.57), paper); b.quad(Vector3(-3.37, y0, 2.57), Vector3(-3.37, y0, -2.57), Vector3(-3.37, 2.9, -2.57), Vector3(-3.37, 2.9, 2.57), paper); b.quad(Vector3(3.37, y0, -2.57), Vector3(3.37, y0, 2.57), Vector3(3.37, 2.9, 2.57), Vector3(3.37, 2.9, -2.57), paper)
	for q in [[3.38, 0.52, y0, 2.9], [-0.52, -3.38, y0, 2.9], [0.52, -0.52, 2.24, 2.9]]: b.quad(Vector3(q[0], q[2], 2.57), Vector3(q[1], q[2], 2.57), Vector3(q[1], q[3], 2.57), Vector3(q[0], q[3], 2.57), paper)
	b.quad(Vector3(-3.38, 2.9, -2.58), Vector3(3.38, 2.9, -2.58), Vector3(3.38, 2.9, 2.58), Vector3(-3.38, 2.9, 2.58), Color(0.98, 0.97, 0.95))
	for s in [-1, 1]:                    # the windows, from in here
		b.box(Vector3(s * 2.05, 1.55, 2.55), Vector3(0.92, 1.15, 0.02), Color(0.86, 0.94, 1.0), Blocks.LIT, 0.0, false, "z"); b.box(Vector3(s * 2.05, 1.55, 2.53), Vector3(0.05, 1.15, 0.03), Color(0.97, 0.96, 0.94), Blocks.PLAIN, 0.0, false); b.box(Vector3(s * 2.05, 1.55, 2.53), Vector3(0.92, 0.05, 0.03), Color(0.97, 0.96, 0.94), Blocks.PLAIN, 0.0, false); b.box(Vector3(s * 3.355, 1.6, 0.9 * s), Vector3(0.02, 1.1, 0.9), Color(0.86, 0.94, 1.0), Blocks.LIT, 0.0, false)


## The secret: the table's set for two, and the tea's still hot.
func _tea() -> void:
	var p := home_of(TEA); var was := b.here; b.here = Transform3D(Basis.IDENTITY, p); _house(b, true, Color(0.96, 0.95, 0.93), true); _inside()
	b.box(Vector3(0, 0.86, -0.6), Vector3(1.5, 0.05, 0.95), Color(0.98, 0.97, 0.95), Blocks.PLAIN); for x in [-0.62, 0.62]: for z in [-0.95, -0.25]: b.box(Vector3(x, 0.50, z), Vector3(0.06, 0.70, 0.06), Color(0.80, 0.62, 0.44), Blocks.BOARD, 0.0, false)
	for s in [-1, 1]:
		b.box(Vector3(s * 1.15, 0.60, -0.6), Vector3(0.44, 0.05, 0.44), Color(0.80, 0.62, 0.44), Blocks.BOARD); b.box(Vector3(s * 1.36, 0.92, -0.6), Vector3(0.05, 0.64, 0.44), Color(0.80, 0.62, 0.44), Blocks.BOARD, 0.0, false); for x in [-0.18, 0.18]: for z in [-0.18, 0.18]: b.box(Vector3(s * 1.15 + x, 0.37, -0.6 + z), Vector3(0.045, 0.42, 0.045), Color(0.80, 0.62, 0.44), Blocks.BOARD, 0.0, false)
		b.post(Vector3(s * 0.46, 0.886, -0.6), Vector3(s * 0.46, 0.896, -0.6), 0.13, Color(0.86, 0.92, 0.94), Blocks.TILE, 18); var c := prop("cup"); c.position = p + Vector3(s * 0.40, 0.897, -0.42); glow(p + Vector3(s * 0.40, 1.05, -0.42), 0.26, Vector3(1.0, 0.97, 0.92), 0.16)
	b.box(Vector3(-2.7, 0.62, -2.1), Vector3(1.2, 0.92, 0.7), Color(0.60, 0.72, 0.72), Blocks.BOARD); b.post(Vector3(-2.7, 1.08, -2.1), Vector3(-2.7, 1.30, -2.1), 0.09, Color(0.98, 0.97, 0.95), Blocks.PLAIN, 12, 0.12)
	b.here = was
	var t := prop("pot"); t.position = p + Vector3(0.02, 0.886, -0.72); t.rotation.y = 0.5
	var g := part(func(q: Blocks): _door(q, Vector3(0.52, 0, 0), Color(0.96, 0.95, 0.93))); g.position = p + Vector3(-0.52, 0, 2.66); g.rotation.y = 1.9; moves(g, Vector3(1.0, 2.1, 0.07), Vector3(0.52, 1.05, 0))
	seat(p + Vector3(-1.13, 1.32, -0.6), -PI * 0.5, p + Vector3(-1.0, 0.18, 0.3), 1.4, -0.12); sow([[p + Vector3(-2.7, 1.20, -2.1), Vector2(0.05, 0.05)]], 900.0, 1.0, 4, 0.9)


func _signs() -> void:
	# [where, which way it faces, which]
	for q in [[Vector3(1.9, 0, -5.9), 0.35, 0], [Vector3(38.0, 0, 5.9), PI - 0.3, 5], [Vector3(58.1, 0, -5.9), 0.3, 1], [Vector3(61.9, 0, -5.9), 0.2, 3], [Vector3(81.9, 0, -20.1), PI + 0.3, 2], [Vector3(98.1, 0, -31.9), 0.2, 4], [Vector3(118.1, 0, -46.1), PI - 0.5, 6], [Vector3(141.9, 0, -57.9), 0.2, 1], [Vector3(41.9, 0, -31.9), 0.3, 7], [Vector3(178.0, 0, -5.9), 0.0, 9], [Vector3(121.9, 0, -83.9), 0.4, 4], [Vector3(161.9, 0, -57.9), 0.2, 8]]:
		var p: Vector3 = q[0]; var t: float = q[1]; b.post(p, p + Vector3(0, 2.72, 0), 0.04, Color(0.62, 0.64, 0.64), Blocks.METAL, 8, -1.0, true); b.box(p + Vector3(0, 2.36, 0) + Vector3(sin(t), 0, cos(t)) * 0.05, Vector3(1.55, 0.58, 0.04), Color(0.24, 0.46, 0.38), Blocks.PLAIN, t, false); b.box(p + Vector3(0, 2.36, 0) + Vector3(sin(t), 0, cos(t)) * 0.048, Vector3(1.62, 0.65, 0.03), Color(0.98, 0.98, 0.96), Blocks.PLAIN, t, false)
		label(p + Vector3(0, 2.36, 0) + Vector3(sin(t), 0, cos(t)) * 0.076, t, "", 0.20, Color(0.99, 0.99, 0.97), 1.42, "sign_%d" % q[2])


# ---------------------------------------------------------------- the string and the wind

## A weather vane on a post. Its arrow's where the wind's going.
func _vane(k: int, at: Vector3, d: int) -> void:
	b = Blocks.new(); b.post(at, at + Vector3(0, 1.62, 0), 0.045, Color(0.30, 0.30, 0.34), Blocks.METAL, 10, -1.0, true); b.post(at, at + Vector3(0, 0.10, 0), 0.20, Color(0.78, 0.76, 0.72), Blocks.SLAB, 14); b.done(self, look)
	var n := part(func(q: Blocks):
		q.box(Vector3(0.02, 0, 0), Vector3(1.05, 0.05, 0.03), Color(0.24, 0.24, 0.28), Blocks.METAL, 0.0, false); q.post(Vector3(0, -0.14, 0), Vector3(0, 0.24, 0), 0.035, Color(0.24, 0.24, 0.28), Blocks.METAL, 8); q.lump(Vector3(0, 0.28, 0), Vector3(0.05, 0.05, 0.05), YELLOW, Blocks.METAL, 0.0, 5, 8)
		for z in [-1, 1]:                # an arrow's head and tail, both sides
			var e: float = z * 0.022; var pts := [Vector3(0.86, 0, e), Vector3(0.50, 0.21, e), Vector3(0.50, -0.21, e)]; q.tri(pts[0], pts[1 if z > 0 else 2], pts[2 if z > 0 else 1], RED)
			var tl := [Vector3(-0.78, 0.20, e), Vector3(-0.78, -0.20, e), Vector3(-0.38, -0.05, e), Vector3(-0.38, 0.05, e)]; if z < 0: tl.reverse()
			q.quad(tl[0], tl[1], tl[2], tl[3], Color(0.98, 0.96, 0.92)))
	n.position = at + Vector3(0, 1.72, 0); n.scale = Vector3.ONE * 0.95; var mine: int = _vanes.filter(func(v): return v.k == k).size(); d = int(noted("v%d" % _vanes.size(), WANT[k] if k < free else d)); var v := {"n": n, "k": k, "i": mine, "all": _vanes.size(), "d": d, "spin": d * PI * 0.5}; _vanes.append(v); n.rotation.y = v.spin
	spot(at + Vector3(0, 1.6, 0), 2.0, "vane", func(): _spin(v), func(): return free <= k and _slip < 0.0 and _t - _swung > 0.9)


## Turning one turns the next one along with it. When they all agree, that's the wind.
func _spin(v: Dictionary) -> void:
	_swung = _t; _last = v.k; main.sound.play("vane", -9.0, randf_range(0.95, 1.05)); main.sound.play("whoosh", -12.0)
	for u in _vanes: if u.k == v.k and (u.i == v.i or u.i == v.i + 1): u.d = (u.d + 1) % 4; note("v%d" % u.all, u.d)
	if not _right(v.k): main.sound.note(v.d * 2 % 5, "bell", -20.0)
	elif v.k == free: _slip = 0.0; main.ui.say("suburbia_2", 0.5)
	else: main.sound.note(4, "bell", -14.0); main.ui.say("suburbia_held", 0.5)          # (it'll let go here once it has further back)


func _right(k: int) -> bool: return _vanes.filter(func(u): return u.k == k).all(func(u): return u.d == WANT[k])


## The yellow door, before anything's been let go of.
func _try() -> void:
	_tried = _t; main.sound.play("click", -7.0, 0.62); main.ui.say("suburbia_tied%d" % free)


## Where the wind takes the kite now. Until it's free it can only swing round the roof it's caught on.
func _wants() -> Vector3:
	if free >= 3: return home_of(OUT) + Vector3(9.0, 47.0, -14.0)
	var c := stack(KNOTS[2]); var k := maxi(_last, free); var all := _vanes.filter(func(v): return v.k == k); var d := Vector3.ZERO
	for v in all: d += WAYS[v.d]
	d /= maxf(all.size(), 1.0); return c + Vector3(14.0, 38.0, -10.0) * 0.6 + d * 34.0 + Vector3(0, 11.0, 0)


## The part that's lying about: from the platform's fence, over hedges and along lanes, across the roofs it's still caught on, and down to the yellow door.
func _lay() -> void:
	var runs := []; var s := [stack(KNOTS[0]), stack(KNOTS[1]), stack(OUT)]; var h := home_of(OUT)
	var way := [[Vector3(-6.3, 1.3, -4.2), Vector3(1.6, 2.0, -7.0), Vector3(18.0, 1.35, -9.0), Vector3(22.0, 1.35, -9.4), Vector3(38.0, 1.40, -8.4), Vector3(42.0, 1.40, -8.0), Vector3(57.8, 1.5, -11.0), Vector3(64.0, 3.35, s[0].z), s[0]],
		[s[0], Vector3(74.4, 2.9, -13.8), Vector3(79.0, 1.6, -20.0), Vector3(82.0, 2.2, -20.4), Vector3(s[1].x, 2.0, -30.5), Vector3(s[1].x, 3.4, -36.0), s[1]],
		[s[1], Vector3(95.2, 2.8, -40.4), Vector3(98.0, 1.5, -48.0), Vector3(118.1, 2.1, -46.15), Vector3(141.9, 2.1, -57.86), Vector3(157.85, 1.26, -58.4), Vector3(157.85, 1.26, -62.2), Vector3(157.85, 1.26, -68.2), Vector3(157.85, 1.26, -72.2), h + Vector3(1.6, 4.62, -3.14), h + Vector3(1.6, 6.44, -1.36), s[2]]]
	for i in range(free, 3): runs.append([PackedVector3Array(way[i]), 0.16, 0.35])
	_string.lay(runs, 8)
	# from the chimney over the front of the roof, past the porch, three times round its post, and to the handle in a bow
	var post := Vector3(0.80, 0, 3.38); var hold := Vector3(0.40, 1.12, 2.80); var round := PackedVector3Array(); var bow := PackedVector3Array(); var ends := []
	for i in 53: var a := -0.6 - i * TAU / 16.0; round.append(h + post + Vector3(cos(a), 0, sin(a)) * (0.050 / maxf(absf(cos(a)), absf(sin(a))) * 0.7 + 0.022) + Vector3(0, 1.60 - i * 0.0042 - 0.012 * sin(i * 0.31), 0))
	if free < 3:
		runs = [[PackedVector3Array([h + Vector3(1.6, 6.58, -0.72), h + Vector3(1.6, 6.42, -0.44)]), 0.0, 0.0], [PackedVector3Array([h + Vector3(1.6, 6.42, -0.44), h + Vector3(1.6, 4.60, 3.13)]), 0.03, 0.4], [PackedVector3Array([h + Vector3(1.6, 4.60, 3.13), h + Vector3(1.0, 2.52, 3.47)]), 0.0, 0.3], [PackedVector3Array([h + Vector3(1.0, 2.52, 3.47), round[0]]), 0.0, 0.2], [round, 0.0, 0.0], [PackedVector3Array([round[-1], h + hold]), 0.02, 0.2]]
		for i in 25: var a := TAU * i / 24.0; var k := 1.0 / (1.0 + sin(a) * sin(a)); bow.append(h + hold + Vector3(cos(a) * 0.135 * k, sin(a) * cos(a) * 0.12 * k - absf(cos(a)) * 0.030, 0.018 + 0.016 * sin(a)))
		for q in [[-0.05, -0.24], [0.06, -0.31]]: ends.append([PackedVector3Array([h + hold + Vector3(0, 0, 0.02), h + hold + Vector3(q[0] * 0.6, q[1] * 0.4, 0.03), h + hold + Vector3(q[0], q[1], 0.012)]), 0.0, 0.4])
		runs.append([bow, 0.0, 0.0])
	else: runs = [[round, 0.0, 0.0]]; ends = [[PackedVector3Array([round[-1], h + Vector3(0.89, 0.92, 3.43), h + Vector3(0.90, 0.30, 3.45), h + Vector3(1.02, 0.05, 3.62), h + Vector3(1.24, 0.03, 3.70)]), 0.0, 0.0]]          # (let go: an end of it's left hanging)
	_tie.lay(runs + ends, 4)


func _open(now := false) -> void:
	_leaf.get_meta("bar").collision_layer = 0
	if now: _leaf.rotation.y = 1.9
	else: create_tween().tween_property(_leaf, "rotation:y", 1.9, 2.4).set_trans(Tween.TRANS_SINE)


func _loose() -> void:
	free += 1; note("free", free); _slip = -1.0; _lay(); _last = 0; for i in 4: main.sound.note(free * 2 + i, "bell", -13.0 + i)
	main.ui.say("suburbia_%d" % (free + 2))
	if free >= 3: main.sound.play("whoosh", -5.0); _open(); finish(); create_tween().tween_property(_glow, "scale", Vector3(2.4, 3.0, 1.0), 5.0)
	elif _right(free): _slip = 0.0          # (somebody's been there already)


func tick(delta: float) -> void:
	_t += delta; var w: Walker = main.walker; var dt := minf(delta, 0.05)
	for v in _vanes:
		var to: float = v.spin + angle_difference(v.spin, v.d * PI * 0.5); v.spin = lerpf(v.spin, to, 1.0 - exp(-dt * 3.0)); v.n.rotation.y = v.spin + sin(_t * 1.7 + v.all) * 0.045
	if _slip >= 0.0:
		_slip += delta
		if _slip > 4.2: _loose()
	var to := _wants() + Vector3(sin(_t * 0.21) * 5.0, sin(_t * 0.33) * 2.4, cos(_t * 0.17) * 4.0); _at = _at.lerp(to, 1.0 - exp(-dt * (0.55 if free < 3 else 0.35)))
	var root := stack(OUT); var shake := sin(_t * 9.0) * 0.25 * smoothstep(0.0, 1.0, _slip) if _slip >= 0.0 else 0.0
	var pts := PackedVector3Array([root, root + Vector3(shake, 0.5, 0), _at]); _pull.lay([[pts, 0.0 if free >= 3 else 1.6, 0.4]], 14)
	var face := (root - _at).normalized(); var up := (Vector3.UP + (_at - root).normalized() * 0.6).normalized(); var x := up.cross(face).normalized(); kite.global_transform = Transform3D(Basis(x, up, x.cross(up)).rotated(face, sin(_t * 0.6) * 0.10).scaled(Vector3.ONE * 15.0), _at)
	var tail := PackedVector3Array(); var foot := kite.to_global(Vector3(0, -0.53, 0)); for i in 9: tail.append(foot + Vector3(sin(_t * 1.1 - i * 0.7) * 0.32 * i, -2.1 * i, cos(_t * 0.8 - i * 0.6) * 0.30 * i))
	_tail.lay([[tail, 0.0, 0.0]], 4)
	if free < 3: _leaf.rotation.y = 0.022 * sin((_t - _tried) * 34.0) * exp(-(_t - _tried) * 5.0) if _t - _tried < 1.2 else 0.0          # (it gives a little, and that's all)
	under = "stone" if field.bare_at(w.position) else "grass"
	if w.position.distance_to(home_of(TEA)) < 2.6 and not has_meta("tea"): set_meta("tea", true); main.ui.say("suburbia_tea"); main.sound.note(5, "bell", -14.0)
	if finished and w.position.y < -2.6: leave()


func breathed(n: int) -> void: if n == 2: main.ui.say("suburbia_sit")
func allowed(p: Vector3) -> bool: return not field.bare_at(p)
func _where(p: Vector3) -> Variant: return p if p.y > 0.14 and p.y < 0.4 else super(p)          # (on the platform too, and indoors)


func next() -> Array:
	if finished: return ["n_chimney", home_of(OUT) + Vector3(0, 1.3, 2.9)]
	if _slip >= 0.0: return []
	var c := home_of(KNOTS[free]); var p: Vector3 = main.walker.position
	if Vector2(p.x - c.x, p.z - c.z).length() > 16.0: return ["n_string", stack(KNOTS[free])]
	for v in _vanes: if v.k == free and v.d != WANT[free]: return ["n_vane", v.n.position]
	return []
