extends Node3D
## THE BACKROOMS' stalker: crouched in the corner behind the glass, face to the wall; look at it long enough and its
## head comes right round; when the glass breaks it gets up and comes - faster than it used to, creeping on even
## while you stare, running at you when you turn your back; and when it's stuck, it tucks itself into a corner and
## watches until you come too close.
##   godot --headless --path . res://tests/stalker_test.tscn

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.boot(self)
	_run.call_deferred()


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func look_at_point(p: Vector3) -> void:
	var pl := Game.player
	var from := pl.camera.global_position
	var d := (p - from).normalized()
	pl.rotation.y = atan2(-d.x, -d.z)
	pl.head.rotation.x = asin(clampf(d.y, -1, 1))
	pl._pitch = pl.head.rotation.x


func _run() -> void:
	await wait(1.0)
	Game.start_at("maze")
	await wait(1.5)
	var mz := Game.zone as MazeZone
	var st := mz._stalker
	check(st.crouch and not mz._hunting, "behind the glass, it's crouched in the corner")
	var local := mz._wing_xf.affine_inverse() * st.global_position
	check(local.x > 10.0 and local.z < -4.0, "...the far corner (%s)" % local.snapped(Vector3.ONE * 0.1))
	# at the window, looking at it
	Game.player.teleport(Transform3D(Basis(), mz._wing_xf * Vector3(9.3, 0.05, 1.2)))
	await wait(0.2)
	var t := 0.0
	while not mz._crouch_looking and t < 4.0:
		look_at_point(st.global_position + Vector3(0, 1.0, 0))
		Game.player.dread.set_values(0.0, 100.0)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	check(mz._crouch_looking and t > 1.2, "look at it long enough and its head comes round (%.1f s)" % t)
	await wait(0.6)
	check(st._lb > 0.8, "...right round (%.2f)" % st._lb)
	look_at_point(Game.player.global_position + Vector3(0, 1.6, 10.0) - (st.global_position - Game.player.global_position) * 2.0)
	t = 0.0
	while mz._crouch_looking and t < 6.0:
		Game.player.rotation.y = atan2(-(Game.player.global_position - st.global_position).x, -(Game.player.global_position - st.global_position).z)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	check(not mz._crouch_looking, "look away and it turns back to the wall (%.1f s)" % t)

	# the glass breaks
	mz._release()
	await wait(0.1)
	check(not st.crouch and mz._hunting and mz._stalk_grace <= 3.0, "the glass breaks: it gets up (grace %.1f s)" % mz._stalk_grace)
	await wait(1.2)
	check(st._crouch_w < 0.6, "...in jerks, but up (%.2f)" % st._crouch_w)

	# in the rooms: back turned at 7 m, it runs at you
	mz._stalk_grace = 0.0
	var c := mz.cell_at(Vector3.ZERO)
	var a := mz.cell_center(c.x, c.y)
	var route: Array = []
	for cx in range(1, MazeZone.W - 1):
		for cz in range(1, MazeZone.H - 1):
			if mz.passable(cx, cz, 0):
				route = [Vector2i(cx, cz), Vector2i(cx + 1, cz)]
				break
		if not route.is_empty():
			break
	check(not route.is_empty(), "two rooms in a line to test in")
	var pp := mz.cell_center(route[1].x, route[1].y)
	var sp := mz.cell_center(route[0].x, route[0].y)
	Game.player.teleport(Transform3D(Basis(), pp + Vector3(0, 0.05, 0)))
	st.global_position = sp
	mz._trail.clear()
	await get_tree().physics_frame
	Game.player.rotation.y = atan2(-(pp - sp).x, -(pp - sp).z)       # facing away from it
	Game.player.dread.set_values(0.0, 100.0)
	var top := 0.0
	var scrambled := false
	t = 0.0
	while t < 1.5 and Game.zone_type == "maze" and not Game.in_sequence:
		mz._stalk_grace = 0.0
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		top = maxf(top, st.speed)
		scrambled = scrambled or st.scramble
	check(top >= 5.5 and scrambled, "back turned at %.0f m: it runs at you on its hands (%.1f m/s)" % [sp.distance_to(pp), top])
	if Game.in_sequence:
		await wait(12.0)

	# stuck: it tucks itself into a corner, and watches
	Game.start_at("maze")
	await wait(1.5)
	mz = Game.zone as MazeZone
	st = mz._stalker
	mz._release()
	mz._stalk_grace = 0.0
	st.crouch = false
	var far := mz.cell_center(route[0].x, route[0].y)
	st.global_position = far
	Game.player.teleport(Transform3D(Basis(), mz.cell_center(route[1].x, route[1].y) + Vector3(0, 0.05, 0)))
	var cowered := false
	t = 0.0
	while t < 4.0 and not cowered:
		cowered = mz._cower(0.1, far, Game.player.global_position, 9.0, 2.6)     # (as if it were pushing at a wall)
		t += 0.1
	check(cowered and st.crouch and mz._cower_t > 0.0, "stuck for a few seconds: it tucks itself into a corner (%.1f s)" % t)
	var cl := st.global_position - mz.cell_center(route[0].x, route[0].y)
	check(absf(cl.x) > 2.0 and absf(cl.z) > 2.0, "...an actual corner of the room (%s)" % cl.snapped(Vector3.ONE * 0.1))
	var up := mz._cower(0.1, st.global_position, st.global_position + Vector3(2.0, 0, 0), 2.0, 2.6)
	check(not up and not st.crouch, "come too close and it's up and at you")
	print("STALKER TEST PASSED" if failures == 0 else "STALKER TEST FAILED (%d)" % failures)
	get_tree().quit(failures)
