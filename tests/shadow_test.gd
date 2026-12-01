extends Node3D
## BLACKOUT's shadow people: they turn up in the dark out of sight, come nearer only while you're not looking, never
## step into the light, step back into the dark when stared at, and one that reaches you in the dark takes you.
##   godot --headless --path . res://tests/shadow_test.tscn [-- --shot <png>]   (the shot needs a window: xvfb-run)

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
	var d := (p - pl.camera.global_position).normalized()
	pl.rotation.y = atan2(-d.x, -d.z)
	pl.head.rotation.x = asin(clampf(d.y, -1, 1))
	pl._pitch = pl.head.rotation.x


func _run() -> void:
	await wait(1.0)
	Game.start_at("blackout")
	await wait(1.0)
	var z := Game.zone as BlackoutZone
	z.no_dark_death = true
	check(z._folk.size() == BlackoutZone.FOLK, "%d of them, waiting" % z._folk.size())
	var t := 0.0
	while z._folk_spots.size() < 200 and t < 20.0:
		await wait(0.2)
		t += 0.2
	check(z._folk_spots.size() > 200, "dark ground out of doors to stand on (%d spots)" % z._folk_spots.size())
	var indoors := z._folk_spots.filter(func(s): return Rect2(-70, 36, 12, 8).has_point(Vector2(s.x, s.z)))
	check(indoors.is_empty(), "...none inside the petrol station shop")
	# make them turn up now
	for f in z._folk:
		f.respawn = 0.0
	await wait(0.5)
	var shown := z._folk.filter(func(f): return (f.node as Node3D).visible)
	check(shown.size() >= 3, "they turn up (%d)" % shown.size())
	var p := Game.player.global_position
	var placed_ok := shown.all(func(f): var d: float = (f.node as Node3D).global_position.distance_to(p); return d >= 11.0 and d <= 26.0 and not z._lit((f.node as Node3D).global_position))
	check(placed_ok, "...in the dark, 11-26 m off")
	# looking away: they come; never into the light
	var f0: Dictionary = shown[0]
	var s0: ShadowPerson = f0.node
	var d0 := s0.global_position.distance_to(p)
	look_at_point(Game.player.global_position + (Game.player.global_position - s0.global_position).normalized() * 5.0 + Vector3(0, 1.6, 0))
	await wait(2.0)
	var d1 := s0.global_position.distance_to(Game.player.global_position)
	check(d1 < d0 - 0.2 or not s0.visible, "back turned: nearer (%.1f -> %.1f m)" % [d0, d1])
	check(z._folk.all(func(f): return not (f.node as Node3D).visible or not z._lit((f.node as Node3D).global_position)), "...and none of them in the light")
	# look at one (out in the open, in plain view): it stops; stare, and it goes
	var eye := Game.player.camera.global_position
	for sp in z._folk_spots:
		var dd: float = sp.distance_to(Game.player.global_position)
		if dd > 8.0 and dd < 14.0 and not z._lit(sp) and Observation.line_clear(eye, sp + Vector3(0, 1.3, 0)):
			s0.global_position = sp
			s0.visible = true
			f0.seen = 0.0
			break
	if s0.visible:
		var before := s0.global_position
		t = 0.0
		var stayed := true
		while s0.visible and t < 5.0:
			look_at_point(s0.head_position())
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			if s0.visible and s0.global_position.distance_to(before) > 0.05:
				stayed = false
		check(stayed, "watched, it doesn't move")
		check(not s0.visible, "stared out, it steps back into the dark (%.1f s)" % t)
	if "--shot" in OS.get_cmdline_user_args():
		# one in the dark in front of you, for a picture
		var s1: ShadowPerson = z._folk[1].node
		var spot := Vector3.ZERO
		var best := 999.0
		for sp in z._folk_spots:                 # dark ground, 7-11 m away, nearest the edge of the light
			var dd: float = sp.distance_to(Game.player.global_position)
			if dd > 7.0 and dd < 11.0 and not z._lit(sp) and dd < best:
				best = dd
				spot = sp
		s1.global_position = spot
		s1.visible = true
		s1.pose = ShadowPerson.HUNCH
		s1.face(Game.player.global_position)
		for f in z._folk:
			f.respawn = 999.0
		look_at_point(s1.global_position + Vector3(0, 1.4, 0))
		z._folk[1].seen = -999.0
		await wait(0.6)
		var a := OS.get_cmdline_user_args()
		get_viewport().get_texture().get_image().save_png(a[a.find("--shot") + 1])
	# one reaches you in the dark: it takes you
	z.no_dark_death = false
	var f2: Dictionary = z._folk[2]
	var s2: ShadowPerson = f2.node
	var pd := Game.player.global_position
	if z._lit(pd):
		for spot in z._folk_spots:
			if not z._lit(spot):
				Game.player.teleport(Transform3D(Basis(), spot + Vector3(0, 0.05, 0)))
				break
	await wait(0.2)
	s2.visible = true
	s2.global_position = Game.player.global_position + Vector3(1.2, 0, 0.4)
	f2.seen = 0.0
	look_at_point(Game.player.global_position + Vector3(-5, 1.6, 0))
	t = 0.0
	while not Game.in_sequence and t < 3.0:
		await wait(0.1)
		t += 0.1
	check(Game.in_sequence, "one reaches you in the dark: it takes you")
	print("SHADOW TEST PASSED" if failures == 0 else "SHADOW TEST FAILED (%d)" % failures)
	get_tree().quit(failures)
