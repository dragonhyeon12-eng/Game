extends Plain
## 13, THE DROWNED BATHS: the pools again, a minute later. Nobody's changed the water or the lamps. Four rooms on one body of water; each chain
## lets some of it out, and what's under it is the way on.

const LEVEL := [0.0, -2.2, -4.4, -7.7]
const LOW := -7.9                       # the bottom of the hall that doesn't end
const PIT := -110.0                     # as far down as there's anything at all
const OPEN := Vector3(0.007, 0.0145, 0.0165)          # what it's like to look down into
const ROOF := 8.6                       # and its ceiling
const TEAL := Color(0.30, 0.45, 0.44)
const GREY := Color(0.60, 0.645, 0.65)
const WHITE := Color(0.84, 0.88, 0.87)
const PALE := Color(0.62, 0.68, 0.67)
const TOWER := Vector3(101.0, 0.0, 17.0)
const HEAD := Vector3(44.0, -5.70, -40.0)
const BIG := 13.0
const EYE := Vector3(0.1235, 0.508, 0.244)
const FACES := 0.927                    # the way it looks once it's made up its mind: at the way out of the last room
const DYES := [Vector3(0.52, 0.86, 0.78), Vector3(0.52, 0.86, 0.78), Vector3(0.86, 1.0, 0.95), Vector3(0.62, 0.80, 0.95), Vector3(1.0, 0.86, 0.62), Vector3(0.78, 0.92, 1.0)]
enum {NEAR, FAR, SHELF, SKY, ROOMS, HALL}
var chain := 0                          # how many have been pulled
var _lv := 0.0                          # where the water is
var _going := -1.0                      # seconds since the last one was
var _on := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]          # the lamps: how much each lot's on, and is meant to be
var _want := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
var _dying := {}                        # which of them are going, and since when
var _waters: Array = []
var _roof: ShaderMaterial
var _floor: ShaderMaterial
var _alive := 1.0                       # how many lamps are left in the endless one
var _head: Node3D
var _marble: ShaderMaterial
var _plain: ShaderMaterial
var _eyes: Array = []
var _lids: Node3D
var _out: Node3D
var _gates := {}
var _chains: Array = []
var _balls: Array = []
var _inks: Array = []                   # what's written, which turns into something else
var _shuts: Array = []                  # the eyes that are shut (for now)
var _hands: Array = []
var _said := {}
var _t := 0.0
var _dark_for := -1.0
var _groan := 24.0
var _swell := 0.0
var _murk: MeshInstance3D
var _bottom: StaticBody3D                # there isn't one, until the water's gone
var _deep_: Array = []                   # what goes on down
var _behind: MeshInstance3D              # past the last of it


func build() -> void:
	tune = "drowned"; air = "drowned"; under = "tile"; bed = 4; lowest = -104.0; can_sit = true; lamp = 1.0
	_behind = MeshInstance3D.new(); var ball := SphereMesh.new(); ball.radial_segments = 24; ball.rings = 12; ball.radius = main.lens.cam.far * 0.97; ball.height = ball.radius * 2.0; _behind.mesh = ball; _behind.material_override = Kit.mat("behind"); _behind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _behind.extra_cull_margin = 4000.0; add_child(_behind)
	film = {"key": 0.32, "bloom": 0.50, "vignette": 0.54, "film": 0.45, "sat": 0.94, "low": Vector3(0.92, 1.0, 1.02), "high": Vector3(1.0, 1.0, 0.98), "exposure": 1.35, "murk": Vector3(0.001, 0.007, 0.009)}
	haze = Vector4(0.085, 0.115, 0.125, 0.0115); vapour = {"sunk": 1.0, "body": Vector4(0.060, -0.5, 1.5, 0.8), "floor": 0.004, "own": Vector3(0.012, 0.022, 0.024), "drift": Vector3(0.16, 0.0, 0.07)}; motes = {"box": 6.0, "amount": 0.5, "colour": Vector3(0.80, 0.92, 0.95)}; bounds = Rect2(-46.0, -84.0, 163.6, 123.6)
	chain = clampi(int(noted("chain", 0)), 0, 3); _lv = LEVEL[chain]
	around = [Vector3(-2.0, 1.3, 15.0), Vector3(-14.0, -1.15, 6.0), Vector3(14.0, 2.5, 26.0)]
	light({"age": 0.85, "vary": 0.55, "grout": 0.86, "wavers": 0.050, "dyed": 1.0, "lots_on": 1.0, "lots": [Vector4(-14, 15.9, 14, 26.0), Vector4(-14, 6, 14, 15.9), Vector4(-14, 6, -11.3, 26), Vector4(23, 0, 64.3, 30.5), Vector4(64.4, 0, 119, 35), Vector4.ZERO], "dyes": PackedVector3Array(DYES), "gloomy": 1.0, "deep": Vector4(0.30, 0.62, 0.60, 0.0), "lost": 0.10, "to_key": Vector3(0.2, 0.9, 0.3).normalized(), "key": Vector3(0.10, 0.12, 0.12), "above": Vector3(0.20, 0.24, 0.25), "below": Vector3(0.12, 0.15, 0.16), "tide": Vector4(LEVEL[0], LEVEL[1], LEVEL[2], 1.0)})
	_landing(); _green(); _endless(); _pillars(); _warren(); _round(); b.done(self, look)
	_statue(); _writing(); _surfaces(); _all_chains(); _line_out(); _lives()
	start = [Vector3(0.0, 0.53, 38.4), Vector3(-12.2, 0.38, 13.5), Vector3(42.2, 6.05, 21.5), Vector3(TOWER.x + 2.2, 3.15, TOWER.z)][chain]; start_yaw = [0.0, -PI * 0.25, -PI * 0.5, PI * 0.5][chain]
	seat(Vector3(-13.35, 1.17, 24.2), -PI * 0.5, Vector3(-12.6, 0.38, 24.2), 1.5)
	for i in 6: _want[i] = _should(i); _on[i] = _want[i]
	_alive = _left_of(); _tell_all(); main.ui.say(["drowned_0", "drowned_back", "drowned_back", "drowned_back"][chain], 4.0); main.ui.say("drowned_rope", 9.0); words()


# ---------------------------------------------------------------- the building

func _w(a: Vector3, c: Vector3, y0: float, y1: float, col: Color, holes := [], thick := 0.5) -> void: b.wall(a, c, y0, y1, thick, col, Blocks.TILE, holes)


## Where the train lets you off: a landing, doors that don't open again, steps down into it.
func _landing() -> void:
	b.span(Vector3(-4, 0.1, 30), Vector3(4, 0.5, 40), PALE, Blocks.TILE, true, "Yz"); b.stairs(Vector3(0, -1.15, 26.6), Vector3(0, 0.5, 30.0), 8.0, PALE, Blocks.TILE, 0.165); b.span(Vector3(-4, -1.45, 26.0), Vector3(4, -1.15, 30.0), PALE, Blocks.TILE, true, "Y")
	b.span(Vector3(-4, 3.0, 26.4), Vector3(4, 3.3, 40), TEAL, Blocks.TILE, false, "y")
	for s in [-1, 1]: b.span(Vector3(s * 4.0, -1.15, 26.4), Vector3(s * 4.4, 3.0, 40.0), TEAL, Blocks.TILE)
	b.span(Vector3(-4.4, 0.5, 40.0), Vector3(4.4, 3.0, 40.4), TEAL, Blocks.TILE); b.put("pool_doors", Vector3(0, 0.5, 39.86), PI)


## The green one: low, waist deep, black windows, one shelf with a light on it.
func _green() -> void:
	b.span(Vector3(-14, -1.45, 6), Vector3(14, -1.15, 26), TEAL, Blocks.TILE, true, "Y"); b.span(Vector3(-14, 2.5, 6), Vector3(14, 2.8, 26), TEAL.darkened(0.12), Blocks.TILE, false, "y")
	_w(Vector3(-14, 0, 26.2), Vector3(14, 0, 26.2), -1.15, 2.5, TEAL, [[10.0, 18.0, -1.15, 2.5]], 0.4); _w(Vector3(-14, 0, 5.8), Vector3(14, 0, 5.8), -1.15, 2.5, TEAL, [[18.0, 23.0, -1.15, 1.6]], 0.4)
	b.span(Vector3(-14.4, -1.15, 5.6), Vector3(-14, 2.5, 26.4), TEAL, Blocks.TILE); var holes := []; for k in 4: holes.append([1.4 + k * 4.7, 4.9 + k * 4.7, 0.55, 2.15])
	_w(Vector3(14.2, 0, 26.0), Vector3(14.2, 0, 6.0), -1.15, 2.5, TEAL, holes, 0.4)
	b.span(Vector3(14.42, 0.3, 6.0), Vector3(14.5, 2.4, 26.0), Color(0.012, 0.014, 0.016), Blocks.PLAIN)
	for z in [9.2, 14.6, 20.2]: for x in [-6.4, 2.6]: b.box(Vector3(x + 0.25 * sin(z), 0.675, z), Vector3(0.72, 3.65, 0.72), TEAL.lightened(0.05), Blocks.TILE)
	# the shelf, with a sloping edge
	b.span(Vector3(-14, -1.15, 6.0), Vector3(-10.6, 0.35, 26.0), PALE, Blocks.TILE, true, "YXzZ"); b.stairs(Vector3(-8.4, -1.15, 18.2), Vector3(-10.6, 0.35, 18.2), 2.0, PALE, Blocks.TILE, 0.187)
	for q in [[6.0, 17.2], [19.2, 26.0]]:
		b.quad(Vector3(-9.7, -1.15, q[1]), Vector3(-9.7, -1.15, q[0]), Vector3(-10.5, 0.86, q[0]), Vector3(-10.5, 0.86, q[1]), PALE, Blocks.TILE); b.span(Vector3(-10.72, 0.35, q[0]), Vector3(-10.5, 0.86, q[1]), PALE, Blocks.TILE, true, "xYzZ"); b.bar(Vector3(-10.6, -1.15, q[0]), Vector3(-9.95, 0.3, q[1]))
		for z in [q[0], q[1]]: b.tri(Vector3(-10.5, -1.15, z), Vector3(-9.7, -1.15, z), Vector3(-10.5, 0.86, z), PALE, Blocks.TILE); b.tri(Vector3(-9.7, -1.15, z), Vector3(-10.5, -1.15, z), Vector3(-10.5, 0.86, z), PALE, Blocks.TILE)
	b.put("pool_bench", Vector3(-13.6, 0.35, 24.2), PI * 0.5); b.bar(Vector3(-13.9, 0.35, 22.7), Vector3(-13.3, 0.8, 25.7))
	for z in [9.0, 13.0, 17.0, 21.0, 25.0]: b.box(Vector3(-12.3, 2.47, z), Vector3(1.6, 0.06, 0.34), Color(0.95, 1.0, 0.97), Blocks.LIT, 0.0, false)
	for i in 5: for j in 4: b.post(Vector3(-7.6 + j * 5.4, 2.50, 7.8 + i * 4.1), Vector3(-7.6 + j * 5.4, 2.47, 7.8 + i * 4.1), 0.17, Color(0.95, 1.0, 0.97), Blocks.LIT, 14)
	# on, through a low place
	b.span(Vector3(4, -1.45, 0.0), Vector3(9, -1.15, 6.0), TEAL, Blocks.TILE, true, "Yz"); b.span(Vector3(4, 1.6, 0.5), Vector3(9, 1.9, 5.6), TEAL, Blocks.TILE, false, "y")
	for x in [3.8, 9.2]: b.box(Vector3(x, 0.225, 3.05), Vector3(0.4, 2.75, 5.1), TEAL, Blocks.TILE)


