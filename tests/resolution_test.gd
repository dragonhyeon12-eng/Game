extends Node3D
## Automatic resolution (LOW), fed made-up frame rates: it softens when that helps, puts the sharpness back when it
## doesn't or when there's room again, never goes below its limit, and leaves HIGH alone.
##   godot --headless --path . res://tests/resolution_test.tscn
var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _fresh() -> void:
	Settings.auto_res = 1.0
	Settings.auto_distance = 100.0
	RangeRender._trial_fps = 0.0
	RangeRender._res_stuck = false
	RangeRender._res_top = 1.0
	RangeRender._raised = false
	RangeRender._fast = 0
	RangeRender._refresh()


func _ready() -> void:
	Settings.quality = 0.0
	Settings.draw_distance = 0.0
	Settings.auto_resolution = true
	Settings.render_scale = 0.8
	var place := Node3D.new()            # (stands in for an area: without one there's nothing to draw in)
	add_child(place)
	RangeRender.on_zone(place)
	_fresh()
	# a device whose speed depends on the pixels
	for i in 12:
		RangeRender._reading(20.0 / (Settings.auto_res * Settings.auto_res), true, true)
	check(Settings.auto_res < 0.75, "slow because of the pixels: softer (%.2f)" % Settings.auto_res)
	check(Settings.auto_res >= 0.5, "...but not below its limit")
	check(is_equal_approx(get_viewport().scaling_3d_scale, Settings.resolution()), "...and the picture really is (%.2f)" % get_viewport().scaling_3d_scale)
	for i in 80:
		RangeRender._reading(60.0, true, true)
	check(Settings.auto_res > 0.99, "plenty of room: sharp again (%.2f)" % Settings.auto_res)
	# a device whose speed has nothing to do with the pixels
	_fresh()
	var far := RangeRender.distance
	for i in 8:
		RangeRender._reading(20.0, true, true)
	check(is_equal_approx(Settings.auto_res, 1.0), "softening didn't help: sharpness put back (%.2f)" % Settings.auto_res)
	check(RangeRender.distance < far, "...and the world drawn in instead (%.0f -> %.0f m)" % [far, RangeRender.distance])
	# one that is just fast enough at one step down mustn't go back and forth for ever
	_fresh()
	var moves := 0
	for i in 120:
		var was: float = Settings.auto_res
		RangeRender._reading(36.0 if was > 0.95 else 56.0, true, true)
		moves += int(not is_equal_approx(was, Settings.auto_res))
	check(moves <= 4, "settles instead of see-sawing (%d changes in 4 minutes)" % moves)
	Settings.auto_res = 0.6
	Settings.quality = 1.0
	check(is_equal_approx(Settings.resolution(), 0.8), "HIGH: exactly what the setting says")
	Settings.quality = 0.0
	Settings.auto_resolution = false
	check(is_equal_approx(Settings.resolution(), 0.8), "switched off: exactly what the setting says")
	print("RESOLUTION TEST PASSED" if failures == 0 else "RESOLUTION TEST FAILED (%d)" % failures)
	get_tree().quit()
