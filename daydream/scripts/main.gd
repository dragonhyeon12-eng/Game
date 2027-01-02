class_name Main
extends Node3D
## Keeps it all together: which place you're in, getting from one to the next, sitting down and breathing.

const PLACES := {"train": preload("res://scripts/places/train.gd"), "hill": preload("res://scripts/places/hill.gd"), "verge": preload("res://scripts/places/verge.gd"),
	"pool": preload("res://scripts/places/pool.gd"), "terrace": preload("res://scripts/places/terrace.gd"), "cloud": preload("res://scripts/places/cloud.gd"),
	"baths": preload("res://scripts/places/baths.gd"), "arches": preload("res://scripts/places/arches.gd"),
	"station": preload("res://scripts/places/station.gd"), "suburbia": preload("res://scripts/places/suburbia.gd"), "complex": preload("res://scripts/places/complex.gd"),
	"highwires": preload("res://scripts/places/highwires.gd"), "mall": preload("res://scripts/places/mall.gd"), "last": preload("res://scripts/places/last.gd"),
	"drowned": preload("res://scripts/places/drowned.gd"), "nobody": preload("res://scripts/places/nobody.gd"), "lines": preload("res://scripts/places/lines.gd"), "closing": preload("res://scripts/places/closing.gd"), "late": preload("res://scripts/places/late.gd")}
const IN := 4.0                         # seconds breathing in, and out
const OUT := 6.0
var walker: Walker
var ui: Ui
var touch: Touch
var sound: Sound
var lens: Lens
var hands: Hands
var place: Place
var busy := false                       # between places
var mode := "title"                     # title / play / menu
var near = null                         # the thing you could do now
var breath := -1.0                      # where in the breath you are, or -1
var count := 0                          # breaths since you sat down
var _slow := 0.0
var _frames := 0
var _since := 0.0
var _good := 0
static var _been := false


func _ready() -> void:
	Keep.open()
	sound = Sound.new(); add_child(sound)
	walker = Walker.new(); add_child(walker); walker.stepped.connect(_step); walker.landed.connect(_step); walker.wants_up.connect(get_up)
	lens = Lens.new(); lens.main = self; add_child(lens)
	touch = Touch.new(); touch.main = self; add_child(touch)
	ui = Ui.new(); ui.main = self; add_child(ui)
	hands = Hands.new(); hands.main = self; walker.cam.add_child(hands)
	get_viewport().size_changed.connect(_fit); _fit()
	sound.level(Keep.volume)
	var said := OS.get_cmdline_user_args(); var aboard := "--aboard" in said and not _been       # (the web page already asked)
	for a in said: if a.begins_with("--lang=") and not _been: Keep.lang = a.trim_prefix("--lang=")
	var to := "train" if Keep.rode else "station"; var from := PackedFloat64Array()
	for a in said: if a.begins_with("--try=") and not _been:          # a page for trying one thing: --try=drowned:chain=2@85,-5.2,10,-1.6 (which stop, what's been done there, where you stand and which way you look)
		var q := a.trim_prefix("--try=").split("@"); var w := q[0].split(":"); if not PLACES.has(w[0]): continue
		to = w[0]; var l := Keep.line(); Keep.rode = true; Keep.past = true; Keep.done = l.slice(0, maxi(l.find(to), 0)); if not Keep.done.is_empty(): Keep.at = Keep.done[-1]
		var had := {}; if w.size() > 1: for k in w[1].split("+"): had[k.get_slice("=", 0)] = int(k.get_slice("=", 1))
		Keep.part[to] = had; if q.size() > 1: from = q[1].split_floats(",")
	_been = true; _arrive(to); walker.held = true; if from.size() > 3: walker.put(Vector3(from[0], from[1], from[2]), from[3])
	if aboard: ui.board()
	else: ui.title()
	if OS.has_feature("web"): JavaScriptBridge.eval("window.daydreamReady && window.daydreamReady()")


## A step: in the water if you're in some, and then there's a ring where it was.
func _step() -> void: sound.step("water" if lens.air.stepped() else place.under)


func _fit() -> void: lens.fit()


func _watch(delta: float) -> void:
	_frames += 1; _since += delta
	if _since < 1.5: return
	var fps := _frames / _since; _frames = 0; _since = 0.0
	if not Keep.auto or busy: _good = 0; return
	if fps < 30.0 and Keep.picture < 0 and Keep.tier() > Lens.LOW: Keep.found = Lens.LOW; Keep.fine = 0.88; _good = -8; Keep.save(); lens.like(); place.like(); return       # (nowhere near: don't make anyone wait)
	# too slow: fewer dots first, then (if it's been left to find its own) the next setting down
	if fps < 46.0 and Keep.fine > 0.62: Keep.fine = maxf(0.62, Keep.fine - 0.12); _good = -8; _fit()
	elif fps < 46.0 and Keep.picture < 0 and Keep.tier() > Lens.LOW: Keep.found = Keep.tier() - 1; Keep.fine = 0.86; _good = -8; Keep.save(); lens.like(); place.like()
	elif fps < 34.0 and Keep.fine > 0.5: Keep.fine = 0.5; _good = -8; _fit()
	elif fps > 57.0:
		_good += 1
		if _good > 8 and Keep.fine < 1.0: Keep.fine = minf(1.0, Keep.fine + 0.06); _good = 0; _fit()


