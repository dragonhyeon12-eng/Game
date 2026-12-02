extends Node3D
## Settings > TERMINAL: it lists every level, and each one starts you there (playing, on solid ground).
##   godot --headless --path . res://tests/terminal_test.tscn

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.boot(self)
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	Game.hud._settings(func(): pass)
	var settings: DPMenu = Game.hud.find_children("*", "DPMenu", true, false).back()
	var term := settings._items.filter(func(it): return it.get("label", "") == "TERMINAL")
	check(term.size() == 1, "Settings has a TERMINAL item")
	term[0].action.call()
	await get_tree().process_frame
	var tm: DPMenu = Game.hud.find_children("*", "DPMenu", true, false).back()
	var loads := tm._items.filter(func(it): return String(it.get("label", "")).begins_with("> load"))
	var levels: Array = Game.TITLE_TOUR + Game.TERMINAL_EXTRA
	check(loads.size() == levels.size() + 1, "it lists every level, THE DESTINATION and solitary's rooms too (%d)" % loads.size())
	for i in levels.size():
		var z: String = levels[i][0]
		loads[i].action.call()
		await get_tree().create_timer(2.0).timeout
		check(Game.zone_type == z and Game.mode == "game" and not get_tree().paused, "%s: started there, playing" % z)
		# (standing on a floor, not falling: some realms start below zero - ABOVE's hotel floor is at -3.6)
		check(Game.player.is_on_floor() and Game.player.velocity.y > -2.0, "%s: on solid ground (y %.1f)" % [z, Game.player.global_position.y])
		var saved_at := "city" if z in Game.PUNISHMENTS else z      # (solitary lets you out into THE CITY)
		check(Game.has_checkpoint() and JSON.parse_string(FileAccess.get_file_as_string(Game.SAVE_PATH)).zone == saved_at, "%s: the save starts from %s" % [z, saved_at])
		# back to the terminal for the next one (from the pause menu, the way a player would)
		Game.hud._settings(func(): pass)
		settings = Game.hud.find_children("*", "DPMenu", true, false).back()
		settings._items.filter(func(it): return it.get("label", "") == "TERMINAL")[0].action.call()
		await get_tree().process_frame
		tm = Game.hud.find_children("*", "DPMenu", true, false).back()
		loads = tm._items.filter(func(it): return String(it.get("label", "")).begins_with("> load"))
	# in the middle of an ending (paused, the way a player would get there): the ending stops, the level starts
	Game.hud.close_menu()
	Game.start_at("destination")
	await get_tree().create_timer(1.5).timeout
	Endings.begin("forget")
	await get_tree().create_timer(6.0).timeout
	check(Endings.current != null and not Game.player.visible, "an ending is playing (it has your eyes)")
	Game.open_pause()
	Game.hud._settings(func(): pass)
	settings = Game.hud.find_children("*", "DPMenu", true, false).back()
	settings._items.filter(func(it): return it.get("label", "") == "TERMINAL")[0].action.call()
	await get_tree().process_frame
	tm = Game.hud.find_children("*", "DPMenu", true, false).back()
	tm._items.filter(func(it): return String(it.get("label", "")) == "> load THE CITY")[0].action.call()
	await get_tree().create_timer(2.0).timeout
	check(Endings.current == null and Game.player.visible and Game.player.is_physics_processing()
		and Game.player.camera.current, "loading a level mid-ending stops the ending: your eyes and legs back")
	check(Game.zone_type == "city" and Game.mode == "game" and not get_tree().paused, "...and you're in THE CITY, playing")
	await get_tree().create_timer(60.0).timeout
	check(Game.zone_type == "city" and not Game.title_preview, "...and the ending doesn't come back for you later")
	# the altar's choice left on screen: gone too
	Game.start_at("destination")
	await get_tree().create_timer(1.0).timeout
	Game.hud.show_choice([["FORGET", "x"], ["REMEMBER", "y"]], func(_i): Endings.begin("forget"))
	Game.start_at("city")
	await get_tree().create_timer(0.5).timeout
	check(get_tree().get_nodes_in_group("hud_transient").is_empty(), "an unanswered choice doesn't follow you into the next level")
	print("TERMINAL TEST PASSED" if failures == 0 else "TERMINAL TEST FAILED (%d)" % failures)
	get_tree().quit(failures)
