extends Node3D
## Z-fighting: two box faces on the same plane, facing the same way and overlapping, drawn in different colours
## or materials - the camera can't tell which is in front, and the overlap shimmers in stripes. Checks every
## batched and loose box in each zone. Run headless:
##   godot --headless --path . res://tests/zfight_probe.tscn -- [zone ...]

const ZONES := ["bedroom", "city", "remember", "maze", "deep", "seabed", "abyss", "compression", "tenement", "above",
	"blackout", "stilllife", "openspace", "pattern", "quiet", "rest1"]
const EPS := 0.003
var total := 0


func _ready() -> void:
	Game.boot(self)
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	var only := Array(OS.get_cmdline_user_args()).filter(func(a): return not String(a).begins_with("--"))
	for z in (only if not only.is_empty() else ZONES):
		Game.hud.close_menu()
		Game.enter_zone(z)
		await get_tree().process_frame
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


func _probe(zone: String) -> void:
	var boxes := _boxes()
	# faces bucketed by (axis, side, plane coordinate)
	var faces := {}
	for bi in boxes.size():
		var aabb: AABB = boxes[bi][0]
		for axis in 3:
			for side in [-1, 1]:
				var c: float = aabb.position[axis] + (aabb.size[axis] if side > 0 else 0.0)
				var k := "%d|%d|%d" % [axis, side, roundi(c / EPS)]
				if not faces.has(k):
					faces[k] = []
				faces[k].append(bi)
	var spots := {}
	for k in faces:
		var list: Array = faces[k]
		if list.size() < 2 or list.size() > 400:
			continue
		var axis := int(String(k).get_slice("|", 0))
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for i in list.size():
			for j in range(i + 1, list.size()):
				var a = boxes[list[i]]
				var b = boxes[list[j]]
				if a[1] == b[1]:
					continue          # same look: no visible fight
				if _resting(boxes, faces, k, list[i]) or _resting(boxes, faces, k, list[j]):
					continue          # pressed against something: hidden
				var A: AABB = a[0]
				var B: AABB = b[0]
				var ou := minf(A.end[u], B.end[u]) - maxf(A.position[u], B.position[u])
				var ov := minf(A.end[v], B.end[v]) - maxf(A.position[v], B.position[v])
				if ou > 0.05 and ov > 0.05 and ou * ov > 0.04:
					var at := Vector3.ZERO
					at[axis] = A.position[axis] + (A.size[axis] if String(k).get_slice("|", 1) == "1" else 0.0)
					at[u] = maxf(A.position[u], B.position[u]) + ou * 0.5
					at[v] = maxf(A.position[v], B.position[v]) + ov * 0.5
					var cell := Vector3i(at.snapped(Vector3.ONE * 2.0))
					if not spots.has(cell):
						spots[cell] = [at, ou * ov, ("+" if String(k).get_slice("|", 1) == "1" else "-") + ["x", "y", "z"][axis], A.size, B.size]
	total += spots.size()
	print("%-12s %5d boxes, %d z-fighting spot(s)" % [zone, boxes.size(), spots.size()])
	var vals := spots.values()
	vals.sort_custom(func(p, q): return p[1] > q[1])
	for s in vals.slice(0, 25):
		print("    at %s  %.2f m2 (faces %s)  boxes %s / %s" % [s[0].snapped(Vector3.ONE * 0.01), s[1], s[2], s[3].snapped(Vector3.ONE * 0.01), s[4].snapped(Vector3.ONE * 0.01)])
