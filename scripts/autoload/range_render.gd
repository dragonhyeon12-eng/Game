extends Node
## Draw distance: range-based rendering, for slow devices.
##
## Past the draw distance, things stop being drawn: every mesh, sign and particle in the area gets a visibility
## range of (draw distance + its own size), lamps fade out (each lamp is another pass over everything it touches),
## and the fog thickens just enough to hide where the world stops (about three-quarters fog at the edge).
## What's left: anything big (ground, terrain, the long walls, a whole skyline - they're few draws and they're the
## shape of the place), anything with a will of its own (the Observer, the stalker, the leviathan), things that glow
## (they're drawn twice as far), and areas that ask not to be cut (THE DESTINATION and the fall: they're vistas).
##
## Settings.draw_distance: 0 AUTO, 1 NEAR, 2 MEDIUM, 3 FAR, 4 FULL (off). AUTO watches the frame rate: when it
## drops, the world draws in closer; when there's room to spare, it goes back out, all the way to FULL.

const PRESETS := [0.0, 45.0, 80.0, 140.0, INF]      # metres, by setting (AUTO's is worked out)
const NAMES := ["AUTO", "NEAR", "MEDIUM", "FAR", "FULL"]
const AUTO_MIN := 35.0
const AUTO_MAX := 220.0          # past this, AUTO stops cutting at all
const FOG_K := 1.4               # fog at least 1 - e^-1.4 (75%) thick at the draw distance
const SLOW_FPS := 26.0
const FAST_FPS := 50.0
const WINDOW := 2.0              # seconds per frame-rate reading

var distance := INF              # what's in force now (INF: everything drawn)
var _zone: Node
var _items: Array = []           # [GeometryInstance3D, its own range end, radius, glows]
var _lights: Array = []          # [Light3D, fade on, fade begin, fade length, light range]
var _pending: Array = []
var _fog := {}                   # Environment -> [the area's own density, what we last wrote]
var _settle := 0.0
var _win_t := 0
var _win_frames := 0
var _fast := 0
var _headless := false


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
	_settle = 4.0                # (loading hitches aren't the device being slow)
	_win_frames = 0
	_win_t = Time.get_ticks_msec()
	distance = target() if _cuttable() else INF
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
		_apply_all()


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
	var glows := false
	if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
		glows = Zone._glows(g as MeshInstance3D)
	elif g is Label3D:
		glows = not (g as Label3D).shaded
	var e := [g, g.visibility_range_end, box.size.length() * 0.5, glows]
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


func _apply_item(e: Array) -> void:
	var g: GeometryInstance3D = e[0]
	if not is_instance_valid(g):
		return
	var own: float = e[1]
	var r: float = e[2]
	if is_inf(distance) or r * 2.0 > distance * 0.75:
		g.visibility_range_end = own                  # big things stay: they're the shape of the place
		return
	var end := distance * (2.0 if e[3] else 1.0) + r
	g.visibility_range_end = end if own <= 0.0 else minf(own, end)
	if g.visibility_range_end_margin <= 0.0:
		g.visibility_range_end_margin = 2.0


func _apply_light(e: Array) -> void:
	var l: Light3D = e[0]
	if not is_instance_valid(l):
		return
	if is_inf(distance) or float(e[4]) > distance * 0.6:
		l.distance_fade_enabled = e[1]
		l.distance_fade_begin = e[2]
		l.distance_fade_length = e[3]
		return
	var begin := distance * 0.8
	if e[1]:
		begin = minf(begin, float(e[2]))
	l.distance_fade_enabled = true
	l.distance_fade_begin = begin
	l.distance_fade_length = maxf(distance * 0.15, 4.0)


func _apply_all() -> void:
	for e in _items:
		_apply_item(e)
	for e in _lights:
		_apply_light(e)


## Thicken the fog of whatever environment is showing, so the edge of the world is lost in it. (Areas that change
## their own fog as you go are followed: their value is the floor, ours only ever raises it.)
func _keep_fog() -> void:
	var vp := get_viewport()
	if vp == null or vp.world_3d == null:
		return
	var envs: Array = [vp.world_3d.environment]
	var cam := vp.get_camera_3d()
	if cam and cam.environment:
		envs.append(cam.environment)
	var floor_d := 0.0 if is_inf(distance) else FOG_K / distance
	for env in envs:
		var e := env as Environment
		if e == null or not e.fog_enabled:
			continue
		var st: Array = _fog.get(e, [])
		if st.is_empty() or not is_equal_approx(e.fog_density, float(st[1])):
			st = [e.fog_density, e.fog_density]          # (the area set its own)
		var want := maxf(float(st[0]), floor_d)
		if not is_equal_approx(e.fog_density, want):
			e.fog_density = want
		st[1] = e.fog_density
		_fog[e] = st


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


## AUTO: one reading of the frame rate every couple of seconds of play. One slow reading draws the world in by a
## quarter; three quick ones in a row let it out by a quarter.
func _adapt(delta: float) -> void:
	if _headless or roundi(Settings.draw_distance) != 0 or not _cuttable():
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
	var d := distance
	if fps < SLOW_FPS:
		_fast = 0
		d = maxf(AUTO_MIN, (AUTO_MAX if is_inf(d) else d) * 0.75)
	elif fps > FAST_FPS and not is_inf(d):
		_fast += 1
		if _fast >= 3:
			_fast = 0
			d = d * 1.25
			if d >= AUTO_MAX:
				d = INF
	else:
		_fast = 0
	if d != distance:
		Settings.auto_distance = AUTO_MAX if is_inf(d) else d
		Settings.save_settings()
		_settle = 1.0            # (re-cutting costs a frame; don't read it as slowness)
		_refresh()