func _arrive(to: String) -> void:
	if place: remove_child(place); place.queue_free()
	near = null; breath = -1.0; count = 0
	place = PLACES[to].new(); place.id = to; place.main = self; walker.place = place
	add_child(place); place.setup(); walker.put(place.start, place.start_yaw); sound.arrive(place.tune, place.air); lens.arrive()


func ride(to: String) -> void:
	if busy: return
	busy = true; walker.held = true; sound.play("chime"); sound.hush()
	await ui.veil(1.0, 1.6)
	if to in Keep.line() and not Keep.rode: Keep.rode = true; Keep.save()
	if to in Keep.DEEP or to in Keep.NIGHT: Keep.past = true
	if to in Keep.line() and to != Keep.back: Keep.back = ""
	_arrive(to)
	for i in 3: await get_tree().process_frame
	walker.held = false; busy = false
	if to != "station": ui.name_card(Words.t(to))          # (that one hasn't got a name)
	ui.veil(0.0, 2.4)


func visited(id: String) -> void:
	if id in Keep.line():
		Keep.at = id; Keep.back = ""
		if not id in Keep.done: Keep.done.append(id)
		Keep.save()
	sound.play("open")


## Out by the way that's opened. To the platform; but after the last stop on the map it's straight on to the train.
func home() -> void:
	if place.id in Keep.NIGHT or place.id == "last":          # (there's nobody left to stop at a platform for)
		if Keep.next_stop() == "": finale()
		else: ride("train")
	else: ride("train" if Keep.unlisted() else "station")


func begin() -> void:
	mode = "play"; walker.held = false; ui.play(); sound.play("chime")
	if place.has_method("begin"): place.begin()


func menu(on: bool) -> void:
	if mode == "title" or (busy and on): return
	mode = "menu" if on else "play"; walker.held = on; ui.menu(on); get_tree().paused = false
	if on: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func sit(s: Dictionary) -> void:
	if busy or walker.seat != null: return
	walker.sit(s); breath = -1.2; count = 0; sound.play("sit" if not s.has("duck") else "splash", -6.0 if not s.has("duck") else -14.0); near = null


## Down where you are.
func sit_here() -> void:
	if mode != "play" or busy or walker.seat != null or walker.in_water or not walker.is_on_floor() or not place.can_sit: return
	var p := walker.position; var f := -walker.cam.global_basis.z
	if can_duck(): walker.in_water = true; walker.surface = p.y + place.wade(p); sit({"eye": p + Vector3(0, minf(0.45, place.wade(p) - 0.2), 0), "yaw": walker.yaw, "pitch": clampf(walker.pitch, 0.0, 0.5), "stand": p, "foot": p, "duck": true}); return
	sit({"eye": p + Vector3(0, 0.82, 0), "yaw": walker.yaw, "pitch": clampf(walker.pitch, -0.3, 0.4), "stand": p, "foot": p + Vector3(f.x, 0, f.z).normalized() * 0.5})


## In water up to your waist, sitting down is going under. (Deeper, and you swim.)
func can_duck() -> bool: var d: float = place.wade(walker.position); return d > 0.62 and d < 1.25 and walker.is_on_floor() and not walker.in_water


func get_up() -> void:
	if walker.seat == null or walker.held: return
	walker.stand(); breath = -1.0; ui.ring(-1.0, false)
	if place.has_method("got_up"): place.got_up()


func _breathe(delta: float) -> void:
	if walker.seat == null or walker.seat.has("duck"): return          # (under the water you're holding it)
	var was := breath; breath += delta
	if breath < 0.0: return
	if was < 0.0: sound.play("in", -14.0)
	if was < IN and breath >= IN: sound.play("out", -14.0)
	if breath >= IN + OUT:
		breath = 0.0; count += 1; Keep.breaths += 1; sound.play("in", -14.0); _bloom(); lens.clear_up(); place.breathed(count)
	ui.ring(breath / IN if breath < IN else 1.0 - (breath - IN) / OUT, breath < IN, count < 2)


