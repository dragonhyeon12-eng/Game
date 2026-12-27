class_name BedroomZone
extends Zone
## The player's bedroom, late at night. The computer plays the lucid dreaming tutorial; the notebook
## receives the rules; the bed starts the dream.
## The "waking" variant is used by the death sequence: same room, monitor off, lamp off.
##
## Layout (m): interior X -2.6..2.6, Z -2.2..2.2, Y 0..2.6.
##   -X wall: desk + computer   +X wall: bed and wardrobe   -Z wall: window   +Z wall: door

var waking := false
## The morning after (FORGET): the same house in daylight, the street outside, and on the desk, the notebook -
## open. Only ever seen in its cutscene (scripts/world/endings.gd).
var morning := false
var front_door: Node3D
var birds: Node
var egg_chance := 0.1        # (the monitor after you die: one time in ten...)
## The dream copy of the room (THE CITY's first stage): morning, the street outside in sunshine,
## and a clock that can't keep its story straight. The reality check happens here.
var dreaming := false
var _desk_notebook: Node3D
var _clock_label: Label3D
var _clock_read := 0          # 0 not read, 1 read once (3:12), 2 changed while unwatched
var _clock_unseen := 0.0

const WALL := Color(0.42, 0.45, 0.52)
const FLOOR := Color(0.30, 0.19, 0.11)
const CEILING := Color(0.75, 0.75, 0.73)
const WOOD := Color(0.24, 0.15, 0.09)
const DARK_WOOD := Color(0.13, 0.08, 0.05)
const TRIM := Color(0.8, 0.79, 0.75)
const PLASTIC := Color(0.03, 0.03, 0.035)


func skirting() -> Color: return Color(0.42, 0.4, 0.36, 0.1)
func age() -> float: return 0.6
func zone_id() -> String: return "bedroom"
func floor_surface() -> String: return "wood"
func fear_gain() -> float: return 0.5
func fear_decay() -> float: return 4.0
func walk_speed() -> float: return 2.0
func sprint_speed() -> float: return 2.8


func _house_on() -> bool:
	return not waking and not dreaming


func player_start() -> Transform3D:
	if morning:
		return Transform3D(Basis(), Vector3(2.0, 0.6, -1.4))         # (in bed: the cutscene has the camera)
	if _house_on():
		# just up off the couch downstairs, the TV still on
		return Transform3D(Basis.from_euler(Vector3(deg_to_rad(-4), deg_to_rad(180), 0)), Vector3(0.0, G + 0.05, 0.75))
	if waking or dreaming:
		# sitting up at the edge of the bed, facing the dark monitor
		return Transform3D(Basis.from_euler(Vector3(deg_to_rad(-8), deg_to_rad(90), 0)), Vector3(1.2, 0.05, -0.9))
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(-6), deg_to_rad(90), 0)), Vector3(-1.0, 0.05, -0.6))


func build() -> void:
	if _house_on():
		_house()
	_room()
	_furniture()
	_lighting()
	if morning:
		_outside()
		_morning_things()
	else:
		_interactables()
	ambient("room_tone", Vector3(-2.2, 0.8, -0.8), false, -10.0 if not waking else -16.0)
	if dreaming:
		ambient("city", Vector3(0.6, 1.4, -3.0), true, -10.0, 12.0)
		_clock_label = label(Vector3(2.25, 0.62, 0.3), 90, "3:12", 0.07, Color(1.0, 0.25, 0.2))
		if not furnish("alarm_clock", Vector3(2.25, 0.56, 0.3), -90.0):
			box(Vector3(2.25, 0.62, 0.3), Vector3(0.12, 0.1, 0.22), PLASTIC, false)
		_clock_label.position.x -= 0.065


