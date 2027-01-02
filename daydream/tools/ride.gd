extends SceneTree
## Plays it from the first ride to the last, quickly: godot --headless --path daydream -s res://tools/ride.gd [-- stop,stop | old]
var m; var bad := 0

func ok(what: String, yes: bool) -> void:
	print("  ok    " if yes else "  WRONG ", what)
	if not yes: bad += 1

func wait(until: Callable, secs := 40.0) -> bool:
	var t := 0.0
	while t < secs:
		await process_frame
		t += root.get_process_delta_time()
		if until.call(): return true
	return false

func do(say: String) -> bool:            # go to whatever offers this, face it, and do it
	for s in m.place.spots:
		if s.say is String and s.say == say and (not s.when.is_valid() or s.when.call()):
			s.act.call(); return true
	return false

func _swim(from: Vector3, face: float) -> void:
	m.walker.put(from, face); m.walker.stick = Vector2(0, -1); ok("into the water", await wait(func(): return m.walker.in_water, 8.0)); await _out(from)

## The side is a wall: pushing at it does nothing, and then you climb.
func _out(from: Vector3) -> void:
	ok("the far side", await wait(func(): return m.place.brink, 40.0)); var a: Vector3 = m.walker.position; await wait(func(): return false, 6.0); var b: Vector3 = m.walker.position; ok("is a wall (%.3f m in six seconds of pushing)" % Vector2(a.x - b.x, a.z - b.z).length(), m.walker.in_water and Vector2(a.x - b.x, a.z - b.z).length() < 0.3)
	m.walker.jump(); ok("and up out of it", await wait(func(): return not m.walker.in_water, 6.0)); m.walker.stick = Vector2.ZERO; await wait(func(): return m.walker.is_on_floor(), 4.0); ok("standing (%s)" % m.walker.position, m.walker.position.y > -0.05 and m.walker.position.distance_to(from) > 1.0)

func breaths(n: int) -> void: await wait(func(): return m.count >= n, 200.0)

