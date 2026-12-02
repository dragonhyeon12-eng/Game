class_name LongChaseZone
extends Zone
## THE LONG CHASE (solitary, another room): one winding corridor, 1200 m of it, made fresh every time, and
## it's behind you the whole way. Through the dream's worst places, one after another: the leisure centre's tiled
## halls (water running along the side), the yellow rooms, the hospital's ward corridor (handrails, the green line),
## the Emporium's arcade (shop windows, somebody standing in some of them). Long straights, sudden turns, things
## fallen across the way (jump), things down at head height (crouch), junk to weave round. What's behind you is the
## rickroll (RickBot): a flat singing picture gliding down the route. Fall behind and it races to catch up; close
## behind it runs just short of your sprint - so any slip and it gains. Three and a half minutes of insane music
## (tools/audio/chase_music.py). The EXIT at the end lets you back (Game.on_disobedience_served). It catches you:
## rickrolled, full screen, and then the chase starts again from the very beginning. No kick. No way out but the EXIT.

const CELL := 6.0
const WALL_H := 2.9
const THICK := 0.24
const GRID := 16
const TARGET := 200                # rooms on the route: 1200 m, a little over three minutes flat out
const GRACE := 3.5                 # seconds before it comes
const W := 3.6                     # the corridor's width (the route is laid on 6 m squares; the corridor runs down their middle)
## The four stretches, in order: what they're made of, what's lying about, the sign as you come into each.
const THEMES := [
	{"name": "THE DEEP  -  LEISURE CENTRE", "wall": Color(0.84, 0.92, 0.95), "wall_s": "tiles_floor", "floor": Color(0.74, 0.84, 0.9),
		"floor_s": "tiles_floor", "ceil": Color(0.86, 0.9, 0.92), "light": Color(0.82, 0.95, 1.0), "step": "wet",
		"junk": Color(0.95, 0.95, 0.95), "decor": ["lifebuoy_post", "wet_floor_sign", "pool_ladder"], "sign": Color(0.25, 0.65, 0.95)},
	{"name": "THE BACKROOMS", "wall": Color(0.84, 0.74, 0.4), "wall_s": "wallpaper", "floor": Color(0.42, 0.36, 0.19),
		"floor_s": "carpet", "ceil": Color(0.8, 0.77, 0.58), "light": Color(1.0, 0.95, 0.78), "step": "carpet",
		"junk": Color(0.42, 0.43, 0.42), "decor": ["office_chair", "filing_cabinet", "water_cooler"], "sign": Color(0.9, 0.8, 0.3)},
	{"name": "THE QUIET  -  WARD CORRIDOR", "wall": Color(0.76, 0.85, 0.79), "wall_s": "plaster", "floor": Color(0.8, 0.82, 0.8),
		"floor_s": "tiles_floor", "ceil": Color(0.88, 0.9, 0.88), "light": Color(0.88, 1.0, 0.94), "step": "concrete",
		"junk": Color(0.85, 0.87, 0.86), "decor": ["wheelchair", "iv_stand", "stretcher"], "sign": Color(0.2, 0.7, 0.45)},
	{"name": "THE EMPORIUM", "wall": Color(0.93, 0.91, 0.87), "wall_s": "plain@0.45", "floor": Color(0.86, 0.85, 0.82),
		"floor_s": "tiles_floor", "ceil": Color(0.82, 0.8, 0.76), "light": Color(1.0, 0.92, 0.82), "step": "concrete",
		"junk": Color(0.6, 0.58, 0.55), "decor": ["planter_round", "bench", "mall_directory"], "sign": Color(1.0, 0.4, 0.7)},
]
const ALARM := Color(1.0, 0.07, 0.04)
var _alarms: Array[OmniLight3D] = []
var _alarm: ShaderMaterial
var _water: ShaderMaterial
var _env: Environment
const SPREAD := 0.025              # the rainbow: turns of the colour wheel per metre...
const TURN := 0.3                  # ...and per second (round and round, down the corridor)


## The colour of the lights at `p` right now (the same formula as rainbow_panel.gdshader).
func rainbow_at(p: Vector3, sat := 1.0, val := 1.0) -> Color:
	return Color.from_hsv(fposmod((p.x + p.z) * SPREAD - _t * TURN, 1.0), sat, val)


## The pool water: black, with the lights lying on it in streaks.
func _water_mat() -> ShaderMaterial:
	if _water == null:
		_water = ShaderMaterial.new()
		_water.shader = preload("res://scripts/world/black_water.gdshader")
		_water.set_shader_parameter("spread", SPREAD)
	return _water


