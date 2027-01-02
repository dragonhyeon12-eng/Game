extends SceneTree
## Photographs for checking: godot --path daydream -s res://tools/look.gd -- <out dir> <name:place:x,y,z:yaw:pitch[:dusk[:lang]]> ...
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[0]; Keep.auto = false
	var m = load("res://main.tscn").instantiate(); root.add_child(m)
	for i in 3: await process_frame
	Keep.auto = false; m.ui._veil.visible = false; Keep.picture = int(OS.get_environment("TIER")) if OS.has_environment("TIER") else Lens.MEDIUM
	if OS.has_environment("HISS"): Keep.hiss = float(OS.get_environment("HISS"))
	if OS.has_environment("BEND"): Keep.fisheye = float(OS.get_environment("BEND"))
	m.lens.like(); m.place.like()
	if OS.has_environment("DONE"): Keep.done = Array(OS.get_environment("DONE").split(",", false)); Keep.rode = not Keep.done.is_empty(); Keep.past = Keep.done.any(func(d): return d in Keep.DEEP); Keep.at = Keep.done[-1] if not Keep.done.is_empty() else ""; Keep.part = JSON.parse_string(OS.get_environment("PART")) if OS.has_environment("PART") else {}; m._arrive("station")
	if OS.has_environment("THICK"): set_meta("thick", float(OS.get_environment("THICK")))
	for s in a.slice(1):
		var q := s.split(":"); if m.mode == "title" and q[0] != "title": m.begin()
		if q.size() > 6: Keep.lang = q[6]
		if q[1] != m.place.id: m._arrive(q[1])
		if q.size() > 2 and q[2] != "":
			var p := q[2].split_floats(","); m.walker.put(Vector3(p[0], p[1] if m.place.field == null or p[1] != 0.0 else m.place.field.height(p[0], p[2]) + 0.03, p[2]), float(q[3]), float(q[4])); m.walker.set_physics_process(false)
		if q.size() > 5: m.place.dusk = float(q[5]) - 0.001; m.place.dusk_to = float(q[5])
		if q.size() > 7:
			for d in q[7].split(","):                      # e.g. whistle*8,wait*3
				var w := d.split("*"); for k in int(w[1]) if w[0] != "wait" else 0:
					for sp in m.place.spots: if sp.say is String and sp.say == w[0] and (not sp.when.is_valid() or sp.when.call()): sp.act.call(); break
					if w[0] == "whistle" and m.place.id == "verge": m.place._flying = 0
				if w[0] == "grown": m.place._meadow(1.0)
				if w[0] == "bare": m.ui._root.visible = false
				if w[0] == "rest":
					m.walker.set_physics_process(true)
					for i in 20: await process_frame
					m.walker.pitch = float(q[4]); m.sit_here(); Engine.time_scale = 6.0
					for i in 900:
						if m.count >= int(w[1]): break
						await process_frame
				if w[0] == "end":
					m.ui._veil.visible = true; Keep.done = Keep.STOPS.duplicate(); m.place._meadow(1.0); m.walker.set_physics_process(true); m.sit_here(); Engine.time_scale = 3.0; m.finale()
					for i in 2000:
						if i % 10 == 9: root.get_texture().get_image().save_png(out + "/" + q[0] + "_%d.png" % i)
						if not m.busy and i > 20: break
						await process_frame
				if w[0] == "menu": m.menu(true)
				if w[0] == "turn": m.walker.yaw = float(w[1]); m.walker._look_to.x = m.walker.yaw
				if w[0] == "boat" and m.place.has_method("_aboard"): m.place._aboard(); m.place._sail = float(w[1]); m.place._boat.position = m.place._path.sample_baked(m.place._sail); for i in 30: m.place.tick(0.03)
				if w[0] == "fowl":                            # both kinds, four ways each, in front of you
					var c: Transform3D = m.walker.cam.global_transform
					for i in 10:
						var kind: String = ["gull", "small"][i / 5]; var fo := Fowl.flier(m.place, kind, 1.0 if i < 5 else 3.6); fo.n.global_position = c * Vector3((i % 5 - 2) * 0.72, 0.38 - (i / 5) * 0.72, -2.0); fo.n.rotation.y = m.walker.cam.global_rotation.y + [2.2, 0.7, 2.5, 3.6, 1.5][i % 5]; fo.sit.visible = i % 5 == 0; fo.fly.visible = i % 5 != 0
						fo.mat.set_shader_parameter("beat", [0.0, 0.2, 1.57, 3.5, 4.71][i % 5]); fo.mat.set_shader_parameter("fold", 0.0); if i % 5 == 1: fo.mat.set_shader_parameter("flap", 0.0)
				if w[0].begins_with("hands_"):                # hands_untie*1.2: at it, that far ahead; hands_walk, hands_run, hands_fright
					var job: String = w[0].trim_prefix("hands_"); m.hands.main = null; m.hands._up = 1.0
					for i in 40:
						if job == "fright": m.hands._fright = 1.0
						elif job == "run": m.walker.running = 1.0; m.walker._bob = 0.4; m.walker.velocity = Vector3(3, 0, 0)
						elif job == "walk": m.walker._bob = 0.4; m.walker.velocity = Vector3(1.4, 0, 0)
						elif job == "swim": m.walker.in_water = true; m.walker.surface = m.walker.position.y + 1.3; m.walker.velocity = Vector3(1, 0, 0)
						elif job != "idle": m.hands.work(job, m.walker.cam.global_transform * Vector3(0, -0.12, -float(w[1])))
						m.hands.main = m; m.hands._process(0.05)
					m.hands.main = null
				if w[0] == "doze": m.lens.hold_ = float(w[1])          # eyes half shut (0 to 1)
				if w[0] == "haul": m.place._climb_ = {"from": Vector3(1.73, -1.48, -8.0), "to": Vector3(2.41, 0.02, -8.0), "t": 0.0}; m.walker.in_water = true; m.hands.reach("rail", Vector3(2.15, 0.02, -8.0), 9.0); for i in 40: if m.place._climb_.get("t", 2.0) < float(w[1]): m.place.climbing(m.walker, 0.03)
				if w[0] == "crowd": for i in int(float(w[1]) * 30.0): m.place.crowd.step(1.0 / 30.0, m.walker.position)
				if w[0] == "haul": await process_frame; await process_frame; m.place.set_process(false); m.walker.set_physics_process(false)
				if w[0] == "spin": m.lens.set_process(false); m.lens._glass.set_shader_parameter("sweep", Vector2(float(w[1]), 0.0))          # turning (how much of the picture's width)
				if w[0] == "wet": m.lens.wet = float(w[1]); m.lens._glass.set_shader_parameter("wet", m.lens.wet); m.lens.set_meta("k", 1)         # just out of the water (1 to 0)
				if w[0] == "under": m.walker.in_water = true; m.walker.surface = 9.0; for i in 12: await process_frame
				if w[0] == "thumbs": m.touch.used = true; m.walker.stamina = float(w[1]); m.walker.run = true
				if w[0] == "lamps":
					for i in 3: m.place._pull(i)
				if w[0] == "stars":                        # that many of them, about where you're looking; all seven make the kite
					for i in int(w[1]): var way := Vector3(sin(m.walker.yaw + PI + (i - 3) * 0.19), 0.45 + 0.22 * ((i * 5) % 4), cos(m.walker.yaw + PI + (i - 3) * 0.19)).normalized(); var n = m.place._star(way); n.material_override.set_shader_parameter("strength", 0.95); m.place.stars.append({"n": n, "way": way})
					if int(w[1]) >= 7 and not m.place.kite: m.place._kite()
				if w[0] == "nudge": var n: Array = m.place.next(); m.place._told = 0; m.ui.say(n[0] + "_b"); if n[1] != null: m.place._show(n[1])
				if w[0] == "choose": m.menu(true); m.ui.choose(m.ride)
				if w[0] == "sail":
					var back: Vector3 = m.walker.position; var by: float = m.walker.yaw; Engine.time_scale = 4.0
					for n in int(w[1]):
						m.place._take(n); m.walker.put(Vector3(-2.75, 0.02, -2.0 - n), -PI * 0.5)
						for i in 12: await process_frame
						m.place._float()
						for i in 30: await process_frame
					m.walker.put(back, by)
				if w[0] == "wade":                         # steps in the water ahead of you, one after another, the last one just now
					for k in int(w[1]):
						var b := Basis(Vector3.UP, m.walker.yaw); m.lens.air.ring(m.walker.position + b * Vector3(0.15 if k % 2 else -0.15, 0, -3.9 + k * 0.62)); m.lens.air._rings[-1][2] = (int(w[1]) - 1 - k) * 0.5 + 0.3
				if w[0] == "wait": Engine.time_scale = 6.0; var t := 0.0; while t < float(w[1]): await process_frame; t += root.get_process_delta_time()
				Engine.time_scale = 0.02 if w[0] == "wade" else 1.0
		m.ui._thought.visible = q[0] == "title"; m.ui._card.visible = false
		if OS.has_environment("BARE"): m.ui.visible = false
		if has_meta("thick"):
			for n in m.place.find_children("*", "GeometryInstance3D", true, false):
				if n.material_override is ShaderMaterial and n.material_override.get_shader_parameter("beam") != null: var v: Vector4 = n.material_override.get_shader_parameter("beam"); n.material_override.set_shader_parameter("beam", Vector4(v.x, v.y, v.z, v.w * get_meta("thick")))
		m.lens._swell = 0.0; m.lens._glass.set_shader_parameter("swell", 0.0)
		for i in 12: await process_frame
		await RenderingServer.frame_post_draw
		if OS.has_environment("TALLY"): _tally(m)
		if OS.has_environment("DUMP"): _dump(m, OS.get_environment("DUMP") + "/" + q[0])
		root.get_texture().get_image().save_png(out + "/" + q[0] + ".png"); print("shot ", q[0], " fps ", Engine.get_frames_per_second(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " pictures ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6), " MB")
	quit()


## TALLY=1: what's drawn from here, by where it hangs and what of: how many, and how many triangles before the plainer ones are used.
func _tally(m) -> void:
	var by := {}; var eye: Camera3D = m.get_viewport().get_camera_3d() if m.lens.eye is SubViewport == false else m.lens.eye.get_camera_3d(); var walls := eye.get_frustum()
	for n in m.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree(): continue
		var box: AABB = n.global_transform * n.get_aabb(); var d: float = box.get_center().distance_to(eye.global_position); if n.visibility_range_end > 0.0 and d > n.visibility_range_end + n.visibility_range_end_margin or d < n.visibility_range_begin: continue
		if walls.any(func(w: Plane): return w.distance_to(box.get_support(-w.normal)) > 0.0): continue
		var mesh: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null); if mesh == null: continue
		var many: int = 1 if n is MeshInstance3D else (n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count); var t := 0
		for i in mesh.get_surface_count(): t += (mesh.surface_get_array_index_len(i) if mesh is ArrayMesh and mesh.surface_get_array_index_len(i) > 0 else mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()) / 3 * many
		var k: String = "%s %s %s" % [n.get_parent().name.rstrip("0123456789@"), n.get_class().left(5), str(mesh.get_meta("group", mesh.resource_name if mesh.resource_name != "" else (n.material_override.shader.resource_path.get_file() if n.material_override is ShaderMaterial else "")))]; var e: Array = by.get_or_add(k, [0, 0]); e[0] += mesh.get_surface_count(); e[1] += t
	var l := by.keys(); l.sort_custom(func(x, y): return by[x][1] > by[y][1]); var sum := [0, 0]
	for k in l: sum[0] += by[k][0]; sum[1] += by[k][1]
	print("tally ", sum); for k in l.slice(0, 40): print("tally   ", by[k], "  ", k)


## What the camera's own pictures look like: what the second eye sees, the air, the bloom.
func _dump(m, to: String) -> void:
	var l := {"below": m.lens.below, "air": m.lens.air._b, "thick": m.lens.air._a, "soft": m.lens._soft[-1]}
	for k in l:
		var i: Image = l[k].get_texture().get_image()
		if i: i.save_png("%s_%s.png" % [to, k])
