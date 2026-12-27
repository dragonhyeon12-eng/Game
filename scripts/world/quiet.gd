class_name QuietZone
extends Zone
## THE QUIET - thanatophobia. A hospital at night, one long floor of it, and a garden. Nothing here is loud.
## The clocks disagree. The records are for people who never existed. Someone has been visiting Ward 6 every
## night at 3:12, in your handwriting. The water from THE DEEP has got into the corridor.
##
##  1 Waiting       take a number (13; they're serving 12, and always will be). The visitors' book.
##  2 Records       files for Mina, Mr. Halvorsen, Theo, a man who fell. The file for Ward 6: the key is at the
##                  nurses' station.
##  3 The corridor  flooded, ankle-deep, pool-tiled under the water. Visitors under sheets in the doorways - and
##                  once you have the key, they come closer while you look away.
##  4 Ward 6        your room. Your desk, your computer, the towel over the mirror. A hospital bed, empty, warm.
##                  The chart at its foot.
##  5 The garden    a memorial garden under the stars. Plaques. Theo's kite in the tree. Mr. Halvorsen on a bench,
##                  feeding the pigeons. The gate at the far end goes somewhere none of them have been.

const CORR_X := 2.5            # (5 m wide: a long, bright, empty hospital corridor)
const CORR_Z0 := -12.0
const CORR_Z1 := -50.0
const WARD6 := Vector3(0, 0, -54.0)
const GARDEN := Vector3(18.0, 0, -46.0)
const GATE := Vector3(30.0, 0, -46.0)
const FLOOD := Vector2(-29.0, -43.0)       # z range
const WALL := Color(0.78, 0.82, 0.8)
const FLOOR := Color(0.62, 0.66, 0.64)
const H := 3.0

var observer: Observer
var _clocks: Array = []                  # [hour hand, minute hand]
var _figures: Array[Node3D] = []
var _figures_awake := false
var _ward_door: Node3D
var _ward_block: StaticBody3D
var _garden_door: Node3D
var _garden_block: StaticBody3D
var _gate: Node3D
var _gate_block: StaticBody3D
var _key: Node3D
var _monitor_t := 0.0
var _monitor_flat := false
var _halvorsen: NPC
var _lights: Array = []
var _t := 0.0
var _hint := 0
var _fig_hint := 0
var no_figures := false


func age() -> float: return 0.85
func zone_id() -> String: return "quiet"
func is_nightmare() -> bool: return true
func fear_floor() -> float: return 8.0
func fear_decay() -> float: return 1.8
func floor_surface() -> String: return "concrete"
func walk_speed() -> float: return 2.4
func sprint_speed() -> float: return 4.0


func player_start() -> Transform3D:
	# outside, under the ambulance canopy, at night, facing the doors
	return Transform3D(Basis(), Vector3(0, 0.05, 92.0))


# ------------------------------------------------------------------ build

func build() -> void:
	_waiting_room()
	_way_in()
	_corridor()
	_records()
	_nurses()
	_stores()
	_ward6()
	_garden()
	observer = Observer.new()
	add_child(observer)
	observer.hide_now()
	observer.seen.connect(func():
		Game.set_flag("observer_quiet")
		Game.player.dread.add_dread(observer.spot_dread))
	var env := make_env(Color(0.6, 0.68, 0.7), 0.08)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.012, 0.025)
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.07, 0.08)
	env.fog_density = 0.02
	environment(env)
	ambient("hum", Vector3(0, 2.5, -8), true, -16.0, 14.0)
	ambient("room_tone", Vector3.ZERO, false, -14.0)
	ambient("water_lap", Vector3(0, 0.3, -36), true, -10.0, 14.0)
	ambient("drip", Vector3(0, 2.5, -36), true, -14.0, 10.0)


func _room(x0: float, x1: float, z0: float, z1: float, col := WALL) -> void:
	box(Vector3((x0 + x1) * 0.5, -0.1, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.2, z0 - z1), FLOOR, true, 0.0, "tiles_floor")
	box(Vector3((x0 + x1) * 0.5, H + 0.1, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.2, z0 - z1), Color(0.85, 0.86, 0.84), true, 0.0, "tiles_ceiling")


## A wall along z (at x) from za to zb, with doorways [[z, width], ...].
func _wall_x(x: float, za: float, zb: float, gaps: Array, col := WALL) -> void:
	var lo := minf(za, zb)
	var hi := maxf(za, zb)
	var cuts := [lo]
	for g in gaps:
		cuts.append(g[0] - g[1] * 0.5)
		cuts.append(g[0] + g[1] * 0.5)
	cuts.append(hi)
	cuts.sort()
	for i in range(0, cuts.size(), 2):
		if cuts[i + 1] - cuts[i] > 0.02:
			box(Vector3(x, H * 0.5, (cuts[i] + cuts[i + 1]) * 0.5), Vector3(0.2, H, cuts[i + 1] - cuts[i]), col, true, 0.0, "plaster")
	for g in gaps:
		box(Vector3(x, H - 0.4, g[0]), Vector3(0.2, 0.8, g[1]), col, true, 0.0, "plaster")


func _wall_z(z: float, xa: float, xb: float, gaps: Array, col := WALL) -> void:
	var lo := minf(xa, xb)
	var hi := maxf(xa, xb)
	var cuts := [lo]
	for g in gaps:
		cuts.append(g[0] - g[1] * 0.5)
		cuts.append(g[0] + g[1] * 0.5)
	cuts.append(hi)
	cuts.sort()
	for i in range(0, cuts.size(), 2):
		if cuts[i + 1] - cuts[i] > 0.02:
			box(Vector3((cuts[i] + cuts[i + 1]) * 0.5, H * 0.5, z), Vector3(cuts[i + 1] - cuts[i], H, 0.2), col, true, 0.0, "plaster")
	for g in gaps:
		box(Vector3(g[0], H - 0.4, z), Vector3(g[1], 0.8, 0.2), col, true, 0.0, "plaster")


func _panel(pos: Vector3, energy := 0.9, flicker := false) -> void:
	if prop("ceiling_troffer", pos + Vector3(0, H, 0), 0.0) == null:
		part("box", pos + Vector3(0, H - 0.03, 0), Vector3(1.2, 0.04, 0.5), Color(0.95, 1.0, 0.98), null, Vector3.ZERO, 2.2).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := omni(pos + Vector3(0, H - 0.4, 0), Color(0.88, 0.97, 1.0), energy, 8.0, false)
	_lights.append([l, energy, flicker])


## A wall clock. normal: which way it faces. Shows h:m.
func _clock(pos: Vector3, yaw: float, h: int, m: int) -> void:
	var g := group(pos, yaw)
	var front := 0.035
	if prop("clock_face", Vector3(0, 0, -0.025), 0.0, 1.0, g) != null:
		front = 0.04
	else:
		part("cylinder", Vector3.ZERO, Vector3(0.42, 0.05, 0.42), Color(0.95, 0.95, 0.92), g, Vector3(90, 0, 0))
		part("cylinder", Vector3(0, 0, -0.01), Vector3(0.46, 0.04, 0.46), Color(0.15, 0.15, 0.15), g, Vector3(90, 0, 0))
		for k in 12:
			var a := deg_to_rad(k * 30.0)
			part("box", Vector3(sin(a) * 0.17, cos(a) * 0.17, 0.03), Vector3(0.012, 0.04, 0.01), Color(0.1, 0.1, 0.1), g, Vector3(0, 0, -k * 30.0))
	var hp := Node3D.new()
	hp.position = Vector3(0, 0, front)
	g.add_child(hp)
	part("box", Vector3(0, 0.06, 0), Vector3(0.02, 0.12, 0.01), Color(0.05, 0.05, 0.05), hp)
	var mp := Node3D.new()
	mp.position = Vector3(0, 0, front + 0.005)
	g.add_child(mp)
	part("box", Vector3(0, 0.08, 0), Vector3(0.012, 0.17, 0.01), Color(0.05, 0.05, 0.05), mp)
	_clocks.append([hp, mp])
	_set_clock(_clocks.size() - 1, h, m)


func _set_clock(i: int, h: int, m: int) -> void:
	var c: Array = _clocks[i]
	(c[0] as Node3D).rotation_degrees.z = -((h % 12) * 30.0 + m * 0.5)
	(c[1] as Node3D).rotation_degrees.z = -(m * 6.0)


# ------------------------------------------------------------------ the waiting room

