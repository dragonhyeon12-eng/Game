class_name Real
extends RefCounted
## The real meshes of a place, made ahead of time from the same shapes (tools/bake/place.py): places/<place>.real. Zipped; inside, a list of
## what there is (JSON), then for each mesh its points, normals, colours, the pattern's metres, where its light is, and its triangles.


static func read(place: String) -> Dictionary:
	var path := "res://places/%s.real" % place
	if not FileAccess.file_exists(path): return {}
	var raw := FileAccess.get_file_as_bytes(path); var all := raw.slice(4).decompress(raw.decode_u32(0), FileAccess.COMPRESSION_DEFLATE); var head := all.decode_u32(0); var list: Array = JSON.parse_string(all.slice(4, 4 + head).get_string_from_utf8()); var at := 4 + head; var out := {}
	at += (4 - at % 4) % 4
	for m in list:
		if m.has("boxes"): out[m.name] = m.boxes; continue
		var n: int = m.points; var t: int = m.corners; var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = all.slice(at, at + n * 12).to_vector3_array(); at += n * 12
		a[Mesh.ARRAY_NORMAL] = all.slice(at, at + n * 12).to_vector3_array(); at += n * 12
		a[Mesh.ARRAY_COLOR] = all.slice(at, at + n * 16).to_color_array(); at += n * 16
		a[Mesh.ARRAY_TEX_UV] = all.slice(at, at + n * 8).to_vector2_array(); at += n * 8
		a[Mesh.ARRAY_TEX_UV2] = all.slice(at, at + n * 8).to_vector2_array(); at += n * 8
		a[Mesh.ARRAY_INDEX] = all.slice(at, at + t * 4).to_int32_array(); at += t * 4
		var less := {}          # (plainer ones, for further off)
		for q in m.get("less", []): var many: int = q[1]; less[float(q[0])] = all.slice(at, at + many * 4).to_int32_array(); at += many * 4
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], less)
		if m.has("glass"): mesh.set_meta("glass", true)
		if m.has("leaves"): mesh.set_meta("leaves", true)
		if m.has("tiny"): mesh.set_meta("near", 32.0)          # (not drawn from further off than this)
		if m.has("small"): mesh.set_meta("near", 80.0)
		if m.has("part"): mesh.set_meta("part", m.part)
		if not out.has(m.name): out[m.name] = []
		out[m.name].append(mesh)
	return out


static var _layers := {}
## The tiling materials: one picture with all of them side by side, as layers.
static func stuff(n: String) -> Texture2DArray:
	if _layers.has(n): return _layers[n]
	var img := Kit.pic(n).get_image(); img.convert(Image.FORMAT_RGBA8); img.clear_mipmaps(); var s := img.get_width() / 6; var l: Array[Image] = []
	for i in img.get_height() / s * 6: var one := img.get_region(Rect2i((i % 6) * s, (i / 6) * s, s, s)); one.generate_mipmaps(); l.append(one)
	var a := Texture2DArray.new(); a.create_from_images(l); _layers[n] = a; return a
