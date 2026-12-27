class_name FastLook
## Puts the shared surface look (look.gdshaderinc: wear, dirt, softened edges, shade in the corners, lamps in the floor)
## on the game's ordinary materials. of() hands back a stand-in for a material, or the material itself if it does
## something the look can't (glass, screens, glowing things, water).
##
## On LOW the stand-in is the fast one, from MEDIUM up the rich one. Where the lamps are baked (see baked()), everything wearing
## it goes on LAYER, which those lamps skip: LampBake paints what they'd add into a map the shader reads instead.

const LAYER := 1 << 13               # render layer 14
static var _made := {}               # source material -> its stand-in (or itself)
static var _lamp_mats: Array[ShaderMaterial] = []      # everything that reads the maps (lamps, room)
static var _params := {}             # what they've all been told
static var _shaders := {}
static var _surface: Shader
static var _wear: Texture2D

## How each kind of surface wears: dirt, smears in its shine, scratches, dust (on walls: runs from above).
const WEAR := {
	"plaster": Vector4(0.75, 0.4, 0.25, 0.8), "wallpaper": Vector4(0.7, 0.3, 0.15, 0.6), "concrete": Vector4(1.0, 0.6, 0.3, 1.0),
	"asphalt": Vector4(0.9, 0.9, 0.2, 0.0), "pavers": Vector4(0.8, 0.6, 0.2, 0.0), "tiles_floor": Vector4(0.5, 1.0, 0.45, 0.0),
	"tiles_pool": Vector4(0.4, 0.6, 0.15, 0.4), "tiles_ceiling": Vector4(0.6, 0.1, 0.0, 0.0), "carpet": Vector4(0.8, 0.0, 0.0, 0.0),
	"wood": Vector4(0.5, 0.9, 0.7, 0.5), "woodgrain": Vector4(0.4, 0.8, 0.6, 0.7), "metal": Vector4(0.55, 0.9, 0.9, 0.7),
	"fabric": Vector4(0.45, 0.0, 0.0, 0.5), "leather": Vector4(0.4, 0.8, 0.5, 0.4), "marble": Vector4(0.25, 0.7, 0.35, 0.4),
	"stone": Vector4(0.4, 0.6, 0.2, 0.5), "ceramic": Vector4(0.25, 0.5, 0.15, 0.3), "grass": Vector4(0.6, 0.0, 0.0, 0.0),
	"screen": Vector4(0.1, 0.9, 0.2, 0.7), "mannequin": Vector4(0.15, 0.5, 0.25, 0.0), "plain": Vector4(0.5, 0.6, 0.45, 0.5),
}


static func on() -> bool:
	return Settings.quality < 1.0


## Do lamps come from the painted map? (On LOW, and always in the browser: its renderer lights a thing with four at most.)
static func baked() -> bool:
	return on() or not Settings.modern()


static func of(mat: Material) -> Material:
	if mat == null or mat.has_meta("look"):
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


## The same, for things built from the 1 m box (the shader finds its edges and softens them).
static func of_box(mat: Material) -> Material:
	var m := of(mat)
	if m == mat or not m is ShaderMaterial or m.has_meta("is_box"):
		return m
	if not m.has_meta("box"):
		var b := m.duplicate() as ShaderMaterial
		b.set_shader_parameter("boxy", true)
		b.set_meta("is_box", true)
		m.set_meta("box", b)
		wants_lamps(b)
	return m.get_meta("box")


static func is_fast(mat: Material) -> bool:
	return mat != null and mat.has_meta("look")


static func _new(like := "", thin := false, coat := 0.0) -> ShaderMaterial:
	var which := ("fast_thin" if thin else "fast") if on() else ("rich_coat" if coat > 0.0 else ("rich_thin" if thin else "rich"))
	if not _shaders.has(which):
		_shaders[which] = load("res://scripts/render/%s.gdshader" % which)
	if _wear == null:
		_wear = load("res://assets/surface/wear.png")
	var m := ShaderMaterial.new()
	m.shader = _shaders[which]
	m.set_shader_parameter("wear_tex", _wear)
	m.set_shader_parameter("wear", WEAR.get(like, WEAR["plain"]))
	if like in ["asphalt", "carpet", "fabric", "grass"]:
		m.set_shader_parameter("specular", 0.2)
	m.set_shader_parameter("papered", like == "wallpaper" or like == "plaster")
	if coat > 0.0 and not on():
		m.set_shader_parameter("coat", coat)
	m.set_meta("look", true)
	wants_lamps(m)
	return m