func _waiting_room() -> void:
	# x -8..8, z 0..-12; the corridor leaves from the middle of the north wall
	_room(-8, 8, 0.5, CORR_Z0)
	_wall_x(-8, 0.5, CORR_Z0, [])
	_wall_x(8, 0.5, CORR_Z0, [])
	_wall_z(0.5, -8, 8, [[0.0, 2.4]])
	_wall_z(CORR_Z0, -8, 8, [[0.0, CORR_X * 2.0]])
	# the doors in from the hospital street, standing open
	for sd in [-1.0, 1.0]:
		var dg := group(Vector3(sd * 1.2, 0, 0.5), sd * -100.0)
		if prop("ward_door", Vector3(-sd * 0.6, 0, 0), 0.0, 1.0, dg) == null:
			part("box", Vector3(-sd * 0.6, 1.1, 0), Vector3(1.15, 2.2, 0.05), Color(0.85, 0.88, 0.9), dg, Vector3.ZERO, 0.0, "metal")
			part("cylinder", Vector3(-sd * 0.6, 1.5, 0.03), Vector3(0.3, 0.02, 0.3), Color(0.05, 0.06, 0.08), dg, Vector3(90, 0, 0), 0.0, 0.1)
	label(Vector3(0, 2.75, 0.62), 180.0, "OUTPATIENTS  -  WARDS 1 - 6", 0.07, Color(0.2, 0.25, 0.3), false)
	# rows of chairs, all facing a number display
	for r in 3:
		for gx in [-4.0, 0.0]:
			var row := Vector3(gx, 0, -3.5 - r * 1.6)
			if furnish("waiting_chairs", row, 180.0, Vector3(1.75, 0.5, 0.5), Vector3(0, 0.25, 0), 1.0):
				continue
			for c in 3:
				var at := row + Vector3(c - 1.0, 0, 0)
				box(at + Vector3(0, 0.42, 0), Vector3(0.5, 0.06, 0.5), Color(0.25, 0.45, 0.55), true, 0.0, "plaster")
				box(at + Vector3(0, 0.7, 0.24), Vector3(0.5, 0.5, 0.05), Color(0.25, 0.45, 0.55), false, 0.0, "plaster")
	var disp := Vector3(5.5, 2.3, CORR_Z0 + 0.12)
	if prop("number_display", disp, 0.0) == null:
		part("box", disp, Vector3(1.4, 0.5, 0.06), Color(0.05, 0.05, 0.05))
	label(disp + Vector3(0, 0.02, 0.04), 0, "NOW SERVING   12", 0.07, Color(1.0, 0.3, 0.2), true)
	# the ticket machine
	var tm := Vector3(-6.5, 0, -1.5)
	if not furnish("ticket_machine", tm, 180.0, Vector3(0.45, 1.2, 0.35), Vector3(0, 0.6, 0)):
		box(tm + Vector3(0, 0.6, 0), Vector3(0.45, 1.2, 0.35), Color(0.8, 0.2, 0.18), true, 0.0, "metal")
	label(tm + Vector3(0.0, 1.05, -0.18), 180, "TAKE A\nNUMBER", 0.05, Color(1, 1, 1), false)
	interactable(tm + Vector3(0, 0.9, -0.3), Vector3(0.6, 0.6, 0.6), func(): return "Take a number" if not Game.has_flag("q_number") else "",
		func():
			Game.set_flag("q_number")
			Sfx.play("page", -4.0, 1.5)
			Game.hud.show_thought("Number 13. They're serving 12. ...There's nobody else waiting.", 3.5),
		func(): return not Game.has_flag("q_number"))
	# reception, and the visitors' book
	var rd := Vector3(-4.0, 0, -10.0)
	if not furnish("reception_desk", rd, 0.0, Vector3(3.0, 1.1, 0.7), Vector3(0, 0.55, 0)):
		box(rd + Vector3(0, 0.55, 0), Vector3(3.0, 1.1, 0.7), Color(0.6, 0.62, 0.6), true, 0.0, "plaster")
	label(rd + Vector3(0, 1.45, 0.36), 0, "RECEPTION", 0.08, Color(0.2, 0.25, 0.3), false)
	if prop("book_open", rd + Vector3(0.5, 1.14, -0.25), 0.0) == null:
		part("box", rd + Vector3(0.5, 1.13, 0.1), Vector3(0.4, 0.04, 0.3), Color(0.25, 0.2, 0.35))
	interactable(rd + Vector3(0.5, 1.2, 0.4), Vector3(0.6, 0.4, 0.5), func(): return "Read the visitors' book",
		func():
			Game.set_flag("q_book")
			Game.hud.show_thought("Every line's in my handwriting. Every night, 3:12 AM. 'Visiting: WARD 6.' ...Every night.", 4.5),
		func(): return Game.has_flag("q_number"))
	# clocks: every one says something different
	_clock(Vector3(-7.88, 2.2, -5.0), 90, 3, 12)
	_clock(Vector3(7.88, 2.2, -4.0), -90, 9, 40)
	_clock(Vector3(-2.5, 2.4, 0.38), 180, 6, 5)
	_clock(Vector3(2.5, 2.4, CORR_Z0 + 0.12), 0, 11, 55)
	# a pot plant, and in the corner, the ice cream cart, very old
	if not furnish("potted_plant", Vector3(7.2, 0, -11.2), 0.0, Vector3(0.5, 0.6, 0.5), Vector3(0, 0.3, 0), 1.5):
		shape_at("cylinder", Vector3(7.2, 0.3, -11.2), Vector3(0.5, 0.6, 0.5), Color(0.5, 0.3, 0.2), true)
		shape_at("sphere", Vector3(7.2, 0.9, -11.2), Vector3(0.9, 0.9, 0.9), Color(0.2, 0.35, 0.15), false)
	if furnish("ice_cream_cart", Vector3(6.75, 0, -0.5), 180.0, Vector3(1.75, 1.0, 0.75), Vector3(0, 0.5, 0), 0.62):
		prop("get_well_card", Vector3(6.6, 0.82, -0.62), 160.0)
	else:
		box(Vector3(6.8, 0.6, -0.5), Vector3(1.4, 0.9, 0.7), Color(0.9, 0.88, 0.82), true, 0.0, "plaster")
		box(Vector3(6.8, 1.1, -0.5), Vector3(1.44, 0.1, 0.74), Color(0.9, 0.5, 0.6), false)
	# the rest of a waiting room nobody waits in
	furnish("vending_machine", Vector3(7.5, 0, -7.0), -90.0, Vector3(0.8, 1.84, 0.9), Vector3(0, 0.92, 0))
	furnish("water_cooler", Vector3(7.65, 0, -8.6), -90.0, Vector3(0.34, 1.0, 0.34), Vector3(0, 0.5, 0))
	prop("notice_board", Vector3(-7.9, 1.6, -8.0), 90.0)
	prop("sanitizer", Vector3(-1.2, 1.3, CORR_Z0 + 0.1), 0.0)
	prop("fire_extinguisher", Vector3(1.0, 0.0, CORR_Z0 + 0.22), 0.0)
	prop("potted_plant", Vector3(-7.4, 0, -11.3), 30.0, 1.3)
	interactable(Vector3(6.8, 1.0, -0.9), Vector3(1.4, 1.0, 0.5), func(): return "Ice cream cart",
		func(): Game.hud.show_thought("Mina's cart. In a hospital. Someone's put a get-well card on it. It isn't signed.", 4.0))
	for x in [-4.0, 4.0]:
		_panel(Vector3(x, 0, -4.0))
		_panel(Vector3(x, 0, -9.0), 0.7, true)


# ------------------------------------------------------------------ the corridor

func _corridor() -> void:
	_room(-CORR_X, CORR_X, CORR_Z0, CORR_Z1)
	# west wall: records at -18, wards 1, 3, 5 ; east wall: nurses at -25, wards 2, 4, garden doors at -46
	_wall_x(-CORR_X, CORR_Z0, CORR_Z1, [[-18.0, 1.2], [-31.0, 1.0], [-37.0, 1.0], [-43.0, 1.0]])
	_wall_x(CORR_X, CORR_Z0, CORR_Z1, [[-25.0, 2.4], [-34.0, 1.0], [-40.0, 1.0], [-46.0, 1.6]])
	_wall_z(CORR_Z1, -CORR_X, CORR_X, [[0.0, 1.2]])
	# ward doors (shut, with a little window each) - wards 1 to 5
	var wards := [[-CORR_X, -31.0, "1"], [CORR_X, -34.0, "2"], [-CORR_X, -37.0, "3"], [CORR_X, -40.0, "4"], [-CORR_X, -43.0, "5"]]
	for w in wards:
		var s := signf(w[0])
		var dpos := Vector3(w[0] + s * 0.02, 0, w[1])
		var d := door(dpos, -90.0 * s, Color(0.75, 0.78, 0.8), 0.95, 2.05, "metal")
		label(Vector3(w[0] - s * 0.12, 2.35, w[1]), -90.0 * s, "WARD " + w[2], 0.07, Color(0.2, 0.3, 0.45), false)
		blocker(dpos + Vector3(0, 1.0, 0), Vector3(0.3, 2.0, 1.0))
	for z in [-15.0, -21.0, -27.0, -33.0, -39.0, -45.0]:
		_panel(Vector3(0, 0, z), 0.8, z == -33.0 or z == -45.0)
	_clock(Vector3(-CORR_X + 0.12, 2.3, -24.0), 90, 4, 20)
	_clock(Vector3(CORR_X - 0.12, 2.3, -29.0), -90, 12, 0)
	label(Vector3(0, 2.6, CORR_Z0 - 0.15), 180, "WARDS 1 - 6", 0.08, Color(0.2, 0.3, 0.45), false)
	# bumper rails along both walls (between the doors), and what's been left in the corridor
	for z in [-14.0, -22.0, -28.0, -48.0]:
		prop("hand_rail_hosp", Vector3(-CORR_X + 0.01, 0.9, z), 90.0)
		prop("hand_rail_hosp", Vector3(CORR_X - 0.01, 0.9, z - 1.0), -90.0)
	prop("wheelchair", Vector3(-1.9, 0, -26.5), 120.0)
	prop("stretcher", Vector3(1.9, 0, -16.5), 2.0, 0.85)
	blocker(Vector3(1.9, 0.5, -16.5), Vector3(0.5, 1.0, 1.7))
	prop("wet_floor_sign", Vector3(0.8, 0, -28.4), 30.0)
	prop("oxygen_tank", Vector3(-2.2, 0, -46.5), 0.0)
	prop("xray_lightbox", Vector3(-CORR_X + 0.01, 1.6, -40.0), 90.0)
	prop("privacy_screen", Vector3(1.9, 0, -36.8), -80.0, 0.8)
	blocker(Vector3(1.9, 0.8, -36.8), Vector3(0.3, 1.6, 1.4))
	# the flood: pool water over the floor, the tiles under it the pool's tiles
	var fz := (FLOOD.x + FLOOD.y) * 0.5
	var fl := FLOOD.x - FLOOD.y
	box(Vector3(0, 0.0, fz), Vector3(CORR_X * 2.0, 0.02, fl), Color(0.78, 0.76, 0.7), false, 0.0, "tiles_pool")
	var wm := water_material()
	wm.set_shader_parameter("absorb", 0.25)
	wm.set_shader_parameter("clarity", 0.0)
	wm.set_shader_parameter("shallow", Color(0.66, 0.72, 0.68))     # (ankle-deep, and not as clean as the pool's)
	wm.set_shader_parameter("deep", Color(0.16, 0.25, 0.25))
	wm.set_shader_parameter("wave_height", 0.005)
	wm.set_shader_parameter("foam_amount", 0.15)
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(CORR_X * 2.0, fl + 1.0)
	plane.subdivide_width = 8
	plane.subdivide_depth = 28
	water.mesh = plane
	water.position = Vector3(0, 0.145, fz)
	water.material_override = wm
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	reflects(water)
	omni(Vector3(0, 0.4, fz), Color(0.35, 0.7, 0.9), 0.6, 6.0, false)
	trigger(Vector3(0, 1.2, FLOOD.x + 1.0), Vector3(3, 2.4, 2), func():
		Sfx.play("splash", -4.0, 1.3)
		Game.hud.show_thought("Water. In a hospital corridor. ...It's warm. It smells like the pool. It smells exactly like the pool.", 4.5))
	# the visitors: under sheets, in the doorways
	for spec in [[Vector3(-1.9, 0, -31.0), 90.0], [Vector3(1.9, 0, -40.0), -90.0], [Vector3(-1.9, 0, -43.0), 90.0]]:
		var f := Node3D.new()
		f.position = spec[0]
		f.rotation_degrees.y = spec[1]
		add_child(f)
		var model := Models.instance(["creatures/draped"])
		if model:
			f.add_child(Models.fit(model, 1.85))
		else:
			part("capsule", Vector3(0, 0.95, 0), Vector3(0.62, 1.0, 0.5), Color(0.92, 0.92, 0.9), f, Vector3.ZERO, 0.0, "fabric")
			part("sphere", Vector3(0, 1.72, 0.02), Vector3(0.3, 0.34, 0.3), Color(0.92, 0.92, 0.9), f, Vector3.ZERO, 0.0, "fabric")
		_figures.append(f)


