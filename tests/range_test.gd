extends Node3D
## Draw distance (RangeRender): small things far off stop being drawn, big things and creatures don't, lamps fade,
## the fog thickens to hide the edge, FULL puts it all back, and the vistas (THE DESTINATION) are never cut.
##   godot --headless --path . res://tests/range_test.tscn

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.boot(self)
	_run.call_deferred()


func _fog() -> float:
	var e := get_viewport().world_3d.environment
	return e.fog_density if e and e.fog_enabled else -1.0


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	Settings.draw_distance = 4.0
	Game.start_at("city")
	await get_tree().create_timer(1.5).timeout
	var fog_full := _fog()
	var small := 0
	var cut_full := 0
	for e in RangeRender._items:
		var g: GeometryInstance3D = e[0]
		if e[2] * 2.0 < 20.0:
			small += 1
			if g.visibility_range_end > 0.0 and g.visibility_range_end < 45.0 + e[2] - 0.01 and float(e[1]) == 0.0:
				cut_full += 1
	check(RangeRender._items.size() > 200 and small > 100, "THE CITY: everything taken stock of (%d, %d small)" % [RangeRender._items.size(), small])
	check(is_inf(RangeRender.distance) and cut_full == 0, "FULL: nothing cut")

	Settings.set_value("draw_distance", 1.0)       # NEAR
	await get_tree().process_frame
	await get_tree().process_frame
	check(RangeRender.distance == 45.0 and RangeRender.label() == "NEAR (45 m)", "NEAR: 45 m (%s)" % RangeRender.label())
	var bad := 0
	var big_kept := 0
	var cut := 0
	for e in RangeRender._items:
		var g: GeometryInstance3D = e[0]
		var r: float = e[2]
		if r * 2.0 > 45.0 * 0.75:
			if g.visibility_range_end == float(e[1]):
				big_kept += 1
			else:
				bad += 1
		elif g.visibility_range_end <= 0.0 or g.visibility_range_end > 45.0 * (2.0 if e[3] else 1.0) + r + 0.01:
			bad += 1
		else:
			cut += 1
	check(bad == 0 and cut > 100 and big_kept > 0, "small and middling things cut at the distance (%d cut, %d big kept, %d wrong)" % [cut, big_kept, bad])
	var obs: Observer = Game.zone.observer
	var obs_cut := obs.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.has_meta("rr") and RangeRender._items.any(func(e): return e[0] == g))
	check(obs_cut.is_empty(), "the Observer is never cut: he's seen from wherever he chooses")
	check(_fog() >= RangeRender.FOG_K / 45.0 - 0.0001 and _fog() > fog_full, "the fog thickens to hide the edge (%.4f -> %.4f)" % [fog_full, _fog()])
	var lamps_ok := RangeRender._lights.all(func(e): return float(e[4]) > 45.0 * 0.6 or (e[0] as Light3D).distance_fade_enabled)
	check(lamps_ok, "lamps fade out past it (%d lamps)" % RangeRender._lights.size())

	# something made later (an anomaly, a dropped thing) is cut too
	var late := MeshInstance3D.new()
	late.mesh = BoxMesh.new()
	Game.zone.add_child(late)
	await get_tree().process_frame
	await get_tree().process_frame
	check(late.visibility_range_end > 0.0 and late.visibility_range_end < 50.0, "things that turn up later are cut too (%.1f)" % late.visibility_range_end)

	Settings.set_value("draw_distance", 4.0)       # FULL again
	await get_tree().process_frame
	await get_tree().process_frame
	var restored := RangeRender._items.all(func(e): return not is_instance_valid(e[0]) or (e[0] as GeometryInstance3D).visibility_range_end == float(e[1]))
	check(restored and is_equal_approx(_fog(), fog_full), "FULL puts everything back as it was (fog %.4f)" % _fog())

	# an area that changes its own fog as you walk (the park) keeps doing so, under NEAR's floor
	Settings.set_value("draw_distance", 1.0)
	Game.start_at("remember")
	await get_tree().create_timer(1.5).timeout
	check(_fog() >= RangeRender.FOG_K / 45.0 - 0.0001, "THE PLACE WE REMEMBER: fog floor holds while the park sets its own (%.4f)" % _fog())

	# the vistas
	Game.start_at("destination")
	await get_tree().create_timer(1.5).timeout
	var any_cut := RangeRender._items.any(func(e): return (e[0] as GeometryInstance3D).visibility_range_end != float(e[1]))
	check(is_inf(RangeRender.distance) and not any_cut, "THE DESTINATION is never cut short")

	# AUTO: a guess, then the frame rate decides; past the top it lets go entirely
	Settings.set_value("draw_distance", 0.0)
	Settings.auto_distance = 70.0
	check(RangeRender.target() == 70.0 and RangeRender.label() == "AUTO (70 m)", "AUTO starts where it had got to (%s)" % RangeRender.label())
	Settings.auto_distance = RangeRender.AUTO_MAX
	check(is_inf(RangeRender.target()) and RangeRender.label() == "AUTO (ALL)", "...and at the top, draws everything")
	Settings.auto_distance = 0.0
	Settings.set_value("draw_distance", 0.0)
	print("RANGE TEST PASSED" if failures == 0 else "RANGE TEST FAILED (%d)" % failures)
	get_tree().quit(failures)