## The one that doesn't end: a wall to come out of, and then nothing to hold on to.
func _endless() -> void:
	b.wall(Vector3(-60, 0, 0.25), Vector3(130, 0, 0.25), LOW, ROOF, 0.5, PALE, Blocks.TILE, [[64.0, 69.0, -1.15, 1.6], [86.0, 89.0, LOW, -0.6], [94.0, 99.0, 1.4, 5.6], [156.0, 159.0, LOW, -5.0]])
	for q in [[64.0, 1.6, 5.0], [86.0, -0.6, 3.0], [156.0, -5.0, 3.0]]: var x: float = q[0] - 60.0; b.span(Vector3(x - 0.24, q[1], -0.05), Vector3(x + q[2] + 0.24, q[1] + 0.24, 0.0), WHITE, Blocks.TILE, false)
	# a ledge along part of it, with the end broken off
	b.span(Vector3(9.6, -2.6, -1.5), Vector3(23.5, -1.95, 0.0), PALE, Blocks.TILE); b.box(Vector3(24.6, -2.75, -0.8), Vector3(1.5, 0.6, 1.4), PALE, Blocks.TILE, 0.16, true, "xXyYzZ", Vector3(0.12, 0, -0.32))
	# up to its mouth, for when there's no water
	var d := Vector3(sin(FACES), 0, cos(FACES)); var f := Vector3(HEAD.x, 0, HEAD.z); b.stairs(f + d * 9.6 + Vector3(0, LOW, 0), f + d * 4.35 + Vector3(0, -4.56, 0), 3.0, WHITE, Blocks.TILE, 0.196); b.ramp(f + d * 4.4 + Vector3(0, -4.56, 0), f + d * 1.0 + Vector3(0, -4.50, 0), 2.0)


func _pier(x: float, z: float, holes: Dictionary) -> void:          # holes: a side ("e" "w" "n" "s") -> [[from, to (from its middle), low, high], ...]
	for s in ["n", "s", "w", "e"]:
		var l: Array = holes.get(s, []).map(func(h): return [h[0] + (2.0 if s in ["n", "s"] else 1.6), h[1] + (2.0 if s in ["n", "s"] else 1.6), h[2], h[3]])
		match s:
			"n": b.wall(Vector3(x - 2, 0, z - 1.8), Vector3(x + 2, 0, z - 1.8), LOW, 12.0, 0.4, GREY, Blocks.TILE, l)
			"s": b.wall(Vector3(x - 2, 0, z + 1.8), Vector3(x + 2, 0, z + 1.8), LOW, 12.0, 0.4, GREY, Blocks.TILE, l)
			"w": b.wall(Vector3(x - 1.8, 0, z - 1.6), Vector3(x - 1.8, 0, z + 1.6), LOW, 12.0, 0.4, GREY, Blocks.TILE, l)
			"e": b.wall(Vector3(x + 1.8, 0, z - 1.6), Vector3(x + 1.8, 0, z + 1.6), LOW, 12.0, 0.4, GREY, Blocks.TILE, l)


## A floor in one, and a ceiling (0: none).
func _cell(x: float, z: float, y: float, top := 0.0) -> void:
	b.span(Vector3(x - 1.6, y - 0.2, z - 1.6), Vector3(x + 1.6, y, z + 1.6), GREY, Blocks.TILE, true, "Yy")
	if top != 0.0: b.span(Vector3(x - 1.6, top, z - 1.6), Vector3(x + 1.6, top + 0.2, z + 1.6), GREY, Blocks.TILE, false, "yY")


## Four metres up, round the inside of one. It starts and ends in its south-east corner.
func _up(x: float, z: float, y: float) -> void:
	var c := [Vector2(1.15, 1.15), Vector2(1.15, -1.15), Vector2(-1.15, -1.15), Vector2(-1.15, 1.15), Vector2(1.15, 1.15)]
	for i in 4:
		var p: Vector2 = c[i]; var q: Vector2 = c[i + 1]; var d := (q - p).normalized() * 0.45; var h := y + i
		b.stairs(Vector3(x + p.x + d.x, h, z + p.y + d.y), Vector3(x + q.x - d.x, h + 1.0, z + q.y - d.y), 0.9, GREY, Blocks.TILE, 0.2, i == 0)
		b.span(Vector3(x + q.x - 0.45, h + 0.82, z + q.y - 0.45), Vector3(x + q.x + 0.45, h + 1.0, z + q.y + 0.45), GREY, Blocks.TILE)


## The tall one: towers of tile standing in the dark with doors at the wrong heights, and what's left of the roof lying across them.
func _pillars() -> void:
	b.span(Vector3(24, LOW - 0.3, 0.0), Vector3(64, LOW, 30), GREY, Blocks.TILE, true, "Y"); _w(Vector3(23.75, 0, 0.5), Vector3(23.75, 0, 30), LOW, 12, GREY); _w(Vector3(24, 0, 30.25), Vector3(64, 0, 30.25), LOW, 12, GREY); _w(Vector3(64.25, 0, 0.5), Vector3(64.25, 0, 30), LOW, 12, GREY, [[12.5, 14.5, -5.3, -2.9], [4.0, 6.0, 3.0, 5.4], [22.0, 24.0, -0.4, 2.0]])
	b.span(Vector3(24, ROOF, 0.0), Vector3(64, 12, 0.5), GREY, Blocks.TILE, true, "Zz"); b.span(Vector3(64.0, -5.6, 12.9), Vector3(64.5, -5.3, 15.1), GREY, Blocks.TILE, true, "Yx")
	_pier(30, 14, {"w": [[-1.0, 1.0, -2.0, 0.4]], "e": [[0.4, 1.6, 2.0, 4.2]], "s": [[0.5, 1.6, 2.0, 4.2]], "n": [[-1.0, 1.0, 5.4, 7.6]]}); _cell(30, 14, -2.0); _up(30, 14, -2.0)
	_pier(37.5, 14, {"w": [[0.4, 1.6, 2.0, 4.2]], "s": [[0.5, 1.6, 6.0, 8.2], [-1.4, 0.4, -2.6, -0.2]], "e": [[-1.0, 1.0, 9.0, 11.2]]}); _cell(37.5, 14, 2.0); _up(37.5, 14, 2.0); _cell(37.5, 14, -2.6, -0.2)
	_pier(37.5, 21.5, {"n": [[0.5, 1.6, 6.0, 8.2]], "e": [[-0.7, 0.7, 6.0, 8.2]], "w": [[-1.0, 1.0, 0.6, 3.0]]}); _cell(37.5, 21.5, 6.0, 8.2); _cell(37.5, 21.5, 0.6, 3.0)
	_pier(30, 21.5, {"n": [[0.5, 1.6, 2.0, 4.2]], "e": [[-1.0, 1.0, -3.4, -1.0]]}); _cell(30, 21.5, 2.0, 4.2); _cell(30, 21.5, -3.4, -1.0)
	_pier(30, 6.5, {"s": [[-1.0, 1.0, 3.0, 5.4]], "e": [[-1.0, 1.0, -0.6, 1.8]]}); _cell(30, 6.5, 3.0, 5.4); _cell(30, 6.5, -0.6, 1.8)
	_pier(45, 6.5, {"w": [[-1.0, 1.0, 1.0, 3.4]], "s": [[-1.0, 1.0, 4.6, 7.0], [-1.0, 1.0, -4.2, -1.8]]}); _cell(45, 6.5, 1.0, 3.4); _cell(45, 6.5, 4.6, 7.0); _cell(45, 6.5, -4.2, -1.8)
	_pier(45, 14, {"w": [[-1.0, 1.0, 3.6, 6.0]], "e": [[-1.0, 1.0, -1.6, 0.8]], "s": [[-1.0, 1.0, 7.4, 9.8]]}); _cell(45, 14, 3.6, 6.0); _cell(45, 14, -1.6, 0.8); _cell(45, 14, 7.4, 9.8)
	_pier(52.5, 6.5, {"w": [[-1.0, 1.0, 6.0, 8.4]], "s": [[-1.0, 1.0, -0.8, 1.6]]}); _cell(52.5, 6.5, 6.0, 8.4); _cell(52.5, 6.5, -0.8, 1.6)
	_pier(52.5, 14, {"w": [[-1.0, 1.0, 1.2, 3.6]], "n": [[-1.0, 1.0, 5.8, 8.2]], "s": [[-1.0, 1.0, -3.8, -1.4]]}); _cell(52.5, 14, 1.2, 3.6); _cell(52.5, 14, 5.8, 8.2); _cell(52.5, 14, -3.8, -1.4)
	_pier(54.0, 23.5, {"w": [[-1.0, 1.0, 4.4, 6.8], [-1.0, 1.0, -2.4, 0.0]], "n": [[-1.0, 1.0, 7.6, 10.0]]}); _cell(54.0, 23.5, 4.4, 6.8); _cell(54.0, 23.5, -2.4, 0.0); _cell(54.0, 23.5, 7.6, 10.0)
	# what's come down: the ways across are the least broken of it
	_beam(Vector3(31.6, 1.90, 14.98), Vector3(35.9, 1.90, 14.98), 1.0); _beam(Vector3(31.05, 1.90, 15.6), Vector3(31.05, 1.90, 19.9), 0.9); _beam(Vector3(38.55, 5.90, 15.6), Vector3(38.55, 5.90, 19.9), 0.9); _beam(Vector3(39.1, 5.90, 21.5), Vector3(44.9, 5.86, 21.5), 1.1)
	_beam(Vector3(47.2, 12.2, 9.0), Vector3(50.8, -6.6, 21.0), 0.8, false); _beam(Vector3(33.0, 11.6, 4.0), Vector3(43.0, 7.0, 11.0), 0.7, false); _beam(Vector3(56.0, 12.0, 17.0), Vector3(61.5, -3.0, 26.0), 0.8, false); _beam(Vector3(24.2, 5.4, 26.2), Vector3(36.0, 9.4, 27.4), 0.7, false); _beam(Vector3(57.0, -8.2, 6.0), Vector3(63.8, 1.0, 9.0), 0.8, false)
	for k in 7: b.span(Vector3(25.0 + k * 6.1, 11.2, 0.5), Vector3(25.7 + k * 6.1, 12.0, 30.0), Color(0.42, 0.44, 0.45), Blocks.CONCRETE, false)
	var dull := RandomNumberGenerator.new(); dull.seed = 5          # a glass roof, and what little gets through it
	for i in 20: for j in 15: var c := Vector3(25.0 + i * 2.0, 12.62, 1.0 + j * 2.0); var l := dull.randf_range(0.30, 0.52) * (0.0 if dull.randf() < 0.08 else 1.0); b.quad(c + Vector3(-1, 0, -1), c + Vector3(1, 0, -1), c + Vector3(1, 0, 1), c + Vector3(-1, 0, 1), Color(0.86, 0.98, 1.06) * l, Blocks.LIT)
	for i in 21: b.span(Vector3(24.0 + i * 2.0 - 0.04, 12.42, 0.5), Vector3(24.0 + i * 2.0 + 0.04, 12.60, 30.0), Color(0.15, 0.16, 0.16), Blocks.METAL, false, "xXy")
	for j in 15: b.span(Vector3(24.0, 12.44, 2.0 * j - 0.03), Vector3(64.0, 12.60, 2.0 * j + 0.03), Color(0.15, 0.16, 0.16), Blocks.METAL, false, "zZy")
	for q in [[24, 0.5, 34, 11], [24, 11, 30, 30], [30, 22, 44, 30], [50, 0.5, 64, 9], [57, 9, 64, 30], [44, 26, 57, 30], [34, 0.5, 50, 4]]: b.span(Vector3(q[0], 12.0, q[1]), Vector3(q[2], 12.3, q[3]), Color(0.36, 0.38, 0.39), Blocks.CONCRETE, false, "yxXzZ")


