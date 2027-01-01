extends Plain
## 9, THE POOL COMPLEX: the white baths, gone on building themselves. Three halls and only enough water for one of them at a time.

const X0 := [0.0, 32.0, 64.0]           # where each hall starts: 4 m of deck, then the pool
const X1 := [20.0, 52.0, 92.0]          # where the pool ends (then a ledge, except in the last)
const DEEP := [-3.2, -3.2, -4.4]        # the bottoms of them
const FULL := -0.12
const TOP := 8.4
const Z := 7.0
const WHITE := Color(0.95, 0.96, 0.95)
const TEAL := Color(0.52, 0.76, 0.76)
const LANE := 16.0                      # the glass corridor
const SEA := Vector4(0.20, 0.48, 0.66, 0.016)
var water := 0                          # which hall has it (0: it's still in the tank)
var _level := [-3.3, -3.3, -4.5]
var _ponds: Array = []
var _wheels: Array = []                 # {n, i: which hall, turn}
var _panel: Node3D
var _stop: AnimatableBody3D
var _shoved := false
var _hull: AnimatableBody3D             # the boat, while you're not in it
var _boat: MeshInstance3D
var _sail := -1.0                       # how far along
var _path := Curve3D.new()
var _t := 0.0
var _moving := 0.0
var _ships: Array = []
var _sea: Node3D                        # everything that lives out there
var _candle: MeshInstance3D


func build() -> void:
	tune = "baths"; air = "baths"; under = "tile"; haze = Vector4(0.93, 0.96, 0.97, 0.004); vapour = {"body": Vector4(0.016, -1.2, 1.6, 0.7), "floor": 0.0015, "own": Vector3(0.52, 0.62, 0.62), "drift": Vector3(0.08, 0.0, 0.05), "lamps": 0.4}; bed = 4; lowest = -9.0; film = {"key": 0.32, "bloom": 0.45, "low": Vector3(0.94, 1.0, 1.03), "mid": Vector3(0.99, 1.005, 1.0), "high": Vector3(1.02, 1.0, 0.97), "contrast": 1.05}
	around = [Vector3(12.0, 2.2, 0.0), Vector3(0, DEEP[0], -Z), Vector3(24.0, 14.6, Z)]
	light({"sea_from": 7.4, "age": 0.28, "vary": 0.25, "to_key": SUN.normalized(), "key": Vector3(0.30, 0.29, 0.25), "above": Vector3(0.84, 0.88, 0.90), "below": Vector3(0.76, 0.79, 0.80)})
	if Blocks.leaves: Blocks.leaves.set_shader_parameter("bright", 0.55)          # (they're outside, against the sky)
	motes = {"box": 7.0, "amount": 0.35, "colour": Vector3(1.0, 0.99, 0.95)}; litter = {"stones": Vector3(0.34, 0.3, 0), "chips": 0.85, "chip": Vector3(0.86, 0.91, 0.90), "flats": Vector3(0.10, 0.1, 0), "papers": 0.10}; bounds = Rect2(-8.7, -12.4, 101.0, 32.0); start = Vector3(-7.4, 0.03, 0.0); start_yaw = -PI * 0.5
	beams = _sun(0)
	water = int(noted("water", 0)); for i in 3: _level[i] = FULL if water == i + 1 else DEEP[i] - 0.1 + (0.16 if water > i + 1 else 0.0)
	_changing(); for i in 3: _hall(i)
	for i in 2: _under(i)
	_service(); _corridor(); b.done(self, look)
	mirrors = true
	for i in 3: _ponds.append(pond(X0[i] + 4.0, X1[i], -Z, Z, _level[i], {"to_sun": SUN.normalized(), "tint": Vector3(0.44, 0.76, 0.76), "sky_c": Vector3(0.94, 0.98, 0.99)}))
	_ponds[2].mesh.size.x = 24.0; _boat_in(water == 3)
	for q in [[1, Vector3(10.0, 1.25, -10.22)], [2, Vector3(24.0, 1.25, -10.22)], [1, Vector3(27.0, 1.25, -10.22)], [3, Vector3(56.0, 1.25, -10.22)], [2, Vector3(59.0, 1.25, -10.22)]]: _wheel(q[0], q[1])
	spot(Vector3(X0[2] + 4.8, 0.6, 1.2), 2.8, "aboard", _aboard, func(): return finished and _sail < 0.0 and _moving <= 0.0 and _boat.position.x < X0[2] + 7.0)
	seat(Vector3(-4.5, 1.12, 3.9), 0.0, Vector3(-4.5, 0.02, 3.1), 1.5); seat(Vector3(1.0, 1.12, 5.6), -PI * 0.5, Vector3(1.8, 0.02, 5.6), 1.5); seat(Vector3(33.0, 1.12, -5.6), -PI * 0.5, Vector3(33.8, 0.02, -5.6), 1.5)
	main.ui.say("complex_0", 4.0); words()
	if water == 3: finish.call_deferred()


## The sun, in at the windows of the hall you're in. (As in tools/bake/complex_.py.)
const SUN := Vector3(-0.26, 0.60, 0.76)
var _hall_now := 0
func _sun(i: int) -> Dictionary:
	var w := PackedVector4Array(); var end: float = X1[i] + (4.0 if i < 2 else 0.0); for k in int((end - X0[i] - 3.0) / 4.0): w.append(Vector4(X0[i] + 3.5 + k * 4.0, 5.525, 0.60, 1.925))
	var many := w.size(); w.resize(12); var s := SUN.normalized()
	return {"open_at": w, "opens": many, "arched": 1.0, "thick": Vector2(-s.x, -s.y) / s.z * 0.4, "pane": Vector4(0, 0, 1, Z), "pane_u": Vector3(1, 0, 0), "air_lo": Vector3(X0[i], DEEP[i], -Z), "air_hi": Vector3(end, 15.0, Z), "beam": Vector4(1.0, 0.92, 0.76, 0.17), "sun_day": s, "sun_late": s}


# ---------------------------------------------------------------- the building

