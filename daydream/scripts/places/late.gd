extends "res://scripts/places/metro.gd"
## 17, 0:38. The station again, a minute late, and no end to it: the tunnel goes on into a hall as big as a cathedral, with the same tiles. Trains go
## through and don't stop. Send one the wrong way and it opens the way on; shake the hall with another and a carriage falls where stairs were.
## Behind the big clock there's a wheel. A minute back, the one you missed hasn't left yet. One seat's empty.

const BED := -1.15
const X0 := -46.0                       # the platform you're put down on
const X1 := 22.0
const T1 := 64.0                        # where the tunnel comes out
const X2 := 140.0                       # the hall's far wall
const Z0 := -44.0
const Z1 := 30.0
const LOW := -12.0                      # its floor
const HIGH := 16.0
const NORTH := -10.6                    # the line that's still whole
const GAL := -4.0                       # the gallery along the far wall, and the room behind the clock
const FACE := Vector3(X2, 5.0, -2.0)    # the clock: the middle of it
const R := 5.5
const CAB := Vector3(90.0, -6.4, 20.0)  # the signal box, its floor
const FOOT := Vector3(118.8, LOW, 4.0)  # what the carriage on end stands on
const DOWN := 0.5341                    # how far it still leans once it's come down
const END := Vector3(184.0, LOW, -1.55) # where the last train is
const AT := [Vector3(-22.0, 0, 1.7), Vector3(89.4, CAB.y, 18.9), Vector3(143.6, GAL, -2.0)]          # the lever, the other lever, the wheel
const CREAM_ := Color(0.80, 0.78, 0.73)
const CON := Color(0.50, 0.49, 0.48)
const STONE := Color(0.60, 0.58, 0.55)
const GREEN_ := Color(0.50, 0.62, 0.56)
const DYES := [Vector3(0.80, 0.92, 1.0), Vector3(1.0, 0.36, 0.20), Vector3(1.0, 0.93, 0.80), Vector3(1.0, 0.90, 0.66), Vector3(1.0, 0.82, 0.58), Vector3(0.80, 1.0, 0.86)]          # the wreck's lamps, the signals', the trains', the clock's, the last platform's, the one tube
const PARTS := ["plat", "tun", "clock", "end"]          # (what's none of these is the hall)
var stage := 0                          # how many of the three are done
var _after := -1.0
var _t := 0.0
var _said := {}
var _nodes: Array = []
var _seen := {}
var _levers: Array = []
var _whole: Node3D                      # the bricked-up end of the platform, and what's there once it isn't
var _bricks: MultiMeshInstance3D
var _fly: Array = []
var _flown := -1.0
var _stop: StaticBody3D
var _tower: Node3D
var _lean := 0.0
var _wheel: Node3D
var _big: Array = []                    # the big clock's hands
var _gears: Array = []
var _door: Node3D
var _door_bar: StaticBody3D
var _run := -1.0                        # how long the train that's going through has been
var _line := 0                          # 0: along the platform; 1: the whole line
var _wait := 18.0
var _them: Dummies
var _on := [0.0, 0.7, 0.0, 0.0, 0.0, 1.0]
var _halos: Array = []
var _voices := {}
var _sat := -1.0
var _garden: Node3D                     # what's grown on the last one
var _board: Label3D
var _coat: ShaderMaterial               # the train's own, so it can go dark
var _back := 0.0                        # how far the clock's been turned back, 0..1


func made_as() -> String: return "late"


func _dressed() -> void:
	tune = "late"; air = "late"; under = "tile"; bed = 3; lowest = -17.0; lamp = 1.0; stage = clampi(int(noted("rung", 0)), 0, 3)
	film = {"key": 0.34, "bloom": 0.62, "vignette": 0.50, "film": 0.35, "sat": 0.96, "low": Vector3(0.93, 0.99, 1.0), "high": Vector3(1.0, 1.0, 0.96), "exposure": 1.60}
	haze = Vector4(0.044, 0.056, 0.066, 0.011); vapour = {"body": Vector4(0.014, 0.4, 2.2, 0.9), "floor": 0.0035, "own": Vector3(0.003, 0.004, 0.0045), "drift": Vector3(0.18, 0.02, 0.05)}; motes = {"box": 8.0, "amount": 0.9, "colour": Vector3(0.82, 0.86, 0.86)}
	sky({"top": Vector3(0.030, 0.038, 0.056), "middle": Vector3(0.056, 0.070, 0.092), "low": Vector3(haze.x, haze.y, haze.z), "sun": Vector3(0.2, 0.9, 0.2), "glow": 0.0, "wisp": Kit.grain(), "wisps": 0.10, "disc": 0.0, "hills": 0.0, "storm": 1.0})
	around = [Vector3(104.0, -9.0, 8.0), Vector3(T1, LOW, Z0), Vector3(X2, HIGH, Z1)]
	light({"dyed": 1.0, "dyes": PackedVector3Array(DYES), "lots_on": 1.0, "lots": [Vector4(69.0, -4.0, 101.5, 5.0), Vector4(86.0, 17.0, 94.0, 23.0), Vector4(-900, 0, -899, 1), Vector4(138.0, -9.0, 143.0, 5.0), Vector4(146.0, -5.0, 212.0, 9.0), Vector4(X0, -9.0, X1, 8.0)], "trains": 1.0, "age": 0.85, "lost": 0.20, "whole": Vector4(147.8, -9.0, 230.0, 12.0), "vary": 0.7, "to_key": Vector3(0.1, 1.0, 0.2), "key": Vector3(0.04, 0.05, 0.06), "above": Vector3(0.12, 0.14, 0.155), "below": Vector3(0.055, 0.065, 0.07)}); garden.light = Color(0.86, 0.88, 0.84)


func build() -> void:
	half = 34.0; _dressed(); litter = {"stones": Vector3(0.90, 0.95, 0.5), "chips": 0.55, "chip": Vector3(0.80, 0.80, 0.74), "flats": Vector3(0.50, 0.45, 0.1), "papers": 0.72, "twigs": Vector3(0.04, 0.05, 0.05), "leaf_a": Vector3(0.30, 0.24, 0.16), "leaf_b": Vector3(0.46, 0.36, 0.22)}; bounds = Rect2(X0, Z0, 256.0, 75.0)
	start = [Vector3(-12.0, 0.03, 3.4), Vector3(15.0, 0.03, 4.4), CAB + Vector3(1.2, 0.05, 0.6), AT[2] + Vector3(1.4, 0.05, 1.6)][stage]; start_yaw = [PI * 0.5, -PI * 0.5, -PI * 0.5, -PI * 0.75][stage]
	_platform(); _tunnel(); _hall(); _viaduct(); _wreck(); _floor(); _cabin(); _pile(); _gallery(); _room(); _stairway(); _last(); _nodes = b.done(self, look)
	_moving(); _trains(); _marks(); _sounds(); words(); _settle()
	main.ui.say(["late_0", "late_back", "late_back", "late_back"][stage], 4.0); if stage == 0: main.ui.say("late_1", 7.0)


# ---------------------------------------------------------------- the platform

func _up(i: int, j: int) -> bool: return _hash(i * 3.7, j * 5.3) > 0.30          # is this bit of the ceiling still there?