func _beam(a: Vector3, c: Vector3, wide: float, walk := true) -> void:
	var d := c - a; var flat := Vector2(d.x, d.z).length(); b.box((a + c) * 0.5 - Vector3(0, 0.20 if walk else 0.0, 0), Vector3(wide, 0.60 if walk else 0.7, d.length()), Color(0.46, 0.48, 0.48), Blocks.CONCRETE, atan2(d.x, d.z), true, "xXyYzZ", Vector3(-atan2(d.y, flat), 0, 0))


const DOORS := [[0, 2, 0, 3], [0, 3, 1, 3], [1, 3, 1, 4], [1, 4, 2, 4], [2, 4, 2, 3], [2, 3, 2, 2], [2, 2, 3, 2], [3, 2, 3, 1], [3, 1, 4, 1],           # the way through
	[0, 2, 0, 1], [0, 1, 0, 0], [0, 0, 1, 0], [1, 0, 1, 1], [1, 1, 1, 2], [1, 4, 1, 5], [1, 5, 2, 5], [2, 5, 3, 5], [3, 5, 3, 4], [3, 4, 4, 4], [4, 4, 4, 3], [3, 2, 3, 3], [2, 2, 2, 1], [2, 1, 2, 0], [2, 0, 3, 0], [0, 3, 0, 4], [0, 4, 0, 5], [4, 1, 4, 0], [4, 4, 4, 5], [4, 3, 4, 2]]
const RIGHT := 9                        # (the first so many)
const WX := 64.5
const WZ := 4.0
const DEEP_ := -5.3


## Rooms, all the same. Somebody's been round with a pot of paint: go where the eyes are open.
func _warren() -> void:
	b.span(Vector3(WX, DEEP_ - 0.3, WZ), Vector3(WX + 20.0, DEEP_, WZ + 24.0), WHITE, Blocks.TILE, true, "Y"); b.span(Vector3(WX, -2.4, WZ), Vector3(WX + 20.0, -2.1, WZ + 24.0), WHITE, Blocks.TILE, false, "y")
	var has := func(a: Vector2i, c: Vector2i) -> bool: return DOORS.any(func(d): return (Vector2i(d[0], d[1]) == a and Vector2i(d[2], d[3]) == c) or (Vector2i(d[0], d[1]) == c and Vector2i(d[2], d[3]) == a))
	for i in 6:                          # walls across x, at x = WX + 4 i
		var holes := []; for j in 6:
			if i == 0 and j == 2: holes.append([4.0 * j + 0.9, 4.0 * j + 3.1, DEEP_, -2.9])
			elif i == 5 and j == 1: holes.append([4.0 * j + 1.4, 4.0 * j + 2.6, DEEP_, -3.1])
			elif i > 0 and i < 5 and has.call(Vector2i(i - 1, j), Vector2i(i, j)): holes.append([4.0 * j + 1.4, 4.0 * j + 2.6, DEEP_, -3.1])
		var x := WX + 4.0 * i + (0.15 if i == 0 else 0.0); b.wall(Vector3(x, 0, WZ), Vector3(x, 0, WZ + 24.0), DEEP_, -2.4, 0.3, WHITE, Blocks.TILE, holes)
	for j in 7:
		var holes := []; for i in 5: if j > 0 and j < 6 and has.call(Vector2i(i, j - 1), Vector2i(i, j)): holes.append([4.0 * i + 1.4, 4.0 * i + 2.6, DEEP_, -3.1])
		b.wall(Vector3(WX, 0, WZ + 4.0 * j), Vector3(WX + 20.0, 0, WZ + 4.0 * j), DEEP_, -2.4, 0.3, WHITE, Blocks.TILE, holes)
	for i in 5: for j in 6: if (i * 7 + j * 3) % 4 == 0: b.post(_room(i, j) + Vector3(0, -2.40 - DEEP_, 0), _room(i, j) + Vector3(0, -2.43 - DEEP_, 0), 0.15, Color(1.0, 0.95, 0.82), Blocks.LIT, 14)
	# what's in the wrong ones
	for k in 5: b.put("steel_chair", _room(1, 2) + Vector3(-1.2 + k * 0.6, 0, -0.9), 0.0 if k != 3 else 2.8)
	for k in 3: b.put("lounger", _room(3, 3) + Vector3(-1.0 + k * 1.0, 0, 0.4), PI); b.bar(_room(3, 3) + Vector3(-1.4, 0, -0.5), _room(3, 3) + Vector3(1.4, 0.5, 1.3))
	b.put("lifeguard", _room(2, 0) + Vector3(0.6, 0, -0.6), 2.4); b.put("lifebelt", _room(0, 0) + Vector3(-1.85, 1.6, 0), PI * 0.5); b.put("big_tub", _room(4, 3) + Vector3(0, 0, -0.6)); b.bar(_room(4, 3) + Vector3(-0.9, 0, -1.2), _room(4, 3) + Vector3(0.9, 0.7, 0.0)); b.put("pool_clock", _room(4, 5) + Vector3(0, 1.8, 1.85), PI)


func _room(i: int, j: int) -> Vector3: return Vector3(WX + 4.0 * i + 2.0, DEEP_, WZ + 4.0 * j + 2.0)


## One slice of a round wall: from a0 to a1, r away.
func _slice(r: float, a0: float, a1: float, y0: float, y1: float, inward: bool, col := WHITE) -> void:
	var p := TOWER + Vector3(cos(a0), 0, sin(a0)) * r; var q := TOWER + Vector3(cos(a1), 0, sin(a1)) * r; var u0 := a0 * r; var u1 := a1 * r; var lo := Vector3(0, y0, 0); var hi := Vector3(0, y1, 0)
	if inward: b.quad(p + lo, q + lo, q + hi, p + hi, col, Blocks.TILE, 1.0, 1.0, [Vector2(u0, y0), Vector2(u1, y0), Vector2(u1, y1), Vector2(u0, y1)])
	else: b.quad(q + lo, p + lo, p + hi, q + hi, col, Blocks.TILE, 1.0, 1.0, [Vector2(u1, y0), Vector2(u0, y0), Vector2(u0, y1), Vector2(u1, y1)])


const SIDES := 28
const INN := 3.7                        # inside it: how far to the wall
const TOP := 3.1                        # the room at the top
## The round one, and what's in the middle of it.
func _round() -> void:
	var x0 := 84.65; b.span(Vector3(x0, DEEP_ - 0.3, 8.0), Vector3(118, DEEP_, 34), WHITE, Blocks.TILE, true, "Y"); b.span(Vector3(x0, DEEP_ - 0.3, 0.5), Vector3(96, DEEP_, 8.0), WHITE, Blocks.TILE, true, "Y"); b.span(Vector3(99, DEEP_ - 0.3, 0.5), Vector3(118, DEEP_, 8.0), WHITE, Blocks.TILE, true, "Y")
	b.wall(Vector3(x0 + 0.1, 0, 0.5), Vector3(x0 + 0.1, 0, 34), DEEP_, 14, 0.2, WHITE, Blocks.TILE, [[8.9, 10.1, DEEP_, -3.1]]); _w(Vector3(x0, 0, 34.25), Vector3(118, 0, 34.25), DEEP_, 14, WHITE); _w(Vector3(118.25, 0, 0.5), Vector3(118.25, 0, 34), DEEP_, 14, WHITE)
	b.span(Vector3(x0, ROOF, 0.0), Vector3(118, 14, 0.5), WHITE, Blocks.TILE, true, "Z"); b.span(Vector3(x0, 14, 0.0), Vector3(118, 14.3, 34), GREY, Blocks.CONCRETE, false, "y")
	for x in [90.0, 101.0, 112.0]:
		for z in [6.0, 17.0, 28.0]:          # (three of them still work)
			if x == 101.0 and z == 17.0: continue
			var on := Vector2(x, z) in [Vector2(90, 17), Vector2(101, 28), Vector2(112, 6)]; b.box(Vector3(x, 13.96, z), Vector3(1.3, 0.08, 1.3), Color(1.0, 0.95, 0.84) if on else Color(0.30, 0.31, 0.29), Blocks.LIT if on else Blocks.PLAIN, 0.0, false)
	# down to where the way out is, once it's dry
	b.span(Vector3(95.8, LOW - 0.3, 0.0), Vector3(99.2, LOW, 8.4), WHITE, Blocks.TILE, true, "Y"); b.stairs(Vector3(97.5, LOW, 3.6), Vector3(97.5, DEEP_, 8.0), 3.0, WHITE, Blocks.TILE, 0.2)
	for s in [96.0, 99.0]: b.span(Vector3(s - (0.3 if s < 97 else 0.0), LOW, 0.5), Vector3(s + (0.0 if s < 97 else 0.3), DEEP_, 8.0), WHITE, Blocks.TILE, true, "xX")
	for s in [95.95, 99.05]: for k in 4: b.post(Vector3(s, DEEP_, 1.0 + k * 2.2), Vector3(s, DEEP_ + 0.95, 1.0 + k * 2.2), 0.022, Color(0.62, 0.64, 0.63), Blocks.METAL, 7)
	for s in [95.95, 99.05]: b.post(Vector3(s, DEEP_ + 0.95, 0.6), Vector3(s, DEEP_ + 0.95, 7.8), 0.026, Color(0.62, 0.64, 0.63), Blocks.METAL, 8); b.bar(Vector3(s - 0.05, DEEP_, 0.5), Vector3(s + 0.05, DEEP_ + 1.0, 7.7))
	# the tower: a door in its west side
	var step := TAU / SIDES
	for i in SIDES:
		var a0 := PI + (i - 0.5) * step; var a1 := a0 + step; var here := TOWER + Vector3(cos(a0 + step * 0.5), 0, sin(a0 + step * 0.5)); var low := DEEP_
		if i == 0: low = -2.7
		_slice(7.0, a0, a1, low, 9.0, false); b.here = Transform3D(Basis(Vector3.UP, -(a0 + step * 0.5)), TOWER)
		if i > 0: b.bar(Vector3(6.6, DEEP_, -0.80), Vector3(6.98, 9.0, 0.80))
		else: b.bar(Vector3(6.6, -2.7, -0.80), Vector3(6.98, 9.0, 0.80))
		if i > 0: b.bar(Vector3(INN, -4.3, -0.45), Vector3(INN + 0.3, 6.4, 0.45))
		else: b.bar(Vector3(INN, -1.9, -0.45), Vector3(INN + 0.3, 6.4, 0.45))
		b.here = Transform3D.IDENTITY; here = here
		_slice(INN, a0, a1, -1.9 if i == 0 else -4.1, 6.4, true)
	for i in SIDES: var a := PI + (i - 0.5) * step; var c := a + step; b.tri(TOWER + Vector3(0, 9, 0), TOWER + Vector3(cos(c) * 7, 9, sin(c) * 7), TOWER + Vector3(cos(a) * 7, 9, sin(a) * 7), WHITE, Blocks.TILE); b.tri(TOWER + Vector3(0, 6.4, 0), TOWER + Vector3(cos(a) * INN, 6.4, sin(a) * INN), TOWER + Vector3(cos(c) * INN, 6.4, sin(c) * INN), WHITE, Blocks.TILE)
	# in through the thick of it, and up
	var h := 0.784; var xa := TOWER.x - 6.96; var xb := TOWER.x - INN + 0.02
	b.stairs(Vector3(xa + 0.1, DEEP_, TOWER.z), Vector3(xa + 2.5, -4.1, TOWER.z), h * 2, WHITE, Blocks.TILE, 0.2); b.span(Vector3(xa + 2.5, -4.4, TOWER.z - h), Vector3(xb + 0.3, -4.1, TOWER.z + h), WHITE, Blocks.TILE, true, "Y")
	for s in [-1, 1]: b.span(Vector3(xa, DEEP_, TOWER.z + s * h), Vector3(xb, -1.9, TOWER.z + s * (h + 0.3)), WHITE, Blocks.TILE, true, "z" if s > 0 else "Z")
	b.quad(Vector3(xa, -2.7, TOWER.z - h), Vector3(xb, -1.9, TOWER.z - h), Vector3(xb, -1.9, TOWER.z + h), Vector3(xa, -2.7, TOWER.z + h), WHITE, Blocks.TILE)
	b.post(TOWER + Vector3(0, -4.1, 0), TOWER + Vector3(0, TOP - 0.02, 0), 1.6, GREY, Blocks.TILE, 24, -1.0, true, false)
	b.span(TOWER + Vector3(-INN, -4.4, -INN), TOWER + Vector3(INN, -4.1, INN), WHITE, Blocks.TILE, true, "Y")
	for i in 36: _tread(i)
	for i in 11: var a := PI + 0.31 - i * 0.2; _wedge(a, a - 0.2, 0.0, INN, TOP, 0.2)          # the floor up there: from where the stairs come out, as far as there's room to stand under
	for i in 21: var a := PI + 0.31 - (i + 11) * 0.2; _wedge(a, a - 0.2, 0.0, 1.62, TOP, 0.2)
	b.box(TOWER + Vector3(0, 6.36, 0), Vector3(0.9, 0.06, 0.9), Color(1.0, 0.95, 0.84), Blocks.LIT, 0.0, false)
	# another, that never got finished, or has been falling for a long time
	b.here = Transform3D(Basis.from_euler(Vector3(0.10, 0.4, -0.16)), Vector3(110.5, DEEP_ - 0.6, 27.0)); b.post(Vector3.ZERO, Vector3(0, 8.4, 0), 2.6, WHITE, Blocks.TILE, 24, -1.0, true); b.here = Transform3D.IDENTITY
	b.span(Vector3(86.5, DEEP_, 26.0), Vector3(92.0, -3.9, 33.0), PALE, Blocks.TILE); b.stairs(Vector3(89.2, DEEP_, 23.6), Vector3(89.2, -3.9, 26.0), 2.4, PALE, Blocks.TILE, 0.2)