## One material for every panel, so the whole corridor blares as one - in a rainbow that runs round and round.
func _alarm_mat() -> ShaderMaterial:
	if _alarm == null:
		_alarm = ShaderMaterial.new()
		_alarm.shader = preload("res://scripts/world/rainbow_panel.gdshader")
		_alarm.set_shader_parameter("spread", SPREAD)
	return _alarm


## The blare: two hard pulses a beat and a half apart, over and over (a slow swell in epilepsy-safe mode).
func _blare() -> void:
	var k := 0.0
	if Settings.flashing_ok():
		var ph := fmod(_t * 1.35, 1.0)
		k = 1.0 if ph < 0.16 or (ph > 0.32 and ph < 0.48) else 0.12
	else:
		k = 0.55 + 0.35 * sin(_t * 2.2)
	var phase := _t * TURN
	if _alarm:
		_alarm.set_shader_parameter("energy", 0.4 + 3.4 * k)
		_alarm.set_shader_parameter("phase", phase)
	for l in _alarms:
		l.light_energy = 0.25 + 1.6 * k
		l.light_color = rainbow_at(l.global_position)
	if _water:
		_water.set_shader_parameter("blare", 0.25 + 0.75 * k)
		_water.set_shader_parameter("phase", phase)
	if _env and Game.player:
		# the air takes the colour of the lights where you are
		var here := Game.player.global_position
		_env.ambient_light_color = rainbow_at(here, 0.65, 0.75)
		_env.fog_light_color = rainbow_at(here, 0.9, 0.35)
		_env.background_color = rainbow_at(here, 1.0, 0.05)


const NEON := ["SALE", "EVERYB DY", "FOREVER YOUNG", "SMILE +", "PERFECT FIT", "ALWAYS OPEN", "GIFTS FOR YOU", "LOST & FOUND"]

var path: Array[Vector2i] = []
var _index := {}                   # cell -> index on the route
var _hazards := {}                 # index -> kind ("hurdle", "beam", "weave")
var _chaser: RickBot
var _st_idx := 0                   # how far along the route it has got
var _t := 0.0
var _running := false
var _done := false
var _told := {}
var no_catch := false              # (tests)
var rolls := 0                     # times it's had you (and started you over)


func zone_id() -> String: return "dis_chase"
func is_nightmare() -> bool: return false     # (no dying of fright: here only being caught ends it)
func fear_floor() -> float: return 20.0
func fear_decay() -> float: return 1.0
func floor_surface() -> String: return "carpet"
func walk_speed() -> float: return 3.0
func sprint_speed() -> float: return 6.2      # running for your life
func run_shake() -> float: return 1.0 if _running and not _done else 0.0
func range_limited() -> bool: return true


## Which stretch the i-th room is in (0 pools, 1 Backrooms, 2 hospital, 3 mall).
func theme_of(i: int) -> int:
	return clampi(i * THEMES.size() / maxi(path.size(), 1), 0, THEMES.size() - 1)


func surface_at(p: Vector3) -> String:
	var i: int = _index.get(cell_at(p), -1)
	return String(THEMES[theme_of(i)].step) if i >= 0 else "carpet"


func cell_center(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, 0.0, (c.y + 0.5) * CELL)


func cell_at(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func player_start() -> Transform3D:
	var a := cell_center(path[2])
	var b := cell_center(path[3])
	return Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), a + Vector3(0, 0.05, 0))


## The route: a self-avoiding walk over the grid that steers away from dead ends (fewest ways on next, as a knight's
## tour does), likes to keep going straight for a while, and is tried again until it's long enough.
func _plan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var best: Array[Vector2i] = []
	for attempt in 80:
		var seen := {}
		var cur := Vector2i(0, rng.randi_range(0, GRID - 1))
		var p: Array[Vector2i] = [cur]
		seen[cur] = true
		var last_dir := Vector2i(1, 0)
		while true:
			var opts := []
			for d in dirs:
				var n: Vector2i = cur + d
				if n.x < 0 or n.y < 0 or n.x >= GRID or n.y >= GRID or seen.has(n):
					continue
				var onward := 0
				for d2 in dirs:
					var m: Vector2i = n + d2
					if m.x >= 0 and m.y >= 0 and m.x < GRID and m.y < GRID and not seen.has(m):
						onward += 1
				var score := float(onward) + (0.0 if d == last_dir else 0.9) + rng.randf() * 1.6
				opts.append([score, n, d])
			if opts.is_empty():
				break
			opts.sort_custom(func(a, b): return a[0] < b[0])
			cur = opts[0][1]
			last_dir = opts[0][2]
			seen[cur] = true
			p.append(cur)
		if p.size() > best.size():
			best = p
		if best.size() >= TARGET:
			break
	path = best.slice(0, TARGET)
	for i in path.size():
		_index[path[i]] = i


