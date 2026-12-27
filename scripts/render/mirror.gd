class_name Mirror
extends Node
## Planar reflections, from MEDIUM up. The nearest water you can see gets a true picture of what's above it: the room drawn once
## more by a camera as far below the surface as your eyes are above it, looking straight up through that patch of surface.
## (Its frustum's near side IS the patch, so nothing under the floor gets in the way and no picture is wasted on what
## you can't see in it.) wet.gdshaderinc reads it.
##
## Drawing a room twice isn't cheap, so it's only ever one patch, within reach, at a modest size, and not every frame:
const PIXELS := [0, 256, 448, 768]          # along its longer side
const EVERY := [0, 3, 2, 1]                 # frames
const REACH := [0.0, 10.0, 16.0, 24.0]      # metres
const SEES := [0.0, 22.0, 32.0, 50.0]       # how far up it looks
const WINDOW := 14.0                        # of a pool, only this much round where you're looking
const DIM := 0.25                           # drawn this dark, so a lamp isn't cut off at white

var _all: Array = []                        # [mesh, its material]
var _view: SubViewport
var _cam: Camera3D
var _env: Environment
var _now: Array = []
var _fade := 0.0
var _next: Array = []
var _shown := Rect2()


## A level, still surface whose material reads wet.gdshaderinc.
func add(mesh: MeshInstance3D) -> void:
	_all.append([mesh, mesh.material_override])


## Its height, and the patch of floor plan it covers.
static func _where(e: Array) -> Array:
	var b := (e[0] as MeshInstance3D).global_transform * (e[0] as MeshInstance3D).get_aabb()
	return [b.get_center().y, Rect2(b.position.x, b.position.z, b.size.x, b.size.z)]


func _process(delta: float) -> void:
	var t := Settings.tier()
	var cam := get_viewport().get_camera_3d()
	if t == Settings.LOW or cam == null or _all.is_empty():
		_drop()
		return
	var best := _pick(cam, REACH[t])
	if best != _now and not (best.is_empty() and _now.is_empty()):
		# (one fades out before the next comes in)
		_fade = move_toward(_fade, 0.0, delta * 4.0)
		if _fade <= 0.0:
			_drop()
			_now = best
	elif not _now.is_empty():
		_fade = move_toward(_fade, 1.0, delta * 2.5)
	if _now.is_empty():
		return
	var mat := _now[1] as ShaderMaterial
	mat.set_shader_parameter("mirror_on", _fade)
	if Engine.get_process_frames() % EVERY[t] == 0:
		_draw(cam, t)


func _drop() -> void:
	if not _now.is_empty():
		_now[1].set_shader_parameter("mirror_on", 0.0)
	_now = []
	_fade = 0.0


func _pick(cam: Camera3D, reach: float) -> Array:
	var eye := cam.global_position
	var best: Array = []
	var far := reach
	for e in _all:
		if not is_instance_valid(e[0]) or not (e[0] as Node3D).is_visible_in_tree():
			continue
		var at := _where(e)
		var y := at[0] as float
		if eye.y - y < 0.15 or eye.y - y > 12.0:
			continue
		var r := at[1] as Rect2
		var p := Vector2(eye.x, eye.z).clamp(r.position, r.end)
		var d := Vector2(eye.x, eye.z).distance_to(p) - (1.0 if e == _now else 0.0)
		if d < far and _in_sight(cam, r, y):
			far = d
			best = e
	return best


static func _in_sight(cam: Camera3D, r: Rect2, y: float) -> bool:
	var box := AABB(Vector3(r.position.x, y, r.position.y), Vector3(r.size.x, 0.01, r.size.y))
	for pl: Plane in cam.get_frustum():
		if pl.distance_to(box.get_support(-pl.normal)) > 0.0:
			return false
	return true


func _draw(cam: Camera3D, t: int) -> void:
	if _view == null:
		_view = SubViewport.new()
		_view.name = "MirrorView"
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_view.positional_shadow_atlas_size = 0
		_view.gui_disable_input = true
		_view.mesh_lod_threshold = 4.0
		_cam = Camera3D.new()
		_cam.projection = Camera3D.PROJECTION_FRUSTUM
		_view.add_child(_cam)
		add_child(_view)
		_cam.current = true
	var eye := cam.global_position
	if not is_instance_valid(_now[0]):
		return
	var at := _where(_now)
	var y := at[0] as float
	var r := at[1] as Rect2
	if eye.y - y < 0.1:
		return
	if maxf(r.size.x, r.size.y) > WINDOW:
		var f := -cam.global_basis.z
		var c := Vector2(eye.x, eye.z) + Vector2(f.x, f.z) * WINDOW * 0.45
		r = r.intersection(Rect2(c - Vector2.ONE * WINDOW * 0.5, Vector2.ONE * WINDOW))
		if r.size.x < 0.5 or r.size.y < 0.5:
			return
	var px: int = PIXELS[t]
	var size := Vector2i(px, px)
	if r.size.x > r.size.y:
		size.y = maxi(ceili(px * r.size.y / r.size.x / 16.0) * 16, 32)
	else:
		size.x = maxi(ceili(px * r.size.x / r.size.y / 16.0) * 16, 32)
	if _view.size != size:
		_view.size = size
	# looking up from as far under the surface as the eye is over it: right is +X, the picture's top is +Z
	_cam.global_transform = Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(eye.x, 2.0 * y - eye.y, eye.z))
	_cam.cull_mask = (cam.cull_mask & ~FPHands.HAND_LAYER) | PlayerBody.HIDDEN_LAYER          # (you, in it, have a head and no spare hands)
	var mid := r.get_center() - Vector2(eye.x, eye.z)
	var aspect := float(size.x) / size.y
	_cam.set_frustum(r.size.y, mid, eye.y - y, eye.y - y + SEES[t])
	# (the picture's sides needn't be in quite the patch's proportions: say how wide it really came out)
	var wide := r.size.y * aspect
	_shown = Rect2(r.get_center().x - wide * 0.5, r.position.y, wide, r.size.y)
	_cam.environment = _plain(cam)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var m := _now[1] as ShaderMaterial
	m.set_shader_parameter("mirror_tex", _view.get_texture())
	m.set_shader_parameter("mirror_rect", Vector4(_shown.position.x, _shown.position.y, _shown.size.x, _shown.size.y))
	m.set_shader_parameter("mirror_gain", 1.0 / DIM)


## The area's own light and sky, without the lens: no bloom, no tone curve (that's applied once, to the finished picture).
func _plain(cam: Camera3D) -> Environment:
	var e: Environment = cam.environment if cam.environment else get_viewport().world_3d.environment
	if e == null:
		return null
	if _env == null:
		_env = Environment.new()
	for k in ["background_mode", "background_color", "background_energy_multiplier", "sky", "ambient_light_source", "ambient_light_color", "ambient_light_energy",
			"ambient_light_sky_contribution", "reflected_light_source", "fog_enabled", "fog_mode", "fog_light_color", "fog_light_energy", "fog_density",
			"fog_sky_affect", "fog_depth_begin", "fog_depth_end", "fog_depth_curve"]:
		var v: Variant = e.get(k)
		if _env.get(k) != v:
			_env.set(k, v)
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.tonemap_exposure = DIM
	return _env
