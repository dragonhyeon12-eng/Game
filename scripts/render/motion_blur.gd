extends CompositorEffect
## Per-object motion blur, HIGH and ULTRA, desktop only: it's a compute shader (motion_blur.glsl says what it does), which the
## browser's renderer hasn't got. Loaded by path from Zone.environment(), never by name, for the same reason: the
## browser build hasn't the classes it talks to.

var _rd: RenderingDevice
var _shader := RID()
var _pipeline := RID()
var _nearest := RID()
var _was := Projection.IDENTITY             # the last frame's view
var _have := false
var samples := 8.0
var edges := 0.12


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	needs_motion_vectors = true
	access_resolved_color = true
	access_resolved_depth = true
	RenderingServer.call_on_render_thread(_start)


func _start() -> void:
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	var file := load("res://scripts/render/motion_blur.glsl") as RDShaderFile
	if file == null:
		return
	_shader = _rd.shader_create_from_spirv(file.get_spirv())
	if _shader.is_valid():
		_pipeline = _rd.compute_pipeline_create(_shader)
	var s := RDSamplerState.new()
	_nearest = _rd.sampler_create(s)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		if _shader.is_valid():
			_rd.free_rid(_shader)            # (its pipeline goes with it)
		if _nearest.is_valid():
			_rd.free_rid(_nearest)


func _render_callback(_type: int, data: RenderData) -> void:
	if _rd == null or not _pipeline.is_valid():
		return
	var buffers: Variant = data.get_render_scene_buffers()
	var scene: Variant = data.get_render_scene_data()
	if buffers == null or scene == null:
		return
	var size: Vector2i = buffers.get_internal_size()
	if size.x < 8 or size.y < 8:
		return
	var view := Projection(scene.get_cam_transform().affine_inverse())
	var now: Projection = Projection.create_depth_correction(true) * scene.get_cam_projection() * view
	var back: Projection = _was * now.inverse()
	var first := not _have
	_was = now
	_have = true
	if first:
		return
	if not buffers.has_texture("motion_blur", "copy"):
		buffers.create_texture("motion_blur", "copy", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,
			RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT, RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)
	var colour: RID = buffers.get_color_layer(0)
	var copy: RID = buffers.get_texture_slice("motion_blur", "copy", 0, 0, 1, 1)
	var groups := Vector2i(ceili(size.x / 8.0), ceili(size.y / 8.0))
	for pass_i in 2:                         # blur into the copy; copy it back
		var push := PackedFloat32Array()
		for c in 4:
			for r in 4:
				push.append(back[c][r])
		push.append_array([size.x, size.y, 0.6, edges, size.y * 0.035, samples, float(pass_i), 0.0])
		var bytes := push.to_byte_array()
		var us: Array[RDUniform] = []
		for b in [[0, copy if pass_i == 1 else colour], [1, colour if pass_i == 1 else copy]]:
			var u := RDUniform.new()
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
			u.binding = b[0]
			u.add_id(b[1])
			us.append(u)
		for b in [[2, buffers.get_velocity_layer(0)], [3, buffers.get_depth_layer(0)]]:
			var u := RDUniform.new()
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
			u.binding = b[0]
			u.add_id(_nearest)
			u.add_id(b[1])
			us.append(u)
		var uset := UniformSetCacheRD.get_cache(_shader, 0, us)
		var list := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(list, _pipeline)
		_rd.compute_list_bind_uniform_set(list, uset, 0)
		_rd.compute_list_set_push_constant(list, bytes, bytes.size())
		_rd.compute_list_dispatch(list, groups.x, groups.y, 1)
		_rd.compute_list_end()
