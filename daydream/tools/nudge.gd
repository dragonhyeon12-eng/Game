extends SceneTree
## Stands about in every place, not finding what to do, and checks that the nudges come (and don't when they shouldn't):
## godot --headless --path daydream -s res://tools/nudge.gd [-- stuck | more | quiet]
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
	ok("%s: a thought after %.0f s, a plainer one %.0f s later" % [k, a, b], a > 25.0 and b > 25.0)

func go(id: String) -> void:
	m._arrive(id); m.walker.held = false
	for i in 4: await process_frame

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json"))
	m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; Keep.lang = "en"
	await process_frame
	Engine.time_scale = 12.0; Engine.max_physics_steps_per_frame = 60; m.begin()
	for k in Words.T: if k.begins_with("n_"): ok("%s has both languages" % k, Words.T[k].size() == 2 and Words.T[k][0] != "" and Words.T[k][1] != "") if Words.T[k].size() != 2 else null
	var part := OS.get_cmdline_user_args(); if part.is_empty(): part = ["stuck", "more", "quiet"]
	if "stuck" in part:
		await stuck("n_off")
		await go("hill"); await stuck("n_kite"); m.place._take(); await stuck("n_post"); m.place._tie(); await stuck("n_house")
		await go("verge"); await stuck("n_whistle"); m.place._whistle(); await stuck("n_more"); m.place.finish(); await stuck("n_drain")
		await go("pool"); await stuck("n_boat"); m.place._take(0); await stuck("n_float"); m.place.sent = 5; m.place.holding = -1; m.place.finish(); await stuck("n_back")
		await go("terrace"); await stuck("n_tea"); await m.place._pour(); await stuck("n_chair"); m.place.finish(); await stuck("n_tree")
		await go("cloud"); await stuck("n_sit")
	if "more" in part:
		await go("baths"); await stuck("n_light"); m.place.finish(); await stuck("n_back")
		await go("arches"); await stuck("n_cord"); m.place.lit = [true, true, true]; await stuck("n_star"); m.place.finish(); await stuck("n_roof")
	if "quiet" in part:
		await go("cloud")
		# resting is not being stuck
		for s in m.place.spots: if s.say is String and s.say == "sit": s.act.call(); break
		m.ui._said = ""; ok("nothing's said about it while you sit", await hears("n_sit_b", 25.0) < 0.0)
		m.get_up(); ok("getting up too soon is noticed", await hears("n_soon", 12.0) >= 0.0)
		# nor is being on the way
		await go("hill"); m.place._take(); m.walker.stick = Vector2(0, -1); ok("nothing's said on the way up", await hears("n_post_a", 22.0) < 0.0); m.walker.stick = Vector2.ZERO
		Keep.done = Keep.STOPS.duplicate(); await go("train"); await stuck("n_end"); Keep.ended = true; m.ui._said = ""; ok("after the ending, quiet", (await hears("n_end_b", 90.0)) < 0.0 and m.ui._said == "")
	print("NUDGE: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)