func _platform() -> void:
	b.span(Vector3(X0, BED, 0.0), Vector3(19.0, 0.0, EDGE), Color(0.78, 0.77, 0.74), Blocks.SLAB, true, "YzZ"); var n := int((X1 - X0 - 3.0) / 1.2)
	for j in 6:
		var za := EDGE + j * 1.2; var from := 0
		for i in n + 1:
			var hole := i < n and _hash(i * 1.3, j * 2.9 + 4.0) < 0.07
			if hole or i == n:
				if i > from: flat(X0 + from * 1.2, minf(X0 + i * 1.2, 19.0), za, za + 1.2, 0.0, FLOOR.darkened(0.12), Blocks.SLAB)
				from = i + 1
			if hole: var x := X0 + i * 1.2; flat(x, x + 1.2, za, za + 1.2, -0.05, EARTH.darkened(0.3), Blocks.CONCRETE)
	b.bar(Vector3(X0, -0.6, 0.0), Vector3(19.0, 0.0, 8.0)); b.span(Vector3(X0, 0.0, 0.52), Vector3(19.0, 0.012, 0.82), YELLOW.darkened(0.1), Blocks.BUMPS, false, "YzZ"); b.bar(Vector3(X0, 0.0, 0.12), Vector3(19.0, 4.2, 0.22))
	# the wall at the back, and where the stairs went up
	for q in [[X0, STAIR - 2.0], [STAIR + 2.0, X1]]:
		b.span(Vector3(q[0], 0, WIDE), Vector3(q[1], TOP, WIDE + 0.3), CREAM_, Blocks.TILE); b.span(Vector3(q[0], 1.45, WIDE - 0.012), Vector3(q[1], 1.72, WIDE), YELLOW.darkened(0.12), Blocks.TILE, false, "yYz"); b.span(Vector3(q[0], 0, WIDE - 0.02), Vector3(q[1], 0.16, WIDE), Color(0.42, 0.41, 0.40), Blocks.PLAIN, false, "Yz")
	b.span(Vector3(STAIR - 2.0, 3.5, WIDE), Vector3(STAIR + 2.0, TOP, WIDE + 0.3), CREAM_, Blocks.TILE, false); b.stairs(Vector3(STAIR, 0, WIDE + 0.25), Vector3(STAIR, 3.4, WIDE + 6.0), 4.0, Color(0.68, 0.66, 0.64), Blocks.SLAB)
	for e in [-1, 1]: b.span(Vector3(STAIR + e * 2.0, 0, WIDE + 0.3), Vector3(STAIR + e * 2.3, 5.6, WIDE + 6.2), CREAM_, Blocks.TILE)
	b.quad(Vector3(STAIR + 2.0, 3.5, WIDE + 0.3), Vector3(STAIR - 2.0, 3.5, WIDE + 0.3), Vector3(STAIR - 2.0, 5.0, WIDE + 3.0), Vector3(STAIR + 2.0, 5.0, WIDE + 3.0), CON, Blocks.CONCRETE); b.span(Vector3(STAIR - 2.0, 1.4, WIDE + 3.0), Vector3(STAIR + 2.0, 5.6, WIDE + 3.3), CON.darkened(0.3), Blocks.CONCRETE)          # (it's come down on them)
	b.span(Vector3(X0 - 0.3, BED, -8.3), Vector3(X0, TOP, -4.0), CREAM_, Blocks.TILE); b.span(Vector3(X0 - 0.3, 0, 0.0), Vector3(X0, TOP, WIDE), CREAM_, Blocks.TILE); b.span(Vector3(X0 - 0.3, 3.5, -4.0), Vector3(X0, TOP, 0.0), CREAM_, Blocks.TILE)
	# the tracks, and the other side: it's gone
	b.span(Vector3(X0 - 60.0, BED - 0.2, -8.0), Vector3(T1, BED, 0.0), Color(0.42, 0.40, 0.39), Blocks.ROAD, true, "Y")
	for t in [-1.55, -6.45]:
		for s in [-0.72, 0.72]: b.span(Vector3(X0 - (60.0 if t > -4.0 else 0.0), BED + 0.13, t + s - 0.035), Vector3(T1 + (6.0 if t > -4.0 else -6.0), BED + 0.27, t + s + 0.035), Color(0.46, 0.44, 0.44), Blocks.METAL, false, "YzZ")
		for i in 122: var x := X0 + 0.45 + i * 0.9; if x < (T1 + 5.0 if t > -4.0 else T1 - 6.0): b.box(Vector3(x, BED + 0.06, t), Vector3(0.24, 0.12, 2.3), Color(0.36, 0.30, 0.26), Blocks.BOARD, 0.0, false, "YxXzZ")
	b.span(Vector3(X0, BED, -8.4), Vector3(X1, TOP, -8.0), CON.darkened(0.25), Blocks.CONCRETE)
	# the ceiling: slabs, some of them on the floor
	b.span(Vector3(X0, TOP + 1.3, -8.4), Vector3(X1, TOP + 1.4, WIDE + 0.3), Color(0.16, 0.15, 0.15), Blocks.CONCRETE, false, "y"); b.span(Vector3(X0, TOP, WIDE), Vector3(X1, TOP + 1.4, WIDE + 0.3), CON, Blocks.CONCRETE, false, "z"); b.span(Vector3(X0, TOP, -8.4), Vector3(X1, TOP + 1.4, -8.1), CON, Blocks.CONCRETE, false, "Z")
	for i in 22:
		for j in 5: if _up(i, j): b.span(Vector3(X0 + i * 3.09, TOP, -8.0 + j * 3.15), Vector3(X0 + (i + 1) * 3.09, TOP + 0.2, -8.0 + (j + 1) * 3.15), CON.lightened(0.12), Blocks.CONCRETE, false)
	for i in 16: var x := X0 + 0.3 + i * 4.5; b.span(Vector3(x - 0.16, TOP - 0.34, -8.0), Vector3(x + 0.16, TOP, WIDE), CON, Blocks.CONCRETE, false, "yxX")
	for x in [-37.0, -28.2, -13.3, -2.7, 8.0]: _pillar(Vector3(x, 0, 4.9), 0.56, TOP)
	# the end of it: some steps down to the rails, and a wall somebody built across the tunnel
	b.span(Vector3(19.0, BED, 3.2), Vector3(X1, 0.0, WIDE), CON, Blocks.CONCRETE); b.span(Vector3(19.0, 0, 3.2), Vector3(X1, TOP, 3.4), CREAM_, Blocks.TILE); b.stairs(Vector3(21.4, BED, 1.7), Vector3(19.0, 0, 1.7), 2.6, Color(0.62, 0.60, 0.58), Blocks.SLAB); b.span(Vector3(19.0, BED, 0.0), Vector3(21.4, BED + 0.02, 0.4), CON, Blocks.CONCRETE, false, "Y"); b.span(Vector3(21.4, BED - 0.2, 0.0), Vector3(X1, BED, 3.2), CON, Blocks.CONCRETE, true, "Y"); b.span(Vector3(19.0, BED - 0.2, 0.0), Vector3(21.4, BED, 0.4), CON, Blocks.CONCRETE, true, "Y")
	b.span(Vector3(X1, BED, 0.0), Vector3(X1 + 0.5, TOP, WIDE), CREAM_, Blocks.TILE); b.span(Vector3(X1, 3.5, -8.0), Vector3(X1 + 0.5, TOP, 0.0), CREAM_, Blocks.TILE, false); b.span(Vector3(X1, BED, -8.0), Vector3(X1 + 0.5, 3.5, -3.9), CON.lightened(0.1), Blocks.BRICK)
	b.span(Vector3(X0, BED, -4.3), Vector3(X1, BED + 0.9, -4.0), CON, Blocks.CONCRETE); b.bar(Vector3(X0, BED, -4.3), Vector3(X1, 4.0, -4.0))
	b.put("points_frame", AT[0] + Vector3(0, 0, 0)); b.bar(AT[0] - Vector3(0.31, 0, 0.46), AT[0] + Vector3(0.31, 0.32, 0.46)); b.put("two_lamps", Vector3(16.6, 0, 0.75), -PI * 0.5); b.bar(Vector3(16.54, 0, 0.69), Vector3(16.66, 2.7, 0.81))
	for x in [-41.0, -33.0, -19.0, -5.0, 2.0, 12.5]: b.put("bench", Vector3(x, 0, WIDE - 0.55), PI, Color(0.75, 0.75, 0.75)); b.bar(Vector3(x - 1.05, 0, WIDE - 0.81), Vector3(x + 1.05, 0.90, WIDE)); seat(Vector3(x + 0.45, 1.14, WIDE - 0.57), 0.0, Vector3(x + 0.45, 0.02, WIDE - 1.3), 1.5, -0.02)


func _pillar(p: Vector3, w: float, high: float) -> void:
	b.box(p + Vector3(0, high * 0.5, 0), Vector3(w, high, w), GREEN_, Blocks.TILE); b.box(p + Vector3(0, w * 0.16, 0), Vector3(w * 1.14, w * 0.32, w * 1.14), Color(0.40, 0.42, 0.41), Blocks.PLAIN, 0.0, false); b.box(p + Vector3(0, high - w * 0.27, 0), Vector3(w * 1.25, w * 0.54, w * 1.25), CON.lightened(0.1), Blocks.CONCRETE, 0.0, false)


# ---------------------------------------------------------------- the tunnel

func _tunnel() -> void:
	var dim := Color(0.40, 0.38, 0.37); var x0 := X1 + 0.5
	b.span(Vector3(x0, BED, 0.0), Vector3(T1, 3.7, 0.3), dim, Blocks.BRICK); b.span(Vector3(x0, 3.5, -12.7), Vector3(T1, 3.7, 0.0), CON.darkened(0.2), Blocks.CONCRETE, false, "y"); b.span(Vector3(x0, 2.9, -8.2), Vector3(T1, 3.5, -7.8), CON, Blocks.CONCRETE, false)
	b.span(Vector3(X1 - 60.0, BED - 0.2, -12.6), Vector3(T1, BED, -8.6), Color(0.40, 0.38, 0.37), Blocks.ROAD, false, "Y"); b.span(Vector3(x0, BED, -12.9), Vector3(T1, 3.7, -12.6), dim, Blocks.BRICK, false, "Z"); b.span(Vector3(x0 - 0.5, BED, -12.6), Vector3(x0, 3.7, -8.0), Color(0.05, 0.05, 0.06), Blocks.PLAIN, false, "X")
	for i in 14:          # between the lines
		var x := x0 + 1.4 + i * 3.0; b.box(Vector3(x, 0.9, -8.0), Vector3(0.6, 4.1, 0.5), dim.lightened(0.08), Blocks.BRICK)
		if i < 13: b.span(Vector3(x + 0.3, BED, -8.1), Vector3(x + 2.7, BED + 0.95, -7.9), dim, Blocks.BRICK, false)
	b.bar(Vector3(x0, BED, -8.2), Vector3(T1, 4.0, -7.8)); b.put("wagon", Vector3(49.0, 0, -6.45), 0.0, Color(0.5, 0.5, 0.5)); b.bar(Vector3(44.6, BED, -7.8), Vector3(53.4, 1.6, -5.2)); b.span(Vector3(57.6, BED, -7.7), Vector3(58.4, 0.3, -5.2), CON, Blocks.CONCRETE)          # (a wagon nobody's come for; the end of that track)
	for s in [-0.72, 0.72]: b.span(Vector3(X1, BED + 0.13, NORTH + s - 0.035), Vector3(X2 + 14.0, BED + 0.27, NORTH + s + 0.035), Color(0.50, 0.48, 0.47), Blocks.METAL, false, "YzZ")
	for i in 146: b.box(Vector3(X1 + 0.7 + i * 0.9, BED + 0.06, NORTH), Vector3(0.24, 0.12, 2.3), Color(0.36, 0.30, 0.26), Blocks.BOARD, 0.0, false, "YxXzZ")
	for i in 3: var x := 30.0 + i * 11.0; b.span(Vector3(x - 0.7, BED, 0.0), Vector3(x + 0.7, 1.1, 0.02), Color(0.03, 0.03, 0.035), Blocks.PLAIN, false, "z")          # somewhere to stand while one goes by


# ---------------------------------------------------------------- the hall

