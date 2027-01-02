extends "res://scripts/places/metro.gd"
## BETWEEN STOPS. The first time it's full of people. After that there's nobody, and something of every place you've been has come with you.

var crowd: Crowd = null
var _t := 0.0
var _at := "wait"                       # wait, come, stand
var _come := 5.0                        # seconds until the train
var _sent := 0
var _light: Array = []
const TAKES := 9.0


func build() -> void:
	worn = mini(Keep.worn(), 4); var first := not Keep.rode; bed = 1; shell(); air = "crowd" if first else "station"; screens(); litter = [{"stones": Vector3(0.10, 0.1, 0.1), "flats": Vector3(0.22, 0.2, 0.0), "papers": 1.0}, {"stones": Vector3(0.20, 0.2, 0.2), "flats": Vector3(0.24, 0.2, 0.3), "papers": 0.62}, {"stones": Vector3(0.35, 0.4, 0.2), "chips": 0.5, "flats": Vector3(0.28, 0.3, 0.4), "papers": 0.40}, {"stones": Vector3(0.45, 0.5, 0.2), "chips": 0.55, "flats": Vector3(0.34, 0.3, 0.4), "papers": 0.30, "twigs": Vector3(0.05, 0.05, 0.1)}, {"stones": Vector3(0.50, 0.5, 0.2), "chips": 0.55, "flats": Vector3(0.40, 0.4, 0.45), "papers": 0.25, "twigs": Vector3(0.08, 0.08, 0.15)}][worn]; bounds = Rect2(-26.4, -1.0, 52.8, 13.6); lowest = -6.0
	start = Vector3(STAIR, 1.05, 9.6) if first else Vector3(STAIR + 0.6, 0.03, 7.0); start_yaw = 0.0
	if worn > 1: vapour = {"body": Vector4([0.0, 0.0, 0.0050, 0.0085, 0.0120][worn], 0.5, 1.5, 0.75), "floor": 0.0010, "own": Vector3(0.52, 0.54, 0.47), "drift": Vector3(0.10, 0.0, 0.04), "lamps": 0.5}          # (the longer it's been left, the more of the outdoors has come in)
	# the sun, down the stairs from the street (as in tools/bake/place.py)
	var panes := PackedVector4Array(); for i in 4: for v in [[5.22, 1.04], [6.85, 0.47]]: panes.append(Vector4(STAIR - 1.5 + i, v[0], 0.455, v[1]))
	var toward := Vector3(-0.10, 0.454, 0.885).normalized(); beams = {"open_at": panes, "opens": 8, "pane": Vector4(0, 0, 1, WIDE + 9.3), "pane_u": Vector3(1, 0, 0), "air_lo": Vector3(-13.0, 0, 0.3), "air_hi": Vector3(-6.5, 7.4, WIDE + 9.3), "beam": Vector4(1.0, 0.90, 0.72, 0.30), "sun_day": toward, "sun_late": toward}
	motes = {"box": 6.0, "amount": 0.5, "colour": Vector3(1.0, 0.98, 0.94)}
	_clock(Vector3(-4.8, 3.35, 3.0), PI * 0.5); _clock(Vector3(13.4, 3.35, 3.0), PI * 0.5); _clock(Vector3(-10.6, 3.35, -15.52), 0.0, false); clock = 36.0 if first else 34.0 + _hash(Keep.done.size(), 1.0)
	for x in [-19.0, 4.0, 22.0]:         # boards, over the platform: what's coming
		b.put("board", Vector3(x, 3.30, 3.0), PI * 0.5)
		for f in [-1, 1]: var l := label(Vector3(x + f * 0.075, 3.30, 3.0), f * PI * 0.5, "", 0.26, Color(1.0, 0.76, 0.34), 2.6); _boards.append(l)
	for x in [-19.5, 1.2, 14.8]:         # the name of it, on the far wall. There isn't one
		b.put("nameboard", Vector3(x, 2.55, -15.59)); label(Vector3(x, 2.70, -15.52), 0.0, "·  ·  ·", 0.36)
	var ads := [[-23.2, 0], [-15.0, 2], [-5.6, 5], [6.6, 3], [20.6, 6]]
	for a in ads: picture(Vector3(a[0], 1.75, -15.56), 0.0, 1.5, a[1])
	for a in [[-23.2, 4], [7.2, 7], [19.6, 1]]: picture(Vector3(a[0], 1.72, 7.56), PI, 1.3, a[1])
	for i in 2:                          # drinks
		var x := 23.4 + i * 1.15; b.put("vending", Vector3(x, 0, 7.2), PI, [Color(0.86, 0.42, 0.38), Color(0.40, 0.58, 0.76)][i]); b.bar(Vector3(x - 0.52, 0, 6.82), Vector3(x + 0.52, 1.9, 7.58))
		for e in [-0.418, 0.418]: b.span(Vector3(x + e - 0.012, 0.86, 6.90), Vector3(x + e + 0.012, 1.70, 6.92), Color(1.0, 0.99, 0.95), Blocks.LIT, false)
	for x in [-16.4, 5.2, 16.2]: b.bar(Vector3(x - 0.2, 0, 6.95), Vector3(x + 0.2, 0.80, 7.35))
	if not first: _kept(); _layers()
	b.done(self, look); train = carriages(-1.55, 1.0); train.position.x = 95.0; doors(0.0)
	for d in DOORS: spot(Vector3(d, 1.1, -0.35), 1.7, "get_on", _on, func(): return open_ > 0.8)
	if first: _people()
	words()


