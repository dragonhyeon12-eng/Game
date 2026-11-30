extends Node3D
## The search wings: through the realm's door, then into every one of the fourteen rooms on foot (real movement:
## open the door, walk through the doorway to the middle of the room, walk back out). Nothing may block a doorway.
##   godot --headless --path . res://tests/wing_walk_test.tscn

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


func run_to(points: Array, timeout := 12.0) -> bool:
	Input.action_press("move_forward")
	var t := 0.0
	var i := 0
	while i < points.size() and t < timeout:
		var pl := Game.player
		var to: Vector3 = points[i] - pl.global_position
		to.y = 0.0
		if to.length() < 0.35:
			i += 1
			continue
		pl.rotation.y = atan2(-to.x, -to.z)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release("move_forward")
	return i >= points.size()


func _run() -> void:
	await wait(1.0)
	for zt in ["deep", "quiet", "blackout"]:
		print("== ", zt)
		Game.start_at(zt)
		await wait(2.0)
		Game.player.dread.set_values(0.0, 100.0)
		if Game.zone is BlackoutZone:
			(Game.zone as BlackoutZone).no_dark_death = true
		var w := Game.zone.get_node("SearchWing") as SearchWing
		for c in Game.zone.get_children():
			if c is Interactable and c.get_prompt().begins_with("Open the door:"):
				c.interact()
		await wait(1.0)
		check(Game.player.global_position.distance_to(w.origin) < 4.0, "%s: through the door into the wing" % zt)
		var reached := 0
		var tried := 0
		for i in SearchWing.PER_SIDE * 2:
			var sd := -1.0 if i % 2 == 0 else 1.0
			var zc := -2.0 - (i / 2 + 0.5) * SearchWing.PITCH
			var opened := false
			for c in Game.zone.get_children():
				if c is Interactable and c.get_prompt() == "Open %d" % (101 + i):
					c.interact()
					opened = true
			if not opened:
				continue           # (locked)
			tried += 1
			await wait(1.0)
			var o := w.origin
			var ok := await run_to([o + Vector3(0, 0, zc), o + Vector3(sd * (SearchWing.CW + 1.2), 0, zc), o + Vector3(sd * (SearchWing.CW + SearchWing.D * 0.45), 0, zc)])
			if ok:
				reached += 1
			else:
				print("    room %d: stuck at %s" % [101 + i, Game.player.global_position.snapped(Vector3.ONE * 0.1)])
			await run_to([o + Vector3(sd * (SearchWing.CW + 1.0), 0, zc), o + Vector3(0, 0, zc)])
		check(reached == tried and tried >= 12, "%s: walked into every room that isn't locked (%d of %d)" % [zt, reached, tried])
		check(w._containers.size() >= 40, "%s: things to search (%d)" % [zt, w._containers.size()])
	print("WING WALK TEST " + ("PASSED" if failures.is_empty() else "FAILED: " + str(failures)))
	get_tree().quit()
