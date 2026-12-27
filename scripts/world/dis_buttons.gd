class_name ButtonsZone
extends Zone
## THE BUTTONS (solitary, another room): white, low and bright, and a hundred red buttons - on the floor, up the
## walls, across the ceiling. One of them lets you out. Every other one is a mistake, and it lets you know: a
## meme, loud, from somewhere. A counter on the wall keeps score. After forty mistakes the right one starts,
## very faintly, to glow (mercy). Press it and a door opens in the wall: through it, back to where you were
## (Game.on_disobedience_served).

const HALF := 5.0            # the room: x, z -5..5
const HGT := 2.7
const COUNT := 100
const MIN_GAP := 0.85
const MEMES := ["plush_auuugh", "plush_cena", "plush_raaar", "plush_no_stop", "plush_good_boy", "plush_outro",
	"plush_spiderman", "plush_credits", "plush_ak47", "peppa_boosted", "moscow_missile"]
const MERCY := 40
const DOOR := Vector3(0, 0, -HALF)

var _buttons: Array = []     # {cap, base, pos, normal, pressed}
var _right := -1
var _wrong := 0
var _counter: Label3D
var _playing: Array[AudioStreamPlayer] = []
var _last_meme := ""
var _door_panel: MeshInstance3D
var _door_block: StaticBody3D
var _out := false
var _gone := false
var _t := 0.0
var _cap_mat: StandardMaterial3D
var _dead_mat: StandardMaterial3D


func has_dust() -> bool: return false
func age() -> float: return 0.2
func zone_id() -> String: return "dis_buttons"
func floor_surface() -> String: return "tiles_floor"
func fear_gain() -> float: return 0.1
func fear_decay() -> float: return 6.0
func walk_speed() -> float: return 2.4
func sprint_speed() -> float: return 3.6
func range_limited() -> bool: return false


func player_start() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0.05, 3.6))       # facing the far wall (-z), where the door will be


func build() -> void:
	var white := Color(0.97, 0.97, 0.97)
	box(Vector3(0, -0.1, 0), Vector3(HALF * 2.0 + 0.4, 0.2, HALF * 2.0 + 0.4), white, true, 0.0, "tiles_floor")
	box(Vector3(0, HGT + 0.1, 0), Vector3(HALF * 2.0 + 0.4, 0.2, HALF * 2.0 + 0.4), white, true, 0.0, "plain@0.6")
	for s in [-1.0, 1.0]:
		box(Vector3(s * (HALF + 0.1), HGT * 0.5, 0), Vector3(0.2, HGT, HALF * 2.0 + 0.4), white, true, 0.0, "plain@0.45")
	box(Vector3(0, HGT * 0.5, HALF + 0.1), Vector3(HALF * 2.0, HGT, 0.2), white, true, 0.0, "plain@0.45")
	# the far wall, with the door in it that isn't there yet (a seam you can only just see)
	box(Vector3(-HALF * 0.5 - 0.3, HGT * 0.5, -HALF - 0.1), Vector3(HALF - 0.6, HGT, 0.2), white, true, 0.0, "plain@0.45")
	box(Vector3(HALF * 0.5 + 0.3, HGT * 0.5, -HALF - 0.1), Vector3(HALF - 0.6, HGT, 0.2), white, true, 0.0, "plain@0.45")
	box(Vector3(0, 2.25 + (HGT - 2.25) * 0.5, -HALF - 0.1), Vector3(1.2, HGT - 2.25, 0.2), white, true, 0.0, "plain@0.45")
	_door_block = solid_box(Vector3(0, 1.125, -HALF - 0.1), Vector3(1.2, 2.25, 0.2), Color(0.95, 0.95, 0.95))
	_door_panel = _door_block.get_child(1) as MeshInstance3D
	label(Vector3(0, 2.4, -HALF + 0.02), 0.0, "PRESS THE RIGHT ONE.", 0.09, Color(0.55, 0.05, 0.05), false)
	_counter = label(Vector3(-HALF + 0.02, 2.2, 0), 90.0, "WRONG: 0", 0.12, Color(0.55, 0.05, 0.05), false)
	# light: everywhere, from nowhere
	var env := make_env(Color(1, 1, 1), 1.1)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(1, 1, 1)
	env.glow_intensity = 0.4
	environment(env)
	omni(Vector3(0, HGT - 0.3, 0), Color(1, 1, 1), 0.6, 9.0, false)
	ambient("hum", Vector3(0, 2, 0), false, -22.0)
	_cap_mat = Shapes.material(Color(0.85, 0.05, 0.04), 0.35, 0.35)
	_dead_mat = Shapes.material(Color(0.3, 0.05, 0.05), 0.6)
	_place_buttons()


