extends SceneTree
## Whether what lives in the drowned baths keeps to its own rules: godot --headless --audio-driver Dummy --fixed-fps 60 --path daydream -s res://tools/hunt.gd [-- far light hide bite door run menu sneak duck room again]   (all the way through while it hunts: tools/chased.gd)
var m; var w: Walker; var bad := 0
func ok(what: String, yes: bool) -> void: print("  ok    " if yes else "  WRONG ", what); bad += 0 if yes else 1
func secs(t: float) -> void: for i in int(t * 60): await physics_frame
func until(f: Callable, t: float) -> bool:
	for i in int(t * 60):
		await physics_frame
		if f.call(): return true
	return false
func at(chain: int, p: Vector3, yaw := 0.0) -> Crawler:          # in the baths, with that many chains pulled, there
	Keep.done = Keep.STOPS + Keep.DEEP; Keep.rode = true; Keep.past = true; Keep.at = "last"; Keep.part = {"drowned": {"chain": chain}}; m._arrive("drowned"); m.busy = false; w.held = false; w.put(p, yaw); w.stamina = 1.0; w.tired = false; await secs(0.2); return m.place.crawler
func put(c: Crawler, x: float, z: float, yaw: float) -> void: c.position = Vector3(x, c.ground, z); c.yaw = yaw; c.way = Vector3(sin(yaw), -0.25, cos(yaw)).normalized(); c.seen = 0.0; c.state = Crawler.STOP; c._for = 0.0
func go(x: float, z: float, run := true) -> void: var d := Vector2(x - w.position.x, z - w.position.z); w.yaw = atan2(-d.x, -d.y); w.stick = Vector2(0, -1); w.run = run and not w.tired
const NAMES := ["away", "watch", "walk", "stop", "saw", "hunt", "lost", "strike"]


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json")); m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; m.begin(); w = m.walker
	var all := OS.get_cmdline_user_args(); if all.is_empty(): all = ["far", "light", "hide", "bite", "door", "run", "menu", "sneak", "duck", "room", "again"]
	for t in all: print(t); await call("_" + t)
	print("HUNT: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)


## The first you see of it: out on the water, and then it isn't.
func _far() -> void:
	var c := await at(1, Vector3(6.5, -1.1, 1.6), 0.0); w.stick = Vector2(0, -1); ok("it's out there", await until(func(): return c.state == Crawler.WATCH, 12.0)); w.stick = Vector2.ZERO
	var d := c.position - w.position; w.yaw = atan2(-d.x, -d.z); await secs(1.0); ok("a long way off (%.0f m), its eyes over the water (%.2f)" % [Vector2(d.x, d.z).length(), c.eye.y - m.place._lv], d.length() > 25.0 and c.eye.y > m.place._lv + 0.05 and c.eye.y < m.place._lv + 0.7); ok("it throws no light, and doesn't hunt", c.lit == 0.0 and not c.hunting())
	ok("and it goes under", await until(func(): return c.state == Crawler.AWAY, 14.0)); await secs(3.0); ok("once", c.state == Crawler.AWAY)


## It sees you where its light is, and nowhere else.
func _light() -> void:
	var c := await at(2, Vector3(88.0, -5.2, 13.0)); await secs(0.5); ok("it's in the round one (%s)" % NAMES[c.state], c.state == Crawler.WALK); c.set_process(false)
	for q in [[Vector3(88.0, -5.2, 13.0), 8.0, 0.0, true, "in front of it"], [Vector3(88.0, -5.2, 13.0), 8.0, PI, false, "behind it"], [Vector3(88.0, -5.2, 13.0), 8.0, PI * 0.5, false, "beside it"]]:
		w.put(q[0], 0.0); var far: float = q[1]; put(c, 88.0, 13.0 + far, PI + q[2]); for i in 90: c._for = 0.0; c._look_to(Vector3(sin(c.yaw), -0.22, cos(c.yaw)), 9.0, 0.1); c._pose(0.016); c.lit = 1.0
		await physics_frame; ok("%s: %.2f" % [q[4], c.sees()], (c.sees() > 0.05) == q[3])
	put(c, 110.0, 17.0, -PI * 0.5); w.put(Vector3(91.0, -5.2, 17.0), 0.0); for i in 60: c._look_to(Vector3(-1, -0.2, 0), 9.0, 0.1); c._pose(0.016); c.lit = 1.0
	await physics_frame; ok("not through the tower", c.sees() == 0.0 and c.light_at(w.cam.global_position) == 0.0); c.set_process(true)


## Keep still, out of its light, and it goes by.
func _hide() -> void:
	var c := await at(2, Vector3(83.4, -5.2, 10.0), -PI * 0.5); await until(func(): return false, 0.1); w.put(Vector3(85.3, -5.2, 10.0), -PI * 0.5); await until(func(): return c.state == Crawler.WALK, 2.0); w.put(Vector3(83.2, -5.2, 11.6), -PI * 0.5); var most := 0.0; var near := 99.0; var stops := 0; var was := c.state
	for i in 60 * 130: await physics_frame; most = maxf(most, c.seen); near = minf(near, c.position.distance_to(w.position)); stops += 1 if c.state == Crawler.STOP and was != Crawler.STOP else 0; was = c.state
	ok("in the doorway's shadow for two minutes: it's as sure as %.2f, it came as near as %.1f m, it stopped to look %d times" % [most, near, stops], most < 1.0 and near < 10.0 and stops >= 2)


func _bite() -> void:
	Keep.beds = {"drowned": [[1.0, -1.1, 20.0, 3], [2.0, -1.1, 20.0, 2]], "hill": [[0.0, 0.0, 0.0, 1]]}; var c := await at(2, Vector3(88.0, -5.2, 13.0)); await secs(0.3); w.put(Vector3(88.0, -5.2, 15.0), 0.0); put(c, 88.0, 25.0, PI); var t := [0.0, 0.0]; var s := [0]
	var step := func(): t[0] += 1.0 / 60.0; if c.hunting() and t[1] == 0.0: t[1] = t[0]
	ok("it sees you", await until(func(): step.call(); return c.hunting(), 8.0)); ok("and has you", await until(func(): step.call(); return m.busy, 14.0)); print("        seen after %.1f s, caught after %.1f" % [t[1], t[0]])
	ok("you wake on the train", await until(func(): return m.place.id == "train" and not m.busy, 8.0)); ok("sitting", w.seat != null); ok("one flower's gone (%s)" % [Keep.beds], Keep.beds.drowned.size() == 2 and Keep.beds.drowned[1][3] == 1 and Keep.beds.hill.size() == 1); ok("and nothing's done there", not Keep.part.has("drowned") and Keep.next_stop() == "drowned")
	m.get_up(); m._arrive("drowned"); await secs(0.3); ok("all of it from the start (chain %d, at %s)" % [m.place.chain, w.position], m.place.chain == 0 and w.position.z > 30.0)
	for i in 5: Keep.lose("drowned")
	ok("none left to take, and that's all right", Keep.beds.is_empty() and not Keep.lose("drowned")); Keep.beds = {}


## It can't get into the tower, and it gives up.
func _door() -> void:
	var c := await at(2, Vector3(92.0, -5.2, 17.0), -PI * 0.5); await secs(0.3); w.put(Vector3(92.0, -5.2, 17.0), -PI * 0.5); put(c, 90.0, 6.6, 0.15); ok("it sees you", await until(func(): return c.hunting(), 8.0)); var up := []; for k in 9: var a := PI - 0.30 - (k + 0.5) * 0.332; up.append(Vector2(101.0 + cos(a) * 2.7, 17.0 + sin(a) * 2.7))
	for q in [Vector2(95.0, 17.0), Vector2(97.4, 17.0)] + up: for i in 240: go(q.x, q.y); await physics_frame; if Vector2(w.position.x, w.position.z).distance_to(q) < 0.4: break
	w.stick = Vector2.ZERO; ok("you're in (%s), and it isn't" % w.position, not m.busy and m.place.id == "drowned" and w.position.y > -4.2); var inside := 99.0
	var gave := [false]; for i in 60 * 30: await physics_frame; inside = minf(inside, Vector2(c.position.x - 101.0, c.position.z - 17.0).length()); gave[0] = gave[0] or c.state == Crawler.WALK
	ok("it stays out of it (%.1f m from the middle)" % inside, inside > 9.0); ok("and goes back to what it was doing", gave[0] and m.place.id == "drowned")


## Out in the hall, with it ahead of you: seen from as far as it can see, can you still get to the mouth?
func _run() -> void:
	var wins := []
	for from in [[Vector2(88, -9), Vector2(74, -18), 14.0], [Vector2(74, -19), Vector2(64, -10), 12.0], [Vector2(66, -24), Vector2(74, -34), 12.0], [Vector2(97, -3), Vector2(86, -12), 14.0]]:
		var c := await at(3, Vector3(from[0].x, -7.8, from[0].y)); await secs(0.4); w.put(Vector3(from[0].x, -7.8, from[0].y), 0.0); var d: Vector2 = from[0] - from[1]; put(c, from[1].x, from[1].y, atan2(d.x, d.y)); await until(func(): return c.hunting(), 6.0); var hunted := c.hunting(); var d2 := Vector3(sin(m.place.FACES), 0, cos(m.place.FACES)); var h: Vector3 = m.place.HEAD; var t := 0
		for q in [Vector2(h.x + d2.x * 10.4, h.z + d2.z * 10.4), Vector2(h.x + d2.x * 2.4, h.z + d2.z * 2.4)]: for i in 60 * 50: go(q.x, q.y); await physics_frame; t += 1; if m.busy or Vector2(w.position.x, w.position.z).distance_to(q) < 0.5: break
		w.stick = Vector2.ZERO; print("        from %s, seen from %.0f m (%s): %s after %.1f s, %.1f m to go" % [from[0], d.length(), hunted, "caught" if m.busy else "there", t / 60.0, Vector2(w.position.x - h.x, w.position.z - h.z).length() - 2.4]); wins.append(not m.busy); await until(func(): return not m.busy, 12.0)
	ok("most of the time (%d of %d)" % [wins.count(true), wins.size()], wins.count(true) >= 2)


func _menu() -> void:
	var c := await at(2, Vector3(88.0, -5.2, 13.0)); await secs(0.3); var was := c.position; m.menu(true); await secs(3.0); ok("it waits while you're in the menu", c.position.distance_to(was) < 0.05); m.menu(false); await secs(1.5); ok("and then it doesn't", c.position.distance_to(was) > 0.2)


## All of it, the way it's meant to be done: wait until it's going the other way, then go. From the rooms to the tower, up, down, out of the gate and into the mouth.
func _sneak() -> void:
	var through := 0; var tries := 4
	for n in tries:
		var c := await at(2, Vector3(81.6, -5.2, 10.0), -PI * 0.5); w.put(Vector3(85.0, -5.2, 10.0), -PI * 0.5); await secs(0.6 + n * 9.0); var t := [0.0]; var hunted := [0]; var was := [false]
		var step := func(): t[0] += 1.0 / 60.0; hunted[0] += 1 if c.hunting() and not was[0] else 0; was[0] = c.hunting(); return m.busy
		var clear_way := func(to: Vector2) -> bool:          # is it going somewhere else, and not near where I'm going?
			var d := Vector2(c.position.x - w.position.x, c.position.z - w.position.z); var q := Vector2(c.position.x, c.position.z); return c.state == Crawler.WALK and c.light_at(w.cam.global_position) == 0.0 and d.length() > 8.0 and Vector2(c.way.x, c.way.z).dot(-d) < 0.5 * d.length() and (m.place.chain == 3 or q.distance_to(to) > 9.0 and Vector2(c.way.x, c.way.z).dot(to - q) < 0.35 * q.distance_to(to))
		var leg := func(to: Array, hold := true) -> bool:
			if hold: w.stick = Vector2.ZERO; for i in 60 * 120: step.call(); await physics_frame; if clear_way.call(Vector2(to[-1][0], to[-1][1])): break
			for q in to:
				for i in 60 * 30:
					go(q[0], q[1]); await physics_frame
					if step.call(): return false
					if Vector2(w.position.x - q[0], w.position.z - q[1]).length() < 0.5: break
			w.stick = Vector2.ZERO; return true
		var ok_: bool = await leg.call([[92.0, 16.0], [95.0, 17.0], [97.4, 17.0]]); var t1: float = t[0]
		if ok_:
			m.place.chain = 3; m.place._lv = m.place.LEVEL[3]; m.place._alive = 0.0; m.place._going = -1.0; w.put(Vector3(97.5, -7.6, 3.0), 0.0); await secs(0.5); var h: Vector3 = m.place.HEAD; var d := Vector3(sin(m.place.FACES), 0, cos(m.place.FACES))
			ok_ = await leg.call([[97.5, 0.6]], false) and await leg.call([[h.x + d.x * 10.4, h.z + d.z * 10.4], [h.x + d.x * 2.4, h.z + d.z * 2.4]])
		print("        try %d: %s; to the tower in %.0f s, all of it in %.0f, seen %d times" % [n + 1, "through" if ok_ else "caught", t1, t[0], hunted[0]]); through += 1 if ok_ else 0; w.stick = Vector2.ZERO; await until(func(): return not m.busy, 12.0)
	ok("with some care you get through (%d of %d)" % [through, tries], through >= tries - 1)


## Under the water it can't see you: sat down in the way it goes, it goes by; and if it was after you, it comes and looks, and goes away.
func _duck() -> void:
	var c := await at(2, Vector3(86.3, -5.2, 15.0), PI); await secs(0.5); ok("you can get under (%.2f deep)" % m.place.wade(w.position), m.can_duck()); m.sit_here(); await secs(1.5); ok("and you're under it: %.2f" % (w.cam.global_position.y - m.place._lv), w.cam.global_position.y < m.place._lv - 0.2 and w.in_water)
	var most := 0.0; var near := 99.0; for i in 60 * 100: await physics_frame; most = maxf(most, c.seen); near = minf(near, c.position.distance_to(w.position)); if c.hunting(): break
	ok("it went by, %.1f m away, and was never surer than %.2f" % [near, most], near < 5.0 and most < 0.3 and not m.busy); ok("nothing grows while you hold your breath", m.count == 0); m.get_up(); await secs(1.0); ok("and up", not w.in_water and w.seat == null and w.cam.global_position.y > m.place._lv + 0.5)
	c = await at(2, Vector3(88.0, -5.2, 10.0)); w.put(Vector3(88.0, -5.2, 10.0), 0.0); put(c, 88.0, 23.5, PI); ok("it's after you", await until(func(): return c.state == Crawler.HUNT, 8.0)); m.sit_here(); near = 99.0; var gave := false
	for i in 60 * 30: await physics_frame; near = minf(near, c.position.distance_to(w.position)); gave = gave or c.state == Crawler.WALK; if m.busy or gave: break
	ok("under in time: it came to %.1f m, looked, and went away" % near, gave and not m.busy)
	c = await at(2, Vector3(88.0, -5.2, 15.0)); w.put(Vector3(88.0, -5.2, 17.5), 0.0); put(c, 88.0, 23.0, PI); await until(func(): return c.state == Crawler.STRIKE, 8.0); m.sit_here(); ok("too late: it has you", await until(func(): return m.busy, 6.0)); await until(func(): return not m.busy, 12.0)


## The small rooms, as far as their doorway, are out of its reach.
func _room() -> void:
	for q in [Vector2(83.5, 9.5), Vector2(84.2, 9.5), Vector2(84.8, 9.5), Vector2(94.6, 17.0)]:
		var c := await at(2, Vector3(86.0, -5.2, 9.5)); await secs(0.4); w.put(Vector3(q.x, -5.2, q.y), -PI * 0.5); var seen := 0; var was := false
		for i in 60 * 100: await physics_frame; seen += 1 if c.hunting() and not was else 0; was = c.hunting(); if m.busy: break
		ok("stood at %s for 100 s (it saw you %d times)" % [q, seen], not m.busy); await until(func(): return not m.busy, 12.0)


## Caught somewhere you'd already finished, or before you should have been there: it's still that one next.
func _again() -> void:
	var before := Keep.STOPS + Keep.DEEP
	for q in [["the first time", before, "last", false], ["two stops further on", before + ["drowned", "nobody"], "nobody", false], ["after the ending", Keep.line(), "late", true], ["early on, from the menu", ["hill", "verge"], "verge", false]]:
		var c := await at(2, Vector3(88.0, -5.2, 13.0)); await secs(0.3); Keep.done = q[1].duplicate(); Keep.at = q[2]; Keep.ended = q[3]; Keep.beds = {"late": [[0.0, 0.0, 0.0, 3]]}; w.put(Vector3(88.0, -5.2, 15.0), 0.0); put(c, 88.0, 25.0, PI); await until(func(): return m.busy, 14.0); m.ui._queue.clear()
		await until(func(): return m.place.id == "train" and not m.busy, 8.0); await secs(2.6); ok("%s: next is %s, the train's dark (%s), and you think '%s'" % [q[0], Keep.next_stop(), m.place.night, m.ui._said], Keep.next_stop() == "drowned" and m.place.night and m.ui._said == "caught_flower"); ok("one of three flowers, though they're at a later stop (%s)" % [Keep.beds], Keep.beds.late[0][3] == 2)
		Keep.done = []; Keep.back = ""; Keep.open(); ok("and it's remembered", Keep.next_stop() == "drowned"); m.get_up(); await secs(0.3); m.place._off(); await until(func(): return m.place.id == "drowned" and not m.busy, 10.0); ok("off there, from the start", m.place.id == "drowned" and m.place.chain == 0); m.visited("drowned"); ok("and once it's done, it's done (%s)" % Keep.next_stop(), Keep.back == "" and Keep.next_stop() != "drowned"); Keep.ended = false