func _hall() -> void:
	var c := CREAM_.darkened(0.04); var t := 0.5
	b.span(Vector3(T1, LOW - 0.4, Z0), Vector3(X2, LOW, Z1), STONE.darkened(0.12), Blocks.SLAB, true, "Y")
	# its walls: the same tiles, the same yellow line, four times as high up
	b.wall(Vector3(T1 - t * 0.5, 0, Z0), Vector3(T1 - t * 0.5, 0, Z1), LOW, HIGH, t, c, Blocks.TILE, [[-12.6 - Z0, -8.4 - Z0, BED, 3.5], [-8.0 - Z0, -Z0, BED, 3.5]])
	b.wall(Vector3(X2 + t * 0.5, 0, Z0), Vector3(X2 + t * 0.5, 0, Z1), LOW, HIGH, t, c, Blocks.TILE, [[-12.6 - Z0, -8.6 - Z0, BED, 3.5], [9.1 - Z0, 10.9 - Z0, GAL, GAL + 2.6]])
	for z in [Z0 - t * 0.5, Z1 + t * 0.5]: b.wall(Vector3(T1, 0, z), Vector3(X2, 0, z), LOW, HIGH, t, c, Blocks.TILE)
	var y := LOW + 6.6; for s in [[Vector3(T1, y, Z0), Vector3(X2, y + 1.2, Z0 + 0.03)], [Vector3(T1, y, Z1 - 0.03), Vector3(X2, y + 1.2, Z1)], [Vector3(T1, y, Z0), Vector3(T1 + 0.03, y + 1.2, Z1)], [Vector3(X2 - 0.03, y, Z0), Vector3(X2, y + 1.2, Z1)]]: b.span(s[0], s[1], YELLOW.darkened(0.14), Blocks.TILE, false)
	# the roof, on beams you could drive along. There's a hole in it
	for i in 9:
		for j in 8:
			if Vector2(i, j) in [Vector2(4, 1), Vector2(5, 1), Vector2(5, 0), Vector2(4, 0), Vector2(5, 2), Vector2(2, 5), Vector2(7, 6)]: continue
			b.span(Vector3(T1 + i * 8.45, HIGH, Z0 + j * 9.25), Vector3(T1 + (i + 1) * 8.45, HIGH + 0.4, Z0 + (j + 1) * 9.25), CON.darkened(0.1), Blocks.CONCRETE, false)
	for i in 10: var x := T1 + i * 8.45; b.span(Vector3(x - 0.45, HIGH - 1.5, Z0), Vector3(x + 0.45, HIGH, Z1), CON, Blocks.CONCRETE, false, "yxX")
	for p in PILLARS_: _pillar(Vector3(p.x, LOW, p.y), 2.2, HIGH - LOW)
	# tubes as long as a bus: most are out, two are down
	for i in 5: for z in [-26.0, 2.0, 19.0]:
		var p := Vector3(T1 + 4.2 + i * 16.9, HIGH - 3.0, z); if i == 2 and z < 0.0: continue
		if i == 3 and z == 19.0: b.box(Vector3(128.0, LOW + 1.4, 21.4), Vector3(9.4, 0.4, 1.3), Color(0.62, 0.62, 0.60), Blocks.METAL, 0.5, false, "xXyYzZ", Vector3(0.0, 0.0, 0.26)); continue
		b.box(p, Vector3(9.4, 0.4, 1.3), Color(0.62, 0.62, 0.60), Blocks.METAL, 0.0, false); b.box(p - Vector3(0, 0.21, 0), Vector3(9.0, 0.03, 1.0), Color(0.52, 0.54, 0.54), Blocks.PLAIN, 0.0, false, "y"); for e in [-3.6, 3.6]: b.post(p + Vector3(e, 0.2, 0), Vector3(p.x + e, HIGH, z), 0.03, CON, Blocks.METAL, 5)


const PILLARS_ := [Vector2(74.0, -26.0), Vector2(74.0, 13.0), Vector2(91.0, -29.0), Vector2(108.0, 13.6), Vector2(108.0, -27.0), Vector2(125.0, -28.0), Vector2(125.0, 14.0), Vector2(108.0, -4.6)]


## What the lines cross the hall on. Half of it's down.
func _viaduct() -> void:
	var y1 := BED - 0.75; var st := Color(0.46, 0.42, 0.39)
	b.span(Vector3(T1, y1, -12.6), Vector3(X2, BED, -8.3), st.lightened(0.1), Blocks.CONCRETE); b.span(Vector3(T1, y1, -8.3), Vector3(78.0, BED, -3.6), st.lightened(0.1), Blocks.CONCRETE); b.span(Vector3(T1, y1, -3.6), Vector3(70.2, BED, 0.0), st.lightened(0.1), Blocks.CONCRETE)
	for i in 5: var x := T1 + 9.5 + i * 15.2; b.span(Vector3(x - 1.3, LOW, -12.4), Vector3(x + 1.3, y1, -8.5), st, Blocks.BRICK)
	b.span(Vector3(72.2, LOW, -8.5), Vector3(74.8, y1, -3.9), st, Blocks.BRICK)
	for i in 5:          # its arches
		var a := T1 + (i - 1) * 15.2 + 10.8 if i > 0 else T1; var e := T1 + i * 15.2 + 8.2; var r := (e - a) * 0.5; var c := Vector3((a + e) * 0.5, y1 - r - 0.5, 0.0); var z1 := -8.5 if i > 0 else -3.9; var o := r + 0.5
		b.arch(c, r, o, -12.4, z1, st, Blocks.BRICK)
		for k in 16:          # and what's between them and the top
			var p := PI * k / 16.0; var q := PI * (k + 1) / 16.0; var xa := c.x - cos(p) * o; var xe := c.x - cos(q) * o; var ya := c.y + sin(p) * o; var ye := c.y + sin(q) * o
			b.quad(Vector3(xa, ya, z1), Vector3(xe, ye, z1), Vector3(xe, y1, z1), Vector3(xa, y1, z1), st, Blocks.BRICK, 1.0, 1.0, [Vector2(xa, ya), Vector2(xe, ye), Vector2(xe, y1), Vector2(xa, y1)]); b.quad(Vector3(xe, ye, -12.4), Vector3(xa, ya, -12.4), Vector3(xa, y1, -12.4), Vector3(xe, y1, -12.4), st, Blocks.BRICK, 1.0, 1.0, [Vector2(xe, ye), Vector2(xa, ya), Vector2(xa, y1), Vector2(xe, y1)])
	for i in 38: var x := T1 + 1.0 + i * 2.0; b.span(Vector3(x - 0.9, BED, -8.5), Vector3(x + 0.9, BED + 0.55, -8.3), st, Blocks.CONCRETE, false); b.span(Vector3(x - 0.9, BED, -12.6), Vector3(x + 0.9, BED + 0.55, -12.4), st, Blocks.CONCRETE, false)
	b.bar(Vector3(T1, BED, -8.5), Vector3(78.0, 4.0, -8.3)); b.bar(Vector3(T1, BED, -0.2), Vector3(70.4, 4.0, 0.0)); b.bar(Vector3(70.2, BED, -3.9), Vector3(78.2, 4.0, -3.4)); b.span(Vector3(T1, BED, -0.25), Vector3(69.6, BED + 0.55, -0.02), st, Blocks.CONCRETE, false)


# ---------------------------------------------------------------- carriages

## One carriage, where it was left. Everything in it is measured from the middle of its floor, along x. how: "inside" (its seats and floor can be walked on), "open" (ends without a front), "bare" (seen from outside only), "off" (no wheels), "out" (its lamps don't work), "down" (which way things hang in it).
func _car(at: Transform3D, how := {}, to: Blocks = null) -> void:
	var c := to if to else b; var was := c.here; c.here = at; var l := 7.85; var inside: bool = how.get("inside", false); var tint: Color = how.get("tint", Color(0.80, 0.80, 0.78)); var gone: float = how.get("gone", 0.0); var seed_: float = how.get("seed", 1.0)
	c.span(Vector3(-l, -0.10, -1.36), Vector3(l, 0.0, 1.36), Color(0.38, 0.38, 0.37), Blocks.SLAB, false); c.span(Vector3(-l, 2.28, -1.36), Vector3(l, 2.32, 1.36), Color(0.76, 0.73, 0.63), Blocks.METAL, false, "y")
	c.span(Vector3(-l + 0.6, 2.262, -0.16), Vector3(l - 0.6, 2.282, 0.16), Color(1.0, 0.98, 0.92) if not how.has("out") else Color(0.40, 0.40, 0.38), Blocks.LIT if not how.has("out") else Blocks.PLAIN, false)
	for s in [-1, 1]:
		var turn := 0.0 if s > 0 else PI
		for q in [-2.7, 2.7]: c.put("car_side", Vector3(q, 0, 0), turn, tint)
		for e in [-1, 1]: c.put("car_side_end", Vector3(e * 6.05, 0, 0), turn, tint, Vector2.ZERO, Vector3(e * s, 1, 1))
		for d in [-5.4, 0.0, 5.4]:
			c.put("car_door_frame", Vector3(d, 0, 0), turn, tint); for h in [-1, 1]: if _hash(d + h * 3.0 + s, seed_) >= gone: c.put("car_leaf", Vector3(d + h * 0.325, 0, s * 1.40), turn, tint, Vector2.ZERO, Vector3(-h * s, 1, 1))
		if not how.has("bare"):
			for w in [[-7.6, 3], [-4.7, 8], [0.7, 8], [6.1, 3]]:
				for k in w[1]: if _hash(w[0] + k * 0.7, s * 3.0 + seed_) > 0.10: c.put("car_seat", Vector3(w[0] + (k + 0.5) * 0.5, 0, s * 1.35), PI - turn, tint)
				for e in [0, w[1]]: if absf(w[0] + e * 0.5) < 7.0: c.put("car_panel", Vector3(w[0] + e * 0.5, 0, s * 1.35), PI - turn, tint)
			var up := (at.basis.inverse() * Vector3.DOWN).normalized() if not how.has("down") else (how.down as Vector3); for k in 24: if k % 8 != 3 and _hash(k, s + seed_) > 0.2: c.put("car_handle", Vector3(-6.9 + k * 0.6, 1.96, s * 0.62), 0.0, tint, Vector2(-asin(clampf(-up.z, -1, 1)) * -1.0, asin(clampf(up.x, -1, 1))))          # (they hang the way things hang)
		c.put("car_roof", Vector3(s * 3.925, 0, 0), turn, tint); c.put("car_cooler", Vector3(s * 3.0, 2.71, 0), turn, tint); if not how.has("off") or s > 0: c.put("car_bogie", Vector3(s * 5.4, 0, 0), turn, tint)
		if not s in how.get("open", [-1, 1]): c.put("car_front", Vector3(s * l, 0, 0), s * PI * 0.5, tint)
		else:                            # just the way through to the next one, and there isn't a next one
			for e in [-1, 1]: c.span(Vector3(s * l - 0.05, 0, e * 0.96 - 0.41), Vector3(s * l + 0.03, 2.3, e * 0.96 + 0.41), Color(0.78, 0.74, 0.62), Blocks.METAL, false)
			c.span(Vector3(s * l - 0.05, 2.02, -0.56), Vector3(s * l + 0.03, 2.5, 0.56), Color(0.78, 0.74, 0.62), Blocks.METAL, false)
	c.put("car_gear", Vector3.ZERO, 0.0, tint)
	if inside:
		c.bar(Vector3(-l, -0.4, -1.4), Vector3(l, 0.0, 1.4)); c.bar(Vector3(-l, 2.3, -1.4), Vector3(l, 2.8, 1.4)); for s in [-1, 1]:
			c.bar(Vector3(-l, 0.0, s * 1.40 - 0.10), Vector3(l, 2.3, s * 1.40 + 0.10)); for w in [[-7.6, 3], [-4.7, 8], [0.7, 8], [6.1, 3]]: c.bar(Vector3(w[0], 0.0, s * 1.10 - 0.22), Vector3(w[0] + w[1] * 0.5, 0.95, s * 1.10 + 0.22))
			for e in [-1, 1]: c.bar(Vector3(e * l - 0.06, 0.0, s * 0.96 - 0.41), Vector3(e * l + 0.06, 2.3, s * 0.96 + 0.41))
	elif not how.has("soft"): c.bar(Vector3(-l, -1.0, -1.45), Vector3(l, 2.8, 1.45))
	c.here = was


