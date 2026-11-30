extends Node3D
## The end: THE DESTINATION walked on foot to the altar, the choice made with its buttons, and both endings played
## through to the title screen.
##   godot --headless --path . res://tests/ending_test.tscn [-- forget|remember] [--shots <dir>]
## With --shots (and a window: xvfb-run), frames along the way are saved for review.

var failures: Array[String] = []
var shots := ""
var _shot_t := 0.0
var _shot_n := 0


func _ready() -> void:
	DirAccess.remove_absolute(Game.SAVE_PATH)
	Settings.deaths_seen = 1
	var a := OS.get_cmdline_user_args()
	var i := a.find("--shots")
	if i >= 0 and i + 1 < a.size():
		shots = a[i + 1]
	Game.boot(self)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print("  ok   " if cond else "  FAIL ", what)
	if not cond:
		failures.append(what)


func wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _process(delta: float) -> void:
	if shots == "":
		return
	_shot_t += delta
	if _shot_t >= 1.5:
		_shot_t = 0.0
		_shot_n += 1
		var img := get_viewport().get_texture().get_image()
		img.resize(640, 360)
		img.save_jpg("%s/e%03d.jpg" % [shots, _shot_n], 0.8)


func run_to(points: Array, timeout := 30.0) -> bool:
	Input.action_press("move_forward")
	var t := 0.0
	var i := 0
	while i < points.size() and t < timeout and not Game.in_sequence:
		var pl := Game.player
		var to: Vector3 = points[i] - pl.global_position
		to.y = 0.0
		if to.length() < 0.4:
			i += 1
			continue
		pl.rotation.y = atan2(-to.x, -to.z)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release("move_forward")
	return i >= points.size() or Game.in_sequence


func choose(label: String) -> bool:
	for b in Game.hud.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(label) and (b as Button).is_visible_in_tree():
			(b as Button).pressed.emit()
			return true
	return false


func _run() -> void:
	await wait(1.0)
	var only := Array(OS.get_cmdline_user_args()).filter(func(x): return x == "forget" or x == "remember")
	for which in (only if not only.is_empty() else ["forget", "remember"]):
		print("== THE DESTINATION (%s)" % which)
		Game.start_at("destination")
		await wait(3.0)
		var z := Game.zone as DestinationZone
		check(z != null and z.world.get_child_count() > 50, "the altar, the spheres, the threads")
		if which == "forget":
			var walked := await run_to([Vector3(0, 0, 30), Vector3(0, 0, 12), Vector3(0, 0, 4.0), Vector3(0, 0, 1.5)], 60.0)
			check(walked and Game.in_sequence, "walked up the steps to the door (%s)" % Game.player.global_position.snapped(Vector3.ONE * 0.1))
		else:
			Game.player.teleport(Transform3D(Basis(), Vector3(0, DestinationZone.TOP_Y + 0.05, 3.2)))
			await run_to([Vector3(0, 0, 1.5)], 10.0)
		var t := 0.0
		while not choose("FORGET" if which == "forget" else "REMEMBER") and t < 20.0:
			await wait(0.5)
			t += 0.5
		check(t < 20.0, "the choice: %s (after %.1f s)" % [which.to_upper(), t])
		if which == "forget":
			t = 0.0
			while Game.zone_type != "bedroom_morning" and t < 90.0:
				await wait(0.5)
				t += 0.5
			check(Game.zone_type == "bedroom_morning", "walked away; woke up at home (%.0f s)" % t)
		else:
			t = 0.0
			while Game.zone_type != "fall" and t < 40.0:
				await wait(0.5)
				t += 0.5
			check(Game.zone_type == "fall", "the door took you: falling (%.0f s)" % t)
		t = 0.0
		while not Game.title_preview and t < 150.0:
			await wait(0.5)
			t += 0.5
		check(Game.title_preview and Endings.current == null, "%s: the end, back to the title (%.0f s)" % [which, t])
	print("ENDING TEST " + ("PASSED" if failures.is_empty() else "FAILED: " + str(failures)))
	get_tree().quit()