func _update_figures(delta: float, p: Vector3) -> void:
	if not _figures_awake or no_figures:
		return
	for f in _figures:
		var head: Vector3 = f.global_position + Vector3(0, 1.4, 0)
		var to := p - f.global_position
		to.y = 0.0
		var d := to.length()
		if d > 16.0:
			continue
		f.rotation.y = atan2(to.x, to.z)
		if Observation.is_observed(head, 0.6):
			continue
		f.global_position += to.normalized() * minf(1.3 * delta, maxf(d - 0.2, 0.0))
		if _fig_hint == 0 and d < 7.0:
			_fig_hint = 1
			Game.hud.show_thought("The visitors. They've come out of the doorways. ...They were further away. They were further away.", 4.0)
		if d < 0.75:
			Game.entity_death("sheet", f)
			return


# ------------------------------------------------------------------ records and the nurses' station

func _records() -> void:
	# x -9..-1.5, z -14..-22, door at -18
	_room(-9, -CORR_X, -14, -22)
	_wall_z(-14, -9, -CORR_X, [])
	_wall_z(-22, -9, -CORR_X, [])
	_wall_x(-9, -14, -22, [])
	label(Vector3(-CORR_X - 0.12, 2.35, -18.0), 90, "RECORDS", 0.07, Color(0.2, 0.3, 0.45), false)
	_panel(Vector3(-5.2, 0, -18.0), 0.7, true)
	for k in 5:
		if not furnish("records_shelf", Vector3(-8.5, 0, -15.0 - k * 1.5), 90.0, Vector3(1.2, 1.5, 0.6), Vector3(0, 0.75, 0)):
			box(Vector3(-8.5, 0.75, -15.0 - k * 1.5), Vector3(0.6, 1.5, 1.2), Color(0.55, 0.57, 0.58), true, 0.0, "metal")
	if not furnish("metal_desk", Vector3(-5.0, 0, -18.0), 0.0, Vector3(1.6, 0.8, 0.9), Vector3(0, 0.4, 0)):
		box(Vector3(-5.0, 0.4, -18.0), Vector3(1.6, 0.8, 0.9), Color(0.5, 0.42, 0.32), true, 0.0, "wood")
	furnish("office_chair", Vector3(-5.0, 0, -18.75), 180.0, Vector3(0.5, 0.9, 0.5), Vector3(0, 0.45, 0))
	furnish("filing_cabinet", Vector3(-3.3, 0, -21.6), 0.0, Vector3(0.5, 1.3, 0.6), Vector3(0, 0.65, 0))
	var files := [
		["MINA (no surname)", "MINA - no surname given. Ice cream vendor. Admitted: never. Discharged: never. Notes: 'Keeps asking whether it's still summer.'"],
		["HALVORSEN, ARNE", "HALVORSEN, ARNE. Pigeons. Admitted: never. Next of kin: the bench. Notes: 'Very polite. Asks for nothing.'"],
		["THEO (age unknown)", "THEO - age unknown, it changes. Kite. Admitted: never. Notes: 'Will not let go of the string.'"],
		["UNKNOWN MALE (fell)", "UNKNOWN MALE. Fell from a great height, a long way off. No sound until he'd gone. Admitted: never. Notes: 'Not anyone. Was supposed to be someone else.'"],
	]
	for k in files.size():
		var at := Vector3(-7.9, 1.0, -15.0 - k * 1.5)
		var text: String = files[k][1]
		interactable(at, Vector3(0.6, 0.8, 1.0), func(): return "Read the file: " + files[k][0],
			func():
				Sfx.play("page", -6.0, 1.0)
				Game.hud.show_thought(text, 6.0)
				Game.counters["files"] = int(Game.counters.get("files", 0)) + 1)
	# the one that matters, on the desk
	if prop("file_folder", Vector3(-5.0, 0.8, -18.0), 0.0) == null:
		part("box", Vector3(-5.0, 0.82, -18.0), Vector3(0.35, 0.03, 0.45), Color(0.85, 0.7, 0.4))
	label(Vector3(-5.0, 0.84, -18.0), 0, "WARD 6", 0.05, Color(0.2, 0.15, 0.1), false).rotation_degrees.x = -90
	interactable(Vector3(-5.0, 1.0, -18.0), Vector3(0.6, 0.5, 0.7), func(): return "Read the Ward 6 file",
		func():
			Game.set_flag("q_records")
			Sfx.play("page", -4.0, 0.8)
			Game.hud.show_thought("WARD 6. The name's been scratched out, hard, through the paper. 'Admitted 3:12 AM. One visitor, every night. Key: nurses' station.' Someone's added: 'NOT ON THE HOOK. STORES.'", 6.0),
		func(): return Game.has_flag("q_book"))


func _nurses() -> void:
	# an alcove off the east side of the corridor
	_room(CORR_X, 6.5, -22.5, -27.5)
	_wall_z(-22.5, CORR_X, 6.5, [])
	_wall_z(-27.5, CORR_X, 6.5, [])
	_wall_x(6.5, -22.5, -27.5, [])
	if not furnish("reception_desk", Vector3(3.2, 0, -25.0), -90.0, Vector3(3.0, 1.1, 0.7), Vector3(0, 0.55, 0)):
		box(Vector3(3.2, 0.55, -25.0), Vector3(0.6, 1.1, 3.0), Color(0.6, 0.62, 0.6), true, 0.0, "plaster")
	label(Vector3(2.88, 1.3, -25.0), -90, "NURSES", 0.07, Color(0.2, 0.3, 0.45), false)
	_panel(Vector3(4.5, 0, -25.0), 0.7)
	# a board of hooks; one key left
	if prop("hook_board", Vector3(6.4, 1.6, -25.0), -90.0) == null:
		part("box", Vector3(6.38, 1.6, -25.0), Vector3(0.04, 0.6, 1.0), Color(0.5, 0.4, 0.3), null, Vector3.ZERO, 0.0, "wood")
		for k in 6:
			part("cylinder", Vector3(6.32, 1.75 - (k / 3) * 0.3, -25.3 + (k % 3) * 0.3), Vector3(0.015, 0.06, 0.015), Color(0.7, 0.7, 0.7), null, Vector3(0, 0, 90), 0.0, "metal")
	prop("med_cabinet", Vector3(4.5, 1.2, -27.4), 0.0)
	furnish("trolley", Vector3(5.6, 0, -23.2), 90.0, Vector3(0.5, 0.9, 0.8), Vector3(0, 0.45, 0))
	_key = group(Vector3(6.3, 1.68, -25.0))
	var hung := prop("key", Vector3.ZERO, 90.0, 1.0, _key)
	if hung:
		hung.rotation_degrees.x = 90.0
	else:
		part("box", Vector3.ZERO, Vector3(0.02, 0.08, 0.03), Color(0.75, 0.68, 0.4), _key, Vector3.ZERO, 0.0, "metal")
		part("box", Vector3(0, -0.07, 0), Vector3(0.02, 0.05, 0.05), Color(0.9, 0.9, 0.85), _key)
	interactable(Vector3(6.1, 1.6, -25.0), Vector3(0.6, 0.6, 1.0), func(): return "Take the key to Ward 6",
		func():
			_key.visible = false
			Game.set_flag("q_key")
			Sfx.play("page", -4.0, 1.4)
			Game.hud.show_thought("WARD 6. ...Behind me, in the water - did something move?", 3.5)
			_figures_awake = true,
		func(): return _key.visible and Game.has_flag("q_records"))
	_key.visible = false        # (the hook's empty: the key's somewhere in the stores behind the station)
	interactable(Vector3(6.1, 1.6, -25.0), Vector3(0.6, 0.6, 1.0), func(): return "Key board" if not Game.has_flag("q_key") else "",
		func(): Game.hud.show_thought("Every hook's empty. Under one: WARD 6, and in biro - 'stores'.", 3.5),
		func(): return not Game.has_flag("q_key"))


