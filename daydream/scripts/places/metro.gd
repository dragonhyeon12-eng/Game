extends Plain
## The station: two platforms, two tracks between, stairs up to somewhere. scripts/places/station.gd is the one you wait at; last.gd is the same
## one when there's hardly any of it left. `worn`: how many of the maps after the seventh stop have got into it (0..5).

const EDGE := 0.4                       # the platform's stone edge
const WIDE := 7.6                       # how deep a platform is
const FAR := -8.0                       # the other platform's edge
const TOP := 4.5
const PITCH := 16.0                     # a carriage
const DOORS := [-21.4, -16.0, -10.6, -5.4, 0.0, 5.4, 10.6, 16.0, 21.4]
const PILLARS := [-24.2, -13.3, -2.7, 8.0, 18.7]
const STAIR := -10.6
var half := 27.0                        # half its length
var worn := 0
var train: Node3D                       # {the train itself}
var _leaf: Array = []                   # its doors: two halves
var _gate: Array = []                   # and the ones on the platform
var _gates: StaticBody3D
var _ways: AnimatableBody3D            # what stops you at the train's doors while they're shut
var _hands: Array = []
var _boards: Array = []
var open_ := 0.0
var clock := 36.0                       # minutes past twelve
const CREAM := Color(0.94, 0.93, 0.90)
const YELLOW := Color(0.97, 0.78, 0.32)
const FLOOR := Color(0.82, 0.80, 0.77)
const MOSS := Color(0.44, 0.58, 0.24)
const EARTH := Color(0.36, 0.29, 0.22)


func _hash(x: float, y: float) -> float: var v := sin(x * 127.1 + y * 311.7) * 43758.5453; return v - floorf(v)


## Is this bit of floor gone? (in squares 1.2 m wide; `s`: which platform)
func _gone(i: int, j: int, s: int) -> bool:
	if worn == 0: return false
	var x := -half + (i + 0.5) * 1.2; var many: float = [0.0, 0.17, 0.22, 0.27, 0.34, 0.93][worn]
	if worn == 4 and s == 0 and x < -1.0 + 2.0 * sin(j * 1.3): many = 0.90
	return _hash(i * 1.0 + s * 50, j * 3.0) * 0.55 + (0.5 + 0.5 * sin(i * 0.83 + j * 1.9 + s * 2.0) * cos(i * 0.31 - j * 0.7)) * 0.45 < many


func made_as() -> String: return "%s%d" % [id, worn] if worn < 5 else id