## A hundred, spread over the six faces by area (a third each on floor, ceiling and walls), never too close.
func _place_buttons() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var spots: Array = []      # [pos, normal]
	var faces := [["floor", 34], ["ceiling", 33], ["walls", 33]]
	for f in faces:
		var placed := 0
		var tries := 0
		while placed < f[1] and tries < 5000:
			tries += 1
			var p := Vector3.ZERO
			var nrm := Vector3.UP
			match f[0]:
				"floor":
					p = Vector3(rng.randf_range(-HALF + 0.4, HALF - 0.4), 0.0, rng.randf_range(-HALF + 0.4, HALF - 0.4))
					if Vector2(p.x, p.z - 3.6).length() < 1.0:
						continue          # (not under your feet as you arrive)
				"ceiling":
					p = Vector3(rng.randf_range(-HALF + 0.4, HALF - 0.4), HGT, rng.randf_range(-HALF + 0.4, HALF - 0.4))
					nrm = Vector3.DOWN
				"walls":
					var w := rng.randi_range(0, 3)
					var along := rng.randf_range(-HALF + 0.4, HALF - 0.4)
					var y := rng.randf_range(0.35, HGT - 0.35)
					var walls := [[Vector3(-HALF, y, along), Vector3.RIGHT], [Vector3(HALF, y, along), Vector3.LEFT],
						[Vector3(along, y, HALF), Vector3.FORWARD], [Vector3(along, y, -HALF), Vector3.BACK]]
					p = walls[w][0]
					nrm = walls[w][1]
					if w == 3 and absf(along) < 0.9:
						continue          # (not on the door)
			var crowded := false
			for s in spots:
				if (s[0] as Vector3).distance_to(p) < MIN_GAP:
					crowded = true
					break
			if crowded:
				continue
			spots.append([p, nrm])
			placed += 1
	for i in spots.size():
		_button(i, spots[i][0], spots[i][1])
	# the right one: anywhere, but not within reach of where you start
	var far := []
	for i in _buttons.size():
		if (_buttons[i].pos as Vector3).distance_to(Vector3(0, 1.0, 3.6)) > 3.0:
			far.append(i)
	_right = far.pick_random() if not far.is_empty() else 0


func _button(i: int, p: Vector3, nrm: Vector3) -> void:
	var rot := Vector3.ZERO
	if nrm == Vector3.DOWN:
		rot = Vector3(180, 0, 0)
	elif nrm == Vector3.RIGHT:
		rot = Vector3(0, 0, -90)
	elif nrm == Vector3.LEFT:
		rot = Vector3(0, 0, 90)
	elif nrm == Vector3.BACK:
		rot = Vector3(90, 0, 0)
	elif nrm == Vector3.FORWARD:
		rot = Vector3(-90, 0, 0)
	var base := part("cylinder", p + nrm * 0.015, Vector3(0.24, 0.03, 0.24), Color(0.8, 0.8, 0.82), null, rot, 0.0, "metal")
	var cap := part("cylinder", p + nrm * 0.055, Vector3(0.16, 0.06, 0.16), Color(0.85, 0.05, 0.04), null, rot)
	cap.material_override = _cap_mat
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_buttons.append({"cap": cap, "base": base, "pos": p, "normal": nrm, "pressed": false})
	interactable(p + nrm * 0.08, Vector3(0.3, 0.3, 0.3), func(): return "Press the button",
		func(): press(i), func(): return not _buttons[i].pressed and not _out)