## A step of the stair in the tower. Two times round, seven metres.
func _tread(i: int) -> void:
	var a := PI - 0.30 - i * 0.332; _wedge(a, a - 0.332, 1.55, INN + 0.02, -4.1 + 0.2 * (i + 1), 0.34); var m := a - 0.166
	b.here = Transform3D(Basis(Vector3.UP, -m), TOWER); b.bar(Vector3(1.55, -4.1 + 0.2 * (i + 1) - 0.3, -0.52), Vector3(INN + 0.05, -4.1 + 0.2 * (i + 1), 0.52)); b.here = Transform3D.IDENTITY


## A slice of a round floor, thick underneath, from r0 out to r1. (a1 is less than a0.)
func _wedge(a0: float, a1: float, r0: float, r1: float, y: float, thick: float) -> void:
	var p := func(a: float, r: float, up: float) -> Vector3: return TOWER + Vector3(cos(a) * r, up, sin(a) * r)
	var flat_ := func(l: Array) -> PackedVector2Array: return PackedVector2Array(l.map(func(v: Vector3): return Vector2(v.x, v.z)))
	var t := [p.call(a1, r0, y), p.call(a0, r0, y), p.call(a0, r1, y), p.call(a1, r1, y)]; b.quad(t[0], t[1], t[2], t[3], WHITE, Blocks.TILE, 1.0, 1.0, flat_.call(t))
	var d := [p.call(a1, r1, y - thick), p.call(a0, r1, y - thick), p.call(a0, r0, y - thick), p.call(a1, r0, y - thick)]; b.quad(d[0], d[1], d[2], d[3], WHITE, Blocks.TILE, 1.0, 1.0, flat_.call(d))
	if r0 > 1.0: b.quad(p.call(a0, r0, y - thick), p.call(a0, r1, y - thick), p.call(a0, r1, y), p.call(a0, r0, y), WHITE, Blocks.TILE, 1.0, 1.0, [Vector2(r0, y - thick), Vector2(r1, y - thick), Vector2(r1, y), Vector2(r0, y)])
	elif r1 > 3.0: b.here = Transform3D(Basis(Vector3.UP, -(a0 + a1) * 0.5), TOWER); b.bar(Vector3(0.0, y - thick, -0.42), Vector3(r1 + 0.05, y, 0.42)); b.here = Transform3D.IDENTITY
	else: b.here = Transform3D(Basis(Vector3.UP, -(a0 + a1) * 0.5), TOWER); b.bar(Vector3(0.0, y - thick, -0.18), Vector3(r1, y, 0.18)); b.here = Transform3D.IDENTITY


# ---------------------------------------------------------------- what's in it

func _plane(size: Vector2, at: Vector3, m: ShaderMaterial, order := 0) -> MeshInstance3D:
	var pm := PlaneMesh.new(); pm.size = size; var mi := MeshInstance3D.new(); mi.mesh = pm; mi.position = at; mi.material_override = m; m.render_priority = order; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); return mi


func _surfaces() -> void:
	_roof = Kit.mat("endless", {"grain": Kit.grain(), "stuff": Real.stuff("stuff"), "stuff_relief": Real.stuff("stuff_relief")}); _plane(Vector2(1300, 600), Vector3(44, ROOF, -300), _roof)
	_floor = Kit.mat("endless", {"grain": Kit.grain(), "stuff": Real.stuff("stuff"), "stuff_relief": Real.stuff("stuff_relief"), "ground": 1.0}); _ground_ = _plane(Vector2(1300, 600), Vector3(44, LOW, -300), _floor)
	var wet := {"ripples": Kit.ripples(), "caustic": Kit.caustic()}; var pano := Kit.pic("drowned_pano0"); var green := {"tint": Vector3(0.008, 0.030, 0.029), "body": 0.62, "swell_": 0.26, "lamps_c": Vector3(0.60, 0.95, 0.86)}
	if pano: green.merge({"mirrored": 1.0, "around": pano, "around2": pano, "taken_at": around[0], "room_min": around[1], "room_max": around[2]})
	_waters.append([_plane(Vector2(28.0, 24.0), Vector3(0, _lv, 18.0), Kit.mat("dark_water", wet.merged(green)), 2), -1.10])
	_waters.append([_plane(Vector2(5.0, 6.0), Vector3(6.5, _lv, 3.0), Kit.mat("dark_water", wet.merged(green)), 2), -1.10])
	_waters.append([_plane(Vector2(1300, 600), Vector3(44, _lv, -300), Kit.mat("dark_water", wet.merged({"grid": 1.0, "over": ROOF, "tint": OPEN, "body": 0.985, "swell_": 0.30, "views": Kit.pic("colossus_views")})), 2), -99.0])
	_waters.append([_plane(Vector2(40.75, 30.0), Vector3(44.125, _lv, 15.0), Kit.mat("dark_water", wet.merged({"tint": Vector3(0.007, 0.015, 0.021), "body": 0.90, "swell_": 0.42, "lamps_c": Vector3(0.66, 0.84, 1.0)})), 2), -99.0])
	_waters.append([_plane(Vector2(20.15, 24.0), Vector3(WX + 10.075, _lv, WZ + 12.0), Kit.mat("dark_water", wet.merged({"tint": Vector3(0.009, 0.026, 0.026), "body": 0.52, "swell_": 0.20, "lamps_c": Vector3(1.0, 0.86, 0.62)})), 2), DEEP_ + 0.05])
	_waters.append([_plane(Vector2(33.5, 34.0), Vector3(101.4, _lv, 17.0), Kit.mat("dark_water", wet.merged({"tint": Vector3(0.008, 0.024, 0.025), "body": 0.62, "swell_": 0.30, "lamps_c": Vector3(1.0, 0.86, 0.62)})), 2), -99.0])
	for i in [1, 3, 5]: var m: ShaderMaterial = _waters[i][0].material_override; m.set_shader_parameter("door_tint", OPEN); m.set_shader_parameter("door_swell", 0.30); m.set_shader_parameter("over", ROOF); m.set_shader_parameter("views", Kit.pic("colossus_views"))
	for w in _waters: w[0].material_override.set_shader_parameter("sheen", 4.0)
	_abyss()
	mirrors = true; for w in _waters: waters.append(w[0])
	var up := [[Vector4(-12.3, 2.4, 13.0, 0.9), Vector4(-12.3, 2.4, 17.0, 0.9), Vector4(-12.3, 2.4, 21.0, 0.9), Vector4(-2.2, 2.4, 20.1, 0.5), Vector4(3.2, 2.4, 16.0, 0.5), Vector4(-2.2, 2.4, 11.9, 0.5)], [], [], [Vector4(47.0, 16.0, 16.0, 2.2), Vector4(40.0, 16.0, 8.0, 1.0)], [], [Vector4(90, 13.9, 17, 1.2), Vector4(112, 13.9, 6, 1.2), Vector4(101, 13.9, 28, 1.2)]]
	for i in up.size(): var l: Array = up[i].duplicate(); var n := l.size(); while l.size() < 6: l.append(Vector4.ZERO); _waters[i][0].material_override.set_shader_parameter("lamps_", l); _waters[i][0].material_override.set_shader_parameter("lamps_n", n)
	for q in [[Vector3(88.0, 0, 13.0), 0.42], [Vector3(92.0, 0, 20.5), 0.30], [Vector3(105.0, 0, 6.0), 0.36], [Vector3(108.0, 0, 30.5), 0.42], [Vector3(66.6, 0, 13.0), 0.30], [Vector3(3.6, 0, 11.0), 0.30]]: _ball(q[0], q[1])
	var gate := func(n: String, at: Vector3, wide: float, high: float, turn: float) -> void:
		var g := part(func(p: Blocks):
			for k in int(wide / 0.20) + 1: p.post(Vector3(-wide * 0.5 + k * 0.20, 0, 0), Vector3(-wide * 0.5 + k * 0.20, high, 0), 0.020, Color(0.20, 0.19, 0.18), Blocks.METAL, 6)
			for y in [0.12, high * 0.5, high - 0.12]: p.box(Vector3(0, y, 0), Vector3(wide, 0.07, 0.035), Color(0.19, 0.18, 0.17), Blocks.METAL, 0.0, false))
		g.position = at; g.rotation.y = turn; _gates[n] = [g, moves(g, Vector3(wide, high, 0.2), Vector3(0, high * 0.5, 0)), at.y, high]
	gate.call("tall", Vector3(27.5, LOW, 0.25), 3.0, 7.3, 0.0); gate.call("warren", Vector3(64.25, -5.3, 14.0), 2.2, 2.4, PI * 0.5); gate.call("out", Vector3(97.5, LOW, 0.25), 3.0, 2.9, 0.0)
	for k in ["tall", "warren", "out"]: if chain > ["tall", "warren", "out"].find(k): _open(k, true)


