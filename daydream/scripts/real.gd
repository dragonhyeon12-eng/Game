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
		if m.has("tiny"): mesh.set_meta("near", 32.0)          # (not drawn from further off than this)
		if m.has("small"): mesh.set_meta("near", 80.0)
		if m.has("part"): mesh.set_meta("part", m.part)
		if not out.has(m.name): out[m.name] = []
		out[m.name].append(mesh)
	return out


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
