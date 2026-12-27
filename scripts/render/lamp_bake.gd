class_name LampBake
extends Node
## Light baking, on LOW and everywhere in the browser (whose renderer lights a thing with four lamps at most). Most lamps never change, yet each one costs something at every pixel it touches, every
## frame. So the graphics chip paints them once: how much light there is, what colour and from where, on a one-metre
## grid around you (lamp_bake.gdshader), and the fast materials read that. However many lamps there are, it costs the
## same. It's painted again as you move along, and when a lamp comes on, goes out or changes. A lamp that won't sit
## still (flickering, swinging, carried) is left to shine for real.
##
## It also ends the old limit of four lamps to a stretch of wall: the map has all of them. And walls stop the light, going by
## the plan of the room (RoomMap): three tenths still gets through, for what would come round off other walls.

const CELL := Vector3(1.0, 1.0, 1.0)
const DIM := Vector3i(96, 14, 96)            # metres (across, up, along) with CELL
const COLS := 4
const BELOW := 4                             # layers under your feet
const STEP := 16.0                           # painted again once you've come this far
const MAX := 160
const LIVELY := 5                            # this many changes in a couple of seconds: shine for real
const MAX_LIVE := 8

static var _works := -1                      # can this device paint one at all? -1: not known yet

var zone: Node3D
var room: RoomMap                            # (walls)
var _room_seen := 0
var _lamps: Array = []                       # [light, last state, changes lately, live, last change (ms), static data]
var _views: Array = []                       # two pictures: one being read, one to paint next
var _mats: Array[ShaderMaterial] = []
var _front := 0
var _dirty := true
var _painting := 0                           # frames until the one being painted is ready
var _origin := Vector3.INF
var _next := {}
var _at := 0
var _live := 0
var _near: Array = []                        # where the lamps on the map being painted are, nearest first


func start(z: Node3D) -> void:
	zone = z
	FastLook.prune()
	if _works == 0:
		set_process(false)
		return
	for l in z.find_children("*", "Light3D", true, false):
		_take(l)
	z.get_tree().node_added.connect(_on_added)
	FastLook.set_lamps({})
	var size := _size()
	for i in 2:
		var v := SubViewport.new()
		v.size = size
		v.use_hdr_2d = true
		v.disable_3d = true
		v.gui_disable_input = true
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var r := ColorRect.new()
		r.size = size
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/render/lamp_bake.gdshader")
		r.material = m
		v.add_child(r)
		add_child(v)
		_views.append(v)
		_mats.append(m)


func _exit_tree() -> void:
	FastLook.set_lamps({})


static func _size() -> Vector2i:
	return Vector2i(DIM.x * COLS, DIM.z * ceili(float(DIM.y) / COLS) * 2)


func _on_added(n: Node) -> void:
	if n is Light3D and zone and zone.is_ancestor_of(n):
		_take.call_deferred(n)


func _take(l: Node) -> void:
	if zone == null or not is_instance_valid(l) or not (l is OmniLight3D or l is SpotLight3D) or not zone.is_ancestor_of(l):
		return
	if l.light_negative or l.light_cull_mask & 1 == 0 or l.light_projector != null or (zone.has_method("_owned_by_creature") and zone._owned_by_creature(l)):
		return
	for e in _lamps:
		if e[0] == l:
			return
	l.light_cull_mask &= ~FastLook.LAYER
	_lamps.append([l, _state(l), 0, false, 0])
	_dirty = true


## Everything about a lamp that shows, in one value to compare.
static func _state(l: Light3D) -> Array:
	if not l.is_inside_tree() or not l.is_visible_in_tree() or l.light_energy <= 0.0:
		return []
	return [l.light_energy, l.light_color, l.global_transform]


func _process(_delta: float) -> void:
	if _painting > 0:
		_painting -= 1
		if _painting == 0:
			if _works < 0 and not _check((_views[1 - _front] as SubViewport).get_texture().get_image()):
				_give_up()
				return
			_front = 1 - _front
			_next["lamp_map"] = (_views[_front] as SubViewport).get_texture()
			_next["lamps"] = true
			FastLook.set_lamps(_next)
	# a third of the lamps each frame
	var now := Time.get_ticks_msec()
	for i in range(_at, _lamps.size(), 3):
		var e: Array = _lamps[i]
		if not is_instance_valid(e[0]):
			if e[3]:
				_live -= 1
			elif not (e[1] as Array).is_empty():
				_dirty = true
			_lamps.remove_at(i)
			break
		var st := _state(e[0])
		if st == e[1]:
			if now - e[4] > 2500:
				e[2] = 0
				if e[3] and now - e[4] > 12000:
					e[3] = false                          # settled down: back onto the map
					_live -= 1
					(e[0] as Light3D).light_cull_mask &= ~FastLook.LAYER
					_dirty = true
			continue
		e[1] = st
		e[4] = now
		e[2] += 1
		if e[3]:
			continue
		_dirty = true
		if e[2] >= LIVELY and _live < MAX_LIVE:
			e[3] = true
			_live += 1
			(e[0] as Light3D).light_cull_mask |= FastLook.LAYER
	_at = (_at + 1) % 3
	if _painting > 0:
		return
	if room and room.painted != _room_seen and not room.plan().is_empty():
		_dirty = true
	var p := _eye()
	if _origin.x == INF or absf(p.x - _origin.x) > STEP or absf(p.z - _origin.z) > STEP or absf(p.y - _origin.y) > 2.0:
		_dirty = true
	if _dirty:
		_paint(p)