## Through the door at the back of the nurses' station: the hospital's back corridors, fourteen rooms of them.
func _stores() -> void:
	prop("sharps_bin", Vector3(6.4, 1.1, -23.7), -90.0)
	search_wing(Vector3(6.5, 0, -26.6), 90.0, {
		"name": "STAFF ONLY",
		"wall": Color(0.8, 0.84, 0.82), "wall_s": "plaster", "floor": Color(0.62, 0.66, 0.64), "floor_s": "tiles_floor",
		"ceil": Color(0.86, 0.87, 0.86), "light": Color(0.85, 0.95, 1.0), "door": Color(0.75, 0.78, 0.8),
		"containers": [["filing_cabinet", "filing cabinet", Vector3(0.48, 1.32, 0.63)], ["records_shelf", "records shelf", Vector3(1.2, 1.5, 0.6)],
			["metal_desk", "desk", Vector3(1.6, 0.8, 0.9)], ["bedside_locker", "bedside locker", Vector3(0.52, 0.89, 0.52)],
			["tall_cabinet", "cabinet", Vector3(1.2, 2.0, 0.55)], ["trolley", "trolley", Vector3(0.72, 1.0, 0.6)],
			["locker", "locker", Vector3(0.85, 2.0, 0.56)]],
		"decor": [["wheelchair", Vector3(0.63, 0.98, 0.81)], ["office_chair", Vector3(0.6, 1.06, 0.63)],
			["oxygen_tank", Vector3(0.24, 1.16, 0.24)], ["sink_basin", Vector3(0.55, 0.97, 0.42)], ["shelf_white", Vector3(1.2, 1.6, 0.32)]],
		"junk": ["Patient files. Every name scratched out.", "Gloves. A box of them, all left-handed.", "A visitor's badge. 3:12 AM.",
			"Get-well cards, all addressed to Ward 6. All unopened.", "Bandages, rolled very neatly. Hundreds of them.",
			"A pager. It's still buzzing, very faintly.", "A name tag. Mine. ...No. Just a name like mine."],
		"rooms": ["STORES", "LINEN", "RECORDS", "OFFICE", "SLUICE", "PHARMACY", "ON-CALL"],
	}, {"flag": "q_key", "name": "WARD 6 KEY", "found": "WARD 6. On a ring of its own. ...Did something move, back down the corridor?",
		"take": func(): _figures_awake = true})


# ------------------------------------------------------------------ Ward 6

func _ward6() -> void:
	# x -5..5, z -50..-58: a hospital room that is also your bedroom
	_room(-5, 5, CORR_Z1, -58)
	_wall_x(-5, CORR_Z1, -58, [])
	_wall_x(5, CORR_Z1, -58, [])
	_wall_z(-58, -5, 5, [])
	_wall_z(CORR_Z1, -5, -CORR_X, [])
	_wall_z(CORR_Z1, CORR_X, 5, [])
	_ward_door = door(Vector3(0, 0, CORR_Z1 + 0.02), 0, Color(0.75, 0.78, 0.8), 1.1, 2.05, "metal")
	label(Vector3(0, 2.35, CORR_Z1 + 0.12), 0, "WARD 6", 0.08, Color(0.2, 0.3, 0.45), false)
	_ward_block = solid_box(Vector3(0, 1.0, CORR_Z1), Vector3(1.2, 2.0, 0.2), Color(0, 0, 0))
	_ward_block.get_child(1).visible = false
	interactable(Vector3(0, 1.2, CORR_Z1 + 0.4), Vector3(1.2, 2.0, 0.5),
		func(): return "Unlock Ward 6" if Game.has_flag("q_key") else "Ward 6",
		func():
			if not Game.has_flag("q_key"):
				Game.hud.show_thought("Locked. 'WARD 6.' There's a light on in there.", 2.5)
				return
			_ward_block.queue_free()
			_ward_block = null
			open_door(_ward_door, 95.0, 1.4)
			Sfx.play("door_creak", -4.0, 0.9)
			Game.set_flag("q_ward6"),
		func(): return _ward_block != null)
	# the bed, the monitor, the chart
	if not furnish("hospital_bed", Vector3(-2.0, 0, -55.5), 0.0, Vector3(1.0, 0.75, 2.1), Vector3(0, 0.375, 0)):
		box(Vector3(-2.0, 0.5, -55.5), Vector3(1.0, 0.5, 2.1), Color(0.9, 0.9, 0.92), true, 0.0, "fabric")
		box(Vector3(-2.0, 0.85, -56.4), Vector3(0.8, 0.18, 0.4), Color(0.95, 0.95, 0.95), false, 0.0, "fabric")
		part("box", Vector3(-2.0, 0.78, -55.2), Vector3(0.95, 0.06, 1.2), Color(0.75, 0.82, 0.88), null, Vector3(0, 0, 0), 0.0, "fabric")
	if prop("heart_monitor", Vector3(-3.3, 0, -56.5), 0.0) == null:
		box(Vector3(-3.3, 1.3, -56.5), Vector3(0.5, 0.4, 0.3), Color(0.2, 0.22, 0.25), false, 0.0, "metal")
	prop("iv_stand", Vector3(-0.9, 0, -56.6), 0.0)
	label(Vector3(-3.3, 1.3, -56.34), 0, "~^~~^~~", 0.05, Color(0.3, 1.0, 0.4), true)
	if prop("clipboard_chart", Vector3(-2.0, 0.72, -54.4), 0.0) == null:
		part("box", Vector3(-2.0, 0.9, -54.35), Vector3(0.35, 0.45, 0.02), Color(0.9, 0.9, 0.85))
	interactable(Vector3(-2.0, 0.9, -54.1), Vector3(0.6, 0.6, 0.5), func(): return "Read the chart",
		func(): _chart())
	# your desk, your computer, the video paused on its title; the mirror with the towel over it
	if furnish("desk_long", Vector3(3.2, 0, -57.3), 0.0, Vector3(2.0, 0.775, 0.9), Vector3(0, 0.39, 0)):
		prop("monitor_wide", Vector3(3.2, 0.775, -57.57), 0.0)
		furnish("office_chair", Vector3(3.2, 0, -56.5), 170.0, Vector3(0.5, 0.9, 0.5), Vector3(0, 0.45, 0))
		prop("mug", Vector3(2.5, 0.775, -57.2), 40.0)
	else:
		box(Vector3(3.2, 0.75, -57.3), Vector3(2.0, 0.05, 0.9), Color(0.4, 0.3, 0.2), true, 0.0, "wood")
		box(Vector3(3.2, 0.37, -57.3), Vector3(1.9, 0.74, 0.8), Color(0.35, 0.26, 0.18), true, 0.0, "wood")
		part("box", Vector3(3.2, 1.15, -57.55), Vector3(0.9, 0.55, 0.05), Color(0.05, 0.05, 0.06))
	label(Vector3(3.2, 1.17, -57.52), 0, "HOW TO LUCID DREAM\nTONIGHT! (100% WORKING)\n|| PAUSED", 0.03, Color(0.9, 0.9, 0.95), true)
	omni(Vector3(3.2, 1.3, -57.0), Color(0.6, 0.7, 1.0), 0.4, 3.0, false)
	if prop("mirror_towel", Vector3(4.9, 1.6, -54.0), -90.0) == null:
		part("box", Vector3(4.88, 1.6, -54.0), Vector3(0.03, 1.1, 0.6), Color(0.6, 0.65, 0.7), null, Vector3.ZERO, 0.0, "glass")
		part("box", Vector3(4.84, 1.7, -54.0), Vector3(0.03, 1.0, 0.65), Color(0.85, 0.3, 0.3), null, Vector3.ZERO, 0.0, "fabric")
	interactable(Vector3(4.6, 1.6, -54.0), Vector3(0.4, 1.0, 0.8), func(): return "The towel over the mirror",
		func(): Game.hud.show_thought("The towel's over the mirror. Like at home. ...I'm not lifting it. Rule one.", 3.5))
	if prop("bedside_locker", Vector3(-3.6, 0, -54.6), 90.0, 1.15) != null:
		prop("notebook", Vector3(-3.6, 0.92, -54.6), 80.0)
	else:
		part("box", Vector3(-3.6, 0.6, -54.6), Vector3(0.5, 0.6, 0.5), Color(0.6, 0.5, 0.4), null, Vector3.ZERO, 0.0, "wood")
		part("box", Vector3(-3.6, 0.93, -54.6), Vector3(0.18, 0.03, 0.24), Color(0.25, 0.2, 0.35))
	interactable(Vector3(-3.6, 1.0, -54.6), Vector3(0.5, 0.4, 0.5), func(): return "Notebook",
		func(): Game.hud.show_thought("My notebook. ...No. My notebook's in my pocket. It's the same one. Same cover, same coffee ring.", 4.0))
	_panel(Vector3(0, 0, -54.0), 0.6)
	_clock(Vector3(-4.88, 2.3, -53.0), 90, 3, 12)
	trigger(Vector3(0, 1.2, -51.5), Vector3(4, 2.4, 2), func():
		Game.hud.show_thought("This is my room. My desk. My computer. ...In a hospital. With a bed in it.", 4.0))


func _chart() -> void:
	Sfx.play("page", -4.0, 0.9)
	if Game.has_flag("q_chart"):
		Game.hud.show_thought("'not yet.'", 2.0)
		return
	Game.set_flag("q_chart")
	Game.hud.show_thought("PATIENT: (scratched out). TIME OF DEATH: 3:12 AM. ...Crossed out. Underneath, in my handwriting: 'not yet.'", 6.0)
	# the monitor flatlines - then, after a long moment, picks up again. every clock stops at 3:12.
	_monitor_flat = true
	Sfx.play("horror_swell", -2.0)
	Sfx.play("chime", 0.0, 0.5)
	await get_tree().create_timer(3.5, false).timeout
	_monitor_flat = false
	for i in _clocks.size():
		_set_clock(i, 3, 12)
	_figures_awake = false
	for f in _figures:
		f.visible = false
	Sfx.play("thud", -6.0, 1.6)
	_garden_block.queue_free()
	_garden_block = null
	open_door(_garden_door, -100.0, 1.2)
	Game.hud.show_thought("...Every clock in the building just stopped. And somewhere back down the corridor, a door's come open. Into a garden.", 5.0)


# ------------------------------------------------------------------ the garden

