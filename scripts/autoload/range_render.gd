extends Node
## Draw distance: range-based rendering, for slow devices.
##
## The fog closes in at the draw distance, and anything lying wholly beyond the point where the fog is solid isn't
## drawn: every mesh, batch, sign and particle in the area gets a visibility range of (that distance + its own
## radius), so it goes only once all of it is past the edge - which makes the cut invisible, even for whole
## buildings. Lamps fade out there too (each lamp is another pass over everything it touches).
##
## The fog, by area:
##   light haze (THE CITY, OPEN SPACE, ABOVE...)  depth fog instead: clear close up, closing in to solid at the edge
##   already thick (BLACKOUT, the abyss...)       their own fog, at most a little thicker; the cut is where it's ~97%
##   none at all                                  depth fog in the colour of the background (or of the sky)
## Never cut: the things with a will of their own (the Observer, the stalker, the leviathan), and the areas that are
## vistas (THE DESTINATION, the fall).
##
## Settings.draw_distance: 0 AUTO, 1 NEAR, 2 MEDIUM, 3 FAR, 4 FULL (off). AUTO watches the frame rate: when it
## drops, the world draws in closer; when there's room to spare, it goes back out, all the way to FULL.

const PRESETS := [0.0, 45.0, 80.0, 140.0, INF]      # metres, by setting (AUTO's is worked out)
const NAMES := ["AUTO", "NEAR", "MEDIUM", "FAR", "FULL"]
const AUTO_MIN := 35.0
const AUTO_MAX := 220.0          # past this, AUTO stops cutting at all
const THICK := 1.5               # an area's own fog counts as thick enough when density x distance is at least this
const THICKEN := 2.2             # ...and is raised to this (89% at the distance) if it's less
const SOLID := 3.5               # ...and things are cut where it reaches 97%
const CURVE := 2.5               # depth fog's ease: 2% a third of the way out, 18% halfway, solid at the edge
const SLOW_FPS := 26.0
const FAST_FPS := 50.0
const SOFTEN_FPS := 42.0         # LOW: under this, the picture gives up some sharpness
const RES_STEP := 0.86
const RES_LOW := 0.5             # ...down to half of what the settings say
const NEAR_ENOUGH := 60.0        # metres: drawn in closer than this, the distance comes back before the sharpness
const WINDOW := 2.0              # seconds per frame-rate reading
const FOG_KEYS := ["fog_enabled", "fog_mode", "fog_density", "fog_depth_begin", "fog_depth_end", "fog_depth_curve",
	"fog_light_color", "fog_sky_affect", "fog_aerial_perspective"]

var distance := INF              # the draw distance in force (INF: everything drawn)
var cull := INF                  # where things are cut: the distance, or further where an area's own fog is thinner
var _zone: Node
var _items: Array = []           # [GeometryInstance3D, its own range end, radius]
var _lights: Array = []          # [Light3D, fade on, fade begin, fade length, light range]
var _pending: Array = []
var _fog := {}                   # Environment -> {base: the area's own fog, wrote: what it was after we'd been}
var _settle := 0.0
var _win_t := 0
var _win_frames := 0
var _fast := 0
var _headless := false
var _trial_fps := 0.0            # the reading before the picture was last softened (0: no trial on)
var _trial_res := 1.0
var _res_stuck := false          # softening it didn't help in this area
var _res_top := 1.0              # ...and past this it was too slow again
var _raised := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000      # after everything else: areas that set their own fog each frame have had their say
	_headless = DisplayServer.get_name() == "headless"
	get_tree().node_added.connect(_on_node_added)
	Settings.changed.connect(_refresh)


## The distance a setting means (AUTO: where it has got to).
func target() -> float:
	var s := clampi(roundi(Settings.draw_distance), 0, PRESETS.size() - 1)
	if s != 0:
		return PRESETS[s]
	var a: float = Settings.auto_distance
	if a <= 0.0:
		# first run: a guess by device, then the frame rate decides
		a = (60.0 if DisplayServer.is_touchscreen_available() else 100.0) if OS.has_feature("web") else INF
	return INF if a >= AUTO_MAX else maxf(a, AUTO_MIN)


## For the settings row: "AUTO (80 m)", "NEAR (45 m)", "FULL".
func label() -> String:
	var s := clampi(roundi(Settings.draw_distance), 0, PRESETS.size() - 1)
	var d := target()
	var m := "ALL" if is_inf(d) else "%d m" % roundi(d)
	return NAMES[s] if s == 4 else "%s (%s)" % [NAMES[s], m]