func _changing() -> void:
	var c := Color(0.90, 0.93, 0.92)
	b.span(Vector3(-9, -0.3, -5), Vector3(0, 0, 5), Color(0.86, 0.88, 0.87), Blocks.SLAB, true, "Y"); b.span(Vector3(-9, 3.4, -5), Vector3(0, 3.6, 5), WHITE, Blocks.PLAIN, false, "y")
	b.span(Vector3(-9.3, 0, -5.2), Vector3(-9, 3.4, 5.2), c, Blocks.TILE); b.span(Vector3(-9, 0, 5), Vector3(0, 3.4, 5.2), c, Blocks.TILE); b.wall(Vector3(-9, 0, -5.1), Vector3(0, 0, -5.1), 0, 3.4, 0.2, c, Blocks.TILE, [[3.8, 5.0, 0.0, 2.1]])
	b.span(Vector3(-9.02, 1.1, -5.0), Vector3(-8.98, 1.3, 5), TEAL, Blocks.TILE, false); b.span(Vector3(-9, 1.1, 4.98), Vector3(0, 1.3, 5.02), TEAL, Blocks.TILE, false); for q in [[-9.0, -5.2], [-4.0, 0.0]]: b.span(Vector3(q[0], 1.1, -5.02), Vector3(q[1], 1.3, -4.98), TEAL, Blocks.TILE, false)
	b.box(Vector3(-8.97, 1.2, 0), Vector3(0.06, 2.4, 1.6), Color(0.96, 0.99, 1.0), Blocks.LIT, 0.0, false); for z in [-0.86, 0.86]: b.box(Vector3(-8.95, 1.25, z), Vector3(0.10, 2.5, 0.12), WHITE, Blocks.PLAIN, 0.0, false)
	for i in 2: b.box(Vector3(-6.4 + i * 3.6, 3.36, 0), Vector3(0.4, 0.06, 6.0), Color(1, 1, 0.98), Blocks.LIT, 0.0, false)
	for i in 7:                          # lockers: one's open
		var x := -8.4 + i * 0.62
		if x > -5.4: break
		b.box(Vector3(x, 0.95, -4.68), Vector3(0.60, 1.9, 0.6), [Color(0.62, 0.80, 0.80), Color(0.94, 0.80, 0.72), Color(0.95, 0.90, 0.74)][i % 3], Blocks.PLAIN); b.box(Vector3(x, 1.65, -4.37), Vector3(0.34, 0.03, 0.02), Color(0.3, 0.35, 0.36), Blocks.PLAIN, 0.0, false); b.box(Vector3(x + 0.2, 1.0, -4.36), Vector3(0.03, 0.14, 0.04), Color(0.7, 0.72, 0.72), Blocks.METAL, 0.0, false)
	for i in 6: b.box(Vector3(-0.42, 0.95, -4.6 + i * 0.62), Vector3(0.6, 1.9, 0.60), [Color(0.94, 0.80, 0.72), Color(0.62, 0.80, 0.80), Color(0.95, 0.90, 0.74)][i % 3], Blocks.PLAIN); b.box(Vector3(-0.73, 1.65, -4.6 + i * 0.62), Vector3(0.02, 0.03, 0.34), Color(0.3, 0.35, 0.36), Blocks.PLAIN, 0.0, false)
	b.box(Vector3(-4.5, 0.44, 4.0), Vector3(3.0, 0.06, 0.46), Color(0.82, 0.66, 0.48), Blocks.BOARD); for x in [-5.7, -3.3]: b.box(Vector3(x, 0.22, 4.0), Vector3(0.08, 0.44, 0.4), WHITE, Blocks.PLAIN, 0.0, false)
	for i in 5: var x := -6.4 + i * 0.95; b.box(Vector3(x, 1.75, 4.96), Vector3(0.05, 0.05, 0.12), Color(0.7, 0.72, 0.72), Blocks.METAL, 0.0, false); if i % 2 == 0: b.box(Vector3(x, 1.36, 4.93), Vector3(0.34, 0.72, 0.07), [Color(0.98, 0.98, 0.97), Color(0.80, 0.90, 0.92), Color(0.98, 0.88, 0.84)][i / 2], Blocks.PLAIN, 0.0, false)
	# the bit of wall that isn't stuck down
	_panel = part(func(p: Blocks): p.put("panel")); _panel.position = Vector3(-4.6, 0, -5.06); _panel.rotation = Vector3(0, 0.05, 0.015)
	_stop = moves(_panel, Vector3(1.20, 2.2, 0.16), Vector3(0, 1.1, 0))
	if noted("panel", false): _shove(true)
	spot(Vector3(-4.6, 1.2, -5.0), 2.0, "panel", _shove, func(): return not _shoved)


func _shove(now := false) -> void:
	note("panel", true); var to := Vector3(-3.55, 0, -5.42); _shoved = true
	if now: _panel.position = to; _panel.rotation = Vector3.ZERO; return
	main.sound.play("tiles", -7.0); main.ui.say("complex_1", 0.5); var w := create_tween(); w.tween_property(_panel, "position", Vector3(-4.6, 0, -5.42), 0.9).set_trans(Tween.TRANS_SINE); w.parallel().tween_property(_panel, "rotation", Vector3.ZERO, 0.9); w.tween_property(_panel, "position", to, 1.2).set_trans(Tween.TRANS_SINE)