func press(i: int) -> void:
	var b: Dictionary = _buttons[i]
	if b.pressed or _out:
		return
	b.pressed = true
	var cap: MeshInstance3D = b.cap
	create_tween().tween_property(cap, "position", cap.position - (b.normal as Vector3) * 0.035, 0.08)
	Sfx.play("switch", -2.0, 1.5)
	if i == _right:
		_escape()
		return
	cap.material_override = _dead_mat
	_wrong += 1
	_counter.text = "WRONG: %d" % _wrong
	_meme()
	var lines := {1: "...Okay. Not that one.", 10: "Ten. TEN.", 25: "This is a hundred buttons. This is a HUNDRED buttons.",
		MERCY: "...Is one of them glowing? A bit? Maybe?", 60: "I hate this room.", 90: "There's barely any left. It HAS to be one of these."}
	if lines.has(_wrong):
		Game.hud.show_thought(lines[_wrong], 3.0)


## One of the memes, on a player of its own, at the same time as whatever's still going (at most three at once:
## the oldest stops).
func _meme() -> void:
	var pick: Array = MEMES.filter(func(m): return m != _last_meme and Sfx.streams.has(m))
	if pick.is_empty():
		return
	_last_meme = pick.pick_random()
	_playing = _playing.filter(func(p): return is_instance_valid(p))
	while _playing.size() >= 3:
		var old: AudioStreamPlayer = _playing.pop_front()
		old.queue_free()
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.streams[_last_meme]
	p.volume_db = -5.0
	p.bus = "Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	_playing.append(p)


func _escape() -> void:
	_out = true
	for p in _playing:
		if is_instance_valid(p):
			p.queue_free()
	_playing.clear()
	Sfx.play("ding", 0.0, 1.0)
	Sfx.play("chime", -2.0, 0.8)
	for b in _buttons:
		if not b.pressed:
			(b.cap as MeshInstance3D).material_override = _dead_mat
	var right: MeshInstance3D = _buttons[_right].cap
	right.material_override = Shapes.material(Color(0.2, 1.0, 0.3), 0.3, 2.5)
	_counter.text = "WRONG: %d\nRIGHT: 1" % _wrong
	Game.hud.show_thought("That one. ...Of course it was that one." if _wrong > 0 else "First try. ...Nobody will ever believe this.", 3.0)
	# the door: the seam opens, light pours through - and you're let go (walk through it, or just wait)
	var glow := part("box", DOOR + Vector3(0, 1.1, -0.35), Vector3(1.2, 2.2, 0.05), Color(1, 1, 1), null, Vector3.ZERO, 4.0)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(_door_block, "position:x", _door_block.position.x - 1.25, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(1.4)
	tw.tween_callback(_let_go)
	interactable(DOOR + Vector3(0, 1.1, 0.25), Vector3(1.2, 2.2, 0.5), func(): return "Leave",
		func(): _let_go(), func(): return _out and not Game.in_sequence)
	trigger(DOOR + Vector3(0, 1.1, 0.1), Vector3(1.4, 2.2, 0.8), func(): _let_go())


## Back to where you were (once).
func _let_go() -> void:
	if _gone or not is_inside_tree():
		return
	_gone = true
	Game.on_disobedience_served()


func _process(delta: float) -> void:
	_t += delta
	if _out or _right < 0:
		return
	if _wrong >= MERCY:
		var k := 0.5 + 0.5 * sin(_t * 3.0)
		var cap: MeshInstance3D = _buttons[_right].cap
		if cap.material_override == _cap_mat:
			cap.material_override = _cap_mat.duplicate()
		(cap.material_override as StandardMaterial3D).emission_energy_multiplier = 0.35 + 1.1 * k


## (tests) Which one it is.
func right_button() -> int:
	return _right