func _garden() -> void:
	# the glass door from the corridor (east side, z -46), into a walled garden x 1.5..27, z -38..-58
	_garden_door = door(Vector3(CORR_X + 0.02, 0, -46.0), -90, Color(0.7, 0.8, 0.85), 1.5, 2.05, "glass")
	_garden_block = solid_box(Vector3(CORR_X, 1.0, -46.0), Vector3(0.2, 2.0, 1.6), Color(0, 0, 0))
	_garden_block.get_child(1).visible = false
	label(Vector3(CORR_X - 0.12, 2.35, -46.0), 90, "MEMORIAL GARDEN", 0.06, Color(0.2, 0.3, 0.45), false)
	interactable(Vector3(CORR_X - 0.3, 1.2, -46.0), Vector3(0.5, 2.0, 1.6), func(): return "Garden door",
		func(): Game.hud.show_thought("Locked. Through the glass: grass, a tree, a bench. Someone on the bench.", 3.0),
		func(): return _garden_block != null)
	# a short glass passage, then the garden: x 6..30, z -36..-56
	box(Vector3((CORR_X + 6.1) * 0.5, -0.1, -46.0), Vector3(6.1 - CORR_X, 0.2, 1.8), FLOOR, true, 0.0, "tiles_floor")
	box(Vector3((CORR_X + 6.1) * 0.5, H + 0.1, -46.0), Vector3(6.1 - CORR_X, 0.2, 1.8), Color(0.85, 0.86, 0.84), true, 0.0, "tiles_ceiling")
	for z in [-45.0, -47.0]:
		box(Vector3((CORR_X + 6.1) * 0.5, H * 0.5, z), Vector3(6.1 - CORR_X, H, 0.1), Color(0.6, 0.7, 0.75), true, 0.0, "glass")
	var gx0 := 6.0
	var gx1 := 30.0
	var gz0 := -36.0
	var gz1 := -56.0
	box(Vector3((gx0 + gx1) * 0.5, -0.1, (gz0 + gz1) * 0.5), Vector3(gx1 - gx0, 0.2, gz0 - gz1), Color(0.18, 0.28, 0.14), true, 0.0, "grass")
	var brick := Color(0.45, 0.3, 0.25)
	box(Vector3((gx0 + gx1) * 0.5, 1.5, gz0), Vector3(gx1 - gx0, 3.0, 0.4), brick, true, 0.0, "concrete")
	box(Vector3((gx0 + gx1) * 0.5, 1.5, gz1), Vector3(gx1 - gx0, 3.0, 0.4), brick, true, 0.0, "concrete")
	for side in [[gx0, -45.0, gz0], [gx0, -47.0, gz1], [gx1, -44.8, gz0], [gx1, -47.2, gz1]]:
		var za: float = side[1]
		var zb: float = side[2]
		box(Vector3(side[0], 1.5, (za + zb) * 0.5), Vector3(0.4, 3.0, absf(za - zb)), brick, true, 0.0, "concrete")
	box(Vector3(gx0, 2.6, -46.0), Vector3(0.4, 0.8, 2.0), brick, true, 0.0, "concrete")
	# a path, a tree, the bench, the plaques
	box(Vector3(18.0, 0.01, -46.0), Vector3(24.0, 0.02, 1.4), Color(0.6, 0.58, 0.52), false, 0.0, "pavers")
	prop("tree_oak", Vector3(18.0, 0, -51.5), 30.0, 1.2)
	var kite := group(Vector3(19.0, 6.5, -50.5))
	if prop("kite", Vector3.ZERO, 0.0, 1.0, kite) == null:
		part("box", Vector3.ZERO, Vector3(0.9, 0.9, 0.03), Color(0.9, 0.2, 0.25), kite, Vector3(0, 0, 45))
	part("cylinder", Vector3(0, -1.2, 0), Vector3(0.01, 2.4, 0.01), Color(0.9, 0.9, 0.9), kite, Vector3(0, 0, 20))
	# a quiet garden: planters, a bird bath, lamps along the path
	for k in 3:
		furnish("planter_box", Vector3(10.0 + k * 7.0, 0, -55.0), 0.0, Vector3(1.6, 0.5, 0.6), Vector3(0, 0.25, 0))
	furnish("bird_bath", Vector3(23.0, 0, -50.0), 0.0, Vector3(0.4, 0.9, 0.4), Vector3(0, 0.45, 0))
	for x in [9.0, 15.0, 21.0, 27.0]:
		furnish("lantern_post", Vector3(x, 0, -47.2), 0.0, Vector3(0.16, 1.8, 0.16), Vector3(0, 0.9, 0))
	if prop("bench", Vector3(14.0, 0, -42.5), 180.0) == null:
		box(Vector3(14.0, 0.45, -42.5), Vector3(1.8, 0.08, 0.5), Color(0.5, 0.32, 0.18), true, 0.0, "wood")
	_halvorsen = NPC.new()
	add_child(_halvorsen)
	_halvorsen.position = Vector3(14.0, 0, -42.36)       # on the seat, facing out over the garden (the bench's back is to the north)
	_halvorsen.rotation_degrees.y = 0
	_halvorsen.setup("halvorsen", "Mr. Halvorsen", "the old man", {"skin": Color(0.84, 0.68, 0.58), "hair": Color(0.78, 0.78, 0.76),
		"shirt": Color(0.42, 0.47, 0.34), "pants": Color(0.33, 0.29, 0.24), "seated": true, "cap": true,
		"cap_color": Color(0.28, 0.28, 0.3), "sleeves": "long", "hair_style": "short", "build": 1.05, "shoes": Color(0.25, 0.15, 0.08)})
	_halvorsen.dialogue_id = "halvorsen_quiet"
	for k in 5:
		var pg := group(Vector3(13.0 + k * 0.5, 0, -43.6 - (k % 2) * 0.4), randf() * 360.0)
		if prop("pigeon", Vector3.ZERO, 0.0, 1.0, pg) == null:
			part("sphere", Vector3(0, 0.12, 0), Vector3(0.16, 0.14, 0.24), Color(0.5, 0.52, 0.56), pg)
			part("sphere", Vector3(0, 0.2, 0.1), Vector3.ONE * 0.08, Color(0.4, 0.42, 0.46), pg)
	# plaques on the north wall
	var names := ["MINA", "ARNE HALVORSEN", "THEO", "THE MAN WHO FELL", "THE TALL ONE IN THE YELLOW ROOMS", ""]
	for k in names.size():
		var at := Vector3(9.0 + k * 3.6, 1.4, gz0 - 0.22)
		if prop("memorial_plaque", Vector3(at.x, at.y, gz0 - 0.2), 180.0) == null:
			part("box", at, Vector3(1.4, 0.5, 0.04), Color(0.55, 0.45, 0.25), null, Vector3.ZERO, 0.0, "metal")
		if names[k] != "":
			label(at + Vector3(0, 0, -0.03), 180, "IN MEMORY OF\n" + names[k], 0.045, Color(0.15, 0.12, 0.08), false)
	interactable(Vector3(9.0 + 5 * 3.6, 1.4, gz0 - 0.5), Vector3(1.4, 0.8, 0.5), func(): return "The blank plaque",
		func(): Game.hud.show_thought("Blank. Polished. Waiting. ...Not yet.", 3.0))
	# the gate
	_gate = group(GATE + Vector3(0, 0, -1.2))
	if prop("iron_gate", Vector3(0, -0.01, 0), 0.0, 1.0, _gate) == null:   # (its feet 1 cm into the ground)
		for k in 8:
			part("cylinder", Vector3(0, 1.3, k * 0.3 + 0.15), Vector3(0.05, 2.6, 0.05), Color(0.15, 0.15, 0.15), _gate, Vector3.ZERO, 0.0, "metal")
		part("box", Vector3(0, 2.5, 1.2), Vector3(0.06, 0.08, 2.4), Color(0.15, 0.15, 0.15), _gate, Vector3.ZERO, 0.0, "metal")
	_gate_block = solid_box(GATE + Vector3(0, 1.3, 0), Vector3(0.2, 2.6, 2.4), Color(0, 0, 0))
	_gate_block.get_child(1).visible = false
	omni(GATE + Vector3(2.0, 1.5, 0), Color(1.0, 0.95, 0.85), 2.5, 8.0, false)
	interactable(GATE + Vector3(-0.4, 1.2, 0), Vector3(0.5, 2.0, 2.4),
		func(): return "Open the gate" if Game.has_flag("q_gatekey") else "The gate",
		func():
			if not Game.has_flag("q_gatekey"):
				Game.hud.show_thought("Locked. There's light on the other side. White light. ...The man on the bench is watching me.", 3.5)
				return
			_gate_block.queue_free()
			_gate_block = null
			create_tween().tween_property(_gate, "rotation_degrees:y", -100.0, 2.0).set_trans(Tween.TRANS_SINE)
			Sfx.play("creak", -2.0, 0.7)
			Game.hud.show_thought("...", 2.0)
			get_tree().create_timer(2.0, false).timeout.connect(func(): Game.on_quiet_exit()),
		func(): return _gate_block != null)
	# the night: moonlight, a lamp by the bench
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, 30, 0)
	moon.light_color = Color(0.6, 0.7, 0.9)
	moon.light_energy = 0.35
	moon.shadow_enabled = true
	add_child(moon)
	omni(Vector3(12.5, 2.6, -41.8), Color(1.0, 0.85, 0.6), 1.2, 9.0, false)
	trigger(Vector3(7.5, 1.2, -46.0), Vector3(2.5, 2.4, 3.0), func():
		Game.set_flag("q_garden")
		Sfx.play("wind", -8.0, 1.2)
		Game.hud.show_thought("Air. Stars. A garden. ...That's Mr. Halvorsen. On a bench. With the pigeons.", 4.0))


# ------------------------------------------------------------------ runtime

func on_player_entered(from_save: bool) -> void:
	_t = 0.0
	_hint = 2 if from_save else 0
	Game.counters["files"] = 0


