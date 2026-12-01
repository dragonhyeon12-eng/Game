extends Node3D
## Draw distance (RangeRender): things wholly past the fog's solid edge stop being drawn (big ones too), creatures
## never; lamps fade; light haze becomes depth fog that's solid at the edge, thick fog stays the area's own; FULL
## puts it all back; the vistas (THE DESTINATION) are never cut.
##   godot --headless --path . res://tests/range_test.tscn

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.boot(self)
	_run.call_deferred()


func _env() -> Environment:
	return RangeRender._active_env()


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _all_cut_right() -> Array:
	var bad := 0
	var cut := 0
	for e in RangeRender._items:
		var g: GeometryInstance3D = e[0]
		var want := RangeRender.cull + float(e[2])
		if float(e[1]) > 0.0:
			want = minf(want, float(e[1]))
		if absf(g.visibility_range_end - want) > 0.01:
			bad += 1
		else:
			cut += 1
	return [cut, bad]


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	Settings.draw_distance = 4.0
	Game.start_at("city")
	await get_tree().create_timer(1.5).timeout
	var fog_mode := _env().fog_mode
	var fog_density := _env().fog_density
	var uncut := RangeRender._items.all(func(e): return (e[0] as GeometryInstance3D).visibility_range_end == float(e[1]))
	check(RangeRender._items.size() > 200, "THE CITY: everything taken stock of (%d)" % RangeRender._items.size())
	check(is_inf(RangeRender.distance) and uncut, "FULL: nothing cut")

	Settings.set_value("draw_distance", 1.0)       # NEAR
	await _frames()
	check(RangeRender.distance == 45.0 and RangeRender.label() == "NEAR (45 m)", "NEAR: 45 m (%s)" % RangeRender.label())
	var e := _env()
	check(e.fog_enabled and e.fog_mode == Environment.FOG_MODE_DEPTH and is_equal_approx(e.fog_depth_end, 45.0) and e.fog_density == 1.0,
		"the city's light haze becomes depth fog, solid at 45 m")
	check(RangeRender.cull == 45.0, "...and things are cut there (%.1f)" % RangeRender.cull)
	var r := _all_cut_right()
	check(r[1] == 0 and r[0] > 200, "everything gets cut once all of it is past the edge (%d cut, %d wrong)" % r)
	var obs: Observer = Game.zone.observer
	var obs_cut := obs.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return RangeRender._items.any(func(x): return x[0] == g))
	check(obs_cut.is_empty(), "the Observer is never cut: he's seen from wherever he chooses")
	var lamps_ok := RangeRender._lights.all(func(x): return float(x[4]) > 45.0 * 0.6 or (x[0] as Light3D).distance_fade_enabled)
	check(lamps_ok, "lamps fade out past it (%d lamps)" % RangeRender._lights.size())

	# something made later (an anomaly, a dropped thing) is cut too
	var late := MeshInstance3D.new()
	late.mesh = BoxMesh.new()
	Game.zone.add_child(late)
	await _frames()
	check(late.visibility_range_end > 45.0 and late.visibility_range_end < 47.0, "things that turn up later are cut too (%.1f)" % late.visibility_range_end)

	Settings.set_value("draw_distance", 4.0)       # FULL again
	await _frames()
	var restored := RangeRender._items.all(func(x): return not is_instance_valid(x[0]) or (x[0] as GeometryInstance3D).visibility_range_end == float(x[1]))
	check(restored and _env().fog_mode == fog_mode and is_equal_approx(_env().fog_density, fog_density),
		"FULL puts everything back as it was (fog %.4f)" % _env().fog_density)

	# an area that sets its own fog every frame as you walk (the park) keeps doing so - under ours
	Settings.set_value("draw_distance", 1.0)
	Game.start_at("remember")
	await get_tree().create_timer(1.5).timeout
	e = _env()
	check(e.fog_mode == Environment.FOG_MODE_DEPTH and is_equal_approx(e.fog_depth_end, 45.0) and e.fog_density == 1.0,
		"THE PLACE WE REMEMBER: the edge holds while the park sets its own fog")

	# an area with thick fog of its own keeps it
	Game.start_at("blackout")
	await get_tree().create_timer(1.5).timeout
	e = _env()
	check(e.fog_mode == Environment.FOG_MODE_EXPONENTIAL and e.fog_density >= 0.035 and RangeRender.cull > 45.0 and RangeRender.cull < 80.0,
		"BLACKOUT keeps its own fog (%.4f); things go where it's solid (%.0f m)" % [e.fog_density, RangeRender.cull])
	r = _all_cut_right()
	check(r[1] == 0, "...everything cut there (%d wrong)" % r[1])

	# the vistas
	Game.start_at("destination")
	await get_tree().create_timer(1.5).timeout
	var any_cut := RangeRender._items.any(func(x): return (x[0] as GeometryInstance3D).visibility_range_end != float(x[1]))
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