## One of the halls: a deck, steps down, a deep pool, a ledge at the far side that only a swimmer can reach.
func _hall(i: int) -> void:
	var x0: float = X0[i]; var x1: float = X1[i]; var end := x1 + (4.0 if i < 2 else 0.0); var y: float = DEEP[i]; var long := end - x0
	b.span(Vector3(x0, y - 0.3, -Z), Vector3(x0 + 4.0, 0, Z), WHITE, Blocks.SLAB, true, "YX"); b.span(Vector3(x0 + 4.0, y - 0.3, -Z), Vector3(x1, y, Z), Color(0.80, 0.91, 0.91), Blocks.TILE, true, "Y")
	if i < 2: b.span(Vector3(x1, y - 0.3, -Z), Vector3(end, 0, Z), WHITE, Blocks.SLAB, true, "Yx")
	b.span(Vector3(x0 + 3.86, 0.0, -Z + 3.0), Vector3(x0 + 4.0, 0.012, Z), TEAL, Blocks.TILE, false, "YxXzZ"); if i < 2: b.span(Vector3(x1, 0, -Z), Vector3(x1 + 0.14, 0.012, Z), TEAL, Blocks.TILE, false, "YxXzZ")
	b.stairs(Vector3(x0 + 4.0 - y * 1.62, y, -Z + 1.5), Vector3(x0 + 4.0, 0, -Z + 1.5), 3.0, WHITE, Blocks.SLAB, 0.2)
	b.post(Vector3(x0 + 4.0, 0.95, -Z + 3.0), Vector3(x0 + 4.0 - y * 1.62, y + 0.95, -Z + 3.0), 0.03, Color(0.78, 0.80, 0.80), Blocks.METAL, 8); for k in 4: var f := k / 3.0; b.post(Vector3(lerpf(x0 + 4.0, x0 + 4.0 - y * 1.62, f), y * f, -Z + 3.0), Vector3(lerpf(x0 + 4.0, x0 + 4.0 - y * 1.62, f), y * f + 0.95, -Z + 3.0), 0.022, Color(0.78, 0.80, 0.80), Blocks.METAL, 6)
	# the walls: from the bottom of the pool to the roof, with the ways through them
	var north := []; var south := []
	if i == 0: north.append([8.0, 12.0, 1.0, 1.9])
	if i < 2: north.append([21.2, 22.8, 0.0, 2.2]); south.append([16.4, 18.0, y, y + 2.1])
	if i > 0: south.append([1.0, 2.6, 0.0, 2.25])
	if i == 2: south.append([21.0, 25.0, -0.9, 3.0]); north.append([14.2, 17.8, y, y + 2.1])
	b.wall(Vector3(x0, 0, -Z - 0.2), Vector3(end, 0, -Z - 0.2), y, TOP, 0.4, WHITE, Blocks.TILE, north); b.wall(Vector3(x0, 0, Z + 0.2), Vector3(end, 0, Z + 0.2), y, TOP, 0.4, WHITE, Blocks.TILE, south)
	b.wall(Vector3(x0 - 0.15, 0, -Z), Vector3(x0 - 0.15, 0, Z), 0.0, TOP, 0.3, WHITE, Blocks.TILE, [[Z - 1.2, Z + 1.2, 0.0, 2.6]] if i == 0 else [])
	b.span(Vector3(end, y - 0.3, -Z), Vector3(end + 0.3, TOP, Z), WHITE, Blocks.TILE)
	# a barrel roof with ribs, and high round-topped windows on the sunny side
	b.here = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x0, TOP, 0)); b.arch(Vector3.ZERO, Z, Z, 0.0, long, WHITE, Blocks.TILE, 0.0, PI, 18)
	for k in int(long / 5.0) + 1: b.arch(Vector3.ZERO, Z - 0.34, Z, 0.1 + k * 4.9, 0.5 + k * 4.9, WHITE.darkened(0.05), Blocks.PLAIN, 0.0, PI, 18)
	b.here = Transform3D.IDENTITY
	for s in [-1, 1]:                    # (the round ends)
		var x: float = x0 if s < 0 else end
		for k in 18:
			var a := PI * k / 18; var c := PI * (k + 1) / 18; var p := Vector3(x, TOP + sin(a) * Z, cos(a) * Z); var q := Vector3(x, TOP + sin(c) * Z, cos(c) * Z); if s < 0: b.tri(Vector3(x, TOP, 0), q, p, WHITE, Blocks.PLAIN)
			else: b.tri(Vector3(x, TOP, 0), p, q, WHITE, Blocks.PLAIN)
	for k in int((long - 3.0) / 4.0):
		var x := x0 + 3.5 + k * 4.0
		for s in [-1, 1]:
			var z: float = s * (Z - 0.015); var bright := Color(1.0, 0.995, 0.96) if s > 0 else Color(0.90, 0.96, 1.0); b.box(Vector3(x, 5.2, z), Vector3(1.3, 3.2, 0.03), bright, Blocks.LIT, 0.0, false)
			b.here = Transform3D(Basis.IDENTITY, Vector3(x, 6.8, z)); for e in 10:
				var a := PI * e / 10; var c := PI * (e + 1) / 10; var p := Vector3(cos(a) * 0.65, sin(a) * 0.65, -s * 0.015); var q := Vector3(cos(c) * 0.65, sin(c) * 0.65, -s * 0.015); if s > 0: b.tri(Vector3(0, 0, -0.015), q, p, bright, Blocks.LIT)
				else: b.tri(Vector3(0, 0, 0.015), p, q, bright, Blocks.LIT)
			b.here = Transform3D.IDENTITY; b.box(Vector3(x, 3.52, z - s * 0.08), Vector3(1.6, 0.12, 0.2), WHITE, Blocks.PLAIN, 0.0, false); for e in [-0.72, 0.72]: b.box(Vector3(x + e, 5.2, z - s * 0.05), Vector3(0.12, 3.3, 0.12), WHITE, Blocks.PLAIN, 0.0, false)
		# where the sun lands: on the far wall and the floor
		b.quad(Vector3(x - 1.4, 1.4, -Z + 0.012), Vector3(x + 0.1, 1.4, -Z + 0.012), Vector3(x + 0.6, 3.1, -Z + 0.012), Vector3(x - 0.9, 3.1, -Z + 0.012), Color(1.12, 1.10, 1.02), Blocks.TILE)


## From the bottom of one pool, under the ledge and up beside the next hall. Only when there's no water in the way.
func _under(i: int) -> void:
	var x := 32.0 * i; var y: float = DEEP[i]; var c := Color(0.88, 0.92, 0.91); var z0 := Z + 0.4; var z1 := Z + 2.6; var up := x + 26.0; var top := x + 31.2; var end := x + 35.2
	b.span(Vector3(x + 15.6, y - 0.3, z0 - 0.4), Vector3(up, y, z1), Color(0.80, 0.90, 0.90), Blocks.SLAB, true, "Y"); b.stairs(Vector3(up, y, (z0 + z1) * 0.5), Vector3(top, 0, (z0 + z1) * 0.5), z1 - z0, WHITE, Blocks.SLAB, 0.2); b.span(Vector3(top, -0.3, z0), Vector3(end, 0, z1), WHITE, Blocks.SLAB, true, "Y")
	b.span(Vector3(x + 15.6, y, z1), Vector3(end, 2.6, z1 + 0.3), c, Blocks.TILE); b.span(Vector3(x + 15.3, y, z0), Vector3(x + 15.6, 2.6, z1), c, Blocks.TILE); b.span(Vector3(end, 0, z0), Vector3(end + 0.3, 2.6, z1), c, Blocks.TILE); b.span(Vector3(x + 24.0, y, z0 - 0.4), Vector3(x + 32.0, 2.6, z0), c, Blocks.TILE)
	b.span(Vector3(x + 15.6, y + 2.4, z0), Vector3(up + 0.6, y + 2.6, z1), WHITE, Blocks.PLAIN, false, "yX"); b.quad(Vector3(up + 0.6, y + 2.4, z0), Vector3(top, 2.5, z0), Vector3(top, 2.5, z1), Vector3(up + 0.6, y + 2.4, z1), WHITE, Blocks.PLAIN); b.span(Vector3(top, 2.5, z0), Vector3(end, 2.7, z1), WHITE, Blocks.PLAIN, false, "y")
	for q in [[19.0, y + 1.9], [24.0, y + 1.9], [33.8, 2.1]]: b.lump(Vector3(x + q[0], q[1], z1 - 0.06), Vector3(0.16, 0.10, 0.08), Color(1.0, 0.97, 0.88), Blocks.LIT, 0.0, 6, 10); glow(Vector3(x + q[0], q[1], z1 - 0.2), 1.2, Vector3(1.0, 0.92, 0.76), 0.22)