func shell() -> void:
	haze = Vector4(0.90, 0.90, 0.93, 0.005); under = "tile"; air = "station"; tune = "theme"; film = {"key": 0.30, "bloom": 0.35, "low": Vector3(0.95, 1.01, 1.02), "mid": Vector3(1.0, 1.005, 0.975), "high": Vector3(1.02, 1.0, 0.95), "contrast": 1.05}
	around = [Vector3(0, 1.7, 3.0) if worn < 5 else Vector3(-4.0, 1.7, 3.4), Vector3(-half, -0.0, -15.6), Vector3(half, TOP, 7.6)]; light({"to_key": Vector3(0.22, 1.0, 0.34), "key": Vector3(0.26, 0.25, 0.23), "above": Vector3(0.84, 0.85, 0.87), "below": Vector3(0.82, 0.80, 0.77), "moss": [0.0, 0.0, 1.5, 1.9, 2.3, 4.6][worn], "lost": [0.015, 0.09, 0.12, 0.15, 0.18, 0.26][worn], "age": [0.45, 0.7, 0.8, 0.9, 1.0, 1.0][worn]})
	var ground := []                     # where things grow
	for s in 2:
		var z0 := 0.0 if s == 0 else FAR; var d := 1.0 if s == 0 else -1.0; var n := int(half * 2.0 / 1.2)
		b.span(Vector3(-half, -1.15, z0), Vector3(half, 0.0, z0 + d * EDGE), Color(0.90, 0.89, 0.86), Blocks.SLAB, true, "YzZ")
		for j in 6:                       # the floor, a row at a time
			var za := z0 + d * (EDGE + j * 1.2); var zb := za + d * 1.2; var from := 0
			for i in n + 1:
				var hole := i < n and _gone(i, j, s)
				if hole or i == n:
					if i > from: flat(-half + from * 1.2, -half + i * 1.2, za, zb, 0.0, FLOOR, Blocks.SLAB)
					from = i + 1
				if hole:
					var xa := -half + i * 1.2; flat(xa, xa + 1.2, za, zb, -0.045, MOSS.lerp(Color(0.60, 0.70, 0.32), _hash(i, j) * 0.6), Blocks.GRASS); ground.append([Vector3(xa + 0.6, -0.04, (za + zb) * 0.5), Vector2(0.60, 0.60)])
					for e in [[Vector3(xa, 0, za), Vector3(xa, 0, zb), _gone(i - 1, j, s) and i > 0], [Vector3(xa + 1.2, 0, zb), Vector3(xa + 1.2, 0, za), _gone(i + 1, j, s) and i < n - 1], [Vector3(xa + 1.2, 0, za), Vector3(xa, 0, za), j > 0 and _gone(i, j - 1, s)], [Vector3(xa, 0, zb), Vector3(xa + 1.2, 0, zb), j < 5 and _gone(i, j + 1, s)]]:
						if e[2]: continue
						var p: Vector3 = e[0]; var q: Vector3 = e[1]
						if d < 0.0: var h := p; p = q; q = h
						b.quad(q + Vector3(0, -0.05, 0), p + Vector3(0, -0.05, 0), p, q, EARTH, Blocks.PLAIN)
		b.bar(Vector3(-half, -0.6, z0), Vector3(half, 0.0, z0 + d * (WIDE + 5.0)))
		# the yellow line, with bumps in it
		if worn < 5: b.span(Vector3(-half, 0.0, z0 + d * 0.52), Vector3(half, 0.012, z0 + d * 0.82), YELLOW, Blocks.BUMPS, false, "YzZ")
		else:
			for i in int(half): if _hash(i, 9.0 + s) < 0.4: b.span(Vector3(-half + i * 2.0, -0.03, z0 + d * 0.52), Vector3(-half + i * 2.0 + 1.1, 0.012, z0 + d * 0.82), YELLOW, Blocks.BUMPS, false, "YzZxX")
		_side(s, z0, d)
	# the tracks
	b.span(Vector3(-half - 50, -1.35, FAR), Vector3(half + 50, -1.15, 0.0), Color(0.55, 0.52, 0.50), Blocks.ROAD, true, "Y")
	for t in [-1.55, -6.45]:
		for s in [-0.72, 0.72]: b.span(Vector3(-half - 50, -1.02, t + s - 0.035), Vector3(half + 50, -0.88, t + s + 0.035), Color(0.62, 0.60, 0.60), Blocks.METAL, false, "YzZ")
		for i in int((half + 24.0) / 0.9): var x := (i + 0.5) * 0.9; for s in [-1, 1]: b.box(Vector3(s * x, -1.09, t), Vector3(0.24, 0.12, 2.3), Color(0.50, 0.42, 0.36), Blocks.BOARD, 0.0, false, "YxXzZ")
	# the ceiling, its beams, its lamps
	var roof := Color(0.84, 0.85, 0.87)
	if worn < 5: b.span(Vector3(-half, TOP, FAR - WIDE), Vector3(half, TOP + 0.2, WIDE), roof, Blocks.PLAIN, false, "y")
	for i in int(half * 2.0 / 4.5) + 1: var x := -half + i * 4.5; b.span(Vector3(x - 0.16, TOP - 0.34, FAR - WIDE), Vector3(x + 0.16, TOP, WIDE), roof.darkened(0.06), Blocks.PLAIN, false, "yxX")
	for z in [1.7, 5.7, FAR - 1.7, FAR - 5.7]:
		for i in int(half * 2.0 / 4.5):
			var x := -half + 2.25 + i * 4.5; var dead := worn >= 3 and _hash(i, z) < 0.12 * worn
			b.box(Vector3(x, TOP - 0.13, z), Vector3(3.1, 0.12, 0.42), Color(0.92, 0.92, 0.92), Blocks.PLAIN, 0.0, false, "xXzZ"); b.box(Vector3(x, TOP - 0.19, z), Vector3(3.0, 0.02, 0.34), Color(0.62, 0.63, 0.64) if dead else Color(1.0, 0.995, 0.97), Blocks.PLAIN if dead else Blocks.LIT, 0.0, false, "yxXzZ")
	# the tunnels
	for s in [-1, 1]:
		var x: float = s * half; var out: float = s * (half + 50.0)
		b.span(Vector3(x, 3.5, FAR), Vector3(x + s * 0.5, TOP, 0.0), CREAM, Blocks.TILE, false); b.span(Vector3(x, -1.15, FAR - WIDE), Vector3(x + s * 0.4, TOP, FAR), CREAM, Blocks.TILE); b.span(Vector3(x, -1.15, 0.0), Vector3(x + s * 0.4, TOP, WIDE), CREAM, Blocks.TILE)
		var dim := Color(0.40, 0.41, 0.46); var x0 := minf(x, out); var x1 := maxf(x, out)
		b.quad(Vector3(x0, -1.15, FAR), Vector3(x1, -1.15, FAR), Vector3(x1, 3.5, FAR), Vector3(x0, 3.5, FAR), dim, Blocks.BRICK, 0.7); b.quad(Vector3(x1, -1.15, 0), Vector3(x0, -1.15, 0), Vector3(x0, 3.5, 0), Vector3(x1, 3.5, 0), dim, Blocks.BRICK, 0.7); b.quad(Vector3(x0, 3.5, FAR), Vector3(x1, 3.5, FAR), Vector3(x1, 3.5, 0), Vector3(x0, 3.5, 0), dim.darkened(0.2), Blocks.PLAIN)
		b.box(Vector3(out, 1.2, -4), Vector3(0.2, 5.0, 8.2), Color(0.24, 0.25, 0.32), Blocks.LIT, 0.0, false)
		for i in 6: for z in [FAR + 0.06, -0.06]: b.box(Vector3(x + s * (4.0 + i * 8.0), 2.3, z), Vector3(0.5, 0.14, 0.06), Color(1.0, 0.92, 0.74), Blocks.LIT, 0.0, false)
	if not ground.is_empty(): sow(ground, 9.0 if worn == 5 else 15.0, 0.30, 37 + worn)


