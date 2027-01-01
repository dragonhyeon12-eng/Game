extends Plain
## 8, ETERNAL SUBURBIA: the pink house, for miles. A kite as big as one of them has tied somebody's yellow door shut: its string is knotted round three letter boxes on the way there.

const ROWS := 4
const COLS := 9
const PINK := Color(0.93, 0.70, 0.74)
const OUT := Vector2i(8, 2)             # the house with the way down
const TEA := Vector2i(2, 1)             # and the one with the table set
const KNOTS := [Vector2i(3, 0), Vector2i(4, 1), OUT]          # whose letter boxes the string's knotted round; the last is the house it leads to
# and those letter boxes, just as they lean (tools/bake/suburb.py, lot)
const BOXES := [Transform3D(Basis(Vector3(0.9999, 0.0076, -0.0078), Vector3(-0.0074, 0.9997, 0.0247), Vector3(0.0080, -0.0246, 0.9997)), Vector3(71.15, 0, -5.65)),
	Transform3D(Basis(Vector3(0.9736, 0.0152, -0.2278), Vector3(0.0038, 0.9966, 0.0828), Vector3(0.2283, -0.0815, 0.9702)), Vector3(88.85, 0, -31.65)),
	Transform3D(Basis(Vector3(0.9859, 0.0067, -0.1669), Vector3(-0.0100, 0.9998, -0.0188), Vector3(0.1667, 0.0202, 0.9858)), Vector3(171.15, 0, -57.65))]
const TOP := Vector3(0, 1.268, 0.145)   # where the bow sits, on one of them
const LONG := 4.4                       # seconds it takes to undo one
const RED := Color(0.90, 0.30, 0.24)
var kite: MeshInstance3D
var knots := 0                          # which are undone, a bit for each
var free := 0                           # and how many
var _string: Cord
var _pull: Cord
var _tail: Cord
var _at := Vector3.ZERO
var _t := 0.0
var _knot: Cord                         # the one you're at
var _at_it := -1                        # which that is
var _far := 0.0                         # how far you've got with it
var _pick := 0.0
var _leaf: Node3D                       # the yellow door
var _tie: Cord                          # what holds the yellow door shut
var _tried := -9.0
var _tug := 0.0                         # how hard the kite's just pulled


func home_of(c: Vector2i) -> Vector3: return Vector3(10.0 + 20.0 * c.x, 0, -13.0 - 26.0 * c.y)
func on_box(k: int, p: Vector3) -> Vector3: return BOXES[k] * p


