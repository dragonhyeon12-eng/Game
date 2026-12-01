extends Node3D
## STILL LIFE in the dark: the power goes (the shop floor really goes dark - lamps, signs, the air), the nearest
## mannequins step off their plinths and come for you while you can't see them, one right in front of you stops
## dead, the power comes back with them wherever they'd got to; one that reaches you takes you. And the gallery
## finale: the ambient light goes with the sections.
##   godot --headless --path . res://tests/stilllife_dark_test.tscn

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
	Game.start_at("stilllife")
	await wait(1.0)
	var z := Game.zone as StillLifeZone
	Game.player.teleport(Transform3D(Basis(), Vector3(0, 0.05, -20.0)))
	await wait(0.3)
	z._locked_in = true
	var amb0 := z._env.ambient_light_energy
	check(z._floor_lights.size() > 20 and z._power > 0.99, "the shop floor, lit (%d lamps)" % z._floor_lights.size())
	z._next_blackout = 0.0
	await wait(1.6)
	check(z._blackout_t > 0.0 and z._power < 0.1, "the power goes (%.2f)" % z._power)
	check(z._env.ambient_light_energy < amb0 * 0.2, "...and it's dark: the air too (ambient %.3f -> %.3f)" % [amb0, z._env.ambient_light_energy])
	var lamps_off := z._floor_lights.all(func(e): return (e[0] as Light3D).light_energy < float(e[1]) * 0.15)
	check(lamps_off and z._globes.all(func(g): return not g.visible), "...every lamp and globe out")
	check(z._emergency.any(func(e): return e.light_energy > 0.2), "...but for the green EXIT lights")
	check(z._chasers.size() >= 2, "the nearest of them come down off their plinths (%d)" % z._chasers.size())
	var m: Mannequin = z._chasers[0]
	var p := Game.player.global_position
	var d0 := m.global_position.distance_to(p)
	z._blackout_t = 30.0                    # (a long one, for the test)
	look_at_point(p + (p - m.global_position).normalized() * 5.0 + Vector3(0, 1.6, 0))     # back turned
	Game.player.dread.set_values(0.0, 100.0)
	await wait(1.5)
	var d1 := m.global_position.distance_to(Game.player.global_position)
	check(d1 < d0 - 1.5, "back turned in the dark: it comes (%.1f -> %.1f m)" % [d0, d1])
	check(m.pose in ["run_a", "run_b", "crawl"], "...running, in jerks (%s)" % m.pose)
	# right in front of you: it stops dead
	m.global_position = Game.player.global_position + Vector3(0, 0, -2.6)
	look_at_point(m.head_position())
	var held := m.global_position
	await wait(0.8)
	check(m.global_position.distance_to(held) < 0.05, "one right in front of you stops dead")
	# the power comes back: they're wherever they got to
	z._blackout_t = 0.01
	await wait(1.5)
	check(z._blackout_t < 0.0 and z._power > 0.9 and z._chasers.is_empty(), "the power comes back")
	check(m.global_position.distance_to(m.home) > 1.0, "...and they're not on their plinths any more")
	# one reaches you
	z._next_blackout = 0.0
	await wait(1.2)
	if not z._chasers.is_empty():
		var c: Mannequin = z._chasers[0]
		c.global_position = Game.player.global_position + Vector3(1.5, 0, 0)
		look_at_point(Game.player.global_position + Vector3(-5, 1.6, 0))
		var t := 0.0
		while not Game.in_sequence and t < 3.0:
			await wait(0.1)
			t += 0.1
	check(Game.in_sequence, "one reaches you in the dark: it takes you")
	await wait(14.0)
	# the gallery finale: the air darkens with the sections
	Game.start_at("stilllife")
	await wait(1.0)
	z = Game.zone as StillLifeZone
	Game.player.teleport(Transform3D(Basis(), Vector3(-1.6, StillLifeZone.STOREY + 0.05, StillLifeZone.GAL_Z0 - 4.0)))
	await wait(0.5)
	var a0 := z._env.ambient_light_energy
	z._begin_climax()
	await wait(9.0)
	check(z._env.ambient_light_energy < a0 * 0.75, "the gallery finale: darker as each section goes (%.3f -> %.3f)" % [a0, z._env.ambient_light_energy])
	print("STILLLIFE DARK TEST PASSED" if failures == 0 else "STILLLIFE DARK TEST FAILED (%d)" % failures)
	get_tree().quit(failures)
