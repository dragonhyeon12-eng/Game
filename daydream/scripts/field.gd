class_name Field
extends Node3D
## Open ground: a landscape with one picture on it, and grass and flowers that are always round you (two squares of tufts, near and far).

var nx := 0
var nz := 0
var rect := Rect2()                     # x0, z0, width, depth
var h := PackedFloat32Array()
var _near: Array = []
var _far: Array = []
var _flowers: Array = []
const NEAR := 15.0
const FAR := 46.0
const BLOOM := 30.0


func setup(place: String, sun: Vector3, keep_off := Vector4.ZERO, gain := Vector3.ONE, tall := 1.0, flowers := 0.5, rich := 1.0) -> void:
	var b := FileAccess.get_file_as_bytes("res://places/%s_heights.bin" % place)
	nx = b.decode_s32(0); nz = b.decode_s32(4)
	rect = Rect2(b.decode_float(8), b.decode_float(12), b.decode_float(16) - b.decode_float(8), b.decode_float(20) - b.decode_float(12))
	var raw := b.slice(24, 24 + nx * nz * 4); h = raw.to_float32_array()
	var img := Image.create_from_data(nx, nz, false, Image.FORMAT_RF, raw); img.convert(Image.FORMAT_RH)
	var heights := ImageTexture.create_from_image(img)
	# (a height is stored at each corner of the grid, not in the middle of a pixel)
	var sx := rect.size.x * nx / (nx - 1.0); var sz := rect.size.y * nz / (nz - 1.0)
	var area := Vector4(rect.position.x - sx / nx * 0.5, rect.position.y - sz / nz * 0.5, 1.0 / sx, 1.0 / sz)
	var day := Kit.pic(place + "_ground")
	var v := {"heights": heights, "day": day, "area": area, "keep_off": keep_off, "sun": sun, "gain": gain, "rich": rich}
	_plant(v, tall, flowers)


## Level ground with nothing baked: grass everywhere except in `bare` (rectangles). `cell`: how finely that's drawn, in metres.
var _bare: Image = null
var _cell := 0.5
func level(at: Rect2, cell: float, bare: Array, colour: Color, sun: Vector3, tall := 1.0, flowers := 0.5, lawn := "") -> void:
	rect = at; _cell = cell; nx = 2; nz = 2; h = PackedFloat32Array([0, 0, 0, 0]); var w := int(at.size.x / cell); var d := int(at.size.y / cell)
	_bare = Image.create_empty(w, d, false, Image.FORMAT_RF); _bare.fill(Color(0, 0, 0))
	for r: Rect2 in bare: var a := ((r.position - at.position) / cell).floor(); _bare.fill_rect(Rect2i(Vector2i(a), Vector2i((r.size / cell).ceil())), Color(-1, 0, 0))
	var up := _bare.duplicate(); up.convert(Image.FORMAT_RH); var g := Image.create_empty(64, 64, true, Image.FORMAT_RGB8); var rng := RandomNumberGenerator.new(); rng.seed = 3
	for i in 64: for j in 64: var q := 0.90 + 0.20 * (0.5 + 0.5 * sin(i * 0.31 + 2.0 * sin(j * 0.17))) * (0.5 + 0.5 * cos(j * 0.27 + i * 0.11)); g.set_pixel(i, j, Color(colour.r * q, colour.g * q, colour.b * (2.0 - q)))
	g.generate_mipmaps(); var day: Texture2D = Kit.pic(lawn) if lawn != "" else null
	_plant({"heights": ImageTexture.create_from_image(up), "day": day if day else ImageTexture.create_from_image(g), "area": Vector4(at.position.x, at.position.y, 1.0 / at.size.x, 1.0 / at.size.y), "keep_off": Vector4.ZERO, "sun": sun, "gain": Vector3.ONE, "rich": 0.92}, tall, flowers)


func bare_at(p: Vector3) -> bool:
	if _bare == null: return false
	var x := int((p.x - rect.position.x) / _cell); var z := int((p.z - rect.position.y) / _cell)
	return x < 0 or z < 0 or x >= _bare.get_width() or z >= _bare.get_height() or _bare.get_pixel(x, z).r < -0.5


func _plant(v: Dictionary, tall: float, flowers: float) -> void:
	# five things growing: fine grass, a broader kind that keeps to its own places, seeding stalks, clover, and the coarse stuff further off
	for q in [[Kit.tuft(6, 0.31, 0.10, 0.0155, 3, 5), 2600, NEAR, 21, 1.0, 0.0, 0.45], [Kit.tuft(5, 0.36, 0.13, 0.021, 3, 15), 850, NEAR, 23, 1.0, 0.30, 0.5], [Kit.stalks(3, 0.62, 0.12, 25), 400, NEAR, 24, 1.0, 0.48, 1.0], [Kit.clover(7, 35), 360, NEAR, 25, 1.0, 0.50, 0.0],
			[Kit.tuft(6, 0.34, 0.30, 0.045, 2, 6), 3600, FAR, 22, 0.95, 0.0, 0.45], [Kit.tuft(4, 0.62, 0.22, 0.026, 2, 16), 850, FAR, 26, 0.95, 0.46, 1.0]]:
		var g := _square(q[0], q[1], q[2], "grass", v, q[3]); g.set_shader_parameter("side", q[2]); g.set_shader_parameter("tall", tall * q[4]); g.set_shader_parameter("patchy", q[5]); g.set_shader_parameter("patch_at", Vector2(q[3] * 7.3, q[3] * 3.1)); g.set_shader_parameter("dry", q[6])
		(_near if q[2] == NEAR else _far).append(g)
	var kinds := Kit.kinds(); var many := [640, 230, 150, 200, 0]; var part := [1.0, 0.55, 0.42, 0.45, 0.0]
	for i in 4:
		var m := _square(kinds[i][0], many[i], BLOOM, "meadow_flowers", v, 40 + i, kinds[i][1]); m.set_shader_parameter("side", BLOOM); m.set_shader_parameter("amount", flowers * part[i]); _flowers.append(m)


