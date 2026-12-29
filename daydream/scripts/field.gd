class_name Field
extends Node3D
## Open ground: a landscape with one picture on it, and grass and flowers that are always round you (two squares of tufts, near and far).

var nx := 0
var nz := 0
var rect := Rect2()                     # x0, z0, width, depth
var h := PackedFloat32Array()
var _near: ShaderMaterial
var _far: ShaderMaterial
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
	_near = _square(Kit.tuft(6, 0.30, 0.10, 0.015, 3, 5), 3900, NEAR, "grass", v, 21); _near.set_shader_parameter("side", NEAR); _near.set_shader_parameter("tall", tall)
	_far = _square(Kit.tuft(6, 0.34, 0.30, 0.045, 2, 6), 5200, FAR, "grass", v, 22); _far.set_shader_parameter("side", FAR); _far.set_shader_parameter("tall", tall * 0.95)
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
	_near.set_shader_parameter("centre", p + flat * NEAR * 0.38); _far.set_shader_parameter("centre", p + flat * FAR * 0.42)
	for m in _flowers: m.set_shader_parameter("centre", p + flat * BLOOM * 0.40)


func height(x: float, z: float) -> float:
	var u := clampf((x - rect.position.x) / rect.size.x * (nx - 1), 0.0, nx - 1.001); var v := clampf((z - rect.position.y) / rect.size.y * (nz - 1), 0.0, nz - 1.001)
	var i := int(u); var j := int(v); u -= i; v -= j; var k := j * nx + i
	return lerpf(lerpf(h[k], h[k + 1], u), lerpf(h[k + nx], h[k + nx + 1], u), v)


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