## Behind the tiles: pipes, and the wheels.
func _service() -> void:
	var c := Color(0.70, 0.74, 0.73); var f := Color(0.62, 0.64, 0.63)
	b.span(Vector3(-5.8, -0.3, -10.4), Vector3(0.0, 0, -5.0), f, Blocks.SLAB, true, "Y"); b.span(Vector3(0.0, -0.3, -10.4), Vector3(13.2, 0, -7.4), f, Blocks.SLAB, true, "Y"); b.span(Vector3(-6.0, 0, -10.6), Vector3(-5.8, 2.9, -5.2), c, Blocks.BRICK); b.span(Vector3(-3.0, 0, -7.42), Vector3(0.0, 2.9, -5.2), c, Blocks.BRICK, true, "xz"); b.span(Vector3(-5.8, 0, -10.6), Vector3(13.2, 2.9, -10.4), c, Blocks.BRICK); b.span(Vector3(13.2, 0, -10.6), Vector3(13.4, 2.9, -7.4), c, Blocks.BRICK); b.span(Vector3(-5.8, 2.9, -10.4), Vector3(0.0, 3.0, -5.2), c.darkened(0.15), Blocks.PLAIN, false, "y"); b.span(Vector3(0.0, 2.9, -10.4), Vector3(13.2, 3.0, -7.4), c.darkened(0.15), Blocks.PLAIN, false, "y")
	b.span(Vector3(0.0, 0.0, -7.42), Vector3(8.0, 2.9, -7.40), c, Blocks.BRICK, false, "z"); b.span(Vector3(12.0, 0.0, -7.42), Vector3(13.2, 2.9, -7.40), c, Blocks.BRICK, false, "z"); b.span(Vector3(8.0, 0.0, -7.42), Vector3(12.0, 1.0, -7.40), c, Blocks.BRICK, false, "z"); b.span(Vector3(8.0, 1.9, -7.42), Vector3(12.0, 2.9, -7.40), c, Blocks.BRICK, false, "z")
	for i in 2:
		var x := 32.0 * i + 20.4; b.span(Vector3(x, -0.3, -10.4), Vector3(x + 9.8, 0, -7.0), f, Blocks.SLAB, true, "Y"); b.span(Vector3(x - 0.2, 0, -10.6), Vector3(x, 2.9, -7.4), c, Blocks.BRICK); b.span(Vector3(x + 9.8, 0, -10.6), Vector3(x + 10.0, 2.9, -7.4), c, Blocks.BRICK); b.span(Vector3(x, 0, -10.6), Vector3(x + 9.8, 2.9, -10.4), c, Blocks.BRICK); b.span(Vector3(x, 2.9, -10.4), Vector3(x + 9.8, 3.0, -7.4), c.darkened(0.15), Blocks.PLAIN, false, "y"); b.span(Vector3(x + 3.6, 0, -7.42), Vector3(x + 9.8, 2.9, -7.3), c, Blocks.BRICK, true, "zx")
	for r in [[-5.6, 13.2], [20.4, 30.2], [52.4, 62.2]]:
		for q in [[2.45, 0.16, Color(0.52, 0.70, 0.74)], [2.05, 0.10, Color(0.86, 0.66, 0.44)], [0.32, 0.12, Color(0.52, 0.70, 0.74)]]: b.post(Vector3(r[0], q[0], -10.18), Vector3(r[1], q[0], -10.18), q[1], q[2], Blocks.METAL, 10)
		for x in range(int(r[0]) + 2, int(r[1]), 5): b.box(Vector3(x, 2.86, -8.9), Vector3(1.2, 0.05, 0.16), Color(1.0, 0.95, 0.82), Blocks.LIT, 0.0, false); glow(Vector3(x, 2.6, -8.9), 1.8, Vector3(1.0, 0.90, 0.70), 0.16)
	# at the bottom of the last pool: a small room, and what's been growing in it
	var x := X0[2] + 16.0; var y: float = DEEP[2]; b.span(Vector3(x - 1.8, y - 0.2, -Z - 4.8), Vector3(x + 1.8, y, -Z), Color(0.80, 0.91, 0.91), Blocks.TILE, true, "Y"); b.span(Vector3(x - 1.8, y + 2.1, -Z - 4.8), Vector3(x + 1.8, y + 2.3, -Z - 0.4), WHITE, Blocks.TILE, false, "y"); b.span(Vector3(x - 1.8, y, -Z - 5.0), Vector3(x + 1.8, y + 2.1, -Z - 4.8), WHITE, Blocks.TILE); for s in [-1, 1]: b.span(Vector3(x + s * 1.8, y, -Z - 4.8), Vector3(x + s * 2.0, y + 2.1, -Z - 0.4), WHITE, Blocks.TILE)
	sow([[Vector3(x, y, -Z - 3.2), Vector2(1.7, 1.5)], [Vector3(x - 1.3, y, -Z - 1.0), Vector2(0.4, 0.6)], [Vector3(x + 1.3, y, -Z - 1.0), Vector2(0.4, 0.6)]], 26.0, 0.6, 9, 1.5); glow(Vector3(x, y + 1.2, -Z - 4.2), 3.0, Vector3(1.0, 0.92, 0.70), 0.32); b.lump(Vector3(x, y + 2.05, -Z - 3.0), Vector3(0.22, 0.10, 0.22), Color(1.0, 0.97, 0.86), Blocks.LIT, 0.0, 6, 12)


## A wheel on the wall, with as many drops over it as the hall it sends the water to.
func _wheel(i: int, at: Vector3) -> void:
	var was := b; b = Blocks.new(); b.put("valve", at)
	for k in i: var x := (k - (i - 1) * 0.5) * 0.20; b.lump(at + Vector3(x, 0.59, 0.02), Vector3(0.062, 0.070, 0.022), Color(0.22, 0.56, 0.74), Blocks.PLAIN, 0.0, 6, 10); b.post(at + Vector3(x, 0.63, 0.02), at + Vector3(x, 0.74, 0.02), 0.048, Color(0.22, 0.56, 0.74), Blocks.PLAIN, 8, 0.002)
	b.done(self, look); b = was
	var n := part(func(p: Blocks): p.put("wheel"))
	n.position = at + Vector3(0, 0, 0.17); var w := {"n": n, "i": i, "turn": 0.0}; _wheels.append(w); spot(at + Vector3(0, 0, 0.1), 1.9, "valve", func(): _turn(w), func(): return _moving <= 0.0 and water != i)


## All the water, to this hall.
func _turn(w: Dictionary) -> void:
	w.turn = 1.0; water = w.i; note("water", water); _moving = 1.0; main.sound.play("valve", -6.0); main.sound.play("rush", -7.0); main.ui.say(["", "complex_2", "complex_3", "complex_4"][water], 2.0)


# ---------------------------------------------------------------- the way out

