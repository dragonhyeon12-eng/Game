class_name Impostor
## LOW graphics: billboard impostors. A tree is tens of thousands of triangles; past SWAP metres it's a few dozen
## pixels wide. So out there it's a cardboard cut-out: one flat picture, turned to face you. It costs next to
## nothing, so trees can go on standing far beyond where they used to vanish.

const DIR := "res://assets/impostors/"
const SWAP := 46.0                   # metres (to the middle of a stand of trees)
const FAR := 220.0

static var _made := {}


## [half width, bottom, top] of the picture's frame, in the tree's own metres.
static func frame(slot: String) -> Vector3:
	var box := AABB()
	for p in Props.parts(slot):
		var b: AABB = (p[1] as Transform3D) * (p[0] as Mesh).get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	return Vector3(maxf(absf(box.position.x), absf(box.end.x)) * 1.03, box.position.y, box.end.y + box.size.y * 0.02)


## The cut-out of a tree, or null if there's no picture of it.
static func mesh(slot: String) -> Mesh:
	if _made.has(slot):
		return _made[slot]
	var m: ArrayMesh = null
	if ResourceLoader.exists(DIR + slot + ".png"):
		var f := frame(slot)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for c in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
			st.set_uv(c)
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3((c.x * 2.0 - 1.0) * f.x, lerpf(f.z, f.y, c.y), 0.0))
		m = st.commit()
		m.custom_aabb = AABB(Vector3(-f.x, f.y, -f.x), Vector3(f.x * 2.0, f.z - f.y, f.x * 2.0))
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scripts/render/impostor.gdshader")
		mat.set_shader_parameter("picture", load(DIR + slot + ".png"))
		FastLook.wants_lamps(mat)
		m.surface_set_material(0, mat)
	_made[slot] = m
	return m
