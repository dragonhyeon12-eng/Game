extends SceneTree
## The crowd at the first station: nobody sinks into the stairs, floats over them, or walks through a wall. godot --headless --path daydream -s res://tools/people.gd
func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json")); var m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; m.begin()
	m._arrive("station"); m.busy = false; for i in 4: await physics_frame
	var c = m.place.crowd; var space := root.world_3d.direct_space_state; var bad := 0; var low := 0.0; var high := 0.0; var used := {}; var said := {}
	for f in 60 * 45:
		await physics_frame
		if f % 6: continue
		for k in c.all.size():
			var q: Dictionary = c.all[k]
			if q.p.z < 0.6 or (q.to.is_empty() and f > 0): continue
			var on: bool = q.p.z > 7.9 and absf(q.p.x - c.steps.x) < 2.3
			if on: used[k] = true; var e: float = q.p.y - c.tread(q.p.z); low = minf(low, e); high = maxf(high, e)
			var s := PhysicsPointQueryParameters3D.new(); s.position = q.p + Vector3(0, 1.1, 0); s.exclude = [m.walker.get_rid()]
			if not space.intersect_point(s, 1).is_empty() and not said.has(k): said[k] = true; bad += 1; print("  WRONG someone in a wall at ", q.p)
	if low < -0.03 or high > 0.20: bad += 1
	if used.size() < 7: bad += 1
	print("  %d came down; at most %.2f m into a step, %.2f m over one" % [used.size(), -low, high]); var left: int = c.all.filter(func(q): return q.p.z > 7.8).size(); if left: bad += 1; print("  WRONG %d still on the stairs" % left)
	print("PEOPLE: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)