func _process(delta: float) -> void:
	_t += delta
	for l in _lights:
		if l[2]:
			l[0].light_energy = l[1] * (0.1 if randf() < 0.05 and Settings.flashing_ok() else 1.0)
	# the heart monitor: a beep a second; flat, for a while, after the chart
	_monitor_t -= delta
	if _monitor_t <= 0.0:
		_monitor_t = 1.0
		var pl0: Player = Game.player
		if pl0 and pl0.global_position.distance_to(Vector3(-3.3, 1.3, -56.5)) < 9.0:
			Sfx.play_at("chime", self, Vector3(-3.3, 1.3, -56.5), -10.0 if not _monitor_flat else -4.0, 10.0)
	var pl: Player = Game.player
	if pl == null or Game.in_sequence:
		return
	var p := pl.global_position
	_update_figures(delta, p)
	if _hint == 0 and _t > 2.0:
		_hint = 1
		Game.hud.show_thought("A hospital. At night. ...The ambulance's lights are going round. There's no siren.", 4.0)
	_update_way_in(delta, p)


# ------------------------------------------------------------------ the way in
# You come to it from outside, like everybody: the ambulance bay at night (the ambulance's lights turning,
# silent), the doors sliding open on their own as you come, main reception with nobody at it, and the hospital
# street - a long corridor with coloured lines on the floor. Follow the green one: WARD 6. Past the cafe with
# its chairs up on the tables, the chapel with its candles lit, X-ray's lightbox glowing, the lifts standing
# open and empty, a bed parked against the wall. Then outpatients, and the waiting room.

const STREET_Z0 := 0.5
const STREET_Z1 := 62.0
const STREET_X := 3.0
const FOYER := Rect2(-10, 62, 20, 14)        # x -10..10, z 62..76
const DOORS_Z := 76.0
const OUT := Rect2(-12, 76, 24, 20)          # outside: x -12..12, z 76..96

var _doors: Array[MeshInstance3D] = []
var _door_block: StaticBody3D
var _doors_open := 0.0
var _beacons: Array = []                     # [light, bulb, phase]
var _candles: Array[OmniLight3D] = []


func _way_in() -> void:
	var wall := Color(0.84, 0.86, 0.84)
	# the hospital street: walls with openings for the cafe, the chapel, X-ray, the lifts
	_room(-STREET_X, STREET_X, STREET_Z1, STREET_Z0, wall)
	_wall_x(-STREET_X, STREET_Z0, STREET_Z1, [[26.7, 1.4], [46.0, 4.6]], wall)
	_wall_x(STREET_X, STREET_Z0, STREET_Z1, [[16.0, 6.0], [38.0, 6.0]], wall)
	# lines on the floor: green to WARD 6 all the way, yellow off to the chapel, blue off to X-ray
	for ln in [[-0.5, Color(0.2, 0.65, 0.35), STREET_Z0, STREET_Z1], [0.0, Color(0.95, 0.8, 0.2), 26.7, STREET_Z1], [0.5, Color(0.25, 0.5, 0.9), 38.0, STREET_Z1]]:
		box(Vector3(ln[0], 0.004, (ln[2] + ln[3]) * 0.5), Vector3(0.14, 0.008, ln[3] - ln[2]), ln[1], false)
	# (the branches painted over the long lines, 5 mm up: they cross them)
	box(Vector3(-1.5, 0.0065, 26.7), Vector3(3.0, 0.013, 0.14), Color(0.95, 0.8, 0.2), false)
	box(Vector3(1.75, 0.0065, 38.0), Vector3(2.5, 0.013, 0.14), Color(0.25, 0.5, 0.9), false)
	for k in 6:
		var z := STREET_Z1 - 6.0 - k * 10.0
		part("box", Vector3(0, 2.55, z), Vector3(2.6, 0.32, 0.04), Color(0.15, 0.3, 0.45), null, Vector3.ZERO, 0.0, "plain@0.4")
		label(Vector3(0, 2.55, z - 0.03), 180.0, "WARD 6  ^      X-RAY  >      CHAPEL  <", 0.05, Color(0.95, 0.95, 0.92), false)
		label(Vector3(0, 2.55, z + 0.03), 0.0, "WAY OUT  ^", 0.05, Color(0.95, 0.95, 0.92), false)
	for k in 12:
		_panel(Vector3(0, 0, STREET_Z0 + 3.0 + k * 5.0), 0.8, k == 7)
	_hospital_street_things()
	_cafe()
	_chapel()
	_xray()
	_foyer()
	_outside()
	checkpoint_zone("waiting", Vector3(0, 1.3, 2.0), Vector3(2.4, 2.6, 1.0), Vector3(0, 0.05, 2.0), 0.0)
	trigger(Vector3(0, 1.3, 1.2), Vector3(2.4, 2.6, 1.0), func():
		Game.hud.show_thought("Outpatients. A waiting room. ...Nobody at reception. There's a ticket machine.", 3.5))


func _hospital_street_things() -> void:
	# a bed parked against the wall, sheet folded; a cleaning trolley; a wheelchair; the wet-floor sign
	if not furnish("hospital_bed", Vector3(2.2, 0, 30.0), 0.0, Vector3(1.0, 0.7, 2.1), Vector3(0, 0.35, 0)):
		box(Vector3(2.2, 0.35, 30.0), Vector3(1.0, 0.7, 2.1), Color(0.85, 0.86, 0.88), true, 0.0, "metal")
	box(Vector3(2.2, 0.75, 30.6), Vector3(0.8, 0.12, 0.5), Color(0.95, 0.95, 0.95), false, 0.0, "fabric")
	if not furnish("trolley", Vector3(-2.3, 0, 12.0), 90.0, Vector3(0.6, 1.0, 1.0), Vector3(0, 0.5, 0)):
		box(Vector3(-2.3, 0.5, 12.0), Vector3(0.6, 1.0, 1.0), Color(0.3, 0.5, 0.75), true, 0.0, "metal")
	prop("wheelchair", Vector3(2.3, 0, 52.0), -100.0)
	prop("wet_floor_sign", Vector3(-1.2, 0, 20.0), 30.0)
	for z in [8.0, 34.0, 56.0]:
		if not furnish("waiting_chairs", Vector3(-STREET_X + 0.38, 0, z), 90.0, Vector3(1.8, 0.8, 0.6), Vector3(0, 0.4, 0)):
			box(Vector3(-STREET_X + 0.3, 0.45, z), Vector3(0.45, 0.06, 1.8), Color(0.25, 0.45, 0.55), true, 0.0, "plaster")
	interactable(Vector3(2.2, 0.9, 30.0), Vector3(1.1, 0.6, 2.2), func(): return "A bed",
		func(): Game.hud.show_thought("Made up, waiting in the corridor. The name card on it's blank. ...Still warm.", 3.5))
	# the lifts, standing open, lit, empty
	for k in 2:
		var lz := 44.6 + k * 2.8
		box(Vector3(-STREET_X - 1.3, 2.35, lz), Vector3(2.2, 0.1, 2.2), Color(0.7, 0.72, 0.74), false, 0.0, "metal")
		part("box", Vector3(-STREET_X - 0.25, 2.55, lz), Vector3(0.04, 0.2, 0.5), Color(0.05, 0.05, 0.05))
		label(Vector3(-STREET_X - 0.22, 2.55, lz), 90.0, "6", 0.12, Color(1.0, 0.6, 0.2))
	box(Vector3(-STREET_X - 2.5, 1.5, 46.0), Vector3(0.2, 3.0, 4.6), Color(0.6, 0.62, 0.64), true, 0.0, "metal")
	box(Vector3(-STREET_X - 1.3, 1.5, 46.0), Vector3(2.2, 3.0, 0.12), Color(0.6, 0.62, 0.64), true, 0.0, "metal")
	for z in [43.75, 48.25]:
		box(Vector3(-STREET_X - 1.3, 1.5, z), Vector3(2.2, 3.0, 0.12), Color(0.6, 0.62, 0.64), true, 0.0, "metal")
	box(Vector3(-STREET_X - 1.3, -0.05, 46.0), Vector3(2.4, 0.1, 4.6), Color(0.5, 0.5, 0.52), true, 0.0, "metal")
	omni(Vector3(-STREET_X - 1.0, 2.2, 46.0), Color(0.95, 0.95, 0.9), 0.7, 5.0, false)
	ambient("hum", Vector3(-STREET_X - 1.0, 1.5, 46.0), true, -18.0, 8.0)
	interactable(Vector3(-STREET_X - 0.3, 1.2, 46.0), Vector3(0.4, 2.2, 4.4), func(): return "The lifts",
		func(): Game.hud.show_thought("Both open. Both lit. Both say 6. ...Neither of them goes anywhere when I press it.", 3.5))


func _cafe() -> void:
	# east, z 13..19: shutter half down, chairs up on the tables, the coffee machine's light still on
	var x0 := STREET_X
	var x1 := 15.0
	var col := Color(0.9, 0.86, 0.8)
	_room(x0, x1, 22.0, 10.0, col)
	_wall_z(10.0, x0, x1, [], col)
	_wall_z(22.0, x0, x1, [], col)
	_wall_x(x1, 10.0, 22.0, [], col)
	box(Vector3(STREET_X + 0.1, 2.4, 16.0), Vector3(0.08, 1.2, 6.0), Color(0.6, 0.62, 0.64), false, 0.0, "metal")      # the shutter, half down
	label(Vector3(STREET_X - 0.04, 2.7, 16.0), -90.0, "THE CORNER CAFE", 0.1, Color(0.85, 0.35, 0.2), false)
	for k in 6:
		var t := Vector3(6.0 + (k % 3) * 3.0, 0, 12.5 + int(k / 3) * 5.0)
		if not furnish("bar_table", t, 0.0, Vector3(0.6, 0.75, 0.6), Vector3(0, 0.37, 0)):
			shape_at("cylinder", t + Vector3(0, 0.74, 0), Vector3(0.9, 0.04, 0.9), Color(0.9, 0.9, 0.88), true, Vector3.ZERO, "plain@0.3")
			shape_at("cylinder", t + Vector3(0, 0.37, 0), Vector3(0.06, 0.74, 0.06), Color(0.3, 0.3, 0.3), false, Vector3.ZERO, "metal")
		for a in [0.0, PI]:
			var c := prop("chair_wood", t + Vector3(cos(a) * 0.22, 0.76 + 0.9, sin(a) * 0.22), rad_to_deg(a))
			if c:
				c.rotation_degrees.x = 180.0       # (up on the table, legs in the air)
	if not furnish("counter", Vector3(13.6, 0, 16.0), -90.0, Vector3(1.8, 0.92, 0.6), Vector3(0, 0.46, 0)):
		box(Vector3(13.6, 0.46, 16.0), Vector3(0.6, 0.92, 1.8), Color(0.45, 0.32, 0.22), true, 0.0, "wood")
	if prop("coffee_machine", Vector3(14.6, 0.94, 16.0), -90.0) == null:
		box(Vector3(14.6, 1.3, 16.0), Vector3(0.5, 0.7, 0.5), Color(0.2, 0.2, 0.22), false, 0.0, "metal")
	part("sphere", Vector3(14.33, 1.45, 16.0), Vector3.ONE * 0.04, Color(0.2, 1.0, 0.3), null, Vector3.ZERO, 3.0)
	omni(Vector3(12.0, 2.4, 16.0), Color(1.0, 0.85, 0.65), 0.45, 8.0, false)
	interactable(Vector3(14.0, 1.3, 16.0), Vector3(0.8, 0.8, 0.8), func(): return "The coffee machine",
		func(): Game.hud.show_thought("Its little green light's on. READY. ...Ready for who.", 3.0))


