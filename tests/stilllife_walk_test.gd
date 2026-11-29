extends Node3D
## STILL LIFE on foot: across level 2 of the car park, over the link bridge, in through the Emporium's doors -
## which lock behind you - and up the arcade.
##   godot --headless --path . res://tests/stilllife_walk_test.tscn

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.boot(self)
	_run.call_deferred()


func run_to(points: Array, timeout: float) -> bool:
	var pl: Player = Game.player
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var t := 0.0
	var i := 0
	while i < points.size() and t < timeout:
		var to: Vector3 = points[i] - pl.global_position
		to.y = 0.0
		if to.length() < 0.5:
			i += 1
			continue
		pl.rotation.y = atan2(-to.x, -to.z)
		pl.dread.set_values(0.0, 100.0)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release("move_forward")
	Input.action_release("sprint")
	if i < points.size():
		print("    stuck at %s on the way to %s (t %.0f)" % [pl.global_position.snapped(Vector3.ONE * 0.1), points[i], t])
	return i >= points.size()


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	Game.hud.close_menu()
	Game.enter_zone("stilllife")
	Game.set_mode("game")
	Game.hud.set_fade(0.0)
	await get_tree().create_timer(1.5).timeout
	var sz: StillLifeZone = Game.zone
	var pl: Player = Game.player
	check(pl.global_position.z > 55.0, "you start in the car park (%s)" % pl.global_position.snapped(Vector3.ONE * 0.1))
	var ok := await run_to([Vector3(-4.0, 0, 54.0), Vector3(-4.0, 0, 24.0), Vector3(0.0, 0, 21.0), Vector3(0.0, 0, 2.0), Vector3(0.0, 0, -6.0)], 40.0)
	check(ok, "across the car park, over the link bridge, in through the doors")
	await get_tree().create_timer(1.0).timeout
	check(sz._locked_in and not sz._entry_block.get_child(0).disabled, "and the doors lock behind you")
	await run_to([Vector3(0.0, 0, 3.0)], 3.0)
	check(pl.global_position.z < 0.4, "there's no going back out (z %.1f)" % pl.global_position.z)
	check(sz.checkpoint_id() == "arcade", "a checkpoint inside the doors")
	ok = await run_to([Vector3(4.5, 0, -7.0), Vector3(4.5, 0, -40.0)], 15.0)
	check(ok, "up the arcade")
	print("STILLLIFE WALK TEST PASSED" if failures == 0 else "STILLLIFE WALK TEST FAILED (%d)" % failures)
	get_tree().quit(failures)