func _corridor() -> void:
	var sea := Color(0.16, 0.42, 0.62); var top := Color(0.42, 0.74, 0.86); var x0 := 8.0; var x1 := 116.0; var z0 := 11.3; var z1 := 74.0; var lo := -34.0; var hi := 15.0
	for q in [[Vector3(x1, lo, z0), Vector3(x0, lo, z0)], [Vector3(x0, lo, z0), Vector3(x0, lo, z1)], [Vector3(x0, lo, z1), Vector3(x1, lo, z1)], [Vector3(x1, lo, z1), Vector3(x1, lo, z0)]]:          # deep water, all round: darker lower down
		for k in 6: var a := k / 6.0; var c := (k + 1) / 6.0; var ca := Color(0.05, 0.17, 0.34).lerp(sea, smoothstep(0.0, 0.6, a)).lerp(top, smoothstep(0.55, 1.0, a)); var h := Vector3(0, (hi - lo), 0); b.quad(q[1] + h * a, q[0] + h * a, q[0] + h * c, q[1] + h * c, ca, Blocks.LIT)
	b.quad(Vector3(x0, hi, z0), Vector3(x1, hi, z0), Vector3(x1, hi, z1), Vector3(x0, hi, z1), Color(0.66, 0.90, 0.95), Blocks.LIT); b.quad(Vector3(x0, lo, z1), Vector3(x1, lo, z1), Vector3(x1, lo, z0), Vector3(x0, lo, z0), Color(0.04, 0.13, 0.28), Blocks.LIT)
	# out through the wall
	for s in [-1, 1]: b.span(Vector3(87.0 + s * 2.0, -1.6, Z + 0.4), Vector3(87.0 + s * 2.3, 3.2, 13.4), WHITE, Blocks.TILE, false)
	b.span(Vector3(84.7, 3.0, Z + 0.4), Vector3(89.3, 3.3, 13.4), WHITE, Blocks.PLAIN, false); b.span(Vector3(84.7, -1.6, Z + 0.0), Vector3(89.3, -1.4, 13.4), TEAL, Blocks.TILE, false)
	# a channel, and glass over it
	var trim := Color(0.86, 0.93, 0.94)
	b.span(Vector3(20.0, -4.4, LANE - 2.2), Vector3(90.4, -4.2, LANE + 2.2), Color(0.58, 0.80, 0.82), Blocks.TILE, false); b.span(Vector3(20.0, -4.4, LANE + 2.2), Vector3(90.4, -2.1, LANE + 2.45), trim, Blocks.TILE, false); b.span(Vector3(20.0, -4.4, LANE - 2.45), Vector3(84.7, -2.1, LANE - 2.2), trim, Blocks.TILE, false); b.span(Vector3(90.2, -4.4, LANE - 2.6), Vector3(90.45, 0.8, LANE + 2.45), trim, Blocks.TILE, false)
	b.here = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -2.1, LANE))
	for k in 19: b.arch(Vector3.ZERO, 2.22, 2.42, 20.0 + k * 3.8, 20.18 + k * 3.8, Color(0.92, 0.96, 0.96), Blocks.PLAIN, 0.0, PI, 16)
	for k in 5: var a := PI * (k + 1) / 6.0; b.box(Vector3(cos(a) * 2.32, sin(a) * 2.32, 55.0), Vector3(0.05, 0.05, 70.0), Color(0.92, 0.96, 0.96), Blocks.PLAIN, 0.0, false)
	b.here = Transform3D.IDENTITY
	b.wall(Vector3(20.0, 0, LANE - 5.0), Vector3(20.0, 0, LANE + 5.0), -6.0, 4.0, 0.4, trim, Blocks.TILE, [[2.6, 7.4, -4.4, 0.2]], false); for s in [-1, 1]: b.span(Vector3(10.0, -4.4, LANE + s * 2.4), Vector3(20.0, 0.6, LANE + s * 2.7), WHITE, Blocks.TILE, false)
	b.span(Vector3(10.0, 0.2, LANE - 2.6), Vector3(20.0, 0.4, LANE + 2.6), WHITE, Blocks.PLAIN, false); b.span(Vector3(10.0, -4.4, LANE - 2.6), Vector3(20.0, -4.2, LANE + 2.6), TEAL, Blocks.TILE, false); b.box(Vector3(9.9, -1.6, LANE), Vector3(0.1, 4.0, 5.2), Color(1.0, 0.985, 0.94), Blocks.LIT, 0.0, false)
	pond(10.0, 88.0, LANE - 2.2, LANE + 2.2, -2.7, {"mirrored": 0.0, "tint": Vector3(0.36, 0.70, 0.76), "sky_c": Vector3(0.50, 0.80, 0.90)}); var slide := pond(85.0, 89.0, 0.0, 9.6, 0.0, {"mirrored": 0.0, "tint": Vector3(0.44, 0.76, 0.76), "sky_c": Vector3(0.80, 0.94, 0.96), "rush": 2.0}); slide.position = Vector3(87.0, -1.35, 11.6); slide.rotation.x = atan2(2.6, 9.0)
	for p in [Vector3(68.0 + 2.6, FULL, 1.2), Vector3(78.0, FULL, 0.4), Vector3(85.4, FULL, 2.4), Vector3(87.0, FULL, 7.0), Vector3(87.0, -2.5, 14.0), Vector3(84.4, -2.7, LANE), Vector3(60.0, -2.7, LANE + 0.2), Vector3(12.0, -2.7, LANE)]: _path.add_point(p)
	for i in range(1, _path.point_count - 1): var d := (_path.get_point_position(i + 1) - _path.get_point_position(i - 1)) * 0.17; _path.set_point_in(i, -d); _path.set_point_out(i, d)
	_out_there(Vector3(x0, lo, z0), Vector3(x1, hi, z1))


# ---------------------------------------------------------------- the sea

