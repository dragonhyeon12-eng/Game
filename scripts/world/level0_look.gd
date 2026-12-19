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
##  - Outside the grid (the office, the corridors, the hall, the maintenance wing) the same light, room by
##    room: each room's fixtures are a lattice (add_room / add_set), lit per pixel the same way, with light
##    spilling through doorways (add_portal) and the hall's pillars casting shadows. The zone's own lamps
##    there drive them (link_light), just as in the grid.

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
var strip_mat: ShaderMaterial         # a batten's diffuser (one tube)
var paint_mat: ShaderMaterial         # the office: emulsion on plasterboard
var carpet_tile_mat: ShaderMaterial   # the office: carpet tiles
var concrete_mat: ShaderMaterial      # the maintenance wing: blockwork and slab
var vinyl_mat: ShaderMaterial         # the office's skirting: a rubber cove base
var _mats: Array[ShaderMaterial] = []

var _layout_img: Image
var _layout_tex: ImageTexture
var _lamp_img: Image
var _lamp_tex: ImageTexture
var _health := PackedFloat32Array()
var _blocks: Array = []              # [OmniLight3D, Array[Vector2i]]
var layout_dirty := true
var occluders: Array = []            # Node3Ds that cast soft shadows (their feet at global_position)

const AMBIENT := 0.1                 # what the rooms keep of the environment's ambient colour, at most
const ATLAS := 64

var rooms: Array = []                # [Vector4 x0 z0 x1 z1, Vector4 bounce rgb + ceiling height]
var sets: Array = []                 # see add_set
var portals: Array = []              # [Vector4, Vector4]
var _links: Array = []               # [OmniLight3D, base energy, atlas texel, last texel]
var _atlas_img: Image
var _atlas_tex: ImageTexture
var _atlas_at := Vector2i.ZERO
var _atlas_row := 0
var _atlas_dirty := true
var _pillar_a := Vector4.ZERO
var _pillar_b := Vector4.ZERO
var _pillar_room := -1
var _outer: Dictionary = {}          # skirting style -> SurfaceTool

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
	paint_mat = _mat(5, "l0_paint", Vector2(0.5, 0.5), grime)
	carpet_tile_mat = _mat(6, "l0_carpet_tile", Vector2(0.5, 0.5), grime)
	concrete_mat = _mat(7, "l0_block", Vector2(0.8, 0.4), grime)
	concrete_mat.set_shader_parameter("albedo2_tex", load(TEX + "l0_slab_albedo.png"))
	concrete_mat.set_shader_parameter("nrh2_tex", load(TEX + "l0_slab_nrh.png"))
	concrete_mat.set_shader_parameter("tex_size2", Vector2(2.0, 2.0))
	vinyl_mat = _mat(3, "", Vector2.ONE, grime)
	vinyl_mat.set_shader_parameter("paint", Color(0.17, 0.17, 0.18))
	for m in [wall_mat, carpet_mat, ceiling_mat, paint_mat, carpet_tile_mat, concrete_mat]:
		m.set_shader_parameter("vertex_tint", true)
	lamp_mat = ShaderMaterial.new()
	lamp_mat.shader = _lamp_shader
	_grid_params(lamp_mat)
	_mats.append(lamp_mat)
	strip_mat = lamp_mat.duplicate() as ShaderMaterial
	strip_mat.set_shader_parameter("tubes", 1)
	_mats.append(strip_mat)
	_atlas_img = Image.create(ATLAS, ATLAS, false, Image.FORMAT_RGBA8)
	_atlas_tex = ImageTexture.create_from_image(_atlas_img)
	for m in _mats:
		m.set_shader_parameter("rl_lamps", _atlas_tex)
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