func build() -> void:
	_plan()
	_plan_hazards()
	var mannequins := 0
	for i in path.size():
		var th: Dictionary = THEMES[theme_of(i)]
		var c := path[i]
		var cc := cell_center(c)
		box(cc + Vector3(0, -0.05, 0), Vector3(CELL, 0.1, CELL), th.floor, true, 0.0, th.floor_s)
		box(cc + Vector3(0, WALL_H + 0.05, 0), Vector3(CELL, 0.1, CELL), th.ceil, true, 0.0, "tiles_ceiling")
		var prev: Vector2i = path[i - 1] if i > 0 else Vector2i(-999, -999)
		var nxt: Vector2i = path[i + 1] if i < path.size() - 1 else Vector2i(-999, -999)
		_corridor(cc, c, prev, nxt, th)
		# the lights: every one of them red, and blaring - a panel in every stretch, a lamp in every third
		var panel := part("box", cc + Vector3(0, WALL_H - 0.01, 0), Vector3(1.2, 0.02, 0.6), ALARM, null, Vector3.ZERO, 1.0)
		panel.material_override = _alarm_mat()
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i % 3 == 0:
			_alarms.append(omni(cc + Vector3(0, WALL_H - 0.4, 0), ALARM, 1.2, 10.0, false))
		# coming into a new stretch: its sign across the corridor
		if i > 0 and theme_of(i) != theme_of(i - 1) or i == 3:
			_sign(i, th)
		# straights: what each place has along its walls
		if i > 0 and i < path.size() - 1 and not _hazards.has(i) and nxt - c == c - prev:
			mannequins += _dress(i, th, mannequins)
	for i in _hazards:
		_hazard(i, _hazards[i])
	_exit()
	var env := make_env(Color(0.75, 0.16, 0.12), 0.35)          # (the air takes the lights' colour: _blare)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.0, 0.0)
	env.fog_enabled = true
	env.fog_light_color = Color(0.35, 0.03, 0.02)
	env.fog_density = 0.018
	_env = env
	environment(env)
	ambient("hum", cell_center(path[0]) + Vector3(0, 2, 0), false, -16.0)
	_chaser = RickBot.new()
	add_child(_chaser)
	_chaser.global_position = cell_center(path[0])


## One square of the route: the corridor (W wide) runs from each open side to the middle; everything else is wall.
func _corridor(cc: Vector3, c: Vector2i, prev: Vector2i, nxt: Vector2i, th: Dictionary) -> void:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var D := Vector3(d.x, 0, d.y)
		var P := Vector3(-d.y, 0, d.x)
		var open: bool = c + d == prev or c + d == nxt
		if open:
			# the arm out to that side: a wall down each side of it
			var ln := CELL * 0.5 - W * 0.5
			for s in [-1.0, 1.0]:
				var at: Vector3 = cc + D * (W * 0.5 + ln * 0.5) + P * s * (W * 0.5 + THICK * 0.5) + Vector3(0, WALL_H * 0.5, 0)
				box(at, Vector3(ln, WALL_H, THICK) if d.x != 0 else Vector3(THICK, WALL_H, ln), th.wall, true, 0.0, th.wall_s)
		else:
			var at := cc + D * (W * 0.5 + THICK * 0.5) + Vector3(0, WALL_H * 0.5, 0)
			box(at, Vector3(THICK, WALL_H, W + THICK * 2.0) if d.x != 0 else Vector3(W + THICK * 2.0, WALL_H, THICK), th.wall, true, 0.0, th.wall_s)


## A sign across the corridor where a stretch begins.
func _sign(i: int, th: Dictionary) -> void:
	var cc := cell_center(path[i])
	var d := path[mini(i + 1, path.size() - 1)] - path[i]
	var fwd := Vector3(d.x, 0, d.y)
	var at := cc - fwd * 1.2 + Vector3(0, WALL_H - 0.45, 0)
	part("box", at, (Vector3(0.06, 0.5, W - 0.2) if d.x != 0 else Vector3(W - 0.2, 0.5, 0.06)), Color(0.08, 0.08, 0.09), null, Vector3.ZERO, 0.0, "metal")
	label(at - fwd * 0.05, rad_to_deg(atan2(-fwd.x, -fwd.z)), String(th.name), 0.075, th.sign, true)