func _chapel() -> void:
	# west, door at z 26.7: pews, candles lit, a window of coloured glass onto nothing
	var x0 := -13.0
	var x1 := -STREET_X
	var col := Color(0.86, 0.84, 0.8)
	_room(x0, x1, 32.0, 22.0, col)
	_wall_z(22.0, x0, x1, [], col)
	_wall_z(32.0, x0, x1, [], col)
	_wall_x(x0, 22.0, 32.0, [], col)
	label(Vector3(-STREET_X + 0.12, 2.5, 26.7), 90.0, "CHAPEL  -  QUIET ROOM", 0.07, Color(0.3, 0.25, 0.2), false)
	for r in 3:    # two banks facing the altar, the aisle down the middle from the door
		for bz in [24.2, 29.8]:
			var pp := Vector3(-10.0 + r * 1.8, 0, bz)
			if furnish("pew", pp, -90.0, Vector3(3.0, 0.9, 0.55), Vector3(0, 0.45, 0)):
				continue
			box(pp + Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 3.0), Color(0.45, 0.3, 0.2), true, 0.0, "wood")
			box(pp + Vector3(0.25, 0.75, 0), Vector3(0.08, 0.6, 3.0), Color(0.45, 0.3, 0.2), false, 0.0, "wood")
	if not furnish("altar_table", Vector3(-12.2, 0, 27.0), 90.0, Vector3(2.2, 1.0, 0.8), Vector3(0, 0.5, 0)):
		box(Vector3(-12.2, 0.5, 27.0), Vector3(0.8, 1.0, 2.2), Color(0.95, 0.94, 0.9), true, 0.0, "fabric")
	if prop("candle_row", Vector3(-12.2, 0.975, 27.0), 90.0) == null:
		for k in 9:
			var cp := Vector3(-12.2, 1.02, 26.2 + k * 0.2)
			part("cylinder", cp + Vector3(0, 0.06, 0), Vector3(0.04, 0.12, 0.04), Color(0.95, 0.93, 0.85))
			part("sphere", cp + Vector3(0, 0.15, 0), Vector3(0.025, 0.05, 0.025), Color(1.0, 0.75, 0.3), null, Vector3.ZERO, 4.0)
	for k in 2:
		_candles.append(omni(Vector3(-11.8, 1.4, 26.6 + k * 0.9), Color(1.0, 0.7, 0.35), 0.8, 7.0, false))
	for k in 3:
		part("box", Vector3(x0 + 0.12, 1.9, 24.5 + k * 2.5), Vector3(0.02, 1.4, 0.8), [Color(0.3, 0.45, 0.9), Color(0.9, 0.3, 0.35), Color(0.95, 0.8, 0.3)][k], null, Vector3.ZERO, 0.8)
	interactable(Vector3(-11.8, 1.1, 27.0), Vector3(0.9, 0.5, 2.2), func(): return "The candles",
		func(): Game.hud.show_thought("Somebody lit these. Nine of them. ...Not long ago.", 3.0))


func _xray() -> void:
	# east, z 35..41: an alcove of chairs, the lightbox glowing with a film still on it
	var x0 := STREET_X
	var x1 := 11.0
	_room(x0, x1, 42.0, 34.0)
	_wall_z(34.0, x0, x1, [])
	_wall_z(42.0, x0, x1, [])
	_wall_x(x1, 34.0, 42.0, [])
	label(Vector3(STREET_X - 0.12, 2.5, 38.0), -90.0, "X-RAY  &  IMAGING", 0.07, Color(0.2, 0.3, 0.5), false)
	for k in 2:
		if not furnish("waiting_chairs", Vector3(6.5, 0, 35.2 + k * 5.6), 0.0 if k == 0 else 180.0, Vector3(1.75, 0.5, 0.5), Vector3(0, 0.25, 0)):
			box(Vector3(6.5, 0.42, 35.2 + k * 5.6), Vector3(1.75, 0.5, 0.5), Color(0.25, 0.45, 0.55), true)
	if not prop("xray_lightbox", Vector3(x1 - 0.12, 1.6, 38.0), -90.0):
		part("box", Vector3(x1 - 0.12, 1.6, 38.0), Vector3(0.05, 0.8, 1.2), Color(0.85, 0.92, 1.0), null, Vector3.ZERO, 1.8)
	omni(Vector3(x1 - 0.8, 1.6, 38.0), Color(0.8, 0.9, 1.0), 0.6, 5.0, false)
	interactable(Vector3(x1 - 0.4, 1.6, 38.0), Vector3(0.5, 1.0, 1.4), func(): return "The lightbox",
		func(): Game.hud.show_thought("A chest X-ray. The name in the corner's mine. ...The date's tonight.", 3.5))


func _foyer() -> void:
	var r := FOYER
	var wall := Color(0.86, 0.87, 0.85)
	var hh := 4.0
	box(Vector3(0, -0.1, r.position.y + r.size.y * 0.5), Vector3(r.size.x, 0.2, r.size.y), Color(0.7, 0.7, 0.68), true, 0.0, "tiles_floor")
	box(Vector3(0, hh + 0.1, r.position.y + r.size.y * 0.5), Vector3(r.size.x, 0.2, r.size.y), Color(0.86, 0.86, 0.84), true, 0.0, "tiles_ceiling")
	wall_run(Vector3(r.position.x - 0.15, 0, r.position.y), Vector3(r.end.x + 0.15, 0, r.position.y), hh, [[-STREET_X + 0.1, STREET_X - 0.1, H]], wall, "plaster")
	wall_run(Vector3(r.position.x - 0.15, 0, r.end.y), Vector3(r.end.x + 0.15, 0, r.end.y), hh, [[-2.0, 2.0, 2.6], [-8.0, -3.0, 3.2, 0.4], [3.0, 8.0, 3.2, 0.4]], wall, "plaster")
	wall_run(Vector3(r.position.x, 0, r.position.y + 0.15), Vector3(r.position.x, 0, r.end.y - 0.15), hh, [], wall, "plaster")
	wall_run(Vector3(r.end.x, 0, r.position.y + 0.15), Vector3(r.end.x, 0, r.end.y - 0.15), hh, [], wall, "plaster")
	for wx in [-5.5, 5.5]:
		glass_pane(Vector3(wx, 1.8, r.end.y), Vector3(5.0, 2.8, 0.03))
	# main reception, nobody at it; the board of departments; chairs; the vending machine
	if not furnish("reception_desk", Vector3(-5.0, 0, 67.5), 180.0, Vector3(3.0, 1.1, 0.7), Vector3(0, 0.55, 0)):
		box(Vector3(-5.0, 0.55, 67.5), Vector3(3.0, 1.1, 0.7), Color(0.6, 0.62, 0.6), true)
	label(Vector3(-5.0, 2.9, r.position.y + 0.17), 180.0, "MAIN RECEPTION", 0.1, Color(0.2, 0.3, 0.45), false)
	var bd := Vector3(r.end.x - 0.17, 2.0, 68.0)
	part("box", bd, Vector3(0.04, 1.6, 2.4), Color(0.15, 0.3, 0.45), null, Vector3.ZERO, 0.0, "plain@0.4")
	label(bd + Vector3(-0.03, 0, 0), -90.0, "OUTPATIENTS ........ ^\nX-RAY ..................... ^\nCHAPEL ................... ^\nCAFE ....................... ^\nWARD 6 ................... ^", 0.05, Color(0.95, 0.95, 0.92), false)
	for k in 2:
		if not furnish("waiting_chairs", Vector3(4.5, 0, 71.0 + k * 2.0), 0.0, Vector3(1.75, 0.5, 0.5), Vector3(0, 0.25, 0)):
			box(Vector3(4.5, 0.42, 71.0 + k * 2.0), Vector3(1.75, 0.5, 0.5), Color(0.25, 0.45, 0.55), true)
	furnish("vending_machine", Vector3(r.end.x - 0.5, 0, 72.5), -90.0, Vector3(0.8, 1.84, 0.9), Vector3(0, 0.92, 0))
	prop("potted_plant", Vector3(r.position.x + 0.6, 0, 74.8), 20.0, 1.4)
	for lp in [Vector3(-5, 0, 66), Vector3(5, 0, 66), Vector3(-5, 0, 72), Vector3(5, 0, 72)]:
		part("box", Vector3(lp.x, hh - 0.03, lp.z), Vector3(1.2, 0.04, 0.5), Color(0.95, 1.0, 0.98), null, Vector3.ZERO, 2.2)
	omni(Vector3(-4.0, hh - 0.5, 68.0), Color(0.9, 0.97, 1.0), 0.9, 11.0, false)
	omni(Vector3(4.0, hh - 0.5, 72.0), Color(0.9, 0.97, 1.0), 0.9, 11.0, false)
	ambient("hum", Vector3(0, 3.0, 69.0), true, -18.0, 16.0)
	# the doors: they slide open as you come, by themselves
	_door_block = solid_box(Vector3(0, 1.3, DOORS_Z), Vector3(4.0, 2.6, 0.1), Color.WHITE)
	(_door_block.get_child(1) as MeshInstance3D).visible = false
	for sd in [-1.0, 1.0]:
		var leaf := part("box", Vector3(sd * 1.0, 1.3, DOORS_Z + 0.05), Vector3(2.0, 2.6, 0.04), Color.WHITE)
		leaf.material_override = clear_glass()
		_doors.append(leaf)
	label(Vector3(0, 2.85, DOORS_Z + 0.2), 0.0, "MAIN ENTRANCE", 0.08, Color(0.95, 0.95, 0.92), false)


