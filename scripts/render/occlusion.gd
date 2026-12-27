class_name Occlusion
extends Node
## LOW graphics: occlusion culling. The engine leaves out what's behind the camera; what's behind a wall it draws,
## and then paints the wall over it. (Its own answer to that isn't in the browser version.) This works out what the
## walls hide and leaves it out.
##
## The walls are the boxes the area was built from, seen from above as lines. From your eye, a ring of rays goes out
## in all directions; walls and things are taken nearest first; each wall marks, on every ray it crosses, how much of
## the view up and down it covers. A thing is hidden if every ray toward it is already covered, top to bottom, by
## walls nearer than it is. Done a bit at a time over several frames, for where you're about to be, with everything
## taken as somewhat bigger than it is, so nothing is missing when you come round a corner.

const RAYS := 256
const REACH := 70.0                  # walls further off than this aren't worth asking
const GROW := 0.7                    # metres
const WORK := 130                    # walls and things a frame
const SPLIT := 5.0                   # long walls, in pieces

var zone: Node3D
var hidden := 0
var _wa := PackedVector2Array()      # each wall piece: one end, the other, bottom and top
var _wb := PackedVector2Array()
var _wy := PackedVector2Array()
var _wn := PackedVector2Array()      # the side it's seen from (a thick box's face); zero: both
var _things: Array = []              # GeometryInstance3D
var _boxes: Array[AABB] = []
var _off := PackedByteArray()
var _lo := PackedFloat32Array()
var _hi := PackedFloat32Array()
var _dirs := PackedVector2Array()
var _order: Array = []
var _at := 0
var _eye := Vector3.ZERO
var _last := Vector3.INF
var _done_at := Vector3.INF


## `walls`: [[Transform3D of a unit box], ...] of everything solid and see-through-less.
func start(z: Node3D, walls: Array) -> void:
	zone = z
	for i in RAYS:
		_dirs.append(Vector2.from_angle(TAU * i / RAYS))
	for xf: Transform3D in walls:
		_wall(xf)
	if _wa.size() < 8:
		set_process(false)
		return
	var sunny := z.find_children("*", "DirectionalLight3D", true, false).any(func(l): return l.shadow_enabled)
	var batched := {}
	if z.get("static_batch"):
		for t in z.static_batch._things:
			batched[t] = true
	for n in z.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if batched.has(g) or g is CPUParticles3D or g is GPUParticles3D or (g is MeshInstance3D and (g as MeshInstance3D).skin != null):
			continue
		if sunny and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue                  # (hidden, it would lose its shadow, which may not be)
		if not g.is_visible_in_tree() or _moves(g):
			continue
		var b := g.global_transform * g.get_aabb()
		if b.size.x > 60.0 and b.size.z > 60.0:
			continue
		_things.append(g)
		_boxes.append(b.grow(GROW))
		_off.append(0)


func _moves(n: Node) -> bool:
	var c := n
	while c != null and c != zone:
		if c is Mannequin or c is Human or c is AnimatableBody3D or c is RigidBody3D or c is CharacterBody3D or c.is_in_group("always_drawn"):
			return true
		if c.get_script() != null and (c.is_processing() or c.is_physics_processing()) and c != zone.get("static_batch"):
			return true
		c = c.get_parent()
	return false


func _wall(xf: Transform3D) -> void:
	var up := xf.basis.y
	if absf(up.normalized().y) < 0.999:
		return
	var h := up.length()
	if h < 2.0:
		return
	var y := Vector2(xf.origin.y - h * 0.5, xf.origin.y + h * 0.5)
	var c := Vector2(xf.origin.x, xf.origin.z)
	var a := Vector2(xf.basis.x.x, xf.basis.x.z)
	var b := Vector2(xf.basis.z.x, xf.basis.z.z)
	if a.length() < b.length():
		var t := a
		a = b
		b = t
	if a.length() < 1.2:
		return
	if b.length() < 1.2:
		_piece(c - a * 0.5, c + a * 0.5, y, Vector2.ZERO)       # thin: the line through its middle
	else:
		for s in [1.0, -1.0]:
			_piece(c - a * 0.5 + b * 0.5 * s, c + a * 0.5 + b * 0.5 * s, y, b.normalized() * s)
			_piece(c - b * 0.5 + a * 0.5 * s, c + b * 0.5 + a * 0.5 * s, y, a.normalized() * s)