## What a material is made of, for WEAR: a built surface's name, or the tag in a model's ("desk_top__marble").
static func _like(m: Material) -> String:
	var n := String(m.resource_name).to_lower()
	if n.contains("__"):
		n = n.get_slice("__", 1).get_slice(".", 0)
	if WEAR.has(n):
		return n
	for w in [["screen", "screen"], ["rubber", "leather"], ["steel", "metal"], ["chrome", "metal"], ["iron", "metal"], ["cloth", "fabric"], ["cushion", "fabric"], ["wall", "plaster"]]:
		if n.contains(w[0]):
			return w[1]
	return "plain"


static func _from_standard(s: StandardMaterial3D) -> Material:
	if s.resource_name in ["glass", "glass_lit"]:
		return _window(s.resource_name == "glass_lit")
	if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or s.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL \
			or s.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or s.emission_enabled or s.refraction_enabled or s.detail_enabled \
			or s.heightmap_enabled or s.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or s.disable_fog or s.no_depth_test \
			or s.grow or s.fixed_size or s.proximity_fade_enabled or s.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED \
			or s.vertex_color_is_srgb or s.cull_mode == BaseMaterial3D.CULL_FRONT or s.metallic_texture != null or s.next_pass != null \
			or s.roughness < 0.04 or s.anisotropy_enabled or s.subsurf_scatter_enabled or s.rim_enabled or s.stencil_mode != BaseMaterial3D.STENCIL_MODE_DISABLED:
		return s
	var m := _new(_like(s), s.cull_mode == BaseMaterial3D.CULL_DISABLED, s.clearcoat if s.clearcoat_enabled else 0.0)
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
	# (roughness comes packed in the relief texture's blue: tools/textures/weather.py)
	m.set_shader_parameter("has_rough", s.roughness_texture != null and s.roughness_texture == s.normal_texture)
	return m


## The panes of the houses' fronts (facade_kit): a room behind each.
static func _window(lit: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/render/window.gdshader")
	m.set_shader_parameter("lamp", 1.0 if lit else 0.0)
	return m


## The built-in patterns (surface.gdshader): the plain one is what most painted things wear. The others stay as they are.
static func _from_surface(s: ShaderMaterial) -> Material:
	if _surface == null:
		_surface = load("res://scripts/core/surface.gdshader")
	if s.shader != _surface or int(s.get_shader_parameter("pattern")) != 0 or float(s.get_shader_parameter("roughness_base")) < 0.12:
		return s
	var m := _new("plain")
	m.set_shader_parameter("albedo", s.get_shader_parameter("albedo"))
	m.set_shader_parameter("roughness", s.get_shader_parameter("roughness_base"))
	m.set_shader_parameter("metallic", s.get_shader_parameter("metallic_base"))
	m.set_shader_parameter("tinted", true)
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
			mesh.surface_set_material(i, of(m))


## The graphics setting may have changed since the last area: the models put on (or take off) their fast materials.
static func sync() -> void:
	if _dressed_on == on():
		return
	_dressed_on = on()
	_made.clear()
	for d in _dressed:
		(d[0] as Mesh).surface_set_material(d[1], of(d[2]))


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


# ------------------------------------------------------------------ the maps

static func wants_lamps(m: ShaderMaterial) -> void:
	if m in _lamp_mats:
		return
	_lamp_mats.append(m)
	m.set_meta("lamps", true)
	for k in _params:
		m.set_shader_parameter(k, _params[k])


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


## Tell every surface something: what LampBake or RoomMap has painted, how neglected an area is.
static func set_params(params: Dictionary) -> void:
	for k in params:
		_params[k] = params[k]
	for m in _lamp_mats:
		for k in params:
			m.set_shader_parameter(k, params[k])


## What LampBake has painted (empty: nothing).
static func set_lamps(params: Dictionary) -> void:
	set_params(params if not params.is_empty() else {"lamps": false})