func words() -> void:
	super()
	var n := Keep.next_stop(); for l in _boards: l.text = "0:37   " + (Words.t(n) if n != "" else Words.t("train")); _fit(l)


## What's come with you from the first seven stops: one thing each, left lying about. The station itself is still clean.
func _kept() -> void:
	if "hill" in Keep.done:
		var k := prop("kite"); k.position = Vector3(-5.9, 3.45, 6.3); k.rotation = Vector3(-0.5, 0.5, 0.15); k.scale = Vector3.ONE * 1.25; _light.append([k, k.position]); var c := Cord.new(Color(1, 0.99, 0.96), 0.004, 0.10); c.lay([[PackedVector3Array([Vector3(-5.9, 0.72, 6.95), Vector3(-5.9, 3.0, 6.4)]), 0.16, 1.0]]); add_child(c)
	if "verge" in Keep.done:
		for q in [[4.0, 3.63, 2.2, 1.2], [4.0, 3.63, 2.55, 1.9], [-19.0, 3.63, 3.8, -1.4], [2.6, 1.175, 0.14, 0.4]]: bird(Vector3(q[0], q[1], q[2]), q[3], 1.25)
	if "baths" in Keep.done:
		for i in 4: b.put("towel", Vector3(1.42 + (i % 3) * 0.17 + (0.085 if i == 3 else 0.0), 0.545 + (0.145 if i == 3 else 0.0), 7.04), 0.03 * (i - 1), Color.WHITE, Vector2(0.0, i * 1.9))
	if "terrace" in Keep.done:
		b.put("teapot", Vector3(11.85, 0.465, 7.05), 0.6); for i in 2: b.put("teacup", Vector3(12.10 + i * 0.17, 0.465, 6.98 + i * 0.10), 1.0 + i * 1.7)
		glow(Vector3(12.18, 0.62, 7.0), 0.28, Vector3(1.0, 0.95, 0.88), 0.16)
	if "pool" in Keep.done:
		pond(8.5, 11.3, 2.9, 5.7, 0.012, {"tint": Vector3(0.50, 0.64, 0.62), "body": 0.12, "shore": Vector4(0, 0, 0, 2.0)})
		for q in [[9.5, 4.0, 0.4], [9.95, 4.55, 1.9], [9.7, 5.0, 3.0]]: var n := prop("boat", Vector3(1.0, 0.98, 0.95)); n.position = Vector3(q[0], 0.012, q[1]); n.rotation.y = q[2]
	if "arches" in Keep.done:
		for i in 3: var x := -23.2 + i * 1.3; var y := 3.0 + 0.25 * (i % 2); b.lump(Vector3(x, y, 5.0), Vector3(0.21, 0.19, 0.21), Color(1.0, 0.86, 0.62), Blocks.LIT, 0.0, 8, 14); b.put("lantern", Vector3(x, y, 5.0), i * 0.9); b.post(Vector3(x, y + 0.18, 5.0), Vector3(x, TOP, 5.0), 0.006, Color(0.3, 0.26, 0.24), Blocks.PLAIN, 4); glow(Vector3(x, y, 5.0), 1.1, Vector3(1.0, 0.74, 0.40), 0.26)
	if "cloud" in Keep.done:
		var c := Vector3(24.2, 0, 3.6); b.put("chair", c, -PI * 0.5); b.bar(c + Vector3(-0.22, 0, -0.21), c + Vector3(0.22, 0.47, 0.21))
		cloud(1, Vector3(21.5, 3.55, 4.4), 5.0, Vector3.ONE, Vector3.ONE, 0.75); seat(c + Vector3(0, 1.16, 0), PI * 0.5, c + Vector3(-0.75, 0.02, 0), 1.4, 0.05)