# [which sort, their coats, how many, the middle of where they go, how spread out they are, how long they are, their round (half its size each way),
#  how many turns of it a second, an eight or an oval, how much each wanders, how fast the tails go]
const FISH := [
	["fusilier", [0, 0, 2], 26, Vector3(68, 2.5, 18.2), Vector3(2.4, 0.8, 1.2), Vector2(0.42, 0.58), Vector3(13, 0.5, 4.2), 0.022, 0.0, 0.10, 8.0],
	["fusilier", [1], 26, Vector3(36, 2.7, 18.4), Vector3(2.4, 0.8, 1.2), Vector2(0.42, 0.58), Vector3(13, 0.5, 4.2), -0.022, 0.0, 0.10, 8.0],
	["fusilier", [2, 2, 0], 26, Vector3(56, 0.2, 22.6), Vector3(2.0, 0.8, 0.8), Vector2(0.40, 0.55), Vector3(15, 0.5, 2.0), 0.020, 0.0, 0.10, 8.0],
	["fusilier", [0], 22, Vector3(34, 0.0, 22.6), Vector3(1.8, 0.8, 0.8), Vector2(0.40, 0.55), Vector3(11, 0.5, 2.0), -0.022, 0.0, 0.10, 8.0],
	["fusilier", [1, 0, 2], 12, Vector3(52, -0.35, 12.5), Vector3(1.6, 0.5, 0.12), Vector2(0.30, 0.40), Vector3(24, 0.4, 0.22), 0.011, 0.0, 0.04, 8.0],
	["tang", [0], 9, Vector3(70, -1.2, 21.0), Vector3(1.7, 0.7, 0.4), Vector2(0.28, 0.38), Vector3(5.0, 0.5, 0.9), 0.030, 0.0, 0.16, 7.0],
	["tang", [1], 9, Vector3(44, -0.4, 21.0), Vector3(1.7, 0.7, 0.4), Vector2(0.24, 0.34), Vector3(5.5, 0.5, 0.9), -0.028, 0.0, 0.16, 7.0],
	["tang", [2, 2, 1], 7, Vector3(29, -1.6, 20.9), Vector3(1.4, 0.5, 0.4), Vector2(0.26, 0.36), Vector3(4.0, 0.4, 0.9), 0.030, 0.0, 0.14, 7.0],
	["butterfly", [0, 1, 2], 16, Vector3(52, -0.7, 20.9), Vector3(27, 1.4, 0.5), Vector2(0.24, 0.33), Vector3(1.6, 0.22, 0.45), 0.034, 1.0, 0.10, 6.0],
	["koi", [0, 1, 2, 3], 4, Vector3(50, 2.35, 16.6), Vector3(21, 0.25, 0.3), Vector2(0.80, 1.05), Vector3(5.0, 0.25, 3.0), 0.018, 1.0, 0.16, 4.2],
	["koi", [3, 0, 2, 1, 0], 5, Vector3(54, -0.6, 22.4), Vector3(22, 1.0, 0.4), Vector2(0.62, 0.90), Vector3(4.6, 0.3, 1.5), -0.020, 1.0, 0.16, 4.6],
	["clown", [0, 0, 1, 0, 2], 3, Vector3.ZERO, Vector3(0.30, 0.10, 0.22), Vector2(0.15, 0.20), Vector3(0.34, 0.09, 0.22), 0.060, 1.0, 0.05, 10.0],          # (at home: so many to an anemone)
	["puffer", [0, 1], 6, Vector3(47, -0.4, 20.7), Vector3(24, 1.3, 0.3), Vector2(0.32, 0.46), Vector3(1.4, 0.18, 0.45), 0.018, 1.0, 0.08, 5.0],
	["ray", [0], 1, Vector3(54, 3.7, 19.3), Vector3.ZERO, Vector2(2.8, 2.8), Vector3(22, 0.6, 3.2), 0.012, 0.0, 0.0, 1.7],
	["ray", [1, 2], 2, Vector3(48, -1.0, 33.2), Vector3(9, 0.4, 0.5), Vector2(2.0, 2.6), Vector3(17, 0.6, 3.2), -0.011, 0.0, 0.3, 1.9],
	["koi", [0], 1, Vector3(50, 1.9, 43.0), Vector3.ZERO, Vector2(11.0, 11.0), Vector3(27, 1.0, 5.5), 0.0055, 0.0, 0.0, 0.95],
	["koi", [3], 1, Vector3(60, 5.8, 32.4), Vector3.ZERO, Vector2(8.0, 8.0), Vector3(22, 0.8, 3.4), -0.006, 0.0, 0.0, 1.15],
]
const COATS := {"fusilier": 3, "tang": 3, "butterfly": 3, "koi": 4, "clown": 3, "puffer": 2, "ray": 3}


## The same baths again, drowned and far too big (tools/bake/sunken.py), with corals here and there (tools/bake/reef.py), paper boats the size of ships going
## over, and fish: seven kinds, in all their coats (tools/bake/fish.py). The big ones go round the pillars, so mind where those are.
func _out_there(lo: Vector3, hi: Vector3) -> void:
	_sea = Node3D.new(); add_child(_sea); var wet := {"caustic": Kit.caustic(), "surface": hi.y, "thick": 0.0155, "tinge": Vector3(1.10, 1.06, 0.96)}
	var box := BoxMesh.new(); box.size = hi - lo - Vector3.ONE * 0.10; box.flip_faces = true; var deep := MeshInstance3D.new(); deep.mesh = box; deep.position = (lo + hi) * 0.5; deep.material_override = Kit.mat("deep", {"ripples": Kit.ripples()}.merged(wet)); deep.sorting_offset = -400.0; add_child(deep)          # (drawn last: most of it's behind something)
	for q in [[Vector3(66, 11.0, 34), 0.5, 7.9], [Vector3(38, 11.6, 27), -0.4, 5.8], [Vector3(92, 11.4, 52), 1.2, 10.0]]: var n := prop("skiff", Vector3(0.80, 1.06, 1.12), Vector3.ONE, "skiff"); n.position = q[0]; n.rotation.y = q[1]; n.scale = Vector3.ONE * q[2]; _ships.append([n, q[0]])
	var homes := _reef(wet); var made: Node3D = load("res://places/fish.glb").instantiate(); var rng := RandomNumberGenerator.new(); rng.seed = 11
	for f in FISH:
		var home_: bool = f[0] == "clown"; var many: int = f[2] * (homes.size() if home_ else 1); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = (made.find_child(f[0], true, false) as MeshInstance3D).mesh; mm.instance_count = many
		var spread: Vector3 = f[4]; var alone: bool = f[8] > 0.5; var pair: bool = f[0] == "butterfly"; var turn := 0.0; var last := Vector3.ZERO; var all := AABB()
		for i in many:
			var o := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)); if not alone and o.length() > 1.0: o /= o.length()          # (a shoal's round; the rest are strung out along the glass)
			if alone and not home_: o.x = (i + 0.5 + rng.randf_range(-0.28, 0.28)) / many * 2.0 - 1.0
			if pair and i % 2: o = last + Vector3(0.5, rng.randf_range(-0.12, 0.12), 0.22) / spread; turn += 0.03          # (these go about in twos)
			else: last = o; turn = rng.randf() if alone else rng.randf_range(-0.012, 0.012)
			var at: Vector3 = (homes[i / f[2]] if home_ else f[3]) + o * spread; all = AABB(at, Vector3.ZERO) if i == 0 else all.expand(at)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(f[5].x, f[5].y)), at)); mm.set_instance_custom_data(i, Color(turn, f[1][(i / 2 if pair else i) % f[1].size()], rng.randf_range(0.85, 1.15), f[9] * rng.randf_range(0.5, 1.0)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var more: Vector3 = f[6] + Vector3.ONE * (0.4 + f[5].y); mi.custom_aabb = AABB(all.position - more, all.size + more * 2.0); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("sort", f)
		mi.material_override = Kit.mat("fish", {"coat": Kit.pic("fish_" + f[0]), "coats": float(COATS[f[0]]), "reach": f[6], "pace": f[7], "eight": f[8], "beat": f[10], "wings": 1.0 if f[0] == "ray" else 0.0, "bend": {"tang": 0.055, "butterfly": 0.05, "puffer": 0.045, "clown": 0.09}.get(f[0], 0.10), "shiny": 0.75 if f[0] == "fusilier" else 0.45}.merged(wet)); _sea.add_child(mi)
	made.free()


## The tiles, and what grows on them. -> where the anemones are
func _reef(wet: Dictionary) -> Array:
	var hall: Node3D = load("res://places/sunken.glb").instantiate(); var bed := MeshInstance3D.new(); bed.mesh = (hall.find_child("sunken", true, false) as MeshInstance3D).mesh; bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bed.sorting_offset = -200.0; _sea.add_child(bed); hall.free()
	bed.material_override = Kit.mat("sunken", {"light": Kit.pic("sunken_light"), "stuff": look.get_shader_parameter("stuff"), "stuff_relief": look.get_shader_parameter("stuff_relief"), "grain": Kit.grain()}.merged(wet)); var skin := Kit.mat("reef", {"coat": Kit.pic("reef_coat")}.merged(wet)); var made: Node3D = load("res://places/reef.glb").instantiate()
	var where: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://places/reef.bin")); var homes := []
	for k in where:
		var mesh: Mesh = (made.find_child(k, true, false) as MeshInstance3D).mesh; var parts := {}
		for q in where[k]:
			parts.get_or_add(int(q[0] / 26.0), []).append(q)          # (a stretch at a time, so what's behind you isn't drawn)
			if k == "anemone": homes.append(Vector3(q[0], q[1] + 0.52 * q[4], q[2]))
		for p in parts:
			var l: Array = parts[p]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = l.size()
			for i in l.size(): var q: Array = l[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]) * Basis.from_scale(Vector3(q[4], q[5], q[4])), Vector3(q[0], q[1], q[2]))); mm.set_instance_custom_data(i, Color(q[6], q[7], q[8]))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = skin; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 1.5; mi.visibility_range_end = {"grass": 42.0, "anemone": 40.0, "rubble": 48.0}.get(k, 64.0); mi.set_meta("reef", k); _sea.add_child(mi)
	made.free(); return homes


