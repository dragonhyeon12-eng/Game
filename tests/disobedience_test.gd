extends Node3D
## DISOBEDIENCE: misbehave and you're warned, then taken; the spiral stairs can be climbed with real input and
## go on forever (the turn you leave is the turn you arrive in); a thousand stairs and you're sent back.
##   godot --headless --path . res://tests/disobedience_test.tscn

var failures: Array[String] = []


func _ready() -> void:
	DirAccess.remove_absolute(Game.SAVE_PATH)
	Settings.deaths_seen = 1
	Game.boot(self)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print("  ok   " if cond else "  FAIL ", what)
	if not cond:
		failures.append(what)


func wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _run() -> void:
	await wait(1.0)
	Game.punishment_only = "disobedience"      # (this test is the stairs; tests/punishment_test.gd does the other rooms)
	print("== jump like a maniac: a warning, then you're taken")
	Game.start_at("city")
	await wait(2.0)
	for i in 10:
		Game.procedure.note_jump()
	await wait(0.3)
	check(Game.zone_type == "city" and not Game.in_sequence, "first time: only a warning")
	for i in 10:
		Game.procedure.note_jump()
	await wait(0.5)
	check(Game.in_sequence, "second time: taken away")
	var t := 0.0
	while Game.zone_type != "disobedience" and t < 15.0:
		await wait(0.25)
		t += 0.25
	check(Game.zone_type == "disobedience", "DISOBEDIENCE (after %.1f s)" % t)
	await wait(3.5)
	var z: DisobedienceZone = Game.zone
	print("== the stairs: climbed with real input, one turn and a bit")
	var pl := Game.player
	var y0 := pl.global_position.y
	Input.action_press("move_forward")
	t = 0.0
	while t < 14.0:
		var p := pl.global_position
		var a := atan2(p.z, p.x)
		var aim := a + 0.5
		var target := Vector3(cos(aim) * 2.6, 0, sin(aim) * 2.6)
		var to := target - Vector3(p.x, 0, p.z)
		pl.rotation.y = atan2(-to.x, -to.z)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release("move_forward")
	print("    climbed %d stairs, at %s, loops %d" % [z.stairs_climbed(), pl.global_position.snapped(Vector3.ONE * 0.1), z._loops])
	check(z.stairs_climbed() >= 20, "walked up more than a turn (%d stairs)" % z.stairs_climbed())
	check(pl.global_position.y < DisobedienceZone.H * 1.6 and pl.global_position.y > -1.0, "kept inside the built turns (y %.1f)" % pl.global_position.y)
	check(z._loops >= 1, "moved down a turn without noticing (%d)" % z._loops)
	print("== a thousand stairs: sent back")
	z._best = DisobedienceZone.GOAL - 1
	z._loops += 1000
	t = 0.0
	while (Game.zone_type == "disobedience" or Game.zone_type == "" or Game.in_sequence) and t < 25.0:
		await wait(0.25)
		t += 0.25
	check(Game.zone_type == "city", "back where you were (%s after %.1f s)" % [Game.zone_type, t])
	print("== backing out of the sea cave")
	Game.start_at("seabed")
	await wait(2.0)
	var sz: SeabedZone = Game.zone
	sz._safe = true
	pl.teleport(Transform3D(Basis(), Vector3(0, 0.1, SeabedZone.CLIFF_Z + 5.0)))
	t = 0.0
	while Game.zone_type != "disobedience" and t < 15.0:
		await wait(0.25)
		t += 0.25
	check(Game.zone_type == "disobedience", "out of the cave: taken (%.1f s)" % t)
	print("== back down the stairs: kicked")
	await wait(4.0)
	var dz: DisobedienceZone = Game.zone
	var pl2 := Game.player
	pl2.global_position.y -= 1.4
	await wait(0.5)
	check(Game.mode == "menu" and Game.in_sequence and dz._done, "walking down gets you kicked (mode %s)" % Game.mode)
	var peppa := func() -> Array: return Game.get_children().filter(func(c): return c is AudioStreamPlayer and c.stream == Sfx.streams.get("peppa_boosted"))
	check(peppa.call().size() == 1 and (peppa.call()[0] as AudioStreamPlayer).playing, "...to Peppa Pig, boosted")
	for b in Game.hud.find_children("*", "Button", true, false):
		if (b as Button).text == Loc.t("Leave"):
			(b as Button).pressed.emit()
	await wait(0.5)
	check(peppa.call().is_empty() and Game.title_preview, "Leave: back to the title, and Peppa stops")
	print("DISOBEDIENCE TEST " + ("PASSED" if failures.is_empty() else "FAILED: " + str(failures)))
	get_tree().quit()