func _room() -> void:
	box(Vector3(0, -0.1, 0), Vector3(5.6, 0.2, 4.8), FLOOR, true, 0.0, "wood")
	box(Vector3(0, 2.7, 0), Vector3(5.6, 0.2, 4.8), CEILING, true, 0.0, "plaster")
	if morning:      # a window over the desk, west, over the kitchen's flat roof
		wall_run(Vector3(-2.7, 0, -2.4), Vector3(-2.7, 0, 2.4), 2.6, [[-0.5, 0.8, 2.0, 0.95]], WALL, "wallpaper", 0.2)
		for zz in [-0.52, 0.82]:
			box(Vector3(-2.7, 1.475, zz), Vector3(0.24, 1.09, 0.05), TRIM, false)
		for yy in [0.93, 2.02]:
			box(Vector3(-2.7, yy, 0.15), Vector3(0.24, 0.05, 1.4), TRIM, false)
		box(Vector3(-2.62, 0.92, 0.15), Vector3(0.16, 0.04, 1.4), TRIM, false)
	else:
		box(Vector3(-2.7, 1.3, 0), Vector3(0.2, 2.6, 4.8), WALL, true, 0.0, "wallpaper")
	box(Vector3(2.7, 1.3, 0), Vector3(0.2, 2.6, 4.8), WALL, true, 0.0, "wallpaper")
	if _house_on():   # the door stands open onto the landing
		box(Vector3(-0.88, 1.3, 2.3), Vector3(3.84, 2.6, 0.2), WALL, true, 0.0, "wallpaper")
		box(Vector3(2.38, 1.3, 2.3), Vector3(0.84, 2.6, 0.2), WALL, true, 0.0, "wallpaper")
		box(Vector3(1.5, 2.33, 2.3), Vector3(0.92, 0.55, 0.2), WALL, true, 0.0, "wallpaper")
	else:
		box(Vector3(0, 1.3, 2.3), Vector3(5.6, 2.6, 0.2), WALL, true, 0.0, "wallpaper")
	# -Z wall with a window opening (X -0.1..1.3, Y 0.9..2.0)
	box(Vector3(-1.45, 1.3, -2.3), Vector3(2.7, 2.6, 0.2), WALL, true, 0.0, "wallpaper")
	box(Vector3(2.05, 1.3, -2.3), Vector3(1.5, 2.6, 0.2), WALL, true, 0.0, "wallpaper")
	box(Vector3(0.6, 0.45, -2.3), Vector3(1.4, 0.9, 0.2), WALL, true, 0.0, "wallpaper")
	box(Vector3(0.6, 2.3, -2.3), Vector3(1.4, 0.6, 0.2), WALL, true, 0.0, "wallpaper")
	if furnish("sash_window", Vector3(0.6, 0.9, -2.3), 0.0):
		blocker(Vector3(0.6, 0.88, -2.22), Vector3(1.5, 0.05, 0.3))
	else:
		box(Vector3(0.6, 0.88, -2.22), Vector3(1.5, 0.05, 0.3), TRIM)
		box(Vector3(0.6, 2.0, -2.3), Vector3(1.46, 0.05, 0.08), TRIM, false)
		box(Vector3(-0.12, 1.45, -2.3), Vector3(0.05, 1.15, 0.08), TRIM, false)
		box(Vector3(1.32, 1.45, -2.3), Vector3(0.05, 1.15, 0.08), TRIM, false)
		box(Vector3(0.6, 1.45, -2.3), Vector3(0.03, 1.1, 0.07), TRIM, false)
		box(Vector3(0.6, 1.45, -2.3), Vector3(1.4, 0.03, 0.05), TRIM, false)
	# curtains, half drawn
	if not furnish("curtain", Vector3(-0.32, 0.82, -2.14), 0.0, Vector3.ZERO, Vector3.ZERO, 0.95):
		box(Vector3(-0.3, 1.5, -2.14), Vector3(0.4, 1.3, 0.06), Color(0.25, 0.12, 0.15), false, 0.0, "fabric")
	if not furnish("curtain", Vector3(1.52, 0.82, -2.14), 0.0, Vector3.ZERO, Vector3.ZERO, 0.95):
		box(Vector3(1.5, 1.5, -2.14), Vector3(0.3, 1.3, 0.06), Color(0.25, 0.12, 0.15), false, 0.0, "fabric")
	# outside: night sky, rooftops, one lit window across the road, the moon
	var day := dreaming or morning
	box(Vector3(0.6, 3.0, -16), Vector3(40, 24, 0.2), Color(0.55, 0.75, 0.98) if day else Color(0.012, 0.017, 0.045), false)
	box(Vector3(-2.0, 0.0, -9), Vector3(5, 5, 3), Color(0.85, 0.7, 0.55) if day else Color(0.02, 0.02, 0.025), false, 0.0, "plaster")
	box(Vector3(4.0, -0.5, -10), Vector3(4, 6, 3), Color(0.8, 0.6, 0.55) if day else Color(0.025, 0.02, 0.02), false, 0.0, "plaster")
	part("box", Vector3(3.2, 1.7, -8.45), Vector3(0.5, 0.6, 0.02), Color(1.0, 0.75, 0.4), null, Vector3.ZERO, 2.5)
	if not day:
		part("sphere", Vector3(-3.0, 6.5, -15.5), Vector3.ONE * 1.1, Color(0.85, 0.88, 1.0), null, Vector3.ZERO, 3.0)
	# skirting, rug, posters
	box(Vector3(-2.59, 0.05, 0), Vector3(0.02, 0.1, 4.4), TRIM, false)
	box(Vector3(2.59, 0.05, 0), Vector3(0.02, 0.1, 4.4), TRIM, false)
	box(Vector3(0, 0.05, 2.19), Vector3(5.2, 0.1, 0.02), TRIM, false)
	if prop("rug_rect", Vector3(0, 0.0, 0), 0.0, 1.45) == null:
		box(Vector3(0, 0.006, 0), Vector3(2.3, 0.012, 1.7), Color(0.38, 0.16, 0.14), false, 0.0, "carpet")
	if prop("poster_band", Vector3(-0.8, 1.6, 2.2), 180.0) == null:
		box(Vector3(-0.8, 1.6, 2.185), Vector3(0.6, 0.85, 0.02), Color(0.12, 0.2, 0.35), false)
		box(Vector3(-0.8, 1.75, 2.17), Vector3(0.4, 0.3, 0.01), Color(0.8, 0.55, 0.2), false)
	if prop("poster_hills", Vector3(2.6, 1.7, 0.9), -90.0) == null:
		box(Vector3(2.585, 1.7, 0.9), Vector3(0.02, 0.4, 0.55), Color(0.5, 0.6, 0.45), false)
	# door on +Z wall
	var bd := door(Vector3(1.5, 0, 2.3) if _house_on() else Vector3(1.5, 0, 2.17), 180, Color(0.62, 0.56, 0.5))
	if _house_on():
		var leaf := bd.get_node_or_null("Leaf") as Node3D
		if leaf:
			leaf.rotation_degrees.y = 95.0


