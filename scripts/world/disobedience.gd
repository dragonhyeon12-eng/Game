class_name DisobedienceZone
extends Zone
## DISOBEDIENCE: where you go when you don't follow procedure. Solitary: one spiral of white-tiled stairs round
## an open well, climbing forever. Pale pools on every landing, the sky and its clouds through the windows,
## nobody. A thousand stairs, and you may go back (Game.on_disobedience_served).
##
## It isn't built forever: eight turns of it, and as you climb out of one turn you're quietly moved down to the
## same place in the one below. Every turn is the same, so you can't tell.

const H := 3.6               # one turn of the spiral
const RISE := 0.2            # 18 stairs a turn
const STEP_DEG := 15.0
const FLIGHT_STEPS := 17     # then the landing (255..360 degrees), at the top of the 18th stair
const R_IN := 1.3            # the well's parapet
const R_OUT := 4.1           # the outer wall's face
const TURNS := [-3, -2, -1, 0, 1, 2, 3, 4]
const GOAL := 1000
const KICK_BELOW := 5        # this many stairs back down from the highest you've been, and you're kicked
const TILE := Color(0.93, 0.95, 0.96)
const GROUT := Color(0.8, 0.86, 0.9)
const POOL := Color(0.62, 0.84, 0.92)

var _loops := 0              # turns you've been moved down
var _best := 0               # the most stairs you've climbed
var _labels: Array = []      # [Label3D, turn]
var _done := false
var _said := {}


func has_dust() -> bool: return false
func age() -> float: return 0.3
func zone_id() -> String: return "disobedience"
func floor_surface() -> String: return "wet"
func fear_gain() -> float: return 0.2
func fear_decay() -> float: return 6.0
func walk_speed() -> float: return 2.4
func sprint_speed() -> float: return 4.0


func player_start() -> Transform3D:
	# on a landing (turn -1's: y 0), facing up the stairs
	var a := deg_to_rad(-20.0)
	var p := Vector3(cos(a) * 2.0, 0.05, sin(a) * 2.0)
	var fwd := Vector3(-sin(a), 0, cos(a))
	return Transform3D(Basis.looking_at(fwd, Vector3.UP), p)


static func _polar(r: float, deg: float, y: float) -> Vector3:
	var a := deg_to_rad(deg)
	return Vector3(cos(a) * r, y, sin(a) * r)


## Height of the walking surface at an angle (degrees, -15..255 on the flight) in turn k: through the nosings.
static func _ramp_y(k: int, deg: float) -> float:
	return k * H + RISE * (1.0 + deg / STEP_DEG)


func build() -> void:
	for k in TURNS:
		_turn(k)
	_sky()
	_lights()


