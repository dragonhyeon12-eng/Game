class_name Real
extends RefCounted
## The real meshes of a place, made ahead of time from the same shapes (tools/bake/place.py): places/<place>.real. Zipped; inside, a list of
## what there is (JSON), then for each mesh its points, normals, colours, the pattern's metres, where its light is, and its triangles.


static func read(place: String) -> Dictionary:
	var path := "res://places/%s.real" % place
	if not FileAccess.file_exists(path): return {}
	var raw := FileAccess.get_file_as_bytes(path); var all := raw.slice(8).decompress(raw.decode_u32(4), FileAccess.COMPRESSION_ZSTD); var head := all.decode_u32(0); var list: Array = JSON.parse_string(all.slice(4, 4 + head).get_string_from_utf8()); var at := 4 + head; var out := {}
	at += (4 - at % 4) % 4
	# everyone's points, then everyone's normals... (tools/bake/packed.py)
	var points := 0; var corners := 0; var plain := 0
	for m in list: if not m.has("boxes"):
		points += int(m.points); corners += int(m.corners); for q in m.get("less", []): plain += int(q[1])
	var parts: Array[PackedByteArray] = []; for q in [points * 12, points * 12, points * 16, points * 8, points * 8, corners * 4, plain * 4]: parts.append(all.slice(at, at + q)); at += q
	for i in [0, 5, 6]: parts[i] = _turned(parts[i])
	var p := 0; var c := 0; var l := 0
	for m in list:
		if m.has("boxes"): out[m.name] = m.boxes; continue
		var n: int = m.points; var t: int = m.corners; var a := []; a.resize(Mesh.ARRAY_MAX); var e := p + n
		a[Mesh.ARRAY_VERTEX] = parts[0].slice(p * 12, e * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = parts[1].slice(p * 12, e * 12).to_vector3_array(); a[Mesh.ARRAY_COLOR] = parts[2].slice(p * 16, e * 16).to_color_array()
		a[Mesh.ARRAY_TEX_UV] = parts[3].slice(p * 8, e * 8).to_vector2_array(); a[Mesh.ARRAY_TEX_UV2] = parts[4].slice(p * 8, e * 8).to_vector2_array(); a[Mesh.ARRAY_INDEX] = parts[5].slice(c * 4, (c + t) * 4).to_int32_array(); p = e; c += t
		var less := {}          # (plainer ones, for further off)
		for q in m.get("less", []): var many: int = q[1]; less[float(q[0])] = parts[6].slice(l * 4, (l + many) * 4).to_int32_array(); l += many
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], less)
		if m.has("glass"): mesh.set_meta("glass", true)
		if m.has("leaves"): mesh.set_meta("leaves", true)
		if m.has("tiny"): mesh.set_meta("near", 22.0)          # (not drawn from further off than this)
		if m.has("small"): mesh.set_meta("near", 52.0)
		if m.has("part"): mesh.set_meta("part", m.part)
		if not out.has(m.name): out[m.name] = []
		out[m.name].append(mesh)
	_stand(place, out); return out


static func _opened(path: String) -> Array:          # -> [everything in it, what there is, where the rest starts]
	var raw := FileAccess.get_file_as_bytes(path); var all := raw.slice(8).decompress(raw.decode_u32(4), FileAccess.COMPRESSION_ZSTD); var head := all.decode_u32(0); return [all, JSON.parse_string(all.slice(4, 4 + head).get_string_from_utf8()), (4 + head + 3) / 4 * 4]


## The models of a group (tools/bake/shelf.py), once each: name -> [points, normals, where in the picture, its triangles, plainer ones, plainer still]
static var _shelves := {}
static func shelf(g: String) -> Dictionary:
	if _shelves.has(g): return _shelves[g]
	var q := _opened("res://places/m_%s.real" % g); var all: PackedByteArray = q[0]; var at: int = q[2]; var out := {}; var n := 0; var c := 0; var l := 0; var part: Array[PackedByteArray] = []
	for m in q[1]: n += int(m.points); c += int(m.corners); for w in m.less: l += int(w[1])
	for w in [n * 12, n * 12, n * 8, c * 4, l * 4]: part.append(all.slice(at, at + w)); at += w
	for i in [0, 1, 3, 4]: part[i] = _turned(part[i])
	n = 0; c = 0; l = 0
	for m in q[1]:
		var e := n + int(m.points); var f := c + int(m.corners); var tris := [part[3].slice(c * 4, f * 4).to_int32_array()]; for w in m.less: tris.append(part[4].slice(l * 4, (l + int(w[1])) * 4).to_int32_array()); l += int(w[1])
		while tris.size() < 3: tris.append(tris[-1])
		out[m.name] = [part[0].slice(n * 12, e * 12).to_vector3_array(), part[1].slice(n * 12, e * 12).to_vector3_array(), part[2].slice(n * 8, e * 8).to_vector2_array(), tris]; n = e; c = f
	_shelves[g] = out; return out


## One of them by itself, for something you can pick up.
static func shelf_mesh(g: String, n: String) -> ArrayMesh:
	var s: Array = shelf(g)[n]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = s[0]; a[Mesh.ARRAY_NORMAL] = s[1]; a[Mesh.ARRAY_TEX_UV] = s[2]; a[Mesh.ARRAY_INDEX] = s[3][0]; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m