func _furniture() -> void:
	# desk against -X wall
	if not furnish("desk_wood", Vector3(-2.25, 0, -0.8), 90.0, Vector3(1.5, 0.76, 0.7), Vector3(0, 0.38, 0)):
		box(Vector3(-2.25, 0.74, -0.8), Vector3(0.7, 0.04, 1.5), WOOD, true, 0.0, "wood")
		for p in [Vector2(-2.55, -1.5), Vector2(-1.95, -1.5), Vector2(-2.55, -0.1), Vector2(-1.95, -0.1)]:
			box(Vector3(p.x, 0.36, p.y), Vector3(0.04, 0.72, 0.04), DARK_WOOD, true, 0.0, "wood")
	# monitor, keyboard and mouse
	var pc := prop("pc_set", Vector3(-2.43, 0.76, -0.8), 90.0)
	if pc == null:
		shape_at("cylinder", Vector3(-2.42, 0.77, -0.8), Vector3(0.18, 0.02, 0.18), PLASTIC)
		box(Vector3(-2.44, 0.86, -0.8), Vector3(0.04, 0.16, 0.04), PLASTIC, false)
	if pc == null:
		box(Vector3(-2.43, 1.13, -0.8), Vector3(0.05, 0.38, 0.64), PLASTIC)
	else:
		blocker(Vector3(-2.43, 1.13, -0.8), Vector3(0.05, 0.38, 0.64))
	if waking and randf() < egg_chance:
		# ...one time in ten, the monitor isn't showing nothing.
		part("box", Vector3(-2.398, 1.13, -0.8), Vector3(0.01, 0.33, 0.58), Color(0.02, 0.02, 0.02), null, Vector3.ZERO, 0.0)
		_egg_screen()
	elif morning:
		part("box", Vector3(-2.398, 1.13, -0.8), Vector3(0.01, 0.33, 0.58), Color(0.02, 0.02, 0.025), null, Vector3.ZERO, 0.0, 0.1)   # off
	elif waking:
		# the monitor is on, showing nothing
		part("box", Vector3(-2.398, 1.13, -0.8), Vector3(0.01, 0.33, 0.58), Color(0.25, 0.3, 0.4), null, Vector3.ZERO, 1.0)
		label(Vector3(-2.388, 1.13, -0.8), 90, "NO SIGNAL", 0.03, Color(0.85, 0.9, 1.0))
	else:
		part("box", Vector3(-2.398, 1.13, -0.8), Vector3(0.01, 0.33, 0.58), Color(0.35, 0.45, 0.65), null, Vector3.ZERO, 1.2)
		label(Vector3(-2.388, 1.17, -0.8), 90, "HOW TO LUCID DREAM TONIGHT!\n(100% WORKING)", 0.03, Color(1, 1, 1))
		label(Vector3(-2.388, 1.03, -0.8), 90, "LucidLarry  -  2.1M views", 0.016, Color(0.8, 0.85, 1.0))
	# keyboard, mouse, mug
	if pc == null:
		box(Vector3(-2.13, 0.77, -0.8), Vector3(0.16, 0.02, 0.44), PLASTIC, false)
		box(Vector3(-2.12, 0.77, -0.4), Vector3(0.1, 0.025, 0.06), PLASTIC, false)
	if not furnish("mug", Vector3(-2.28, 0.76, -1.2), 200.0):
		shape_at("cylinder", Vector3(-2.3, 0.81, -1.38), Vector3(0.08, 0.1, 0.08), Color(0.7, 0.25, 0.2))
	# the notebook (dark red cover)
	_desk_notebook = prop("notebook", Vector3(-2.13, 0.76, -0.2), 90.0)
	if _desk_notebook == null:
		_desk_notebook = part("box", Vector3(-2.13, 0.768, -0.2), Vector3(0.17, 0.016, 0.23), Color(0.42, 0.06, 0.06))
	# desk lamp
	if not furnish("desk_lamp", Vector3(-2.42, 0.76, -1.42), 0.0):
		shape_at("cylinder", Vector3(-2.4, 0.77, -1.42), Vector3(0.12, 0.02, 0.12), PLASTIC)
		box(Vector3(-2.4, 0.98, -1.42), Vector3(0.02, 0.42, 0.02), PLASTIC, false)
		shape_at("cone", Vector3(-2.36, 1.2, -1.42), Vector3(0.14, 0.12, 0.14), PLASTIC)
	# chair
	if not furnish("office_chair", Vector3(-1.62, 0, -0.8), -90.0, Vector3(0.5, 1.0, 0.5), Vector3(0, 0.5, 0)):
		box(Vector3(-1.65, 0.46, -0.8), Vector3(0.44, 0.06, 0.44), PLASTIC)
		box(Vector3(-1.42, 0.8, -0.8), Vector3(0.05, 0.55, 0.42), PLASTIC)
		shape_at("cylinder", Vector3(-1.65, 0.22, -0.8), Vector3(0.05, 0.4, 0.05), PLASTIC)
		shape_at("cylinder", Vector3(-1.65, 0.03, -0.8), Vector3(0.5, 0.04, 0.5), PLASTIC)
	# bed along +X wall, the nightstand by it
	if not furnish("bed_single", Vector3(2.0, 0, -1.02), 0.0, Vector3(1.12, 0.6, 2.06), Vector3(0, 0.3, 0)):
		box(Vector3(2.0, 0.18, -1.02), Vector3(1.12, 0.26, 2.06), DARK_WOOD, true, 0.0, "wood")
		box(Vector3(2.0, 0.4, -1.0), Vector3(1.02, 0.18, 1.94), Color(0.82, 0.82, 0.8), true, 0.0, "fabric")
		box(Vector3(2.0, 0.54, -1.78), Vector3(0.62, 0.11, 0.32), Color(0.88, 0.88, 0.86), false, 0.0, "fabric")
		box(Vector3(2.0, 0.51, -0.78), Vector3(1.04, 0.05, 1.4), Color(0.16, 0.3, 0.36), false, 0.0, "fabric")
		box(Vector3(2.0, 0.62, -2.08), Vector3(1.12, 0.9, 0.08), DARK_WOOD, true, 0.0, "wood")
	else:
		blocker(Vector3(2.0, 0.55, -2.06), Vector3(1.12, 1.1, 0.08))
	if not furnish("nightstand", Vector3(2.25, 0, 0.3), -90.0, Vector3(0.5, 0.56, 0.45), Vector3(0, 0.28, 0)):
		box(Vector3(2.25, 0.28, 0.3), Vector3(0.5, 0.56, 0.45), WOOD, true, 0.0, "wood")
	# wardrobe with the covered mirror
	if not furnish("wardrobe", Vector3(2.25, 0, 1.4), -90.0, Vector3(1.3, 2.0, 0.7), Vector3(0, 1.0, 0)):
		box(Vector3(2.25, 1.0, 1.4), Vector3(0.7, 2.0, 1.3), WOOD, true, 0.0, "wood")
	if prop("mirror_towel", Vector3(1.87, 1.15, 1.4), -90.0, 0.9) == null:
		box(Vector3(1.893, 1.15, 1.4), Vector3(0.016, 1.0, 0.56), Color(0.55, 0.6, 0.62), false, 0.0, 0.1)
		box(Vector3(1.872, 1.28, 1.4), Vector3(0.02, 0.82, 0.62), Color(0.82, 0.8, 0.74), false, 0.0, "fabric")
		box(Vector3(1.86, 1.69, 1.4), Vector3(0.04, 0.06, 0.66), Color(0.78, 0.76, 0.7), false)


func _lighting() -> void:
	if morning:
		_morning_light()
		return
	if dreaming:
		# morning sun pouring through the window: the dream starts warm and safe
		var envd := make_env(Color(0.9, 0.85, 0.75), 0.55)
		envd.background_mode = Environment.BG_COLOR
		envd.background_color = Color(0.6, 0.78, 1.0)
		envd.glow_intensity = 0.8
		envd.tonemap_exposure = EXPOSURE * 1.05
		environment(envd)
		spot(Vector3(0.6, 3.4, -4.6), Vector3(1.2, 0, 0.6), Color(1.0, 0.88, 0.7), 4.0, 9.0, 24.0)
		omni(Vector3(0.6, 1.6, -1.6), Color(1.0, 0.9, 0.75), 0.6, 6.0, false)
		return
	var env := make_env(Color(0.25, 0.3, 0.5), 0.12)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.glow_intensity = 0.9
	env.tonemap_exposure = EXPOSURE * 0.95
	environment(env)
	# moonlight through the window, a sodium street lamp below it
	spot(Vector3(0.6, 2.4, -3.2), Vector3(0.6, 0, 0.2), Color(0.55, 0.65, 1.0), 0.45, 7.0, 20.0)
	omni(Vector3(2.5, -0.4, -7.0), Color(1.0, 0.6, 0.3), 1.0 if waking else 2.0, 9.0)
	if not waking:
		omni(Vector3(-2.3, 1.05, -1.42), Color(1.0, 0.72, 0.42), 1.1, 5.0, false)  # desk lamp (inside its shade: no shadows)
	omni(Vector3(-2.2, 1.13, -0.8), Color(0.6, 0.72, 1.0), 0.6 if not waking else 0.9, 3.5 if not waking else 5.0, false)  # monitor glow