## A platform's back wall, its stairs, pillars, benches, signs.
func _side(s: int, z0: float, d: float) -> void:
	var zw := z0 + d * WIDE; var way := STAIR if s == 0 else -STAIR; var kind := Blocks.TILE
	for part in [[-half, way - 2.0], [way + 2.0, half]]:
		b.span(Vector3(part[0], 0, zw), Vector3(part[1], TOP, zw + d * 0.3), CREAM, kind); b.span(Vector3(part[0], 1.45, zw - d * 0.012), Vector3(part[1], 1.72, zw), YELLOW, kind, false, "yYzZxX"); b.span(Vector3(part[0], 0, zw - d * 0.02), Vector3(part[1], 0.16, zw), Color(0.55, 0.53, 0.52), Blocks.PLAIN, false, "YzZxX")
	b.span(Vector3(way - 2.0, 3.5, zw), Vector3(way + 2.0, TOP, zw + d * 0.3), CREAM, kind, false)
	# the stairs: up to where the light comes from
	var foot := Vector3(way, 0, zw + d * 0.25); var head := Vector3(way, 4.1, zw + d * 7.0); b.stairs(foot, head, 4.0, Color(0.80, 0.78, 0.75), Blocks.SLAB)
	for e in [-1, 1]:
		b.span(Vector3(way + e * 2.0, 0, zw + d * 0.3), Vector3(way + e * 2.3, 7.4, zw + d * 9.5), CREAM, kind)
		b.post(Vector3(way + e * 1.92, 0.95, zw + d * 0.3), Vector3(way + e * 1.92, 5.05, zw + d * 7.0), 0.035, Color(0.78, 0.78, 0.76), Blocks.METAL, 8)
	b.quad(Vector3(way - 2.0, 3.5, zw + d * 0.3), Vector3(way + 2.0, 3.5, zw + d * 0.3), Vector3(way + 2.0, 7.4, zw + d * 7.2), Vector3(way - 2.0, 7.4, zw + d * 7.2), CREAM.darkened(0.05), Blocks.PLAIN); b.quad(Vector3(way + 2.0, 3.5, zw + d * 0.3), Vector3(way - 2.0, 3.5, zw + d * 0.3), Vector3(way - 2.0, 7.4, zw + d * 7.2), Vector3(way + 2.0, 7.4, zw + d * 7.2), CREAM.darkened(0.05), Blocks.PLAIN)
	b.span(Vector3(way - 2.3, 4.05, zw + d * 9.4), Vector3(way + 2.3, 7.4, zw + d * 9.6), Color(1.0, 0.985, 0.95), Blocks.LIT, false); b.span(Vector3(way - 2.0, 3.9, zw + d * 7.0), Vector3(way + 2.0, 4.1, zw + d * 9.5), Color(0.86, 0.84, 0.80), Blocks.SLAB)
	for x in PILLARS:
		if absf(x) > half: continue
		var c := Vector3(x * (1.0 if s == 0 else -1.0), 0, z0 + d * 4.3); b.box(c + Vector3(0, TOP * 0.5, 0), Vector3(0.56, TOP, 0.56), Color(0.70, 0.81, 0.76), kind); b.box(c + Vector3(0, 0.09, 0), Vector3(0.64, 0.18, 0.64), Color(0.52, 0.54, 0.53), Blocks.PLAIN, 0.0, false); b.box(c + Vector3(0, TOP - 0.15, 0), Vector3(0.70, 0.30, 0.70), Color(0.84, 0.85, 0.87), Blocks.PLAIN, 0.0, false)
	for x in _benches(s): _bench(Vector3(x, 0, zw - d * 0.55), d)


