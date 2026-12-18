class_name Level0Look
extends RefCounted
## The visual benchmark: Level 0 (the yellow rooms) dressed and lit properly.
##
##  - Materials: world-projected PBR sets made for this place (tools/textures/level0_pbr.py), broken up by
##    room-scale grime (scripts/world/level0.gdshader).
##  - Light: every room gets a pair of modelled 2x4 ft troffers, lit per pixel by level0_grid.gdshaderinc.
##    The maze's own OmniLights (one per 2x2 rooms, still driven by all the old gameplay: flicker, anomalies,
##    lights out, the red emergency, the chase) are read every frame into lamp_tex, so the rooms follow them.
##    The OmniLights themselves now only light things that move (the stalker, props, hands): their cull mask
##    skips LAYER, which everything built here is on.
##  - Geometry: flush wall junctions, columns where no wall meets, a profiled skirting board that turns
##    corners and caps wall ends, the 600 mm ceiling grid.

const LAYER := 1 << 12              # render layer 13: lit by the shader, not by the OmniLights
const TILE := 0.6
const SKIRT_H := 0.095
const SKIRT_D := 0.014
const COLUMN := 0.36
const TEX := "res://assets/level0/"

var zone: Node3D
var gw: int
var gh: int
var cell: float
var wall_h: float
var thick: float

var wall_mat: ShaderMaterial
var carpet_mat: ShaderMaterial
var ceiling_mat: ShaderMaterial
var trim_mat: ShaderMaterial
var housing_mat: ShaderMaterial
var lamp_mat: ShaderMaterial
var wall_std: ShaderMaterial          # the same three, lit by ordinary lamps: for the rooms outside the grid
var carpet_std: ShaderMaterial
var ceiling_std: ShaderMaterial
var _mats: Array[ShaderMaterial] = []

var _layout_img: Image
var _layout_tex: ImageTexture
var _lamp_img: Image
var _lamp_tex: ImageTexture
var _health := PackedFloat32Array()
var _blocks: Array = []              # [OmniLight3D, Array[Vector2i]]
var layout_dirty := true
var occluders: Array = []            # Node3Ds that cast soft shadows (their feet at global_position)

static var _grid_shader: Shader
static var _lamp_shader: Shader


func _init(owner_zone: Node3D, w: int, h: int, cell_size: float, height: float, wall_thick: float) -> void:
	zone = owner_zone
	gw = w
	gh = h
	cell = cell_size
	wall_h = height
	thick = wall_thick
	_layout_img = Image.create(gw, gh, false, Image.FORMAT_RGBA8)
	_layout_tex = ImageTexture.create_from_image(_layout_img)
	_lamp_img = Image.create(gw, gh, false, Image.FORMAT_RGBA8)
	_lamp_tex = ImageTexture.create_from_image(_lamp_img)
	# the fixtures' own state: most fine, some with a dead tube, some with a sick ballast
	_health.resize(gw * gh)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4111
	for i in _health.size():
		var r := rng.randf()
		_health[i] = 0.15 if r < 0.07 else (0.5 if r < 0.13 else 1.0)
	if _grid_shader == null:
		_grid_shader = load("res://scripts/world/level0.gdshader")
		_lamp_shader = load("res://scripts/world/level0_lamp.gdshader")
	var grime: Texture2D = load(TEX + "l0_grime.png")
	wall_mat = _mat(0, "l0_wallpaper", Vector2(1.0, 0.5), grime)
	carpet_mat = _mat(1, "l0_carpet", Vector2(0.8, 0.8), grime)
	ceiling_mat = _mat(2, "l0_tile", Vector2(0.6, 0.6), grime)
	trim_mat = _mat(3, "", Vector2.ONE, grime)
	trim_mat.set_shader_parameter("paint", Color(0.66, 0.56, 0.36))
	housing_mat = _mat(4, "", Vector2.ONE, grime)
	housing_mat.set_shader_parameter("paint", Color(0.8, 0.79, 0.74))
	carpet_mat.set_shader_parameter("normal_depth", 0.8)
	wall_std = _std(wall_mat)
	carpet_std = _std(carpet_mat)
	ceiling_std = _std(ceiling_mat)
	lamp_mat = ShaderMaterial.new()
	lamp_mat.shader = _lamp_shader
	_grid_params(lamp_mat)
	_mats.append(lamp_mat)
	apply_settings()
	Settings.changed.connect(apply_settings)