func build() -> void:
	var sun := Vector3(0.60, 0.60, 0.53).normalized(); shaded = Vector4(-30, -114, 1.0 / 240.0, 1.0 / 128.0); shade_out = Vector3(1.57, 1.576, 1.558); tune = "hill"; air = "summer"; under = "grass"; haze = Vector4(0.70, 0.85, 0.98, 0.0026); bed = 1
	var day := {"age": 0.08, "to_key": sun, "key": Vector3(0.50, 0.47, 0.38), "above": Vector3(0.72, 0.77, 0.86), "below": Vector3(0.60, 0.62, 0.54), "outside": 1.0}; light(day); sunny = Vector4(sun.x, sun.y, sun.z, 0.4); cloudy = 0.55; film = {"sat": 0.92, "vivid": 0.08, "low": Vector3(0.95, 0.98, 1.05), "high": Vector3(1.02, 1.0, 0.97), "contrast": 1.05}
	sky({"top": Vector3(0.29, 0.49, 0.80), "middle": Vector3(0.48, 0.67, 0.89), "low": Vector3(0.76, 0.87, 0.95), "sun": sun, "glow": 0.35, "wisp": Kit.grain(), "wisps": 0.40, "disc": 0.6, "hills": 0.03})
	for c in [[1, Vector3(-460, 130, -320), 200], [3, Vector3(520, 150, 130), 230], [0, Vector3(-200, 170, 520), 200], [2, Vector3(280, 210, -560), 190], [0, Vector3(420, 120, -420), 150]]: cloud(c[0], c[1], c[2], Vector3.ONE, Vector3.ONE, 0.92)
	motes = {"box": 9.0, "amount": 0.5, "open": 1.0, "size": 1.4, "colour": Vector3(1.0, 1.0, 0.94), "drift": Vector3(0.3, 0.03, 0.0)}
	litter = {"stones": Vector3(0.02, 0.45, 0.08), "flats": Vector3(0.02, 0.22, 0.22), "papers": 0.05, "twigs": Vector3(0, 0.10, 0.16), "leaf_a": Vector3(0.36, 0.44, 0.16), "leaf_b": Vector3(0.74, 0.60, 0.24), "wind": Vector2(0.35, 0.14)}; bounds = Rect2(-14.5, -109.0, 199.0, 113.5); start = Vector3(-9.0, 0.32, -0.4); start_yaw = -PI * 0.5; knots = int(noted("knots", 0)); free = _many(knots); lowest = -9.0
	field = Field.new(); add_child(field); var bare := []
	for r in ROWS + 1: bare.append(Rect2(-30, -26.0 * r - 5.4, 240, 10.8))
	for c in COLS + 2: bare.append(Rect2(20.0 * c - 1.7, -112, 3.4, 120))
	for c in COLS: for r in ROWS: var p := home_of(Vector2i(c, r)); bare.append(Rect2(p.x - 3.8, p.z - 3.0, 7.6, 6.0)); bare.append(Rect2(p.x - 0.8, p.z + 2.6, 1.6, 6.0))
	field.level(Rect2(-30, -114, 240, 128), 0.5, bare, Color(0.42, 0.51, 0.235), sun, 0.85, 0.75, "suburbia_lawn")
	_ground(); _houses(); _kerbs(); halt(Vector3(-10, 0, -0.5), "suburbia"); _exit(); _tea(); _signs(); b.done(self, look)
	_string = Cord.new(RED, 0.012, 0.05, 0.0012); add_child(_string); _pull = Cord.new(RED, 0.012, 0.20, 0.0012); add_child(_pull); _tail = Cord.new(Color(0.98, 0.86, 0.50), 0.05, 0.5, 0.0016, Cord.TAPE); add_child(_tail); _tie = Cord.new(RED, 0.012, 0.03, 0.0012); add_child(_tie); _knot = Cord.new(RED, 0.014, 0.0, 0.0012); add_child(_knot); for c in [_string, _pull, _tail, _tie, _knot]: c.lit(day)
	kite = prop("kite"); kite.scale = Vector3.ONE * 15.0; _at = _wants(); _lay()
	for k in 3: spot(on_box(k, Vector3(0, 1.20, 0.14)), 1.9, "untie", func(): _begin_on(k), func(): return not undone(k) and _at_it != k)
	spot(home_of(OUT) + Vector3(0, -1.9, -2.6), 2.4, "down", leave, func(): return finished); spot(home_of(OUT) + Vector3(0.2, 1.3, 2.75), 2.6, "yellow", _try, func(): return free < 3 and _t - _tried > 1.2)
	for x in [-0.86, 0.86]: sow([[home_of(OUT) + Vector3(x, 0, 6.0), Vector2(0.26, 1.7)]], 30.0, 0.85, 8 + int(x * 3.0), 1.15)          # (the only garden with anything planted in it)
	main.ui.say("suburbia_0", 4.0); main.ui.say("suburbia_1", 6.0)
	if free >= 3: finish.call_deferred(); _open(true)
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
func _house(p: Blocks, hollow: bool, door: Color, back := []) -> void:
	var w := 3.5; var d := 2.7; var eave := 2.95; var peak := 5.55; var trim := Color(0.97, 0.96, 0.94); var base := Color(0.72, 0.70, 0.68); var holes := [[2.98, 4.02, 0.16, 2.24]]
	p.span(Vector3(-w - 0.05, 0, -d - 0.05), Vector3(w + 0.05, 0.16, d + 0.05), base, Blocks.BRICK, not hollow, "xXzZ" if hollow else "xXzZY")
	p.wall(Vector3(-w, 0, d - 0.06), Vector3(w, 0, d - 0.06), 0.16, eave, 0.12, PINK, Blocks.PLANK, holes); p.wall(Vector3(-w, 0, -d + 0.06), Vector3(w, 0, -d + 0.06), 0.16, eave, 0.12, PINK, Blocks.PLANK, back)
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
	p.put("chimney", Vector3(1.6, 3.7, -0.9))
	for e in [[1, 1, 0.0], [1, -1, PI * 0.5], [-1, -1, PI], [-1, 1, -PI * 0.5]]: p.put("corner_board", Vector3(e[0] * w, 0.16, e[1] * d), e[2])
	p.put("doorcase", Vector3(0, 0, d)); p.put("porch", Vector3(0, 0, d)); p.bar(Vector3(-0.98, 0, d), Vector3(0.98, 0.12, d + 0.82))
	if not hollow: _door(p, Vector3(0, 0, d - 0.036), door)


