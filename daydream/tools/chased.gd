extends "res://tools/line.gd"
## The whole of the drowned baths with it awake: walks there, waits until it's going the other way, goes. Caught: from the start, as in the game.
## godot --headless --audio-driver Dummy --fixed-fps 60 --path daydream -s res://tools/chased.gd [-- careful | careless] [seconds to wait first]          (made from QA's play13.gd)
var careful := true; var seen := 0; var was := false; var stuck := 0
func look() -> void: if m.place.id == "drowned": var h: bool = m.place.crawler.hunting(); seen += 1 if h and not was else 0; was = h
func lost() -> bool: return m.busy or m.place.id != "drowned"


func walk(points: Array, run := true) -> void:
	for q in points:
		var last := w.position; var still := 0; var there := false; w.pitch = 0.0
		for i in 60 * 60:
			look(); if lost(): w.stick = Vector2.ZERO; return
			var d := Vector2(q[0] - w.position.x, q[1] - w.position.z)
			if d.length() < 0.45: there = true; break
			w.yaw = atan2(-d.x, -d.y); w.stick = Vector2(0, -1); w.run = run and d.length() > 1.5; await physics_frame
			if w.in_water and m.place.brink: w.jump()
			if i % 30 == 29:
				still = still + 1 if last.distance_to(w.position) < 0.25 else 0; last = w.position
				if still > 6: break
		w.stick = Vector2.ZERO
		if not there: stuck += 1; print("        couldn't get to ", q, " from ", w.position); w.put(Vector3(q[0], w.position.y + 0.1, q[1]), w.yaw)


func wait_for(to: Vector2) -> void:
	for i in 60 * 150:
		if not careful or lost(): return
		look(); await physics_frame; var c: Crawler = m.place.crawler
		if c.state == Crawler.AWAY:
			if i > 60: return
			continue
		var me := Vector2(w.position.x, w.position.z); var it := Vector2(c.position.x, c.position.z); var v := Vector2(c.way.x, c.way.z)
		if c.state == Crawler.WALK and c.light_at(w.cam.global_position) == 0.0 and it.distance_to(me) > 8.0 and v.dot(me - it) < 0.0 and (m.place.chain == 3 or it.distance_to(to) > 9.0 and v.dot(to - it) < 0.35 * it.distance_to(to)): return          # (in the hall it's enough that it's going away)


func low(n: int) -> bool: return await until(func(): return lost() or m.place.chain == n and m.place._going < 0.0 and absf(m.place._lv - m.place.LEVEL[n]) < 0.02, 40.0) and not lost()


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json")); m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; m.begin(); w = m.walker
	var a := OS.get_cmdline_user_args(); careful = not "careless" in a; var first := float(a[-1]) if a.size() > 0 and a[-1].is_valid_float() else 0.0; var got := 0; var won := false
	for life in 5:
		await go("drowned", Keep.STOPS + Keep.DEEP); var t := Engine.get_physics_frames(); var where := await through(first + life * 7.0); won = where == ""; print("        %s after %.0f s%s, seen %d times so far" % ["through" if won else "caught", (Engine.get_physics_frames() - t) / 60.0, "" if won else " (" + where + ")", seen])
		if won: break
		got += 1; await until(func(): return not m.busy and m.place.id == "train", 15.0)
	ok("%s, all the way, caught %d times" % ["careful" if careful else "careless", got], won and (got <= 1 or not careful)); ok("and nothing was in the way", stuck == 0); print("CHASED: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)


## "": out at the other end. Otherwise, where it got you.
func through(wait_: float) -> String:
	var p = m.place
	await walk([[0, 30], [0, 24], [-3.6, 18.2], [-7.6, 18.2], [-12.0, 18.2], [-12.2, 12.8]]); await use("chain"); if not await low(1): return "the first chain"
	await walk([[-12.0, 18.2], [-7.6, 18.2], [6.5, 8.0], [6.5, 1.0], [6.5, -3.0], [27.5, -2.5], [27.5, 3.0], [26.0, 14.0], [28.6, 14.0]]); await _spiral(30, 14); await walk([[31.2, 15.0], [33.7, 14.98], [36.6, 15.0], [38.65, 15.15]]); await _spiral(37.5, 14)
	await walk([[38.55, 15.2], [38.55, 17.8], [38.55, 20.6], [38.6, 21.5], [41.5, 21.5], [43.6, 21.5]]); await use("chain"); if not await low(2): return "the second chain"
	await walk([[43.6, 24.6], [48.6, 24.0], [58.6, 14.0], [62.0, 14.0], [65.6, 14.0]]); var ways := [[0, 2]]; for k in p.RIGHT: ways.append([p.DOORS[k][2], p.DOORS[k][3]])
	await walk(ways.map(func(r): return [64.5 + 4.0 * r[0] + 2.0, 4.0 + 4.0 * r[1] + 2.0])); await walk([[85.0, 9.5]]); await secs(wait_); await wait_for(Vector2(97, 17)); await walk([[89.0, 16.0], [93.0, 17.0], [97.0, 17.0]]); if lost(): return "round the tower"
	var up := []; for k in 37: var a := PI - 0.30 - (k + 0.5) * 0.332; up.append([101.0 + cos(a) * 2.7, 17.0 + sin(a) * 2.7])
	await walk(up); await walk([[101.0, 17.9]]); await use("chain"); if not await low(3): return "the third chain"
	up.reverse(); await walk(up); await walk([[97.0, 17.0], [92.0, 17.0], [92.0, 10.0], [97.5, 9.4], [97.5, 5.0], [97.5, 1.5]]); await secs(wait_ * 0.5); await wait_for(Vector2(60, -28))
	var d := Vector3(sin(p.FACES), 0, cos(p.FACES)); var h: Vector3 = p.HEAD; await walk([[97.5, -2.0], [h.x + d.x * 11.0, h.z + d.z * 11.0], [h.x + d.x * 5.0, h.z + d.z * 5.0], [h.x + d.x * 2.2, h.z + d.z * 2.2]]); if lost(): return "in the last hall"
	await secs(2.0); await use("yellow"); return "" if "drowned" in Keep.done else "at the very end"