func _turn(k: int) -> void:
	var y0 := k * H
	# the flight: 17 stairs, each a tiled slab fanned round the well
	var mid := (R_IN + R_OUT) * 0.5
	var tang := R_OUT * deg_to_rad(STEP_DEG) * 1.02
	for j in FLIGHT_STEPS:
		var a := j * STEP_DEG + STEP_DEG * 0.5
		var top := y0 + (j + 1) * RISE
		var c := _polar(mid, a, top - 0.18)
		box(c, Vector3(R_OUT - R_IN, 0.36, tang), TILE, false, -a, "tiles_pool")
		var nose := _polar(mid, j * STEP_DEG + 0.6, top + 0.004)
		box(nose, Vector3(R_OUT - R_IN - 0.05, 0.01, 0.05), POOL.darkened(0.25), false, -(j * STEP_DEG + 0.6), "tiles_pool")
	# its collision: a smooth helical ramp through the nosings, 7.5 degrees a piece
	var seg := 7.5
	var d := -STEP_DEG
	while d < FLIGHT_STEPS * STEP_DEG:
		var ac := d + seg * 0.5
		var hy := _ramp_y(k, ac)
		var slope := atan((RISE / deg_to_rad(STEP_DEG)) / mid)
		var radial := Vector3(cos(deg_to_rad(ac)), 0, sin(deg_to_rad(ac)))
		var t := Vector3(-sin(deg_to_rad(ac)), 0, cos(deg_to_rad(ac)))
		var z := (t * cos(slope) + Vector3.UP * sin(slope)).normalized()
		var yv := z.cross(radial).normalized()
		var body := StaticBody3D.new()
		body.transform = Transform3D(Basis(radial, yv, z), _polar(mid, ac, hy) - yv * 0.05)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(R_OUT - R_IN + 0.2, 0.1, mid * deg_to_rad(seg) * 1.25)
		cs.shape = bs
		body.add_child(cs)
		add_child(body)
		# the parapet round the well, rising with the stairs
		var pc := _polar(R_IN - 0.09, ac, hy + 0.35)
		box(pc, Vector3(0.18, 1.4, R_IN * deg_to_rad(seg) * 1.15), TILE, true, -ac, "tiles_pool")
		d += seg
	# the landing: 105 degrees, flat, a pool let into its outer half
	var ly := y0 + H
	var la := FLIGHT_STEPS * STEP_DEG
	var pool_r0 := 2.75
	while la < 360.0 - 0.01:
		var ac := la + STEP_DEG * 0.5
		var in_pool := la >= 270.0 - 0.01 and la < 345.0 - 0.01
		if in_pool:
			box(_polar((R_IN + pool_r0) * 0.5, ac, ly - 0.18), Vector3(pool_r0 - R_IN, 0.36, (pool_r0) * deg_to_rad(STEP_DEG) * 1.05), TILE, true, -ac, "tiles_pool")
			box(_polar((pool_r0 + R_OUT) * 0.5, ac, ly - 0.28 - 0.18), Vector3(R_OUT - pool_r0, 0.36, tang), POOL, true, -ac, "tiles_pool")
		else:
			box(_polar(mid, ac, ly - 0.18), Vector3(R_OUT - R_IN, 0.36, tang), TILE, true, -ac, "tiles_pool")
		box(_polar(R_IN - 0.09, ac, ly + 0.35), Vector3(0.18, 1.4, R_IN * deg_to_rad(STEP_DEG) * 1.1), TILE, true, -ac, "tiles_pool")
		la += STEP_DEG
	# the pool's water, and its rim on the walkway side
	_water(ly - 0.07, pool_r0, 270.0, 345.0)
	for e in [270.0, 345.0]:
		box(_polar((pool_r0 + R_OUT) * 0.5, e, ly - 0.14), Vector3(R_OUT - pool_r0, 0.28, 0.06), TILE, false, -e, "tiles_pool")
	# the outer wall: a strip every 15 degrees, with windows cut out of it
	for j in 24:
		var a := j * STEP_DEG + STEP_DEG * 0.5
		var win := _window_at(j)
		var pieces: Array = [[y0, y0 + H]]
		if win.x >= 0.0:
			for kk in [k - 1, k]:          # (the window of the turn below can reach up into this one)
				var wa := _floor_at(kk, a) + win.x
				var wb := _floor_at(kk, a) + win.y
				var next: Array = []
				for pc in pieces:
					if wb <= pc[0] or wa >= pc[1]:
						next.append(pc)
					else:
						if wa > pc[0]:
							next.append([pc[0], wa])
						if wb < pc[1]:
							next.append([wb, pc[1]])
				pieces = next
		for pc in pieces:
			if pc[1] - pc[0] > 0.01:
				box(_polar(R_OUT + 0.15, a, (pc[0] + pc[1]) * 0.5), Vector3(0.3, pc[1] - pc[0], (R_OUT + 0.3) * deg_to_rad(STEP_DEG) * 1.04), TILE, true, -a, "tiles_pool")
	# a number on the landing wall: how many stairs you'll have climbed by here
	var lab := label(_polar(R_OUT - 0.02, 262.0, ly + 1.7), 0.0, "", 0.28, Color(0.35, 0.55, 0.65), false)
	lab.look_at_from_position(lab.position, Vector3(0, lab.position.y, 0), Vector3.UP)
	lab.rotate_object_local(Vector3.UP, PI)
	_labels.append([lab, k])
	var sign := label(_polar(R_OUT - 0.02, 262.0, ly + 1.2), 0.0, "PLEASE CONTINUE.", 0.09, Color(0.45, 0.6, 0.68), false)
	sign.look_at_from_position(sign.position, Vector3(0, sign.position.y, 0), Vector3.UP)
	sign.rotate_object_local(Vector3.UP, PI)
	_update_labels()


func _floor_at(k: int, deg: float) -> float:
	if deg >= FLIGHT_STEPS * STEP_DEG:
		return k * H + H
	return k * H + RISE * (floor(deg / STEP_DEG) + 1.0)


## Which wall strips have a window (and how high, above the floor there): one tall one over each pool, one halfway up the flight.
func _window_at(j: int) -> Vector2:
	if j == 19 or j == 20 or j == 21:
		return Vector2(0.5, 2.9)
	if j == 8 or j == 9:
		return Vector2(0.9, 2.6)
	return Vector2(-1, -1)


