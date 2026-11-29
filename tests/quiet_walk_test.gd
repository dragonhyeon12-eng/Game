extends Node3D
## THE QUIET on foot: from the ambulance bay through the doors (they open for you), across main reception,
## down the hospital street along the green line, into outpatients' waiting room.
##   godot --headless --path . res://tests/quiet_walk_test.tscn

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
	Game.enter_zone("quiet")
	Game.set_mode("game")
	Game.hud.set_fade(0.0)
	await get_tree().create_timer(1.5).timeout
	var qz: QuietZone = Game.zone
	var pl: Player = Game.player
	check(pl.global_position.z > 85.0, "outside, in the ambulance bay (%s)" % pl.global_position.snapped(Vector3.ONE * 0.1))
	var ok := await run_to([Vector3(0.0, 0, 79.0), Vector3(0.0, 0, 70.0)], 20.0)
	check(ok and Game.has_flag("q_inside"), "the doors open by themselves; in to main reception")
	ok = await run_to([Vector3(0.0, 0, 61.0), Vector3(-0.8, 0, 40.0), Vector3(-0.8, 0, 2.0), Vector3(0.0, 0, -2.0)], 40.0)
	check(ok, "down the hospital street along the green line, into the waiting room")
	check(qz.checkpoint_id() == "waiting", "a checkpoint at outpatients")
	await run_to([Vector3(0.0, 0, 70.0), Vector3(0.0, 0, 80.0)], 25.0)
	check(pl.global_position.z < 76.0, "the front doors don't open from inside (z %.1f)" % pl.global_position.z)
	print("QUIET WALK TEST PASSED" if failures == 0 else "QUIET WALK TEST FAILED (%d)" % failures)
	get_tree().quit(failures)