func _benches(s: int) -> Array: return [-19.0, -5.0, 2.0, 12.5] if s == 0 else [-19.0, -12.5, 0.0, 4.5]


func _bench(p: Vector3, d: float) -> void:
	b.put("bench", p, PI if d > 0 else 0.0)
	b.bar(p + Vector3(-1.05, 0, -0.26), p + Vector3(1.05, 0.90, 0.36))
	seat(p + Vector3(0.45, 1.14, -d * 0.02), 0.0 if d > 0 else PI, Vector3(p.x + 0.45, 0.02, p.z - d * 0.75), 1.5, -0.02)


## A hanging clock, faces to both sides. `turn`: which way it looks.
func _clock(at: Vector3, turn: float, both := true) -> void:
	b.put("clock" if both else "clock_wall", at, turn)
	for f in ([-1, 1] if both else [1]):
		for h in 3:
			var g := Node3D.new(); g.transform = Transform3D(Basis(Vector3.UP, turn + (0.0 if f > 0 else PI)), at) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.094 + h * 0.004)); add_child(g); var hb := Blocks.new(); hb.cell = 0.0
			hb.put(["hand_h", "hand_m", "hand_s"][h]); hb.done(g, look); _hands.append([g, h])


func _tell(second: float) -> void:
	for h in _hands: h[0].rotation.z = 0.0; h[0].rotate_object_local(Vector3.BACK, -TAU * ([clock / 720.0, clock / 60.0, second / 60.0][h[1]]))


