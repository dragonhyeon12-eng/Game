extends SceneTree
## Somebody small walks each of the maps after the seventh stop, on foot, from where the train leaves them to the way out:
## godot --headless --fixed-fps 60 --path daydream -s res://tools/line.gd -- station | suburbia | complex | highwires | mall | last | night (with DARK=1: drowned | nobody | lines | closing | late)
var m; var w: Walker; var bad := 0; var trail := []          # (where it's been, for holes.gd: TRAIL=<file>)
func ok(what: String, yes: bool) -> void:
	print("  ok    " if yes else "  WRONG ", what)
	if not yes: bad += 1
func secs(t: float) -> void: for i in int(t * 60): await physics_frame
func until(f: Callable, t: float) -> bool:
	for i in int(t * 60):
		await physics_frame
		if f.call(): return true
	return false
func aim(p: Vector3) -> void: var d := p - w.cam.global_position; w.yaw = atan2(-d.x, -d.z); w.pitch = atan2(d.y, Vector2(d.x, d.z).length())
var round_it := false                    # (out in the open: step round whatever stands in the way, as anybody would)
func walk(points: Array, run := true) -> void:          # [x, z] each
	for q in points:
		var last := w.position; var still := 0; var there := false; w.pitch = 0.0
		for i in 60 * 90:
			var d := Vector2(q[0] - w.position.x, q[1] - w.position.z)
			if d.length() < 0.45: there = true; break
			w.yaw = atan2(-d.x, -d.y); w.stick = Vector2(0, -1) if not round_it or still == 0 or i % 30 > 22 else Vector2(1.0 if still % 4 < 2 else -1.0, 0.0); w.run = run and d.length() > 1.5; w.stamina = 1.0; await physics_frame
			if w.in_water and m.place.brink: w.jump()          # (up over the side)
			if i % 12 == 0: trail.append([m.place.id, Keep.done.size(), w.position.x, w.position.y, w.position.z])
			if m.busy: w.stick = Vector2.ZERO; return
			if i % 30 == 29:
				still = still + 1 if last.distance_to(w.position) < 0.25 else 0; last = w.position
				if still > 6: break
		w.stick = Vector2.ZERO
		if not there: ok("can get to %s (stopped at %s)" % [q, w.position], false); w.put(Vector3(q[0], w.position.y + 0.1, q[1]), w.yaw)
		await secs(0.1)
func use(say: String, i := 0, only := Callable()) -> bool:          # face what offers this, and do it, if the game would let you
	var l: Array = m.place.spots.filter(func(s): return s.say is String and s.say == say and (not s.when.is_valid() or s.when.call()) and (not only.is_valid() or only.call(s))); l.sort_custom(func(a, b): return a.at.distance_to(w.position) < b.at.distance_to(w.position))
	if l.size() <= i: ok("something here says '%s' (at %s)" % [say, w.position], false); return false
	aim(l[i].at); await process_frame; await process_frame; var got: bool = m.near != null and m.near.say is String and m.near.say == say
	if not got: ok("'%s' is offered from %s (offered: %s, it's at %s)" % [say, w.position, m.near.say if m.near else "-", l[i].at], false); l[i].act.call()
	else: m.act()
	await secs(0.2); return got
## The same way, a step to the side of it: along a wire, and not into the posts that hold it up.
func beside(l: Array, by := 0.62) -> Array:
	var o := []
	for i in l.size(): var d: Vector3 = l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]; d.y = 0; d = d.normalized() * by; o.append([l[i].x + d.z, l[i].z - d.x])
	return o

func go(id: String, done: Array) -> void:
	Keep.done = done.duplicate(); Keep.rode = not done.is_empty(); Keep.past = done.size() >= 7; Keep.at = done[-1] if not done.is_empty() else ""; Keep.part = {}; Keep.beds = {}
	m._arrive(id); m.mode = "play"; m.busy = false; w.held = false; await secs(0.5); ok("stands at %s" % w.position, w.is_on_floor())
