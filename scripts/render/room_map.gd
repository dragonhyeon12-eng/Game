class_name RoomMap
extends Node
## A plan of the storey you're on, from above, painted as you move about (room_map.gdshaderinc says what's in it).
## Every solid surface reads it (look.gdshaderinc) for the shade in corners, along the skirting and under furniture, for
## the dirt that gathers there, and for the lamps reflected in a polished floor. One small picture, painted once every
## dozen metres: nothing per frame, and no extra draw calls. It works the same in the browser and on a desktop.
##
## It's a plan, so it only knows upright walls and what's level. A sloping ceiling counts as the box round it.

const SIZE := 64.0                   # metres across
const PX := 512
const STEP := 14.0                   # painted again once you've come this far from its middle
const UNIT := 0.05                   # metres to one step of a height (8 bits: 0..12.7 m up, 6.4 m down)
const LAMP_FULL := 4.0               # a lamp this bright is as bright as the picture gets

var zone: Zone
var _flat: Array = []                # everything solid: [min, max, kind, turned box or null]
var _lamps: Array = []               # [min, max, colour, the mesh, the light by it, how bright it was painted]
var _views: Array[SubViewport] = []
var _mats: Array[ShaderMaterial] = []
var _imgs := {}                      # name -> [Image, ImageTexture]
var _middle := Vector3.INF
var _lamps_dirty := false
var _at := 0
var _params := {}
var painted := 0                     # how many times (LampBake follows)
var _since := 0
enum {WALL, STUFF}


func start(z: Zone, boxes: Array) -> void:
	zone = z
	for b: Transform3D in boxes:
		_add_box(b)
	_gather()
	for i in 2:                      # (the second reads the first: a child is drawn before its parent)
		var v := SubViewport.new()
		v.size = Vector2i(PX * 2, PX * 2)
		v.disable_3d = true
		v.gui_disable_input = true
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var r := ColorRect.new()
		r.size = v.size
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/render/room_paint.gdshader")
		r.material = m
		v.add_child(r)
		_views.append(v)
		_mats.append(m)
	add_child(_views[1])
	_views[1].add_child(_views[0])
	_mats[1].set_shader_parameter("down", true)
	_mats[1].set_shader_parameter("across", _views[0].get_texture())
	for n in ["walls", "floors", "ceilings", "stuff", "lamps"]:
		var img := Image.create(PX, PX, false, Image.FORMAT_RGB8 if n == "lamps" else Image.FORMAT_L8)
		var t := ImageTexture.create_from_image(img)
		_imgs[n] = [img, t]
		_mats[0].set_shader_parameter(n, t)


func _exit_tree() -> void:
	FastLook.set_params({"room_size": 0.0})


func _add_box(xf: Transform3D) -> void:
	var b := xf * AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	_flat.append([b.position, b.end, WALL, null if Zone._aligned(xf.basis) else xf])


## Whatever isn't one of the zone's own built boxes: single boxes count as walls and floors too, models as furniture; glowing
## things overhead as lamps, each with the light that belongs to it.
func _gather() -> void:
	var lights: Array = []
	for l in zone.find_children("*", "Light3D", true, false):
		if (l is OmniLight3D or l is SpotLight3D) and not zone._owned_by_creature(l):
			lights.append(l)
	for n in zone.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin != null or not mi.is_visible_in_tree() or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var box := mi.global_transform * mi.get_aabb()
		var glow := _glow(mi)
		if glow.a > 0.0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF         # (or its own light would be shut inside it)
			if box.size.y < 0.45 and box.size.x < 4.0 and box.size.z < 4.0 and maxf(box.size.x, box.size.z) > 0.12:
				_lamps.append([box.position, box.end, glow, mi, _beside(lights, box), -1.0])
			continue
		if box.size.y > 60.0 or box.size.x > 400.0:
			continue
		var mat: Material = mi.material_override if mi.material_override else mi.get_active_material(0)
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if zone._owned_by_creature(mi):
			continue
		if mi.mesh is BoxMesh:
			_add_box(mi.global_transform)
		elif box.size.x < 6.0 and box.size.z < 6.0:
			_flat.append([box.position, box.end, STUFF, null])
	for n in zone.find_children("*", "MultiMeshInstance3D", true, false):       # (things placed by the hundred)
		var mm := (n as MultiMeshInstance3D).multimesh
		if n.get_parent() is StaticBatch or mm == null or mm.mesh == null or mm.mesh is PrimitiveMesh or not n.is_visible_in_tree():
			continue
		var size := mm.mesh.get_aabb().size
		var glow := _mesh_glow(mm.mesh)
		if glow.a == 0.0 and (size.x > 6.0 or size.z > 6.0 or size.length() < 0.5 or mm.instance_count > 200):
			continue
		for i in mm.instance_count:
			var box := (n as Node3D).global_transform * mm.get_instance_transform(i) * mm.mesh.get_aabb()
			if glow.a == 0.0:
				_flat.append([box.position, box.end, STUFF, null])
			elif box.size.y < 0.45 and box.size.x < 4.0 and box.size.z < 4.0:
				_lamps.append([box.position, box.end, glow, null, _beside(lights, box), -1.0])
	# a light with nothing glowing by it still shows in the floor
	var taken := {}
	for e in _lamps:
		if e[4]:
			taken[e[4]] = true
	for l in lights:
		if not taken.has(l):
			var p: Vector3 = l.global_position
			_lamps.append([p - Vector3(0.16, 0.05, 0.16), p + Vector3(0.16, 0.05, 0.16), Color(0, 0, 0, 0), null, l, -1.0])


