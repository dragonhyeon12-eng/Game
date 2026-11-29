extends Node3D
## Z-fighting: two faces on the same plane, facing the same way and overlapping, drawn in different colours
## or materials - the camera can't tell which is in front, and the overlap shimmers in stripes. Checks every
## batched and loose box in each zone, and every flat, axis-aligned face of the models placed in it (against
## the boxes and against each other). A face pressed flat against something solid (a wall's foot on the floor)
## can't be seen and doesn't count. Run under xvfb (headless, batched copies all read as sitting at the origin):
##   godot --headless --path . res://tests/zfight_probe.tscn -- [zone ...]

const ZONES := ["bedroom", "city", "remember", "maze", "deep", "seabed", "abyss", "compression", "tenement", "above",
	"blackout", "stilllife", "openspace", "pattern", "quiet", "rest1"]
const EPS := 0.003
const FOLIAGE := ["grass", "wildflower", "flower", "park_", "tree", "hedge", "bush", "leaf", "fern", "reed", "ivy", "foliage", "oak", "birch", "pine", "willow"]
var total := 0
var _labels := {}           # model source -> what it is


func _ready() -> void:
	get_viewport().disable_3d = true      # nothing needs drawing (software drawing of the big realms took minutes a frame)
	Game.boot(self)
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	var only := Array(OS.get_cmdline_user_args()).filter(func(a): return not String(a).begins_with("--"))
	for z in (only if not only.is_empty() else ZONES):
		Game.hud.close_menu()
		Game.enter_zone(z)
		await get_tree().create_timer(2.0).timeout     # (doors and lifts that open as you arrive, settled)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_probe(z)
	print("ZFIGHT PROBE: %d place(s)" % total)
	get_tree().quit()


## Every axis-aligned box in the zone: [aabb, look (material + colour)].
func _boxes() -> Array:
	var out := []
	var box_mesh := Shapes.mesh("box")
	for n in Game.zone.find_children("*", "GeometryInstance3D", true, false):
		if not (n as GeometryInstance3D).is_visible_in_tree():
			continue
		if n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh == box_mesh:
			var mm: MultiMesh = n.multimesh
			var mat = n.material_override
			for i in mm.instance_count:
				var xf: Transform3D = n.global_transform * mm.get_instance_transform(i)
				if _axis_aligned(xf.basis):
					out.append([xf * AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE), "%s|%s" % [mat.get_instance_id() if mat else 0, mm.get_instance_color(i).to_html()]])
		elif n is MeshInstance3D and n.mesh == box_mesh:
			var xf: Transform3D = n.global_transform
			if _axis_aligned(xf.basis):
				var mat = n.material_override
				out.append([xf * AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE), "%s|-" % [mat.get_instance_id() if mat else 0]])
	return out


static func _axis_aligned(b: Basis) -> bool:
	for v in [b.x, b.y, b.z]:
		var a: Vector3 = v.normalized().abs()
		if maxf(a.x, maxf(a.y, a.z)) < 0.9999:
			return false
	return true


## Is this face mostly pressed against other boxes' opposite faces (a wall's foot on the floor)? Then it's hidden.
func _resting(boxes: Array, faces: Dictionary, k: String, bi: int) -> bool:
	var parts := k.split("|")
	var axis := int(parts[0])
	var opp := "%s|%d|%s" % [parts[0], -int(parts[1]), parts[2]]
	var u := (axis + 1) % 3
	var v := (axis + 2) % 3
	var A: AABB = boxes[bi][0]
	var touching := 0.0
	for m in faces.get(opp, []):
		if m == bi:
			continue
		var B: AABB = boxes[m][0]
		var ou := minf(A.end[u], B.end[u]) - maxf(A.position[u], B.position[u])
		var ov := minf(A.end[v], B.end[v]) - maxf(A.position[v], B.position[v])
		if ou > 0.002 and ov > 0.002:
			touching += ou * ov
	return touching > 0.5 * A.size[u] * A.size[v]