func _water(y: float, r0: float, a0: float, a1: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	for i in n:
		var da := lerpf(a0, a1, float(i) / n)
		var db := lerpf(a0, a1, float(i + 1) / n)
		var p := [_polar(r0, da, 0), _polar(R_OUT, da, 0), _polar(R_OUT, db, 0), _polar(r0, db, 0)]
		for q in [[0, 2, 1], [0, 3, 2]]:
			for v in q:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(p[v].x, p[v].z) * 0.5)
				st.add_vertex(p[v])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position.y = y
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/world/water.gdshader" if Settings.quality >= 1 else "res://scripts/world/water_lite.gdshader")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _sky() -> void:
	var env := make_env(Color(0.86, 0.92, 0.98), 0.6)
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://scripts/world/sky.gdshader")
	for kv in [["zenith", Color(0.38, 0.62, 0.95)], ["horizon", Color(0.86, 0.92, 0.98)], ["ground", Color(0.95, 0.96, 0.98)],
			["cloud_light", Color(1.0, 1.0, 1.0)], ["cloud_shadow", Color(0.72, 0.78, 0.86)]]:
		sky_mat.set_shader_parameter(kv[0], kv[1])
	sky_mat.set_shader_parameter("cloud_cover", 0.55)
	sky_mat.set_shader_parameter("cloud_speed", 0.002)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 6.0
	env.fog_depth_end = 15.0
	env.fog_light_color = Color(0.93, 0.96, 1.0)
	env.fog_sky_affect = 0.0
	env.glow_intensity = 0.9
	env.glow_bloom = 0.12
	env.tonemap_exposure = EXPOSURE * 0.6
	environment(env)


func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 25.0
	add_child(sun)
	sun.look_at_from_position(Vector3(10, 4, 6), Vector3.ZERO, Vector3.UP)     # low, in through the windows
	# soft light from under the parapet, all the way round the well
	for k in TURNS:
		for a in [60.0, 180.0, 300.0]:
			omni(_polar(2.6, a, _floor_at(k, a) + 1.8), Color(0.85, 0.95, 1.0), 0.6, 6.0, false)


func on_player_entered(_from_save: bool) -> void:
	_say(0, "...Where is this?", 3.0)
	await get_tree().create_timer(3.5, false).timeout
	if is_inside_tree():
		Game.hud.show_hint("YOU DID NOT FOLLOW PROCEDURE.  CLIMB 1000 STAIRS.", 7.0)


func stairs_climbed() -> int:
	return _best


func _physics_process(_delta: float) -> void:
	var pl := Game.player
	if pl == null or _done:
		return
	# the same turn again: as you climb out of one, you're moved down into the one below (and the reverse)
	var p := pl.global_position
	if p.y > H * 1.5:
		pl.global_position.y -= H
		_loops += 1
		_update_labels()
	elif p.y < -H * 0.5:
		pl.global_position.y += H
		_loops -= 1
		_update_labels()
	var climbed := int(floor((pl.global_position.y + _loops * H) / RISE + 0.5))
	if climbed > _best:
		_best = climbed
		_milestones()
	elif climbed < _best - KICK_BELOW and not Game.in_sequence:
		_done = true
		Game.kick()                   # back down the stairs: no.
		return
	if _best >= GOAL and not _done:
		_done = true
		Game.hud.show_hint("1000.", 3.0)
		Game.on_disobedience_served()


func _update_labels() -> void:
	for e in _labels:
		var n := (int(e[1]) + 1 + _loops) * 18
		(e[0] as Label3D).text = str(n) if n > 0 else ""


func _milestones() -> void:
	var lines := [[18, "One floor. ...How many is a thousand?"], [100, "A hundred."], [250, "Two hundred and fifty. It doesn't change. Nothing changes."],
		[400, "The water's warm. It's always the same warmth."], [500, "Halfway. I think."], [650, "My legs don't hurt. That's worse."],
		[800, "Eight hundred. I'll follow it. I'll follow it next time."], [950, "Nearly. Nearly."]]
	for l in lines:
		if _best >= int(l[0]):
			_say(int(l[0]), String(l[1]), 3.5)


func _say(key: int, text: String, seconds: float) -> void:
	if _said.has(key):
		return
	_said[key] = true
	Game.hud.show_thought(text, seconds)
