extends Node3D
## Every place you can start or come back to - each realm's start and every checkpoint: is there floor under
## it, is the body clear of walls, does it stay put (no falling, no being pushed out), and can you walk away
## from it (not boxed in)? Run headless:
##   godot --headless --path . res://tests/spawn_probe.tscn -- [zone ...]

const ZONES := ["bedroom", "city", "remember", "maze", "deep", "seabed", "abyss", "compression", "tenement", "above",
	"blackout", "stilllife", "openspace", "pattern", "quiet", "rest1", "rest2", "rest3"]
var failures := 0


func _ready() -> void:
	Game.boot(self)
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	var only := Array(OS.get_cmdline_user_args()).filter(func(a): return not String(a).begins_with("--"))
	for z in (only if not only.is_empty() else ZONES):
		Game.hud.close_menu()
		Game.enter_zone(z)
		Game.set_mode("game")
		await get_tree().create_timer(0.6).timeout
		var spots := {"start": Game.zone.player_start()}
		var table = Game.zone.get("CHECKPOINTS")
		if table is Dictionary:
			for id in table:
				spots[id] = Transform3D(Basis(Vector3.UP, deg_to_rad(float(table[id][1]))), table[id][0])
		for id in Game.zone.checkpoint_spawns:
			var c: Array = Game.zone.checkpoint_spawns[id]
			spots[id] = Transform3D(Basis(Vector3.UP, deg_to_rad(float(c[1]))), c[0])
		for id in spots:
			await _check(z, id, spots[id])
	print("SPAWN PROBE: %d problem(s)" % failures)
	get_tree().quit()


func _check(zone: String, id: String, xf: Transform3D) -> void:
	var pl: Player = Game.player
	var space := get_world_3d().direct_space_state
	var p := xf.origin
	var notes := []
	# floor under it
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p + Vector3(0, -3.0, 0), 1)
	q.exclude = [pl.get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		notes.append("no floor within 3 m")
	elif absf(hit.position.y - p.y) > 0.6:
		notes.append("floor %.2f m off" % (hit.position.y - p.y))
	# the body clear of walls
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.6
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = cap
	sq.transform = Transform3D(Basis(), p + Vector3(0, 0.95, 0))
	sq.collision_mask = 1
	sq.exclude = [pl.get_rid()]
	var inside := space.intersect_shape(sq, 4)
	if not inside.is_empty():
		notes.append("inside %s" % inside.map(func(d): return String(d.collider.name)))
	# stays put
	pl.teleport(xf)
	pl.dread.set_values(0.0, 100.0)
	for i in 40:
		await get_tree().physics_frame
	var drift := pl.global_position - p
	if absf(drift.y) > 0.5 or Vector2(drift.x, drift.z).length() > 0.4:
		notes.append("moved %s" % drift.snapped(Vector3.ONE * 0.01))
	# room to walk
	var room := _room(space, pl.global_position)
	if room < 24:
		notes.append("boxed in (%d cells)" % room)
	if notes.is_empty():
		print("  ok    %-12s %-12s %s" % [zone, id, p.snapped(Vector3.ONE * 0.1)])
	else:
		failures += 1
		print("  FAIL  %-12s %-12s %s  %s" % [zone, id, p.snapped(Vector3.ONE * 0.1), ", ".join(notes)])


## Cells (0.5 m) you can walk to from here, up to 200.
func _room(space: PhysicsDirectSpaceState3D, start: Vector3) -> int:
	var seen := {Vector2i.ZERO: start.y}
	var queue := [Vector2i.ZERO]
	var head := 0
	while head < queue.size() and seen.size() < 200:
		var c: Vector2i = queue[head]
		head += 1
		var y: float = seen[c]
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n):
				continue
			var a := start + Vector3(c.x * 0.5, 0, c.y * 0.5)
			var b := start + Vector3(n.x * 0.5, 0, n.y * 0.5)
			a.y = y
			b.y = y
			var blocked := false
			for h in [0.55, 1.3]:
				var rq := PhysicsRayQueryParameters3D.create(a + Vector3(0, h, 0), b + (b - a).normalized() * 0.3 + Vector3(0, h, 0), 1)
				rq.exclude = [Game.player.get_rid()]
				if not space.intersect_ray(rq).is_empty():
					blocked = true
			if blocked:
				continue
			var fq := PhysicsRayQueryParameters3D.create(b + Vector3(0, 1.2, 0), b + Vector3(0, -3.0, 0), 1)
			fq.exclude = [Game.player.get_rid()]
			var hit := space.intersect_ray(fq)
			if hit.is_empty() or hit.position.y - y > 0.4 or y - hit.position.y > 1.0:
				continue
			seen[n] = hit.position.y
			queue.append(n)
	return seen.size()
