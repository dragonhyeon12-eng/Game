extends Node3D
## STILL LIFE upstairs, walked: LIFELIKE shuttered; the staff stairs; up the flights on foot to Level 2; the whole
## showroom, lane by lane, to the tills; the keycard (and the dark); back down the staff corridor; up to Level 3;
## the keycard door; the shutter key in MANAGEMENT; down again; the shutter. And the dinner seat's at sitting height.
##   godot --headless --path . res://tests/stilllife_floors_test.tscn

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


func _all(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out


func use(prompt: String, near := Vector3.INF) -> bool:
	var best: Interactable = null
	var bd := INF
	for c in _all(Game.zone):
		if c is Interactable and (c.get_prompt() == prompt or c.get_prompt().begins_with(prompt + " (")) and c.can_interact():
			var d: float = 0.0 if near == Vector3.INF else c.global_position.distance_to(near)
			if d < bd:
				bd = d
				best = c
	if best:
		best.interact()
	return best != null


## Walk through the points (y ignored), on foot. True if every one was reached.
func walk(points: Array, timeout := 60.0) -> bool:
	var pl := Game.player
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var t := 0.0
	var i := 0
	while i < points.size() and t < timeout:
		var to: Vector3 = points[i] - pl.global_position
		to.y = 0.0
		if to.length() < 0.45:
			i += 1
			continue
		pl.rotation.y = atan2(-to.x, -to.z)
		pl.dread.set_values(0.0, 100.0)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release("move_forward")
	Input.action_release("sprint")
	if i < points.size():
		print("    stopped short of %s at %s" % [points[i], pl.global_position.snapped(Vector3.ONE * 0.1)])
	return i >= points.size()


func u(x: float, y: float, z: float) -> Vector3:
	return StillLifeZone.UP + Vector3(x, y, z)


func _run() -> void:
	await wait(1.0)
	Game.start_at("stilllife")
	await wait(1.0)
	var z := Game.zone as StillLifeZone
	z.no_blackouts = true
	# the dinner seat: eyes above the table, not under it
	Game.player.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), StillLifeZone.SEAT + Vector3(0.9, 0.05, 0)))
	z._locked_in = true
	await wait(0.3)
	check(use("Sit down"), "sit down at the family's table")
	await wait(1.2)
	var eye := Game.player.camera.global_position.y
	check(eye > 1.05 and eye < 1.3, "sitting: eyes at a sitting height, above the table top (%.2f m)" % eye)
	var t := 0.0
	while not Game.has_flag("sl_key") or Game.in_sequence:
		await wait(0.3)
		t += 0.3
		if t > 15.0:
			break
	await wait(0.6)
	check(Game.has_flag("sl_key") and absf(Game.player.camera.global_position.y - 1.62) < 0.15, "up from the table, on the floor, keys in hand (eyes %.2f m)" % Game.player.camera.global_position.y)
	# the gallery landing: LIFELIKE is shuttered
	for f in ["sl_escalator", "sl_level3"]:
		Game.set_flag(f)
	Game.player.teleport(Transform3D(Basis(), Vector3(-1.6, StillLifeZone.STOREY + 0.05, -96.0)))
	await wait(0.3)
	check(z._shutter != null and not use("Unlock the shutter"), "LIFELIKE is shuttered, and locked")
	var blocked := await walk([Vector3(-1.6, 5, -101.0)], 3.0)
	check(not blocked and Game.player.global_position.z > StillLifeZone.SHUTTER_Z, "...solid: you can't walk through it")
	# the staff stairs
	check(use("Staff stairs"), "the staff stairs door")
	await wait(1.2)
	var p := Game.player.global_position - StillLifeZone.UP
	check(p.distance_to(Vector3(7.0, 5.05, -72.9)) < 1.0, "through it: the bottom of the stair tower (%s)" % p.snapped(Vector3.ONE * 0.1))
	# up the flights on foot to Level 2
	var up2 := await walk([u(7.05, 0, -73.6), u(7.05, 0, -79.0), u(8.95, 0, -79.0), u(8.95, 0, -73.2), u(7.5, 0, -72.9), u(4.5, 0, -72.9)], 30.0)
	check(up2 and absf(Game.player.global_position.y - StillLifeZone.L2_Y) < 0.3, "climbed the stairs on foot to Level 2 (y %.2f)" % Game.player.global_position.y)
	# the showroom, the whole way round
	var route := [u(2.0, 0, -68.0), u(8.7, 0, -66.0), u(8.7, 0, -57.0), u(-6.8, 0, -57.0), u(-6.8, 0, -47.0), u(8.7, 0, -47.0),
		u(8.7, 0, -37.0), u(-6.8, 0, -37.0), u(-6.8, 0, -27.0), u(8.7, 0, -27.0), u(8.7, 0, -17.0), u(-6.8, 0, -17.0),
		u(-6.8, 0, -7.5), u(3.9, 0, -6.4)]
	var t0 := Time.get_ticks_msec()
	var round_ok := await walk(route, 120.0)
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	check(round_ok, "walked the showroom lane by lane to the tills (%.0f s at a sprint)" % secs)
	check(z._figures.filter(func(m): return m.global_position.distance_to(StillLifeZone.UP) < 200.0).size() >= 20, "families in the room sets")
	# the keycard: and the dark
	check(use("Take the keycard"), "take the keycard")
	await wait(1.6)
	check(Game.has_flag("sl_card") and z._blackout_t > 0.0, "...and the lights go")
	z._blackout_t = 0.01
	await wait(1.0)
	# back down the staff corridor (one way) to the stairs
	var back := await walk([u(-6.8, 0, -6.0), u(-9.0, 0, -6.0), u(-9.0, 0, -60.0), u(-9.0, 0, -64.0), u(4.5, 0, -72.9), u(7.0, 0, -72.9)], 40.0)
	check(back, "the staff corridor's open: straight back to the stairs")
	# up to Level 3: the keycard door
	var up3 := await walk([u(7.05, 0, -73.6), u(7.05, 0, -79.0), u(8.95, 0, -79.0), u(8.95, 0, -73.2), u(7.2, 0, -72.9)], 30.0)
	check(up3 and absf(Game.player.global_position.y - StillLifeZone.L3_Y) < 0.3, "up again to Level 3 (y %.2f)" % Game.player.global_position.y)
	check(use("Swipe the keycard"), "swipe the keycard")
	await wait(1.2)
	var into := await walk([u(4.0, 0, -72.9), u(5.0, 0, -70.0), u(5.0, 0, -44.0), u(-3.0, 0, -44.0)], 25.0)
	check(into, "into the offices, to MANAGEMENT")
	# MANAGEMENT: the shutter key
	var w: SearchWing = null
	for c in Game.zone.get_children():
		if c is SearchWing:
			w = c
	check(w != null, "MANAGEMENT: a wing of offices")
	if w:
		var door: Interactable = null
		for c in Game.zone.get_children():
			if c is Interactable and c.get_prompt().begins_with("Open the door:"):
				door = c
		door.interact()
		await wait(1.0)
		for c in w._containers:
			if c.holds == "item":
				for ia in Game.zone.get_children():
					if ia is Interactable and ia.get_prompt() == "Open %d" % (101 + int(c.room)):
						ia.interact()
				w._search(c)
		await wait(1.0)
		for c in Game.zone.get_children():
			if c is Interactable and c.get_prompt() == "Go back":
				c.interact()
		await wait(1.2)
	check(Game.has_flag("sl_shutter_key") and Game.player.global_position.distance_to(u(-3.0, 15, -41.0)) < 3.0, "the shutter key, and back out on Level 3")
	# all the way down
	var down := await walk([u(-3.0, 0, -44.0), u(5.0, 0, -44.0), u(5.0, 0, -70.0), u(4.0, 0, -72.9), u(7.2, 0, -72.9), u(8.95, 0, -73.6), u(8.95, 0, -79.0), u(7.05, 0, -79.0), u(7.05, 0, -73.2),
		u(8.95, 0, -73.6), u(8.95, 0, -79.0), u(7.05, 0, -79.0), u(7.05, 0, -73.0)], 40.0)
	check(down and absf(Game.player.global_position.y - 5.0) < 0.3, "down two levels on foot (y %.2f)" % Game.player.global_position.y)
	check(use("Back down to the gallery"), "the door at the bottom")
	await wait(1.2)
	check(Game.player.global_position.distance_to(Vector3(StillLifeZone.HALF - 1.0, 5.05, -96.3)) < 1.0, "...back on the gallery landing")
	check(use("Unlock the shutter"), "unlock the shutter")
	await wait(2.6)
	check(z._shutter == null and Game.has_flag("sl_shutter"), "LIFELIKE is open")
	var into_gallery := await walk([Vector3(-1.6, 5, -104.0)], 6.0)
	check(into_gallery, "...and you can walk in")
	print("STILLLIFE FLOORS TEST PASSED" if failures == 0 else "STILLLIFE FLOORS TEST FAILED (%d)" % failures)
	get_tree().quit(failures)
