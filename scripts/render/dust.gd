class_name Dust
extends MultiMeshInstance3D
## Dust motes round the camera (dust.gdshader does all the moving). One draw call; nothing per frame on the processor
## but, where lamps shine for real, a look at how bright the nearest are (elsewhere the shader reads that off the lamp map).

const COUNT := [36, 70, 120, 200]
var _mat: ShaderMaterial
var _lights: Array = []
var _t := 0.0


func _ready() -> void:
	name = "Dust"
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = COUNT[Settings.tier()]
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	multimesh = mm
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/render/dust.gdshader")
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0            # (it's always round the camera, wherever this node is)
	add_to_group("always_drawn")
	FastLook.wants_lamps(_mat)
	set_process(not FastLook.baked())
	if not FastLook.baked():
		for l in get_parent().find_children("*", "Light3D", true, false):
			if l is OmniLight3D or l is SpotLight3D:
				_lights.append(l)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var sum := Vector3.ZERO
	for l in _lights:
		if not is_instance_valid(l) or not l.is_visible_in_tree():
			continue
		var rng: float = l.omni_range if l is OmniLight3D else l.spot_range
		var d: float = cam.global_position.distance_to(l.global_position)
		if d < rng:
			var k := pow(1.0 - d / rng, 1.5) * (l as Light3D).light_energy / maxf(d, 1.0)
			sum += Vector3(l.light_color.r, l.light_color.g, l.light_color.b) * k
	_mat.set_shader_parameter("flat_light", sum.limit_length(1.5))