## Flat faces of the models in the zone, in world space: [axis, side, plane, rect (Rect2 in the other two axes), source].
## Only faces facing straight along an axis, and only big enough to see (a square centimetre).
func _model_faces() -> Array:
	var out := []
	var box_mesh := Shapes.mesh("box")
	var cache := {}
	var src := 0
	for n in Game.zone.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree() or gi.transparency > 0.0:
			continue
		var mesh: Mesh = null
		var xfs := []
		if gi is MultiMeshInstance3D and gi.multimesh and gi.multimesh.mesh and gi.multimesh.mesh != box_mesh:
			mesh = gi.multimesh.mesh
			for i in gi.multimesh.instance_count:
				xfs.append(gi.global_transform * gi.multimesh.get_instance_transform(i))
		elif gi is MeshInstance3D and gi.mesh and gi.mesh != box_mesh and not (gi.mesh is PrimitiveMesh):
			mesh = gi.mesh
			xfs.append(gi.global_transform)
		if mesh == null or mesh.get_aabb().size.length() > 400.0:
			continue
		var mname := (mesh.resource_name + " " + String(gi.name)).to_lower()
		if FOLIAGE.any(func(w): return mname.contains(w)):
			continue              # grass and leaves: countless little cards, never flush with anything
		if not cache.has(mesh):
			cache[mesh] = _flat_tris(mesh)
		var tris: Array = cache[mesh]
		if tris.is_empty():
			continue
		for xf in xfs:
			src += 1
			_labels[str(src)] = mesh.resource_name if mesh.resource_name != "" else String(gi.name)
			if not _axis_aligned(xf.basis):
				continue
			for t in tris:
				var a: Vector3 = xf * (t[1] as Vector3)
				var b: Vector3 = xf * (t[2] as Vector3)
				var c: Vector3 = xf * (t[3] as Vector3)
				var nrm := (c - a).cross(b - a)        # (Godot's front faces wind clockwise)
				var axis := 0 if absf(nrm.x) > absf(nrm.y) and absf(nrm.x) > absf(nrm.z) else (1 if absf(nrm.y) > absf(nrm.z) else 2)
				var u := (axis + 1) % 3
				var v := (axis + 2) % 3
				var r := Rect2(Vector2(minf(a[u], minf(b[u], c[u])), minf(a[v], minf(b[v], c[v]))), Vector2.ZERO)
				r = r.expand(Vector2(maxf(a[u], maxf(b[u], c[u])), maxf(a[v], maxf(b[v], c[v]))))
				out.append([axis, 1 if nrm[axis] > 0 else -1, (a[axis] + b[axis] + c[axis]) / 3.0, r, "%d|%d" % [src, t[0]]])
	return out


## A mesh's triangles that face straight along an axis and are at least a square centimetre: [surface, a, b, c].
static func _flat_tris(mesh: Mesh) -> Array:
	var out := []
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count := idx.size() if idx.size() > 0 else vs.size()
		for i in range(0, count - 2, 3):
			var a := vs[idx[i] if idx.size() > 0 else i]
			var b := vs[idx[i + 1] if idx.size() > 0 else i + 1]
			var c := vs[idx[i + 2] if idx.size() > 0 else i + 2]
			var nrm := (b - a).cross(c - a)
			var area := nrm.length() * 0.5
			if area < 0.0001:
				continue
			var n := nrm.normalized().abs()
			if maxf(n.x, maxf(n.y, n.z)) > 0.9995:
				out.append([s, a, b, c])
	return out