## A new area has been built: take stock of everything in it and cut it to the distance.
func on_zone(z: Node) -> void:
	_zone = z
	_items.clear()
	_lights.clear()
	_pending.clear()
	_fog.clear()
	_trial_fps = 0.0
	_res_stuck = false
	_res_top = 1.0
	_raised = false
	_settle = 4.0                # (loading hitches aren't the device being slow)
	_win_frames = 0
	_win_t = Time.get_ticks_msec()
	distance = target() if _cuttable() else INF
	cull = distance
	for n in z.find_children("*", "GeometryInstance3D", true, false):
		_register(n)
	for n in z.find_children("*", "Light3D", true, false):
		_register_light(n)


func _cuttable() -> bool:
	return _zone != null and is_instance_valid(_zone) and (not _zone.has_method("range_limited") or _zone.range_limited())


func _refresh() -> void:
	var d := target() if _cuttable() else INF
	if d != distance:
		distance = d
		cull = d
		_apply_all()
		_keep_fog()


func _on_node_added(n: Node) -> void:
	if _zone != null and (n is GeometryInstance3D or n is Light3D):
		_pending.append(n)


func _creature(n: Node) -> bool:
	var c := n
	while c != null and c != _zone:
		if c is Observer or c is Stalker or c is Leviathan or c.is_in_group("always_drawn"):
			return true
		c = c.get_parent()
	return false


func _register(n: Node) -> void:
	var g := n as GeometryInstance3D
	if g == null or g.has_meta("rr") or not g.is_inside_tree():
		return
	g.set_meta("rr", true)
	if _creature(g):
		return
	var box := g.global_transform * g.get_aabb()
	var e := [g, g.visibility_range_end, box.size.length() * 0.5]
	_items.append(e)
	_apply_item(e)


func _register_light(n: Node) -> void:
	var l := n as Light3D
	if l == null or l is DirectionalLight3D or l.has_meta("rr") or not l.is_inside_tree():
		return
	l.set_meta("rr", true)
	if _creature(l):
		return
	var rng := 0.0
	if l is OmniLight3D:
		rng = (l as OmniLight3D).omni_range
	elif l is SpotLight3D:
		rng = (l as SpotLight3D).spot_range
	var e := [l, l.distance_fade_enabled, l.distance_fade_begin, l.distance_fade_length, rng]
	_lights.append(e)
	_apply_light(e)


## (The engine measures a visibility range to the middle of a thing's bounds: past cull + radius, all of it is.)
func _apply_item(e: Array) -> void:
	var g: GeometryInstance3D = e[0]
	if not is_instance_valid(g):
		return
	var own: float = e[1]
	if is_inf(cull):
		g.visibility_range_end = own
		return
	var end := cull + float(e[2])
	g.visibility_range_end = end if own <= 0.0 else minf(own, end)
	if g.visibility_range_end_margin <= 0.0:
		g.visibility_range_end_margin = 2.0


func _apply_light(e: Array) -> void:
	var l: Light3D = e[0]
	if not is_instance_valid(l):
		return
	if is_inf(cull) or float(e[4]) > cull * 0.6:
		l.distance_fade_enabled = e[1]
		l.distance_fade_begin = e[2]
		l.distance_fade_length = e[3]
		return
	var begin := cull * 0.8
	if e[1]:
		begin = minf(begin, float(e[2]))
	l.distance_fade_enabled = true
	l.distance_fade_begin = begin
	l.distance_fade_length = maxf(cull * 0.15, 4.0)


func _apply_all() -> void:
	for e in _items:
		_apply_item(e)
	for e in _lights:
		_apply_light(e)


# ------------------------------------------------------------------ the fog

func _active_env() -> Environment:
	var vp := get_viewport()
	if vp == null:
		return null
	var cam := vp.get_camera_3d()
	if cam and cam.environment:
		return cam.environment
	return vp.world_3d.environment if vp.world_3d else null


func _snapshot(e: Environment) -> Dictionary:
	var d := {}
	for k in FOG_KEYS:
		d[k] = e.get(k)
	return d


## What the fog should be at this distance, given the area's own; and where that puts the cut.
func _wanted(base: Dictionary, e: Environment) -> Array:
	if is_inf(distance):
		return [base, INF]
	var w := base.duplicate()
	if base.fog_enabled and base.fog_mode == Environment.FOG_MODE_EXPONENTIAL and base.fog_density * distance >= THICK:
		w.fog_density = maxf(base.fog_density, THICKEN / distance)
		return [w, minf(SOLID / w.fog_density, distance * 1.6)]
	if base.fog_enabled and base.fog_mode == Environment.FOG_MODE_DEPTH:
		var end: float = base.fog_depth_end
		w.fog_depth_end = distance if end <= 0.0 else minf(end, distance)
		w.fog_depth_begin = minf(base.fog_depth_begin, w.fog_depth_end * 0.5)
		w.fog_density = 1.0
		return [w, distance]
	w.fog_enabled = true
	w.fog_mode = Environment.FOG_MODE_DEPTH
	w.fog_depth_begin = 0.0
	w.fog_depth_end = distance
	w.fog_depth_curve = CURVE
	w.fog_density = 1.0
	if not base.fog_enabled:
		w.fog_sky_affect = 0.0
		match e.background_mode:
			Environment.BG_COLOR:
				w.fog_light_color = e.background_color
				w.fog_aerial_perspective = 0.0
			Environment.BG_CLEAR_COLOR:
				w.fog_light_color = RenderingServer.get_default_clear_color()
				w.fog_aerial_perspective = 0.0
			_:
				w.fog_aerial_perspective = 1.0       # (the colour of the sky behind)
	return [w, distance]