func _square(mesh: Mesh, n: int, side: float, sh: String, values: Dictionary, seed_: int, colours := []) -> ShaderMaterial:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = n
	var g := int(ceil(sqrt(n)))
	for i in n:                         # one to each little square, somewhere in it: even, never in rows
		var p := Vector3((i % g + rng.randf()) / g * side, 0, (int(i / float(g)) + rng.randf()) / g * side)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.72, 1.25)), p))
		mm.set_instance_color(i, Color.WHITE)
		if not colours.is_empty(): var c: Color = colours[rng.randi() % colours.size()]; mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, rng.randf()))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = Kit.shader(sh)
	for k in values: if m.shader.get_shader_uniform_list().any(func(u): return u.name == k): m.set_shader_parameter(k, values[k])
	mi.material_override = m; add_child(mi)
	return m


func follow(cam: Camera3D) -> void:
	var f := -cam.global_basis.z; var flat := Vector2(f.x, f.z); flat = flat.normalized() * minf(1.0, flat.length() * 1.6)
	var p := Vector2(cam.global_position.x, cam.global_position.z)
	for m in _near: m.set_shader_parameter("centre", p + flat * NEAR * 0.38)
	for m in _far: m.set_shader_parameter("centre", p + flat * FAR * 0.42)
	for m in _flowers: m.set_shader_parameter("centre", p + flat * BLOOM * 0.40)


func height(x: float, z: float) -> float:
	var u := clampf((x - rect.position.x) / rect.size.x * (nx - 1), 0.0, nx - 1.001); var v := clampf((z - rect.position.y) / rect.size.y * (nz - 1), 0.0, nz - 1.001)
	var i := int(u); var j := int(v); u -= i; v -= j; var k := j * nx + i
	return lerpf(lerpf(h[k], h[k + 1], u), lerpf(h[k + nx], h[k + nx + 1], u), v)


## Something more for every kind of plant here to know.
func also(values: Dictionary) -> void:
	for m in _near + _far + _flowers: for k in values: m.set_shader_parameter(k, values[k])


## Trees along the lines in `belts` ([from, to, metres between them, how much of it's gaps, which kinds]) and one by one (`alone`: [x, z, kind,
## size]). They're pictures, so keep them where nobody can walk round them. Kinds: shaders/growing.gdshaderinc.
func woods(belts: Array, alone: Array, gain := Vector3.ONE, seed_ := 5) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_; var all := []
	for b in belts:
		var from: Vector2 = b[0]; var to: Vector2 = b[1]; var n := int(from.distance_to(to) / b[2]); var drift := rng.randf() * 9.0
		for i in n:
			if 0.5 + 0.5 * sin(i * b[2] * 0.075 + drift) * cos(i * b[2] * 0.031 + drift * 2.0) < b[3] or rng.randf() < 0.10: continue
			var p := from.lerp(to, (i + rng.randf()) / n) + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-4.0, 4.0)); var k: int = b[4][rng.randi() % b[4].size()]; all.append([p.x, p.y, k, rng.randf_range(8.5, 14.0) if k != 4 else rng.randf_range(8.0, 11.0)])
	all.append_array(alone); all.sort_custom(func(p, q): return Vector2(p[0], p[1]).length_squared() < Vector2(q[0], q[1]).length_squared())
	var q := QuadMesh.new(); q.size = Vector2.ONE; q.center_offset = Vector3(0, 0.5, 0); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = all.size()
	for i in all.size(): var t: Array = all[i]; mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(t[0], height(t[0], t[1]) - 0.12, t[1]))); mm.set_instance_custom_data(i, Color(t[2], t[3], rng.randi() % 2, rng.randf()))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Kit.mat("wood", {"trees8": Kit.pic("trees"), "gain": gain}); mi.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)


## Something to stand on, over part of it.
func footing(part: Rect2, every := 1) -> void:
	var dx := rect.size.x / (nx - 1); var dz := rect.size.y / (nz - 1); var f := PackedVector3Array()
	var i0 := maxi(0, int((part.position.x - rect.position.x) / dx)); var i1 := mini(nx - 1 - every, int((part.end.x - rect.position.x) / dx)); var j0 := maxi(0, int((part.position.y - rect.position.y) / dz)); var j1 := mini(nz - 1 - every, int((part.end.y - rect.position.y) / dz))
	for j in range(j0, j1, every):
		for i in range(i0, i1, every):
			var q := func(a: int, b: int) -> Vector3: return Vector3(rect.position.x + a * dx, h[b * nx + a], rect.position.y + b * dz)
			var a: Vector3 = q.call(i, j); var b: Vector3 = q.call(i + every, j); var c: Vector3 = q.call(i + every, j + every); var d: Vector3 = q.call(i, j + every)
			f.append_array([a, b, c, a, c, d])
	var s := ConcavePolygonShape3D.new(); s.set_faces(f); s.backface_collision = true
	var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = s; body.add_child(cs); add_child(body)