## The one you can sit in (tools/bake/skiff.py): everything on it is lower than your eyes.
const SEAT := Vector3(0.34, 1.43, 0.0)
func _boat_in(now := false) -> void:
	if _boat == null: _boat = prop("skiff", Vector3.ONE, Vector3.ONE, "skiff"); _boat.position = Vector3(87.5, _level[2], -3.0); _boat.visible = now; _candle = glow(Vector3.ZERO, 0.5, Vector3(1.0, 0.78, 0.42), 0.55, 1.0); _candle.reparent(_boat); _candle.position = Vector3(1.02, 0.42, 0.0)
	if _hull == null: _hull = moves(_boat, Vector3(2.6, 1.1, 1.1), Vector3(0, 0.25, 0))
	if now: _boat.position = _path.get_point_position(0)


## In you get, and it goes.
func _aboard() -> void:
	main.sound.play("paper", -6.0); var w: Walker = main.walker; w.in_water = false; _hull.collision_layer = 0; var eye := w.cam.global_position; w.sit({"eye": _boat.to_global(SEAT), "yaw": -PI * 0.5, "pitch": -0.04, "stand": Vector3(66.0, 0.03, 1.2), "foot": Vector3(66.0, 0.03, 1.2)}); w.held = true; w.position = _boat.position; w.cam.position = eye - w.position; main.breath = -1e9; _sail = 0.0; main.ui.say("complex_5", 1.5); main.ui.say("complex_6", 16.0)


func tick(delta: float) -> void:
	_t += delta; var w: Walker = main.walker; var still := true; var hall := 0 if w.position.x < 28.0 else 1 if w.position.x < 60.0 else 2
	if hall != _hall_now: _hall_now = hall; var v := _sun(hall); v.merge({"taken_at": Vector3(X0[hall] + 12.0, 2.2, 0), "room_min": Vector3(X0[hall], DEEP[hall], -Z), "room_max": Vector3(X1[hall] + (4.0 if hall < 2 else 0.0), 14.6, Z)}); tell(self, v)
	for i in 3:
		var to: float = FULL if water == i + 1 else DEEP[i] - 0.1 + (0.16 if water > i + 1 or _level[i] > DEEP[i] - 0.05 else 0.0); var was: float = _level[i]; _level[i] = move_toward(was, to, delta * (0.42 if to > was else 0.55)); if absf(_level[i] - to) > 0.01: still = false
		_ponds[i].position.y = _level[i]; _ponds[i].visible = _level[i] > DEEP[i] - 0.05; _ponds[i].material_override.set_shader_parameter("rush", 0.0 if still else 1.4)
	if _moving > 0.0 and still:
		_moving = 0.0; main.sound.play("drip", -12.0)
		if water == 3: finish()
	var pools := []; for i in 3: pools.append(Vector4(_level[i], X0[i] + 3.9, X1[i] + 0.1, 1.0 if _level[i] > DEEP[i] else 0.0))
	Real.tell(look, "pool", pools)
	for u in _wheels: if u.turn > 0.35 and main.walker.position.distance_to(u.n.global_position) < 2.6: main.hands.work("turn", u.n.global_position + Vector3(0, 0, 0.05))
	for u in _wheels: if u.turn > 0.0: u.turn = maxf(0.0, u.turn - delta / 2.2); u.n.rotation.z -= delta * 3.4 * sin(u.turn * PI)
	if _sail < 0.0:
		if water == 3 and _level[2] > -1.0: _boat.visible = true; var to := _path.get_point_position(0); _boat.position = _boat.position.lerp(Vector3(to.x, _level[2], to.z), 1.0 - exp(-delta * 0.22)); _boat.position.y = _level[2] - 0.08 + sin(_t * 1.1) * 0.03; _boat.rotation = Vector3(sin(_t * 0.9) * 0.03, 0.15 + sin(_t * 0.3) * 0.12, sin(_t * 0.7) * 0.02)
		elif water != 3: _boat.visible = _level[2] > -1.0; _boat.position.y = _level[2] - 0.08
	else:
		var long := _path.get_baked_length(); var was := _boat.rotation.y; _sail += delta * lerpf(0.5, 2.1, smoothstep(0.0, 6.0, _sail)); var p := _path.sample_baked(minf(_sail, long)); var q := _path.sample_baked(minf(_sail + 0.8, long)); var d := q - p
		if d.length() > 0.05: _boat.rotation.y = lerp_angle(_boat.rotation.y, atan2(-d.z, d.x), 1.0 - exp(-delta * 2.0)); _boat.rotation.z = lerpf(_boat.rotation.z, atan2(d.y, Vector2(d.x, d.z).length()), 1.0 - exp(-delta * 2.5))
		_boat.position = p + Vector3(0, -0.08 + sin(_t * 1.1) * 0.03, 0)
		_boat.rotation.x = sin(_t * 0.8) * 0.018; var by := angle_difference(was, _boat.rotation.y)          # (you turn as it turns; you can still look about)
		if w.seat != null: w.position = _boat.position; w.seat.eye = _boat.to_global(SEAT); w.yaw = wrapf(w.yaw + by, -PI, PI); w._look_to.x += by
		var k := smoothstep(9.0, 15.0, p.z); RenderingServer.global_shader_parameter_set("haze", haze.lerp(SEA, k * smoothstep(16.0, 26.0, p.x))); _boat.material_override.set_shader_parameter("tint", Vector3.ONE.lerp(Vector3(0.84, 0.95, 1.0), k))
		if _sail > long - 3.0: leave()
	_sea.visible = hall == 2 or _sail >= 0.0
	for s in _ships: s[0].visible = _sea.visible; s[0].position = s[1] + Vector3(sin(_t * 0.05) * 5.0, sin(_t * 0.4) * 0.4, 0); s[0].rotation.z = sin(_t * 0.3) * 0.05


