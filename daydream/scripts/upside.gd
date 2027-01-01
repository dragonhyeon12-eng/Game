class_name Upside
extends SubViewport
## What still water shows: the place again, from an eye as far under the surface as you are over it (shaders/planar.gdshaderinc). Half the size, only
## on the two better settings, and only while there's water in front of you.

const WET := 1 << 9                     # the water itself isn't in it
const TWIN := 1 << 8                    # nor the upside-down copies that stand in for this where there isn't one
var lens
var _eye := Camera3D.new()
var _told = null                        # the water that's showing it
var _look := 0.0


func begin(l, inside: Node) -> void:
	lens = l; render_target_update_mode = SubViewport.UPDATE_DISABLED; gui_disable_input = true; inside.add_child(self); world_3d = lens.eye.world_3d; add_child(_eye); _eye.current = true; _eye.cull_mask = 0xFFFFF & ~WET & ~TWIN & ~(1 << 17); mesh_lod_threshold = 4.0; msaa_3d = Viewport.MSAA_DISABLED


func arrive(p) -> void:
	_told = null; _look = 0.0
	var low := 1e9
	for w in p.waters + p.polished: w.layers = WET; low = minf(low, w.position.y)
	if p.mirrors: _sink(p, low + 0.02)


## Whatever's all under the water can't be in it: a sea floor, the sea itself, seen from underneath.
func _sink(n: Node, y: float) -> void:
	if n is GeometryInstance3D and n.layers & TWIN == 0: var b: AABB = n.global_transform * n.get_aabb(); if b.size != Vector3.ZERO and b.end.y < y: n.layers = WET
	for c in n.get_children(): _sink(c, y)


## The nearest water that shows things, if any of it's in front of you.
func _find() -> MeshInstance3D:
	var p = lens.main.place
	if Keep.tier() < Lens.HIGH or p == null or not p.mirrors: return null
	var at: Vector3 = lens.cam.global_position; var best = null; var least := 1e9
	for w in p.waters + p.polished:
		if not is_instance_valid(w) or not w.is_visible_in_tree() or not Kit.knows(w.material_override.shader, "planar"): continue
		var b: AABB = w.global_transform * w.mesh.get_aabb(); var y := b.position.y; if at.y < y + 0.12: continue
		var n := Vector3(clampf(at.x, b.position.x, b.end.x), y, clampf(at.z, b.position.z, b.end.z)); var d := at.distance_to(n); if d > least or d > 45.0: continue
		var seen := false
		for i in 25:
			var q := Vector3(lerpf(maxf(b.position.x, at.x - 30.0), minf(b.end.x, at.x + 30.0), (i % 5) / 4.0), y, lerpf(maxf(b.position.z, at.z - 30.0), minf(b.end.z, at.z + 30.0), (i / 5) / 4.0))
			if lens.cam.is_position_in_frustum(q): seen = true; break
		if seen: best = w; least = d
	return best


## That one, and whatever's the same water on the other side of a doorway.
func _all(on: float) -> void:
	if _told == null or not is_instance_valid(_told): return
	for w in lens.main.place.waters + [_told]:
		if is_instance_valid(w) and w is MeshInstance3D and (w == _told or absf(w.global_position.y - _told.global_position.y) < 0.004 and w.material_override.shader == _told.material_override.shader): w.material_override.set_shader_parameter("planar", on); w.material_override.set_shader_parameter("from_below", get_texture())


func _process(delta: float) -> void:
	if lens == null or lens.main == null: return
	_look -= delta
	if _look <= 0.0 or (_told != null and not is_instance_valid(_told)):
		_look = 0.15; var w = _find()
		if w != _told:
			_all(0.0); _told = w
		_all(1.0)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if _told else SubViewport.UPDATE_DISABLED; lens.cam.cull_mask = 0xFFFFF & ~(TWIN if _told else 0)
	if _told == null: RenderingServer.global_shader_parameter_set("doubled", Vector2.ZERO); return
	RenderingServer.global_shader_parameter_set("doubled", Vector2(_told.global_position.y, 1.0))
	var s: Vector2i = lens.eye.size; s = Vector2i(Vector2(s) * (0.5 if Keep.tier() == Lens.HIGH else 0.66)); if size != s: size = s
	var c: Camera3D = lens.cam; var y: float = _told.global_position.y; var b := c.global_basis; var f := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	var o := c.global_position + b.x * c.h_offset + b.y * c.v_offset; _eye.fov = c.fov; _eye.near = 0.05; _eye.far = c.far; _eye.global_transform = Transform3D(Basis(f.call(b.x), -f.call(b.y), f.call(b.z)), Vector3(o.x, 2.0 * y - o.y, o.z))          # (up is down, or it would be left-handed: the picture comes out upside down, and the water knows)