static func tipped(from: Vector3, yaw: float, pitch: float, roll := 0.0) -> Transform3D: var q := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch) * Basis(Vector3.RIGHT, roll); return Transform3D(q, from + q * Vector3(7.85, 0, 0))          # with its left-hand end at `from`


## Where the one you sent went: off the end, and down. You can walk through it.
const FROM := [Vector3(70.35, BED + 0.04, -1.75), Vector3(86.1, -5.86, -1.95)]
const LIE := [[-0.013, -0.2965], [-0.245, -0.3965]]

func _wreck() -> void:
	for i in 2: _car(tipped(FROM[i], LIE[i][0], LIE[i][1]), {"inside": true, "gone": 0.3, "seed": 3.0 + i, "off": true})
	var p := tipped(FROM[0], LIE[0][0], LIE[0][1]) * Vector3(7.85, 0, 0); var q: Vector3 = FROM[1]; var was := b.here
	b.ramp(p + (p - q).normalized() * 0.3, q + (q - p).normalized() * 0.3, 1.3) if p.y < q.y else b.ramp(q + (q - p).normalized() * 0.3, p + (p - q).normalized() * 0.3, 1.3); b.put("car_join", (p + q) * 0.5, -0.12, Color(0.8, 0.8, 0.78), Vector2(0, -0.34)); for s in [-1, 1]: b.bar(p + Vector3(-0.7, -1.6, s * 0.86 - 0.12), q + Vector3(0.7, 2.6, s * 0.86 + 0.12))
	# the last of it went on along the floor and lay down
	b.here = was; _car(Transform3D(Basis(Vector3.UP, 0.62) * Basis(Vector3.RIGHT, 1.45), Vector3(98.0, LOW + 1.42, -21.0)), {"gone": 0.4, "seed": 9.0, "out": true, "open": [1]})


# ---------------------------------------------------------------- the floor of the hall: gates, a board, everybody's things

func _floor() -> void:
	for k in 32:          # the gates. Three are open
		var z := -7.6 + k * 1.16; if z > Z1 - 0.5: continue
		b.put("ticket_gate", Vector3(106.5, LOW, z), 0.0, Color(0.85, 0.85, 0.85)); b.bar(Vector3(105.6, LOW, z - 0.13), Vector3(107.4, LOW + 1.05, z + 0.13))
		if k in WAYS: continue
		b.bar(Vector3(106.4, LOW, z), Vector3(106.6, LOW + 2.4, z + 1.16)); for s in [0, 1]: b.put("gate_paddle", Vector3(106.5, LOW, z + (0.13 if s == 0 else 1.03)), 0.0, Color(0.9, 0.9, 0.9), Vector2.ZERO, Vector3(1, 1, 1 if s == 0 else -1))
	b.span(Vector3(106.3, LOW, -8.4), Vector3(106.7, LOW + 1.1, -7.6), CREAM_, Blocks.TILE)
	b.here = Transform3D(Basis.from_euler(Vector3(0.05, -PI * 0.5 + 0.06, 0.09)), Vector3(104.6, -5.0, 11.0)); b.put("flap_board", Vector3.ZERO); b.here = Transform3D.IDENTITY; for z in [5.6, 16.0]: b.post(Vector3(104.7, -3.4 + (z - 5.6) * 0.09, z), Vector3(105.0, HIGH, z), 0.03, CON, Blocks.METAL, 5)
	b.stairs(Vector3(131.0, LOW, 25.4), Vector3(124.0, LOW + 4.6, 25.4), 4.0, STONE, Blocks.SLAB); b.stairs(Vector3(123.0, LOW, -37.0), Vector3(131.6, LOW + 5.7, -37.0), 4.0, STONE, Blocks.SLAB)          # (two that used to go up)
	b.bar(Vector3(123.5, LOW + 3.6, 23.2), Vector3(124.3, LOW + 7.2, 27.6)); b.bar(Vector3(131.3, LOW + 4.0, -39.2), Vector3(132.0, LOW + 8.4, -34.8))
	for q in [[Vector3(80.0, LOW, 27.8), PI], [Vector3(66.6, LOW, 14.0), PI * 0.5], [Vector3(116.0, LOW, -41.6), 0.0]]: _booth(q[0], q[1])
	for q in [[Vector3(98.0, LOW, 27.6), PI], [Vector3(114.0, LOW, 27.6), PI], [Vector3(84.0, LOW, -42.0), 0.0]]: b.put("bench", q[0], q[1], Color(0.7, 0.7, 0.7)); b.bar(q[0] + Vector3(-1.05, 0, -0.36), q[0] + Vector3(1.05, 0.9, 0.36))


const WAYS := [4, 9, 21]                # which of the gates let you through

func _booth(p: Vector3, turn: float) -> void:
	var was := b.here; b.here = Transform3D(Basis(Vector3.UP, turn), p); b.box(Vector3(0, 1.4, 0), Vector3(3.2, 2.8, 2.0), GREEN_.darkened(0.15), Blocks.PLANK); b.box(Vector3(0, 2.86, 0), Vector3(3.6, 0.16, 2.4), Color(0.36, 0.37, 0.37), Blocks.METAL, 0.0, false); b.box(Vector3(0, 1.62, 1.01), Vector3(2.4, 1.10, 0.03), Color(0.07, 0.08, 0.08), Blocks.PLAIN, 0.0, false); b.box(Vector3(0, 1.02, 1.12), Vector3(2.6, 0.06, 0.30), Color(0.44, 0.36, 0.28), Blocks.BOARD, 0.0, false); b.here = was


## The signal box: a room on legs with windows all round, and eight levers. One of them still does something.
func _cabin() -> void:
	var c := CAB; var w := 3.0; var d := 2.2; var g := GREEN_.darkened(0.1); var wood := Color(0.44, 0.36, 0.28)
	b.span(c + Vector3(-w, -0.25, -d), c + Vector3(w, 0, d), wood, Blocks.PLANK); b.span(c + Vector3(-w - 0.3, 2.75, -d - 0.3), c + Vector3(w + 0.3, 2.95, d + 0.3), CON, Blocks.METAL, false); b.bar(c + Vector3(-w, 2.75, -d), c + Vector3(w, 3.1, d))
	for x in [-w + 0.15, w - 0.15]: for z in [-d + 0.15, d - 0.15]: b.span(Vector3(c.x + x - 0.14, LOW, c.z + z - 0.14), Vector3(c.x + x + 0.14, c.y - 0.2, c.z + z + 0.14), CON, Blocks.METAL); b.span(Vector3(c.x + x - 0.08, c.y, c.z + z - 0.08), Vector3(c.x + x + 0.08, c.y + 2.75, c.z + z + 0.08), g, Blocks.PLAIN)
	for q in [[Vector3(-w, 0, -d), Vector3(w, 0, -d), []], [Vector3(w, 0, d), Vector3(-w, 0, d), []], [Vector3(-w, 0, d), Vector3(-w, 0, -d), []], [Vector3(w, 0, -d), Vector3(w, 0, d), [[1.65, 2.75, 0.0, 2.2]]]]:
		var p: Vector3 = c + q[0]; var e: Vector3 = c + q[1]; b.wall(p, e, c.y, c.y + 0.95, 0.10, g, Blocks.PLANK, (q[2] as Array).map(func(h): return [h[0], h[1], c.y, c.y + 0.95])); b.wall(p, e, c.y + 2.25, c.y + 2.75, 0.10, g, Blocks.PLANK, [], false)
		var long := p.distance_to(e); var n := int(roundf(long / 1.1)); for i in range(1, n): var m := p.lerp(e, i / float(n)); b.box(Vector3(m.x, c.y + 1.6, m.z), Vector3(0.06, 1.3, 0.06), g.lightened(0.1), Blocks.PLAIN, 0.0, false)
		if (q[2] as Array).is_empty(): var lo := Vector3(minf(p.x, e.x) - 0.05, c.y, minf(p.z, e.z) - 0.05); b.bar(lo, Vector3(maxf(p.x, e.x) + 0.05, c.y + 2.7, maxf(p.z, e.z) + 0.05))
		else: b.bar(p + Vector3(-0.05, 0, 0), p + Vector3(0.05, 2.7, 1.62)); b.bar(p + Vector3(-0.05, 0, 2.78), p + Vector3(0.05, 2.7, 2 * d))
	# the way up to it
	b.stairs(Vector3(c.x + w + 7.6, LOW, c.z), Vector3(c.x + w + 0.9, c.y, c.z), 1.2, CON, Blocks.METAL, 0.2, false); b.span(c + Vector3(w, -0.12, -0.6), c + Vector3(w + 0.95, 0, 0.6), CON, Blocks.METAL)
	for s in [-1, 1]:
		var o := Vector3(0, 0, s * 0.6); var p := Vector3(c.x + w + 7.6, LOW, c.z) + o; var e := Vector3(c.x + w + 0.9, c.y, c.z) + o; b.post(p + Vector3(0, 1, 0), e + Vector3(0, 1, 0), 0.025, YELLOW.darkened(0.3), Blocks.METAL, 6); b.post(e + Vector3(0, 1, 0), c + Vector3(w, 1, 0) + o, 0.025, YELLOW.darkened(0.3), Blocks.METAL, 6)
		for k in 6: var q := p.lerp(e, k / 5.0); b.post(q, q + Vector3(0, 1, 0), 0.02, YELLOW.darkened(0.3), Blocks.METAL, 6)
		for k in 7: var y0 := lerpf(LOW, c.y, k / 7.0); var xa := lerpf(p.x, e.x, k / 7.0); var xe := lerpf(p.x, e.x, (k + 1) / 7.0); b.bar(Vector3(xe, y0 - 0.2, o.z + c.z + s * 0.02 - 0.04), Vector3(xa, y0 + 2.6, o.z + c.z + s * 0.02 + 0.04))
		b.bar(c + Vector3(w, 0, 0) + o - Vector3(0, 0, 0.04), c + Vector3(w + 0.95, 2.4, 0) + o + Vector3(0, 0, 0.04))
	for i in 8: var x := c.x - 1.9 + i * 0.52; b.put("points_frame", Vector3(x, c.y, AT[1].z), 0.0, Color(0.8, 0.8, 0.8), Vector2.ZERO, Vector3(0.7, 0.8, 0.8)); if i != 3: b.put("long_lever", Vector3(x, c.y + 0.2, AT[1].z), 0.0, Color(0.55, 0.55, 0.55), Vector2(0.0, 0.0) if i != 5 else Vector2(0.5, 0))
	b.bar(Vector3(c.x - 2.2, c.y, AT[1].z - 0.4), Vector3(c.x + 2.1, c.y + 0.9, AT[1].z + 0.37))