func _door(p: Blocks, at: Vector3, c: Color) -> void:
	p.put("front_door", at, 0.0, c)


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
	far.tri(Vector3(-3.5, 2.95, 2.7), Vector3(3.5, 2.95, 2.7), Vector3(0, 5.55, 2.7), PINK, Blocks.PLANK); far.tri(Vector3(3.5, 2.95, -2.7), Vector3(-3.5, 2.95, -2.7), Vector3(0, 5.55, -2.7), PINK, Blocks.PLANK); far.box(Vector3(1.6, 4.9, -0.9), Vector3(0.62, 2.4, 0.62), Color(0.40, 0.17, 0.14), Blocks.BRICK, 0.0, false, "xXzZ"); far.box(Vector3(1.6, 6.15, -0.9), Vector3(0.74, 0.12, 0.74), Color(0.50, 0.44, 0.41), Blocks.PLAIN, 0.0, false, "xXzZY"); far.box(Vector3(1.6, 6.32, -0.9), Vector3(0.24, 0.24, 0.24), Color(0.66, 0.36, 0.26), Blocks.PLAIN, 0.0, false, "xXzZY"); far.box(Vector3(0, 1.2, 2.72), Vector3(1.0, 2.1, 0.05), Color(0.96, 0.95, 0.93), Blocks.PLAIN, 0.0, false, "Z")
	for s in [-1, 1]:
		far.box(Vector3(s * 2.05, 1.55, 2.705), Vector3(1.24, 1.44, 0.03), Color(0.95, 0.94, 0.92), Blocks.PLAIN, 0.0, false, "Z"); far.box(Vector3(s * 1.6, 1.55, -2.705), Vector3(1.24, 1.44, 0.03), Color(0.95, 0.94, 0.92), Blocks.PLAIN, 0.0, false, "z"); far.box(Vector3(s * 3.90, 2.62, 0), Vector3(0.05, 0.16, 6.2), Color(0.95, 0.94, 0.92), Blocks.PLAIN, 0.0, false, "xX")
		var f: float = 3.1 * s; var u := Vector3(0, 0.17, 0); var t := Color(0.95, 0.94, 0.92); var mid := Vector3(0, 5.62, f); for e in [-1, 1]: var a := Vector3(e * 3.92, 2.58, f); far.quad(a if e * s < 0 else mid, mid if e * s < 0 else a, (mid if e * s < 0 else a) + u, (a if e * s < 0 else mid) + u, t)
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
	for q in [["sofa", Vector3(2.92, 0.165, 0.2), -PI * 0.5, Vector3(0.42, 0.7, 0.78)], ["planter", Vector3(2.95, 0.165, -2.15), 0.0, Vector3(0.18, 0.9, 0.18)], ["bookcase", Vector3(-3.19, 0.165, 1.78), PI * 0.5, Vector3(0.18, 1.85, 0.55)], ["armchair", Vector3(-2.7, 0.165, -2.0), 0.55, Vector3(0.40, 0.85, 0.40)], ["standard_lamp", Vector3(-1.75, 0.165, -2.25), 1.0, Vector3(0.12, 1.4, 0.12)]]: b.put(q[0], q[1], q[2]); b.bar(q[1] - Vector3(q[3].x, 0, q[3].z), q[1] + q[3])
	b.here = was
	_leaf = part(func(q: Blocks): _door(q, Vector3(0.52, 0, 0), YELLOW)); _leaf.position = p + Vector3(-0.52, 0, 2.66); moves(_leaf, Vector3(1.0, 2.1, 0.07), Vector3(0.52, 1.05, 0))
	var bar := StaticBody3D.new(); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.2, 2.2, 0.2); c.shape = sh; bar.add_child(c); bar.position = p + Vector3(0, 1.2, 2.64); add_child(bar); _leaf.set_meta("bar", bar)
	_glow = glow(p + Vector3(0, 1.3, 2.9), 0.01, Vector3(1.0, 0.86, 0.55), 0.45)


