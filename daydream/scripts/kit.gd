class_name Kit
extends RefCounted
## Small shared makers: materials, tufts, flowers, pictures.

static var _shaders := {}
static var _meshes := {}


static func shader(n: String) -> Shader:
	if not _shaders.has(n): _shaders[n] = load("res://shaders/%s.gdshader" % n)
	return _shaders[n]


static func mat(n: String, values := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader(n)
	for k in values: m.set_shader_parameter(k, values[k])
	return m


## The evening picture, or the day one if there isn't any.
static func later(n: String, end: String) -> Texture2D:
	var t = pic(n + end)
	return t if t else pic(n)


static func pic(n: String) -> Texture2D:
	return load("res://places/%s.png" % n) if ResourceLoader.exists("res://places/%s.png" % n) else null


static func v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## `blades` blades of grass from one root. UV.y is how far up; COLOR.r is a number of its own; the root's at the origin.
static func tuft(blades: int, high: float, spread: float, width: float, segments: int, seed_: int, colours := []) -> ArrayMesh:
	var key := "t%d_%.2f_%.2f_%.3f_%d_%d_%d" % [blades, high, spread, width, segments, seed_, colours.size()]
	if _meshes.has(key): return _meshes[key]
	var rng := RandomNumberGenerator.new(); rng.seed = seed_
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 0
	for b in blades:
		var a := TAU * b / blades + rng.randf_range(-0.5, 0.5); var out := Vector3(cos(a), 0, sin(a)); var side := Vector3(-out.z, 0, out.x).rotated(Vector3.UP, rng.randf_range(-0.7, 0.7))
		var at := out * spread * rng.randf_range(0.1, 1.0); var h := high * rng.randf_range(0.60, 1.0); var lean := h * rng.randf_range(0.10, 0.55); var w := width * rng.randf_range(0.7, 1.15); var r := rng.randf()
		for i in segments + 1:
			var t := float(i) / segments; var p := at + out * lean * t * t + Vector3.UP * h * (t - 0.12 * t * t)
			var half := side * w * 0.5 * (1.0 - t * 0.55 if i < segments else 0.0); var c := Color(r, r, r, 1)
			if not colours.is_empty():
				var lo: Color = colours[0]; var hi: Color = colours[1]; c = lo.lerp(hi, t) * (0.86 + r * 0.28); c.a = 1.0
			for s in ([-1, 1] if i < segments else [0]):
				st.set_color(c); st.set_uv(Vector2(0.5, t)); st.add_vertex(p + half * s)
		for i in segments:
			var k := n + i * 2
			if i < segments - 1:
				for q in [k, k + 1, k + 2, k + 1, k + 3, k + 2]: st.add_index(q)
			else:
				for q in [k, k + 1, k + 2]: st.add_index(q)
		n += segments * 2 + 1
	var m := st.commit(); _meshes[key] = m
	return m


## A few tall stalks, each with a head of seeds: ears that nod. COLOR.g: how much of it's straw.
static func stalks(many: int, high: float, spread: float, seed_: int) -> ArrayMesh:
	var key := "s%d_%.2f_%.2f_%d" % [many, high, spread, seed_]
	if _meshes.has(key): return _meshes[key]
	var rng := RandomNumberGenerator.new(); rng.seed = seed_; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in many:
		var a := rng.randf() * TAU; var out := Vector3(cos(a), 0, sin(a)); var at := out * spread * rng.randf(); var h := high * rng.randf_range(0.65, 1.0); var lean := h * rng.randf_range(0.10, 0.32); var r := rng.randf(); var side := Vector3(-out.z, 0, out.x)
		var on := func(t: float) -> Vector3: return at + out * lean * t * t + Vector3.UP * h * (t - 0.10 * t * t)
		var put := func(p: Vector3, t: float, straw: float): st.set_color(Color(r, straw, r, 1)); st.set_uv(Vector2(0.5, t)); st.add_vertex(p)
		var w := side * 0.0032
		for q in [[0.0, 0.5], [0.5, 0.86]]:
			var p0: Vector3 = on.call(q[0]); var p1: Vector3 = on.call(q[1])
			for v in [[p0 - w, q[0]], [p0 + w, q[0]], [p1 + w, q[1]], [p0 - w, q[0]], [p1 + w, q[1]], [p1 - w, q[1]]]: put.call(v[0], v[1], v[1] * 0.5)
		for i in 6:                     # the ear: little scales, one side then the other
			var t := 0.80 + i * 0.036; var p: Vector3 = on.call(t); var s := side if i % 2 else -side; var k := 1.0 - absf(i - 2.2) * 0.17
			put.call(p, t, 0.8); put.call(p + s * 0.016 * k + Vector3.UP * 0.012, t, 0.9); put.call(p + s * 0.005 + Vector3.UP * 0.036 * k + out * 0.006, minf(t + 0.04, 1.0), 1.0)
	var m := st.commit(); _meshes[key] = m; return m


## A low plant with round leaves in threes: clover.
static func clover(many: int, seed_: int) -> ArrayMesh:
	var key := "c%d_%d" % [many, seed_]
	if _meshes.has(key): return _meshes[key]
	var rng := RandomNumberGenerator.new(); rng.seed = seed_; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in many:
		var a := rng.randf() * TAU; var h := rng.randf_range(0.07, 0.15); var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.02, 0.17); var top := at + Vector3(cos(a) * 0.02, h, sin(a) * 0.02); var r := rng.randf(); var turn := rng.randf() * TAU; var size := rng.randf_range(0.024, 0.040)
		var put := func(p: Vector3, up: float): st.set_color(Color(r, 0, r, 1)); st.set_uv(Vector2(0.5, up)); st.add_vertex(p)
		for l in 3:
			var o := Vector3(cos(turn + l * TAU / 3), 0.10, sin(turn + l * TAU / 3)); var s := Vector3(-o.z, 0, o.x)
			var tip := top + o * size * 1.35; var p1 := top + o * size * 0.8 + s * size * 0.62 + Vector3.UP * 0.006; var p2 := top + o * size * 0.8 - s * size * 0.62 + Vector3.UP * 0.006
			for v in [[top, 0.35], [p1, 0.75], [tip, 0.55], [top, 0.35], [tip, 0.55], [p2, 0.75]]: put.call(v[0], v[1])
	var m := st.commit(); _meshes[key] = m; return m