func _interactables() -> void:
	if waking:
		return
	if dreaming:
		_dream_interactables()
		return
	interactable(Vector3(-2.32, 1.12, -0.8), Vector3(0.28, 0.48, 0.72),
		func(): return "The video's over" if Game.has_flag("tutorial_done") else "Watch the video",
		func():
			if Game.has_flag("tutorial_done"):
				Game.hud.show_thought("\"Like and subscribe.\" Yeah. Sure.", 3.0)
			else:
				Game.request_tutorial())
	interactable(Vector3(-2.13, 0.78, -0.2), Vector3(0.3, 0.12, 0.32),
		func(): return "Take the notebook" if Game.has_flag("tutorial_done") else "Notebook",
		func():
			if not Game.has_flag("tutorial_done"):
				Game.hud.show_thought("My dream journal. Empty, mostly. Tonight that changes.", 3.5)
				return
			Game.set_flag("has_notebook")
			_desk_notebook.visible = false
			Game.hud.show_hint("Read the notebook any time: N", 6.0),
		func(): return not Game.has_flag("has_notebook"))
	interactable(Vector3(2.0, 0.5, -1.0), Vector3(1.1, 0.5, 2.0),
		func(): return "Go to sleep",
		func():
			if not Game.has_flag("tutorial_done"):
				Game.hud.show_thought("Not yet. I want to finish that video first.", 3.0)
			elif not Game.has_flag("has_notebook"):
				Game.hud.show_thought("The notebook. I should keep it close tonight.", 3.0)
			else:
				Game.request_sleep())
	interactable(Vector3(1.9, 1.25, 1.4), Vector3(0.16, 0.96, 0.68),
		func(): return "Wardrobe mirror",
		func(): Game.hud.show_thought("There's a towel hanging over the mirror. You leave it there.", 3.5))
	interactable(Vector3(0.6, 1.45, -2.22), Vector3(1.4, 1.1, 0.16),
		func(): return "Window",
		func(): Game.hud.show_thought("Quiet street. Somebody left a light on across the road.", 3.0))


func on_player_entered(from_save: bool) -> void:
	if morning:
		_desk_notebook.visible = false
		return
	_desk_notebook.visible = waking or (not dreaming and not Game.has_flag("has_notebook"))
	if _house_on() and not from_save and not Game.has_flag("tutorial_done"):
		Game.hud.show_thought("...Fell asleep on the couch again. Three in the morning.\nThat video I saved. Upstairs - my room.", 5.0)
	if dreaming:
		_desk_notebook.visible = false
		Game.hud.show_thought("...Morning? No. I was asleep a minute ago.", 4.0)
		Game.hud.show_hint("Reality check: read the clock by the bed. Look away. Read it again.", 8.0)


func _dream_interactables() -> void:
	interactable(Vector3(2.25, 0.62, 0.3), Vector3(0.3, 0.3, 0.4),
		func(): return "Read the clock",
		func():
			if _clock_read == 0:
				_clock_read = 1
				Game.hud.show_thought("3:12. ...Same as when I went to bed. Look away, then read it again.", 4.0)
			elif _clock_read == 1:
				Game.hud.show_thought("Still 3:12. Look away first. Really look away.", 3.0)
			elif not Game.has_flag("city_realitycheck"):
				Game.set_flag("city_realitycheck")
				Sfx.play("chime", -4.0, 0.8)
				Game.hud.show_thought("11:68. That's not a time. ...I'm dreaming. I'm DREAMING.", 4.5)
			else:
				Game.hud.show_thought("It reads something different every time I look.", 3.0))
	interactable(Vector3(1.5, 1.0, 2.14), Vector3(0.92, 2.0, 0.16),
		func(): return "Go outside" if Game.has_flag("city_realitycheck") else "Door",
		func():
			if Game.has_flag("city_realitycheck"):
				Game.leave_dream_house()
			else:
				Game.hud.show_thought("Something's off about this morning. Check first.", 3.0))
	interactable(Vector3(0.6, 1.45, -2.22), Vector3(1.4, 1.1, 0.16),
		func(): return "Window",
		func(): Game.hud.show_thought("Sunshine. Summer. It was the middle of the night a minute ago.", 3.5))


func _process(delta: float) -> void:
	_egg_frame(delta)
	_house_process(delta)
	if not dreaming or _clock_label == null:
		return
	# the clock only changes while nobody is reading it
	if _clock_read == 1:
		if Observation.is_observed(_clock_label.global_position, 0.15):
			_clock_unseen = 0.0
		else:
			_clock_unseen += delta
			if _clock_unseen > 1.0:
				_clock_read = 2
				_clock_label.text = "11:68"
	elif _clock_read == 2 and Game.has_flag("city_realitycheck"):
		if not Observation.is_observed(_clock_label.global_position, 0.15) and randf() < delta * 0.5:
			_clock_label.text = "%d:%02d" % [randi_range(1, 99), randi_range(0, 99)]


# ------------------------------------------------------------------ the house: downstairs, and the stairs up
# Ground floor 2.9 m below the bedroom (floor at G). Living room and open kitchen under the bedroom and west
# of it (x -6.4..2.6, z -2.2..2.2); the hall (x -6.4..-3.6, z 2.4..4.6) with the front door; the stairs climb
# east from the hall (z 2.4..3.4) to the landing outside the bedroom door (x 0.6..2.6).

const G := -2.9
const STEP_R := 2.9 / 16.0
const STEP_G := 0.26
const HOUSE_WALL := Color(0.62, 0.58, 0.5)
const HALL_WALL := Color(0.55, 0.52, 0.46)
var _tv_light: OmniLight3D
var _tv_screen: MeshInstance3D
var _tv_on := true
var _tv_t := 0.0


func _hw(c: Vector3, size: Vector3, col := HOUSE_WALL) -> void:
	box(c, size, col, true, 0.0, "wallpaper")