const YELLOW := Color(0.96, 0.76, 0.28)


## Papered walls and a floor.
func _inside(hole := false, back := false) -> void:
	var paper := Color(0.97, 0.90, 0.84); var y0 := 0.16
	if hole:                               # (something dark under the joints of the boards, and not nothing)
		for q in [[-3.38, -1.0, -2.58, 2.58], [1.0, 3.38, -2.58, 2.58], [-1.0, 1.0, 1.44, 2.58]]:
			var pm := PlaneMesh.new(); pm.size = Vector2(q[1] - q[0], q[3] - q[2]); var mi := MeshInstance3D.new(); mi.mesh = pm; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.30, 0.19, 0.12); mi.material_override = m; add_child(mi); mi.transform = b.here * Transform3D(Basis.IDENTITY, Vector3((q[0] + q[1]) * 0.5, y0 - 0.012, (q[2] + q[3]) * 0.5))
	if hole: for q in [[-3.38, -1.0, -2.58, 2.58], [1.0, 3.38, -2.58, 2.58], [-1.0, 1.0, 1.4, 2.58]]: b.span(Vector3(q[0], 0.0, q[2]), Vector3(q[1], y0, q[3]), Color(0.80, 0.62, 0.44), Blocks.BOARD, true, "YzZxX")
	else: b.span(Vector3(-3.38, 0.0, -2.58), Vector3(3.38, y0, 2.58), Color(0.80, 0.62, 0.44), Blocks.BOARD, true, "Y")
	if not back: b.quad(Vector3(-3.38, y0, -2.57), Vector3(3.38, y0, -2.57), Vector3(3.38, 2.9, -2.57), Vector3(-3.38, 2.9, -2.57), paper)
	b.quad(Vector3(-3.37, y0, 2.57), Vector3(-3.37, y0, -2.57), Vector3(-3.37, 2.9, -2.57), Vector3(-3.37, 2.9, 2.57), paper); b.quad(Vector3(3.37, y0, -2.57), Vector3(3.37, y0, 2.57), Vector3(3.37, 2.9, 2.57), Vector3(3.37, 2.9, -2.57), paper)
	for q in [[3.38, 0.52, y0, 2.9], [-0.52, -3.38, y0, 2.9], [0.52, -0.52, 2.24, 2.9]]: b.quad(Vector3(q[0], q[2], 2.57), Vector3(q[1], q[2], 2.57), Vector3(q[1], q[3], 2.57), Vector3(q[0], q[3], 2.57), paper)
	b.quad(Vector3(-3.38, 2.9, -2.58), Vector3(3.38, 2.9, -2.58), Vector3(3.38, 2.9, 2.58), Vector3(-3.38, 2.9, 2.58), Color(0.98, 0.97, 0.95))