## The colours the zone builds with, for each material: boxes in other colours (a paler corridor, a darker
## floor) come out tinted by the difference.
func set_reference(wall: Color, carpet: Color, ceiling: Color, paint := Color(0.8, 0.79, 0.75),
		carpet_tile := Color(0.3, 0.33, 0.37), block := Color(0.5, 0.5, 0.49), slab := Color(0.36, 0.36, 0.35)) -> void:
	for pair in [[wall_mat, wall], [carpet_mat, carpet], [ceiling_mat, ceiling], [paint_mat, paint],
			[carpet_tile_mat, carpet_tile], [concrete_mat, block]]:
		var c: Color = pair[1]
		(pair[0] as ShaderMaterial).set_shader_parameter("ref_tint", Vector3(c.r, c.g, c.b))
	concrete_mat.set_shader_parameter("ref_tint2", Vector3(slab.r, slab.g, slab.b))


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
	for pair in [["l0_wall", wall_mat], ["wallpaper", wall_mat], ["l0_carpet", carpet_mat], ["carpet", carpet_mat],
			["l0_ceiling", ceiling_mat], ["tiles_ceiling", ceiling_mat], ["plaster", paint_mat],
			["carpet_tile", carpet_tile_mat], ["concrete", concrete_mat]]:
		z.custom_surfaces[pair[0]] = [pair[1], LAYER]
	# single boxes (solid_box) get copies with their colour fixed: those need the per-frame values too
	z.on_custom_copy = func(m: Material): if m is ShaderMaterial and not _mats.has(m): _mats.append(m)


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
		amb = env.ambient_light_color * AMBIENT * lit
	# the rooms outside: their linked lamps
	for k in _links:
		var l: OmniLight3D = k[0]
		var level := (l.light_energy / float(k[1])) if l.visible and is_instance_valid(l) else 0.0
		var col := l.light_color * clampf(level, 0.0, 2.0) * 0.5
		var tx: Vector2i = k[2]
		var px := Color(col.r, col.g, col.b, _atlas_img.get_pixelv(tx).a)
		if px != k[3]:
			k[3] = px
			_atlas_img.set_pixelv(tx, px)
			_atlas_dirty = true
	if _atlas_dirty:
		_atlas_dirty = false
		_atlas_tex.update(_atlas_img)
	for m in _mats:
		m.set_shader_parameter("ambient_floor", Vector3(amb.r, amb.g, amb.b))
	var occ: Array[Vector4] = []
	var cam := zone.get_viewport().get_camera_3d() if zone.is_inside_tree() else null
	for n in occluders:
		# (only near the camera: a shadow-caster anywhere in view costs every pixel four tests a lamp)
		if is_instance_valid(n) and n.is_inside_tree() and n.visible and occ.size() < 4 \
				and (cam == null or cam.global_position.distance_to(n.global_position) < 22.0):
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
		cap(st, o, along, out, from, -along)
		cap(st, o, along, out, to, along)


## The end of a run of skirting, closed off: the profile as a flat face at `at` along the run, facing n.
static func cap(st: SurfaceTool, o: Vector3, along: Vector3, out: Vector3, at: float, n: Vector3) -> void:
	var base: Vector3 = o + along * at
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


## Skirting for every fixed wall, and the columns. seg(i, j, vertical) -> 0 none, 1 fixed, 2 shifting, 3 fixed
## with a doorway in it (door_span(i, j, vertical) -> Vector2: where, along the run from its first junction):
## V(i, j) runs along z from junction (i, j) to (i, j + 1); H(i, j) along x from (i, j) to (i + 1, j).
## Junction (i, j) sits at ((i - 0.5) * cell, (j - 0.5) * cell).
func build_trim(seg_raw: Callable, door_span := Callable()) -> void:
	var seg := func(i: int, j: int, v: bool) -> int:
		var t: int = seg_raw.call(i, j, v)
		return 1 if t == 3 else t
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
		var t: int = seg.call(v[0], v[1], v[2])
		if t == 1 or t == 3:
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


# ---------------------------------------------------------------- the rooms outside the grid