## The straights: water down the side of the pool halls, a handrail and the green line in the hospital, shop windows
## in the arcade (and somebody standing in front of one now and then), and things left by the walls. Returns how many
## figures it stood there.
func _dress(i: int, th: Dictionary, figures: int) -> int:
	var cc := cell_center(path[i])
	var d := path[i + 1] - path[i]
	var D := Vector3(d.x, 0, d.y)
	var P := Vector3(-d.y, 0, d.x)
	var x_along := d.x != 0
	var side := 1.0 if i % 2 == 0 else -1.0
	var stood := 0
	match theme_of(i):
		0:
			# a channel of black water along the wall (the alarm lying red on it), and a lane-line tile stripe
			var ch := part("box", cc + P * side * (W * 0.5 - 0.5) + Vector3(0, 0.012, 0), (Vector3(CELL, 0.02, 1.0) if x_along else Vector3(1.0, 0.02, CELL)),
				Color.BLACK)
			ch.material_override = _water_mat()
			part("box", cc + Vector3(0, 0.006, 0), (Vector3(CELL, 0.01, 0.12) if x_along else Vector3(0.12, 0.01, CELL)), Color(0.15, 0.3, 0.6))
		2:
			part("box", cc + Vector3(0, 0.006, 0), (Vector3(CELL, 0.01, 0.1) if x_along else Vector3(0.1, 0.01, CELL)), Color(0.2, 0.7, 0.4), null, Vector3.ZERO, 0.4)
			for s in [-1.0, 1.0]:
				part("box", cc + P * s * (W * 0.5 - 0.05) + Vector3(0, 0.9, 0), (Vector3(CELL, 0.06, 0.08) if x_along else Vector3(0.08, 0.06, CELL)),
					Color(0.85, 0.85, 0.82), null, Vector3.ZERO, 0.0, "metal")
		3:
			# a shop window in the wall: lit glass, a neon name over it
			var win := cc + P * side * (W * 0.5 - 0.02) + Vector3(0, 1.4, 0)
			part("box", win, (Vector3(3.6, 1.8, 0.04) if x_along else Vector3(0.04, 1.8, 3.6)), Color(0.22, 0.24, 0.27), null, Vector3.ZERO, 0.0, "glass")   # (dark: the power's on alarm)
			label(win + Vector3(0, 1.2, 0) - P * side * 0.03, rad_to_deg(atan2(-P.x * side, -P.z * side)), NEON[i % NEON.size()], 0.12, th.sign, true)
			if figures < 10 and i % 3 == 0:
				var m := Mannequin.new()
				add_child(m)
				m.build(Color(0.9, 0.86, 0.8), 1 + i % 2, 1.0)
				m.global_position = cc + P * side * (W * 0.5 - 0.45)
				m.face_toward(cc)
				m.set_pose(["stand", "hip", "point", "wave", "twist"][i % 5])
				stood = 1
	if i % 2 == 0 and theme_of(i) != 3:
		var decor: Array = th.decor
		var slot: String = decor[(i / 2) % decor.size()]
		prop(slot, cc + P * -side * (W * 0.5 - 0.4) + D * 1.2, rad_to_deg(atan2(P.x * side, P.z * side)))
	return stood


## Hazards on straight stretches, every few rooms: jump, crouch, weave - in a shuffled rotation.
func _plan_hazards() -> void:
	var kinds := ["hurdle", "beam", "weave", "hurdle", "weave", "beam"]
	var k := 0
	var last := 0
	for i in range(6, path.size() - 4):
		if i - last < 4:
			continue
		if path[i] - path[i - 1] != path[i + 1] - path[i]:
			continue
		_hazards[i] = kinds[k % kinds.size()]
		k += 1
		last = i