func _house() -> void:
	var c := Color(0.75, 0.74, 0.7)
	# floors and ceilings
	box(Vector3(-1.9, G - 0.1, 1.2), Vector3(9.4, 0.2, 7.2), FLOOR, true, 0.0, "wood")
	box(Vector3(-4.7, -0.1, 0.0), Vector3(3.8, 0.2, 4.8), CEILING, true, 0.0, "plaster")     # over the kitchen end
	box(Vector3(0.0, -0.225, 0.0), Vector3(5.6, 0.05, 4.8), CEILING, false, 0.0, "plaster")  # under the bedroom's floorboards
	box(Vector3(-5.1, -0.1, 3.6), Vector3(3.0, 0.2, 2.4), CEILING, true, 0.0, "plaster")     # over the hall
	box(Vector3(1.7, -0.1, 2.95), Vector3(2.2, 0.2, 1.1), FLOOR, true, 0.0, "wood")          # the landing
	box(Vector3(-0.45, 2.7, 2.95), Vector3(6.5, 0.2, 1.3), c, true, 0.0, "plaster")          # the stairwell's ceiling
	# outer walls, downstairs
	_hw(Vector3(-1.9, G + 1.35, -2.3), Vector3(9.4, 2.7, 0.2))
	_hw(Vector3(-6.5, G + 1.35, 1.2), Vector3(0.2, 2.7, 7.2))
	_hw(Vector3(2.7, G + 1.35, 0.0), Vector3(0.2, 2.7, 4.8))
	if morning:      # (the front door opens, in the morning)
		_hw(Vector3(-6.03, G + 1.35, 4.7), Vector3(1.14, 2.7, 0.2), HALL_WALL)
		_hw(Vector3(-4.02, G + 1.35, 4.7), Vector3(1.04, 2.7, 0.2), HALL_WALL)
		_hw(Vector3(-5.0, G + 2.375, 4.7), Vector3(0.92, 0.65, 0.2), HALL_WALL)
	else:
		_hw(Vector3(-5.05, G + 1.35, 4.7), Vector3(3.1, 2.7, 0.2), HALL_WALL)
	_hw(Vector3(-3.5, G + 1.35, 4.05), Vector3(0.2, 2.7, 1.3), HALL_WALL)
	# living room / hall wall, a doorway through it
	_hw(Vector3(-5.95, G + 1.35, 2.3), Vector3(1.1, 2.7, 0.2))
	_hw(Vector3(-0.75, G + 1.35, 2.3), Vector3(7.1, 2.7, 0.2))
	_hw(Vector3(-4.9, G + 2.4, 2.3), Vector3(1.0, 0.6, 0.2))
	# the stairwell: both storeys high
	_hw(Vector3(-0.4, (G + 2.7) * 0.5, 3.5), Vector3(6.4, 2.7 - G, 0.2), HALL_WALL)
	_hw(Vector3(2.7, (G + 2.7) * 0.5, 2.95), Vector3(0.2, 2.7 - G, 1.3), HALL_WALL)
	_hw(Vector3(-3.7, 1.25, 2.9), Vector3(0.2, 2.9, 1.2), HALL_WALL)
	_hw(Vector3(-3.25, 1.25, 2.3), Vector3(0.9, 2.9, 0.2), WALL)
	# the stairs: drawn as steps, walked as a ramp
	var xs := 0.6 - 15.0 * STEP_G
	for i in 15:
		var top := G + (i + 1) * STEP_R
		box(Vector3(xs + (i + 0.5) * STEP_G, (G + top) * 0.5, 2.9), Vector3(STEP_G, top - G, 1.0), Color(0.36, 0.24, 0.15), false, 0.0, "wood")
		box(Vector3(xs + i * STEP_G + 0.02, top + 0.01, 2.9), Vector3(0.06, 0.02, 1.0), Color(0.3, 0.2, 0.12), false, 0.0, "wood")
	var x0 := xs - STEP_G
	var run := 0.6 - x0
	var ang := atan2(-G, run)
	var nrm := Vector3(-sin(ang), cos(ang), 0)
	var ramp := StaticBody3D.new()
	ramp.position = Vector3((x0 + 0.6) * 0.5, G * 0.5, 2.9) - nrm * 0.05
	ramp.rotation.z = ang
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(run / cos(ang), 0.1, 1.0)
	cs.shape = bs
	ramp.add_child(cs)
	add_child(ramp)
	# a handrail up the outer wall
	var ra := Vector3(x0 + 0.3, G + 0.95 + 0.3 * tan(ang), 3.36)
	var rb := Vector3(0.6, 0.95, 3.36)
	part("box", (ra + rb) * 0.5, Vector3((rb - ra).length(), 0.045, 0.045), Color(0.3, 0.2, 0.12), null, Vector3(0, 0, rad_to_deg(ang)), 0.0, "wood")
	# --- the living room: the couch, the TV still on, a coffee table, the floor lamp
	if not furnish("sofa", Vector3(0.0, G, 1.55), 180.0, Vector3(2.02, 0.9, 0.86), Vector3(0, 0.45, 0)):
		box(Vector3(0.0, G + 0.4, 1.55), Vector3(2.2, 0.8, 0.9), Color(0.35, 0.3, 0.45), true, 0.0, "fabric")
	part("box", Vector3(0.55, G + 0.52, 1.45), Vector3(0.5, 0.1, 0.45), Color(0.55, 0.42, 0.35), null, Vector3(0, 20, 6), 0.0, "fabric")   # a thrown-off blanket
	if prop("rug_rect", Vector3(0.0, G, 0.2), 0.0, 1.4) == null:
		box(Vector3(0.0, G + 0.006, 0.2), Vector3(2.4, 0.012, 1.8), Color(0.38, 0.16, 0.14), false, 0.0, "carpet")
	if not furnish("coffee_table", Vector3(0.0, G, 0.15), 0.0, Vector3(1.1, 0.45, 0.6), Vector3(0, 0.22, 0)):
		box(Vector3(0.0, G + 0.22, 0.15), Vector3(1.1, 0.45, 0.6), WOOD, true, 0.0, "wood")
	furnish("mug", Vector3(0.25, G + 0.45, 0.1), 40.0)
	if not furnish("tv_stand", Vector3(0.0, G, -1.95), 0.0, Vector3(1.6, 0.6, 0.5), Vector3(0, 0.3, 0)):
		box(Vector3(0.0, G + 0.3, -1.95), Vector3(1.6, 0.6, 0.45), DARK_WOOD, true, 0.0, "wood")
	if prop("tv_crt", Vector3(0.0, G + 0.6, -1.95), 0.0) == null:
		box(Vector3(0.0, G + 0.9, -1.98), Vector3(0.7, 0.55, 0.5), PLASTIC)
	_tv_screen = part("box", Vector3(0.0, G + 0.92, -1.69), Vector3(0.5, 0.38, 0.01), Color(0.5, 0.6, 0.8), null, Vector3.ZERO, 1.6)
	crt(_tv_screen, 0.9, 1.0, Color(0.6, 0.72, 1.0))
	_tv_light = omni(Vector3(0.0, G + 1.0, -1.2), Color(0.55, 0.65, 1.0), 1.0, 5.5, false)
	if morning:
		_tv_on = false
		_tv_light.visible = false
		_tv_screen.visible = false
	if prop("floor_lamp", Vector3(1.9, G, 1.85), 0.0) == null:
		shape_at("cylinder", Vector3(1.9, G + 0.75, 1.85), Vector3(0.05, 1.5, 0.05), Color(0.2, 0.2, 0.2))
	omni(Vector3(1.9, G + 1.45, 1.85), Color(1.0, 0.72, 0.45), 0.9, 4.5, false)
	if not furnish("armchair", Vector3(-1.95, G, -0.7), 70.0, Vector3(0.85, 0.9, 0.85), Vector3(0, 0.45, 0)):
		box(Vector3(-1.95, G + 0.4, -0.7), Vector3(0.85, 0.8, 0.85), Color(0.3, 0.28, 0.25), true, 0.0, "fabric")
	if not furnish("bookshelf_books", Vector3(2.45, G, -0.4), -90.0, Vector3(1.0, 1.9, 0.35), Vector3(0, 0.95, 0)):
		box(Vector3(2.45, G + 0.95, -0.4), Vector3(0.35, 1.9, 1.0), WOOD, true, 0.0, "wood")
	furnish("side_table", Vector3(1.35, G, 1.85), 0.0)
	for k in 3:              # family photos on the wall: nobody's face is in them
		var fp := Vector3(-0.9 + k * 0.6, G + 1.65, 2.19)
		part("box", fp, Vector3(0.36, 0.44, 0.03), Color(0.3, 0.22, 0.15))
		part("box", fp + Vector3(0, 0, -0.02), Vector3(0.3, 0.38, 0.01), Color(0.6, 0.56, 0.5))
		part("sphere", fp + Vector3(0, 0.04, -0.03), Vector3(0.09, 0.11, 0.01), Color(0.78, 0.66, 0.56))
	for wx in [-1.2, 1.4]:   # windows onto the street, dark
		part("box", Vector3(wx, G + 1.5, -2.19), Vector3(1.1, 1.2, 0.02), Color(0.03, 0.04, 0.08), null, Vector3.ZERO, 0.4)
		box(Vector3(wx, G + 0.88, -2.15), Vector3(1.25, 0.05, 0.12), TRIM, false)
		for side in [-1, 1]:
			box(Vector3(wx + side * 0.6, G + 1.5, -2.18), Vector3(0.05, 1.25, 0.04), TRIM, false)
		box(Vector3(wx, G + 2.12, -2.18), Vector3(1.25, 0.05, 0.04), TRIM, false)
	# --- the kitchen, open to the room at its west end
	for k in 3:
		if not furnish("kitchen_cabinet", Vector3(-6.0 + k * 1.22, G, -1.9), 0.0, Vector3(1.2, 0.9, 0.6), Vector3(0, 0.45, 0)):
			box(Vector3(-6.0 + k * 1.22, G + 0.45, -1.9), Vector3(1.2, 0.9, 0.6), Color(0.85, 0.85, 0.82), true, 0.0, "wood")
	if not furnish("stove", Vector3(-2.35, G, -1.9), 0.0, Vector3(0.6, 0.9, 0.6), Vector3(0, 0.45, 0)):
		box(Vector3(-2.35, G + 0.45, -1.9), Vector3(0.6, 0.9, 0.6), Color(0.2, 0.2, 0.2), true, 0.0, "metal")
	if not furnish("fridge", Vector3(-6.0, G, 0.4), 90.0, Vector3(0.7, 1.8, 0.73), Vector3(0, 0.9, 0)):
		box(Vector3(-6.0, G + 0.95, 0.4), Vector3(0.8, 1.9, 0.7), Color(0.85, 0.85, 0.82), true, 0.0, "metal")
	ambient("hum", Vector3(-6.0, G + 1.0, 0.4), true, -20.0, 5.0)
	if not furnish("kitchen_table", Vector3(-4.6, G, 0.6), 0.0, Vector3(1.2, 0.76, 0.9), Vector3(0, 0.38, 0)):
		box(Vector3(-4.6, G + 0.38, 0.6), Vector3(1.2, 0.76, 0.9), WOOD, true, 0.0, "wood")
	for k in 2:
		furnish("chair_wood", Vector3(-4.6 + (k * 2 - 1) * 0.35, G, 0.6 + (k * 2 - 1) * 0.6), 180.0 * k, Vector3(0.45, 0.9, 0.45), Vector3(0, 0.45, 0))
	omni(Vector3(-4.8, G + 1.6, -1.95), Color(1.0, 0.85, 0.6), 0.5, 3.5, false)       # the cooker hood light, left on
	part("box", Vector3(-2.35, G + 0.95, -2.18), Vector3(0.12, 0.04, 0.01), Color(0.2, 1.0, 0.4), null, Vector3.ZERO, 2.0)   # the oven clock
	# --- the hall: the front door, coats, shoes, a night light by the stairs
	front_door = door(Vector3(-5.0, G, 4.7) if morning else Vector3(-5.0, G, 4.6), 0, Color(0.35, 0.22, 0.15))
	furnish("coat_rack", Vector3(-6.1, G, 4.2), 90.0)
	furnish("shoe_rack", Vector3(-4.0, G, 4.35), 180.0)
	omni(Vector3(-4.2, G + 0.35, 2.6), Color(1.0, 0.75, 0.45), 0.45, 3.0, false)
	part("box", Vector3(-4.2, G + 0.3, 2.42), Vector3(0.06, 0.08, 0.03), Color(1.0, 0.8, 0.5), null, Vector3.ZERO, 3.0)
	# upstairs: the landing light, left on for you
	omni(Vector3(1.8, 2.3, 2.95), Color(1.0, 0.8, 0.55), 0.7, 5.0, false)
	omni(Vector3(-1.6, 1.2, 2.95), Color(1.0, 0.8, 0.55), 0.35, 4.5, false)
	part("sphere", Vector3(1.8, 2.55, 2.95), Vector3(0.18, 0.12, 0.18), Color(1.0, 0.92, 0.8), null, Vector3.ZERO, 2.0)
	# things to look at
	interactable(Vector3(0.0, G + 0.92, -1.75), Vector3(0.7, 0.55, 0.2),
		func(): return "Turn off the TV" if _tv_on else "TV",
		func():
			if _tv_on:
				_tv_on = false
				_tv_light.visible = false
				_tv_screen.visible = false
				Sfx.play("switch", -6.0)
				Game.hud.show_thought("Off. ...It's so quiet.", 2.5)
			else:
				Game.hud.show_thought("Leave it.", 1.5))
	interactable(Vector3(0.0, G + 0.5, 1.55), Vector3(2.0, 0.6, 0.8),
		func(): return "Couch",
		func(): Game.hud.show_thought("No. Bed. A proper bed, for once.", 2.5))
	interactable(Vector3(-5.0, G + 1.0, 4.55), Vector3(0.92, 2.0, 0.2),
		func(): return "Front door",
		func(): Game.hud.show_thought("Locked. Chain on. It's the middle of the night.", 3.0))
	interactable(Vector3(-5.6, G + 1.0, 0.4), Vector3(0.75, 1.8, 0.75),
		func(): return "Fridge",
		func(): Game.hud.show_thought("Milk, ketchup, half a lemon. Nothing I want.", 3.0))
	interactable(Vector3(-0.3, G + 1.65, 2.16), Vector3(1.8, 0.5, 0.1),
		func(): return "Photos",
		func(): Game.hud.show_thought("Family photos. ...Why can't I picture my own face?", 3.5))
	trigger(Vector3(-2.0, G + 1.0, 2.9), Vector3(1.5, 2.0, 1.0), func():
		if not Game.has_flag("tutorial_done"):
			Game.hud.show_thought("Up to my room.", 2.0))