## The secret: the table's set for two, and the tea's still hot.
func _tea() -> void:
	var p := home_of(TEA); var was := b.here; b.here = Transform3D(Basis.IDENTITY, p); _house(b, true, Color(0.96, 0.95, 0.93)); _inside()
	b.put("table", Vector3(0, 0.165, -0.6)); b.put("teapot", Vector3(0.02, 0.892, -0.72), 0.5); b.bar(Vector3(-0.8, 0.16, -1.12), Vector3(0.8, 0.89, -0.08)); b.put("dresser", Vector3(-2.7, 0.165, -2.1)); b.bar(Vector3(-3.33, 0.16, -2.46), Vector3(-2.07, 0.99, -1.74)); b.put("vase", Vector3(-2.7, 0.986, -2.1))
	for s in [-1, 1]:
		b.put("dining_chair", Vector3(s * 1.15, 0.165, -0.6), -s * PI * 0.5 + 0.12); b.bar(Vector3(s * 1.15 - 0.23, 0.16, -0.83), Vector3(s * 1.15 + 0.23, 0.63, -0.37)); b.put("saucer", Vector3(s * 0.40, 0.891, -0.42)); b.put("teacup", Vector3(s * 0.40, 0.897, -0.42), s * 1.2); glow(p + Vector3(s * 0.40, 1.05, -0.42), 0.26, Vector3(1.0, 0.97, 0.92), 0.16)
	for q in [["bookcase", Vector3(3.19, 0.165, -1.05), -PI * 0.5, Vector3(0.18, 1.85, 0.55)], ["armchair", Vector3(-2.75, 0.165, 1.75), 2.5, Vector3(0.40, 0.85, 0.40)], ["standard_lamp", Vector3(-2.05, 0.165, 2.25), 0.6, Vector3(0.12, 1.4, 0.12)], ["planter", Vector3(3.05, 0.165, -2.2), 0.0, Vector3(0.18, 0.9, 0.18)]]: b.put(q[0], q[1], q[2]); b.bar(q[1] - Vector3(q[3].x, 0, q[3].z), q[1] + q[3])
	b.here = was
	var g := part(func(q: Blocks): _door(q, Vector3(0.52, 0, 0), Color(0.96, 0.95, 0.93))); g.position = p + Vector3(-0.52, 0, 2.66); g.rotation.y = 1.9; moves(g, Vector3(1.0, 2.1, 0.07), Vector3(0.52, 1.05, 0))
	seat(p + Vector3(-1.13, 1.32, -0.6), -PI * 0.5, p + Vector3(-1.0, 0.18, 0.3), 1.4, -0.12); sow([[p + Vector3(-2.7, 1.13, -2.1), Vector2(0.03, 0.03)]], 900.0, 1.0, 4, 0.9)


func _signs() -> void:
	# [where, which way it faces, which]
	for q in [[Vector3(1.9, 0, -5.9), 0.35, 0], [Vector3(38.0, 0, 5.9), PI - 0.3, 5], [Vector3(58.1, 0, -5.9), 0.3, 1], [Vector3(61.9, 0, -5.9), 0.2, 3], [Vector3(81.9, 0, -20.1), PI + 0.3, 2], [Vector3(98.1, 0, -31.9), 0.2, 4], [Vector3(118.1, 0, -46.1), PI - 0.5, 6], [Vector3(141.9, 0, -57.9), 0.2, 1], [Vector3(41.9, 0, -31.9), 0.3, 7], [Vector3(178.0, 0, -5.9), 0.0, 9], [Vector3(121.9, 0, -83.9), 0.4, 4], [Vector3(161.9, 0, -57.9), 0.2, 8]]:
		var p: Vector3 = q[0]; var t: float = q[1]; b.put("street_sign", p, t); b.bar(p - Vector3(0.05, 0, 0.05), p + Vector3(0.05, 2.7, 0.05))
		label(p + Vector3(0, 2.36, 0) + Vector3(sin(t), 0, cos(t)) * 0.076, t, "", 0.20, Color(0.99, 0.99, 0.97), 1.42, "sign_%d" % q[2])


# ---------------------------------------------------------------- the string

static func _many(bits: int) -> int: return (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1)
func undone(k: int) -> bool: return knots & (1 << k) != 0


## The yellow door, before they've all been let go of.
func _try() -> void:
	_tried = _t; main.sound.play("click", -7.0, 0.62); main.hands.reach("pull", home_of(OUT) + Vector3(0.40, 1.12, 2.85)); main.ui.say("suburbia_tied%d" % free)


## Where the kite's line goes up from: the last letter box, or if that's undone, the corner of the porch.
func _root() -> Vector3: return home_of(OUT) + Vector3(1.0, 2.52, 3.50) if undone(2) else on_box(2, TOP)