## The glass along the platform's edge, with gates where the doors stop.
func screens() -> void:
	var x := -half; var glass := Color(0.80, 0.88, 0.90)
	for i in DOORS.size() + 1:
		var to: float = DOORS[i] - 0.72 if i < DOORS.size() else half
		b.span(Vector3(x, 0.0, 0.10), Vector3(to, 0.10, 0.18), Color(0.60, 0.62, 0.62), Blocks.METAL, false); b.span(Vector3(x, 0.10, 0.12), Vector3(to, 1.10, 0.16), glass, Blocks.GLASS, false); b.span(Vector3(x, 1.10, 0.09), Vector3(to, 1.17, 0.19), Color(0.70, 0.72, 0.72), Blocks.METAL, false); b.bar(Vector3(x, 0.0, 0.08), Vector3(to, 4.0, 0.20))
		if i < DOORS.size(): for e in [-0.775, 0.775]: b.put("gate_post", Vector3(DOORS[i] + e, 0.0, 0.14))
		var many := maxi(1, roundi((to - x - 0.2) / 1.35)); for k in many: b.put("clamp", Vector3(x + 0.1 + (to - x - 0.2) * (k + 0.5) / many, 0.10, 0.14))
		x = DOORS[i] + 0.72 if i < DOORS.size() else x
	_gates = StaticBody3D.new(); add_child(_gates)
	for s in [-1, 1]:
		var g := Node3D.new(); add_child(g); var gb := Blocks.new(); gb.cell = 0.0
		for d in DOORS: gb.box(Vector3(d + s * 0.355, 0.60, 0.14), Vector3(0.67, 1.0, 0.012), glass, Blocks.GLASS, 0.0, false); gb.put("gate_leaf", Vector3(d + s * 0.355, 0, 0.14), 0.0, Color.WHITE, Vector2.ZERO, Vector3(-s, 1, 1))
		gb.done(g, look); _gate.append(g)
	for d in DOORS: var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.6, 4.0, 0.12); c.shape = sh; c.position = Vector3(d, 2.0, 0.14); _gates.add_child(c)


## Three carriages, seen from outside. `side`: which way its doors open (1: this platform). The way in is at y = 0.
func carriages(track: float, side: float) -> Node3D:
	var was := Blocks.swap("cars"); var root := Node3D.new(); root.position = Vector3(400, 0, track); add_child(root); var t := Node3D.new(); root.add_child(t); t.rotation.y = 0.0 if side > 0.0 else PI; side = 1.0; var coat := clean
	if not Blocks.made.is_empty(): coat = Kit.twin(clean); _lighten(coat, "cars")
	var c := Blocks.new(); c.cell = 0.0; c.solid = false; var l := 7.85
	for i in 3:
		var x := (i - 1) * PITCH
		c.span(Vector3(x - l, -0.10, -1.36), Vector3(x + l, 0.0, 1.36), Color(0.46, 0.46, 0.45), Blocks.SLAB, false); c.span(Vector3(x - l, 2.28, -1.36), Vector3(x + l, 2.32, 1.36), Color(0.90, 0.89, 0.85), Blocks.METAL, false, "y"); c.span(Vector3(x - l + 0.6, 2.262, -0.16), Vector3(x + l - 0.6, 2.282, 0.16), Color(1.0, 0.98, 0.92), Blocks.LIT, false)
		for s in [-1, 1]:
			var turn := 0.0 if s > 0 else PI
			for q in [-2.7, 2.7]: c.put("car_side", Vector3(x + q, 0, 0), turn)
			for e in [-1, 1]: c.put("car_side_end", Vector3(x + e * 6.05, 0, 0), turn, Color.WHITE, Vector2.ZERO, Vector3(e * s, 1, 1))
			for d in [-5.4, 0.0, 5.4]: c.put("car_door_frame", Vector3(x + d, 0, 0), turn)
			for w in [[-7.6, 3], [-4.7, 8], [0.7, 8], [6.1, 3]]:
				for k in w[1]: c.put("car_seat", Vector3(x + w[0] + (k + 0.5) * 0.5, 0, s * 1.35), PI - turn)
				for e in [0, w[1]]: if absf(w[0] + e * 0.5) < 7.0: c.put("car_panel", Vector3(x + w[0] + e * 0.5, 0, s * 1.35), PI - turn)
			for k in 24: if k % 8 != 3: c.put("car_handle", Vector3(x - 6.9 + k * 0.6, 1.96, s * 0.62))
			c.put("car_roof", Vector3(x + s * 3.925, 0, 0), turn); c.put("car_cooler", Vector3(x + s * 3.0, 2.71, 0), turn); c.put("car_bogie", Vector3(x + s * 5.4, 0, 0), turn)
			if i == 1 + s: c.put("car_front", Vector3(x + s * l, 0, 0), s * PI * 0.5)          # its ends
		c.put("car_gear", Vector3(x, 0, 0), 0.0 if i != 1 else PI)
		if i < 2: c.put("car_join", Vector3(x + PITCH * 0.5, 0, 0))
	c.done(t, coat); _leaf.clear()
	for s in [-1, 1]:
		var g := Node3D.new(); t.add_child(g); var gb := Blocks.new(); gb.cell = 0.0; gb.solid = false
		for d in DOORS: gb.put("car_leaf", Vector3(d + s * 0.325, 0, 1.40), 0.0, Color.WHITE, Vector2.ZERO, Vector3(-s, 1, 1))
		gb.done(g, coat); _leaf.append(g)
	var shut := Blocks.new(); shut.cell = 0.0; shut.solid = false
	for d in DOORS: for s in [-1, 1]: shut.put("car_leaf", Vector3(d + s * 0.325, 0, -1.40), PI, Color.WHITE, Vector2.ZERO, Vector3(s, 1, 1))
	shut.done(t, coat); Blocks.back(was, 4); _hard(t); return root