## Under the big one there's nothing. The wall you came out of goes on down, and so does what the head stands on.
func _abyss() -> void:
	var m := Kit.mat("abyss", {"grain": Kit.grain(), "stuff": Real.stuff("stuff"), "stuff_relief": Real.stuff("stuff_relief")}); var r: ShaderMaterial = m.duplicate(); r.set_shader_parameter("round_", 27.0 * 0.2 / TAU * 6.0); _deep_ = [m, r]; var keep := StaticBody3D.new(); add_child(keep)
	var put := func(mesh: Mesh, at: Vector3, turn: float, shape: Shape3D, where: Vector3) -> void:
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = r if mesh is CylinderMesh else m; mi.position = at; mi.rotation.y = turn; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
		var c := CollisionShape3D.new(); c.shape = shape; c.position = where; c.rotation.y = turn; keep.add_child(c)
	var box := func(size: Vector3) -> BoxShape3D: var s := BoxShape3D.new(); s.size = size; return s
	var wall := func(x0: float, x1: float, y1: float) -> void: var q := QuadMesh.new(); q.size = Vector2(x1 - x0, y1 - PIT); put.call(q, Vector3((x0 + x1) * 0.5, (y1 + PIT) * 0.5, -0.012), PI, box.call(Vector3(x1 - x0, y1 - PIT, 0.5)), Vector3((x0 + x1) * 0.5, (y1 + PIT) * 0.5, 0.252))
	wall.call(-60.0, 130.0, LOW); wall.call(-620.0, -60.0, ROOF); wall.call(130.0, 690.0, ROOF)
	var high := LOW - 0.03 - PIT; var foot := CylinderMesh.new(); foot.top_radius = 5.4; foot.bottom_radius = 5.4; foot.height = high; foot.radial_segments = 40; foot.rings = 1; var round_ := CylinderShape3D.new(); round_.radius = 5.4; round_.height = high; put.call(foot, Vector3(HEAD.x, PIT + high * 0.5, HEAD.z), 0.0, round_, Vector3(HEAD.x, PIT + high * 0.5, HEAD.z))
	var step := BoxMesh.new(); step.size = Vector3(3.3, high, 7.0); var d := Vector3(sin(FACES), 0, cos(FACES)) * 6.4; put.call(step, Vector3(HEAD.x + d.x, PIT + high * 0.5, HEAD.z + d.z), FACES, box.call(step.size), Vector3(HEAD.x + d.x, PIT + high * 0.5, HEAD.z + d.z))
	_bottom = StaticBody3D.new(); add_child(_bottom); var c := CollisionShape3D.new(); c.shape = box.call(Vector3(190.0, 1.0, 95.0)); c.position = Vector3(35.0, LOW - 0.5, -47.5); _bottom.add_child(c); _dry(chain == 3)


## Once it's gone, there's a floor after all.
func _dry(yes: bool) -> void:
	_bottom.get_child(0).set_deferred("disabled", not yes); _ground_.visible = yes; bounds = Rect2(-46.0, -84.0, 163.6, 123.6) if yes else Rect2(-360.0, -420.0, 800.0, 459.6)
var _ground_: MeshInstance3D


func _ball(at: Vector3, r: float) -> void:
	var g := part(func(p: Blocks): p.put("beach_ball", Vector3.ZERO, 0.0, Color.WHITE, Vector2.ZERO, Vector3.ONE * r / 0.30)); g.position = Vector3(at.x, _lv + r * 0.45, at.z); g.set_meta("soft", true); _balls.append([g, at, r, randf() * TAU])


func _open(k: String, now := false) -> void:
	var g: Array = _gates[k]; g[1].process_mode = Node.PROCESS_MODE_DISABLED; for c in g[1].get_children(): c.disabled = true
	if now: g[0].position.y = g[2] + g[3] - 0.25; return
	var w := create_tween(); w.tween_property(g[0], "position:y", g[2] + g[3] - 0.25, 5.0).set_trans(Tween.TRANS_SINE); main.sound.play("gate", -9.0)


## The head. It isn't chasing you. It only turns when you're not looking.
func _statue() -> void:
	_head = Node3D.new(); _head.position = HEAD; _head.rotation.y = -0.70 if chain == 0 else FACES; _head.scale = Vector3.ONE * BIG; add_child(_head)
	if not ResourceLoader.exists("res://places/colossus.glb"): return
	var s: Node3D = load("res://places/colossus.glb").instantiate(); var common := {"grain": Kit.grain(), "stuff": Real.stuff("stuff"), "stuff_relief": Real.stuff("stuff_relief")}
	_marble = Kit.mat("colossus", common.merged({"coat": Kit.pic("colossus_coat"), "bent": Kit.pic("colossus_bent"), "fell": Kit.pic("colossus_light")})); _plain = Kit.mat("colossus", common.merged({"plain": 1.0}))
	var get_ := func(n: String) -> MeshInstance3D: return s.find_child(n, true, false)
	var m: MeshInstance3D = get_.call("head"); var hull: MeshInstance3D = get_.call("hull"); var lids: MeshInstance3D = get_.call("lids"); var eye: MeshInstance3D = get_.call("eye")
	var show := func(mesh: Mesh, mat: Material) -> MeshInstance3D: var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _head.add_child(mi); return mi
	show.call(m.mesh, _marble); _lids = show.call(lids.mesh, _plain)
	for x in [-1, 1]: var e: MeshInstance3D = show.call(eye.mesh, _plain); e.position = Vector3(EYE.x * x, EYE.y, EYE.z); _eyes.append(e)
	var body := StaticBody3D.new(); var c := CollisionShape3D.new(); var f: PackedVector3Array = hull.mesh.get_faces(); for i in f.size(): f[i] *= BIG
	var tri := ConcavePolygonShape3D.new(); tri.backface_collision = true; tri.set_faces(f); c.shape = tri; body.add_child(c); add_child(body); body.position = HEAD; _head.set_meta("body", body); body.rotation.y = _head.rotation.y; s.free()
	_out = Node3D.new(); _head.add_child(_out); _out.scale = Vector3.ONE / BIG; _out.position = Vector3(0, 0.0895, 0.052)
	part(func(p: Blocks): p.put("door_frame", Vector3(0, 0, -0.05)); p.put("yellow_door", Vector3(0, 0, 0)), false, _out)
	_glow_ = glow(Vector3.ZERO, 1.1, Vector3(1.0, 0.76, 0.34), 0.0); _glow_.reparent(_out); _glow_.position = Vector3(0, 1.2, 0.5)
	_look()
	spot(HEAD + Vector3(sin(FACES), 0, cos(FACES)) * 1.0 + Vector3(0, 2.4, 0), 2.6, "yellow", _leave, func(): return chain >= 1 and _lv < -3.0 and _going < 0.0)
	_murk = MeshInstance3D.new()
var _glow_: MeshInstance3D


func _leave() -> void:
	if chain < 3: main.sound.play("locked", -8.0); main.ui.say("drowned_locked"); return
	if finished: return
	main.sound.play("doors", -8.0); finish(); main.home()


func _look() -> void:
	_lids.visible = chain == 0 and _going < 0.0 or chain == 0


func _all_chains() -> void:
	for q in [[1, Vector3(-12.3, 1.30, 11.6), 2.5], [2, Vector3(44.3, 7.15, 21.5), 12.0], [3, TOWER + Vector3(0, 4.25, 0), 6.4]]:
		var at: Vector3 = q[1]; var top: float = q[2]; var g := Node3D.new(); add_child(g); g.position = Vector3(at.x, top, at.z)
		part(func(p: Blocks): p.put("drain_chain", Vector3(0, at.y - top, 0)); var y: float = at.y - top + 1.0; while y < 0.0: p.put("chain_length", Vector3(0, y, 0)); y += 0.5, false, g)
		var me: int = q[0]; _chains.append({"n": g, "swing": 0.0, "pull": 0.0}); if chain >= me: g.position.y -= 0.35
		spot(at, 2.3, "chain", func(): _pull(me), func(): return chain == me - 1 and _going < 0.0)


## A lane's rope, with lamps on it: somebody's laid it from each chain to the next, and then to the way out. It floats, or lies where the water was.
const ROPE := [                         # for each level of the water: runs of points, y: the floor there
	[[Vector3(0.9, -1.15, 26.3), Vector3(-1.6, -1.15, 21.6), Vector3(-6.4, -1.15, 18.4), Vector3(-8.0, -1.15, 18.2)]],
	[[Vector3(-7.6, -1.15, 18.0), Vector3(-2.0, -1.15, 12.4), Vector3(6.2, -1.15, 7.2), Vector3(6.5, -1.15, 1.6), Vector3(6.5, -1.15, 0.45), Vector3(7.0, -40, -1.3), Vector3(9.6, -40, -2.5), Vector3(18.0, -40, -2.8), Vector3(26.0, -40, -2.2), Vector3(27.5, -40, 0.3), Vector3(27.1, -40, 7.0), Vector3(27.2, -40, 13.2)]],
	[[Vector3(45.0, -40, 20.6), Vector3(51.0, -40, 17.2), Vector3(58.0, -40, 14.4), Vector3(63.6, -40, 14.0)], [Vector3(85.6, DEEP_, 10.0), Vector3(88.2, DEEP_, 13.6), Vector3(91.0, DEEP_, 16.4), Vector3(93.5, DEEP_, 16.9)]],
	[[Vector3(93.4, DEEP_, 17.3), Vector3(92.2, DEEP_, 12.6), Vector3(95.2, DEEP_, 10.0), Vector3(97.5, DEEP_, 8.1), Vector3(97.5, LOW, 3.5), Vector3(97.5, LOW, -0.9), Vector3(90.0, LOW, -7.5), Vector3(74.0, LOW, -19.0), Vector3(60.0, LOW, -28.6), Vector3(54.0, LOW, -32.6)]]]