func _piece(p: Vector2, q: Vector2, y: Vector2, n: Vector2) -> void:
	var k := ceili(p.distance_to(q) / SPLIT)
	for i in k:
		_wa.append(p.lerp(q, float(i) / k))
		_wb.append(p.lerp(q, float(i + 1) / k))
		_wy.append(y)
		_wn.append(n)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _at >= _order.size():
		var p := cam.global_position
		if _done_at.x != INF and p.distance_to(_done_at) < 0.12:
			_last = p
			return
		var v := (p - _last) / maxf(delta, 0.001) if _last.x != INF else Vector3.ZERO
		_begin(p + v.limit_length(8.0) * 0.12)
		_done_at = p
		_last = p
		return
	_last = cam.global_position
	var to := mini(_at + WORK, _order.size())
	while _at < to:
		var k: int = _order[_at][1]
		if k >= 0:
			_cover(k)
		else:
			_test(-k - 1)
		_at += 1


## Put the walls and things in order, nearest first (a wall counts from its far end, a thing from its near side).
func _begin(p: Vector3) -> void:
	_eye = p
	var e := Vector2(p.x, p.z)
	_lo.resize(RAYS)
	_hi.resize(RAYS)
	_lo.fill(0.0)
	_hi.fill(0.0)
	_order = []
	for i in _wa.size():
		var d := maxf(e.distance_squared_to(_wa[i]), e.distance_squared_to(_wb[i]))
		if d < REACH * REACH and (_wn[i] == Vector2.ZERO or (e - _wa[i]).dot(_wn[i]) > 0.0):
			_order.append([sqrt(d), i])
	for i in _things.size():
		var b := _boxes[i]
		var dx := maxf(maxf(b.position.x - e.x, e.x - b.end.x), 0.0)
		var dz := maxf(maxf(b.position.z - e.y, e.y - b.end.z), 0.0)
		var d := sqrt(dx * dx + dz * dz)
		if d < 0.5:
			_show(i)
		else:
			_order.append([d, -i - 1])
	_order.sort()
	_at = 0


func _cover(i: int) -> void:
	var a := _wa[i] - Vector2(_eye.x, _eye.z)
	var b := _wb[i] - Vector2(_eye.x, _eye.z)
	var turn := a.angle_to(b)
	if turn < 0.0:
		var t := a
		a = b
		b = t
		turn = -turn
	var from := a.angle() / TAU * RAYS
	var r0 := ceili(from)
	var r1 := floori(from + turn / TAU * RAYS)
	var along := b - a
	var num := a.cross(along)
	var y0 := _wy[i].x - _eye.y
	var y1 := _wy[i].y - _eye.y
	for r in range(r0, r1 + 1):
		var k := posmod(r, RAYS)
		var den := _dirs[k].cross(along)
		if absf(den) < 1e-6:
			continue
		var t := num / den
		if t < 0.05:
			continue
		var lo := y0 / t
		var hi := y1 / t
		if hi >= _lo[k] and lo <= _hi[k] and _hi[k] > _lo[k]:
			_lo[k] = minf(lo, _lo[k])
			_hi[k] = maxf(hi, _hi[k])
		elif hi - lo > _hi[k] - _lo[k]:
			_lo[k] = lo
			_hi[k] = hi


func _test(i: int) -> void:
	var g = _things[i]
	if not is_instance_valid(g):
		return
	var b := _boxes[i]
	var near: float = _order[_at][0]
	var x0 := b.position.x - _eye.x
	var x1 := b.end.x - _eye.x
	var z0 := b.position.z - _eye.z
	var z1 := b.end.z - _eye.z
	var far := sqrt(pow(maxf(absf(x0), absf(x1)), 2.0) + pow(maxf(absf(z0), absf(z1)), 2.0))
	var top := b.end.y - _eye.y
	var bottom := b.position.y - _eye.y
	var hi := top / (near if top > 0.0 else far)
	var lo := bottom / (near if bottom < 0.0 else far)
	# the rays toward it: between the outermost of its corners, seen from here
	var mid := Vector2(x0 + x1, z0 + z1)
	var m := mid.angle()
	var l := 0.0
	var h := 0.0
	for c in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z1)]:
		var d := mid.angle_to(c)
		l = minf(l, d)
		h = maxf(h, d)
	var r0 := floori((m + l) / TAU * RAYS)
	var r1 := ceili((m + h) / TAU * RAYS)
	for r in range(r0, r1 + 1):
		var k := posmod(r, RAYS)
		if _lo[k] > lo or _hi[k] < hi:
			_show(i)
			return
	if not _off[i]:
		_off[i] = 1
		hidden += 1
		RenderingServer.instance_set_visible((g as GeometryInstance3D).get_instance(), false)


func _show(i: int) -> void:
	if _off[i]:
		_off[i] = 0
		hidden -= 1
		var g = _things[i]
		if is_instance_valid(g):
			RenderingServer.instance_set_visible((g as GeometryInstance3D).get_instance(), (g as GeometryInstance3D).is_visible_in_tree())
