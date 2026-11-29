extends Node3D
## Where is it heavy? For each zone: flood-fill where you can walk (as fall_probe does), stand at a spread of
## those places, look four ways, and report the worst view: draw calls, objects, triangles, lights, plus the
## script and physics time per frame. Needs a display (xvfb-run).
##   xvfb-run godot --path . res://tests/perf_sweep.tscn -- [--low] [zone ...]

const ZONES := ["bedroom", "city", "remember", "maze", "deep", "seabed", "abyss", "compression", "tenement", "above",
	"blackout", "stilllife", "openspace", "pattern", "quiet"]
const STEP := 1.0
const SPOTS := 10


func _ready() -> void:
	# (always set both ways: the settings file remembers the last run)
	var low := OS.get_cmdline_user_args().has("--low")
	Settings.quality = 0.0 if low else 1.0
	Settings.render_scale = 0.65 if low else 1.0
	Settings.apply()
	Game.boot(self)
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	print("zone          worst view (draws)        draws  objs  tris(k)  |  most tris (k) at           |  nodes")
	var only := Array(OS.get_cmdline_user_args()).filter(func(a): return not String(a).begins_with("--"))
	for z in (only if not only.is_empty() else ZONES):
		Game.hud.close_menu()
		Game.enter_zone(z)
		Game.set_mode("game")
		Game.hud.set_fade(0.0)
		await get_tree().create_timer(1.2).timeout
		await get_tree().physics_frame
		var spots := _spots()
		var worst := [0, 0, 0, Vector3.ZERO, 0.0]
		var most_tris := [0, Vector3.ZERO, 0.0]
		for p in spots:
			for yaw in [0.0, 90.0, 180.0, 270.0]:
				Game.player.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p + Vector3(0, 0.05, 0)))
				Game.player.dread.set_values(0.0, 100.0)
				for i in 3:
					await RenderingServer.frame_post_draw
				if Game.zone_type != z or Game.in_sequence:
					# this spot is a way out (the realm ended, or a sequence began): skip it, come back
					Game._cancel_sequences()
					Game.hud.close_menu()
					Game.enter_zone(z)
					Game.set_mode("game")
					Game.hud.set_fade(0.0)
					await get_tree().create_timer(1.0).timeout
					break
				var d := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				var o := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
				var t := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
				if d > worst[0]:
					worst = [d, o, t, p, yaw]
				if t > most_tris[0]:
					most_tris = [t, p, yaw]
		print("%-12s  %-24s  %5d  %5d  %7d  |  %6d  %-20s  |  %5d" % [z, str(worst[3].snapped(Vector3.ONE)) + " %d" % worst[4],
			worst[0], worst[1], int(worst[2] / 1000), int(most_tris[0] / 1000), str(most_tris[1].snapped(Vector3.ONE)) + " %d" % most_tris[2],
			get_tree().get_node_count()])
	get_tree().quit()


## A spread of places you can walk to from the start.
func _spots() -> Array:
	var space := get_world_3d().direct_space_state
	var start: Vector3 = Game.player.global_position
	var origin := Vector3(snappedf(start.x, STEP) + 0.23, 0, snappedf(start.z, STEP) + 0.27)
	var seen := {Vector2i(0, 0): start.y}
	var order := [Vector2i(0, 0)]
	var head := 0
	while head < order.size() and order.size() < 40000:
		var c: Vector2i = order[head]
		head += 1
		var y: float = seen[c]
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb: Vector2i = c + dd
			if seen.has(nb):
				continue
			var a := origin + Vector3(c.x * STEP, y, c.y * STEP)
			var b := origin + Vector3(nb.x * STEP, y, nb.y * STEP)
			var blocked := false
			for h in [0.55, 1.3]:
				var q := PhysicsRayQueryParameters3D.create(a + Vector3(0, h, 0), b + (b - a).normalized() * 0.3 + Vector3(0, h, 0), 1)
				if not space.intersect_ray(q).is_empty():
					blocked = true
			if blocked:
				continue
			var fq := PhysicsRayQueryParameters3D.create(b + Vector3(0, 1.2, 0), b + Vector3(0, -6.0, 0), 1)
			var hit := space.intersect_ray(fq)
			if hit.is_empty() or hit.position.y - y > 0.4 or y - hit.position.y > 3.0:
				continue
			seen[nb] = hit.position.y
			order.append(nb)
	var out := []
	for i in SPOTS:
		var c: Vector2i = order[int(float(i) / SPOTS * (order.size() - 1))]
		out.append(origin + Vector3(c.x * STEP, seen[c], c.y * STEP))
	return out