func left() -> bool: return m.busy or m.place.id == "station" or m.place.id == "train"

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json"))
	m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; m.begin(); w = m.walker; var all := Keep.STOPS
	for id in OS.get_cmdline_user_args():
		print(id); m.sound.heard = []; await call("_" + id, all); await secs(0.2); listen(id)
	if OS.has_environment("TRAIL"): FileAccess.open(OS.get_environment("TRAIL"), FileAccess.WRITE).store_string(JSON.stringify(trail))
	print("LINE: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)

## Whether anything was heard on top of itself, or over and over at the same step.
func listen(id: String) -> void:
	var by := {}; var l := []
	for h in m.sound.heard: by.get_or_add(h[0], []).append(h[1])
	for n: String in by:
		if n.begins_with("step_"): continue
		var t: Array = by[n]; var twice := 0; var beat := 1; var most := 1
		for i in range(1, t.size()):
			if t[i] - t[i - 1] < 8: twice += 1
			beat = beat + 1 if i > 1 and absi((t[i] - t[i - 1]) - (t[i - 1] - t[i - 2])) < 4 and t[i] - t[i - 1] < 900 else 1; most = maxi(most, beat)
		if twice > 0 or most > 3 or t.size() > 25: l.append("%s: %d times, %d on top of itself, %d running on one beat" % [n, t.size(), twice, most])
	for q in l: print("  heard  ", id, " ", q)


func _station(all: Array) -> void:
	await go("station", []); ok("it's full of people (%d)" % m.place.crowd.all.size(), m.place.crowd.all.size() > 60); await walk([[-10.6, 5.5], [-10.6, 2.6]], false); ok("the train comes and opens", await until(func(): return m.place.open_ > 0.8, 40.0)); await secs(10.0); var on: int = m.place.crowd.all.filter(func(q): return q.p.z < -0.3).size(); ok("they get on (%d so far)" % on, on > 10)
	await walk([[-10.6, 1.2], [-10.6, -1.4]]); ok("and so do you", await until(func(): return m.place.id == "train", 12.0)); ok("the first ride", not Keep.rode and Keep.grown() < 0.2)
	for n in [3, 7, 8, 9, 10, 11]:
		await go("station", all.slice(0, n)); ok("nobody (after %d)" % n, m.place.crowd == null); var hard := {"n": 0}; var feel := func() -> bool:                 # (it's as solid going past as it is standing there)
			for x in range(-20, 21, 4): var q := PhysicsRayQueryParameters3D.create(Vector3(x + 0.0, 1.0, 0.02), Vector3(x + 0.0, 1.0, -1.0)); q.exclude = [w.get_rid()]; var hit: Dictionary = root.world_3d.direct_space_state.intersect_ray(q); if hit and hit.collider.get_parent().get_parent() == m.place.train: hard.n += 1
			return m.place.open_ > 0.8
		ok("the train opens", await until(feel, 30.0)); ok("and there's no walking through it (%d)" % hard.n, hard.n > 60); await walk([[-10.6, 4.0], [-10.6, 1.2], [-10.6, -1.4]]); ok("on it", await until(func(): return m.place.id == "train", 12.0))

func _suburbia(all: Array) -> void:
	await go("suburbia", all.slice(0, 7)); var p = m.place; await walk([[-4, -0.5], [40, 0], [66, 0], [71.15, -2.0], [71.15, -4.5]])
	var knot := func(n: int) -> void: await use("untie"); ok("knot %d comes undone" % n, await until(func(): return p.free == n, 8.0))
	await knot.call(1); await walk([[71.15, -1.0], [80, -1.0], [80, -26], [88.85, -27.0], [88.85, -30.5]]); await knot.call(2)
	await walk([[88.85, -27.0], [100, -26], [100, -52], [165.5, -52.5], [170, -54], [170, -60.6]]); await use("yellow"); await secs(1.5); ok("the yellow door's tied", p.free == 2 and absf(p._leaf.rotation.y) < 0.05)
	await walk([[170, -56], [171.15, -56.5]]); await use("untie"); await secs(1.0); await walk([[171.15, -52.0]]); await secs(1.0); ok("walking off leaves it tied", p.free == 2 and p._at_it < 0); await walk([[171.15, -56.5]]); await knot.call(3)
	ok("the door's open", p.finished); await walk([[170, -56], [170, -60.8]]); await secs(1.0); ok("it's swung open", p._leaf.rotation.y > 1.5); await walk([[170, -63.8], [170, -67.5]]); ok("down the stairs to the station (y %.1f)" % w.position.y, await until(func(): return left(), 6.0))
	# from the wrong end: the last one first, and out and back in between
	await until(func(): return not m.busy, 20.0); await go("suburbia", all.slice(0, 7)); p = m.place; p._loose(2); p._loose(0); await secs(1.0); ok("two, the wrong way round", p.free == 2 and not p.finished and p.undone(2) and not p.undone(1)); Keep.part = {"suburbia": {"knots": 5}}; m._arrive("suburbia"); p = m.place; await secs(0.5); ok("and they're still undone when you come back", p.free == 2 and p.next()[1].distance_to(p.BOXES[1].origin) < 2.0); p._loose(1); await secs(3.0); ok("then the door's open", p._leaf.rotation.y > 1.8 and p._leaf.get_meta("bar").collision_layer == 0)
	await go("suburbia", all.slice(0, 7)); w.put(Vector3(50, 0.05, -34), 0.0); await walk([[50, -36.5], [50.4, -37.6]]); ok("the house with the tea", m.place.has_meta("tea"))

func _complex(all: Array) -> void:
	await go("complex", all.slice(0, 8)); var p = m.place; await walk([[-4.6, -4.0]]); await use("panel"); await secs(2.6); await walk([[-4.6, -6.2], [-4.6, -8.2], [10, -9.2]]); await use("valve"); ok("hall 1 fills", await until(func(): return p._moving <= 0.0, 20.0) and p._level[0] > -0.2)
	await walk([[-4.6, -8.6], [-4.6, -4.0], [-1.4, 0.0], [1.6, 0.0], [21.9, 0.0]]); ok("swum across to the ledge (y %.2f)" % w.position.y, w.position.y > -0.1 and w.position.x > 21.0); await walk([[22.0, -5.5], [22.0, -8.6], [24, -9.2]]); await use("valve"); ok("it all goes to hall 2", await until(func(): return p._moving <= 0.0, 20.0) and p._level[1] > -0.2 and p._level[0] < -3.0)
	await walk([[22, -8.6], [22, -5.5], [21.2, 3.0], [18, 3.0], [17.2, 5.5], [17.2, 8.5], [25, 8.5], [32.2, 8.5], [33.8, 8.5], [33.8, 5.0]]); ok("under the ledge and up (y %.2f)" % w.position.y, w.position.y > -0.1); await walk([[34.0, 0.0], [54.0, 0.0], [54.0, -5.5], [54.0, -8.6], [56.0, -9.2]]); await use("valve"); ok("and to hall 3", await until(func(): return p._moving <= 0.0, 30.0) and p._level[2] > -0.2 and p.finished)
	await walk([[54.0, -8.6], [54.0, -5.5], [53.2, 3.0], [50.0, 3.0], [49.2, 5.5], [49.2, 8.5], [57, 8.5], [64.2, 8.5], [65.8, 8.5], [65.8, 5.0]]); ok("hall 3 (y %.2f)" % w.position.y, w.position.y > -0.1)
	await walk([[67.6, 1.0]]); await secs(20.0); ok("a boat (%s)" % p._boat.position, p._boat.position.distance_to(Vector3(70.6, 0, 1.2)) < 2.5)
	w.put(Vector3(80.0, -1.2, -5.0), 0.0); w.in_water = true; await secs(0.5); var low := 0.0
	for k in 3: w.sink = -3.4; w.yaw = 0.0; w.stick = Vector2(0, -1); for i in 100: await physics_frame; low = minf(low, w.position.y)
	w.stick = Vector2.ZERO; ok("the flowers under the water (down to %.1f, z %.1f)" % [low, w.position.z], p.has_meta("found")); w.stick = Vector2(0, 1); await secs(6.0); w.stick = Vector2.ZERO; ok("and out of there again (%s)" % w.position, w.position.z > -6.8); w.in_water = false; w.put(Vector3(67.6, 0.05, 1.0), -PI * 0.5); await secs(0.3)
	await use("aboard"); ok("it sails", p._sail >= 0.0); ok("to the station", await until(func(): return left(), 90.0))

func _highwires(all: Array) -> void:
	await go("highwires", all.slice(0, 9)); var p = m.place; await walk([[-56, 61.5]]); await use("whistle"); await secs(1.2); ok("they answer", p._song == 1 and p._flock[0].n.visible)
	var at := [[[-44, 60], [-32, 52], [-22, 43]], [[-11, 37], [-2, 25], [8, 12]], [[20, -4], [32, -20]]]
	for i in 3:
		await walk(at[i]); var s: Dictionary = p.spots.filter(func(q): return q.say is String and q.say == "crank" and q.at.distance_to(p.CRANKS[i]) < 2.0)[0]; var out: Vector3 = (s.at - p.CRANKS[i]) * Vector3(1, 0, 1); var by: Vector3 = p.CRANKS[i] + out.normalized() * 1.9; await walk([[by.x, by.z]]); await use("crank"); ok("wire %d goes up" % (i + 1), await until(func(): return p._down[i].up >= 1.0, 12.0))
	await secs(4.0)
	for k in 8: p._since = 0.0; p._whistle(); await secs(1.0)
	ok("the fog opens", p._clear); await walk([[37, -36], [33.6, -44.0]]); await use("signal"); ok("the barrier goes up", await until(func(): return p._arm[0].bar.collision_layer == 0, 5.0)); await walk([[30, -45], [30, -52], [30, -59]]); await secs(1.0); ok("and a wagon comes through after you", p._roll >= 0.0); await walk([[32, -63], [34, -66.6]]); await use("crawl"); ok("out", await until(func(): return left(), 6.0))

func _mall(all: Array) -> void:
	await go("mall", all.slice(0, 10)); var p = m.place; await walk([[0, 28], [0, 25], [0, 16.4]]); ok("down from the arch (y %.1f)" % w.position.y, absf(w.position.y - 10.0) < 0.1)
	await walk([[8, 16], [9, 12], [15.0, 12.2]]); await use("bulb_get"); await walk([[10, 12], [9.6, -5.6], [15.2, -5.6]]); await use("bulb_get"); await walk([[10.4, -6], [9, -18], [-9, -18], [-9.6, -11.5], [-12.8, -12.6]]); await use("bulb_get"); ok("three bulbs", p.hand == 3)
	await walk([[-9.8, -12], [-9.8, 17], [-2.3, 17.2]]); await use("bulb_in"); await secs(2.0); await use("bulb_out"); await secs(2.0); ok("the shutter stays up with the bulb out again", p.hand == 3 and not p.lit[0] and p._shut.first.k > 0.9); await walk([[-4.4, 16.6], [-4.4, 14.6], [-4.4, 5.4], [-4.4, 3.2], [-7.6, 3.2]]); ok("down the first one (y %.1f)" % w.position.y, absf(w.position.y - 5.0) < 0.1)
	await walk([[-8.0, -6.8]]); await use("bulb_in"); await secs(2.0); await use("bulb_out"); await secs(1.0); ok("and so does the next", p._shut.across.to == 1.0 and p._shut.across.k > 0.9 and p.hand == 3); await walk([[-9.4, -7.2], [-9.4, -11.2]])
	await walk([[-6, -18], [10, -18], [11.2, -3.6], [11.2, 1.0], [10.8, 9], [11.2, 14.6], [8.6, 18], [8.4, 25.2], [10.9, 25.2], [10.9, 18.0]]); ok("up the back stairs (y %.1f)" % w.position.y, w.position.y > 9.0); await use("unbolt"); await secs(2.0); await walk([[11.0, 15.0]]); ok("and through (z %.1f)" % w.position.z, w.position.z < 15.6)
	await walk([[10.9, 18], [10.9, 25.2], [8.4, 25.2], [8.6, 18], [11.2, 14.6], [10.8, 9], [11.2, 1.0], [11.2, -3.6], [10, -18], [-4, -17.5], [2.3, -17.2]]); await use("bulb_in"); await secs(2.0); await use("bulb_out"); await secs(1.0); await walk([[4.4, -16.8], [4.4, -14.6], [4.4, -5.4], [6.2, -4.4]]); ok("down the second (y %.1f), all three in hand" % w.position.y, absf(w.position.y) < 0.1 and p.hand == 3)
	await walk([[0, 0], [-10.6, -2.2]]); for i in 3: await use("bulb_in"); await secs(0.4)
	ok("the lift has them", p.inside == 3); await walk([[-10.6, 0], [-13.7, 0]]); await use("lift"); ok("down (y %.1f)" % w.position.y, await until(func(): return p.finished, 12.0)); await walk([[-9, 0], [20, 0], [22.6, -4.0], [26.6, -4.0]]); ok("out", await until(func(): return left(), 6.0))

func _last(all: Array) -> void:
	await go("last", all.slice(0, 11)); var p = m.place; await secs(9.0); ok("it goes without you", p._mine.position.x < -20.0); await walk([[-8.2, 3.0]]); await use("points"); ok("nothing, with no power", p.done_ == 0); await walk([[-14, 5.4], [-28.4, 5.6]]); await use("power"); ok("power", p.done_ == 1); await walk([[-14, 5.4], [-8.2, 3.0]]); await use("points"); ok("track", p.done_ == 2); await walk([[0, 3.4], [9.6, 3.0]]); await use("signal_on"); ok("not before everything's back", p.done_ == 2); await walk([[0, 3.2], [0, 0.5]]); ok("the gate's shut till it's here", w.position.z > 0.2)
	var get_ := [[1.05, -0.9], [0.35, -1.0], [0.55, -1.3]]; var keys := [["take_letter", "post_it"], ["boat", "float"], ["take_bulb", "fit_bulb"]]; var to := [[[0, 3.0], [6.9, 5.9]], [[0, 3.0], [6.0, 5.7], [14.0, 5.7], [17.0, 5.0]], [[0, 2.6], [4.4, 2.4]]]
	for i in 3:
		await walk([[0, 1.6]]); ok("wagon %d stops" % i, await until(func(): return p._where_ == "here" and p._gate_ >= 1.0 and absf(p._far - i * p.LONG) < 0.01, 30.0)); ok("goal %s" % [p.goal()], p.goal() == ["g_last_back", i, 3])
		await walk([[0, -0.7], get_[i]]); ok("on it (%.2f, %.2f, %.2f)" % [w.position.x, w.position.y, w.position.z], w.position.z < -0.5 and w.position.y > -0.05 and w.position.y < 0.25); await use(keys[i][0]); ok("got it", p.has == i)
		for s in [1.0, -1.0]:
			await walk([[0, -0.85]]); w.yaw = -s * PI * 0.5; w.stick = Vector2(0, -1); await secs(2.2); w.stick = Vector2.ZERO; ok("can't fall off it (%.1f, %.2f)" % [w.position.x, w.position.y], absf(w.position.x) < 4.1 and w.position.y > -0.05)
		await walk([[0, -0.9], [0, 1.0]] + to[i]); await use(keys[i][1]); ok("it's home", p.back == i + 1 and p.has < 0)
	await walk([[0, 3.0], [9.6, 3.0]]); ok("and it goes", await until(func(): return p._where_ == "", 30.0)); await use("signal_on"); ok("signals", p.done_ == 3)
	ok("the way across", await until(func(): return p._k >= 1.0, 30.0)); await walk([[0, 2.0], [0, -10.0]]); ok("over (y %.1f)" % w.position.y, w.position.y > -0.2); ok("the last train", await until(func(): return p._late == "open", 14.0)); await walk([[0.6, -9.2]]); ok("a minute late", await until(func(): return p._late == "gone", 24.0) and p.clock == 38.0); ok("it's over", await until(func(): return m.busy, 20.0) and "last" in Keep.done); ok("and then there's the train", await until(func(): return m.place.id == "train" and not m.busy, 90.0))


## 13: down through the water, up the tiles, through the rooms with the open eyes, round and round, and out by the mouth.
func _drowned(all: Array) -> void:
	await go("drowned", all + Keep.DEEP); var p = m.place; p.crawler.blind = true;          # (tools/hunt.gd is about that)
	var low := func(n: int) -> void: ok("chain %d" % n, p.chain == n); ok("and the water goes down", await until(func(): return p._going < 0.0 and absf(p._lv - p.LEVEL[n]) < 0.02, 30.0))
	await walk([[0, 30], [0, 24], [-3.6, 18.2], [-7.6, 18.2], [-12.0, 18.2], [-12.2, 12.8]]); ok("up on the shelf (%.2f)" % w.position.y, w.position.y > 0.2); await use("chain"); await low.call(1)
	await walk([[-12.0, 18.2], [-7.6, 18.2], [6.5, 8.0], [6.5, 1.0], [6.5, -3.0]]); ok("swimming in the big one", w.in_water); await _far(p); await walk([[27.5, -2.5], [27.5, 3.0]]); ok("in under the wall", w.position.z > 2.0)
	await walk([[26.0, 14.0], [28.6, 14.0]]); ok("out of the water, into the first tower (%.2f)" % w.position.y, w.is_on_floor() and w.position.y > -2.3 and not w.in_water)
	await _spiral(30, 14); ok("up it (%.2f)" % w.position.y, absf(w.position.y - 2.0) < 0.3); await walk([[31.2, 15.0], [33.7, 14.98], [36.6, 15.0]]); ok("over the beam (%.2f)" % w.position.y, absf(w.position.y - 2.0) < 0.3)
	await walk([[38.65, 15.15]]); await _spiral(37.5, 14); ok("up the second (%.2f)" % w.position.y, absf(w.position.y - 6.0) < 0.3); await walk([[38.55, 15.2], [38.55, 17.8], [38.55, 20.6], [38.6, 21.5], [41.5, 21.5], [43.6, 21.5]]); ok("out to the end (%.2f)" % w.position.y, absf(w.position.y - 5.9) < 0.4)
	await use("chain"); await low.call(2); await walk([[43.6, 24.6], [48.6, 24.0], [58.6, 14.0], [62.0, 14.0], [65.6, 14.0]]); ok("into the rooms (%.2f)" % w.position.y, w.position.x > 65.0 and w.position.y < -5.0)
	var ways := [[0, 2]]; for k in p.RIGHT: ways.append([p.DOORS[k][2], p.DOORS[k][3]])
	await walk(ways.map(func(r): return [64.5 + 4.0 * r[0] + 2.0, 4.0 + 4.0 * r[1] + 2.0])); ok("each of the doors with an open eye", w.position.x > 81.0); await walk([[86.0, 10.0], [89.0, 17.0], [93.0, 17.0], [97.0, 17.0]]); ok("in the round one (%.2f)" % w.position.y, w.position.y > -4.3)
	var up := []; for k in 37: var a := PI - 0.30 - (k + 0.5) * 0.332; up.append([101.0 + cos(a) * 2.7, 17.0 + sin(a) * 2.7])
	await walk(up); ok("up all of it (%.2f)" % w.position.y, absf(w.position.y - 3.1) < 0.3); await walk([[101.0, 17.9]]); await use("chain"); await low.call(3); up.reverse(); await walk(up); await walk([[97.0, 17.0], [92.0, 17.0], [92.0, 10.0], [97.5, 9.4], [97.5, 5.0], [97.5, 1.5], [97.5, -3.0]]); ok("out on the bottom (%.2f)" % w.position.y, w.position.y < -7.7 and w.position.z < -2.0)
	var d := Vector3(sin(p.FACES), 0, cos(p.FACES)); var h: Vector3 = p.HEAD; await walk([[h.x + d.x * 11.0, h.z + d.z * 11.0], [h.x + d.x * 5.0, h.z + d.z * 5.0], [h.x + d.x * 2.2, h.z + d.z * 2.2]]); ok("up to its mouth (%.2f)" % w.position.y, w.position.y > -4.9); await secs(2.0); await use("yellow"); ok("it's done", "drowned" in Keep.done); ok("and away", await until(func(): return m.place.id == "train" or m.busy, 12.0))


## Out over the deep: a long way, then a long way down, and back. There's no end to it, nothing down there, and nobody's put back where they started.
func _far(p) -> void:
	await walk([[20.0, -60.0], [20.0, -150.0]]); ok("a long way out (%.0f)" % w.position.z, w.position.z < -149.0 and w.in_water)
	var low := 0.0
	for i in 60 * 45:
		if i % 4 == 0: w.jump()
		await physics_frame; low = minf(low, w.position.y)
	ok("down and down (%.1f), and no floor" % low, low < -12.0 and w.in_water and w.position.z < -140.0); ok("and up again by itself", await until(func(): return w.position.y > p._lv - 1.6, 90.0))
	w.put(Vector3(20.0, w.position.y, -380.0), 0.0); await secs(0.5); ok("no way off the edge of it (%.0f)" % w.position.z, w.position.z < -370.0)
	w.put(Vector3(20.0, p._lv - 1.36, -150.0), 0.0); await secs(0.5); await walk([[20.0, -60.0], [6.5, -3.0]]); ok("back at the door", w.in_water and w.position.z > -4.0)


## Up the inside of a tower: a turn and a bit, from its south-east corner.
func _spiral(x: float, z: float) -> void: await walk([[x + 1.15, z + 1.15], [x + 1.15, z - 1.15], [x - 1.15, z - 1.15], [x - 1.15, z + 1.15], [x + 1.15, z + 1.15]], false)


## 14: three telephones, one after another; and then where the string goes.
func _nobody(all: Array) -> void:
	await go("nobody", all + Keep.DEEP + ["drowned"]); var p = m.place; var rang := func(n: int) -> void: ok("and then it goes dead", await until(func(): return p.stage == n and p._out < 0.0, 60.0))
	await walk([[-4, -0.5], [20, -1], [30, -5], [30.05, -9.2], [30.0, -11.8], [29.9, -13.0]]); ok("in the one that's leaning (%.2f)" % w.position.y, w.is_on_floor() and w.position.y > -0.5); await use("answer"); await rang.call(1)
	await walk([[30.05, -9.2], [30, -5], [43, -1], [44.6, -4.2], [53.5, -4.2], [60, -1], [60, -26], [62.4, -30], [63.6, -34], [69.0, -34.2]]); ok("up on the sunk one (%.2f)" % w.position.y, w.position.y > 1.6); await walk([[71.5, -34.2], [74.2, -34.2], [77.4, -34.9]]); ok("over the plank, on the ridge (%.2f)" % w.position.y, w.position.y > 5.2); await walk([[79.2, -35.0], [81.3, -35.2], [81.6, -35.6]]); ok("among the clocks (%.2f)" % w.position.y, absf(w.position.y - 4.88) < 0.15); await use("answer"); await rang.call(2)
	await walk([[81.6, -35.1], [82.4, -35.0], [84.4, -35.0], [85.6, -35.0], [88.7, -34.6], [92.0, -34.4], [96.0, -34.2]]); ok("down the other side (%.2f)" % w.position.y, w.position.y < 0.3); await walk([[95.2, -38.0], [95.0, -47.0], [94.0, -54.0]]); var way: Array = p.route(Vector2i(p.WAY_IN, 0), Vector2i(3, 0)); ok("there's a way through the hedges (%d)" % way.size(), way.size() > 8)
	await walk(way.map(func(c): var q: Vector3 = p.square(c); return [q.x, q.z])); await walk([[55.2, -61.6], [56.0, -61.7], [56.0, -63.6], [55.9, -64.3]]); ok("in at the door that's upside down (%.2f)" % w.position.y, w.position.y < 0.3 and w.position.z < -63.0); await use("answer"); await rang.call(3); ok("the string", p._string.visible and "nobody" in Keep.done)
	await walk([[56.0, -63.2], [56.0, -61.7], [54.6, -61.4]]); way = p.route(Vector2i(3, 0), Vector2i(3, 3)); await walk(way.map(func(c): var q: Vector3 = p.square(c); return [q.x, q.z])); await walk([[54.0, -74.6], [60, -77], [104, -78], [111.6, -72], [113.2, -66]]); ok("at the edge (%.2f)" % w.position.y, absf(w.position.y) < 0.3)
	await walk([[117.6, -59.4], [121.6, -53.6], [122.2, -50.4], [122.0, -48.4], [117.4, -43.9], [114.2, -40.9], [112.4, -43.5], [112.0, -49.0], [111.8, -51.6]]); ok("at the bottom (%.2f)" % w.position.y, absf(w.position.y + 11.0) < 0.3); await walk([[109.4, -51.6], [108.2, -51.6], [106.0, -51.6], [104.0, -51.6]], false); ok("and out", await until(func(): return m.place.id == "train" or m.busy, 10.0))


## 15: along the wire that hums, to one switch and another and another.
func _lines(all: Array) -> void:
	await go("lines", all + Keep.DEEP + ["drowned", "nobody"]); var p = m.place; var flat_ := func(l: Array) -> Array: return l.map(func(q): return [q.x, q.z])
	var thrown := func(n: int) -> void: ok("and it's on", await until(func(): return p.stage == n and p._after < 0.0, 9.0))
	round_it = true; await walk([[-53.5, 61.0]]); await walk(beside(Array(p._ways[0]).slice(1, -2), -0.62)); await walk([[46.0, 29.8]]); ok("at the end of the first (%.2f)" % w.position.y, w.is_on_floor()); await use("throw"); await thrown.call(1)
	await walk([[42.0, 29.0]]); await walk(beside(Array(p._ways[1]).slice(2, 11))); round_it = false; await walk([[-20.0, 19.6], [-20.0, 13.0]]); ok("down in the canal (%.2f)" % w.position.y, w.position.y < -3.9); await walk([[-20.0, 9.6], [-20.0, 6.0]]); var in_: Array = p.WAY.map(func(c): var q: Vector3 = p.node_(c); return [q.x, q.z])
	await walk(in_)
	ok("there's a second one in there (%.2f)" % w.position.y, w.position.x > 11.0); ok("shut, further on", p._gate.position.y < p.LOW + 1.2); await use("throw"); await thrown.call(2); await secs(2.0)
	var out: Array = p.OUT.map(func(c): var q: Vector3 = p.node_(c); return [q.x, q.z])
	await walk(out); await walk([[-12, -30.0], [-12, -34.0], [-12, -38.6]]); ok("up and out (%.2f)" % w.position.y, absf(w.position.y) < 0.2)
	await walk([[-14.0, -42.6], [-15.2, -46.8], [-12.6, -49.6], [-9.4, -51.5], [-6.0, -51.5], [-2.0, -51.6], [0.8, -52.0]]); ok("up on the roof of it (%.2f)" % w.position.y, w.position.y > 3.4); await walk([[7.4, -52.5]]); await use("throw"); await thrown.call(3); ok("done", "lines" in Keep.done); ok("nothing comes by", await until(func(): return p._passing > 22.0, 30.0))
	await walk([[8.0, -50.4], [12.0, -51.0], [24.0, -50.5], [30.0, -48.6], [30.0, -56.0], [31.5, -62.0], [34.0, -68.0]]); ok("over the rails (%.2f)" % w.position.y, w.position.z < -67.0); await use("crawl"); ok("and out", await until(func(): return m.place.id == "train" or m.busy, 10.0))


## After the last train on the map: dark trains, the same stops again but broken, and only then the end.
func _night(all: Array) -> void:
	await go("last", all + Keep.DEEP.slice(0, 4)); m.visited("last"); var on := func() -> bool: return m.place.id == "train" and not m.busy
	if Keep.NIGHT.is_empty(): m.home(); ok("the end, once", await until(func(): return Keep.ended and on.call(), 90.0)); return
	for i in Keep.NIGHT.size():
		var to: String = Keep.NIGHT[i]; m.home(); ok("a train, and it's not the end", await until(on, 12.0) and not Keep.ended); await secs(0.4); ok("dark (to %s)" % to, m.place.night and m.place.dark > 0.5 and Keep.next_stop() == to)
		if i == 0: ok("no lamp yet", m.place.lamp <= 0.0); m.place._take()
		ok("a lamp in your hand", m.place.lamp > 0.9); m.place._off(); ok("off at %s" % to, await until(func(): return m.place.id == to and not m.busy, 12.0)); ok("and it's dark there (%.2f, %.2f)" % [m.place.haze.x, m.place.lamp], m.place.haze.x < 0.22 and m.place.lamp > 0.4); await secs(0.3); m.visited(to)
	m.home(); ok("the end, once", await until(func(): return Keep.ended and on.call(), 120.0)); ok("and then it's day", not m.place.night and m.place.dark <= 0.0 and Keep.next_stop() == "")


## 16: up from the cars, from one loudspeaker to the next, to whatever's playing.
func _late(all: Array) -> void:
	await go("late", all + Keep.DEEP + ["drowned", "nobody", "lines", "closing"]); var p = m.place; var off := func(n: int) -> void: ok("that's %d" % n, await until(func(): return p.stage == n and p._after < 0.0, 30.0))
	await walk([[-16.0, 3.4], [-20.6, 2.4]]); await use("late_points"); await off.call(1); await walk([[-10.0, 3.0], [6.0, 2.6], [17.8, 1.8], [19.6, 1.7], [21.2, 1.7], [21.7, -0.6], [21.7, -1.8]]); ok("down on the rails (%.2f)" % w.position.y, absf(w.position.y + 1.15) < 0.12)
	await walk([[24.0, -1.8], [40.0, -1.9], [60.0, -1.8], [68.6, -1.8]]); ok("out of the tunnel", w.position.x > 68.0); await walk([[70.6, -1.75], [77.0, -1.8], [84.6, -1.9], [86.6, -2.0], [93.0, -0.4], [99.6, 1.2], [102.0, 2.2]]); ok("down through the train (%.2f)" % w.position.y, absf(w.position.y + 12.0) < 0.12)
	await walk([[102.4, 10.0], [102.2, 20.0], [100.0, 20.0], [94.2, 20.0], [92.4, 20.0], [90.2, 19.9]]); ok("in the signal box (%.2f)" % w.position.y, absf(w.position.y + 6.4) < 0.1); await use("late_pull"); await off.call(2)
	await walk([[92.4, 20.0], [94.2, 20.0], [101.0, 20.0], [103.4, 10.0], [104.0, 3.4], [109.0, 3.4], [116.0, 4.0], [119.6, 4.0], [126.0, 4.0], [131.6, 4.0], [133.6, 4.6]]); ok("up the carriage (%.2f)" % w.position.y, absf(w.position.y + 4.0) < 0.12)
	await walk([[136.4, 7.0], [138.4, 10.0], [141.2, 10.0], [145.0, 8.0], [145.2, 1.0], [144.8, -1.6]]); ok("behind the clock", w.position.x > 141.0); await use("late_turn"); await off.call(3)
	await walk([[145.4, 2.0], [146.4, 5.6], [148.2, 6.0], [150.0, 6.0], [160.6, 6.0], [163.0, 4.4]]); ok("on the last platform (%.2f)" % w.position.y, absf(w.position.y + 12.0) < 0.1); await walk([[175.0, 2.4], [184.0, 2.0], [184.0, -0.4], [184.4, -1.4], [186.0, -1.5]]); ok("on the train", w.position.z < -0.8)
	await use("sit"); ok("done", await until(func(): return "late" in Keep.done, 14.0)); ok("and that's all", await until(func(): return m.busy or m.place.id == "train", 10.0))


func _closing(all: Array) -> void:
	await go("closing", all + Keep.DEEP + ["drowned", "nobody", "lines"]); var p = m.place; var off := func(n: int) -> void: ok("one less", await until(func(): return p.stage == n and p._after < 0.0, 16.0))
	await walk([[-16.0, 6.0], [-14.0, 6.2], [0, 6.2], [16, 5.8], [27.0, 6.0], [31.0, 6.4]]); ok("at the foot of the ramp (%.2f)" % w.position.y, w.position.y < -4.6)
	var up := []; for i in 15: var a := lerpf(0.40, TAU - 0.40, i / 14.0); var q: Vector3 = p.around_(a, 4.3 if absf(a - 3.5) < 1.2 else 5.4, 0.0); up.append([q.x, q.z])
	await walk(up); ok("up it (%.2f)" % w.position.y, absf(w.position.y) < 0.3); await walk([[30.6, 6.0], [27.6, 6.6], [22.0, 6.7], [16.4, 6.0], [10.6, 6.0]]); ok("in the hall (%.2f)" % w.position.y, w.position.x < 11.5 and absf(w.position.y) < 0.2)
	await walk([[8.6, 12.0], [0, 13.6], [-8, 12.6], [-11, 12.0], [-15.6, 12.0], [-18.8, 12.0]]); ok("out at the back", w.position.x < -18.0); await walk([[-19.2, 8.0], [-19.2, 0.0], [-19.2, -8.0], [-18.8, -11.8], [-16.4, -11.8], [-15.9, -13.2]]); ok("in the last shop", w.position.x > -17.0); await use("closing_off"); await off.call(1)
	await walk([[-14.0, -12.0], [-9.0, -12.0], [-7.6, -8.0], [-7.6, -5.0], [0.0, -4.6], [4.4, -5.0], [4.4, -8.0], [4.4, -14.6], [4.4, -17.0]]); ok("up the first stairs (%.2f)" % w.position.y, absf(w.position.y - 5.0) < 0.2); await walk([[0.0, -18.0], [-5.0, -18.4], [-7.4, -22.6], [-9.4, -24.6], [-10.0, -28.0]]); ok("through the wall (%.2f)" % w.position.y, w.position.z < -27.0)
	await walk([[-10.4, -34.0], [-10.4, -38.0], [-6.0, -38.0], [8.0, -38.0], [11.4, -38.6]]); ok("over the bridge (%.2f)" % w.position.y, absf(w.position.y - 7.5) < 0.2); await walk([[11.8, -44.0], [11.6, -49.8], [8.0, -50.0], [3.6, -50.0]]); ok("on the island (%.2f)" % w.position.y, absf(w.position.y - 10.0) < 0.2)
	await walk([[2.0, -48.0], [-1.2, -47.6], [-2.4, -49.4]]); await use("closing_off"); await off.call(2); await walk([[-1.2, -47.6], [2.0, -48.0], [3.6, -50.0], [8.0, -50.0], [11.6, -49.8], [13.8, -52.6], [14.0, -56.0], [14.0, -63.4]]); ok("up the last (%.2f)" % w.position.y, absf(w.position.y - 12.5) < 0.2)
	await walk([[8.0, -65.4], [1.0, -66.6], [0.0, -71.4], [0.4, -75.0], [0.4, -99.0], [0.0, -102.6]]); ok("through the coats", w.position.z < -101.0); await use("closing_off"); await off.call(3); await walk([[-6.0, -102.4], [-14.0, -102.2], [-15.6, -98.0], [-18.6, -98.2], [-19.0, -95.8], [-19.0, -83.4]]); ok("up the back stairs (%.2f)" % w.position.y, absf(w.position.y - 18.0) < 0.2)
	await walk([[-19.0, -76.0], [-17.0, -74.0], [-8.0, -74.2], [-4.6, -74.0], [0.6, -73.0], [1.0, -72.2]]); ok("in the room with the window", absf(w.position.x) < 5.0); await use("needle"); await off.call(4); ok("done", "closing" in Keep.done)
	await walk([[2.6, -73.4], [5.6, -74.0], [8.6, -73.8], [13.0, -78.0], [19.0, -90.0], [19.0, -96.0], [19.0, -100.2]], false); ok("and out", await until(func(): return m.place.id == "train" or m.busy, 10.0))
