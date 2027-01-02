extends "res://tools/hunt.gd"
## How dangerous it is. Twelve goes at getting past it, each five seconds later than the last, so it's somewhere else every time: `careless` runs the moment it
## gets there; `careful` stays in the doorway until it's walking away and its light is off you, and then runs.
## godot --headless --audio-driver Dummy --fixed-fps 60 --path daydream -s res://tools/odds.gd -- tower|hall careless|careful [first] [step]          (0 2 and 1 2: half each, side by side)
func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json")); m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; m.begin(); w = m.walker
	var a := OS.get_cmdline_user_args(); var tower := a[0] == "tower"; var careful := a[1] == "careful"; var goes := 0; var caught := 0; var spotted := 0; var waited := 0.0; var never := 0
	for i in range(int(a[2]) if a.size() > 2 else 0, 12, int(a[3]) if a.size() > 3 else 1):
		var c: Crawler; var door: Vector3; var to: Array
		if tower: door = Vector3(83.4, -5.2, 9.6); c = await at(2, Vector3(66.5, -5.2, 14.0), -PI * 0.5); to = [Vector2(85.2, 9.6), Vector2(89, 16), Vector2(93, 17), Vector2(97, 17)]
		else:
			door = Vector3(97.5, -7.6, 3.0); c = await at(3, door, 0.0); var h: Vector3 = m.place.HEAD; var d := Vector3(sin(m.place.FACES), 0, cos(m.place.FACES))
			to = [Vector2(97.5, -2), Vector2(h.x + d.x * 11.0, h.z + d.z * 11.0), Vector2(h.x + d.x * 2.4, h.z + d.z * 2.4)]
		await secs(1.0 + i * 5.0); w.put(door, -PI * 0.5 if tower else 0.0); await secs(0.3); goes += 1
		if c.state == Crawler.AWAY: bad += 1; print("  WRONG it isn't there")
		var t := 0.0; var clear_ := not careful; var was := false; var seen := false; w.stick = Vector2.ZERO
		while not clear_ and t < 150.0 and not m.busy:
			await physics_frame; t += 1 / 60.0
			if m.busy: break
			var it := Vector2(c.position.x, c.position.z); var way := Vector2(c.way.x, c.way.z); var me := Vector2(w.position.x, w.position.z); var goal: Vector2 = to[-1]
			clear_ = c.state == Crawler.WALK and c.light_at(w.cam.global_position) == 0.0 and it.distance_to(me) > 7.0 and way.dot(me - it) < 0.0 and (not tower or way.dot(goal - it) < 0.3 * it.distance_to(goal))
		waited += t; never += 0 if clear_ else 1
		for q in to:
			for k in 60 * 40:
				if m.busy: break
				go(q.x, q.y); await physics_frame
				if m.busy: break
				seen = seen or c.hunting() and not was; was = c.hunting()
				if Vector2(w.position.x, w.position.z).distance_to(q) < 0.5: break
		w.stick = Vector2.ZERO; caught += 1 if m.busy else 0; spotted += 1 if seen or m.busy else 0; await until(func(): return not m.busy, 12.0)
	print("ODDS %s %s: %d goes, seen %d, caught %d%s" % [a[0], a[1], goes, spotted, caught, ", waited %.0f s on average, no chance to go %d times" % [waited / goes, never] if careful else ""]); quit(bad)