## The models that stand in a place, with the light each of their points gets there (tools/bake/stand.py): a mesh to each square.
static func _stand(place: String, out: Dictionary) -> void:
	var path := "res://places/%s_models.real" % place
	if not FileAccess.file_exists(path): return
	var q := _opened(path); var all: PackedByteArray = q[0]; var n := 0; for c in q[1].cells: n += int(c.points)
	var c0: int = q[2]; var u0 := c0 + n * 16; var x0 := u0 + n * 8; var more: bool = q[1].lamps > 0; var at := 0
	for c in q[1].cells:
		var many := int(c.points); var from := shelf(c.group); var p := PackedVector3Array(); var m := PackedVector3Array(); var u := PackedVector2Array(); var tris: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
		for i in c["items"]:
			var s: Array = from[i[0]]; var t: Array = i[1]; var b := Basis(Vector3(t[0], t[4], t[8]), Vector3(t[1], t[5], t[9]), Vector3(t[2], t[6], t[10])); var off := p.size(); p.append_array(Transform3D(b, Vector3(t[3], t[7], t[11])) * s[0]); m.append_array(Transform3D(b.inverse().transposed(), Vector3.ZERO).orthonormalized() * s[1] if absf(b.x.length() - b.y.length()) < 0.001 and absf(b.x.length() - b.z.length()) < 0.001 else _leant(b, s[1])); u.append_array(s[2]); var turned := b.determinant() < 0.0
			for k in 3:
				var x: PackedInt32Array = s[3][k]; var y := PackedInt32Array(); y.resize(x.size()); if turned: for j in range(0, x.size(), 3): y[j] = x[j] + off; y[j + 1] = x[j + 2] + off; y[j + 2] = x[j + 1] + off
				else: for j in x.size(): y[j] = x[j] + off
				tris[k].append_array(y)
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = m; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = tris[0]; a[Mesh.ARRAY_COLOR] = all.slice(c0 + at * 16, c0 + (at + many) * 16).to_color_array(); a[Mesh.ARRAY_TEX_UV2] = all.slice(u0 + at * 8, u0 + (at + many) * 8).to_vector2_array(); var how: int = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if more else 0
		if more: a[Mesh.ARRAY_CUSTOM0] = all.slice(x0 + at * 16, x0 + (at + many) * 16).to_float32_array()          # (two to a number: this renderer only gets one of every four bytes)
		var less := {}; if tris[1].size() < tris[0].size(): less[0.008] = tris[1]
		if tris[2].size() < tris[1].size(): less[0.036] = tris[2]
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], less, how); mesh.set_meta("model", c.group); at += many
		if c.has("tiny"): mesh.set_meta("near", 20.0)
		if c.has("small"): mesh.set_meta("near", 48.0)
		if c.has("part"): mesh.set_meta("part", c.part)
		if not out.has(c.name): out[c.name] = []
		out[c.name].append(mesh)


static func _leant(b: Basis, n: PackedVector3Array) -> PackedVector3Array:          # (made longer one way than another)
	var t := b.inverse().transposed(); var out := n.duplicate(); for i in n.size(): out[i] = (t * n[i]).normalized()
	return out


## What a group of models is drawn with, where everything else is drawn with `like`: the same light, the same air.
static var _coats := {}
static func coat(g: String, like: ShaderMaterial) -> ShaderMaterial:
	var k := [g, like]; if _coats.has(k): return _coats[k]
	var m := Kit.mat("model", {"coat": Kit.pic("m_" + g), "relief": Kit.pic("m_%s_relief" % g)}); for u in m.shader.get_shader_uniform_list(): if not u.name in ["coat", "relief"] and Kit.knows(like.shader, u.name): var v = like.get_shader_parameter(u.name); if v != null: m.set_shader_parameter(u.name, v)
	_coats[k] = m; return m


## Something about a place's light has changed: for everything drawn with `like`, and its models.
static func tell(like: ShaderMaterial, what: String, v) -> void:
	like.set_shader_parameter(what, v); for k in _coats: if k[1] == like: _coats[k].set_shader_parameter(what, v)


## These were kept a byte at a time: twelve rows, one for each byte of a point. On its side, that's a picture of the points again.
static func _turned(b: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	for at in range(0, b.size(), 1365 * 12): var one := b.slice(at, at + 1365 * 12); var img := Image.create_from_data(one.size() / 12, 12, false, Image.FORMAT_R8, one); img.rotate_90(CLOCKWISE); out.append_array(img.get_data())
	return out


static var _layers := {}
## The tiling materials: one picture with all of them side by side, as layers.
static func stuff(n: String) -> Texture2DArray:
	if _layers.has(n): return _layers[n]
	var img := Kit.pic(n).get_image(); img.convert(Image.FORMAT_RGBA8); img.clear_mipmaps(); var s := img.get_width() / 6; var l: Array[Image] = []
	for i in img.get_height() / s * 6: var one := img.get_region(Rect2i((i % 6) * s, (i / 6) * s, s, s)); one.generate_mipmaps(); l.append(one)
	var a := Texture2DArray.new(); a.create_from_images(l); _layers[n] = a; return a