## What a mesh glows with (alpha 0: it doesn't).
static func _glow(mi: MeshInstance3D) -> Color:
	if mi.material_override:
		return _brightest([mi.material_override])
	var ms := []
	for i in mi.mesh.get_surface_count():
		ms.append(mi.get_active_material(i))
	return _brightest(ms)


static func _mesh_glow(mesh: Mesh) -> Color:
	var ms := []
	for i in mesh.get_surface_count():
		ms.append(mesh.surface_get_material(i))
	return _brightest(ms)


static func _brightest(ms: Array) -> Color:
	var best := Color(0, 0, 0, 0)
	for x in ms:
		var m := x as BaseMaterial3D
		if m == null:
			continue
		var c := Color(0, 0, 0, 0)
		if m.emission_enabled and m.emission_energy_multiplier > 0.05:
			c = m.emission * m.emission_energy_multiplier
		elif m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			c = m.albedo_color
		if c.get_luminance() > maxf(best.get_luminance(), 0.15):
			best = Color(c.r, c.g, c.b, 1.0)
	return best


static func _beside(lights: Array, box: AABB) -> Light3D:
	var best: Light3D = null
	var far := 1.3
	for l: Light3D in lights:
		var p := l.global_position
		var d := p.clamp(box.position, box.end).distance_to(p)
		if d < far:
			far = d
			best = l
	return best


## How brightly a lamp shines now, 0..1 of what the picture can hold.
static func _bright(e: Array) -> float:
	var on := 1.0
	if e[3] != null:
		if not is_instance_valid(e[3]) or not (e[3] as Node3D).is_visible_in_tree():
			return 0.0
		var c := _glow(e[3])
		on = maxf(c.r, maxf(c.g, c.b)) / LAMP_FULL
	elif e[2].a > 0.0:
		on = maxf(e[2].r, maxf(e[2].g, e[2].b)) / LAMP_FULL
	if e[4] != null:
		if not is_instance_valid(e[4]):
			return 0.0
		var l := e[4] as Light3D
		if not l.is_visible_in_tree() or l.light_energy <= 0.01:
			return 0.0 if e[3] == null else on * 0.5
		if e[3] == null and e[2].a == 0.0:
			on = l.light_energy * 0.7 / LAMP_FULL
	return clampf(on, 0.0, 1.0)


## The plan as it stands ({}: still being painted).
func plan() -> Dictionary:
	return _params if _since > 2 else {}


func _process(_delta: float) -> void:
	_since += 1
	var eye := _feet()
	if _middle.x == INF or absf(eye.x - _middle.x) > STEP or absf(eye.z - _middle.z) > STEP or absf(eye.y - _middle.y) > 1.1:
		_paint(eye)
		return
	# the lamps, a few a frame: one that's changed is painted again
	for k in mini(4, _lamps.size()):
		_at = (_at + 1) % _lamps.size()
		var e: Array = _lamps[_at]
		if e[5] >= 0.0 and absf(_bright(e) - e[5]) > 0.08:
			_lamps_dirty = true
	if _lamps_dirty and Engine.get_process_frames() % 6 == 0:
		_paint_lamps()
		_go()


## The floor you're standing on (jumping doesn't change it).
func _feet() -> Vector3:
	var p := Vector3.ZERO
	if Game.player and Game.player.is_inside_tree():
		p = Game.player.global_position
		if _middle.x != INF and not Game.player.is_on_floor() and absf(p.y - _middle.y) < 2.4:
			p.y = _middle.y
	else:
		var cam := get_viewport().get_camera_3d()
		if cam:
			p = cam.global_position - Vector3(0, 1.6, 0)
	return p


func _rect(lo: Vector3, hi: Vector3) -> Rect2i:
	var s := PX / SIZE
	var x0 := roundi((lo.x - _middle.x + SIZE * 0.5) * s)
	var z0 := roundi((lo.z - _middle.z + SIZE * 0.5) * s)
	return Rect2i(x0, z0, maxi(roundi((hi.x - _middle.x + SIZE * 0.5) * s) - x0, 1), maxi(roundi((hi.z - _middle.z + SIZE * 0.5) * s) - z0, 1))