## Each frame: whatever environment is showing gets the fog it needs. An area that changes its own fog as you go
## (the park thickens toward the far end; the Backrooms go red) is followed - what it sets is the new base.
func _keep_fog() -> void:
	var e := _active_env()
	if e == null:
		return
	var now := _snapshot(e)
	var st: Dictionary = _fog.get(e, {})
	if st.is_empty():
		st = {"base": now, "wrote": now}
	elif now != st.wrote:
		for k in FOG_KEYS:
			if now[k] != st.wrote[k]:
				st.base[k] = now[k]
	var r := _wanted(st.base, e)
	var w: Dictionary = r[0]
	for k in FOG_KEYS:
		if e.get(k) != w[k]:
			e.set(k, w[k])
	st.wrote = _snapshot(e)
	_fog[e] = st
	var c: float = r[1]
	if (is_inf(c) != is_inf(cull)) or (not is_inf(c) and absf(c - cull) > 1.0):
		cull = c
		_apply_all()


func _process(delta: float) -> void:
	if _zone != null and not is_instance_valid(_zone):
		_zone = null
	if _zone == null:
		return
	if not _pending.is_empty():
		var p := _pending
		_pending = []
		for n in p:
			if is_instance_valid(n) and _zone.is_ancestor_of(n):
				if n is Light3D:
					_register_light(n)
				else:
					_register(n)
	_keep_fog()
	_adapt(delta)


## AUTO: one reading of the frame rate every couple of seconds of play. On LOW a slow reading first softens the
## picture a little (Settings.auto_res) - if the graphics chip was the trouble, that's the cure that shows least. If
## the next reading is no better it wasn't, and the sharpness is put back. After that the world draws in by a
## quarter. Three quick readings in a row undo one step.
func _adapt(delta: float) -> void:
	var reach := roundi(Settings.draw_distance) == 0 and _cuttable()
	var sharp: bool = Settings.auto_resolution and Settings.quality < 1.0
	if _headless or not (reach or sharp):
		return
	if Game.mode != "game" or get_tree().paused or Game.title_preview or Game.in_sequence:
		_settle = maxf(_settle, 1.0)
		return
	if _settle > 0.0:
		_settle -= delta
		_win_frames = 0
		_win_t = Time.get_ticks_msec()
		return
	_win_frames += 1
	var secs := (Time.get_ticks_msec() - _win_t) / 1000.0
	if secs < WINDOW:
		return
	var fps := _win_frames / secs
	_win_frames = 0
	_win_t = Time.get_ticks_msec()
	_reading(fps, reach, sharp)


func _reading(fps: float, reach: bool, sharp: bool) -> void:
	var d := distance
	var res: float = Settings.auto_res
	if _trial_fps > 0.0:
		if fps < _trial_fps * 1.06:      # softer, and no faster: that's not where the time goes
			res = _trial_res
			_res_stuck = true
		_trial_fps = 0.0
	if fps < SLOW_FPS or (sharp and not _res_stuck and fps < SOFTEN_FPS):
		_fast = 0
		if _raised:                      # (it had only just been sharpened: too far)
			_res_top = res * RES_STEP
		_raised = false
		if sharp and not _res_stuck and res > RES_LOW + 0.01:
			_trial_fps = fps
			_trial_res = res
			res = maxf(RES_LOW, res * RES_STEP)
		elif reach and fps < SLOW_FPS:
			d = maxf(AUTO_MIN, (AUTO_MAX if is_inf(d) else d) * 0.75)
	elif fps > FAST_FPS:
		_fast += 1
		if _fast >= 3:
			_fast = 0
			_raised = false
			if reach and d < NEAR_ENOUGH:
				d *= 1.25
			elif sharp and res < _res_top - 0.01:
				res = minf(_res_top, res / RES_STEP)
				_raised = true
			elif reach and not is_inf(d):
				d *= 1.25
			if d >= AUTO_MAX:
				d = INF
	else:
		_fast = 0
		_raised = false
	var moved := false
	if not is_equal_approx(res, Settings.auto_res):
		Settings.auto_res = res
		Settings.apply_resolution()
		moved = true
	if d != distance:
		Settings.auto_distance = AUTO_MAX if is_inf(d) else d
		_refresh()
		moved = true
	if moved:
		Settings.save_settings()
		_settle = 1.0            # (re-cutting costs a frame; don't read it as slowness)