## Where the wind has the kite: over the road by the yellow door, and higher with each knot.
func _wants() -> Vector3: return home_of(OUT) + Vector3(9.0, 34.0 + free * 4.0, 12.0 if free < 3 else 2.0)


## The part that's lying about: from the platform's fence, over hedges and along lanes, from letter box to letter box, and to the yellow door.
func _lay() -> void:
	var runs := []; var h := home_of(OUT); var s := []
	for k in 3: s.append(on_box(k, TOP) if not undone(k) else Vector3(BOXES[k].origin.x + 0.42, 0.02, BOXES[k].origin.z + 0.35))          # (where it's been let go, it's on the grass)
	var way := [[Vector3(-6.3, 1.3, -4.2), Vector3(1.6, 2.0, -7.0), Vector3(18.0, 1.35, -9.0), Vector3(22.0, 1.35, -9.4), Vector3(38.0, 1.40, -8.4), Vector3(42.0, 1.40, -8.0), Vector3(57.85, 1.26, -9.6), Vector3(62.15, 1.26, -9.0), s[0]],
		[s[0], Vector3(77.85, 1.26, -8.3), Vector3(82.15, 1.26, -9.4), Vector3(81.95, 2.15, -20.05), s[1]],
		[s[1], Vector3(97.85, 1.26, -34.4), Vector3(97.85, 1.26, -43.6), Vector3(118.1, 2.1, -46.05), Vector3(141.9, 2.1, -57.86), Vector3(157.85, 1.26, -58.6), Vector3(161.9, 2.1, -57.86), s[2]]]
	if free == 3: for i in 3: for j in range(1 if i == 0 else 0, way[i].size()): way[i][j] = Vector3(way[i][j].x, minf(way[i][j].y, 1.06), way[i][j].z)
	for w in way: runs.append([PackedVector3Array(w), 0.16, 0.35])
	for k in 3:
		if undone(k): runs.append([_curl(BOXES[k].origin + Vector3(0.42, 0.02, 0.35)), 0.0, 0.0])
	_string.lay(runs, 8); _knots()
	# from the last of them to the corner of the porch, three times round its post, and to the handle in a bow
	var post := Vector3(0.80, 0, 3.38); var hold := Vector3(0.40, 1.12, 2.80); var round := PackedVector3Array(); var ends := []
	for i in 53: var a := -0.6 - i * TAU / 16.0; round.append(h + post + Vector3(cos(a), 0, sin(a)) * (0.050 / maxf(absf(cos(a)), absf(sin(a))) * 0.7 + 0.022) + Vector3(0, 1.60 - i * 0.0042 - 0.012 * sin(i * 0.31), 0))
	if free < 3:
		runs = [[PackedVector3Array([h + Vector3(1.0, 2.52, 3.50), round[0]]), 0.0, 0.2], [round, 0.0, 0.0], [PackedVector3Array([round[-1], h + hold]), 0.02, 0.2]]
		if not undone(2): runs.append([PackedVector3Array([s[2], h + Vector3(1.0, 2.52, 3.50)]), 0.05, 0.3])
		for q in _bow(Transform3D(Basis.IDENTITY, h + hold), 1.0): ends.append(q)
	else: runs = [[round, 0.0, 0.0]]; ends = [[PackedVector3Array([round[-1], h + Vector3(0.89, 0.92, 3.43), h + Vector3(0.90, 0.30, 3.45), h + Vector3(1.02, 0.05, 3.62), h + Vector3(1.24, 0.03, 3.70)]), 0.0, 0.0]]          # (let go: an end of it's left hanging)
	_tie.lay(runs + ends, 4)