func _hazard(i: int, kind: String) -> void:
	var th: Dictionary = THEMES[theme_of(i)]
	var c := cell_center(path[i])
	var d := path[i + 1] - path[i]
	var along := Vector3(d.x, 0, d.y)
	var across := Vector3(-along.z, 0, along.x)
	var x_along := d.x != 0
	match kind:
		"hurdle":
			# a desk and a cabinet, toppled across the whole way: over them
			var sz := Vector3(0.5, 0.45, W) if x_along else Vector3(W, 0.45, 0.5)
			solid_box(c + Vector3(0, 0.225, 0), sz, th.junk, null, "metal")
			part("box", c + Vector3(0, 0.5, 0) + along * 0.1, (Vector3(0.7, 0.08, W - 0.3) if x_along else Vector3(W - 0.3, 0.08, 0.7)),
				th.junk.darkened(0.2), null, Vector3(0, 0, 6) if x_along else Vector3(6, 0, 0), 0.0, "wood")
		"beam":
			# a wall section down across the way at head height: under it
			var sz := Vector3(0.5, WALL_H - 1.2, W) if x_along else Vector3(W, WALL_H - 1.2, 0.5)
			solid_box(c + Vector3(0, 1.2 + (WALL_H - 1.2) * 0.5, 0), sz, (th.wall as Color).darkened(0.15), null, th.wall_s)
			part("box", c + Vector3(0, 1.16, 0), (Vector3(0.55, 0.08, W - 0.1) if x_along else Vector3(W - 0.1, 0.08, 0.55)),
				Color(0.85, 0.82, 0.74), null, Vector3.ZERO, 0.0, "concrete")
		"weave":
			# junk heaped on one side, then the other
			for j in 2:
				var sgn := 1.0 if j == 0 else -1.0
				var at := c + along * (-1.4 if j == 0 else 1.4) + across * sgn * (W * 0.5 - 0.85)
				var sz := Vector3(0.9, 1.2, 1.7) if x_along else Vector3(1.7, 1.2, 0.9)
				solid_box(at + Vector3(0, 0.6, 0), sz, th.junk, null, "metal")


func _exit() -> void:
	var last := path[path.size() - 1]
	var c := cell_center(last)
	var d := last - path[path.size() - 2]
	var fwd := Vector3(d.x, 0, d.y)
	var door_at := c + fwd * (CELL * 0.5 - 0.15)
	door_at = c + fwd * (W * 0.5 - 0.05)
	part("box", door_at + Vector3(0, 1.1, 0), (Vector3(0.1, 2.2, 1.3) if d.x != 0 else Vector3(1.3, 2.2, 0.1)), Color(0.3, 0.32, 0.3), null, Vector3.ZERO, 0.0, "metal")
	var sign := part("box", door_at + Vector3(0, 2.5, 0) - fwd * 0.05, (Vector3(0.05, 0.25, 0.9) if d.x != 0 else Vector3(0.9, 0.25, 0.05)),
		Color(0.1, 0.9, 0.3), null, Vector3.ZERO, 3.0)
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label(door_at + Vector3(0, 2.5, 0) - fwd * 0.09, rad_to_deg(atan2(-fwd.x, -fwd.z)), "EXIT", 0.09, Color(1, 1, 1), true)
	omni(door_at - fwd * 0.6 + Vector3(0, 2.2, 0), Color(0.3, 1.0, 0.45), 1.2, 7.0, false)
	trigger(c + Vector3(0, 1.2, 0) + fwd * 0.6, Vector3(2.5, 2.4, 2.5), func(): _escaped())


func on_player_entered(_from_save: bool) -> void:
	_t = 0.0
	Game.player.crouch_speed = 5.2        # (a chase lets you scramble under things faster: as fast as it, close behind)
	Game.hud.show_thought("...Tiles. Water. A corridor going on and on. And something singing, right behind me. RUN.", 3.0)