## One flower: a stem with a leaf or two, a cup of petals, a heart. COLOR.a tells petals (1) from the rest (0); petals are white, to be tinted.
static func flower(petals: int, r: float, high: float, cup: float, pointed: float, heart: Color, layers := 1, seed_ := 1) -> ArrayMesh:
	var key := "f%d_%.3f_%.2f_%.2f_%.2f_%d_%d" % [petals, r, high, cup, pointed, layers, seed_]
	if _meshes.has(key): return _meshes[key]
	var rng := RandomNumberGenerator.new(); rng.seed = seed_ * 7 + 3
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, top: float):
		for q in [[a, ca], [b, cb], [c, cc]]:
			st.set_color(q[1]); st.set_uv(Vector2(0, clampf((q[0] as Vector3).y / top, 0, 1))); st.add_vertex(q[0])
	var green := Color(0.42, 0.56, 0.22, 0.0); var dark := Color(0.25, 0.38, 0.14, 0.0)
	var bend := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) * high; var top := Vector3(0, high, 0) + bend; var mid := Vector3(0, high * 0.55, 0) + bend * 0.25
	for a in [0.0, 1.571]:
		var s := Vector3(cos(a), 0, sin(a)) * 0.0042
		tri.call(-s, s, mid + s, dark, dark, green, high); tri.call(-s, mid + s, mid - s, dark, green, green, high)
		tri.call(mid - s, mid + s, top + s * 0.7, green, green, green, high); tri.call(mid - s, top + s * 0.7, top - s * 0.7, green, green, green, high)
	for i in 2:
		var a := rng.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)); var w := Vector3(-o.z, 0, o.x) * 0.011; var y := Vector3(0, high * (0.10 + 0.22 * i), 0)
		tri.call(y, y + o * 0.05 + w + Vector3(0, 0.035, 0), y + o * 0.10 + Vector3(0, 0.050, 0), dark, green, green, high); tri.call(y, y + o * 0.10 + Vector3(0, 0.050, 0), y + o * 0.05 - w + Vector3(0, 0.035, 0), dark, green, green, high)
	var tilt := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.10, 0.42))
	for l in layers:
		var rr := r * (1.0 - 0.28 * l); var up := cup * (1.0 + 0.7 * l)
		for i in petals:
			var a := TAU * (i + 0.5 * l) / petals + rng.randf_range(-0.06, 0.06); var o := Vector3(cos(a), 0, sin(a)); var w := Vector3(-o.z, 0, o.x) * rr * sin(PI / petals) * (1.18 if pointed < 0.5 else 0.95)
			var k := rng.randf_range(0.92, 1.05)
			var p0 := top + tilt * (o * rr * 0.14); var p1 := top + tilt * (o * rr * 0.62 + w + Vector3.UP * up * rr * 0.55); var p2 := top + tilt * (o * rr * 0.62 - w + Vector3.UP * up * rr * 0.55)
			var p3 := top + tilt * (o * rr * k + w * (0.52 * (1.0 - pointed)) + Vector3.UP * up * rr * 0.80); var p4 := top + tilt * (o * rr * k - w * (0.52 * (1.0 - pointed)) + Vector3.UP * up * rr * 0.80)
			var ci := Color(0.80, 0.80, 0.80, 1); var cm := Color(0.94, 0.94, 0.94, 1); var co := Color(1, 1, 1, 1); var j := 0.94 + 0.08 * (i % 2)
			ci = Color(ci.r * j, ci.g * j, ci.b * j, 1); cm = Color(cm.r * j, cm.g * j, cm.b * j, 1)
			tri.call(p0, p1, p2, ci, cm, cm, high); tri.call(p1, p3, p2, cm, co, cm, high); tri.call(p2, p3, p4, cm, co, co, high)
	var h := heart; h.a = 0.0; var hd := heart.darkened(0.25); hd.a = 0.0
	for i in 6:
		var a := TAU * i / 6; var b := TAU * (i + 1) / 6
		tri.call(top + tilt * Vector3(0, r * 0.22, 0), top + tilt * Vector3(cos(a) * r * 0.25, r * 0.05, sin(a) * r * 0.25), top + tilt * Vector3(cos(b) * r * 0.25, r * 0.05, sin(b) * r * 0.25), h, hd, hd, high)
	var m := st.commit(); _meshes[key] = m
	return m