# ---------------------------------------------------------------- in the water

func _in_pool(p: Vector3) -> int:
	for i in 3: if p.x > X0[i] + 4.0 and p.x < X1[i] and absf(p.z) < Z + 5.2: return i
	return -1


## The bottom under here: the steps, or the floor.
func _bottom(i: int, p: Vector3) -> float:
	var y: float = DEEP[i]
	if p.z < -Z + 3.0 and p.x < X0[i] + 4.0 - y * 1.62: return maxf(y, -(p.x - X0[i] - 4.0) / 1.62)
	return y


func carry(w: Walker, delta: float) -> bool:
	var p := w.position; var i := _in_pool(p)
	if not w.in_water:
		if i < 0 or _level[i] - p.y < 1.25: return false
		w.in_water = true; w.sink = minf(w.velocity.y, 0.0); main.sound.play("splash", -9.0 if w.sink > -2.0 else -4.0); main.ui.say("complex_swim", 3.0)
	if i < 0: w.in_water = false; return false
	var top: float = _level[i]; w.surface = top; w.velocity.y = 0.0; p += Vector3(w.velocity.x, 0, w.velocity.z) * delta; var dt := minf(delta, 0.05); var to := top - 1.36 + sin(_t * 1.2) * 0.018; var low := _bottom(i, p)
	if p.y < to - 0.22: w.sink = lerpf(w.sink, 0.55, 1.0 - exp(-dt * 0.9))          # (down there you rise slowly, so there's time to look)
	else: w.sink += ((to - p.y) * 9.0 - w.sink * 3.2) * dt
	p.y = maxf(p.y + w.sink * delta, low + 0.04)
	var room := i == 2 and absf(p.x - X0[2] - 16.0) < 1.5 and p.y < DEEP[2] + 0.55          # the small one, at the bottom of the last pool
	if p.z < -Z + 0.3: if room or (i == 2 and p.z < -Z - 0.1): p.z = maxf(p.z, -Z - 4.4); p.x = clampf(p.x, X0[2] + 14.5, X0[2] + 17.5) if p.z < -Z - 0.1 else p.x; p.y = minf(p.y, DEEP[2] + 0.42)
	else: p.z = -Z + 0.3
	p.z = minf(p.z, Z - 0.3)
	if p.x < X0[i] + 4.33 or p.x > X1[i] - 0.33:                                       # out on to the side, if the water's high enough; otherwise it's a wall
		var deck: bool = p.x < X0[i] + 4.33 or i < 2
		if deck and top > -0.62: w.in_water = false; w.sink = 0.0; w.cam.position.y += p.y - 0.02; p.y = 0.02; p.x = X0[i] + 3.8 if p.x < X0[i] + 4.33 else X1[i] + 0.2; main.sound.play("drip", -12.0); w.position = p; return true
		p.x = clampf(p.x, X0[i] + 4.33, X1[i] - 0.33)
	if top - low < 1.22: w.in_water = false; w.sink = 0.0; p.y = maxf(p.y, low + 0.02)
	var go := Vector3(p.x - w.position.x, 0, p.z - w.position.z); w.position.y = p.y
	for k in 3:                          # (what's in the way in the water's in the way)
		if go.length() < 0.0005: break
		var bump := w.move_and_collide(go); if bump == null: break
		var n := bump.get_normal(); go = bump.get_remainder().slide(Vector3(n.x, 0, n.z).normalized() if Vector2(n.x, n.z).length() > 0.05 else n); go.y = 0.0
	w.position.y = p.y; p = w.position
	if p.z < -Z - 1.0 and not has_meta("found"): set_meta("found", true); main.ui.say("complex_secret"); for k in 4: main.sound.note(k * 2 + 1, "bell", -14.0)
	return true


func breathed(n: int) -> void: if n == 2: main.ui.say("complex_sit")
func allowed(p: Vector3) -> bool: return p.z < 11.0


func goal() -> Array: return ["g_complex"] if not finished else ["g_complex_out"]


func next() -> Array:
	if _sail >= 0.0 or _moving > 0.0: return []
	if finished: return ["n_boat9", _boat.position + Vector3(0, 0.8, 0)] if main.walker.position.x > 63.0 else ["n_low", Vector3(49.2, DEEP[1] + 1.2, Z)]
	var x: float = main.walker.position.x; var behind: bool = main.walker.position.z < -7.2
	if not _shoved: return ["n_panel", Vector3(-4.6, 1.2, -5.0)]
	if water == 0: return ["n_wheel", Vector3(10.0, 1.25, -10.0)]
	if water == 1: return ["n_wheel", Vector3(24.0, 1.25, -10.0)] if x > 20.0 else ["n_ledge", Vector3(22.0, 1.2, 0)]
	if x > 52.0 or (behind and x > 50.0): return ["n_wheel", Vector3(56.0, 1.25, -10.0)]
	return ["n_ledge", Vector3(54.0, 1.2, 0)] if x > 31.5 else ["n_low", Vector3(17.2, DEEP[0] + 1.2, Z)]