func _house_process(delta: float) -> void:
	if not _tv_on or _tv_light == null:
		return
	_tv_t += delta
	_tv_light.light_energy = 0.75 + 0.25 * sin(_tv_t * 7.0) * sin(_tv_t * 2.3 + 1.0) + randf_range(-0.12, 0.12)


# ------------------------------------------------------------------ the morning after (FORGET)

func _morning_light() -> void:
	var env := make_env(Color(0.95, 0.9, 0.82), 0.55)
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://scripts/world/sky.gdshader")
	for kv in [["zenith", Color(0.3, 0.53, 0.9)], ["horizon", Color(0.82, 0.88, 0.95)], ["ground", Color(0.45, 0.47, 0.42)],
			["sun_color", Color(1.0, 0.95, 0.85)], ["cloud_light", Color(1.0, 0.99, 0.96)], ["cloud_shadow", Color(0.68, 0.72, 0.8)]]:
		sky_mat.set_shader_parameter(kv[0], kv[1])
	sky_mat.set_shader_parameter("cloud_cover", 0.32)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_exposure = EXPOSURE * 0.66
	env.glow_intensity = 0.55
	environment(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	sun.look_at_from_position(Vector3(9, 10, 15), Vector3.ZERO, Vector3.UP)
	# daylight through the windows, inside
	spot(Vector3(0.6, 3.0, -4.4), Vector3(0.8, 0, 0.4), Color(0.9, 0.95, 1.0), 2.5, 8.0, 26.0)
	omni(Vector3(0.0, 2.2, 0.0), Color(1.0, 0.95, 0.88), 0.7, 6.5, false)
	omni(Vector3(-2.0, 1.4, 0.15), Color(0.95, 0.97, 1.0), 0.25, 3.0, false)      # (on the desk, from the west window)


func _morning_things() -> void:
	# the clock by the bed: not 3:12
	var cl := label(Vector3(2.25, 0.62, 0.3), 90, "8:47", 0.07, Color(1.0, 0.25, 0.2))
	if not furnish("alarm_clock", Vector3(2.25, 0.56, 0.3), -90.0):
		box(Vector3(2.25, 0.62, 0.3), Vector3(0.12, 0.1, 0.22), PLASTIC, false)
	cl.position.x -= 0.065
	# the notebook, open on the desk, its pages to the window
	var pages := StandardMaterial3D.new()
	pages.albedo_texture = load("res://models/decals/notebook_open.png")
	pages.albedo_color = Color(0.82, 0.81, 0.78)
	pages.roughness = 0.95
	var q := QuadMesh.new()
	q.size = Vector2(0.44, 0.301)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = pages
	mi.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-90)) * Basis(Vector3.RIGHT, deg_to_rad(-90)), Vector3(-2.13, 0.778, -0.2))
	add_child(mi)
	box(Vector3(-2.13, 0.765, -0.2), Vector3(0.315, 0.012, 0.455), Color(0.42, 0.06, 0.06), false)          # its cover under the pages
	box(Vector3(-2.13, 0.769, -0.2), Vector3(0.302, 0.006, 0.44), Color(0.9, 0.88, 0.82), false)          # the page block's edges
	part("cylinder", Vector3(-2.02, 0.775, -0.05), Vector3(0.008, 0.14, 0.008), Color(0.1, 0.12, 0.3), null, Vector3(90, 30, 0), 0.0)   # a pen