## The kinds of flower: a mesh, and the colours its petals come in.
static func kinds() -> Array:
	return [
		[flower(13, 0.036, 0.30, 0.22, 0.15, Color(0.96, 0.74, 0.20), 1, 1), [Color(1.0, 0.99, 0.96), Color(1.0, 0.97, 0.95)]],                              # daisy
		[flower(5, 0.028, 0.24, 0.75, 0.0, Color(0.90, 0.66, 0.14), 1, 2), [Color(1.0, 0.86, 0.28), Color(1.0, 0.92, 0.50)]],                               # buttercup
		[flower(8, 0.048, 0.42, 0.20, 0.05, Color(0.94, 0.72, 0.22), 1, 3), [Color(1.0, 0.76, 0.84), Color(0.96, 0.62, 0.74), Color(1.0, 0.93, 0.95)]],      # cosmos
		[flower(5, 0.017, 0.20, 0.15, 0.0, Color(0.98, 0.90, 0.50), 1, 4), [Color(0.66, 0.78, 1.0), Color(0.76, 0.74, 1.0)]],                               # forget-me-not
		[flower(6, 0.036, 0.34, 1.25, 0.35, Color(0.98, 0.86, 0.50), 2, 5), [Color(1.0, 0.70, 0.56), Color(1.0, 0.82, 0.66), Color(0.86, 0.72, 0.96)]],      # tulip-ish
	]


static func ripples() -> Texture2D: return load("res://places/ripples.png")
static func caustic() -> Texture2D: return load("res://places/caustic.png")
static func grain() -> Texture2D: return load("res://places/grain.png")
static func relief() -> Texture2D: return load("res://places/relief.png")


static var _known := {}
## Has this shader got a value called that?
static func knows(s: Shader, k: String) -> bool:
	if not _known.has(s): var d := {}; _known[s] = d; for u in s.get_shader_uniform_list(): d[u.name] = true
	return _known[s].has(k)


## Another like it. (duplicate() writes down every setting nobody's made as if somebody had, and then nobody can make it any more: no sunbeams, no reflections)
static func twin(m: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new(); o.shader = m.shader; o.render_priority = m.render_priority
	for u in m.shader.get_shader_uniform_list(): var v = m.get_shader_parameter(u.name); if v != null: o.set_shader_parameter(u.name, v)
	return o


## An all-round picture of a plain sky over plain ground, for things to reflect where nobody's taken one.
static func plain_sky(top: Color, low: Color, ground: Color) -> Texture2D:
	var img := Image.create(4, 64, false, Image.FORMAT_RGB8)
	for y in 64: for x in 4: img.set_pixel(x, y, low.lerp(top, smoothstep(0.0, 1.0, 1.0 - y / 31.0)) if y < 32 else ground)
	img.generate_mipmaps(); return ImageTexture.create_from_image(img)


## Sprays of leaves or blossom, gathered on what they grow on (tools/bake/planting.py, tools/bake/cherry.py). how: what shaders/foliage.gdshader wants to know.
static func sprays(file: String, picture: String, how: Dictionary) -> MeshInstance3D:
	var f := FileAccess.open("res://places/%s.bin" % file, FileAccess.READ); var n := f.get_32(); var m := f.get_32(); var all := []; all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array(); all[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array(); all[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array(); all[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array(); all[Mesh.ARRAY_INDEX] = f.get_buffer(m * 4).to_int32_array()
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all); var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat("foliage", {"leaves": pic(picture)}.merged(how)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return mi