## And what the maps after that have done to it. Each one stays when the next comes.
func _layers() -> void:
	if worn >= 2:
		pond(10.0, half, 0.0, WIDE, 0.035, {"tint": Vector3(0.46, 0.66, 0.64), "body": 0.30, "shore": Vector4(12.4, 1.0, 5.0, 1.0)}); pond(-half, -8.0, FAR - WIDE, FAR, 0.035, {"tint": Vector3(0.46, 0.66, 0.64), "body": 0.30, "shore": Vector4(-13.0, -1.0, 5.0, 1.0)})
		for q in [[16.0, 3.4, 0.7, 2.4], [21.0, 5.2, 2.3, 1.7]]: var n := prop("boat"); n.position = Vector3(q[0], 0.03, q[1]); n.rotation.y = q[2]; n.scale = Vector3.ONE * q[3]
	if worn >= 3:
		var runs := []
		for i in 9: var x := -24.0 + i * 5.6; var z := 1.2 + fmod(i * 2.7, 5.0); runs.append([PackedVector3Array([Vector3(x, TOP - 0.05, z), Vector3(x + 5.2 + (i % 3), TOP - 0.05, 1.4 + fmod(i * 3.9, 5.2))]), 0.55 + 0.30 * (i % 3), 0.05])
		for i in 5: var x := -22.0 + i * 10.0; runs.append([PackedVector3Array([Vector3(x, TOP - 0.05, 1.0 + i), Vector3(x + 0.1, 2.35 - 0.2 * (i % 2), 1.0 + i)]), 0.0, 0.0])
		for i in 4: var x := -20.0 + i * 12.0; runs.append([PackedVector3Array([Vector3(x, TOP - 0.05, 0.9), Vector3(x + 4.0, TOP - 0.05, FAR - 0.9)]), 0.8, 0.05])
		var c := Cord.new(Color(0.20, 0.19, 0.23), 0.010, 0.0, 0.0011, Cord.CABLE); c.lay(runs); add_child(c)
		for i in 9:
			var z := 1.75 + fmod(i * 1.37, 2.5); bird(Vector3([-19.0, 4.0, 22.0][i % 3], 3.63, z), i * 1.3, 1.3)
		for s in [-1, 1]: for i in 4: mist(Vector3(s * (half + 0.8 + i * 3.2), 1.2, -4.0), PI * 0.5, Vector2(8.4, 5.0), 0.55 + 0.1 * i, Vector3(0.86, 0.86, 0.92))
	if worn >= 4:
		var tones := [Color(0.94, 0.62, 0.52), Color(0.55, 0.72, 0.70), Color(0.96, 0.80, 0.50), Color(0.74, 0.62, 0.78)]
		for i in 5:
			var x: float = [-23.0, -16.0, -1.6, 8.6, 17.0][i]; var lift := 0.35 + 0.30 * (i % 3); var lean: float = [0.0, 0.07, -0.05, 0.09, -0.06][i]
			b.box(Vector3(x, 1.35 + lift * 0.5, 7.50), Vector3(2.5, 2.7 - lift, 0.22), Color(0.80, 0.80, 0.80), Blocks.PLANK, 0.0, false, "xXyYz", Vector3(0, 0, lean)); b.box(Vector3(x, 2.78, 7.10), Vector3(2.7, 0.08, 0.95), tones[i % 4], Blocks.BOARD, 0.0, false, "xXyYzZ", Vector3(-0.32, 0, lean)); b.box(Vector3(x, 0.18, 7.49), Vector3(2.4, 0.36, 0.1), Color(1.0, 0.90, 0.66), Blocks.LIT, 0.0, false)
		for i in 7:
			var x := -25.0 + i * 8.1; var y := 2.5 + 0.35 * (i % 3); var out := 0.7 + 0.35 * (i % 2); b.post(Vector3(x, y + 0.45, 7.58), Vector3(x, y + 0.30, 7.6 - out), 0.028, Color(0.32, 0.30, 0.32), Blocks.METAL, 8); b.lump(Vector3(x, y + 0.05, 7.6 - out), Vector3(0.19, 0.22, 0.19), Color(1.0, 0.90, 0.68), Blocks.LIT, 0.0, 8, 12); glow(Vector3(x, y + 0.05, 7.6 - out), 1.3, Vector3(1.0, 0.76, 0.42), 0.30)