func open_front_door() -> void:
	open_door(front_door, -95.0, 1.8)


## Outside: our house from the street - its walls and roof - the front path, the pavement and road, the houses
## opposite and either side, trees, lamp posts, a couple of parked cars, birds.
func _outside() -> void:
	box(Vector3(0, G - 0.12, 8.0), Vector3(260, 0.2, 260), Color(0.3, 0.45, 0.2), true, 0.0, "grass")
	box(Vector3(-5.0, G + 0.012, 7.8), Vector3(1.3, 0.04, 6.0), Color(0.62, 0.6, 0.56), false, 0.0, "pavers")
	box(Vector3(0, G + 0.05, 12.0), Vector3(260, 0.12, 2.6), Color(0.64, 0.63, 0.6), true, 0.0, "concrete")
	box(Vector3(0, G - 0.005, 17.8), Vector3(260, 0.05, 9.4), Color(0.2, 0.2, 0.21), true, 0.0, "asphalt")
	for x in range(-120, 121, 7):
		box(Vector3(x, G + 0.024, 17.8), Vector3(3.2, 0.01, 0.14), Color(0.9, 0.9, 0.84), false)
	box(Vector3(0, G + 0.05, 23.7), Vector3(260, 0.12, 2.6), Color(0.64, 0.63, 0.6), true, 0.0, "concrete")
	for z in [13.3, 22.4]:
		box(Vector3(0, G + 0.07, z), Vector3(260, 0.16, 0.18), Color(0.7, 0.7, 0.68), false, 0.0, "concrete")
	_shell()
	# a low hedge along the front, a gap for the path; the garden either side
	for seg in [[-14.0, -5.75], [-4.25, 9.0]]:
		box(Vector3((seg[0] + seg[1]) * 0.5, G + 0.45, 10.4), Vector3(seg[1] - seg[0], 0.9, 0.7), Color(0.16, 0.3, 0.12), true, 0.0, "grass")
	prop("mailbox", Vector3(-6.0, G, 10.0), 180.0)
	prop("tree_oak", Vector3(1.6, G, 7.4), 40.0, 0.75)
	prop("bush", Vector3(-1.5, G, 5.4), 0.0)
	prop("flower_round", Vector3(-6.3, G, 6.0), 0.0)
	# the neighbours: either side of us, and across the road
	prop("house_a", Vector3(-20.0, G, 1.0), -90.0)
	prop("house_b", Vector3(16.0, G, 1.0), -90.0)
	for k in 6:
		prop("house_b" if k % 2 else "house_a", Vector3(-42.0 + k * 16.5, G, 32.0), 90.0)
		prop(["tree_lime", "tree_maple", "tree_elm"][k % 3], Vector3(-34.0 + k * 16.5, G, 25.6), k * 50.0, 0.8)
	for x in [-30.0, -6.0, 18.0, 42.0]:
		prop("lamp_post", Vector3(x, G, 11.4), 180.0)
	prop("car_1", Vector3(9.0, G, 15.6), 90.0)
	prop("car_3", Vector3(-24.0, G, 20.2), -90.0)
	birds = ambient("birds", Vector3(-5.0, G + 3.0, 12.0), false, -22.0)