## Everything else that was a minute late.
func _pile() -> void:
	var t := [Color(0.80, 0.80, 0.78), Color(0.62, 0.66, 0.66), Color(0.74, 0.66, 0.58)]
	for q in [[Vector3(101.0, LOW + 1.05, -37.0), 0.04, 0.0, 0.05, 0], [Vector3(103.0, LOW + 1.05, -29.0), -0.10, 0.02, -0.04, 1], [Vector3(97.0, LOW + 4.15, -33.0), PI * 0.5 + 0.07, 0.03, 0.03, 2], [Vector3(107.6, LOW + 4.2, -33.6), PI * 0.5 - 0.12, -0.04, 0.02, 0], [Vector3(102.6, LOW + 7.3, -35.0), 0.18, 0.05, -0.08, 1], [Vector3(104.0, LOW + 7.6, -27.6), -0.32, -0.12, 0.16, 2]]:
		_car(Transform3D(Basis(Vector3.UP, q[1]) * Basis(Vector3.BACK, q[2]) * Basis(Vector3.RIGHT, q[3]), q[0]), {"bare": true, "gone": 0.45, "seed": q[0].x, "out": true, "tint": t[q[4]].darkened(0.1)})


# ---------------------------------------------------------------- the far wall: a gallery, the clock, and what's behind it

func _gallery() -> void:
	var e := 132.0; for q in [[Z0, 2.4, e], [2.4, 5.6, e + 0.2], [5.6, Z1, e]]: b.span(Vector3(q[2], GAL - 0.4, q[0]), Vector3(X2, GAL, q[1]), STONE, Blocks.SLAB)
	for q in [[Z0, 2.4], [5.6, Z1]]:
		b.post(Vector3(e + 0.12, GAL + 1.05, q[0]), Vector3(e + 0.12, GAL + 1.05, q[1]), 0.04, YELLOW.darkened(0.25), Blocks.METAL, 8); b.bar(Vector3(e, GAL, q[0]), Vector3(e + 0.2, GAL + 3.0, q[1])); var n := int((q[1] - q[0]) / 1.5)
		for i in n + 1: var z: float = lerpf(q[0], q[1], i / float(n)); b.post(Vector3(e + 0.12, GAL, z), Vector3(e + 0.12, GAL + 1.05, z), 0.025, YELLOW.darkened(0.25), Blocks.METAL, 6)
		for y in [0.35, 0.7]: b.post(Vector3(e + 0.12, GAL + y, q[0]), Vector3(e + 0.12, GAL + y, q[1]), 0.014, YELLOW.darkened(0.25), Blocks.METAL, 5)
	for z in [-41.0, -24.0, -14.0, 9.6, 27.0]: b.span(Vector3(133.4, LOW, z - 0.5), Vector3(134.4, GAL - 0.4, z + 0.5), GREEN_, Blocks.TILE)
	b.bar(Vector3(133.0, GAL, -13.4), Vector3(X2, GAL + 4.0, -13.2))
	_clockface(1.0); _clockface(-1.0)


## The clock's face, from this side (1) or from behind it (-1): glass with a lamp behind.
func _clockface(s: float) -> void:
	var x := X2 - 0.10 if s > 0 else X2 + 0.60; var n := 28; var milk := Color(1.0, 0.95, 0.80)
	for i in n:          # (upright slices)
		var za := -R + 2.0 * R * i / n; var zb := -R + 2.0 * R * (i + 1) / n; var ha := sqrt(maxf(R * R - za * za, 0.0)); var hb := sqrt(maxf(R * R - zb * zb, 0.0)); var l := [Vector3(x, FACE.y - ha, FACE.z + za), Vector3(x, FACE.y - hb, FACE.z + zb), Vector3(x, FACE.y + hb, FACE.z + zb), Vector3(x, FACE.y + ha, FACE.z + za)]
		if s < 0.0: l = [l[1], l[0], l[3], l[2]]
		b.quad(l[0], l[1], l[2], l[3], milk, Blocks.LIT)
	for i in 60:         # its minutes
		var a := TAU * i / 60.0; var big := i % 5 == 0; var o := Vector3(0, cos(a), sin(a)); var c := Vector3(x - s * 0.02, FACE.y, FACE.z) + o * (R - (0.62 if big else 0.42)); var was := b.here; b.here = Transform3D(Basis(Vector3.RIGHT, a), c); b.box(Vector3.ZERO, Vector3(0.03, 0.80 if big else 0.34, 0.24 if big else 0.08), Color(0.05, 0.05, 0.055), Blocks.PLAIN, 0.0, false); b.here = was
	for i in 40:         # its rim
		var a := TAU * i / 40.0; var was := b.here; b.here = Transform3D(Basis(Vector3.RIGHT, a), Vector3(x - s * 0.06, FACE.y, FACE.z) + Vector3(0, cos(a), sin(a)) * (R + 0.16)); b.box(Vector3.ZERO, Vector3(0.44, 0.40, TAU * (R + 0.36) / 40.0), Color(0.26, 0.27, 0.27), Blocks.METAL, 0.0, false); b.here = was


func _room() -> void:
	var g := Color(0.48, 0.46, 0.43); var x0 := X2 + 0.5; var x1 := 147.6; var z0 := -9.0; var z1 := 12.0; var y1 := 12.6
	b.span(Vector3(x0 - 0.5, GAL - 0.3, z0), Vector3(x1 + 0.3, GAL, z1), Color(0.42, 0.35, 0.28), Blocks.PLANK); b.span(Vector3(x0, y1, z0), Vector3(x1, y1 + 0.2, z1), g.darkened(0.3), Blocks.CONCRETE, false, "y")
	for z in [z0 - 0.15, z1 + 0.15]: b.span(Vector3(x0 - 0.5, GAL, z - 0.15), Vector3(x1 + 0.3, y1, z + 0.15), g, Blocks.BRICK)
	b.wall(Vector3(x1 + 0.15, 0, z0), Vector3(x1 + 0.15, 0, z1), GAL, y1, 0.3, g, Blocks.BRICK, [[14.3, 15.7, GAL, GAL + 2.2]])
	for z in [-7.4, 3.6]: b.span(Vector3(142.1, GAL, z - 0.12), Vector3(142.4, y1, z + 0.12), Color(0.30, 0.30, 0.30), Blocks.METAL); b.span(Vector3(142.1, FACE.y - 0.15, -7.4), Vector3(142.3, FACE.y + 0.15, 3.6), Color(0.30, 0.30, 0.30), Blocks.METAL, false)
	b.post(Vector3(X2 + 0.6, FACE.y, FACE.z), Vector3(144.0, FACE.y, FACE.z), 0.09, Color(0.42, 0.40, 0.36), Blocks.METAL, 12); b.post(Vector3(142.7, GAL + 1.1, FACE.z + 0.2), Vector3(142.7, FACE.y - 5.3, FACE.z + 0.2), 0.05, Color(0.42, 0.40, 0.36), Blocks.METAL, 10)
	b.put("wheel_stand", AT[2], PI * 0.5); b.bar(AT[2] - Vector3(0.3, 0, 0.35), AT[2] + Vector3(0.3, 1.2, 0.35)); b.bar(Vector3(x0, GAL, FACE.z - 3.4), Vector3(143.2, GAL + 3.0, FACE.z + 3.2))
	for q in [Vector3(146.6, GAL, -7.6), Vector3(145.6, GAL, -8.0)]: b.put("carton_a", q, q.x); b.bar(q - Vector3(0.28, 0, 0.22), q + Vector3(0.28, 0.35, 0.22))


## The wheels of it: which, where, how it's turned to begin with, how big, and how far it goes for one turn of the first.
const WHEELS := [["big_gear", Vector3(142.4, 5.0, -2.0), 0.0, 1.0, 1.0], ["big_gear", Vector3(142.75, 1.45, 0.3), 0.12, 0.72, -1.39], ["small_gear", Vector3(142.4, 2.9, -4.7), 0.2, 1.0, -2.72], ["small_gear", Vector3(142.75, -0.3, -1.8), 0.3, 1.0, 3.78], ["big_gear", Vector3(143.05, 8.4, -5.3), 0.05, 0.8, -1.25]]