const APART := 0.62                     # from one float to the next
var _rope: Node3D
var _rope_of := -1
func _line_out() -> void:
	if _rope: _rope.queue_free()
	_rope_of = chain; _rope = Node3D.new(); add_child(_rope); var runs := []; var at := [[], [], []]; glows = glows.filter(func(g): return is_instance_valid(g) and not g.has_meta("rope"))
	for run: Array in ROPE[chain]:
		var c := Curve3D.new(); c.bake_interval = 0.15
		for i in run.size():
			var p: Vector3 = run[i]; var way: Vector3 = (run[mini(i + 1, run.size() - 1)] - run[maxi(i - 1, 0)]) * Vector3(1, 0, 1); way = way.normalized() * minf(1.6, 0.25 * way.length()); c.add_point(Vector3(p.x, 0, p.z), -way, way)
		var long := c.get_baked_length(); var pts := PackedVector3Array(); var stop := run.map(func(p): return c.get_closest_offset(Vector3(p.x, 0, p.z))); var k := 0
		for i in int(long / APART) + 1:
			var q := c.sample_baked(i * APART); while k < run.size() - 2 and i * APART > stop[k + 1]: k += 1
			var low := lerpf(run[k].y, run[k + 1].y, clampf((i * APART - stop[k]) / maxf(stop[k + 1] - stop[k], 0.01), 0.0, 1.0)); pts.append(Vector3(q.x + 0.07 * sin(i * 0.9), maxf(low + 0.070, LEVEL[chain] + 0.012), q.z + 0.07 * cos(i * 1.3)))
		for i in pts.size():
			var d := pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]; d.y = 0.0; var turn := Basis(Vector3.UP, atan2(-d.z, d.x)); var lamp_: bool = i % 11 == 4
			at[2 if lamp_ else int(i / 2) % 2].append(Transform3D(turn * Basis(Vector3.RIGHT, 0.0 if lamp_ else i * 1.7), pts[i] - Vector3(0, 0.07 if lamp_ and pts[i].y > LEVEL[chain] + 0.05 else 0.0, 0)))
			if lamp_: var g := glow(pts[i] + Vector3(0, 0.18, 0), 0.34, Vector3(1.0, 0.80, 0.46), 0.62, 0.12); g.reparent(_rope); g.set_meta("rope", true)
		runs.append([pts, 0.0, 0.0])
	var c := Cord.new(Color(0.50, 0.47, 0.38), 0.007); c.lay(runs, 1); _rope.add_child(c)
	for k in 3:
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = Real.shelf_mesh("night", ["lane_float_a", "lane_float_b", "lane_lamp"][k]); m.instance_count = at[k].size(); for i in at[k].size(): m.set_instance_transform(i, at[k][i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.material_override = Kit.mat("model", {"coat": Kit.pic("m_night"), "relief": Kit.pic("m_night_relief"), "grain": Kit.grain(), "above": Vector3(0.34, 0.40, 0.40), "below": Vector3(0.14, 0.18, 0.18), "key": Vector3(0.10, 0.10, 0.09)}); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _rope.add_child(mi)


## Something a long way down opens.
func _pull(i: int) -> void:
	if chain != i - 1 or _going >= 0.0: return
	chain = i; note("chain", i); _going = 0.0; if i == 3: _dry(true)
	_chains[i - 1].swing = 1.0; main.sound.play("chain", -5.0); main.sound.play("drain", -3.0); var w := create_tween(); w.tween_property(_chains[i - 1].n, "position:y", _chains[i - 1].n.position.y - 0.35, 0.5).set_trans(Tween.TRANS_BACK)
	main.ui.say("drowned_%d" % i, 5.0); _open(["tall", "warren", "out"][i - 1])
	if i == 1: for k in [FAR, NEAR]: _dying[k] = 2.5 if k == FAR else 5.5
	if i == 2: _dying[SKY] = 3.0; _dying[HALL] = 6.0
	if i == 3: _dying[ROOMS] = 3.5
	for q in _inks: if q.has("late") and int(q.late) == i: q.go = 6.0


# ---------------------------------------------------------------- on the walls

const EYE_ := Vector4(0.0, 0.0, 0.5, 0.25)
## Paint, `size` across and high, facing `turn`. `cell`: which bit of the picture.
func _ink(at: Vector3, turn: float, size: Vector2, cell: Vector4, values := {}) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = size; if values.has("round_"): q.subdivide_width = 24
	var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = Kit.mat("scrawl", {"ink": Kit.pic("scrawl"), "ink2": Kit.pic("scrawl2"), "part": cell}.merged(values, true)); mi.material_override.render_priority = 1; mi.position = at; mi.rotation = Vector3(0, turn, values.get("tilt", 0.0)); add_child(mi); return mi


func _line(i: int) -> Vector4: return Vector4(0.5 * (i % 2), 0.25 + 0.09375 * (i / 2), 0.5, 0.09375)


## Words. `late`: after which chain they say something else.
func _say(i: int, at: Vector3, turn: float, wide: float, tilt := 0.0, late := 0, bend := 0.0) -> void: var m := _ink(at, turn, Vector2(wide, wide * 0.1875), _line(i), {"tilt": tilt, "round_": bend, "turned": 1.0 if late > 0 and chain >= late else 0.0}); _inks.append({"n": m, "late": late, "v": 1.0 if late > 0 and chain >= late else 0.0, "go": -1.0})


func _eye(at: Vector3, turn: float, wide: float, open: float, tilt := 0.0, bend := 0.0) -> Dictionary: var m := _ink(at, turn, Vector2(wide, wide * 0.5), EYE_, {"eye": 1.0, "round_": bend, "open": open, "tilt": tilt}); var d := {"n": m, "v": open, "to": open}; _shuts.append(d); return d


func _writing() -> void:
	var n := 0.0; var s := PI; var e := PI * 0.5; var w := -PI * 0.5          # (which way each faces: toward +z, -z, +x, -x)
	_say(10, Vector3(-3.98, 1.75, 34.0), e, 2.6, 0.03); _say(3, Vector3(3.98, 1.9, 33.4), w, 2.2, -0.05, 1); _say(0, Vector3(-10.4, 1.7, 25.98), s, 2.4, 0.04, 1); _say(4, Vector3(-3.4, 1.5, 6.02), n, 3.6, -0.02, 1); _eye(Vector3(6.5, 2.02, 6.03), n, 1.7, 1.0 if chain > 0 else 0.0).late = 1
	_say(9, Vector3(19.5, 0.5, -0.02), s, 3.4, 0.03)
	# in the tall one, over doors
	_eye(Vector3(27.97, 1.05, 14.0), w, 2.0, 1.0); _eye(Vector3(35.47, 4.85, 14.9), w, 1.6, 1.0); _eye(Vector3(31.05, 4.85, 19.47), s, 1.6, 0.0); _eye(Vector3(38.55, 8.85, 19.47), s, 1.6, 1.0); _eye(Vector3(43.0 - 0.03, 6.6, 14.0), w, 2.0, 0.0); _eye(Vector3(45.0, 7.6, 8.53), n, 2.0, 0.0); _eye(Vector3(63.97, -2.35, 14.0), w, 2.2, 1.0)
	_say(5, Vector3(28.45, 3.2, 21.5), e, 2.2, 0.06); _say(6, Vector3(37.5, 7.3, 23.07), s, 2.4, -0.04, 2)
	# in the rooms: over every door, on both sides
	for k in DOORS.size():
		var d: Array = DOORS[k]; var a := _room(d[0], d[1]); var c := _room(d[2], d[3]); var m := (a + c) * 0.5 + Vector3(0, -2.76 - DEEP_, 0); var dir := (c - a).normalized(); var turn := atan2(-dir.x, -dir.z); _eye(m - dir * 0.165, turn, 1.15, 1.0 if k < RIGHT else 0.0, sin(k * 2.7) * 0.06); if k < RIGHT: _eye(m + dir * 0.165, turn + PI, 1.15, 0.0, sin(k * 1.7) * 0.06)
		else: _eye(m + dir * 0.165, turn + PI, 1.15, 0.0, sin(k * 1.9) * 0.06)
	_eye(Vector3(WX + 19.83, -2.76, 10.0), w, 1.15, 1.0); _eye(Vector3(WX + 0.32, -2.66, 14.0), e, 1.15, 0.0)
	_say(5, _room(0, 2) + Vector3(-0.2, 1.5, 0) + Vector3(2.03, 0, 0), w, 2.4, 0.03); _say(8, _room(1, 0) + Vector3(0, 1.5, -1.83), n, 2.4, -0.05); _say(2, _room(0, 5) + Vector3(0, 1.4, 1.83), s, 1.8, 0.08, 3); _say(13, _room(2, 1) + Vector3(1.83, 1.4, 0), w, 2.6, 0.0); _say(7, _room(4, 4) + Vector3(1.8, 1.4, 0.0), w, 2.2, 0.04)
	# and all over the round one
	_eye(Vector3(TOWER.x - 7.03, -1.75, TOWER.z), w, 2.5, 1.0, 0.0, 7.03)
	for q in [[0, -0.42, 1.7, 2.6, 0.05, 3], [12, -0.62, -0.3, 2.0, 0.0, 0], [2, 0.42, 0.4, 1.8, -0.06, 3], [14, 0.60, -2.2, 2.4, 0.03, 0], [15, 0.85, 1.6, 2.6, 0.1, 0], [8, -0.92, 2.6, 2.6, -0.04, 0], [13, -0.80, -2.6, 2.2, 0.02, 0], [7, 0.24, 2.6, 2.0, 0.04, 3], [1, 1.12, -1.0, 2.2, -0.05, 3]]:
		var a: float = PI + float(q[1]); _say(q[0], TOWER + Vector3(cos(a) * 7.03, q[2], sin(a) * 7.03), PI * 0.5 - a, q[3], q[4], q[5], 7.03)
	_say(9, Vector3(84.87, 0.6, 16.0), e, 4.4, 0.02); _say(12, Vector3(84.87, -1.6, 22.5), e, 3.4, -0.05); _say(1, Vector3(92.0, -0.4, 33.98), s, 3.8, 0.03, 3); _say(15, Vector3(104.0, 1.2, 33.98), s, 4.0, 0.06); _say(3, Vector3(117.98, -1.2, 12.0), w, 4.0, 0.0, 3); _say(14, Vector3(90.5, 0.5, 0.52), n, 3.6, -0.04); _say(4, Vector3(106.0, -1.0, 0.52), n, 5.0, 0.02, 3)
	for k in 7: var a := PI - 0.5 - k * 0.80; _say([0, 5, 2, 11, 12, 6, 7][k], TOWER + Vector3(cos(a) * (INN - 0.05), TOP + 1.5 + 0.4 * sin(k * 2.0), sin(a) * (INN - 0.05)), -PI * 0.5 - a, 1.8, 0.05 * sin(k * 3.0), 3 if k in [0, 2, 5, 6] else 0, -(INN - 0.05))
	# hands, on the outside of the glass
	for k in 9: var m := _ink(Vector3(14.27, 1.05 + 0.5 * fposmod(k * 0.37, 1.0), 23.0 - k * 1.75 + 0.4 * sin(k * 3.0)), w, Vector2(0.46, 0.46), Vector4(0.5, 0.0, 0.25, 0.25), {"colour": Vector3(0.42, 0.47, 0.46), "tilt": 0.5 * sin(k * 2.3)}); m.visible = chain > 0; _hands.append(m)


# ---------------------------------------------------------------- the light, and the water going

func _should(i: int) -> float: return [[1.0, 1.0, 1.0, 1.0, 1.0, 1.0], [0.0, 0.0, 0.8, 1.0, 1.0, 1.0], [0.0, 0.0, 0.0, 0.45, 1.0, 0.55], [0.0, 0.0, 0.0, 0.3, 0.12, 0.22]][chain][i]
func _left_of() -> float: return [1.0, 0.72, 0.36, 0.035][chain]


## Some of them go out one after another, each with a clunk; the last of each lot tries to come back.
func _lamps(delta: float) -> void:
	for k in _dying.keys():
		var was: float = _dying[k]; _dying[k] -= delta
		if was > 0.0 and _dying[k] <= 0.0: main.sound.play("lamp_out", -4.0, randf_range(0.85, 1.1)); _swell = 0.6; if k == FAR: _reach()
		if _dying[k] < -1.8: _want[k] = _should(k); _dying.erase(k)
	for i in 6:
		var to: float = _want[i]
		if _dying.has(i) and _dying[i] <= 0.0: var u: float = -_dying[i]; to = _should(i) + (_want[i] - _should(i)) * (0.0 if fposmod(u * 7.3, 1.0) < 0.55 or u > 1.3 else 0.8)
		elif i in [ROOMS, SHELF, SKY] and hash(Vector2i(int(_t * 9.0), i)) % 97 < 3: to *= 0.35          # (none of them are well)
		_on[i] = move_toward(_on[i], to, delta * 9.0)
	_alive = move_toward(_alive, _left_of(), delta * (0.06 if _going > 4.0 or _going < 0.0 else 0.0))


## The hands, one after another, along the glass.
func _reach() -> void:
	for i in _hands.size():
		await get_tree().create_timer(0.75 - i * 0.05).timeout
		if not is_inside_tree(): return
		_hands[i].visible = true; main.sound.play("thump", -10.0 + i * 0.6, randf_range(0.9, 1.1))


func _tell_all() -> void:
	Real.tell(look, "on2", Vector4(_on[0] * 1.9, _on[1] * 1.9, _on[2] * 1.5, 0)); Real.tell(look, "on3", Vector4(_on[3] * 1.15, _on[4] * 1.1, _on[5] * 1.4, 0)); Real.tell(look, "pool", [Vector4(_lv, -500, 500, 0.55), Vector4.ZERO, Vector4.ZERO])
	var hall := _alive * 0.9 + 0.05; var c := Vector3(0.86, 0.96, 1.0) * hall
	for m in [_roof, _floor, _waters[2][0].material_override]: m.set_shader_parameter("alive", _alive); m.set_shader_parameter("way", Vector4(97.5, -3.0, HEAD.x + 6.0, HEAD.z + 4.5)); m.set_shader_parameter("way_on", 1.0 if chain == 3 and _alive < 0.2 else 0.0)
	_roof.set_shader_parameter("now", Vector3(0.25, 0.30, 0.315) * (0.10 + hall)); _floor.set_shader_parameter("now", Vector3(0.30, 0.35, 0.36) * (0.08 + hall))
	var light_: Array = [Vector3(0.55, 0.95, 0.85) * (0.12 + 0.95 * maxf(_on[0], _on[1]) + 0.4 * _on[2]), Vector3(0.5, 0.8, 0.8) * (0.06 + 0.5 * _on[0]), c, Vector3(0.62, 0.80, 0.95) * (0.10 + 0.9 * _on[3]), Vector3(1.0, 0.90, 0.72) * (0.06 + 0.9 * _on[4]), Vector3(1.0, 0.92, 0.76) * (0.06 + 1.0 * _on[4])]
	for i in _waters.size():
		var w: MeshInstance3D = _waters[i][0]; w.position.y = _lv; w.visible = _lv > _waters[i][1]; var m: ShaderMaterial = w.material_override; m.set_shader_parameter("now", light_[i]); m.set_shader_parameter("rush", clampf(1.0 - absf(_going - 4.0) / 6.0, 0.0, 1.0) if _going >= 0.0 else _swell * 0.3); m.set_shader_parameter("lamps_c", light_[i] * 0.9)
	var far: ShaderMaterial = _waters[2][0].material_override; far.set_shader_parameter("head", Vector4(_head.position.x, _head.position.y, _head.position.z, _head.rotation.y)); far.set_shader_parameter("head_size", BIG); far.set_shader_parameter("body", lerpf(0.10, 0.985, smoothstep(0.15, 1.6, _lv - LOW))); far.set_shader_parameter("head_lit", 0.10 + 0.8 * _alive); far.set_shader_parameter("off", Vector3(0.13, 0.155, 0.165) * (0.10 + hall))
	for q in [[1, 4.0, 9.0, 6.0, _lv > -1.1], [3, 26.0, 29.0, 9.0, _lv < -0.6], [5, 96.0, 99.0, 6.0, _lv < -5.0]]:
		var m: ShaderMaterial = _waters[q[0]][0].material_override; m.set_shader_parameter("door", Vector4(q[1], q[2], q[3], 1.0 if q[4] else 0.0)); m.set_shader_parameter("door_now", c); for k in ["head", "head_size", "head_lit", "off", "alive", "way", "way_on"]: m.set_shader_parameter(k, far.get_shader_parameter(k))
		m.set_shader_parameter("door_body", far.get_shader_parameter("body"))
	for m in _deep_: m.set_shader_parameter("now", Vector3(0.20, 0.245, 0.255) * (0.08 + hall)); m.set_shader_parameter("top", _lv)
	if _marble:
		for m in [_marble, _plain]: m.set_shader_parameter("now", Vector3(0.90, 1.0, 1.06) * (0.05 + hall)); m.set_shader_parameter("dim", Vector3(0.13, 0.155, 0.165) * (0.20 + hall)); m.set_shader_parameter("water", _lv); m.set_shader_parameter("wet", LEVEL[maxi(chain - 1, 0)] if chain > 0 else 0.1); m.set_shader_parameter("mouth", _out.global_position + _out.global_basis.y.normalized() * 1.2 + _out.global_basis.z.normalized() * 0.6); m.set_shader_parameter("inside", _lit_)
		_glow_.material_override.set_shader_parameter("strength", _lit_ * 0.5)
	# (under the panels there's a mist, and it's them you see in it)
	var cam: Vector3 = main.walker.position; var under_ := smoothstep(8.5, 1.0, cam.z) * (1.0 - smoothstep(0.0, 6.0, cam.y - 6.0)); var air_ := (haze * Vector4(0.30 + 0.9 * hall, 0.30 + 0.9 * hall, 0.30 + 0.9 * hall, 1.0)).lerp(Vector4(0.36, 0.425, 0.44, 0.0) * (0.12 + 0.95 * hall) + Vector4(0, 0, 0, 0.021), under_); var eye: float = main.lens.cam.global_position.y
	if main.walker.in_water and eye < _lv - 0.03: var d := exp(-(_lv - eye) * 0.10) * (0.35 + 0.65 * hall); air_ = Vector4(0.014 * d, 0.045 * d, 0.052 * d, 0.085)          # (in it: a few metres, and then nothing)
	RenderingServer.global_shader_parameter_set("haze", air_); RenderingServer.set_default_clear_color(Color(air_.x, air_.y, air_.z)); _behind.global_position = main.lens.cam.global_position; _behind.visible = true
var _lit_ := 0.0


func tick(delta: float) -> void:
	_t += delta; _swell = maxf(0.0, _swell - delta * 0.25); var w: Walker = main.walker; var p := w.position
	if _going >= 0.0:
		_going += delta; var from: float = LEVEL[chain - 1]; var k := smoothstep(0.0, 1.0, clampf((_going - 1.5) / 9.5, 0.0, 1.0)); _lv = lerpf(from, LEVEL[chain], k); _swell = 1.0 - absf(k * 2.0 - 1.0)
		if _going > 11.2: _going = -1.0; _lv = LEVEL[chain]; if chain == 3: main.sound.play("groan", -5.0, 0.8)
	if _going >= 0.0: _rope.visible = false
	elif _rope_of != chain: _line_out(); main.ui.say("drowned_rope_", 1.0)
	if _rope.visible: _rope.position.y = sin(_t * 1.1) * 0.014 * float(chain < 3)
	_it(delta); _lamps(delta); _watch(delta); _lit_ = move_toward(_lit_, 1.0 if chain == 3 and _alive < 0.3 else 0.0, delta * 0.4); _tell_all()
	for c in _chains: c.swing = maxf(0.0, c.swing - delta * 0.22); c.n.rotation = Vector3(sin(_t * 1.9) * 0.10, 0, sin(_t * 1.5) * 0.12) * (c.swing + 0.08)
	for q in _balls:
		var g: Node3D = q[0]; var at: Vector3 = q[1]; var low := -1.15 if at.x < 20 else DEEP_; g.position = Vector3(at.x + sin(_t * 0.13 + q[3]) * 0.7, maxf(_lv + q[2] * 0.42 + sin(_t * 0.9 + q[3]) * 0.02, low + q[2]), at.z + cos(_t * 0.11 + q[3]) * 0.7) if _lv > low + 0.2 else Vector3(g.position.x, maxf(low + q[2], g.position.y - delta * 2.0), g.position.z); g.rotation = Vector3(sin(_t * 0.17 + q[3]), _t * 0.05, cos(_t * 0.21 + q[3])) if _lv > low + 0.2 else g.rotation
	for q in _inks: if q.go > 0.0: q.go -= delta; if q.go <= 0.0: q.v = 1.0; q.n.material_override.set_shader_parameter("turned", 1.0)
	for q in _shuts:
		if q.has("late") and chain >= q.late: q.to = 1.0
		if q.v != q.to: q.v = move_toward(q.v, q.to, delta * 1.6); q.n.material_override.set_shader_parameter("open", q.v)
	# something, now and then, a long way off or underneath
	_groan -= delta
	if _groan <= 0.0: _groan = randf_range(26.0, 48.0); main.sound.play(["groan", "drip_far", "thump", "groan"][randi() % 4], randf_range(-17.0, -11.0), randf_range(0.7, 1.05)); _swell = maxf(_swell, 0.7)
	# in the rooms your lamp goes out, once; and when it comes back something's looking at you that wasn't
	if not _said.has("lamp") and chain == 2 and p.x > WX + 8.6 and p.x < WX + 16.0: _said["lamp"] = true; _dark_for = 0.0; main.sound.play("click", -4.0); main.sound.play("lamp_out", -8.0)
	if _dark_for >= 0.0:
		_dark_for += delta; lamp = 0.0 if _dark_for < 2.6 else (1.0 if fposmod(_dark_for * 6.0, 1.0) > 0.4 or _dark_for > 3.6 else 0.15); _want[ROOMS] = 0.0 if _dark_for < 3.2 else 1.0
		if _dark_for > 2.4 and not _said.has("all"): _said["all"] = true; for q in _shuts: if q.n.position.x > WX and q.n.position.x < WX + 20.0: q["was"] = q.to; q.to = 1.0
		if _dark_for > 3.8 and not _said.has("lamp_"): _said["lamp_"] = true; main.ui.say("drowned_lamp", 0.4)
		if _dark_for > 9.0: _dark_for = -1.0; lamp = 1.0; for q in _shuts: if q.has("was"): q.to = q.was
	for q in [["hall", p.z < -1.0 and chain == 1, "drowned_hall"], ["tall", p.x > 24.5 and p.z > 1.0 and p.x < 40.0 and chain == 1, "drowned_tall"], ["saw", chain == 1 and p.y > 1.5 and p.x > 32.2 and p.x < 35.4, "drowned_saw"], ["rooms", p.x > WX + 0.5 and chain == 2, "drowned_rooms"], ["round", p.x > 85.2 and chain == 2, "drowned_round"], ["last", chain == 3 and p.z < -2.0, "drowned_last"]]: if q[1] and not _said.has(q[0]): _said[q[0]] = true; main.ui.say(q[2], 0.4)


## The head turns to where you are, but only while you've got your back to it. After the first chain its eyes are open; after the second they follow you.
func _watch(delta: float) -> void:
	if _eyes.is_empty(): return
	var cam: Camera3D = main.walker.cam; var e := cam.global_position; var to := e - HEAD; var seen := false
	for q in [Vector3(0, 6.0, 0), Vector3(-5, 7, 0), Vector3(5, 7, 0), Vector3(0, 10, 0), Vector3(0, 1.5, 0)]: if cam.is_position_in_frustum(HEAD + q): seen = true
	if e.z > 1.0 and not (e.x > 24.0 and e.x < 64.0 and e.y > 1.0): seen = false
	if chain < 3 and not seen and to.length() > 9.0 and chain > 0: _head.rotation.y = lerp_angle(_head.rotation.y, atan2(to.x, to.z), 1.0 - exp(-delta * 1.5))
	elif chain == 3: _head.rotation.y = lerp_angle(_head.rotation.y, FACES, 1.0 - exp(-delta * 1.2)) if not seen or _going > 0.0 else _head.rotation.y; if absf(angle_difference(_head.rotation.y, FACES)) < 0.004 or not seen and _going < 0.0: _head.rotation.y = FACES
	var body: StaticBody3D = _head.get_meta("body"); if absf(angle_difference(body.rotation.y, _head.rotation.y)) > 0.002: body.rotation.y = _head.rotation.y
	_lids.visible = chain == 0 or chain == 1 and _going >= 0.0 and _going < 9.0
	for i in 2:
		var o: Vector3 = _head.to_global(_eyes[i].position); var v: Vector3 = (_head.global_basis.inverse() * (e - o)).normalized() if chain > 1 else Vector3(0.0, 0.0, -1.0); var side := clampf(atan2(v.x, v.z), -0.55, 0.55); var high := clampf(asin(clampf(v.y, -1.0, 1.0)), -0.35, 0.30)
		var want := Basis(Vector3.UP, side) * Basis(Vector3.RIGHT, -high) if chain > 1 else Basis(Vector3.UP, PI); var a: Quaternion = _eyes[i].quaternion; _eyes[i].quaternion = a.slerp(want.get_rotation_quaternion(), 1.0 - exp(-delta * 7.0)) if chain > 1 else want.get_rotation_quaternion()


# ---------------------------------------------------------------- what lives in it

## Seen once, a long way out, when the water's first gone down. It goes round and round the tower while there's water there; and when that's gone, it's out in
## the hall, between you and the way out. (scripts/crawler.gd)
var crawler: Crawler
var _where_ := 0                         # 1: out on the water, 2: round the tower, 3: in the hall
func _lives() -> void:
	if not ResourceLoader.exists("res://places/crawler.glb"): return
	crawler = Crawler.new(); crawler.place = self; add_child(crawler)


func _it(delta: float) -> void:
	if crawler == null: return
	var p: Vector3 = main.walker.position; var hall := _alive * 0.9 + 0.05; var c: Vector3 = Vector3(0.80, 0.95, 1.0) * (0.014 + 0.11 * hall) if _where_ != 2 else Vector3(1.0, 0.90, 0.72) * (0.016 + 0.13 * _on[HALL])
	crawler.mat.set_shader_parameter("above", c); crawler.mat.set_shader_parameter("below", c * 0.45); crawler.mat.set_shader_parameter("behind", c * 0.8)
	if chain == 1 and _going < 0.0 and p.z < -1.2 and p.x < 22.0 and not _said.has("out_there"):
		_said["out_there"] = true; _where_ = 1; crawler.watch(Vector3(p.x + 31.0, _lv - 2.16, p.z - 15.0)); main.sound.play("crawler_breath", -17.0, 0.7)
	if _where_ == 1 and crawler.state == Crawler.WATCH:
		var cam: Camera3D = main.walker.cam; if cam.is_position_in_frustum(crawler.eye): _looked_ += delta
		if (_looked_ > 5.0 or p.distance_to(crawler.position) < 23.0 or chain != 1) and crawler._sink <= 0.0: crawler.sink(); main.ui.say("crawler_out", 1.6)
	if chain == 2 and _going < 0.0 and p.x > 62.0 and _where_ != 2:          # (from when you're in the small rooms: it was there before you were, and where it's got to is anyone's guess)
		_where_ = 2; crawler.ground = DEEP_; crawler.rect = Rect2(87.8, 3.4, 27.4, 27.6); crawler.posts = [Vector3(TOWER.x, TOWER.z, 9.1), Vector3(110.5, 27.0, 4.2), Vector3(89.2, 29.4, 5.4)]; crawler.round_ = false; crawler.walk = 1.25; crawler.chase = 2.75; crawler.route = []
		for a in [-5, -30, -55, -80, -105, -130, -155, -180]:          # (to and fro over the way from the rooms to the tower)
			crawler.route.append(Vector2(TOWER.x, TOWER.z) + Vector2.from_angle(deg_to_rad(a)) * 11.0)
		crawler.begin(3 if p.x < 88.0 else crawler.farthest(p), 1)
	if _where_ == 2 and p.x > 84.4 and not _said.has("crawler_here"): _said["crawler_here"] = true; main.ui.say("crawler_here", 1.2)
	if chain == 3 and _where_ == 2 and _going > 1.0: _where_ = 0; crawler.gone()          # (it goes out with the water)
	if chain == 3 and _going < 0.0 and _where_ != 3:
		_where_ = 3; crawler.ground = LOW; crawler.rect = Rect2(20.0, -72.0, 88.0, 68.4); crawler.posts = [Vector3(HEAD.x + 2.2, HEAD.z + 1.7, 6.9)]; crawler.round_ = true; crawler.walk = 1.45; crawler.chase = 3.1
		crawler.route = [Vector2(90, -7), Vector2(78, -12), Vector2(66, -19), Vector2(57.5, -27), Vector2(64, -33), Vector2(76, -27), Vector2(89, -19)]          # (out along the way to the head, and back beside it)
		crawler.begin(crawler.farthest(p))
	if _where_ == 3 and not _said.has("crawler_hall") and p.z < -1.0: _said["crawler_hall"] = true; main.ui.say("crawler_hall", 1.0)
	if finished and _where_ > 0: _where_ = 0; crawler.gone()
	if _where_ == 2 and crawler.hunting() and not _said.has("crawler_door") and p.distance_to(TOWER) < 6.5 and p.y > DEEP_ + 0.5: _said["crawler_door"] = true; main.ui.say("crawler_door", 0.5)
var _looked_ := 0.0


## It's seen you; or it's lost you.
func it_did(s: int) -> void:
	if s == Crawler.SAW and not _said.has("crawler_saw"): _said["crawler_saw"] = true; main.ui.say("crawler_saw")
func lost_you() -> void: if not _said.has("crawler_lost"): _said["crawler_lost"] = true; main.ui.say("crawler_lost")


# ---------------------------------------------------------------- in the water

## Deep enough and you're swimming; anywhere there's a floor near the top of the water, you can get out.
func wade(p: Vector3) -> float: return _lv - p.y if _going < 0.0 else 0.0


## Where it can't get at you, though it may well see you: the small rooms, and their doorway; and inside the tower.
func safe_from_it(p: Vector3) -> bool: return _where_ == 2 and (p.x < 85.4 or Vector2(p.x - TOWER.x, p.z - TOWER.z).length() < 6.9)


func carry(w: Walker, delta: float) -> bool:
	var p := w.position; var depth := _lv - p.y; var space := get_world_3d().direct_space_state
	if not w.in_water:
		w.drag = lerpf(1.0, 0.66, clampf(depth / 1.1, 0.0, 1.0)); under = "tile" if depth < 0.05 else "water"
		if depth < 1.25: return false
		w.in_water = true; w.sink = clampf(w.velocity.y, -7.0, 0.0); _swell = 0.8; main.sound.play("splash", -9.0 if w.sink > -2.0 else -3.0)
	w.surface = _lv; w.drag = 1.45; w.velocity.y = 0.0; var dt := minf(delta, 0.05); var to := _lv - 1.36 + sin(_t * 1.2) * 0.022
	if p.y < to - 0.22: w.sink = lerpf(w.sink, 0.8, 1.0 - exp(-dt * 1.3))
	else: w.sink += ((to - p.y) * 9.0 - w.sink * 3.2) * dt
	var up := w.sink * delta; if absf(up) > 0.0001: w.move_and_collide(Vector3(0, up, 0))
	var go := Vector3(w.velocity.x, 0, w.velocity.z) * delta; var pushed := go.length()
	var home := Vector3(HEAD.x - p.x, 0, -20.0 - p.z); var far := home.length()          # (it goes on and on; it's never as far back as it was out)
	if far > 60.0 and go.dot(home) > 0.0: go *= 1.0 + minf((far - 60.0) * 0.02, 1.8)
	if w.position.z < -400.0 and go.z < 0.0: go.z *= 0.1
	if (w.position.x < -340.0 and go.x < 0.0) or (w.position.x > 420.0 and go.x > 0.0): go.x *= 0.1
	if p.y < -52.0: w.sink = maxf(w.sink, 0.3)
	var stopped := false
	for k in 3:
		if go.length() < 0.0005: break
		var bump := w.move_and_collide(go); if bump == null: break
		var n := bump.get_normal(); go = bump.get_remainder().slide(Vector3(n.x, 0, n.z).normalized() if Vector2(n.x, n.z).length() > 0.05 else n); go.y = 0.0; stopped = true
	p = w.position
	if p.y > to - 0.4:
		var ways := [Vector3.ZERO]; if stopped and pushed > 0.004: var d := Vector3(w.velocity.x, 0, w.velocity.z).normalized(); ways.append(Basis(Vector3.UP, w.yaw) * Vector3(0, 0, -0.62) if d.length() < 0.5 else d * 0.62)
		for o: Vector3 in ways:
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x + o.x, _lv + 1.0, p.z + o.z), Vector3(p.x + o.x, _lv - 1.20, p.z + o.z)); q.exclude = [w.get_rid()]; var hit := space.intersect_ray(q)
			if hit.is_empty() or hit.normal.y < 0.7 or (o == Vector3.ZERO and hit.position.y > _lv - 0.02): continue
			var stand := Transform3D(Basis.IDENTITY, hit.position + Vector3(0, 0.05, 0)); if w.test_move(stand, Vector3(0, 0.01, 0)): continue
			w.cam.position.y -= stand.origin.y - p.y; w.cam.position.x -= o.x; w.cam.position.z -= o.z; w.position = stand.origin; w.in_water = false; w.sink = 0.0; w.velocity = Vector3.ZERO; if o != Vector3.ZERO: main.sound.play("drip", -10.0)
			return true
	return true