## Our house from outside: render on every outside wall, glass in the windows, flat roofs on the single storey,
## a pitched roof over the bedroom and the stairs.
func _shell() -> void:
	var render := Color(0.84, 0.78, 0.68)
	var t := 0.06
	# ground floor
	wall_run(Vector3(-6.66, G, -2.43), Vector3(2.86, G, -2.43), 2.9, [], render, "plaster", t)
	wall_run(Vector3(-6.63, G, -2.46), Vector3(-6.63, G, 4.86), 2.9, [], render, "plaster", t)
	wall_run(Vector3(-6.66, G, 4.83), Vector3(-3.37, G, 4.83), 2.9, [[-5.46, -4.54, 2.05]], render, "plaster", t)
	wall_run(Vector3(-3.37, G, 3.57), Vector3(-3.37, G, 4.86), 2.9, [], render, "plaster", t)
	# two storeys: the east side, the stairwell's front
	wall_run(Vector3(2.83, G, -2.46), Vector3(2.83, G, 3.66), 5.7, [], render, "plaster", t)
	wall_run(Vector3(-3.83, G, 3.63), Vector3(2.86, G, 3.63), 5.7, [], render, "plaster", t)
	# the upper floor's other sides: the bedroom's north and west (with their windows), the stairwell's west
	wall_run(Vector3(-2.86, 0, -2.43), Vector3(2.86, 0, -2.43), 2.8, [[-0.1, 1.3, 2.0, 0.9]], render, "plaster", t)
	wall_run(Vector3(-2.83, 0, -2.46), Vector3(-2.83, 0, 2.2), 2.8, [[-0.5, 0.8, 2.0, 0.95]], render, "plaster", t)
	wall_run(Vector3(-3.86, 0, 2.17), Vector3(-2.8, 0, 2.17), 2.8, [], render, "plaster", t)
	wall_run(Vector3(-3.83, 0, 2.14), Vector3(-3.83, 0, 3.66), 2.8, [], render, "plaster", t)
	# a plinth round the bottom
	box(Vector3(-1.9, G + 0.15, -2.47), Vector3(9.6, 0.3, 0.03), Color(0.45, 0.42, 0.4), false, 0.0, "concrete")
	box(Vector3(-5.05, G + 0.15, 4.87), Vector3(3.3, 0.3, 0.03), Color(0.45, 0.42, 0.4), false, 0.0, "concrete")
	# flat roofs: the kitchen end and the hall
	box(Vector3(-4.75, 0.07, 0.0), Vector3(3.9, 0.14, 4.95), Color(0.3, 0.3, 0.3), true, 0.0, "concrete")
	box(Vector3(-5.05, 0.07, 3.6), Vector3(3.3, 0.14, 2.6), Color(0.3, 0.3, 0.3), true, 0.0, "concrete")
	for e in [[Vector3(-4.75, 0.2, -2.45), Vector3(3.95, 0.26, 0.1)], [Vector3(-6.64, 0.2, 1.2), Vector3(0.1, 0.26, 7.3)],
			[Vector3(-5.05, 0.2, 4.86), Vector3(3.35, 0.26, 0.1)]]:
		box(e[0], e[1], Color(0.55, 0.53, 0.5), false, 0.0, "concrete")
	# the pitched roof: eaves at 2.8, the ridge along x
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := -4.15
	var x1 := 3.15
	var z0 := -2.75
	var z1 := 3.95
	var zr := (z0 + z1) * 0.5
	var y0 := 2.78
	var y1 := 4.5
	var quads := [[Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, zr), Vector3(x0, y1, zr)],
		[Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3(x0, y1, zr), Vector3(x1, y1, zr)]]
	for qd in quads:
		var n: Vector3 = (qd[1] - qd[0]).cross(qd[3] - qd[0]).normalized()
		if n.y < 0:
			n = -n
		for idx in [0, 2, 1, 0, 3, 2]:
			st.set_normal(n)
			st.set_uv(Vector2((qd[idx] as Vector3).x, (qd[idx] as Vector3).distance_to(Vector3((qd[idx] as Vector3).x, y1, zr))) * 2.0)
			st.add_vertex(qd[idx])
	for gx in [x0 + 0.3, x1 - 0.3]:
		var tri := [Vector3(gx, y0, z0 + 0.3), Vector3(gx, y0, z1 - 0.3), Vector3(gx, y1 - 0.1, zr)]
		var gn := Vector3(signf(gx), 0, 0)
		var order := [0, 2, 1] if gx > 0 else [0, 1, 2]
		for idx in order:
			st.set_normal(gn)
			st.set_uv(Vector2((tri[idx] as Vector3).z, (tri[idx] as Vector3).y))
			st.add_vertex(tri[idx])
	var roof := MeshInstance3D.new()
	roof.mesh = st.commit()
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.36, 0.2, 0.16)
	rm.roughness = 0.85
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof.material_override = rm
	add_child(roof)
	# glass in the windows that have none from outside: the living room, the landing, the east bedroom wall
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.25, 0.32, 0.4)
	pane.roughness = 0.05
	pane.metallic = 0.7
	for w in [[Vector3(-1.2, G + 1.5, -2.47), Vector3(1.1, 1.2, 0.02)], [Vector3(1.4, G + 1.5, -2.47), Vector3(1.1, 1.2, 0.02)],
			[Vector3(-1.0, 1.4, 3.67), Vector3(1.0, 1.2, 0.02)], [Vector3(2.87, 1.4, -0.6), Vector3(0.02, 1.2, 1.1)],
			[Vector3(2.87, G + 1.5, 0.6), Vector3(0.02, 1.2, 1.4)], [Vector3(-6.67, G + 1.5, -0.6), Vector3(0.02, 1.1, 1.2)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = w[1]
		mi.mesh = bm
		mi.material_override = pane
		mi.position = w[0]
		add_child(mi)
		var sz: Vector3 = w[1]
		box(w[0], Vector3(maxf(sz.x, 0.06) + 0.1, sz.y + 0.1, maxf(sz.z, 0.06) + 0.1) * Vector3(1 if sz.x > 0.1 else 0.6, 1, 1 if sz.z > 0.1 else 0.6), Color(0.92, 0.9, 0.86), false)
		mi.position += (Vector3(0, 0, -0.03) if sz.z < 0.1 and w[0].z < 0 else (Vector3(0, 0, 0.03) if sz.z < 0.1 else (Vector3(0.03, 0, 0) if w[0].x > 0 else Vector3(-0.03, 0, 0))))


# ---- the easter egg: a 40-frame clip, 8 x 5 frames to a sheet, 20 frames a second

const EGG_FRAMES := 40
const EGG_COLS := 8
const EGG_ROWS := 5
var _egg_mat: StandardMaterial3D
var _egg_t := 0.0


func _egg_screen() -> void:
	var tex: Texture2D = load("res://assets/textures/no_signal_egg.jpg")
	if tex == null:
		return
	_egg_mat = StandardMaterial3D.new()
	_egg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_egg_mat.albedo_texture = tex
	_egg_mat.uv1_scale = Vector3(1.0 / EGG_COLS, 1.0 / EGG_ROWS, 1.0)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.33, 0.33)
	q.mesh = qm
	q.material_override = _egg_mat
	q.position = Vector3(-2.391, 1.13, -0.8)
	q.rotation_degrees.y = 90.0           # facing into the room
	add_child(q)
	set_process(true)


func _egg_frame(delta: float) -> void:
	if _egg_mat == null:
		return
	_egg_t += delta
	var f := int(_egg_t * 20.0) % EGG_FRAMES
	_egg_mat.uv1_offset = Vector3(float(f % EGG_COLS) / EGG_COLS, float(f / EGG_COLS) / EGG_ROWS, 0.0)
