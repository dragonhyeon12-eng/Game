extends Node3D
## Solitary's other rooms. THE BUTTONS: a hundred of them on the floor, walls and ceiling; wrong ones go dark and
## set off a meme; the right one opens a door, and through it you're let back. THE LONG CHASE: the route walked
## (and jumped, and crawled) end to end at a sprint with it behind you all the way, three minutes and more, to the
## EXIT; and stopping, to be caught: rickrolled (full screen, the song) and started over, not kicked. Its pause
## menu: the lyrics, ESC goes nowhere, and it resumes itself. And sent away again, it's a different room.
##   godot --headless --path . res://tests/punishment_test.tscn [-- buttons|chase]

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.boot(self)
	_run.call_deferred()


func wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _sent(room: String) -> void:
	Game.punishment_only = room
	Game.start_at("city")
	await wait(1.5)
	Game.disobey("test")
	var t := 0.0
	while (Game.zone_type != room or Game.in_sequence) and t < 20.0:
		await wait(0.25)
		t += 0.25


func _run() -> void:
	await wait(1.0)
	var only := Array(OS.get_cmdline_user_args())
	if only.is_empty() or only.has("buttons"):
		await _buttons()
	if only.is_empty() or only.has("chase"):
		await _chase()
	if only.is_empty():
		# never the same room twice running
		Game.punishment_only = ""
		Game._last_punishment = "dis_chase"
		var seen := {}
		for k in 6:
			var r: String = Game.PUNISHMENTS.filter(func(x): return x != Game._last_punishment).pick_random()
			seen[r] = true
			check(r != Game._last_punishment, "pick %d: %s, not %s again" % [k, r, Game._last_punishment])
			Game._last_punishment = r
	print("PUNISHMENT TEST PASSED" if failures == 0 else "PUNISHMENT TEST FAILED (%d)" % failures)
	get_tree().quit(failures)


func _buttons() -> void:
	print("== THE BUTTONS")
	await _sent("dis_buttons")
	var z := Game.zone as ButtonsZone
	check(z != null, "sent to the room of buttons")
	if z == null:
		return
	var n := z._buttons.size()
	var on := {"floor": 0, "ceiling": 0, "walls": 0}
	for b in z._buttons:
		var nrm: Vector3 = b.normal
		on["floor" if nrm == Vector3.UP else ("ceiling" if nrm == Vector3.DOWN else "walls")] += 1
	check(n == 100, "a hundred buttons (%d)" % n)
	check(on.floor > 25 and on.ceiling > 25 and on.walls > 25, "on the floor, the ceiling and the walls (%s)" % on)
	# wrong ones
	var wrong := []
	for i in n:
		if i != z.right_button():
			wrong.append(i)
		if wrong.size() >= 3:
			break
	for i in wrong:
		z.press(i)
		await wait(0.3)
	var is_meme := func(c) -> bool: return c is AudioStreamPlayer and ButtonsZone.MEMES.any(func(m): return Sfx.streams.get(m) == c.stream)
	var memes := z.get_children().filter(func(c): return is_meme.call(c) and c.playing)
	check(z._wrong == 3 and z._counter.text == "WRONG: 3", "wrong ones: counted on the wall (%s)" % z._counter.text)
	check(memes.size() >= 1 and memes.size() <= 3, "...and each sets off a meme (%d playing)" % memes.size())
	z.press(wrong[0])
	check(z._wrong == 3, "a pressed one stays pressed")
	# the right one
	z.press(z.right_button())
	await wait(2.0)
	check(z._out and z.get_children().filter(func(c): return is_meme.call(c) and is_instance_valid(c) and not c.is_queued_for_deletion()).is_empty(), "the right one: quiet, and a door opens")
	# nothing more to do: it lets you go by itself
	var t := 0.0
	while (Game.zone_type != "city" or Game.in_sequence) and t < 25.0:
		await wait(0.5)
		t += 0.5
	check(Game.zone_type == "city" and not Game.in_sequence, "the right one sends you back, by itself (%.0f s)" % t)