## Down from the yellow door.
func _stairway() -> void:
	var c := CREAM_; var x0 := 147.9; var a := Vector3(161.0, LOW, 6.0); var e := Vector3(149.2, GAL, 6.0)
	b.span(Vector3(x0, GAL - 0.3, 4.4), Vector3(149.2, GAL, 7.6), STONE, Blocks.SLAB); b.stairs(a, e, 3.2, Color(0.76, 0.74, 0.70), Blocks.SLAB)
	for z in [4.25, 7.75]: b.span(Vector3(x0, LOW, z - 0.15), Vector3(161.0, GAL + 3.4, z + 0.15), c, Blocks.TILE); b.post(Vector3(161.0, LOW + 0.95, z + (0.25 if z < 6.0 else -0.25)), Vector3(149.2, GAL + 0.95, z + (0.25 if z < 6.0 else -0.25)), 0.03, Color(0.70, 0.68, 0.64), Blocks.METAL, 8)
	b.span(Vector3(x0 - 0.3, GAL, 4.1), Vector3(x0, GAL + 3.4, 5.3), c, Blocks.TILE); b.span(Vector3(x0 - 0.3, GAL, 6.7), Vector3(x0, GAL + 3.4, 7.9), c, Blocks.TILE); b.span(Vector3(x0 - 0.3, GAL + 2.2, 5.3), Vector3(x0, GAL + 3.4, 6.7), c, Blocks.TILE)
	b.quad(Vector3(149.2, GAL + 3.0, 4.4), Vector3(161.0, LOW + 3.4, 4.4), Vector3(161.0, LOW + 3.4, 7.6), Vector3(149.2, GAL + 3.0, 7.6), c, Blocks.PLAIN); b.span(Vector3(x0, GAL + 3.0, 4.4), Vector3(149.2, GAL + 3.1, 7.6), c, Blocks.PLAIN, false, "y")
	for i in 4: var t := 0.12 + i * 0.25; var y := lerpf(GAL + 3.0, LOW + 3.4, t) - 0.10; b.here = Transform3D(Basis(Vector3.BACK, -atan2(7.6, 11.8)), Vector3(lerpf(149.2, 161.0, t), y, 6.0)); b.box(Vector3.ZERO, Vector3(1.6, 0.08, 0.34), Color(1.0, 0.96, 0.86), Blocks.LIT, 0.0, false); b.here = Transform3D.IDENTITY


## The platform it all started on, how it was.
func _last() -> void:
	var c := CREAM; var xa := 161.0; var xb := 209.0; var y := LOW; var top := y + TOP
	b.span(Vector3(xa, y + BED, 0.0), Vector3(xb, y, EDGE), Color(0.90, 0.89, 0.86), Blocks.SLAB, true, "YzZ"); flat(xa, xb, EDGE, WIDE, y, FLOOR, Blocks.SLAB); b.bar(Vector3(xa, y - 0.6, 0.0), Vector3(xb, y, WIDE + 0.4)); b.span(Vector3(xa, y, 0.52), Vector3(xb, y + 0.012, 0.82), YELLOW, Blocks.BUMPS, false, "YzZ")
	b.span(Vector3(xa, y, WIDE), Vector3(xb, top, WIDE + 0.3), c, Blocks.TILE); b.span(Vector3(xa, y + 1.45, WIDE - 0.012), Vector3(xb, y + 1.72, WIDE), YELLOW, Blocks.TILE, false, "yYz"); b.span(Vector3(xa, y, WIDE - 0.02), Vector3(xb, y + 0.16, WIDE), Color(0.55, 0.53, 0.52), Blocks.PLAIN, false, "Yz")
	b.span(Vector3(xa - 0.3, y + BED, 0.0), Vector3(xa, top, 4.4), c, Blocks.TILE); b.span(Vector3(xa - 0.3, y + 3.4, 4.1), Vector3(xa, top, 7.9), c, Blocks.TILE, false); b.span(Vector3(xb, y + BED, 0.0), Vector3(xb + 0.3, top, WIDE), c, Blocks.TILE)
	b.span(Vector3(X2 + 0.3, y + BED - 0.2, -3.6), Vector3(xb + 30.0, y + BED, 0.0), Color(0.50, 0.48, 0.46), Blocks.ROAD, true, "Y"); b.span(Vector3(X2 + 0.3, y + BED, -3.9), Vector3(xb + 30.0, top, -3.6), c.darkened(0.05), Blocks.TILE); b.span(Vector3(xa, top, -3.9), Vector3(xb, top + 0.2, WIDE), Color(0.84, 0.85, 0.87), Blocks.PLAIN, false, "y")
	for s in [-0.72, 0.72]: b.span(Vector3(X2 + 0.3, y + BED + 0.13, -1.55 + s - 0.035), Vector3(xb + 30.0, y + BED + 0.27, -1.55 + s + 0.035), Color(0.62, 0.60, 0.60), Blocks.METAL, false, "YzZ")
	for q in [[X2 + 0.3, xa - 0.3], [xb + 0.3, xb + 30.0]]: b.span(Vector3(q[0], y + BED, 0.0), Vector3(q[1], top, 0.3), Color(0.30, 0.30, 0.33), Blocks.BRICK, false, "z"); b.span(Vector3(q[0], y + 3.5, -3.6), Vector3(q[1], y + 3.6, 0.0), Color(0.24, 0.24, 0.27), Blocks.PLAIN, false, "y")
	for i in 11: var x := xa + 1.5 + i * 4.5; b.span(Vector3(x - 0.16, top - 0.34, -3.6), Vector3(x + 0.16, top, WIDE), Color(0.79, 0.80, 0.82), Blocks.PLAIN, false, "yxX")
	for i in 10: for z in [1.7, 5.7]: var x := xa + 3.75 + i * 4.5; b.box(Vector3(x, top - 0.13, z), Vector3(3.1, 0.12, 0.42), Color(0.92, 0.92, 0.92), Blocks.PLAIN, 0.0, false, "xXzZ"); b.box(Vector3(x, top - 0.19, z), Vector3(3.0, 0.02, 0.34), Color(1.0, 0.97, 0.90), Blocks.LIT, 0.0, false, "yxXzZ")
	for x in [170.7, 181.3, 192.0, 202.7]: b.box(Vector3(x, y + TOP * 0.5, 4.3), Vector3(0.56, TOP, 0.56), Color(0.70, 0.81, 0.76), Blocks.TILE); b.box(Vector3(x, y + 0.09, 4.3), Vector3(0.64, 0.18, 0.64), Color(0.52, 0.54, 0.53), Blocks.PLAIN, 0.0, false); b.box(Vector3(x, top - 0.15, 4.3), Vector3(0.70, 0.30, 0.70), Color(0.84, 0.85, 0.87), Blocks.PLAIN, 0.0, false)
	for x in [174.0, 186.6, 197.0]: _bench(Vector3(x, y, WIDE - 0.55), 1.0)


# ---------------------------------------------------------------- what moves

func _moving() -> void:
	_levers.append(part(func(p: Blocks): p.put("long_lever"))); _levers[0].position = AT[0] + Vector3(0, 0.26, 0); _levers.append(part(func(p: Blocks): p.put("long_lever", Vector3.ZERO, 0.0, Color(1.0, 0.62, 0.55)))); _levers[1].position = Vector3(CAB.x - 1.9 + 3 * 0.52, CAB.y + 0.2, AT[1].z)
	# the wall across the tunnel, until it's been through
	_whole = part(func(p: Blocks): p.span(Vector3(X1 + 0.06, BED, -3.9), Vector3(X1 + 0.44, 3.5, 0.0), Color(0.48, 0.38, 0.33), Blocks.BRICK, false)); _stop = StaticBody3D.new(); add_child(_stop); var add := func(to: Node, a: Vector3, e: Vector3) -> void: var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = e - a; c.shape = s; c.position = (a + e) * 0.5; to.add_child(c)
	add.call(_stop, Vector3(X1, BED, -4.0), Vector3(X1 + 0.5, 3.6, 0.0)); add.call(_stop, Vector3(18.8, 0.0, 0.2), Vector3(19.0, 3.0, 3.3))
	# the carriage that's standing on its end
	_tower = Node3D.new(); add_child(_tower); _tower.position = FOOT; var t := Blocks.new(); t.cell = 0.0; t.solid = true; _car(Transform3D(Basis.IDENTITY, Vector3(7.85, 0, 0)), {"inside": true, "gone": 0.25, "seed": 21.0, "out": true, "down": (Basis(Vector3.BACK, DOWN).inverse() * Vector3.DOWN).normalized(), "tint": Color(0.84, 0.80, 0.74)}, t); t.done(_tower, clean)
	# the big clock's hands, on both sides of it
	for s in 2:
		for h in 2: var g := part(func(p: Blocks): p.put(["clock_hour", "clock_minute"][h], Vector3.ZERO, -PI * 0.5 if s == 0 else PI * 0.5)); g.position = Vector3(X2 - 0.22 - h * 0.05 if s == 0 else X2 + 0.72 + h * 0.05, FACE.y, FACE.z); _big.append([g, h])
	for q in WHEELS: var g := part(func(p: Blocks): p.put(q[0], Vector3.ZERO, PI * 0.5, Color.WHITE, Vector2.ZERO, Vector3(q[3], q[3], 1.0))); g.position = q[1]; _gears.append([g, q])
	_wheel = part(func(p: Blocks): p.put("hand_wheel")); _wheel.position = AT[2] + Vector3(0.24, 1.02, 0); _wheel.rotation.y = PI * 0.5
	_door = part(func(p: Blocks): p.put("yellow_door", Vector3(0.69, 0, 0), 0.0, Color.WHITE, Vector2.ZERO, Vector3(1.36, 1.08, 1.0))); _door.position = Vector3(147.72, GAL, 5.31); _door.rotation.y = -PI * 0.5
	_door_bar = StaticBody3D.new(); add_child(_door_bar); add.call(_door_bar, Vector3(147.6, GAL, 5.2), Vector3(147.9, GAL + 2.4, 6.8)); _glow = glow(Vector3(147.5, GAL + 1.2, 6.0), 0.01, Vector3(1.0, 0.80, 0.42), 0.8)
	# bricks, to be thrown about
	var one := Blocks.new(); one.cell = 0.0; one.box(Vector3.ZERO, Vector3(0.24, 0.09, 0.12), Color(0.48, 0.38, 0.33), Blocks.BRICK, 0.0, false); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = one.mesh(); mm.instance_count = 150; _bricks = MultiMeshInstance3D.new(); _bricks.multimesh = mm; var bare := Kit.twin(clean); bare.set_shader_parameter("lit", 0.0); _bricks.material_override = bare; _bricks.custom_aabb = AABB(Vector3(X1 - 14, BED - 1, -9), Vector3(40, 8, 18)); _bricks.visible = false; add_child(_bricks)
	spot(AT[0] + Vector3(0, 1.0, 0), 2.0, "late_points", func(): _throw(0), func(): return stage == 0 and _after < 0.0); spot(AT[1] + Vector3(0.1, 1.0, 0.1), 2.0, "late_pull", func(): _throw(1), func(): return stage == 1 and _after < 0.0); spot(AT[2] + Vector3(0.2, 1.0, 0), 2.1, "late_turn", func(): _throw(2), func(): return stage == 2 and _after < 0.0)