func _paint(eye: Vector3) -> void:
	_middle = Vector3(snappedf(eye.x, SIZE / PX), eye.y, snappedf(eye.z, SIZE / PX))
	var y := _middle.y
	var half := SIZE * 0.5
	var tops := []
	var roofs := []
	for n in ["walls", "floors", "ceilings", "stuff"]:
		(_imgs[n][0] as Image).fill(Color.BLACK)
	for e in _flat:
		var lo: Vector3 = e[0]
		var hi: Vector3 = e[1]
		if lo.x > _middle.x + half or hi.x < _middle.x - half or lo.z > _middle.z + half or hi.z < _middle.z - half or hi.y < y - 6.3 or lo.y > y + 12.6:
			continue
		if e[2] == STUFF:
			if lo.y < y + 0.35 and lo.y > y - 0.4 and hi.y > y + 0.2:
				(_imgs["stuff"][0] as Image).fill_rect(_rect(lo, hi), Color.WHITE)
			continue
		if lo.y < y + 0.9 and hi.y > y + 1.5:
			_fill("walls", e, Color.WHITE)
		else:
			if hi.y <= y + 0.7:
				if (hi.x - lo.x) * (hi.z - lo.z) > 0.6:
					tops.append(e)
				elif lo.y < y + 0.3 and hi.y > y + 0.2:
					_fill("stuff", e, Color.WHITE)
			elif lo.y < y + 0.3:
				_fill("stuff", e, Color.WHITE)
		if lo.y >= y + 1.7 and (hi.x - lo.x) * (hi.z - lo.z) > 1.0:
			roofs.append(e)
	tops.sort_custom(func(a, b): return a[1].y < b[1].y)
	roofs.sort_custom(func(a, b): return a[0].y > b[0].y)
	for e in tops:
		_fill("floors", e, _grey(roundf((e[1].y - y) / UNIT) + 128.0))
	for e in roofs:
		_fill("ceilings", e, _grey((e[0].y - y) / UNIT))
	for n in ["walls", "floors", "ceilings", "stuff"]:
		(_imgs[n][1] as ImageTexture).update(_imgs[n][0])
	_paint_lamps()
	_go()
	painted += 1
	_since = 0
	_params = {"room_map": _views[1].get_texture(), "room_min": Vector3(_middle.x - half, y, _middle.z - half), "room_size": SIZE}
	FastLook.set_params(_params)


static func _grey(v: float) -> Color:
	var g := clampf(roundf(v), 1.0, 255.0) / 255.0
	return Color(g, g, g)


## Fill in a box's outline; one that stands at an angle, a row of pixels at a time.
func _fill(what: String, e: Array, c: Color) -> void:
	var img := _imgs[what][0] as Image
	if e[3] == null:
		img.fill_rect(_rect(e[0], e[1]), c)
		return
	var xf: Transform3D = e[3]
	var s := PX / SIZE
	var pts := PackedVector2Array()
	for k in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		var p := xf * Vector3(k.x, 0, k.y)
		pts.append(Vector2(p.x - _middle.x + SIZE * 0.5, p.z - _middle.z + SIZE * 0.5) * s)
	var z0 := maxi(floori(minf(minf(pts[0].y, pts[1].y), minf(pts[2].y, pts[3].y))), 0)
	var z1 := mini(ceili(maxf(maxf(pts[0].y, pts[1].y), maxf(pts[2].y, pts[3].y))), PX)
	for z in range(z0, z1):
		var x0 := INF
		var x1 := -INF
		for i in 4:
			var a := pts[i]
			var b := pts[(i + 1) % 4]
			if (a.y <= z + 0.5) != (b.y <= z + 0.5):
				var x := a.x + (z + 0.5 - a.y) / (b.y - a.y) * (b.x - a.x)
				x0 = minf(x0, x)
				x1 = maxf(x1, x)
		if x1 >= x0:
			img.fill_rect(Rect2i(roundi(x0), z, maxi(roundi(x1) - roundi(x0), 1), 1), c)


func _paint_lamps() -> void:
	_lamps_dirty = false
	var img := _imgs["lamps"][0] as Image
	img.fill(Color.BLACK)
	var half := SIZE * 0.5
	for e in _lamps:
		if e[0].x > _middle.x + half or e[1].x < _middle.x - half or e[0].z > _middle.z + half or e[1].z < _middle.z - half \
				or e[0].y < _middle.y + 1.5 or e[0].y > _middle.y + 9.0:
			e[5] = -1.0
			continue
		e[5] = _bright(e)
		if e[5] > 0.0:
			var c: Color = e[2]
			if e[4] != null and is_instance_valid(e[4]):
				c = (e[4] as Light3D).light_color
			var top := maxf(c.r, maxf(c.g, maxf(c.b, 0.01)))
			img.fill_rect(_rect(e[0], e[1]), Color(c.r / top * e[5], c.g / top * e[5], c.b / top * e[5]))
	(_imgs["lamps"][1] as ImageTexture).update(img)


func _go() -> void:
	for v in _views:
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