func _mat(kind: int, tex: String, size: Vector2, grime: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _grid_shader
	m.set_shader_parameter("kind", kind)
	if tex != "":
		m.set_shader_parameter("albedo_tex", load(TEX + tex + "_albedo.png"))
		m.set_shader_parameter("nrh_tex", load(TEX + tex + "_nrh.png"))
	m.set_shader_parameter("grime_tex", grime)
	m.set_shader_parameter("tex_size", size)
	_grid_params(m)
	_mats.append(m)
	return m


func _std(grid: ShaderMaterial) -> ShaderMaterial:
	var m := grid.duplicate() as ShaderMaterial
	m.set_shader_parameter("grid_lit", false)
	m.set_shader_parameter("vertex_tint", true)
	_mats.append(m)
	return m


## The colours the zone builds its walls, carpet and ceiling with: boxes in other colours (an office carpet)
## come out tinted by the difference.
func set_reference(wall: Color, carpet: Color, ceiling: Color) -> void:
	for pair in [[wall_std, wall], [carpet_std, carpet], [ceiling_std, ceiling]]:
		var c: Color = pair[1]
		(pair[0] as ShaderMaterial).set_shader_parameter("ref_tint", Vector3(c.r, c.g, c.b))


func _grid_params(m: ShaderMaterial) -> void:
	m.set_shader_parameter("layout_tex", _layout_tex)
	m.set_shader_parameter("lamp_tex", _lamp_tex)
	m.set_shader_parameter("grid_size", Vector2(gw, gh))
	m.set_shader_parameter("cell", cell)
	m.set_shader_parameter("wall_h", wall_h)
	m.set_shader_parameter("half_in", cell * 0.5 - thick * 0.5)


## Graphics settings: LOW drops the specular, the second carpet sample and the drips.
func apply_settings() -> void:
	for m in _mats:
		m.set_shader_parameter("quality", 1 if Settings.quality >= 1 else 0)
		m.set_shader_parameter("flutter", clampf(Settings.visual(), 0.0, 1.0))


## Register the architecture materials with the zone's batcher (box(..., "l0_wall") and so on).
func register(z: Node) -> void:
	z.custom_surfaces["l0_wall"] = [wall_mat, LAYER]
	z.custom_surfaces["l0_carpet"] = [carpet_mat, LAYER]
	z.custom_surfaces["l0_ceiling"] = [ceiling_mat, LAYER]
	# and the corridors, the hall, the office's ceiling: Level 0's materials under their own lamps
	z.custom_surfaces["wallpaper"] = [wall_std, 1]
	z.custom_surfaces["carpet"] = [carpet_std, 1]
	z.custom_surfaces["tiles_ceiling"] = [ceiling_std, 1]


## One of the maze's OmniLights now speaks for the rooms in its 2x2 block.
func add_light(light: OmniLight3D, first: Vector2i) -> void:
	light.light_cull_mask = 0xFFFFF & ~LAYER
	var cells: Array[Vector2i] = []
	for dx in 2:
		for dz in 2:
			var c := first + Vector2i(dx, dz)
			if c.x < gw and c.y < gh:
				cells.append(c)
	_blocks.append([light, cells])


# ---------------------------------------------------------------- per frame

## wall_at(x, z, d) -> bool: is there a wall on that side of the cell right now (d: 0 +X, 1 -X, 2 +Z, 3 -Z,
## the maze's own direction order).
func update(wall_at: Callable, env: Environment) -> void:
	if layout_dirty:
		layout_dirty = false
		for x in gw:
			for z in gh:
				_layout_img.set_pixel(x, z, Color(
					1.0 if wall_at.call(x, z, 0) else 0.0, 1.0 if wall_at.call(x, z, 2) else 0.0,
					1.0 if wall_at.call(x, z, 1) else 0.0, 1.0 if wall_at.call(x, z, 3) else 0.0))
		_layout_tex.update(_layout_img)
	var total := 0.0
	for b in _blocks:
		var l: OmniLight3D = b[0]
		var level := l.light_energy if l.visible else 0.0
		# a shortened reach (the red emergency lamps) means a dimmer lamp
		level *= clampf(l.omni_range / 9.5, 0.0, 1.0) ** 2
		total += level
		var col := l.light_color * clampf(level, 0.0, 2.0) * 0.5
		for c: Vector2i in b[1]:
			_lamp_img.set_pixel(c.x, c.y, Color(col.r, col.g, col.b, _health[c.y * gw + c.x]))
	_lamp_tex.update(_lamp_img)
	# The environment's flat ambient is kept off the rooms (they work out their own bounce); what's left of it
	# is a floor for the darkest corners, and it goes when the lamps go - there are no windows down here.
	var lit := clampf(total / maxf(1.0, _blocks.size() * 0.8), 0.0, 1.0)
	var amb := Color(0, 0, 0)
	if env:
		amb = env.ambient_light_color * env.ambient_light_energy * lit
	for m in _mats:
		m.set_shader_parameter("ambient_floor", Vector3(amb.r, amb.g, amb.b))
	var occ: Array[Vector4] = []
	for n in occluders:
		if is_instance_valid(n) and n.is_inside_tree() and n.visible and occ.size() < 4:
			var p: Vector3 = n.global_position
			occ.append(Vector4(p.x, p.y, p.z, 0.3))
	while occ.size() < 4:
		occ.append(Vector4.ZERO)
	for m in _mats:
		m.set_shader_parameter("occluders", occ)


# ---------------------------------------------------------------- fixtures

## The troffers: two per room, snapped to the ceiling grid (the shader does the same sums), one MultiMesh.
func build_fixtures() -> void:
	var mesh := _troffer_mesh()
	var xfs: Array[Transform3D] = []
	for x in gw:
		for z in gh:
			var cc := Vector2(x * cell, z * cell)
			var zc := floorf(cc.y / TILE) * TILE + 0.3
			for off in [-1.5, 1.5]:
				var xc := floorf((cc.x + off) / TILE + 0.5) * TILE
				xfs.append(Transform3D(Basis(), Vector3(xc, wall_h, zc)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.layers = LAYER
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(mmi)


## A recessed-look 2x4 troffer hanging 25 mm below the tiles: a flat enamelled flange, a sloped reveal, and
## the lens 8 mm below the ceiling plane. Surface 0 housing, surface 1 lens (UV: u along, v across).
func _troffer_mesh() -> ArrayMesh:
	var ox := 0.62
	var oz := 0.32
	var ix := 0.59
	var iz := 0.29
	var lx := 0.575
	var lz := 0.275
	var yb := -0.025
	var yl := -0.008
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# outer sides
	_quad(st, Vector3(-ox, 0, oz), Vector3(ox, 0, oz), Vector3(ox, yb, oz), Vector3(-ox, yb, oz), Vector3(0, 0, 1))
	_quad(st, Vector3(ox, 0, -oz), Vector3(-ox, 0, -oz), Vector3(-ox, yb, -oz), Vector3(ox, yb, -oz), Vector3(0, 0, -1))
	_quad(st, Vector3(ox, 0, oz), Vector3(ox, 0, -oz), Vector3(ox, yb, -oz), Vector3(ox, yb, oz), Vector3(1, 0, 0))
	_quad(st, Vector3(-ox, 0, -oz), Vector3(-ox, 0, oz), Vector3(-ox, yb, oz), Vector3(-ox, yb, -oz), Vector3(-1, 0, 0))
	# flange (bottom ring)
	_quad(st, Vector3(-ox, yb, oz), Vector3(ox, yb, oz), Vector3(ix, yb, iz), Vector3(-ix, yb, iz), Vector3.DOWN)
	_quad(st, Vector3(ox, yb, -oz), Vector3(-ox, yb, -oz), Vector3(-ix, yb, -iz), Vector3(ix, yb, -iz), Vector3.DOWN)
	_quad(st, Vector3(ox, yb, oz), Vector3(ox, yb, -oz), Vector3(ix, yb, -iz), Vector3(ix, yb, iz), Vector3.DOWN)
	_quad(st, Vector3(-ox, yb, -oz), Vector3(-ox, yb, oz), Vector3(-ix, yb, iz), Vector3(-ix, yb, -iz), Vector3.DOWN)
	# reveal: from the flange's inner edge up and in to the lens
	_quad(st, Vector3(-ix, yb, iz), Vector3(ix, yb, iz), Vector3(lx, yl, lz), Vector3(-lx, yl, lz), Vector3(0, -0.6, -0.8).normalized())
	_quad(st, Vector3(ix, yb, -iz), Vector3(-ix, yb, -iz), Vector3(-lx, yl, -lz), Vector3(lx, yl, -lz), Vector3(0, -0.6, 0.8).normalized())
	_quad(st, Vector3(ix, yb, iz), Vector3(ix, yb, -iz), Vector3(lx, yl, -lz), Vector3(lx, yl, lz), Vector3(-0.8, -0.6, 0).normalized())
	_quad(st, Vector3(-ix, yb, -iz), Vector3(-ix, yb, iz), Vector3(-lx, yl, lz), Vector3(-lx, yl, -lz), Vector3(0.8, -0.6, 0).normalized())
	var mesh := st.commit()
	mesh.surface_set_material(0, housing_mat)
	var sl := SurfaceTool.new()
	sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(sl, Vector3(-lx, yl, lz), Vector3(lx, yl, lz), Vector3(lx, yl, -lz), Vector3(-lx, yl, -lz), Vector3.DOWN,
		[Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	sl.commit(mesh)
	mesh.surface_set_material(1, lamp_mat)
	return mesh


## A quad a-b-c-d, wound to face along n (whichever way the corners were given).
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, uvs := []) -> void:
	var face := (b - a).cross(c - a)
	var pts := [a, b, c, d]
	var tex: Array = uvs if not uvs.is_empty() else [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var order := [0, 2, 1, 0, 3, 2] if face.dot(n) > 0.0 else [0, 1, 2, 0, 2, 3]
	for i in order:
		st.set_normal(n)
		st.set_uv(tex[i])
		st.add_vertex(pts[i])


# ---------------------------------------------------------------- skirting

## Profile of the skirting board, (out from the wall, up): a plain board with a rounded top edge.
const PROFILE := [Vector2(0.0, 0.0), Vector2(SKIRT_D, 0.0), Vector2(SKIRT_D, 0.072), Vector2(SKIRT_D - 0.002, 0.083),
	Vector2(SKIRT_D - 0.006, 0.091), Vector2(SKIRT_D - 0.011, 0.095), Vector2(0.0, 0.096)]


## Extrude the profile along a wall face. o: a point on the face at floor level; along: unit direction of the
## run; out: the face's outward normal; from/to: extent along `along` from o.
static func extrude(st: SurfaceTool, o: Vector3, along: Vector3, out: Vector3, from: float, to: float, caps := true) -> void:
	for i in PROFILE.size() - 1:
		var p0: Vector2 = PROFILE[i]
		var p1: Vector2 = PROFILE[i + 1]
		var seg := p1 - p0
		var n2 := Vector2(seg.y, -seg.x).normalized()      # outward in profile space
		var n := (out * n2.x + Vector3.UP * n2.y).normalized()
		var a := o + along * from + out * p0.x + Vector3.UP * p0.y
		var b := o + along * to + out * p0.x + Vector3.UP * p0.y
		var c := o + along * to + out * p1.x + Vector3.UP * p1.y
		var d := o + along * from + out * p1.x + Vector3.UP * p1.y
		_quad(st, a, b, c, d, n)
	if caps:
		for end: float in [from, to]:
			var n: Vector3 = along * (1.0 if end == to else -1.0)
			var base: Vector3 = o + along * end
			for i in range(1, PROFILE.size() - 1):
				var p0: Vector2 = PROFILE[0]
				var p1: Vector2 = PROFILE[i]
				var p2: Vector2 = PROFILE[i + 1]
				var a: Vector3 = base + out * p0.x + Vector3.UP * p0.y
				var b: Vector3 = base + out * p1.x + Vector3.UP * p1.y
				var c: Vector3 = base + out * p2.x + Vector3.UP * p2.y
				var face: Vector3 = (b - a).cross(c - a)
				var tri := [a, c, b] if face.dot(n) > 0.0 else [a, b, c]     # (front faces wind clockwise)
				for v in tri:
					st.set_normal(n)
					st.set_uv(Vector2.ZERO)
					st.add_vertex(v)


## Skirting for every fixed wall, and the columns. seg(i, j, vertical) -> 0 none, 1 fixed, 2 shifting:
## V(i, j) runs along z from junction (i, j) to (i, j + 1); H(i, j) along x from (i, j) to (i + 1, j).
## Junction (i, j) sits at ((i - 0.5) * cell, (j - 0.5) * cell).
func build_trim(seg: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ht := thick * 0.5
	for i in gw + 1:
		for j in gh + 1:
			for vertical in [true, false]:
				if seg.call(i, j, vertical) != 1:
					continue
				var a := _junction(i, j)
				var along := Vector3(0, 0, 1) if vertical else Vector3(1, 0, 0)
				var side_axis := Vector3(1, 0, 0) if vertical else Vector3(0, 0, 1)
				var ja := Vector2i(i, j)
				var jb := Vector2i(i, j + 1) if vertical else Vector2i(i + 1, j)
				for s in [-1.0, 1.0]:
					var out: Vector3 = side_axis * s
					var o := a + out * ht
					var lo := _run_end(seg, ja, vertical, s, -1)
					var hi := cell + _run_end(seg, jb, vertical, s, 1)
					extrude(st, o, along, out, lo, hi, false)
				# a free end gets a cap across it
				for e in [[ja, -1], [jb, 1]]:
					if _free_end(seg, e[0], vertical, e[1]):
						var j0: Vector3 = _junction(e[0].x, e[0].y)
						var dir: Vector3 = along * float(e[1])
						extrude(st, j0 + dir * ht, side_axis, dir, -ht - SKIRT_D, ht + SKIRT_D, false)
	# columns where no fixed wall meets
	for i in gw + 1:
		for j in gh + 1:
			if fixed_count(seg, i, j) > 0:
				continue
			var p := _junction(i, j)
			var hc := COLUMN * 0.5
			for axis in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
				for s in [-1.0, 1.0]:
					var out: Vector3 = axis * s
					var along := Vector3(axis.z, 0, axis.x)
					extrude(st, p + out * hc, along, out, -hc - SKIRT_D, hc + SKIRT_D, false)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = trim_mat
	mi.layers = LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(mi)


## Skirting for a shifting wall: it comes and goes with the wall, so it lives on the wall's body.
func dynamic_trim(body: Node3D, size: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along_z := size.z > size.x
	var run := (size.z if along_z else size.x) * 0.5 + SKIRT_D
	var along := Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)
	var side_axis := Vector3(1, 0, 0) if along_z else Vector3(0, 0, 1)
	var ht := (size.x if along_z else size.z) * 0.5
	for s in [-1.0, 1.0]:
		var out: Vector3 = side_axis * s
		extrude(st, Vector3(0, -size.y * 0.5, 0) + out * ht, along, out, -run, run, false)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = trim_mat
	mi.layers = LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)


func _junction(i: int, j: int) -> Vector3:
	return Vector3((i - 0.5) * cell, 0, (j - 0.5) * cell)


func fixed_count(seg: Callable, i: int, j: int) -> int:
	var n := 0
	for v in [[i, j, true], [i, j - 1, true], [i, j, false], [i - 1, j, false]]:
		if seg.call(v[0], v[1], v[2]) == 1:
			n += 1
	return n


## How far past junction jn (towards `dir` along the run: -1 the start, 1 the end) the skirting on side s
## of a run goes: to the middle if the wall carries on or a wall meets it on that side (the rest is hidden in
## that wall), round the corner if not.
func _run_end(seg: Callable, jn: Vector2i, vertical: bool, s: float, dir: int) -> float:
	var ht := thick * 0.5
	var on := _continues(seg, jn, vertical, dir)
	var meets := _perp(seg, jn, vertical, s)
	if on or meets:
		return 0.0
	return (ht + SKIRT_D) * dir


func _free_end(seg: Callable, jn: Vector2i, vertical: bool, dir: int) -> bool:
	return not _continues(seg, jn, vertical, dir) and not _perp(seg, jn, vertical, -1.0) and not _perp(seg, jn, vertical, 1.0)


func _continues(seg: Callable, jn: Vector2i, vertical: bool, dir: int) -> bool:
	if vertical:
		return seg.call(jn.x, jn.y if dir > 0 else jn.y - 1, true) == 1
	return seg.call(jn.x if dir > 0 else jn.x - 1, jn.y, false) == 1


## Is there a fixed wall leaving junction jn on side s of a run (perpendicular to it)?
func _perp(seg: Callable, jn: Vector2i, vertical: bool, s: float) -> bool:
	if vertical:      # the run is along z; perpendicular walls run along x, on the +x (s > 0) or -x side
		return seg.call(jn.x if s > 0 else jn.x - 1, jn.y, false) == 1
	return seg.call(jn.x, jn.y if s > 0 else jn.y - 1, true) == 1
