class_name Cord
extends MeshInstance3D
## A length of string, or several: `lay` it through some points and it hangs between them. What it's made of was spun in Blender (tools/bake/yarn.py).

enum {WOOL, WIRE, CABLE, TAPE}

var _im := ImmediateMesh.new()


func _init(colour := Color(0.92, 0.36, 0.28), thick := 0.012, wind := 0.0, least := 0.0011, sort := WOOL) -> void:
	mesh = _im; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3.ONE * -900, Vector3.ONE * 1800)
	material_override = Kit.mat("cord", {"colour": Vector3(colour.r, colour.g, colour.b), "thick": thick, "wind": wind, "least": least, "row": float(sort), "spun": Kit.pic("yarn_relief")})


## The light where it is, as Plain.light has it.
func lit(l: Dictionary) -> Cord:
	for k in ["to_key", "key", "above", "below"]: if l.has(k): material_override.set_shader_parameter(k, l[k])
	return self


## `runs`: [points, sag at the middle of each span, sway], drawn in one go.
func lay(runs: Array, steps := 10) -> void:
	_im.clear_surfaces(); var on := false; var last := []          # (all of them in one strip, a fold of nothing between each and the next: one thing to draw, however many there are)
	for r in runs:
		var pts: PackedVector3Array = r[0]; var sag: float = r[1]; var all := PackedVector3Array(); var how := PackedFloat32Array()
		if pts.size() < 2: continue
		for i in pts.size() - 1:
			for k in steps + (1 if i == pts.size() - 2 else 0): var t := float(k) / steps; all.append(pts[i].lerp(pts[i + 1], t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)); how.append(4.0 * t * (1.0 - t) * r[2])
		if not on: _im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); on = true
		var along := 0.0
		for i in all.size():
			var d := (all[mini(i + 1, all.size() - 1)] - all[maxi(i - 1, 0)]).normalized(); if i > 0: along += all[i].distance_to(all[i - 1])
			for s in [-1.0, 1.0]:
				var q := [all[i], d, Vector2(s, 0), Vector2(along, how[i])]
				if i == 0 and s < 0.0 and not last.is_empty(): _put(last); _put(q)
				_put(q); last = q
	if on: _im.surface_end()


func _put(q: Array) -> void: _im.surface_set_normal(q[1]); _im.surface_set_uv(q[2]); _im.surface_set_uv2(q[3]); _im.surface_add_vertex(q[0])


## The same hang, worked out for one point.
static func hang(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