func _outside() -> void:
	var r := OUT
	box(Vector3(0, -0.1, r.position.y + r.size.y * 0.5), Vector3(r.size.x, 0.2, r.size.y), Color(0.2, 0.2, 0.21), true, 0.0, "asphalt")
	for k in 6:
		box(Vector3(-10.0 + k * 4.0, 0.005, 92.0), Vector3(0.12, 0.01, 5.0), Color(0.85, 0.85, 0.8), false)
	box(Vector3(0, 0.005, 80.5), Vector3(10.0, 0.01, 0.12), Color(0.95, 0.85, 0.2), false)
	label(Vector3(0, 0.012, 82.0), 0.0, "AMBULANCES  ONLY", 0.25, Color(0.95, 0.85, 0.2), false).rotation_degrees = Vector3(-90, 0, 0)
	# the canopy over the bay, on columns; the A&E sign glowing over the doors
	box(Vector3(0, 4.6, 81.0), Vector3(22.0, 0.3, 10.0), Color(0.8, 0.8, 0.78), true, 0.0, "plain@0.5")
	for x in [-10.0, 10.0]:
		for z in [77.0, 85.0]:
			shape_at("cylinder", Vector3(x, 2.3, z), Vector3(0.4, 4.6, 0.4), Color(0.75, 0.75, 0.73), true, Vector3.ZERO, "plain@0.4")
	for lp in [Vector3(-5, 0, 81), Vector3(5, 0, 81)]:
		part("box", Vector3(lp.x, 4.43, lp.z), Vector3(1.2, 0.04, 0.5), Color(0.95, 1.0, 0.98), null, Vector3.ZERO, 2.2)
		omni(Vector3(lp.x, 4.0, lp.z), Color(0.9, 0.97, 1.0), 1.0, 10.0, false)
	box(Vector3(0, 3.4, DOORS_Z + 0.2), Vector3(6.0, 0.9, 0.12), Color(0.85, 0.1, 0.1), false)
	label(Vector3(0, 3.4, DOORS_Z + 0.27), 0.0, "A & E", 0.4, Color(1, 1, 1), true)
	omni(Vector3(0, 3.4, DOORS_Z + 1.2), Color(1.0, 0.3, 0.25), 0.8, 7.0, false)
	# the ambulance, its beacons turning, no siren, nobody in it
	var am := Vector3(5.5, 0, 86.0)
	if furnish("ambulance", am, 0.0, Vector3(2.3, 2.5, 4.4), Vector3(0, 1.45, 0.6)):
		blocker(am + Vector3(0, 1.05, -2.3), Vector3(2.2, 1.7, 1.6))
	else:
		box(am + Vector3(0, 1.45, 0.6), Vector3(2.3, 2.5, 4.4), Color(0.95, 0.95, 0.92), true, 0.0, "plain@0.4")
		box(am + Vector3(0, 1.05, -2.3), Vector3(2.2, 1.7, 1.6), Color(0.95, 0.95, 0.92), true, 0.0, "plain@0.4")
		part("box", am + Vector3(0, 1.5, -3.11), Vector3(1.9, 0.6, 0.02), Color(0.1, 0.12, 0.15), null, Vector3.ZERO, 0.0, 0.1)
		for k in 8:
			for sd in [-1.0, 1.0]:
				part("box", am + Vector3(sd * 1.16, 0.85, -1.0 + k * 0.55), Vector3(0.02, 0.28, 0.55), Color(0.95, 0.85, 0.1) if k % 2 == 0 else Color(0.1, 0.55, 0.3))
		for cw in [Vector3(-1.0, 0.4, -2.0), Vector3(1.0, 0.4, -2.0), Vector3(-1.0, 0.4, 1.8), Vector3(1.0, 0.4, 1.8)]:
			part("cylinder", am + cw, Vector3(0.75, 0.3, 0.75), Color(0.06, 0.06, 0.06), null, Vector3(0, 0, 90))
	for sd in [-0.6, 0.6]:
		var bulb := part("sphere", am + Vector3(sd, 2.78, -1.4), Vector3(0.22, 0.14, 0.22), Color(0.1, 0.2, 0.8))
		var l := omni(am + Vector3(sd, 3.0, -1.4), Color(0.2, 0.35, 1.0), 0.0, 14.0, false)
		_beacons.append([l, bulb, sd])
	interactable(am + Vector3(-1.2, 1.4, 0.6), Vector3(0.3, 2.0, 4.0), func(): return "The ambulance",
		func(): Game.hud.show_thought("Back doors open. The stretcher's gone. The lights are going round and round and there's no sound at all.", 4.5))
	# (the bay is wider than the building: railings either side of its front, so nobody goes round)
	for sx in [-1.0, 1.0]:
		blocker(Vector3(sx * 11.1, 1.0, DOORS_Z + 0.1), Vector3(2.0, 2.0, 0.3))
		box(Vector3(sx * 11.1, 1.0, DOORS_Z + 0.1), Vector3(2.0, 0.06, 0.06), Color(0.55, 0.57, 0.6), false, 0.0, "metal")
	# a shelter, a bin, and the dark car park beyond the railings
	box(Vector3(-9.0, 2.4, 92.0), Vector3(3.0, 0.1, 2.0), Color(0.3, 0.32, 0.34), false, 0.0, "metal")
	for x in [-10.4, -7.6]:
		box(Vector3(x, 1.2, 92.9), Vector3(0.08, 2.4, 0.08), Color(0.3, 0.32, 0.34), false, 0.0, "metal")
	prop("bin", Vector3(-7.0, 0, 90.5))
	for b in [[Vector3(r.position.x, 1.0, r.position.y + r.size.y * 0.5), Vector3(0.3, 2.0, r.size.y)],
			[Vector3(r.end.x, 1.0, r.position.y + r.size.y * 0.5), Vector3(0.3, 2.0, r.size.y)],
			[Vector3(0, 1.0, r.end.y), Vector3(r.size.x, 2.0, 0.3)]]:
		blocker(b[0], b[1])
		box(b[0] + Vector3(0, 0.0, 0), Vector3(b[1].x, 0.06, b[1].z), Color(0.55, 0.57, 0.6), false, 0.0, "metal")
	for k in 13:
		for side in [Vector3(r.position.x, 0, r.position.y + k * 1.6), Vector3(r.end.x, 0, r.position.y + k * 1.6), Vector3(r.position.x + k * 2.0, 0, r.end.y)]:
			if not scatter_prop("bollard", side, 0.0, 1.0, true):
				box(side + Vector3(0, 0.5, 0), Vector3(0.06, 1.0, 0.06), Color(0.55, 0.57, 0.6), false, 0.0, "metal")
	# the car park out there, dark, the odd lamp
	box(Vector3(0, -0.12, 160.0), Vector3(200.0, 0.1, 130.0), Color(0.12, 0.12, 0.13), false, 0.0, "asphalt")
	for k in 5:
		var lp := Vector3(-40.0 + k * 20.0, 0, 120.0 + (k % 2) * 18.0)
		shape_at("cylinder", lp + Vector3(0, 3.5, 0), Vector3(0.12, 7.0, 0.12), Color(0.3, 0.3, 0.3), false, Vector3.ZERO, "metal")
		part("sphere", lp + Vector3(0, 7.0, 0), Vector3(0.4, 0.2, 0.4), Color(1.0, 0.7, 0.35), null, Vector3.ZERO, 3.0)
		omni(lp + Vector3(0, 6.5, 0), Color(1.0, 0.65, 0.3), 1.2, 16.0, false)
	ambient("wind", Vector3(0, 2.0, 92.0), true, -20.0, 30.0)


func _update_way_in(delta: float, p: Vector3) -> void:
	# the doors open for you (only from outside: once in, you're in)
	var near: bool = Vector2(p.x, p.z - DOORS_Z).length() < 4.5 and p.z > DOORS_Z - 3.0 and not Game.has_flag("q_inside")
	_doors_open = move_toward(_doors_open, 1.0 if near else 0.0, delta * 1.6)
	for k in _doors.size():
		var sd := -1.0 if k == 0 else 1.0
		_doors[k].position.x = sd * (1.0 + _doors_open * 1.9)
	_door_block.get_child(0).disabled = _doors_open > 0.6
	if p.z < DOORS_Z - 2.5 and not Game.has_flag("q_inside"):
		Game.set_flag("q_inside")
		Sfx.play("thud", -10.0, 1.3)
		Game.hud.show_thought("They shut behind me. ...Main reception. Nobody here either. Follow the signs.", 3.5)
	# the beacons, turning
	var ph := _t * 3.0
	for b in _beacons:
		var on: bool = sin(ph + float(b[2]) * 3.0) > 0.0 if Settings.flashing_ok() else true
		(b[0] as OmniLight3D).light_energy = 2.2 if on else 0.2
		(b[1] as MeshInstance3D).material_override = Shapes.material(Color(0.25, 0.4, 1.0), 0.3, 4.0) if on else Shapes.material(Color(0.1, 0.15, 0.5))
	for c in _candles:
		c.light_energy = 0.7 + 0.15 * sin(_t * 9.0 + c.position.z * 3.0) + randf_range(-0.05, 0.05)