## A room: the inside faces of its walls (x0..x1, z0..z1), its ceiling height, and the colour its light
## picks up bouncing round (a tint times a strength). Returns its index.
func add_room(x0: float, z0: float, x1: float, z1: float, height: float, bounce_col: Color) -> int:
	rooms.append([Vector4(minf(x0, x1), minf(z0, z1), maxf(x0, x1), maxf(z0, z1)), Vector4(bounce_col.r, bounce_col.g, bounce_col.b, height)])
	return rooms.size() - 1


## The room a point is in (or nearest), as the shader finds it.
func room_of(p: Vector3) -> int:
	var best := -1
	var bd := INF
	for i in rooms.size():
		var r: Vector4 = rooms[i][0]
		var d := Vector2(maxf(maxf(r.x - p.x, p.x - r.z), 0.0), maxf(maxf(r.y - p.z, p.z - r.w), 0.0))
		if d.length_squared() < bd:
			bd = d.length_squared()
			best = i
	return best


enum { CEIL_X, CEIL_Z, WALL_PX, WALL_NX, WALL_PZ, WALL_NZ }          # orientation of a set's glowing areas
enum { LENS, BULB, DIFFUSE }                                          # what kind of light they give

## A lattice of fixtures in a room: the first at `origin` (x, z), `count` of them `spacing` apart. Their
## glowing areas: centred at height y, half sizes `half` (along u, along w: see the shader's rl_point).
## tubes: 3 a troffer, 1 a batten (both get modelled fixtures), 0 none (a window, a bulb: the zone has
## those already). odds: chance of (one dead tube, a sick ballast). Returns the set's index.
func add_set(room: int, origin: Vector2, spacing: Vector2, count: Vector2i, y: float, half: Vector2, orient: int,
		emitter: int, power: float, color: Color, level := 1.0, tubes := 3, snap := true, odds := Vector2(0.04, 0.05), seed := 0) -> int:
	var at := _atlas_alloc(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7001 + seed + sets.size() * 131
	for i in count.x:
		for j in count.y:
			var r := rng.randf()
			var health := 1.0
			if r < odds.x and tubes == 3:
				health = 0.15
			elif r < odds.x + odds.y:
				health = 0.5
			var c := color * level * 0.5
			_atlas_img.set_pixel(at.x + i, at.y + j, Color(c.r, c.g, c.b, health))
	sets.append({"a": Vector4(origin.x, origin.y, spacing.x, spacing.y), "b": Vector4(count.x, count.y, at.x, at.y),
		"c": Vector4(y, half.x, half.y, room), "d": Vector4(orient, emitter, power, 1.0 if snap else 0.0), "tubes": tubes,
		"room": room, "count": count, "at": at})
	_atlas_dirty = true
	return sets.size() - 1


func _atlas_alloc(n: Vector2i) -> Vector2i:
	if _atlas_at.x + n.x > ATLAS:
		_atlas_at = Vector2i(0, _atlas_at.y + _atlas_row)
		_atlas_row = 0
	var at := _atlas_at
	_atlas_at.x += n.x
	_atlas_row = maxi(_atlas_row, n.y)
	assert(at.y + n.y <= ATLAS, "Level0Look: lamp atlas full")
	return at


## Where fixture q of set s glows from (the same sums as rl_centre in the shader).
func lamp_centre(s: int, q: Vector2i) -> Vector3:
	var st: Dictionary = sets[s]
	var a: Vector4 = st.a
	var cc := Vector2(a.x + q.x * a.z, a.y + q.y * a.w)
	if st.d.w > 0.5:
		if st.d.x < 0.5:
			cc = Vector2(floorf(cc.x / TILE + 0.5) * TILE, floorf(cc.y / TILE) * TILE + 0.3)
		else:
			cc = Vector2(floorf(cc.x / TILE) * TILE + 0.3, floorf(cc.y / TILE + 0.5) * TILE)
	return Vector3(cc.x, st.c.x, cc.y)


## The fixture of set s nearest p (in its lattice).
func nearest(s: int, p: Vector3) -> Vector2i:
	var st: Dictionary = sets[s]
	var a: Vector4 = st.a
	var n: Vector2i = st.count
	return Vector2i(clampi(roundi((p.x - a.x) / maxf(a.z, 0.01)), 0, n.x - 1), clampi(roundi((p.z - a.y) / maxf(a.w, 0.01)), 0, n.y - 1))


## Set one fixture's light (level 0: dead). health < 0 keeps its own.
func set_lamp(s: int, q: Vector2i, color: Color, level: float, health := -1.0) -> void:
	var st: Dictionary = sets[s]
	var tx: Vector2i = st.at + q
	var c := color * clampf(level, 0.0, 2.0) * 0.5
	_atlas_img.set_pixelv(tx, Color(c.r, c.g, c.b, health if health >= 0.0 else _atlas_img.get_pixelv(tx).a))
	_atlas_dirty = true


## No fixture there at all (something meets the ceiling): no light, nothing hung.
func remove_lamp(s: int, q: Vector2i) -> void:
	_atlas_img.set_pixelv(sets[s].at + q, Color(0, 0, 0, 0))
	_atlas_dirty = true


func _present(s: int, q: Vector2i) -> bool:
	return _atlas_img.get_pixelv(sets[s].at + q).a > 0.01


## A zone lamp now drives the fixture it hangs at (its energy / base is the fixture's level, its colour the
## fixture's colour), and lights only things that move. False if no fixture is near it.
func link_light(light: OmniLight3D, base: float, reach := 2.6) -> bool:
	var p := light.position
	var r := room_of(p)
	var best := -1
	var bq := Vector2i.ZERO
	var bd := reach
	for s in sets.size():
		if sets[s].room != r:
			continue
		var q0 := nearest(s, p)
		var n: Vector2i = sets[s].count
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var q := q0 + Vector2i(dx, dz)
				if q.x < 0 or q.y < 0 or q.x >= n.x or q.y >= n.y or not _present(s, q):
					continue
				var c := lamp_centre(s, q)
				var d := Vector2(c.x - p.x, c.z - p.z).length()
				if d < bd:
					bd = d
					best = s
					bq = q
	if best < 0:
		return false
	light.light_cull_mask = 0xFFFFF & ~LAYER
	var tx: Vector2i = sets[best].at + bq
	if _atlas_img.get_pixelv(tx).a < 0.3:
		_atlas_img.set_pixelv(tx, Color(_atlas_img.get_pixelv(tx), 1.0))     # (a lamp the zone runs isn't half dead)
	_links.append([light, maxf(base, 0.001), tx, Color(-1, -1, -1, -1)])
	return true


## A lamp that should light only things that move (the rooms have it already, or don't want it).
func props_only(light: Light3D) -> void:
	light.light_cull_mask = 0xFFFFF & ~LAYER


## An opening between two rooms, in the plane x = c (on_x) or z = c, from..to along it and sill..head high.
func add_portal(on_x: bool, c: float, from: float, to: float, room_a: int, room_b: int, sill := 0.0, head := 2.6) -> void:
	portals.append([Vector4(0.0 if on_x else 1.0, c, minf(from, to), maxf(from, to)), Vector4(room_a, room_b, sill, head)])


## The hall's pillars: a lattice (first at origin, step apart, half width wide); add_pillar marks those built.
func set_pillars(room: int, origin: Vector2, step: float, half: float, count: Vector2i) -> void:
	var at := _atlas_alloc(count)
	for i in count.x:
		for j in count.y:
			_atlas_img.set_pixel(at.x + i, at.y + j, Color(0, 0, 0, 0))
	_pillar_a = Vector4(origin.x, origin.y, step, half)
	_pillar_b = Vector4(count.x, count.y, at.x, at.y)
	_pillar_room = room


func add_pillar(p: Vector3) -> void:
	var k := Vector2i(roundi((p.x - _pillar_a.x) / _pillar_a.z), roundi((p.z - _pillar_a.y) / _pillar_a.z))
	if k.x >= 0 and k.y >= 0 and k.x < int(_pillar_b.x) and k.y < int(_pillar_b.y):
		_atlas_img.set_pixel(int(_pillar_b.z) + k.x, int(_pillar_b.w) + k.y, Color(0, 0, 0, 1))
		_atlas_dirty = true


## A wet patch on the floor (and the leak above it): x, z, radius, how wet.
func set_wet_spot(p: Vector3, radius: float, wet := 1.0) -> void:
	for m in [carpet_mat, ceiling_mat]:
		m.set_shader_parameter("wet_spot", Vector4(p.x, p.z, radius, wet))


## Everything added: hand the rooms to the shaders, and hang the fixtures.
func build_rooms() -> void:
	var r_a: Array[Vector4] = []
	var r_b: Array[Vector4] = []
	for r in rooms:
		r_a.append(r[0])
		r_b.append(r[1])
	var s_a: Array[Vector4] = []
	var s_b: Array[Vector4] = []
	var s_c: Array[Vector4] = []
	var s_d: Array[Vector4] = []
	for st in sets:
		s_a.append(st.a)
		s_b.append(st.b)
		s_c.append(st.c)
		s_d.append(st.d)
	var p_a: Array[Vector4] = []
	var p_b: Array[Vector4] = []
	for pt in portals:
		p_a.append(pt[0])
		p_b.append(pt[1])
	for arr in [r_a, r_b]:
		while arr.size() < 12:
			arr.append(Vector4.ZERO)
	for arr in [s_a, s_b, s_c, s_d]:
		while arr.size() < 16:
			arr.append(Vector4.ZERO)
	for arr in [p_a, p_b]:
		while arr.size() < 8:
			arr.append(Vector4.ZERO)
	assert(rooms.size() <= 12 and sets.size() <= 16 and portals.size() <= 8, "Level0Look: too many rooms/sets/portals")
	for m in _mats:
		m.set_shader_parameter("rl_rooms", rooms.size())
		m.set_shader_parameter("rl_room", r_a)
		m.set_shader_parameter("rl_room_b", r_b)
		m.set_shader_parameter("rl_sets", sets.size())
		m.set_shader_parameter("rl_set_a", s_a)
		m.set_shader_parameter("rl_set_b", s_b)
		m.set_shader_parameter("rl_set_c", s_c)
		m.set_shader_parameter("rl_set_d", s_d)
		m.set_shader_parameter("rl_portals", portals.size())
		m.set_shader_parameter("rl_portal_a", p_a)
		m.set_shader_parameter("rl_portal_b", p_b)
		m.set_shader_parameter("rl_pillar_a", _pillar_a)
		m.set_shader_parameter("rl_pillar_b", _pillar_b)
		m.set_shader_parameter("rl_pillar_room", _pillar_room)
	_atlas_tex.update(_atlas_img)
	_atlas_dirty = false
	# the fixtures: troffers and battens, one MultiMesh each
	var troffers: Array[Transform3D] = []
	var battens: Array[Transform3D] = []
	for s in sets.size():
		var st: Dictionary = sets[s]
		if st.tubes == 0 or st.d.y != LENS:
			continue
		var turn := Basis(Vector3.UP, PI * 0.5) if int(st.d.x) == CEIL_Z else Basis()
		for i in st.count.x:
			for j in st.count.y:
				if not _present(s, Vector2i(i, j)):
					continue
				var c := lamp_centre(s, Vector2i(i, j))
				if st.tubes == 3:
					troffers.append(Transform3D(turn, Vector3(c.x, c.y + 0.012, c.z)))
				else:
					battens.append(Transform3D(turn, Vector3(c.x, c.y + 0.062, c.z)))
	if not troffers.is_empty():
		_fixtures(_troffer_mesh(), troffers)
	if not battens.is_empty():
		_fixtures(_batten_mesh(), battens)
	# and the skirting
	for style in _outer:
		var mi := MeshInstance3D.new()
		mi.mesh = (_outer[style] as SurfaceTool).commit()
		mi.material_override = vinyl_mat if style == "vinyl" else trim_mat
		mi.layers = LAYER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(mi)
	_outer.clear()


func _fixtures(mesh: Mesh, xfs: Array[Transform3D]) -> void:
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


## A surface-mounted batten: a 1.24 m enamelled channel 60 mm deep, an opal diffuser underneath.
func _batten_mesh() -> ArrayMesh:
	var hx := 0.62
	var hz := 0.05
	var yb := -0.06
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(st, Vector3(-hx, 0, hz), Vector3(hx, 0, hz), Vector3(hx, yb, hz), Vector3(-hx, yb, hz), Vector3(0, 0, 1))
	_quad(st, Vector3(hx, 0, -hz), Vector3(-hx, 0, -hz), Vector3(-hx, yb, -hz), Vector3(hx, yb, -hz), Vector3(0, 0, -1))
	_quad(st, Vector3(hx, 0, hz), Vector3(hx, 0, -hz), Vector3(hx, yb, -hz), Vector3(hx, yb, hz), Vector3(1, 0, 0))
	_quad(st, Vector3(-hx, 0, -hz), Vector3(-hx, 0, hz), Vector3(-hx, yb, hz), Vector3(-hx, yb, -hz), Vector3(-1, 0, 0))
	var mesh := st.commit()
	mesh.surface_set_material(0, housing_mat)
	var sl := SurfaceTool.new()
	sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lx := 0.6
	var lz := 0.042
	_quad(sl, Vector3(-lx, yb - 0.002, lz), Vector3(lx, yb - 0.002, lz), Vector3(lx, yb - 0.002, -lz), Vector3(-lx, yb - 0.002, -lz), Vector3.DOWN,
		[Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	sl.commit(mesh)
	mesh.surface_set_material(1, strip_mat)
	return mesh


# ---------------------------------------------------------------- skirting outside the grid

func _outer_st(style: String) -> SurfaceTool:
	if not _outer.has(style):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_outer[style] = st
	return _outer[style]


## Skirting along both faces of a straight wall t thick, its centre line at `fixed` (z if along_x, else x),
## from p0 to p1. Each end: inset by the board's depth (it butts into a wall across it) or capped (a doorway).
func skirt_run(fixed: float, along_x: bool, p0: float, p1: float, t: float, style: String, cap0 := false, cap1 := false) -> void:
	var st := _outer_st(style)
	var along := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var side := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var from := p0 + (0.0 if cap0 else SKIRT_D)
	var to := p1 - (0.0 if cap1 else SKIRT_D)
	if to - from < 0.02:
		return
	for s in [-1.0, 1.0]:
		var out: Vector3 = side * s
		var o: Vector3 = (Vector3(0, 0, fixed) if along_x else Vector3(fixed, 0, 0)) + out * (t * 0.5)
		extrude(st, o, along, out, from, to, false)
		if cap0:
			cap(st, o, along, out, from, -along)
		if cap1:
			cap(st, o, along, out, to, along)


## Skirting round a free-standing box (a pillar, a stub of wall): centre c, half sizes hx, hz.
func skirt_box(c: Vector3, hx: float, hz: float, style: String) -> void:
	var st := _outer_st(style)
	for f in [[Vector3(1, 0, 0), hx, hz], [Vector3(-1, 0, 0), hx, hz], [Vector3(0, 0, 1), hz, hx], [Vector3(0, 0, -1), hz, hx]]:
		var out: Vector3 = f[0]
		var along := Vector3(out.z, 0, out.x).abs()
		extrude(st, Vector3(c.x, 0, c.z) + out * float(f[1]), along, out, -float(f[2]) - SKIRT_D, float(f[2]) + SKIRT_D, false)
