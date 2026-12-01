class_name Endings
extends Node
## The two ends of the dream, both first person (a camera on a rig with a walk in it), and both started from
## the altar in THE DESTINATION (scripts/world/destination.gd).
##
## FORGET    You turn away from the door and walk off into the dark; the light goes small behind you, and out.
##           Silence. You wake in your own bed. It's morning - the clock says so. You get up, go downstairs,
##           open the front door onto sunshine and birdsong, walk out to the street. Nothing is wrong. You look
##           back at the house... and up at your bedroom window, where the dream journal lies open on the desk,
##           with everything you wrote in the dream written in it. GOOD ENDING?
## REMEMBER  You reach for the door. Your hand stops short. Then you touch it, and it takes you: a fall through
##           everything (scripts/world/fall.gd), to another white door far below. White. Silence. Typed, one key
##           at a time: TO BE CONTINUED
##
## Endings.begin(kind). Neither explains itself.

static var current: Endings

var kind := ""
var rig: Node3D          # where you are and which way you face (yaw, pitch)
var cam: Camera3D        # your eyes, bobbing as you walk
var walking := 0.0       # how much of a walk is in it (0..1)
var surface := "concrete"
var _bob := 0.0
var _last_step := 0
var _layer: CanvasLayer
var _black: ColorRect
var _text: Label
var _q: Label
var _t := 0.0


static func begin(k: String) -> void:
	if current != null:
		return
	var e := Endings.new()
	e.name = "Endings"
	e.kind = k
	Game.main.add_child(e)
	current = e
	if k == "forget":
		e._forget()
	else:
		e._remember()


## Stop an ending part-way (the TERMINAL, or QUIT TO TITLE from the pause menu): its camera, its black, its
## tweens and coroutines all go with it, and the player gets their eyes and legs back.
static func abort() -> void:
	if current == null:
		return
	var e := current
	current = null
	if is_instance_valid(Game.player):
		Game.player.visible = true
		Game.player.set_physics_process(true)
		Game.player.camera.make_current()
	e.queue_free()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	rig = Node3D.new()
	add_child(rig)
	cam = Camera3D.new()
	cam.fov = 72.0
	cam.near = 0.03
	cam.far = 8000.0
	rig.add_child(cam)
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_black = ColorRect.new()
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.color = Color(0, 0, 0, 0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_black)
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.offset_left = -600
	box.offset_right = 600
	box.offset_top = -60
	box.offset_bottom = 60
	_layer.add_child(box)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 54)
	_text.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	_text.modulate.a = 0.0
	box.add_child(_text)
	_q = Label.new()
	_q.add_theme_font_size_override("font_size", 54)
	_q.add_theme_color_override("font_color", Color(0.62, 0.02, 0.02))
	_q.modulate.a = 0.0
	box.add_child(_q)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


## Wait for a tween to end (if it already has, don't wait for ever).
func _done(tw: Tween) -> void:
	if tw != null and tw.is_valid() and tw.is_running():
		await tw.finished


# ------------------------------------------------------------------ the rig

## Put the camera where the player's eyes are and take over.
func _take_eyes() -> void:
	var pl := Game.player
	rig.global_position = pl.camera.global_position
	rig.rotation = Vector3(pl._pitch, pl.rotation.y, 0)
	cam.make_current()
	pl.visible = false
	pl.set_physics_process(false)


func go(to: Vector3, seconds: float, trans := Tween.TRANS_SINE, ease := Tween.EASE_IN_OUT) -> Tween:
	var tw := create_tween()
	tw.tween_property(rig, "position", to, seconds).set_trans(trans).set_ease(ease)
	return tw