func _chase() -> void:
	print("== THE LONG CHASE")
	await _sent("dis_chase")
	var z := Game.zone as LongChaseZone
	check(z != null, "sent to the long chase")
	if z == null:
		return
	check(z.path.size() >= 180, "a winding corridor of %d stretches (%.0f m)" % [z.path.size(), z.path.size() * LongChaseZone.CELL])
	var themes := {}
	for i in z.path.size():
		themes[z.theme_of(i)] = true
	check(themes.size() == 4, "through the pools, the Backrooms, the hospital and the mall")
	check(z._hazards.size() >= 15, "things in the way (%d)" % z._hazards.size())
	await wait(LongChaseZone.GRACE + 0.5)
	check(z._running and Sfx._music_target_name == "punishment", "it comes - and the music")
	# run it, the whole way
	var pts := z.waypoints().slice(3)
	var t0 := Time.get_ticks_msec()
	var closest := INF
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var i := 0
	var t := 0.0
	while i < pts.size() and t < 400.0 and not Game.in_sequence and not z._done:
		var pl := Game.player
		var pt: Vector3 = pts[i][0]
		var to := pt - pl.global_position
		to.y = 0.0
		if to.length() < 0.45:
			match String(pts[i][1]):
				"jump":
					Input.action_press("jump")
					await get_tree().physics_frame
					Input.action_release("jump")
				"crouch":
					pl._set_crouch(true)
				"stand":
					pl._set_crouch(false)
			i += 1
			continue
		pl.rotation.y = atan2(-to.x, -to.z)
		pl.dread.set_values(0.0, 100.0)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		closest = minf(closest, z._chaser.global_position.distance_to(pl.global_position))
	Input.action_release("move_forward")
	Input.action_release("sprint")
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	check(i >= pts.size() - 2 or z._done, "ran the route (%d/%d waypoints, %.0f s; it got within %.1f m)" % [i, pts.size(), secs, closest])
	check(secs > 180.0, "...and it took over three minutes (%.0f s)" % secs)
	var w := 0.0
	while (Game.zone_type != "city" or Game.in_sequence) and w < 30.0 and Game.mode != "menu":
		await wait(0.5)
		w += 0.5
	check(Game.zone_type == "city" and Game.mode != "menu", "the EXIT: let back, not kicked")
	# stand still: caught - rickrolled, then back to the start (not kicked)
	await _sent("dis_chase")
	z = Game.zone as LongChaseZone
	var c := 0.0
	while z.rolls == 0 and c < 40.0 and Game.mode != "menu":
		await wait(0.25)
		c += 0.25
	check(z.rolls == 1 and Game.in_sequence and Game.mode == "cinematic", "stand still and it has you: rickrolled (%.0f s)" % c)
	var song_on := false
	for n in z.find_children("*", "AudioStreamPlayer", true, false):
		if (n as AudioStreamPlayer).playing and (n as AudioStreamPlayer).stream == Sfx.streams.get("rickroll"):
			song_on = true
	check(song_on, "...the song plays")
	await wait(1.0)
	check(Game.mode == "cinematic" and z._roll_pic != null, "...full screen, still going a second later")
	var r := 0.0
	while Game.in_sequence and r < 15.0:
		await wait(0.25)
		r += 0.25
	var start := z.player_start().origin
	check(not Game.in_sequence and Game.mode == "game" and Game.zone_type == "dis_chase", "...then the chase again, not a kick (%.1f s)" % r)
	check(Game.player.global_position.distance_to(start) < 1.0 and z._chaser.global_position.distance_to(z.cell_center(z.path[0])) < 0.5 and not z._running,
		"...from the very beginning, it at the start behind you")
	# the pause menu: never gonna let you exit
	Game.open_pause()
	await wait(0.3)
	var lyric := false
	for l in Game.hud.find_children("*", "Label", true, false):
		if "Never gonna let you exit" in (l as Label).text:
			lyric = true
	check(get_tree().paused and lyric, "pause: the lyrics")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await wait(0.5)
	check(get_tree().paused and Game.hud.menu_open(), "...ESC goes nowhere")
	var u := 0.0
	while get_tree().paused and u < 8.0:
		await wait(0.25)
		u += 0.25
	check(not get_tree().paused and Game.mode == "game", "...and it resumes itself (%.1f s)" % u)
	# caught again: the count goes up and it starts over again
	var c2 := 0.0
	while z.rolls < 2 and c2 < 40.0:
		await wait(0.25)
		c2 += 0.25
	check(z.rolls == 2, "caught again: rickrolled again (%.0f s)" % c2)
	Game.in_sequence = false
	Game.start_at("city")
	await wait(1.0)