## You can't walk through it, standing or moving: its sides, its ends, and what's under it. The doorways are by themselves.
func _hard(t: Node3D) -> void:
	var body := AnimatableBody3D.new(); _ways = AnimatableBody3D.new(); for q in [body, _ways]: q.sync_to_physics = false; t.add_child(q)
	var add := func(to: Node, a: Vector3, e: Vector3) -> void: var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = e - a; c.shape = s; c.position = (a + e) * 0.5; to.add_child(c)
	var l := PITCH * 1.5; var x := -l; add.call(body, Vector3(-l, -1.15, -1.44), Vector3(l, 0.0, 1.44)); add.call(body, Vector3(-l, 0.0, -1.48), Vector3(l, 2.9, -1.30)); add.call(body, Vector3(-l, 2.3, -1.3), Vector3(l, 2.9, 1.48))
	for i in DOORS.size() + 1: var to: float = DOORS[i] - 0.66 if i < DOORS.size() else l; add.call(body, Vector3(x, 0.0, 1.30), Vector3(to, 2.3, 1.48)); x = DOORS[i] + 0.66 if i < DOORS.size() else l
	for s in [-1, 1]: add.call(body, Vector3(s * l - 0.1, -1.0, -1.44), Vector3(s * l + 0.1, 2.6, 1.44))
	for d in DOORS: add.call(_ways, Vector3(d - 0.66, 0.0, 1.32), Vector3(d + 0.66, 2.3, 1.46))
	for i in 3:                                                                                  # (and its seats)
		for w in [[-7.6, 3], [-4.7, 8], [0.7, 8], [6.1, 3]]:
			var from: float = (i - 1) * PITCH + w[0]
			for s in [-1.0, 1.0]: add.call(body, Vector3(from - 0.015, 0.0, 0.88 if s > 0 else -1.32), Vector3(from + w[1] * 0.5 + 0.015, 1.0, 1.32 if s > 0 else -0.88))


## 0: shut, 1: open. The train's doors, and the gates in front of them.
func doors(k: float, gates := true) -> void:
	open_ = k; var e := smoothstep(0.0, 1.0, k)
	for i in 2: _leaf[i].position.x = (-1 if i == 0 else 1) * e * 0.60
	_ways.collision_layer = 0 if k > 0.6 and gates else 1          # (without gates it isn't for you)
	if gates and not _gate.is_empty():
		for i in 2: _gate[i].position.x = (-1 if i == 0 else 1) * e * 0.68
		_gates.collision_layer = 0 if k > 0.6 else 1


func allowed(p: Vector3) -> bool: return p.z > EDGE and p.z < WIDE - 0.2
