class_name FastLook
## LOW graphics' materials. Hands back a cheap stand-in (fast.gdshader) for an ordinary material, looking the same or
## as near as makes no difference, or the material itself if it does something the cheap one can't (glass, screens,
## glowing things, water). Everything wearing one goes on LAYER, which the baked lamps skip: LampBake paints what
## they'd add into a map the shader reads instead.

const LAYER := 1 << 13               # render layer 14
static var _made := {}               # source material -> its stand-in (or itself)
static var _lamp_mats: Array[ShaderMaterial] = []      # everything that reads the lamp map
static var _lamp_params := {}
static var _shader: Shader
static var _thin: Shader
static var _surface: Shader
static var _mottle: Texture2D


static func on() -> bool:
	return Settings.quality < 1.0


static func of(mat: Material) -> Material:
	if mat == null or not on():
		return mat
	if _made.has(mat):
		return _made[mat]
	var out := mat
	if mat is StandardMaterial3D:
		out = _from_standard(mat)
	elif mat is ShaderMaterial:
		out = _from_surface(mat)
	_made[mat] = out
	return out


static func is_fast(mat: Material) -> bool:
	return mat is ShaderMaterial and ((mat as ShaderMaterial).shader == _shader or (mat as ShaderMaterial).shader == _thin) and _shader != null


static func _new(thin := false) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://scripts/render/fast.gdshader")
		_thin = load("res://scripts/render/fast_thin.gdshader")
		var n := FastNoiseLite.new()
		n.seed = 4
		n.frequency = 0.06
		n.fractal_octaves = 3
		var img := n.get_seamless_image(128, 128)
		img.generate_mipmaps()
		_mottle = ImageTexture.create_from_image(img)
	var m := ShaderMaterial.new()
	m.shader = _thin if thin else _shader
	m.set_shader_parameter("mottle_tex", _mottle)
	wants_lamps(m)
	return m


static func _from_standard(s: StandardMaterial3D) -> Material:
	if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or s.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL \
			or s.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or s.emission_enabled or s.refraction_enabled or s.detail_enabled \
			or s.heightmap_enabled or s.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or s.disable_fog or s.no_depth_test \
			or s.grow or s.fixed_size or s.proximity_fade_enabled or s.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED \
			or s.vertex_color_is_srgb or s.cull_mode == BaseMaterial3D.CULL_FRONT or s.metallic_texture != null or s.next_pass != null \
			or s.roughness < 0.12 or s.stencil_mode != BaseMaterial3D.STENCIL_MODE_DISABLED:
		return s
	var m := _new(s.cull_mode == BaseMaterial3D.CULL_DISABLED)
	m.resource_name = s.resource_name
	m.set_shader_parameter("albedo", s.albedo_color)
	m.set_shader_parameter("project", 0 if not s.uv1_triplanar else (1 if s.uv1_world_triplanar else 2))
	m.set_shader_parameter("uv_scale", s.uv1_scale)
	m.set_shader_parameter("uv_offset", s.uv1_offset)
	m.set_shader_parameter("roughness", s.roughness)
	m.set_shader_parameter("metallic", s.metallic)
	m.set_shader_parameter("tinted", s.vertex_color_use_as_albedo)
	if s.albedo_texture:
		m.set_shader_parameter("has_albedo", true)
		m.set_shader_parameter("albedo_tex", s.albedo_texture)
	if s.normal_enabled and s.normal_texture:
		m.set_shader_parameter("has_normal", true)
		m.set_shader_parameter("normal_tex", s.normal_texture)
		m.set_shader_parameter("normal_scale", s.normal_scale)
	if s.roughness_texture:
		m.set_shader_parameter("has_rough", true)
		m.set_shader_parameter("rough_tex", s.roughness_texture)
	return m


## The built-in patterns (surface.gdshader): the plain one is what most painted things wear, and its unevenness
## (sixteen rounds of noise a pixel) comes out of a small texture here. The others stay as they are.
static func _from_surface(s: ShaderMaterial) -> Material:
	if _surface == null:
		_surface = load("res://scripts/core/surface.gdshader")
	if s.shader != _surface or int(s.get_shader_parameter("pattern")) != 0 or float(s.get_shader_parameter("roughness_base")) < 0.12:
		return s
	var m := _new()
	m.set_shader_parameter("albedo", s.get_shader_parameter("albedo"))
	m.set_shader_parameter("roughness", s.get_shader_parameter("roughness_base"))
	m.set_shader_parameter("metallic", s.get_shader_parameter("metallic_base"))
	m.set_shader_parameter("tinted", true)
	m.set_shader_parameter("mottle", 0.08)
	return m


## A copy of a material in another colour (a car's paint, a house's walls), whichever kind it is.
static func recoloured(mat: Material, c: Color) -> Material:
	var m := mat.duplicate() as Material
	if m is BaseMaterial3D:
		(m as BaseMaterial3D).albedo_color = c
	elif is_fast(m):
		(m as ShaderMaterial).set_shader_parameter("albedo", c)
		wants_lamps(m)
	return m


static var _dressed: Array = []      # [mesh, surface, its own material]
static var _dressed_on := on()


## All of a mesh's materials (it's shared by every copy of the model).
static func dress(mesh: Mesh) -> void:
	if mesh is PrimitiveMesh:
		return
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		if m is StandardMaterial3D:
			_dressed.append([mesh, i, m])
			if on():
				mesh.surface_set_material(i, of(m))


## The graphics setting may have changed since the last area: the models put on (or take off) their fast materials.
static func sync() -> void:
	if _dressed_on == on():
		return
	_dressed_on = on()
	for d in _dressed:
		(d[0] as Mesh).surface_set_material(d[1], of(d[2]))      # (HIGH: of() hands back the material itself)


## Put a thing on the layer its materials ask for.
static func sort_layer(g: GeometryInstance3D) -> void:
	if g.layers != 1:
		return
	var ms: Array = [g.material_override]
	if g.material_override == null:
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
			if (g as MeshInstance3D).skin:
				return
			for i in (mesh.get_surface_count() if mesh else 0):
				ms.append((g as MeshInstance3D).get_active_material(i))
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
			for i in (mesh.get_surface_count() if mesh else 0):
				ms.append(mesh.surface_get_material(i))
	for m in ms:
		if m is ShaderMaterial and reads_lamps(m):
			g.layers = LAYER
			return


# ------------------------------------------------------------------ the lamp map

static func wants_lamps(m: ShaderMaterial) -> void:
	if m in _lamp_mats:
		return
	_lamp_mats.append(m)
	m.set_meta("lamps", true)
	for k in _lamp_params:
		m.set_shader_parameter(k, _lamp_params[k])


static func reads_lamps(m: Material) -> bool:
	return m.has_meta("lamps")


## Forget the stand-ins nothing wears any more (a door's own paint, from an area since left).
static func prune() -> void:
	for src in _made.keys():
		var m: Material = _made[src]
		if m == src:
			if src.get_reference_count() <= 3:      # (this list, twice, and `src`/`m` here share the rest)
				_made.erase(src)
		elif src.get_reference_count() <= 2 and m.get_reference_count() <= 3:
			_made.erase(src)
	_lamp_mats = _lamp_mats.filter(func(m): return m.get_reference_count() > 2)


## What LampBake has painted (empty: nothing).
static func set_lamps(params: Dictionary) -> void:
	_lamp_params = params if not params.is_empty() else {"lamps": false}
	for m in _lamp_mats:
		for k in _lamp_params:
			m.set_shader_parameter(k, _lamp_params[k])
