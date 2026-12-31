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
					if w[0] == "whistle": m.place._flying = 0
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
				if w[0] == "wet": m.lens.wet = float(w[1]); m.lens.set_meta("k", 1)         # just out of the water (1 to 0)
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
				if w[0] == "wait": Engine.time_scale = 6.0; var t := 0.0; while t < float(w[1]): await process_frame; t += root.get_process_delta_time()
				Engine.time_scale = 1.0
		m.ui._thought.visible = q[0] == "title"; m.ui._card.visible = false
		if OS.has_environment("BARE"): m.ui.visible = false
		if has_meta("thick"):
			for n in m.place.find_children("*", "GeometryInstance3D", true, false):
				if n.material_override is ShaderMaterial and n.material_override.get_shader_parameter("beam") != null: var v: Vector4 = n.material_override.get_shader_parameter("beam"); n.material_override.set_shader_parameter("beam", Vector4(v.x, v.y, v.z, v.w * get_meta("thick")))
		m.lens._swell = 0.0; m.lens._glass.set_shader_parameter("swell", 0.0)
		for i in 12: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + "/" + q[0] + ".png"); print("shot ", q[0], " fps ", Engine.get_frames_per_second(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " pictures ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6), " MB")
	quit()
