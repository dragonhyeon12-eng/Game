extends SceneTree
## Running, jumping, getting out of holes, going under water, and the kite and the house: godot --headless --fixed-fps 60 --path daydream -s res://tools/legs.gd [-- move | holes[=stop,stop] | kite]
var m; var bad := 0
func ok(what: String, yes: bool) -> void:
	print("  ok    " if yes else "  WRONG ", what)
	if not yes: bad += 1
func secs(t: float) -> void: for i in int(t * 60): await physics_frame
func go(id: String) -> void: m._arrive(id); m.busy = false; m.walker.held = false; await secs(0.5)

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json"))
	m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; m.begin();
	var part := OS.get_cmdline_user_args(); if part.is_empty(): part = ["move", "holes", "kite"]
	var w: Walker = m.walker
	if "move" in part:
		await go("hill"); w.put(Vector3(20, m.place.field.height(20, 30) + 0.1, 30), PI * 0.5); await secs(0.5); w.stick = Vector2(0, -1); await secs(1.5); var a := Vector2(w.velocity.x, w.velocity.z).length(); ok("walks (%.1f m/s)" % a, a < 1.6)
		ok("and it costs nothing", w.stamina == 1.0); w.run = true; await secs(1.5); var b := Vector2(w.velocity.x, w.velocity.z).length(); ok("runs (%.1f m/s)" % b, b > 3.0); ok("which uses breath (%.2f)" % w.stamina, w.stamina < 0.9)
		await secs(8.0); ok("until there's none", w.tired and not w.run); w.run = true; await secs(0.3); ok("then not at once", w.running < 0.9); w.stick = Vector2.ZERO; await secs(8.0); ok("it comes back", w.stamina > 0.99 and not w.tired)
		await go("baths"); var y0 := w.position.y; w.jump(); var top := y0
		for i in 60: await physics_frame; top = maxf(top, w.position.y)
		ok("jumps (%.2f m)" % (top - y0), top - y0 > 0.5 and w.is_on_floor())
		w.put(Vector3(3.0, 0.02, -6.0), PI * 0.5); await secs(0.3); w.stick = Vector2(0, -1); w.run = true; await secs(0.25); w.jump(); var low := 9.0; var deep := false; var most := 0.0
		for i in 240: await physics_frame; low = minf(low, w.cam.global_position.y); most = maxf(most, m.lens.wet); deep = deep or w.in_water
		w.stick = Vector2.ZERO; ok("jumps in and goes under (eye %.2f)" % low, deep and low < -0.2 and most == 1.0); await secs(3.0); ok("comes up wet", w.cam.global_position.y > -0.1 and m.lens.wet < 1.0)
		await secs(8.0); ok("and dries", m.lens.wet == 0.0)
		ok("still in the water, at the side", w.in_water); w.yaw = -PI * 0.5; w.stick = Vector2(0, -1); await secs(1.2); w.stick = Vector2.ZERO; await secs(0.4); w.jump(); await secs(0.7); ok("dives", w.cam.global_position.y < -0.2); await secs(4.0)
	var holes := Array(part).filter(func(a): return a.begins_with("holes"))
	if not holes.is_empty():
		var hop: bool = not "walk" in part
		for id in (holes[0].split("=")[1].split(",") if "=" in holes[0] else Keep.line()):
			await go(id); var r: Rect2 = m.place.bounds; var stuck := []; var n := 0; var out: bool = m.place.field != null; var step: float = {"verge": 0.4, "hill": 7.0, "suburbia": 7.3, "highwires": 7.1, "mall": 2.3, "complex": 2.1, "last": 2.1, "station": 1.3}.get(id, 1.3); var enough := 4.0 if out else 1.6
			if id == "verge": r = Rect2(-3.4, -16.5, 5.0, 8.0)      # (the drain and its hollow, the kerb, and the bank beside them)
			if id == "suburbia": r = Rect2(-14, -108, 60, 112)
			for from_y in {"mall": [16.5, 11.5, 6.5, 1.5, -3.5], "complex": [1.5, -1.6]}.get(id, [60.0 if out else 1.5]):
				var x := r.position.x + 0.5
				while x < r.end.x:
					var z := r.position.y + 0.5
					while z < r.end.y:
						var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y, z), Vector3(x, (-3.0 if out else from_y - 4.4), z)); q.exclude = [w.get_rid()]; q.hit_from_inside = true; var hit := root.world_3d.direct_space_state.intersect_ray(q)
						if hit and hit.normal.y > 0.5 and (not out or hit.position.y < m.place.field.height(x, z) + 0.6):
							w.put(hit.position + Vector3(0, 0.05, 0), 0.0); var from := w.position; var far := 0.0; n += 1
							var body := PhysicsShapeQueryParameters3D.new(); var ball := SphereShape3D.new(); ball.radius = 0.24; body.shape = ball; body.transform.origin = from + Vector3(0, 0.95, 0); body.exclude = [w.get_rid()]
							if root.world_3d.direct_space_state.intersect_shape(body, 1).is_empty():        # (not set down inside something; walls are hollow to the physics, so under 0.6 m counts as inside one too)
								for k in 8:
									w.put(from, k * PI * 0.25); w.stick = Vector2(0, -1); w.stamina = 1.0
									for i in 260:
										w.run = hop; await physics_frame; far = maxf(far, Vector2(w.position.x - from.x, w.position.z - from.z).length())
										if hop and i % 50 == 30 and not w.in_water: w.jump()
										if far > enough: break
									if far > enough: break
								if far <= enough and far > 0.6: stuck.append("%.1f,%.1f,%.1f (%.1f m)" % [x, from.y, z, far])
						z += step
					x += step
			w.stick = Vector2.ZERO; ok("%s: you can get away from all %d places %s" % [id, n, stuck.slice(0, 10)], stuck.is_empty() and n > 20)
	if "kite" in part:
		await go("hill"); var p = m.place; p._take(); var c0 := {"in": 0, "seen": 0, "at": ""}
		var check := func() -> void:
			var pts: Array = p._tail.duplicate(); for c in [Vector3(0, 0.5, 0), Vector3(0, -0.53, 0), Vector3(0.4, 0, 0), Vector3(-0.4, 0, 0)]: pts.append(p.kite.to_global(c))
			for q in pts:
				c0.seen += 1; var in_box: bool = absf(q.x) < 3.4 and absf(q.z - p.Z) < 2.7 and q.y < p.y + 5.3 - absf(q.x) * 0.72
				if in_box: c0["in"] += 1; c0.at = str(q)
		for i in 24:                            # up the hill, then twice round the house, close
			w.put(Vector3(0, p.field.height(0, 20 - i * 3.6) + 0.1, 20 - i * 3.6), 0.0)
			for j in 40: await process_frame; check.call()
		for i in 72:
			var an := i * TAU / 36.0; var x := sin(an) * 4.3; var z: float = p.Z + cos(an) * 4.0; w.put(Vector3(x, p.field.height(x, z) + 0.4, z), 0.0)
			for j in 25: await process_frame; check.call()
		ok("the kite keeps out of the house while you carry it (%d of %d points in it) %s" % [c0["in"], c0.seen, c0.at], c0["in"] == 0 and c0.seen > 1000); c0["in"] = 0
		w.put(Vector3(1.4, p.y + 0.1, p.Z + 7.4), 0.0); p._tie()
		for j in 1500: await process_frame; check.call()
		ok("and once it's tied (%d)" % c0["in"], c0["in"] == 0)
	print("LEGS: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)