func _process(delta: float) -> void:
	if Game.player == null:
		return
	_t += delta
	_blare()
	if _roll_pic:
		_roll_t += delta
		_roll_pic.region = RickBot.frame_rect(RickBot.frame_at(_roll_t))
	if _done:
		return
	var pl: Player = Game.player
	var p := pl.global_position
	if not _running:
		if _t >= GRACE and not Game.in_sequence:
			_running = true
			Sfx.play_music("punishment", 0.2)
			Sfx.stinger("screech", -2.0)
			_pant(true)
		return
	if Game.in_sequence:
		return
	var my: int = _index.get(cell_at(p), -1)
	var me := _chaser.global_position
	var st_cell: int = _index.get(cell_at(me), _st_idx)
	_st_idx = maxi(_st_idx, st_cell)
	# along the route; within a room of you, straight at you
	var target := p
	if my < 0 or my - _st_idx > 1:
		var nxt := mini(_st_idx + 1, path.size() - 1)
		target = cell_center(path[nxt])
		if Vector2(me.x - target.x, me.z - target.z).length() < 1.0:
			_st_idx = nxt
	var gap := float(my - _st_idx) if my >= 0 else 3.0
	var d := me.distance_to(p)
	var spd := 9.5 if gap >= 4.0 else (6.6 if gap >= 2.0 else 5.2)     # (close: short of your 6.2 sprint - a slip at a corner or a hazard and it gains)
	_chaser.move_to(target, spd, delta)
	_chaser.scramble = true
	# hints, the first time each kind comes up
	if my >= 0:
		for k in range(my + 1, mini(my + 3, path.size())):
			var kind: String = _hazards.get(k, "")
			if kind != "" and not _told.has(kind) and cell_center(path[k]).distance_to(p) < 9.0:
				_told[kind] = true
				Game.hud.show_thought({"hurdle": "Over it - JUMP!", "beam": "Under it - CROUCH!", "weave": "Round it - left, right!"}[kind], 2.0)
	pl.dread.add_fear(delta * (8.0 if d < 8.0 else 2.0), "it's right behind you")
	if d < 1.2 and not no_catch:
		_caught()


## It has you: the rickroll, full screen, the whole song - and then you're back at the very start, and it's behind
## you again. (Pause it and it waits for you.)
func _caught() -> void:
	_done = true
	rolls += 1
	_chaser.speed = 0.0
	_pant(false)
	Sfx.stop_music(0.05)
	Game.in_sequence = true
	Game.set_mode("cinematic")
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var pic := TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = RickBot.SHEET
	at.region = RickBot.frame_rect(0)
	pic.texture = at
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	layer.add_child(pic)
	var song := AudioStreamPlayer.new()
	song.stream = Sfx.streams.get("rickroll")
	song.volume_db = 0.0
	layer.add_child(song)
	_roll_t = 0.0
	_roll_pic = at
	var length := song.stream.get_length() if song.stream else 7.6
	song.play()
	while _roll_t < length + 0.3:        # (_process runs the clock, so a pause holds it)
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_roll_pic = null
	layer.queue_free()
	_restart()


## Ragged breathing, fast, while it's after you.
func _pant(on: bool) -> void:
	if on and _panting == null:
		_panting = Sfx.make_loop("breath", false, -7.0) as AudioStreamPlayer
		if _panting:
			_panting.pitch_scale = 1.55
			add_child(_panting)
	elif not on and _panting:
		_panting.queue_free()
		_panting = null


var _panting: AudioStreamPlayer
var _roll_t := 0.0
var _roll_pic: AtlasTexture


## Back to the very start: you at the beginning of the corridor, it right behind, the music from the top.
func _restart() -> void:
	Game.player.teleport(player_start())
	Game.player.dread.set_values(20.0, 100.0)
	_chaser.global_position = cell_center(path[0])
	_chaser.speed = 0.0
	_st_idx = 0
	_t = 0.0
	_running = false
	_done = false
	Game.in_sequence = false
	Game.set_mode("game")
	Game.hud.show_thought("...No. NO. The start again. It's still singing.", 3.0)


func _escaped() -> void:
	if _done:
		return
	_done = true
	_pant(false)
	_chaser.speed = 0.0
	Sfx.play("thud", 4.0, 0.6)
	Sfx.stop_music(1.5)
	Game.hud.show_thought("The door - through, SHUT IT- ...it hit the other side. And stopped.", 3.0)
	Game.on_disobedience_served()


func _exit_tree() -> void:
	if Game.player:
		Game.player.crouch_speed = 1.8


## (tests) the route as waypoints, with what to do at each hazard: [point, action] ("", "jump", "crouch", "stand").
func waypoints() -> Array:
	var out := []
	for i in path.size():
		var c := cell_center(path[i])
		if not _hazards.has(i):
			out.append([c, ""])
			continue
		var d := path[i + 1] - path[i]
		var along := Vector3(d.x, 0, d.y)
		var across := Vector3(-along.z, 0, along.x)
		match String(_hazards[i]):
			"hurdle":
				out.append([c - along * 1.1, "jump"])
				out.append([c + along * 1.2, ""])
			"beam":
				out.append([c - along * 0.9, "crouch"])
				out.append([c + along * 1.1, "stand"])
			"weave":
				out.append([c - along * 2.4, ""])
				out.append([c - along * 1.4 - across * 0.95, ""])
				out.append([c, ""])
				out.append([c + along * 1.4 + across * 0.95, ""])
	return out