## There's one train. It's whichever's needed: the one that brought you, the ones that go through, the last.
func _trains() -> void:
	train = carriages(-1.55, 1.0); train.position = Vector3(-14.0, 0, -1.55); _coat = null; _find_coat(train)
	var inside: Node3D = train.get_child(0); _them = Dummies.new(); inside.add_child(_them); _them.setup(60, {"all_round": Vector3(0.30, 0.28, 0.24)}); var rng := RandomNumberGenerator.new(); rng.seed = 38
	for i in 3: for k in 13: _them.add(Vector3((i - 1) * PITCH - 7.0 + k * 1.14 + rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.55, 0.55)), PI, [0, 0, 0, 2, 0][rng.randi() % 5])
	_them.visible = false; _garden = Node3D.new(); inside.add_child(_garden); _garden.visible = stage > 2; var where := []
	for i in 3: var x := (i - 1) * PITCH; where.append([Vector3(x, 0.01, 0), Vector2(7.6, 0.85)]); for s in [-1, 1]: for w in [[-6.85, 0.7], [-2.7, 1.9], [2.7, 1.9], [6.85, 0.7]]: if not (i == 1 and s < 0 and w[0] == 2.7): where.append([Vector3(x + w[0], 0.46, s * 1.12), Vector2(w[1], 0.17)])
	sow(where, 26.0, 0.72, 55, 1.35, _garden)
	var c := END + Vector3(2.45, 0.0, -1.10); seat(c + Vector3(0, 1.16, 0.02), PI, c + Vector3(0, 0.02, 0.62), 1.5)


func _find_coat(n: Node) -> void:
	if n is GeometryInstance3D and n.material_override is ShaderMaterial and Kit.knows(n.material_override.shader, "bright") and not n.material_override in _coats: _coats.append(n.material_override)
	for c in n.get_children(): _find_coat(c)
var _coats: Array = []
func _lit(k: float) -> void: for m: ShaderMaterial in _coats: m.set_shader_parameter("bright", k)


func _marks() -> void:
	b = Blocks.new(); for q in DIALS: _dial(q[0], q[1], q[2], q[3])
	b.done(self, clean); _board = label(Vector3(104.42, -5.05, 11.02), -PI * 0.5 + 0.06, "", 0.36, Color(0.90, 0.84, 0.62), 11.4, "late_board"); _board.rotation.x = 0.05; _board.rotation.z = 0.09; _board.modulate = Color(0.30, 0.28, 0.21); _board.line_spacing = 12.0
	for q in [[Vector3(16.5, 2.76, 0.65), 1, 0.7], [CAB + Vector3(-2.2, 1.9, -1.6), 1, 0.9], [FACE - Vector3(0.8, 0, 0), 3, 15.0]]: _halos.append([_baked_glow(q[0], q[2], DYES[q[1]], 0.0), q[1]])


## Clocks: where, which way they face, how big, hung (both sides) or on a wall. They all say the same.
const DIALS := [[Vector3(-7.2, 3.35, 3.0), PI * 0.5, 1.0, true], [Vector3(-30.0, 3.35, 3.0), PI * 0.5, 1.0, true], [Vector3(12.0, 3.35, 3.0), PI * 0.5, 1.0, true], [Vector3(72.82, -8.2, 13.0), -PI * 0.5, 1.6, false], [Vector3(74.0, -7.6, 11.86), PI, 1.6, false], [Vector3(106.86, -7.4, 13.6), -PI * 0.5, 1.6, false], [Vector3(109.14, -8.0, 13.6), PI * 0.5, 1.6, false], [Vector3(125.0, -6.6, 12.86), PI, 1.6, false], [Vector3(108.0, -7.2, -3.46), 0.0, 1.6, false], [Vector3(91.0, -8.0, -27.86), 0.0, 1.6, false], [Vector3(82.0, 4.1, 29.96), PI, 3.0, false], [Vector3(64.06, 6.0, 12.0), PI * 0.5, 4.0, false], [Vector3(118.0, 5.0, 29.96), PI, 2.2, false], [Vector3(96.0, 7.0, -43.96), 0.0, 5.0, false], [Vector3(171.0, LOW + 3.35, 3.0), PI * 0.5, 1.0, true], [Vector3(194.0, LOW + 3.35, 3.0), PI * 0.5, 1.0, true]]

func _dial(at: Vector3, turn: float, big: float, both: bool) -> void:
	b.put("clock" if both else "clock_wall", at, turn, Color(0.85, 0.85, 0.82), Vector2.ZERO, Vector3.ONE * big); var ends := at.x > 150.0
	for f in ([0, 1] if both else [0]):
		for h in 3:
			var a: float = -TAU * [(37.0 if ends else 38.0) / 720.0, (37.0 if ends else 38.0) / 60.0, fposmod(at.x * 0.37, 1.0)][h]; b.here = Transform3D(Basis(Vector3.UP, turn + PI * f), at) * Transform3D(Basis(Vector3.BACK, a).scaled(Vector3.ONE * big), Vector3(0, 0, (0.094 + h * 0.004) * big)); b.put(["hand_h", "hand_m", "hand_s"][h]); b.here = Transform3D.IDENTITY


# ---------------------------------------------------------------- what happens

func _throw(i: int) -> void:
	if stage != i or _after >= 0.0: return
	_after = 0.0; note("rung", i + 1); main.sound.play("lever" if i < 2 else "crank", -2.0)
	if i < 2: create_tween().tween_property(_levers[i], "rotation:" + ("z" if i == 0 else "x"), -0.5, 0.6).set_trans(Tween.TRANS_BACK)
	else: create_tween().tween_property(_wheel, "rotation:z", -TAU * 1.5, 4.2).set_trans(Tween.TRANS_SINE)


func _go(line: int) -> void: _line = line; _run = 0.0; train.visible = true; _them.visible = true; _garden.visible = false; train.rotation.y = 0.0; _lit(0.75); main.sound.play("express", -1.0 if line == 0 else -4.0)


func _then(delta: float) -> void:
	var far := 1e9; var was := _after; _after += delta; var at := func(t: float) -> bool: return was < t and _after >= t
	if stage == 0:
		if at.call(0.7): main.ui.say("late_2", 0.0)
		if at.call(1.2): main.sound.play("rails", -6.0)
		if at.call(3.4): _go(0)
		if at.call(3.4 + (150.0 + X1 - 24.0) / SPEED): main.sound.play("smash", 0.0); _whole.visible = false; _flown = 0.0; _bricks.visible = true
		if at.call(16.5): main.sound.play("wreck", -6.0)
		if at.call(17.5): stage = 1; _stop.queue_free(); _stop = null; main.ui.say("late_3", 0.4); far = 0.0
	elif stage == 1:
		if at.call(0.8): main.sound.play("rails", -6.0)
		if at.call(2.6): _go(1)
		if at.call(5.2): main.sound.play("groan", -1.0, 0.7); create_tween().tween_property(self, "_lean", 1.0, 2.7).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
		if at.call(7.85): main.sound.play("wreck", 2.0)
		if at.call(10.5): stage = 2; main.ui.say("late_4", 0.6); far = 0.0
	else:
		_back = smoothstep(0.4, 4.4, _after); if at.call(4.4): main.sound.play("strike", 0.0); clock = 37.0
		if at.call(6.5): stage = 3; main.ui.say("late_5", 0.8); _place_last(); _open(false); far = 0.0
	if far == 0.0: _after = -1.0


const SPEED := 24.0
func _place_last() -> void: _run = -1.0; _them.visible = false; _garden.visible = true; train.position = END; _lit(1.0); doors(1.0, true); train.visible = true


func _open(now: bool) -> void:
	_door_bar.collision_layer = 0; if now: _door.rotation.y = -PI * 0.5 + 1.7; _glow.scale = Vector3(2.4, 3.0, 1.0)
	else: main.sound.play("open", -4.0); create_tween().tween_property(_door, "rotation:y", -PI * 0.5 + 1.7, 2.2).set_trans(Tween.TRANS_SINE); create_tween().tween_property(_glow, "scale", Vector3(2.4, 3.0, 1.0), 4.0)


func _settle() -> void:
	_levers[0].rotation.z = 0.5 if stage < 1 else -0.5; _levers[1].rotation.x = 0.5 if stage < 2 else -0.5; _lean = 1.0 if stage > 1 else 0.0; _back = 1.0 if stage > 2 else 0.0; clock = 38.0 if stage < 3 else 37.0
	if stage > 0: _whole.visible = false; _stop.queue_free(); _stop = null; train.position.x = -900.0; _strewn()
	else: _lit(0.05); doors(0.0)
	_on[3] = 1.0; _on[4] = 1.0 if stage > 2 else 0.0; if stage > 2: _place_last(); _open(true)