# ---------------------------------------------------------------- the people

func _people() -> void:
	crowd = Crowd.new(); add_child(crowd); for x in PILLARS: crowd.posts.append(Vector2(x, 4.3))
	crowd.steps = {"x": STAIR, "z": WIDE + 0.25, "top": 4.1, "run": 6.75, "many": 24, "wide": 1.55}; crowd.setup(170, {"above": Vector3(0.80, 0.81, 0.83), "below": Vector3(0.54, 0.52, 0.51)}); var r := RandomNumberGenerator.new(); r.seed = 12; var many: int = [4, 6, 7, 7][Keep.tier()]
	for d in DOORS:
		for i in many: var p := Vector3(d + r.randf_range(-1.7, 1.7), 0, 0.62 + i * 0.44 + r.randf_range(-0.12, 0.12)); crowd.add(p, r.randf_range(-0.55, 0.55), Crowd.PHONE if r.randf() < 0.42 else Crowd.STAND)
	for x in _benches(0): for e in [-0.55, 0.0]: if r.randf() < 0.9: crowd.add(Vector3(x + e, 0, 7.0), 0.0, Crowd.SIT_PHONE if r.randf() < 0.5 else Crowd.SIT)
	for i in 7: crowd.add(Vector3([-13.9, -3.3, -2.1, 7.4, 8.6, 18.1, 19.3][i], 0, 4.0 + 0.6 * (i % 2)), [1.4, 1.2, -1.3, 1.7, -1.5, 1.3, -1.6][i], Crowd.PHONE if i % 2 else Crowd.STAND)
	for i in [14, 24, 30, 32][Keep.tier()]:          # (the rest wherever there's room)
		var x := r.randf_range(-25, 25); var z := r.randf_range(3.3, 6.0)
		if absf(x - STAIR) < 1.6 and z > 4.5: continue
		crowd.add(Vector3(x, 0, z), r.randf_range(-0.9, 0.9) if r.randf() < 0.7 else r.randf_range(-PI, PI), Crowd.PHONE if r.randf() < 0.45 else Crowd.STAND)
	for i in 17:                         # still coming down the stairs, or going along to a better place
		var on := i < 7; var p := Vector3(STAIR + r.randf_range(-1.5, 1.5), 0.0, 7.6) if on else Vector3(r.randf_range(-24, 24), 0, r.randf_range(4.9, 5.9)); var q := crowd.add(p, 0.0, Crowd.STAND, 1.05)
		if on: q.wait = 0.0; q.p = Vector3(STAIR + 1.2 * (1 if i % 2 else -1), 0.0, 11.3 + i * 0.86 + r.randf_range(-0.15, 0.15)); q.p.y = crowd.tread(q.p.z); q.pace *= 0.82; q.go = 0.8; q.to = [Vector3(STAIR + 1.2 * (1 if i % 2 else -1), 0.0, 7.1), Vector3(STAIR + r.randf_range(-3, 3), 0, 5.6)]
		else: q.wait = r.randf() * 5.0
		q.to.append(Vector3(r.randf_range(-23, 23), 0, r.randf_range(4.9, 5.9))); q.to.append(Vector3(q.to[-1].x + 0.4, 0, r.randf_range(2.9, 3.6))); q["rest"] = r.randf_range(-0.5, 0.5)
	for i in [16, 26, 32, 34][Keep.tier()]:
		var p := Vector3(r.randf_range(-24, 24), 0, FAR - r.randf_range(0.8, 3.4)); crowd.add(p, PI + r.randf_range(-0.6, 0.6), Crowd.PHONE if r.randf() < 0.45 else Crowd.STAND)
	for x in _benches(1): crowd.add(Vector3(x - 0.5, 0, FAR - WIDE + 0.58), PI, Crowd.SIT_PHONE); crowd.add(Vector3(x + 0.1, 0, FAR - WIDE + 0.58), PI, Crowd.SIT)
	for q in crowd.all:                  # (nobody's standing in a pillar)
		for c: Vector2 in crowd.posts: if absf(q.p.x - c.x) < 0.58 and absf(q.p.z - c.y) < 0.58: q.p.x = c.x + (0.62 if q.p.x > c.x else -0.62)


