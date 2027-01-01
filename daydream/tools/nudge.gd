extends SceneTree
## Stands about in every place, not finding what to do, and checks that the nudges come (and don't when they shouldn't):
## godot --headless --path daydream -s res://tools/nudge.gd [-- stuck | more | line | line2 | line3 | night | night2 | quiet]
var m; var bad := 0
func ok(what: String, yes: bool) -> void:
	print("  ok    " if yes else "  WRONG ", what)
	if not yes: bad += 1

## Wait for something to be thought: -> how many seconds it took, or -1.
func hears(k: String, most: float) -> float:
	var t := 0.0
	while t < most:
		await process_frame
		t += root.get_process_delta_time()
		if m.ui._said == k: return t
	return -1.0

func stuck(k: String) -> void:
	var a: float = await hears(k + "_a", 75.0); var b: float = await hears(k + "_b", 60.0) if a >= 0.0 else -1.0
	ok("%s: a thought after %.0f s, a plainer one %.0f s later" % [k, a, b], a > 12.0 and b > 12.0)

func go(id: String) -> void:
	m._arrive(id); m.walker.held = false
	for i in 4: await process_frame

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json"))
	m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; Keep.lang = "en"
	await process_frame
	Engine.time_scale = 12.0; Engine.max_physics_steps_per_frame = 60; m.begin()
	for k in Words.T: if k.begins_with("n_"): ok("%s has both languages" % k, Words.T[k].size() == 2 and Words.T[k][0] != "" and Words.T[k][1] != "") if Words.T[k].size() != 2 else null
	var part := OS.get_cmdline_user_args(); if part.is_empty(): part = ["stuck", "more", "line", "line2", "line3", "night", "night2", "quiet"]
	if "stuck" in part:
		Keep.rode = true; await go("train"); await stuck("n_off")
		await go("hill"); await stuck("n_kite"); m.place._take(); await stuck("n_post"); m.place._tie(); await stuck("n_house")
		await go("verge"); await stuck("n_whistle"); m.place._whistle(); await stuck("n_more"); m.place.finish(); await stuck("n_drain")
		await go("pool"); await stuck("n_boat"); m.place._take(0); await stuck("n_float"); m.place.sent = 5; m.place.holding = -1; m.place.finish(); await stuck("n_back")
		await go("terrace"); await stuck("n_tea"); await m.place._pour(); await stuck("n_chair"); m.place.finish(); await stuck("n_tree")
		await go("cloud"); await stuck("n_sit")
	if "more" in part:
		await go("baths"); await stuck("n_light"); m.place.finish(); await stuck("n_back")
		await go("arches"); await stuck("n_cord"); m.place.lit = [true, true, true]; await stuck("n_star"); m.place.finish(); await stuck("n_roof")
	if "line" in part:
		Keep.rode = true; Keep.past = true; Keep.done = Keep.STOPS.duplicate(); await go("station"); m.place._come = 0.5; await stuck("n_board")
		await go("suburbia"); await stuck("n_string"); m.walker.put(m.place.BOXES[0].origin + Vector3(3, 0.1, 1.5), 0.0); await stuck("n_knot"); m.place.free = 3; m.place.finish(); await stuck("n_chimney")
		await go("complex"); await stuck("n_panel"); m.place._shove(true); await stuck("n_wheel"); m.place.water = 1; await stuck("n_ledge"); m.place.water = 2; await stuck("n_low")
	if "line2" in part:
		Keep.rode = true; Keep.past = true; Keep.done = Keep.STOPS + ["suburbia", "complex"]
		await go("highwires"); await stuck("n_crank"); m.walker.put(m.place.CRANKS[0] + Vector3(4, 0.1, 3), 0.0); await stuck("n_wind"); for w in m.place._down: w.up = 1.0
		await stuck("n_signal"); m.place._go(); await stuck("n_far")
		await go("mall"); await stuck("n_arch"); m.walker.put(Vector3(0, 10.05, 17), 0.0); await stuck("n_bulb"); m.place.shelf = [false, false, false]; m.place.hand = 3; await stuck("n_first")
	if "line3" in part:
		Keep.rode = true; Keep.past = true; Keep.done = Keep.STOPS + ["suburbia", "complex", "highwires"]; await go("mall"); m.place.shelf = [false, false, false]; m.place.hand = 3; m.walker.put(Vector3(-9, 5.05, 3), 0.0); await stuck("n_shut"); m.place.open_.across = true; m.place.lit[1] = true; m.walker.put(Vector3(9, 5.05, 0), 0.0); await stuck("n_left"); m.place.lit = [false, false, false, false, false]; await stuck("n_esc"); m.walker.put(Vector3(0, 0.05, 9), 0.0); await stuck("n_lift"); m.place.finish(); await stuck("n_park")
		await go("last"); m.place._left = 99.0; for i in 2: m.place.done_ = i; await stuck(["n_power", "n_points"][i])
		m.place.done_ = 2; await until_(func(): return m.place._where_ == "here"); await stuck("n_last_get"); m.place._take_(0); await stuck("n_last_put0"); m.place.has = -1; m.place.back = 3; await stuck("n_lamp"); m.place.done_ = 3; await stuck("n_cross")
	if "night" in part and not Keep.NIGHT.is_empty():
		Keep.rode = true; Keep.past = true; Keep.done = Keep.STOPS + Keep.DEEP; await go("train"); await stuck("n_lamp_get"); m.place._take(); ok("then where to get off", m.place.next()[0] != "n_lamp_get")
		await go("drowned"); await stuck("n_chain"); m.place.chain = 1; m.place._going = -1.0; await stuck("n_drowned_in"); m.walker.put(Vector3(33.7, 2.2, 14.98), 0.0); await stuck("n_drowned_over")
		if "nobody" in Keep.NIGHT: await go("nobody"); await stuck("n_ring"); for q in [[1, "n_heap"], [2, "n_hedge"], [3, "n_thread"]]: m.place.stage = q[0]; m.place._out = -1.0; await stuck(q[1])
		if "lines" in Keep.NIGHT: await go("lines"); await stuck("n_wire"); for q in [[1, "n_pipes"], [2, "n_wreck"]]: m.place.stage = q[0]; m.place._after = -1.0; await stuck(q[1])
	if "night2" in part and not Keep.NIGHT.is_empty():
		Keep.rode = true; Keep.past = true; Keep.done = Keep.STOPS + Keep.DEEP
		if "closing" in Keep.NIGHT: await go("closing"); await stuck("n_cl_up"); for q in [[0, Vector3(16, 0.1, 6), "n_cl_in"], [0, Vector3(-4, 0.1, 12), "n_cl_umb"], [0, Vector3(-19, 0.1, 4), "n_cl_off"], [1, Vector3(-4, 0.1, 6), "n_cl_esc"], [1, Vector3(-9, 5.1, -22), "n_cl_wall"], [2, Vector3(-1.2, 5.1, -40), "n_cl_shop"]]: m.place.stage = q[0]; m.place._after = -1.0; m.walker.put(q[1], 0.0); await stuck(q[2])
		if "late" in Keep.NIGHT: await go("late"); await stuck("n_lt_points"); for q in [[1, Vector3(0, 0.1, 3), "n_lt_wall"], [1, Vector3(40, -1.0, -2), "n_lt_far"], [1, Vector3(76, -3, -1.8), "n_lt_wreck"], [1, Vector3(110, -11.9, 10), "n_lt_cabin"], [2, Vector3(110, -11.9, 10), "n_lt_climb"], [2, Vector3(136, -3.9, 5), "n_lt_clock"], [3, Vector3(145, -3.9, 5), "n_lt_door"], [3, Vector3(170, -11.9, 3), "n_lt_seat"]]: m.place.stage = q[0]; m.place._after = -1.0; m.walker.put(q[1], 0.0); await stuck(q[2])
	if "quiet" in part:
		await go("cloud")
		# resting is not being stuck
		for s in m.place.spots: if s.say is String and s.say == "sit": s.act.call(); break
		m.ui._said = ""; ok("nothing's said about it while you sit", await hears("n_sit_b", 25.0) < 0.0)
		m.get_up(); ok("getting up too soon is noticed", await hears("n_soon", 12.0) >= 0.0)
		# nor is being on the way
		await go("hill"); m.place._take(); m.walker.stick = Vector2(0, -1); ok("nothing's said on the way up", await hears("n_post_a", 22.0) < 0.0); m.walker.stick = Vector2.ZERO
		Keep.rode = true; Keep.past = false; Keep.done = Keep.STOPS.duplicate(); await go("train"); await stuck("n_end"); Keep.done = Keep.line(); Keep.past = true; Keep.ended = true; m.ui._said = ""; ok("after the ending, quiet", (await hears("n_end_b", 90.0)) < 0.0 and m.ui._said == "")
	print("NUDGE: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)


func until_(f: Callable) -> void:
	for i in 60 * 40:
		if f.call(): return
		await process_frame