## Is there something solid right in front of this face (it's pressed against it, and can't be seen)?
func _pressed(at: Vector3, axis: int, side: int) -> bool:
	var n := Vector3.ZERO
	n[axis] = side
	if axis == 1 and side < 0:              # an underside: seen only by a camera below it, so not with a floor close under it
		var qd := PhysicsRayQueryParameters3D.create(at + Vector3(0, -0.002, 0), at + Vector3(0, -1.2, 0))
		qd.hit_from_inside = true
		if not get_world_3d().direct_space_state.intersect_ray(qd).is_empty():
			return true
	var q := PhysicsRayQueryParameters3D.create(at + n * 0.002, at + n * 0.03)
	q.hit_from_inside = true
	q.collide_with_areas = false
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _probe(zone: String) -> void:
	var boxes := _boxes()
	# every face: [axis, side, plane, Rect2 in the other two axes, look, source]
	var all := []
	for bi in boxes.size():
		var aabb: AABB = boxes[bi][0]
		for axis in 3:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var r := Rect2(Vector2(aabb.position[u], aabb.position[v]), Vector2(aabb.size[u], aabb.size[v]))
			for side in [-1, 1]:
				var c: float = aabb.position[axis] + (aabb.size[axis] if side > 0 else 0.0)
				all.append([axis, side, c, r, boxes[bi][1], "b%d" % bi])
	for f in _model_faces():
		all.append([f[0], f[1], f[2], f[3], f[4], f[4].get_slice("|", 0)])
	var planes := {}
	for i in all.size():
		var k := "%d|%d|%d" % [all[i][0], all[i][1], roundi(all[i][2] / EPS)]
		if not planes.has(k):
			planes[k] = []
		planes[k].append(i)
	var spots := {}
	for k in planes:
		var list: Array = planes[k]
		var nb: String = "%s|%s|%d" % [String(k).get_slice("|", 0), String(k).get_slice("|", 1), int(String(k).get_slice("|", 2)) + 1]
		list = list + planes.get(nb, [])
		if list.size() < 2:
			continue
		list.sort_custom(func(a, b): return all[a][3].position.x < all[b][3].position.x)
		var open := []
		for i in list:
			var A: Rect2 = all[i][3]
			open = open.filter(func(m): return all[m][3].end.x > A.position.x + 0.001)
			for m in open:
				var a = all[i]
				var b = all[m]
				if a[4] == b[4] or a[5] == b[5] or absf(a[2] - b[2]) > EPS:
					continue          # same look, same piece, or not the same plane after all
				var o := A.intersection(b[3])
				if o.size.x < 0.05 or o.size.y < 0.02 or o.get_area() < 0.002:
					continue
				var axis: int = a[0]
				var u := (axis + 1) % 3
				var v := (axis + 2) % 3
				var at := Vector3.ZERO
				at[axis] = a[2]
				at[u] = o.get_center().x
				at[v] = o.get_center().y
				if _pressed(at, axis, a[1]) or _backed(all, planes, a, at, u, v) or _buried(boxes, at, axis, a[1]):
					continue          # pressed against something: hidden
				var cell := Vector3i(at.snapped(Vector3.ONE * 2.0))
				if not spots.has(cell) or spots[cell][1] < o.get_area():
					spots[cell] = [at, o.get_area(), ("+" if a[1] > 0 else "-") + ["x", "y", "z"][axis], String(a[5]), String(b[5]), a[2], b[2]]
			open.append(i)
	total += spots.size()
	print("%-12s %5d boxes, %d faces, %d z-fighting spot(s)" % [zone, boxes.size(), all.size(), spots.size()])
	var vals := spots.values()
	vals.sort_custom(func(p, q): return p[1] > q[1])
	for s in vals.slice(0, 30):
		print("    at %s  %.3f m2 (faces %s, %.4f / %.4f)  %s / %s" % [s[0].snapped(Vector3.ONE * 0.01), s[1], s[2], s[5], s[6], _name(s[3], boxes), _name(s[4], boxes)])


## Is there another piece's face lying back to back with this one, right at this spot (a wall's foot on the floor)?
func _backed(all: Array, planes: Dictionary, a: Array, at: Vector3, u: int, v: int) -> bool:
	var k := roundi(a[2] / EPS)
	for dk in [-1, 0, 1]:
		for i in planes.get("%d|%d|%d" % [a[0], -a[1], k + dk], []):
			var f = all[i]
			if f[5] != a[5] and absf(f[2] - a[2]) <= EPS and (f[3] as Rect2).grow(0.001).has_point(Vector2(at[u], at[v])):
				return true
	return false


## Is the space just in front of this face inside some solid block (a post's foot standing in a kerb)?
func _buried(boxes: Array, at: Vector3, axis: int, side: int) -> bool:
	var p := at
	p[axis] += side * 0.01
	for bx in boxes:
		if (bx[0] as AABB).has_point(p):
			return true
	return false


## What a source is, for the report: a box's size, or a model's file.
func _name(src: String, boxes: Array) -> String:
	if src.begins_with("b"):
		return "box %s" % (boxes[int(src.substr(1))][0] as AABB).size.snapped(Vector3.ONE * 0.01)
	return "model %s" % _labels.get(src, src)