## The doors are open: everybody on, a few at a time.
func _all_aboard() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 5; var line := {}
	for q in crowd.all:
		if q.p.z < 0.0: continue
		var best := 0; for i in DOORS.size(): if absf(DOORS[i] - q.p.x) < absf(DOORS[best] - q.p.x): best = i
		line.get_or_add(best, []).append(q)
	for i in line:
		var l: Array = line[i]; l.sort_custom(func(a, c): return a.p.z + absf(a.p.x - DOORS[i]) < c.p.z + absf(c.p.x - DOORS[i])); var x: float = DOORS[i]
		for k in l.size():
			var q: Dictionary = l[k]; q.what = Crowd.STAND if q.what != Crowd.PHONE else Crowd.PHONE; q.wait = 0.5 + k * 0.85 + r.randf() * 0.4; q.pace = maxf(q.pace, 1.0); q.erase("rest"); var inside := Vector3(x + r.randf_range(-2.3, 2.3), 0, -r.randf_range(0.95, 2.15)); q["rest"] = r.randf_range(-PI, PI)
			q.to = [Vector3(x + r.randf_range(-0.25, 0.25), 0, 0.85), Vector3(x + r.randf_range(-0.2, 0.2), 0, -0.55), inside]
			if q.p.z > 7.3: q.to.push_front(Vector3(q.p.x, 0, 7.1))          # (down the stairs first)


func tick(delta: float) -> void:
	var w: Walker = main.walker; var going: bool = main.mode == "play" and not main.busy
	if going or main.mode == "title": _t += delta if going else 0.0
	clock += delta / 60.0; _tell(fmod(_t + 20.0, 60.0))
	if crowd: crowd.step(minf(delta, 0.05), w.position)
	for l in _light: l[0].position = l[1] + Vector3(sin(_t * 0.5) * 0.10, sin(_t * 0.8) * 0.05, 0); l[0].rotation.z = 0.15 + sin(_t * 0.6) * 0.06
	under = "grass" if worn > 0 and w.position.z > EDGE and w.position.z < WIDE and _gone(int((w.position.x + half) / 1.2), clampi(int((w.position.z - EDGE) / 1.2), 0, 5), 0) else "tile"
	match _at:
		"wait":
			if going and _t > _come: _at = "come"; _t = 0.0; main.sound.play("train_in", -4.0)
		"come":
			var k := clampf(_t / TAKES, 0.0, 1.0); train.position.x = 95.0 * (1.0 - k) * (1.0 - k)
			if k >= 1.0: _at = "doors"; _t = 0.0; main.sound.play("doors", -7.0)
		"doors":
			if _t > 0.7: doors(minf((_t - 0.7) / 1.3, 1.0))
			if _t > 2.0:
				_at = "stand"
				if crowd: _all_aboard(); main.ui.say("st_on")
	if open_ > 0.8 and w.position.z < -0.35 and going: _on()


func _on() -> void:
	if main.busy: return
	Keep.past = Keep.past or Keep.STOPS.all(func(s): return s in Keep.done); main.ride("train")


func begin() -> void:
	if not Keep.rode: _come = 13.0; main.ui.say("st_0", 2.0); main.ui.say("st_0b", 3.0); return
	if worn > 0: main.ui.say("st_w%d" % worn, 2.0)
	elif not Keep.done.is_empty(): main.ui.say("st_" + Keep.done[-1], 2.0)


func setup() -> void:
	super()
	if main.mode == "play": begin.call_deferred()


func next() -> Array:
	if open_ < 0.8: return []
	var x: float = main.walker.position.x; var d: float = DOORS[0]
	for e in DOORS: if absf(e - x) < absf(d - x): d = e
	return ["n_board", Vector3(d, 1.1, -0.3)]
