class_name WarmUp
extends Node
## LOW graphics: the first time a kind of surface comes into view, the browser has to translate its shader for the
## graphics chip, and everything stops while it does. So while the screen is still black after loading an area, one
## thing of each kind is drawn into a picture nobody sees, and the stops happen there.

const MOST := 60

var _targets: Array = []             # [where, how big]
var _view: SubViewport
var _cam: Camera3D
static var _seen := {}               # kinds already translated, this session


func start(z: Node3D) -> void:
	for n in z.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var kind := _kind(g)
		if kind == "" or _seen.has(kind):
			continue
		_seen[kind] = true
		var b := g.global_transform * g.get_aabb()
		if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh and (g as MultiMeshInstance3D).multimesh.instance_count > 0:
			var mm := (g as MultiMeshInstance3D).multimesh       # (one of the batch, not the space between them)
			b = g.global_transform * (mm.get_instance_transform(0) * mm.mesh.get_aabb())
		_targets.append([b.get_center(), b.size.length()])
		if _targets.size() >= MOST:
			break
	if _targets.is_empty():
		queue_free()
		return
	_view = SubViewport.new()
	_view.size = Vector2i(32, 32)
	_view.positional_shadow_atlas_size = 0
	_view.gui_disable_input = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_view.add_child(_cam)
	_cam.current = true
	_next()


func _process(_delta: float) -> void:
	_next()


func _next() -> void:
	if _targets.is_empty():
		queue_free()
		return
	var t: Array = _targets.pop_back()
	var d: float = float(t[1]) * 0.8 + 0.3
	_cam.near = 0.05
	_cam.far = d * 2.0 + 2.0         # (just it, not the whole area behind it)
	_cam.look_at_from_position((t[0] as Vector3) + Vector3(0.45, 0.5, 0.75).normalized() * d, t[0])


## What makes two things need the same translation: the shaders they wear, and whether they're a batch.
static func _kind(g: GeometryInstance3D) -> String:
	var ms: Array = []
	var mesh: Mesh = null
	if g is MeshInstance3D:
		mesh = (g as MeshInstance3D).mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
		mesh = (g as MultiMeshInstance3D).multimesh.mesh
	if g.material_override:
		ms.append(g.material_override)
	elif mesh:
		for i in mesh.get_surface_count():
			ms.append((g as MeshInstance3D).get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i))
	else:
		return ""
	var k := g.get_class()
	for m in ms:
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			k += "|%d" % (m as ShaderMaterial).shader.get_instance_id()
		elif m is BaseMaterial3D:
			var b := m as BaseMaterial3D
			k += "|%d%d%d%d%d%d%d%d%d%d%d" % [b.transparency, b.shading_mode, b.cull_mode, b.blend_mode, int(b.emission_enabled), int(b.normal_enabled),
					int(b.uv1_triplanar), b.billboard_mode, int(b.vertex_color_use_as_albedo), int(b.no_depth_test), int(b.refraction_enabled)]
	return k