## Somebody who finished it when there were five stops: their flowers are still there, and the train goes to the new ones.
func _old() -> void:
	var f := FileAccess.open(Keep.PATH, FileAccess.WRITE); f.store_string(JSON.stringify({"lang": "ko", "done": ["hill", "verge", "pool", "terrace", "cloud"], "beds": {"pool": [[2.4, 0.0, -3.0, 5]]}, "breaths": 31, "ended": true, "volume": 0.6})); f.close()
	Keep.open(); m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; Engine.time_scale = 12.0; m.begin()
	ok("remembers (%d stops, %d breaths)" % [Keep.done.size(), Keep.breaths], Keep.done.size() == 5 and Keep.breaths == 31 and Keep.beds.has("pool")); ok("they see the station as it was, once", m.place.id == "station" and m.place.crowd != null and not Keep.rode); Keep.rode = true; ok("their flowers are on the train (%.2f)" % Keep.grown(), Keep.grown() > 0.8)
	for id in ["baths", "arches"]:
		ok("next is %s" % id, Keep.next_stop() == id); m.ride(Keep.next_stop()); await wait(func(): return m.place.id == id and not m.busy, 20.0); ok("arrives", m.place.id == id); m.place.finish()
		await wait(func(): return id in Keep.done, 5.0); m.ride("train"); await wait(func(): return m.place.id == "train" and not m.busy, 20.0)
	ok("then the one that isn't on the map", Keep.unlisted() and Keep.next_stop() == "suburbia"); m.ride("pool"); await wait(func(): return m.place.id == "pool" and not m.busy, 20.0); ok("their flowers are where they were", m.place.garden._sets.size() > 0)
	print("RIDE: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)

func _initialize() -> void:
	if "old" in OS.get_cmdline_user_args(): _old(); return
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json"))
	m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false
	await process_frame
	var only := OS.get_cmdline_user_args(); Engine.time_scale = 12.0; Engine.max_physics_steps_per_frame = 60
	m.begin(); ok("starts at the station, awake, with people", m.place.id == "station" and m.mode == "play" and not m.walker.held and m.place.crowd != null)
	m.ride("train"); await wait(func(): return m.place.id == "train" and not m.busy, 20.0); ok("then the train", m.place.id == "train" and m.place.crowd != null)
	await wait(func(): return m.walker.is_on_floor(), 5.0); ok("stands on the floor", absf(m.walker.position.y) < 0.1)
	m.walker.stick = Vector2(0, -1); await wait(func(): return m.walker.position.z < -7.0, 12.0); m.walker.stick = Vector2.ZERO; ok("walks to the end door (z %.1f)" % m.walker.position.z, m.walker.position.z < -7.0)
	await process_frame; await process_frame; ok("the door offers the next stop", m.near != null and m.near.say is Callable)
	for id in (Keep.STOPS if only.is_empty() else only[0].split(",")):
		print(id); m.ride(id); await wait(func(): return m.place.id == id and not m.busy, 20.0); ok("arrives", m.place.id == id)
		await wait(func(): return m.walker.is_on_floor(), 6.0); ok("stands on something at %s" % m.walker.position, m.walker.is_on_floor())
		var a: Vector3 = m.walker.position; m.walker.stick = Vector2(0, -1); await wait(func(): return false, 1.5); m.walker.stick = Vector2.ZERO; ok("can walk", a.distance_to(m.walker.position) > 1.0)
		ok("door's shut to begin with", not m.place.finished)
		match id:
			"hill":
				ok("kite", do("kite")); await wait(func(): return false, 6.0); ok("it flies (%.1f m up)" % (m.place.kite.global_position.y - m.walker.position.y), m.place.kite.global_position.y - m.walker.position.y > 4.0)
				var w0 = m.walker.position.y; m.walker.put(Vector3(0, m.place.field.height(0, 10) + 0.1, 10), 0.0); m.walker.stick = Vector2(0, -1)
				var up: bool = await wait(func(): return m.walker.position.z < -66.0, 90.0); m.walker.stick = Vector2.ZERO; ok("can walk to the top (%.1f to %.1f m, z %.0f)" % [w0, m.walker.position.y, m.walker.position.z], up and m.walker.position.y > 28.0)
				ok("tie it", do("tie"))
			"verge":
				for i in 8: ok("whistle %d" % i, do("whistle")) if i in [0, 7] else do("whistle"); await wait(func(): return m.place._flying == 0, 10.0)
				ok("eight birds", m.place.birds.size() == 8); await wait(func(): return m.place.finished, 40.0)
			"pool":
				for i in 5: do("boat"); m.walker.put(Vector3(-2.75, 0.02, -4.0), -PI * 0.5); await process_frame; await process_frame; ok("boat %d floats" % i, do("float")); await wait(func(): return false, 1.0)
				m.walker.put(Vector3(-2.6, 0.02, -8.0), -PI * 0.5); m.walker.stick = Vector2(0, -1); ok("into the water", await wait(func(): return m.walker.in_water, 5.0)); await _out(Vector3(-2.6, 0.02, -8.0)); await wait(func(): return m.place.finished, 12.0)
			"baths":
				m.walker.put(Vector3(2.7, 0.02, 0.6), 0.0); m.walker.stick = Vector2(0, -1); var all: bool = await wait(func(): return m.place.order.size() >= 8, 40.0); m.walker.stick = Vector2.ZERO; ok("every stripe hums (%d)" % m.place.order.size(), all)
				ok("the song comes back, and the evening", await wait(func(): return m.place.finished and m.place.dusk > 0.99, 60.0)); await _swim(Vector3(2.6, 0.02, -12.0), PI * 0.5)
			"arches":
				await _swim(Vector3(3.4, 0.02, 1.0), PI * 0.5)
				for i in 3: ok("lamps %d" % i, do("cord")); await wait(func(): return false, 2.0)
				ok("it gets dark", await wait(func(): return m.place.dusk > 0.9, 40.0)); m.walker.put(m.place.start, PI)
				for i in 7: m.walker.yaw = PI + (i - 3) * 0.22; m.walker.pitch = 0.45 + 0.2 * (i % 2); await wait(func(): return m.place.stars.size() > i, 12.0)
				ok("seven stars where you looked (%d)" % m.place.stars.size(), m.place.stars.size() == 7); ok("they make a kite", await wait(func(): return m.place.finished, 40.0))
			"terrace": ok("tea", do("tea")); ok("sit", do("sit")); await breaths(4); m.get_up()
			"cloud": ok("sit", do("sit")); await breaths(5); m.get_up()
		ok("the way on is open", m.place.finished and id in Keep.done)
		m.walker.put(m.place.start, m.place.start_yaw); await wait(func(): return m.walker.is_on_floor(), 4.0); m.sit_here(); await breaths(3); ok("sitting down makes flowers grow", Keep.beds.has(id) and m.place.garden._sets.any(func(s): return s.used > 5)); m.get_up(); await process_frame
		ok("stands up again", m.walker.seat == null)
	if only.is_empty():
		m.ride("train"); await wait(func(): return m.place.id == "train" and not m.busy, 20.0); ok("that was every stop on the map", Keep.unlisted()); do("sit"); await breaths(1); ok("it stops somewhere that isn't on it", await wait(func(): return m.place.id == "station" and not m.busy, 60.0))
		ok("and there's nobody", m.place.crowd == null and Keep.worn() == 0); m.place._on(); await wait(func(): return m.place.id == "train" and not m.busy, 20.0); ok("the line goes on (%s)" % Keep.next_stop(), Keep.next_stop() == "suburbia" and not Keep.unlisted())
		Keep.save(); var n := Keep.breaths; Keep.done = []; Keep.open(); ok("it's all remembered (%d stops, %d breaths)" % [Keep.done.size(), Keep.breaths], Keep.done.size() == Keep.STOPS.size() and Keep.breaths == n and Keep.rode and Keep.past and Keep.beds.size() >= Keep.STOPS.size())
	print("RIDE: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)