func allowed(p: Vector3) -> bool: return p.y > _lv - 0.05
func breathed(n: int) -> void: if n == 2: main.ui.say("drowned_sit")


func goal() -> Array: return ["g_drowned", chain, 3] if chain < 3 else ["g_drowned_out"]


func next() -> Array:
	if _going >= 0.0 or finished: return []
	var p: Vector3 = main.walker.position
	match chain:
		0: return ["n_chain", Vector3(-12.3, 1.3, 11.6)]
		1:
			if p.z < 1.0 or p.x < 20.0: return ["n_drowned_in", Vector3(27.5, _lv, -0.4)]
			if p.y < -1.0: return ["n_drowned_up", Vector3(27.6, -0.8, 14.0)]
			return ["n_drowned_over", Vector3(33.7, 2.6, 14.98) if p.y < 1.9 or p.x < 35.5 and p.y < 4.0 else Vector3(44.3, 7.1, 21.5)]
		2:
			if p.x < WX - 0.4: return ["n_drowned_down", Vector3(63.8, -4.0, 14.0)]
			if p.x < WX + 20.0: return ["n_drowned_eyes", null]
			return ["n_drowned_tower", Vector3(93.6, -4.0, 17.0) if p.distance_to(TOWER) > 7.0 and p.y < -3.0 else TOWER + Vector3(0, 4.3, 0)]
	if p.x > 84.0 and p.z > 0.0: return ["n_drowned_out", Vector3(97.5, -5.0, 6.0)]
	return ["n_drowned_head", HEAD + Vector3(sin(FACES), 0, cos(FACES)) * 7.0 + Vector3(0, 0.5, 0)]
