class_name Fowl
## Birds, put together: a big white one and a small brown one (tools/bake/shelf_birds.py), sitting or flying. shaders/bird.gdshader moves them.

const KINDS := {
	"gull": {"shoulder": Vector3(0.040, 0.020, -0.045), "out": Vector3(0.205, 0.002, -0.030), "neck": Vector3(0.0, 0.190, -0.09), "head": [0.180, 0.212, -0.04, -0.09]},
	"small": {"shoulder": Vector3(0.018, 0.010, -0.018), "out": Vector3(0.052, 0.001, -0.008), "neck": Vector3(0.0, 0.066, -0.026), "head": [0.062, 0.076, -0.006, -0.022]}}
static var _made := {}


## `far`: 0, 1 or 2, for ones that are never near.
static func mesh(kind: String, flying: bool, far := 0) -> ArrayMesh:
	var id := "%s %s %d" % [kind, flying, far]
	if _made.has(id): return _made[id]
	var g := Real.shelf("birds"); var k: Dictionary = KINDS[kind]; var p := PackedVector3Array(); var m := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var f := PackedInt32Array()
	var put := func(n: String, off: Vector3, side: float, part: float) -> void:
		var q: Array = g[kind + n]; var o := p.size(); var flip := Vector3(side, 1, 1)
		for i in q[0].size():
			var v: Vector3 = q[0][i]; p.append((v + off) * flip); m.append(q[1][i] * flip); u.append(q[2][i]); var h: Array = k.head; w.append(Vector2(part * side, 0.0 if flying else smoothstep(h[0], h[1], v.y) * smoothstep(h[2], h[3], v.z)))
		var t: PackedInt32Array = q[3][far]; for i in range(0, t.size(), 3): f.append(o + t[i]); f.append(o + t[i + (1 if side > 0 else 2)]); f.append(o + t[i + (2 if side > 0 else 1)])
	if flying: put.call("_flying", Vector3.ZERO, 1.0, 0.0); for s in [1.0, -1.0]: put.call("_wing_in", k.shoulder, s, 1.0); put.call("_wing_out", k.shoulder + k.out, s, 2.0)
	else: put.call("_sitting", Vector3.ZERO, 1.0, 0.0)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = m; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w; a[Mesh.ARRAY_INDEX] = f; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if far > 1: out = _rough(out)
	out.custom_aabb = out.get_aabb().grow(out.get_aabb().size.x * 0.25); _made[id] = out; return out


## The same with a tenth of the triangles: points that are close together are made one. For ones that are specks.
static func _rough(m: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var w: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]; var one := m.get_aabb().size.z / 9.0; var at := {}; var to := PackedInt32Array(); to.resize(p.size())
	for i in p.size(): var k := Vector4i(roundi(p[i].x / one * (1.0 if absf(w[i].x) < 0.5 else 0.7)), roundi(p[i].y / one), roundi(p[i].z / one), int(w[i].x)); to[i] = at.get_or_add(k, i)
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var g := PackedInt32Array(); var had := {}
	for i in range(0, f.size(), 3):
		var q := [to[f[i]], to[f[i + 1]], to[f[i + 2]]]; if q[0] == q[1] or q[1] == q[2] or q[0] == q[2]: continue
		var s := q.duplicate(); s.sort(); var flat: bool = absf(w[q[0]].x) > 0.5; var k := [s, (p[q[1]] - p[q[0]]).cross(p[q[2]] - p[q[0]]).y > 0.0 if flat else false]; if had.has(k): continue
		had[k] = true; g.append_array(q)
	a[Mesh.ARRAY_INDEX] = g; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return out


## `light`: above, below, key, to_key, as in the place.
static func mat(kind: String, light := {}) -> ShaderMaterial:
	var k: Dictionary = KINDS[kind]; var v := {"coat": Kit.pic("m_birds"), "relief": Kit.pic("m_birds_relief"), "shoulder": k.shoulder, "wrist": k.shoulder + k.out, "neck": k.neck}; v.merge(light, true); return Kit.mat("bird", v)


static func light(p: Node) -> Dictionary:
	var v := {}
	if "look" in p and p.look != null: for k in ["above", "below", "key", "to_key"]: var q = p.look.get_shader_parameter(k); if q != null: v[k] = q
	for k in p.hands_light: v[k] = p.hands_light[k]
	return v


## One that sits there and looks about.
static func sitting(to: Node, kind: String, at: Vector3, turn := 0.0, size := 1.0) -> Node3D: return many(to, kind, false, [Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)], mat(kind, light(to)))


## A lot of them.
static func many(to: Node, kind: String, flying: bool, at: Array, m: ShaderMaterial, far := 0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh(kind, flying, far); mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, at[i]); mm.set_instance_custom_data(i, Color(fposmod(i * 0.6180339 + at[i].origin.x * 0.137, 1.0), 0, 0, 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(mi); return mi


## One that flies and can come down: {n, fly, sit, mat}
static func flier(to: Node, kind: String, size: float) -> Dictionary:
	var n := Node3D.new(); to.add_child(n); n.scale = Vector3.ONE * size; var out := {"n": n, "mat": mat(kind, light(to))}
	for k in ["fly", "sit"]: var mi := MeshInstance3D.new(); mi.mesh = mesh(kind, k == "fly"); mi.material_override = out.mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi); out[k] = mi
	out.sit.visible = false; return out