## The bricks: from the wall, along the way it went, and where they lie.
func _strewn() -> void: _flown = 9.0; _bricks.visible = true; _throw_bricks(9.0)
func _throw_bricks(t: float) -> void:
	var mm := _bricks.multimesh
	for i in mm.instance_count:
		var a := _hash(i, 1.0); var c := _hash(i, 2.0); var e := _hash(i, 3.0); var p := Vector3(X1 + 0.3, BED + 0.1 + a * 4.3, -3.7 + c * 3.6); var v := Vector3(3.0 + 13.0 * e, 1.0 + 4.0 * _hash(i, 4.0), (c - 0.5) * 9.0); if i % 5 == 0: v.x = -2.0 - 3.0 * e
		var land := (v.y + sqrt(v.y * v.y + 19.6 * maxf(p.y - BED - 0.045, 0.0))) / 9.8; var k := minf(t, land); var q := p + v * k + Vector3(0, -4.9 * k * k, 0); if t > land: q += Vector3(v.x, 0, v.z) * 0.12 * (1.0 - exp(-(t - land) * 4.0)); q.y = BED + 0.05
		q.z = clampf(q.z, -3.8, -0.12 if q.x > X1 or q.y < -0.1 else 6.0); if q.z > -0.1 and q.y < 0.05: q.y = 0.05
		var spin := Basis(Vector3(a - 0.5, c - 0.5, e - 0.5).normalized(), minf(t, land) * (4.0 + 9.0 * e)); if t >= land: spin = Basis(Vector3.UP, a * TAU)
		mm.set_instance_transform(i, Transform3D(spin, q))


func tick(delta: float) -> void:
	_t += delta; var w: Walker = main.walker; var p := w.position; var dt := minf(delta, 0.05); var going: bool = main.mode == "play" and not main.busy; if _after >= 0.0: _then(delta)
	# the one that brought you goes back the way it came
	if stage == 0 and _after < 0.0 and not has_meta("off") and going and _t > 4.0: set_meta("off", true); main.sound.play("train_out", -7.0, 0.8)
	if stage == 0 and has_meta("off") and _run < 0.0: train.position.x = maxf(train.position.x - dt * minf((_t - 4.0) * 1.4, 14.0), -900.0)
	# what goes through
	if _run >= 0.0:
		_run += delta; var x := -150.0 + _run * SPEED if _line == 0 else X1 - 70.0 + _run * SPEED; train.position = Vector3(x, 0, -1.55 if _line == 0 else NORTH)
		if x > (T1 + 34.0 if _line == 0 else X2 + 42.0): _run = -1.0; train.position.x = -900.0; _wait = randf_range(26.0, 44.0)
	elif stage in [1, 2] and _after < 0.0 and going and p.x > X1 - 2.0 and p.x < X2:
		_wait -= delta; if not _said.has("late_through") and p.x > 33.0: _wait = 0.0
		if _wait <= 0.0: _go(1)
	if _flown >= 0.0 and _flown < 4.0: _flown += delta; _throw_bricks(_flown)
	_tower.rotation.z = lerpf(PI * 0.5 + 0.03, DOWN, _lean)
	# lamps
	var bad := 1.0 if hash(int(_t * 9.0)) % 11 > 3 else 0.12; var near := 0.0 if _run < 0.0 else 1.0
	_on[0] = bad if stage > 0 else 0.0; _on[1] = (1.0 if stage == 0 else 0.0 if p.x < X1 + 1.0 else 1.0) * (0.55 + 0.45 * float(fposmod(_t, 1.6) < 0.9)); _on[2] = near; _on[3] = move_toward(_on[3], 1.0 if stage < 3 else 1.0, dt * 0.5) * (0.96 + 0.04 * sin(_t * 1.7)); _on[4] = move_toward(_on[4], 1.0 if stage > 2 else 0.0, dt * 0.22); _on[5] = (1.0 if hash(int(_t * 7.0)) % 9 > 2 else 0.25) if stage < 1 or _t < 3.0 else maxf(_on[5] - dt * 0.4, 0.0)
	for m: ShaderMaterial in [look, clean]: Real.tell(m, "on2", Vector4(_on[0], _on[1], _on[2], 0.0)); Real.tell(m, "on3", Vector4(_on[3], _on[4], _on[5], 0.0))
	RenderingServer.global_shader_parameter_set("passing", Vector4(train.position.x - 23.0, train.position.x + 23.0, 1.3, train.position.z) if near > 0.0 else Vector4(-900.0, -899.0, 0.0, 0.0))
	for q in _halos: q[0].material_override.set_shader_parameter("strength", (0.40 if q[1] != 3 else 0.10) * _on[q[1]])
	_big_hands(); _look_out(p); _board.visible = _seen.has("")
	# what's said, and where
	if p.x > 34.0 and _run > 1.6 and _line == 1: _once("late_through")
	if p.x > T1 + 1.0 and p.x < X2: _once("late_hall")
	if p.x > 74.0 and p.x < 90.0 and p.y < -2.5 and p.y > -9.0 and absf(p.z + 1.8) < 1.5: _once("late_wreck")
	if p.x > 102.0 and p.y < LOW + 1.0 and stage > 0: _once("late_departed")
	if p.x > X2 + 0.6 and p.x < 147.0 and stage == 2: _once("late_behind")
	if p.x > 161.0: _once("late_same")
	under = "wood" if p.x > X2 + 0.5 and p.x < 147.8 or p.distance_to(CAB) < 3.5 else "tile" if p.x < 19.0 or p.x > 148.0 or (p.y < LOW + 0.3) else "stone"
	if _voices.has("wreck"): _voices.wreck.stream_paused = stage < 1
	# and the last of it
	if stage > 2 and w.seat != null and absf(p.z - END.z) < 1.4 and p.x > 160.0 and _sat < 0.0: _sat = 0.0; main.ui.say("late_6", 1.0)
	if _sat >= 0.0:
		if w.seat == null and _sat < 3.4: _sat = -1.0; doors(1.0, true); return
		var was := _sat; _sat += delta; if was < 3.4 and _sat >= 3.4: w.held = true; main.sound.play("doors", -6.0)
		if _sat > 3.4 and _sat < 5.0: doors(clampf(1.0 - (_sat - 3.6) / 1.2, 0.0, 1.0), true)
		if was < 6.0 and _sat >= 6.0: main.sound.play("train_out", -5.0); finish()
		if _sat > 9.0 and not _left: _left = true; w.held = false; main.home()
var _left := false


func _big_hands() -> void:
	var m := 38.0 - _back + (0.0 if _back <= 0.0 or _back >= 1.0 else 0.12 * sin(_t * 22.0))
	for q in _big: q[0].rotation.x = TAU * ((m / 720.0) if q[1] == 0 else (m / 60.0))
	if not _seen.has("clock"): return
	var jolt := 0.006 * exp(-fmod(_t, 1.0) * 9.0) * sin(fmod(_t, 1.0) * 60.0) if stage < 3 else fmod(_t, 60.0) * -0.02          # (it tries. Once it's been put right it goes)
	for q in _gears: q[0].rotation.x = q[1][2] + (-_back * 0.9 + jolt) * q[1][4]


# ---------------------------------------------------------------- what's drawn

## Which part of it somewhere is in ("": the hall). The same as in tools/bake/late_.py.
static func part_of(p: Vector3) -> String:
	if p.x < X1 + 0.25: return "plat"
	if p.x < T1 - 0.25: return "tun"
	if p.x < X2 + 0.3: return ""
	return "clock" if p.x < 147.75 and p.y > GAL - 0.45 else "end"


func _look_out(p: Vector3) -> void:
	var at := part_of(p); var s := {at: true}; var lookout := func(k: String, yes: bool) -> void: if yes: s[k] = true
	match at:
		"plat": lookout.call("tun", true)
		"tun": lookout.call("plat", p.x < 50.0); lookout.call("", true)
		"": lookout.call("tun", p.x < 100.0); lookout.call("clock", p.x > 128.0 and p.y > GAL - 1.0)
		"clock": lookout.call("", true); lookout.call("end", stage > 2)
		"end": lookout.call("clock", p.x < 166.0)
	if s.keys() == _seen.keys(): return
	var made := not get_tree().get_nodes_in_group("part_plat").is_empty(); if not made and _t < 1.0: return          # (it isn't made yet)
	_seen = s; if not made: return
	for k in PARTS: get_tree().set_group("part_" + k, "visible", s.has(k))
	for n in _nodes: if n is Node3D and not n.is_queued_for_deletion() and not n.get_groups().any(func(g): return String(g).begins_with("part_")): n.visible = s.has("")
	_tower.visible = s.has("") or s.has("tun")


func _exit_tree() -> void: RenderingServer.global_shader_parameter_set("passing", Vector4(-900.0, -899.0, 0.0, 0.0))


# ---------------------------------------------------------------- what's heard

func _voice(n: String, at: Vector3, size: float, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); add_child(p); p.stream = main.sound._file(n); p.position = at; p.unit_size = size; p.volume_db = db; p.max_db = 0.0; p.attenuation_filter_cutoff_hz = 20500.0; if p.stream: p.stream.loop = true
	p.play(); return p


func _sounds() -> void: _voices["wreck"] = _voice("ajar", Vector3(86.0, -4.6, -1.8), 6.0, -3.0); _voices["clock"] = _voice("bigtick", FACE, 12.0, -2.0)


func _once(k: String) -> void: if not _said.has(k): _said[k] = true; main.ui.say(k, 0.6)
func breathed(_n: int) -> void: pass
func allowed(_p: Vector3) -> bool: return true


func goal() -> Array: return ["g_late", stage, 3] if stage < 3 else ["g_late_out"]


func next() -> Array:
	var p: Vector3 = main.walker.position
	if stage == 0: return ["n_lt_points", AT[0] + Vector3(0, 1.0, 0)]
	if stage == 1:
		if p.x < X1: return ["n_lt_wall", Vector3(X1, 0.4, -1.8)]
		if p.x < T1 + 5.0: return ["n_lt_far", Vector3(T1 + 4.0, 0.4, -1.8)]
		if p.y > LOW + 1.0 and p.x < 101.0 and p.distance_to(CAB) > 9.0: return ["n_lt_wreck", Vector3(100.0, LOW + 1.0, 1.8)]
		return ["n_lt_cabin", AT[1] + Vector3(0, 1.0, 0)]
	if stage == 2: return ["n_lt_climb", FOOT + Vector3(0, 1.4, 0)] if p.y < GAL - 1.0 else ["n_lt_clock", AT[2] + Vector3(0, 1.0, 0)]
	return ["n_lt_door", Vector3(147.6, GAL + 1.4, 6.0)] if p.x < 148.0 else ["n_lt_seat", END + Vector3(2.45, 0.8, -1.1)]