## An end of string that's been dropped.
func _curl(at: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array(); for i in 30: var a := i * 0.42; var r := 0.05 + 0.006 * i; out.append(at + Vector3(cos(a) * r - 0.05 + i * 0.004, 0.006 * (i % 7) * 0.5, sin(a) * r * 0.8))
	return out


## A bow: two loops and two ends. `k`: how much of it there is left.
func _bow(t: Transform3D, k: float) -> Array:
	var bow := PackedVector3Array(); var out := []
	for i in 25: var a := TAU * i / 24.0; var q := 1.0 / (1.0 + sin(a) * sin(a)); bow.append(t * Vector3(cos(a) * 0.135 * q * k, sin(a) * cos(a) * 0.12 * q * k - absf(cos(a)) * 0.030 * k, 0.018 + 0.016 * sin(a)))
	out.append([bow, 0.0, 0.0])
	for q in [[-0.05, -0.24], [0.06, -0.31]]: var l := 1.0 + (1.0 - k) * 0.9; out.append([PackedVector3Array([t * Vector3(0, 0, 0.02), t * Vector3(q[0] * 0.6, q[1] * 0.4 * l, 0.03), t * Vector3(q[0], q[1] * l, 0.012)]), 0.0, 0.0])
	return out


## Round a letter box and the board it stands on, `n` times, and the bow on the front of it.
func _knots() -> void:
	var runs := []
	for k in 3:
		if undone(k): continue
		var p := smoothstep(0.0, 1.0, _far) if _at_it == k else 0.0; var t: Transform3D = BOXES[k]; var n := 6.0 * (1.0 - smoothstep(0.30, 0.96, p)); var pts := PackedVector3Array(); var give := p * 0.010; var z0 := 0.118
		for i in int(n * 16.0) + 2:          # (a turn: along under the board, up one side, over the top, and down the other)
			var u := minf(i / 16.0, n); var a := fposmod(u, 1.0) * 4.0; var z := z0 + fposmod(u * 0.37, 1.0) * 0.050 + floorf(u) * 0.004; var q: Vector2; var r := 0.0945 + give + 0.0022 * floorf(u)
			if a < 1.0: q = Vector2(lerpf(-0.100, 0.100, a), 1.032 - give)
			elif a < 1.8: q = Vector2(0.100 + give, lerpf(1.032, 1.165, (a - 1.0) / 0.8))
			elif a < 3.2: var f := (a - 1.8) / 1.4 * PI; q = Vector2(cos(f) * r, 1.165 + sin(f) * r)
			else: q = Vector2(-0.100 - give, lerpf(1.165, 1.032, (a - 3.2) / 0.8))
			pts.append(t * Vector3(q.x, q.y, z))
		runs.append([pts, 0.0, 0.0])
		if p > 0.02: var e := pts[-1]; runs.append([PackedVector3Array([e, e + Vector3(0.05 + 0.03 * sin(_t * 9.0), -0.10 - 0.15 * p, 0.05), e + Vector3(0.10 * sin(_t * 5.0), -0.22 - 0.55 * p, 0.10 + 0.03 * cos(_t * 7.0))]), 0.0, 0.0])
		var bow := 1.0 - smoothstep(0.02, 0.34, p); if bow > 0.02: runs += _bow(t * Transform3D(Basis(Vector3.RIGHT, -0.75), TOP + Vector3(0, 0.004, 0.02)), bow * 0.95)
	_knot.lay(runs, 2); _knot.visible = not runs.is_empty()


## You start on a knot. It comes undone while you stay by it.
func _begin_on(k: int) -> void: _at_it = k; _far = 0.0; _pick = 0.0; main.sound.play("paper", -14.0, 1.3); if free == 0: main.ui.say("suburbia_2", 1.2)


func _undo(delta: float) -> void:
	var at := on_box(_at_it, Vector3(0, 1.235, 0.17)); var d: Vector3 = at - main.walker.cam.global_position
	if Vector2(d.x, d.z).length() > 2.3: _at_it = -1; _far = 0.0; _knots(); return
	_far += delta / LONG; _pick -= delta; main.hands.work("untie", at); _knots()
	if _pick < 0.0: _pick = randf_range(0.5, 0.9); main.sound.play("rope", -13.0, randf_range(0.9, 1.15))
	if _far >= 1.0: var k := _at_it; _at_it = -1; _far = 0.0; _loose(k)


func _open(now := false) -> void:
	_leaf.get_meta("bar").collision_layer = 0
	if now: _leaf.rotation.y = 1.9
	else: create_tween().tween_property(_leaf, "rotation:y", 1.9, 2.4).set_trans(Tween.TRANS_SINE)


func _loose(k: int) -> void:
	knots |= 1 << k; free = _many(knots); note("knots", knots); _lay(); _tug = 1.0; main.sound.play("whoosh", -9.0); for i in 4: main.sound.note(free * 2 + i, "bell", -13.0 + i)
	main.ui.say("suburbia_%d" % (free + 2))
	if free >= 3: main.sound.play("whoosh", -5.0); _open(); finish(); create_tween().tween_property(_glow, "scale", Vector3(2.4, 3.0, 1.0), 5.0)


func tick(delta: float) -> void:
	_t += delta; var w: Walker = main.walker; var dt := minf(delta, 0.05)
	if _at_it >= 0: _undo(delta)
	_tug = move_toward(_tug, 0.0, dt * 0.5)
	var to := _wants() + Vector3(sin(_t * 0.21) * 5.0, sin(_t * 0.33) * 2.4 + _tug * 9.0, cos(_t * 0.17) * 4.0); _at = _at.lerp(to, 1.0 - exp(-dt * (0.35 + _tug)))
	var root := _root(); var shake := sin(_t * 9.0) * 0.06 * _tug
	if free < 3: _pull.lay([[PackedVector3Array([root, root.lerp(_at, 0.06) + Vector3(shake, 0, 0), _at]), 0.9, 0.4]], 14)
	else:                                  # (nobody's got hold of it now)
		var loose := PackedVector3Array(); for i in 8: loose.append(_at + Vector3(sin(_t * 0.7 - i * 0.5) * 0.5 * i, -2.9 * i, cos(_t * 0.6 - i * 0.4) * 0.45 * i))
		_pull.lay([[loose, 0.0, 0.3]], 4)
	var face := (root - _at).normalized(); var up := (Vector3.UP + (_at - root).normalized() * 0.6).normalized(); var x := up.cross(face).normalized(); kite.global_transform = Transform3D(Basis(x, up, x.cross(up)).rotated(face, sin(_t * 0.6) * 0.10 + sin(_t * 7.0) * 0.12 * _tug).scaled(Vector3.ONE * 15.0), _at)
	var tail := PackedVector3Array(); var foot := kite.to_global(Vector3(0, -0.53, 0)); for i in 9: tail.append(foot + Vector3(sin(_t * 1.1 - i * 0.7) * 0.32 * i, -2.1 * i, cos(_t * 0.8 - i * 0.6) * 0.30 * i))
	_tail.lay([[tail, 0.0, 0.0]], 4)
	if free < 3: _leaf.rotation.y = 0.022 * sin((_t - _tried) * 34.0) * exp(-(_t - _tried) * 5.0) if _t - _tried < 1.2 else 0.0          # (it gives a little, and that's all)
	under = "stone" if field.bare_at(w.position) else "grass"
	if w.position.distance_to(home_of(TEA)) < 2.6 and not has_meta("tea"): set_meta("tea", true); main.ui.say("suburbia_tea"); main.sound.note(5, "bell", -14.0)
	if finished and w.position.y < -2.6: leave()


func breathed(n: int) -> void: if n == 2: main.ui.say("suburbia_sit")
func allowed(p: Vector3) -> bool: return not field.bare_at(p)
func _where(p: Vector3) -> Variant: return p if p.y > 0.14 and p.y < 0.4 else super(p)          # (on the platform too, and indoors)


func goal() -> Array: return ["g_suburbia", free, 3] if not finished else ["g_suburbia_out"]


func next() -> Array:
	if finished: return ["n_chimney", home_of(OUT) + Vector3(0, 1.3, 2.9)]
	if _at_it >= 0: return []
	var p: Vector3 = main.walker.position; var k := -1
	for i in 3: if not undone(i) and (k < 0 or p.distance_to(BOXES[i].origin) < p.distance_to(BOXES[k].origin)): k = i
	return ["n_knot" if p.distance_to(BOXES[k].origin) < 14.0 else "n_string", on_box(k, TOP)]