## A breath, and things grow.
func _bloom() -> void:
	var f: Vector3 = place.foot_of(walker.seat.foot); var r := 0.25 + 0.42 * (count - 1)
	if r > 3.2: return
	place.garden.ring(f, r, r + 0.75, 36 + 12 * count, false, place.bed); sound.bloom(count)
	var beds: Array = Keep.beds.get_or_add(place.id, [])
	for b in beds:
		if Vector3(b[0], b[1], b[2]).distance_to(f) < 0.9: b[3] = clampi(maxi(int(b[3]), count), 1, 6); Keep.save(); return
	beds.append([snappedf(f.x, 0.01), snappedf(f.y, 0.01), snappedf(f.z, 0.01), 1])
	if beds.size() > 9: beds.pop_front()
	Keep.save()


## Something's got you. You wake up on the train; there's a flower less; and where it happened, it's all still to do.
var woke := ""                          # what you think of first, on the train (scripts/places/train.gd)
func caught() -> void:
	if busy: return
	busy = true; walker.held = true; near = null; var it: Place = place; ui.prompt(""); ui.hush(); ui.black(true); sound.hush(); Keep.part.erase(it.id); Keep.back = it.id if it.id in Keep.line() else ""; woke = "caught_flower" if Keep.lose(it.id) else "caught_none"
	await get_tree().create_timer(2.6).timeout
	Keep.rode = true; _arrive("train"); var s: Dictionary = {"eye": Vector3(-1.02, 1.12, 1.6), "yaw": -PI * 0.5, "pitch": -0.16, "stand": Vector3(-0.45, 0.02, 1.6), "foot": Vector3(-0.45, 0.02, 1.6)}; walker.put(s.stand, s.yaw); walker.sit(s); walker.pitch = -0.9; walker.cam.position = s.eye - s.stand
	for i in 3: await get_tree().process_frame
	walker.held = false; busy = false; await ui.veil(0.0, 3.4); ui.black(false)


## The last train's gone: what happened next. Then you're on it after all.
func finale() -> void:
	busy = true; walker.held = true; ui.quiet(); await ui.last_words(["end_1", "end_2", "end_3"], "end_4"); Keep.ended = true; Keep.save()
	_arrive("train"); for i in 3: await get_tree().process_frame
	walker.held = false; busy = false; ui.veil(0.0, 4.0)


func _process(delta: float) -> void:
	_watch(delta)
	if mode != "play" or busy: ui.prompt(""); return
	_breathe(delta)
	near = null
	if walker.seat == null and not walker.held:
		var e := walker.cam.global_position; var f := -walker.cam.global_basis.z; var best := 0.0
		for s in place.spots:
			if s.when.is_valid() and not s.when.call(): continue
			var to: Vector3 = s.at - e; var flat := Vector2(to.x, to.z).length()
			if flat > s.r or absf(to.y) > 2.6: continue
			var k: float = f.dot(to.normalized()) + (1.0 - flat / s.r) * 0.35 + (s.get("pull", 0.0) if f.dot(to.normalized()) > 0.7 else 0.0)
			if k > 0.35 and k > best: best = k; near = s
	if near: ui.prompt(near.say.call() if near.say is Callable else Words.t(near.say))
	elif walker.seat != null and count >= 1: ui.prompt(Words.t("stand"), true)
	else: ui.prompt("")


## What your hands do as you do it. (Nothing for what isn't done with hands: whistling, getting on.)
const HAND := {"answer": "take", "boat": "take", "bulb_get": "take", "bulb_in": "take", "bulb_out": "take", "chain": "pull", "closing_off": "press", "cord": "pull", "crank": "crank", "down": "push", "float": "take", "kite": "take", "lamp_get": "take",
	"late_points": "pull", "late_pull": "pull", "late_turn": "pull", "lift": "press", "needle": "take", "panel": "push", "power": "pull", "pull": "pull", "signal": "press", "tea": "take", "throw": "pull", "tie": "take", "unbolt": "pull", "valve": "push", "warm": "take", "yellow": "push"}
func act() -> void:
	if mode != "play" or busy: return
	if walker.seat != null: get_up(); return
	if near:
		var s = near; near = null; var how: String = HAND.get(s.say, "") if s.say is String else s.get("hand", "push")
		if how != "": hands.reach(how, s.at)          # (a place that knows better says so itself)
		s.act.call()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E, KEY_ENTER, KEY_F: act()
			KEY_SPACE: if walker.seat != null: get_up()
			else: walker.jump()
			KEY_C: if walker.seat != null: get_up()
			else: sit_here()
			KEY_ESCAPE, KEY_TAB, KEY_P: menu(mode == "play")
			KEY_L: ui.swap_language()
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and mode == "play": walker.turn(e.relative)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and mode == "play" and not touch.used and e.device != InputEvent.DEVICE_ID_EMULATION:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else: act()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "play" and walker and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: menu(true)
