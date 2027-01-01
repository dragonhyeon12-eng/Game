class_name Litter
extends Node3D
## What lies about on the floors: pebbles and chips, dead leaves, paper, twigs. Hundreds of them in a few draws, put down by the graphics chip in a
## square round you (shaders/litter.gdshaderinc) from a picture of the floors (tools/bake/floors.py). `place.litter` says what there is here.

const BOX := [9.0, 14.0, 13.0]
const MANY := [1000, 620, 200]
const WHATS := ["stones", "flats", "twigs"]
var place
var _all: Array = []                    # [MultiMesh, its material, its shadow's]
var _down: Array = []                   # the storeys: how high each is
var _storey := -1


static func begin(p) -> Litter:
	if p.litter.is_empty(): return null
	var pic := Kit.pic(p.made_as() + "_floors"); if pic == null: return null
	var l := Litter.new(); l.place = p; l.name = "litter"; p.add_child(l); l._make(pic); return l


func _make(pic: Texture2D) -> void:
	var v: Dictionary = place.litter; var of: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://places/floors.bin"))[place.made_as()]; var at: Array = of.at; _down = of.storeys                 # at: where the picture starts (x, z), how big a square is, how many across
	var share := {"floors": pic, "grain": Kit.grain(), "floors_at": Vector3(at[0], at[1], 1.0 / at[2]), "floors_n": Vector3(at[3], pic.get_height() / _down.size(), 0), "wind": v.get("wind", Vector2.ZERO), "papers": v.get("papers", 0.3), "big": v.get("big", 1.0)}
	var rng := RandomNumberGenerator.new(); rng.seed = 37
	for i in 3:
		var much = v.get(WHATS[i], Vector3.ZERO); if much == Vector3.ZERO: continue
		var m := Kit.mat("litter", share.merged({"what": i, "much": much, "box": BOX[i]})); var d := Kit.mat("litter_shade", share.merged({"what": i, "much": much, "box": BOX[i], "fall_to": v.get("fall_to", Vector2.ZERO)})); d.render_priority = 1
		for k in ["stone_a", "stone_b", "chip", "chips", "leaf_a", "leaf_b", "paper"]: if v.has(k): m.set_shader_parameter(k, v[k])
		var look = place.get("look")
		if look:
			for k in ["light", "light2", "light3", "from_above", "shade_at", "shade_out", "on2", "on3", "on_c", "dyes", "dyed", "many", "lit", "bright", "outside"]: var w = look.get_shader_parameter(k); if w != null: m.set_shader_parameter(k, w)
			if "shade_out" in place: m.set_shader_parameter("shade_out", place.shade_out)
			Real._coats[["litter%d" % i, look]] = m                                    # (so it's told when a lamp goes on)
		for from in [place.beams, place.room]: for k in from: if Kit.knows(m.shader, k) and m.get_shader_parameter(k) == null: m.set_shader_parameter(k, from[k])
		var mesh: ArrayMesh = [_stone, _sheet, _twig][i].call(); mesh.surface_set_material(0, m); mesh.surface_set_material(1, d)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = int(MANY[i] * 1.6)
		for j in mm.instance_count: mm.set_instance_transform(j, Transform3D.IDENTITY); mm.set_instance_custom_data(j, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.custom_aabb = AABB(Vector3.ONE * -900, Vector3.ONE * 1800); add_child(mi); _all.append([mm, m, d, MANY[i], mi])
	like()


func like() -> void:
	var t := Keep.tier(); visible = t > Lens.LOW
	for a in _all: a[0].visible_instance_count = int(a[3] * [0.0, 0.5, 1.0, 1.6][t])


## Which floor you're on.
func _process(_d: float) -> void:
	if not visible or _down.size() < 2: return
	var y: float = place.main.walker.position.y + 0.6; var best := 0
	for i in _down.size(): if _down[i] < y and (_down[i] > _down[best] or _down[best] > y): best = i
	if best == _storey: return
	_storey = best
	for a in _all: for m in [a[1], a[2]]: var n: Vector3 = m.get_shader_parameter("floors_n"); n.z = best; m.set_shader_parameter("floors_n", n)


# ---- the shapes: each with a flat square after it, for its shadow
func _with_shade(p: PackedVector3Array, n: PackedVector3Array, u: PackedVector2Array, t: PackedInt32Array) -> ArrayMesh:
	var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = t; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	a = []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)]); a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]); a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3]); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m


func _stone() -> ArrayMesh:
	var g := (1.0 + sqrt(5.0)) / 2.0; var p := PackedVector3Array()
	for s in [-1.0, 1.0]: for q in [-g, g]: p.append(Vector3(0, s, q).normalized()); p.append(Vector3(s, q, 0).normalized()); p.append(Vector3(q, 0, s).normalized())
	var t := PackedInt32Array(); var l := 1.0 / sin(TAU / 5.0) * 1.001
	for i in 12: for j in range(i + 1, 12): for k in range(j + 1, 12): if p[i].distance_to(p[j]) < l and p[j].distance_to(p[k]) < l and p[i].distance_to(p[k]) < l: t.append_array([i, j, k])
	var u := PackedVector2Array(); u.resize(12); return _with_shade(p, p, u, t)


func _sheet() -> ArrayMesh:
	var p := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var t := PackedInt32Array()
	for j in 4: for i in 5: p.append(Vector3(i / 2.0 - 1.0, 0, j / 1.5 - 1.0)); n.append(Vector3.UP); u.append(Vector2(i / 4.0, j / 3.0))
	for j in 3: for i in 4: var a := j * 5 + i; t.append_array([a, a + 1, a + 6, a, a + 6, a + 5])
	return _with_shade(p, n, u, t)


func _twig() -> ArrayMesh:
	var p := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var t := PackedInt32Array()
	for i in 5: for k in 3: var a := k * TAU / 3.0; var v := Vector3(0, cos(a), sin(a)); p.append(Vector3(i / 2.0 - 1.0, v.y, v.z)); n.append(v); u.append(Vector2(i / 4.0, k / 3.0))
	for i in 4: for k in 3: var a := i * 3 + k; var b := i * 3 + (k + 1) % 3; t.append_array([a, b, b + 3, a, b + 3, a + 3])
	return _with_shade(p, n, u, t)