## The first map painted this session is looked at: is there light in it, right by a lamp? Not every browser can paint
## the kind of picture it needs, and there it would come out black, and so would the rooms.
func _check(img: Image) -> bool:
	if _near.is_empty():
		return true                       # (nothing in it yet: ask again next time)
	if img == null or img.is_empty():
		_works = 0
		return false
	var lo: Vector3 = _next["lamp_min"]
	var asked := false
	for at: Vector3 in _near.slice(0, 6):
		for dy in [0.0, -1.0, -2.0]:
			var c := Vector3i(((at + Vector3(0, dy, 0) - lo) / CELL).floor())
			if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= DIM.x or c.y >= DIM.y or c.z >= DIM.z:
				continue
			asked = true
			var p := img.get_pixel((c.y % COLS) * DIM.x + c.x, (c.y / COLS) * DIM.z + c.z)
			if maxf(p.r, maxf(p.g, p.b)) > 0.002:
				_works = 1
				return true
	if asked:
		_works = 0
	return not asked


## Every lamp shines for real, as before.
func _give_up() -> void:
	push_warning("LampBake: this device can't paint the light map; lamps shine for real")
	for e in _lamps:
		if is_instance_valid(e[0]):
			(e[0] as Light3D).light_cull_mask |= FastLook.LAYER
	FastLook.set_lamps({})
	zone = null                           # (_on_added: leave new ones alone too)
	set_process(false)


func _eye() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	return cam.global_position if cam else Vector3.ZERO


func _paint(p: Vector3) -> void:
	_dirty = false
	_origin = p.round()
	var lo := (_origin / CELL).floor() * CELL - Vector3(DIM.x * 0.5, BELOW, DIM.z * 0.5) * CELL
	var box := AABB(lo, Vector3(DIM) * CELL)
	var near := []
	for e in _lamps:
		if e[3] or (e[1] as Array).is_empty() or not is_instance_valid(e[0]):
			continue
		var l: Light3D = e[0]
		var rng: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		var at := l.global_position
		var gap := at.clamp(box.position, box.end).distance_to(at)
		if gap < rng:
			near.append([at.distance_to(p) - rng, l, rng, at])
	near.sort_custom(func(a, b): return a[0] < b[0])
	if near.size() > MAX:
		near.resize(MAX)
	_near = near.map(func(n): return n[3])
	var where := []
	var what := []
	var cone := []
	var edge := []
	for n in near:
		var l: Light3D = n[1]
		var c := l.light_color.srgb_to_linear() * l.light_energy
		where.append(Vector4(n[3].x, n[3].y, n[3].z, n[2]))
		if l is SpotLight3D:
			var s := l as SpotLight3D
			var dir := -s.global_basis.z.normalized()
			what.append(Vector4(c.r, c.g, c.b, s.spot_attenuation))
			cone.append(Vector4(dir.x, dir.y, dir.z, cos(deg_to_rad(s.spot_angle))))
			edge.append(s.spot_angle_attenuation)
		else:
			what.append(Vector4(c.r, c.g, c.b, (l as OmniLight3D).omni_attenuation))
			cone.append(Vector4(0, 0, 0, -2))
			edge.append(1.0)
	var size := _size()
	var grid := {"lamp_min": lo, "lamp_cell": CELL, "lamp_dim": Vector3(DIM), "lamp_cols": float(COLS), "lamp_px": Vector2(size), "lamp_half": size.y * 0.5}
	var m := _mats[1 - _front]
	for k in grid:
		m.set_shader_parameter(k, grid[k])
	m.set_shader_parameter("count", near.size())
	var plan: Dictionary = room.plan() if room else {}
	m.set_shader_parameter("room_size", plan.get("room_size", 0.0))
	if not plan.is_empty():
		m.set_shader_parameter("room_map", plan.room_map)
		m.set_shader_parameter("room_min", plan.room_min)
	_room_seen = room.painted if room else 0
	if not near.is_empty():
		m.set_shader_parameter("where", where)
		m.set_shader_parameter("what", what)
		m.set_shader_parameter("cone", cone)
		m.set_shader_parameter("edge", edge)
	(_views[1 - _front] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	_next = grid
	_painting = 2