## Turn to a heading (degrees: 0 = facing -z, 90 = facing -x) and pitch (+ = up).
func turn(yaw_deg: float, pitch_deg: float, seconds: float, roll_deg := 0.0) -> Tween:
	var tw := create_tween().set_parallel()
	tw.tween_property(rig, "rotation:y", deg_to_rad(yaw_deg), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(rig, "rotation:x", deg_to_rad(pitch_deg), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(rig, "rotation:z", deg_to_rad(roll_deg), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw


## The heading and pitch (degrees) that look from `from` at `at`, the heading taken nearest the current one.
func aim(from: Vector3, at: Vector3) -> Vector2:
	var d := at - from
	var yaw := atan2(-d.x, -d.z)
	var cur := rig.rotation.y
	yaw = cur + wrapf(yaw - cur, -PI, PI)
	return Vector2(rad_to_deg(yaw), rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())))


func look_at_point(at: Vector3, seconds: float, from := Vector3.INF) -> Tween:
	var a := aim(rig.position if from == Vector3.INF else from, at)
	return turn(a.x, a.y, seconds)


func fade(alpha: float, seconds: float, col := Color.BLACK) -> Tween:
	_black.color = Color(col.r, col.g, col.b, _black.color.a)
	var tw := create_tween()
	tw.tween_property(_black, "color:a", alpha, seconds)
	return tw


func _process(delta: float) -> void:
	_t += delta
	if walking > 0.001:
		_bob += delta * 1.85
		var s := sin(_bob * PI)
		cam.position = Vector3(s * 0.022, absf(s) * 0.038 - 0.02, 0) * walking
		cam.rotation.z = s * 0.01 * walking
		var step := int(_bob)
		if step != _last_step:
			_last_step = step
			Sfx.play("step_%s_%d" % [surface, randi() % 4], -9.0 + 6.0 * (walking - 1.0), randf_range(0.92, 1.05))
	else:
		cam.position = cam.position.lerp(Vector3(0, sin(_t * 1.5) * 0.004, 0), clampf(delta * 3.0, 0.0, 1.0))
		cam.rotation.z = lerpf(cam.rotation.z, 0.0, clampf(delta * 3.0, 0.0, 1.0))


func _finish() -> void:
	Game.player.visible = true
	Game.player.set_physics_process(true)
	Game.player.camera.make_current()
	Game.in_sequence = false
	current = null
	Game.return_to_title()
	queue_free()


# ------------------------------------------------------------------ FORGET

func _forget() -> void:
	Game.in_sequence = true
	Game.set_mode("cinematic")
	var z := Game.zone as DestinationZone
	_take_eyes()
	var top := rig.position
	# turn your back on it
	await turn(rad_to_deg(rig.rotation.y) + 180.0, -4.0, 4.2).finished
	await _wait(0.6)
	# and walk away: down the steps, down the long way in, into the dark
	surface = "concrete"
	walking = 1.0
	var tw := go(Vector3(0, top.y, 4.3), 2.4, Tween.TRANS_LINEAR)
	z.set_fade(0.9)
	await _done(tw)
	await go(Vector3(0, 1.62, 9.8), 3.4, Tween.TRANS_LINEAR).finished
	tw = go(Vector3(0, 1.62, 26.0), 7.5, Tween.TRANS_LINEAR)
	_fade_zone(z, 0.9, 0.55, 7.5)
	await _wait(3.0)
	await turn(rad_to_deg(rig.rotation.y) - 150.0, 6.0, 1.8).finished       # a look back over your shoulder
	await _wait(1.1)
	await turn(rad_to_deg(rig.rotation.y) + 150.0, -2.0, 1.8).finished
	await _done(tw)
	tw = go(Vector3(0, 1.62, 50.0), 11.0, Tween.TRANS_LINEAR)
	_fade_zone(z, 0.55, 0.25, 11.0)
	var mg := create_tween()
	mg.tween_property(Sfx, "music_gain", 0.35, 11.0)
	await _wait(5.0)
	await turn(rad_to_deg(rig.rotation.y) + 155.0, 4.0, 2.2).finished       # and again: it's so small now
	await _wait(1.4)
	await turn(rad_to_deg(rig.rotation.y) - 155.0, -2.0, 2.2).finished
	await _done(tw)
	await go(Vector3(0, 1.62, 62.0), 4.0, Tween.TRANS_SINE, Tween.EASE_OUT).finished
	walking = 0.0
	# one last time: the light, a point, going out
	await turn(rad_to_deg(rig.rotation.y) + 180.0, 3.0, 3.0).finished
	await _wait(1.0)
	_fade_zone(z, 0.25, 0.0, 4.0)
	var shrink := create_tween().set_parallel()
	shrink.tween_property(z.door_glow, "scale", Vector3.ONE * 0.02, 4.0).set_trans(Tween.TRANS_SINE)
	shrink.tween_property(z.door_plane, "scale", Vector3(0.02, 0.02, 1.0), 4.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	Sfx.stop_music(4.5)
	await _wait(3.6)
	await fade(1.0, 2.0).finished
	# silence
	await _wait(3.5)
	await _wake_up()


func _fade_zone(z: DestinationZone, a: float, b: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float): z.set_fade(v), a, b, seconds)


func _wake_up() -> void:
	Game.enter_zone("bedroom_morning")
	Game.set_mode("cinematic")
	Game.player.visible = false
	Game.player.set_physics_process(false)
	cam.make_current()
	var bz := Game.zone as BedroomZone
	var G := BedroomZone.G
	if bz.birds:
		(bz.birds as AudioStreamPlayer).volume_db = -24.0
	# lying in bed, on your back, looking up at the ceiling
	rig.position = Vector3(2.0, 0.66, -1.5)
	rig.rotation = Vector3(deg_to_rad(82.0), PI, 0)
	cam.fov = 70.0
	# eyes opening: once, closing again, then open
	_black.color = Color(0, 0, 0, 1)
	await fade(0.55, 1.4).finished
	await fade(1.0, 0.35).finished
	await _wait(0.5)
	await fade(0.2, 1.6).finished
	await fade(0.75, 0.25).finished
	await fade(0.0, 2.2).finished
	await _wait(1.6)
	# toward the window: light
	await look_at_point(Vector3(0.6, 1.5, -2.3), 3.0).finished
	await _wait(2.2)
	# sit up, feet on the floor
	var tw := go(Vector3(1.55, 1.12, -1.15), 3.2)
	turn(170.0, -6.0, 3.2)
	await _done(tw)
	await _wait(0.6)
	# the clock
	await look_at_point(Vector3(2.25, 0.62, 0.3), 1.8).finished
	await _wait(2.6)
	await turn(rad_to_deg(rig.rotation.y) + 25.0, 0.0, 1.6).finished
	# up, and out
	await go(Vector3(1.5, 1.62, -0.6), 1.8).finished
	await look_at_point(Vector3(1.5, 1.5, 2.3), 1.4).finished
	surface = "wood"
	walking = 0.75
	await go(Vector3(1.5, 1.62, 1.6), 2.6, Tween.TRANS_LINEAR).finished
	await go(Vector3(1.5, 1.62, 2.9), 1.5, Tween.TRANS_LINEAR).finished
	await turn(90.0, -4.0, 1.2).finished
	await go(Vector3(0.45, 1.62, 2.9), 1.3, Tween.TRANS_LINEAR).finished
	# down the stairs
	turn(90.0, -24.0, 1.0)
	await go(Vector3(-3.4, G + 1.62, 2.9), 5.6, Tween.TRANS_LINEAR).finished
	turn(150.0, -2.0, 1.4)
	await go(Vector3(-4.6, G + 1.62, 3.1), 1.6, Tween.TRANS_LINEAR).finished
	await turn(180.0, 0.0, 1.0).finished
	await go(Vector3(-5.0, G + 1.62, 3.7), 1.5, Tween.TRANS_SINE, Tween.EASE_OUT).finished
	walking = 0.0
	await _wait(0.8)
	# the front door, and the morning
	bz.open_front_door()
	Sfx.play("door_creak", -6.0, 1.1)
	_black.color = Color(1, 1, 1, 0)
	var flare := create_tween()
	flare.tween_property(_black, "color:a", 0.55, 0.5)
	flare.tween_property(_black, "color:a", 0.0, 2.2)
	if bz.birds:
		create_tween().tween_property(bz.birds, "volume_db", -10.0, 2.5)
	await _wait(2.4)
	surface = "concrete"
	walking = 0.7
	await go(Vector3(-5.0, G + 1.62, 6.4), 2.8, Tween.TRANS_LINEAR).finished
	await go(Vector3(-5.0, G + 1.62, 10.7), 3.6, Tween.TRANS_SINE, Tween.EASE_OUT).finished
	walking = 0.0
	# the street. Nothing's wrong. Nothing's watching.
	await _wait(1.0)
	await turn(235.0, 2.0, 3.0).finished
	await _wait(1.4)
	await turn(125.0, 3.0, 4.2).finished
	await _wait(1.2)
	await turn(180.0, 6.0, 2.4).finished
	await _wait(2.6)
	# turn back toward the house
	await turn(0.0, 8.0, 4.0).finished
	await _wait(2.2)
	# and then the camera leaves you, over the roof, to your window
	var path := [[Vector3(-8.6, 0.6, 6.6), 3.4], [Vector3(-7.2, 1.7, 1.2), 3.2], [Vector3(-4.3, 1.62, 0.2), 3.4]]
	look_at_point(Vector3(-4.0, 0.5, 0.0), 3.4, path[0][0])
	for st in path:
		var at: Vector3 = st[0]
		var tw2 := go(at, st[1], Tween.TRANS_SINE, Tween.EASE_IN_OUT)
		if at.x > -5.0:
			look_at_point(Vector3(-2.8, 1.4, 0.15), st[1], at)
		await _done(tw2)
	await _wait(0.8)
	# the desk. The notebook. Open.
	var zoom := create_tween().set_parallel()
	zoom.tween_property(rig, "position", Vector3(-2.96, 1.36, -0.08), 6.0).set_trans(Tween.TRANS_SINE)
	zoom.tween_property(cam, "fov", 19.0, 8.5).set_trans(Tween.TRANS_SINE)
	look_at_point(Vector3(-2.13, 0.775, -0.2), 4.0, Vector3(-2.96, 1.36, -0.08))
	if bz.birds:
		create_tween().tween_property(bz.birds, "volume_db", -40.0, 9.0)
	await _done(zoom)
	await _wait(3.5)
	await fade(1.0, 4.0).finished
	if bz.birds:
		(bz.birds as Node).queue_free()
	await _wait(2.0)
	# GOOD ENDING?
	_text.text = "GOOD ENDING"
	_q.text = "?"
	var card := create_tween().set_parallel()
	card.tween_property(_text, "modulate:a", 1.0, 2.0)
	card.tween_property(_q, "modulate:a", 1.0, 2.0).set_delay(1.2)
	await _wait(9.0)
	var out := create_tween().set_parallel()
	out.tween_property(_text, "modulate:a", 0.0, 2.0)
	out.tween_property(_q, "modulate:a", 0.0, 2.0)
	await _wait(3.0)
	Settings.set_meta("ending_forget", true)
	_finish()


# ------------------------------------------------------------------ REMEMBER

func _remember() -> void:
	Game.in_sequence = true
	Game.set_mode("cinematic")
	var z := Game.zone as DestinationZone
	var pl := Game.player
	# your own eyes for this, and your own hand
	pl.set_physics_process(false)
	pl.hands.visible = true
	var hands := pl.hands
	var start := pl.global_position
	var at := Vector3(0, start.y, 1.7)
	var tw := create_tween().set_parallel()
	tw.tween_property(pl, "global_position", at, 2.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(pl, "rotation:y", 0.0, 2.0).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(v: float):
		pl._pitch = v
		pl.head.rotation.x = v, pl._pitch, deg_to_rad(6.0), 2.2).set_trans(Tween.TRANS_SINE)
	Sfx.music_gain = 1.0
	var dim := create_tween().set_parallel()
	dim.tween_property(z.door_plane.material_override, "emission_energy_multiplier", 1.4, 2.4)
	dim.tween_method(func(v: float): (z.door_glow.material_override as StandardMaterial3D).albedo_color.a = v, 0.42, 0.12, 2.4)
	await _done(tw)
	await _wait(0.8)
	# reach...
	var r := create_tween()
	r.tween_property(hands, "extend", 0.62, 2.8).set_trans(Tween.TRANS_SINE)
	await r.finished
	# ...and stop
	r = create_tween()
	r.tween_property(hands, "extend", 0.42, 0.9).set_trans(Tween.TRANS_SINE)
	await r.finished
	await _wait(1.6)
	# then all the way
	Sfx.stop_music(2.0)
	r = create_tween().set_parallel()
	r.tween_property(hands, "extend", 1.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	r.tween_property(pl, "global_position", at + Vector3(0, 0, -0.75), 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	r.tween_property(z.door_plane.material_override, "emission_energy_multiplier", 2.2, 1.7)
	await r.finished
	# contact
	Sfx.play_music("ascension", 0.01)
	Sfx.music_gain = 1.0
	_black.color = Color(1, 1, 1, 0.75)
	fade(0.15, 0.4, Color.WHITE)
	pl.jolt(Vector3(-5, 0, 0))
	var ripple := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95
	tm.outer_radius = 1.0
	ripple.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0, 0, 0)
	rm.emission_enabled = true
	rm.emission = Color(1, 1, 1)
	rm.emission_energy_multiplier = 8.0
	ripple.material_override = rm
	z.add_child(ripple)
	ripple.global_position = z.door_center() + Vector3(0, -0.8, 0.12)
	ripple.rotation = Vector3(PI * 0.5, 0, 0)
	ripple.scale = Vector3.ONE * 0.1
	create_tween().tween_property(ripple, "scale", Vector3.ONE * 4.0, 1.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	await _wait(0.5)
	# it takes you
	var fov0 := pl.camera.fov
	z.door_plane.material_override.set("emission_energy_multiplier", 14.0)
	var pull := create_tween().set_parallel()
	pull.tween_property(pl, "global_position", at + Vector3(0, 0.2, -2.6), 1.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	pull.tween_property(pl.camera, "fov", 150.0, 1.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	fade(1.0, 1.4, Color.WHITE)
	await _wait(1.7)
	hands.extend = 0.0
	pl.camera.fov = fov0
	await _fall()


func _fall() -> void:
	# (the music started at contact: its cut, at 42 s, is the white flash at the end of the fall)
	var t0 := 2.2
	Game.enter_zone("fall")
	Game.set_mode("cinematic")
	Game.player.visible = false
	Game.player.set_physics_process(false)
	var fz := Game.zone as FallZone
	cam.make_current()
	cam.fov = 78.0
	var wind := Sfx.make_loop("wind", false, -30.0)
	add_child(wind)
	var t := t0
	fade(0.0, 0.9, Color.WHITE)
	var dt := 0.0
	var shake := 0.0
	while t < 42.0:
		dt = get_process_delta_time()
		t += dt
		var p := fz.place_body(t)
		var speed := 25.0 + 6.0 * t
		# the camera: above you, turning slowly round, looking down past you at what's coming
		var a := t * 0.3
		var dist := 3.4 + 1.0 * sin(t * 0.21)
		var off := Vector3(cos(a) * dist, 2.3 + 0.8 * sin(t * 0.37), sin(a) * dist)
		var last := clampf((t - (FallZone.DOOR_T - 3.5)) / 3.5, 0.0, 1.0)
		off = off.lerp(Vector3(0.3, 3.2, 0.9), last * last)                 # at the end: right behind you, looking down at it
		shake = clampf(speed / 260.0, 0.0, 1.0)
		var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.06 * shake
		rig.global_position = p + off + jitter
		var look := p + Vector3(0, -3.5 - 10.0 * last, 0)
		if rig.global_position.distance_to(look) > 0.01:
			rig.look_at(look, Vector3(sin(t * 0.13), 0, cos(t * 0.13)) if last < 0.5 else Vector3.FORWARD)
		cam.fov = 78.0 + 22.0 * shake
		(wind as AudioStreamPlayer).volume_db = lerpf(-30.0, -6.0, shake)
		await get_tree().process_frame
	# white
	_black.color = Color(1, 1, 1, 1)
	wind.queue_free()
	Sfx.stop_music(0.01)
	await _wait(1.6)
	await fade(1.0, 3.2, Color.BLACK).finished
	await _wait(1.4)
	# TO BE CONTINUED, typed
	_text.text = ""
	_text.modulate.a = 1.0
	_text.add_theme_font_size_override("font_size", 40)
	var words := "TO BE CONTINUED"
	for i in words.length():
		_text.text = words.substr(0, i + 1) + "_"
		if words[i] != " ":
			Sfx.play("keytype", -4.0, randf_range(0.9, 1.12))
		await _wait(randf_range(0.11, 0.26) if words[i] != " " else 0.32)
	for k in 4:
		_text.text = words + ("_" if k % 2 == 0 else " ")
		await _wait(0.5)
	_text.text = words
	await _wait(4.0)
	await create_tween().tween_property(_text, "modulate:a", 0.0, 1.5).finished
	await _wait(1.0)
	Settings.set_meta("ending_remember", true)
	_finish()
