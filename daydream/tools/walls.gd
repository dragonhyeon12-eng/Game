extends SceneTree
## Can anything you see be walked through? Goes everywhere you could get to on foot (with a jump), and from every spot looks round at three heights:
## where there's something to see within reach, there has to be something to bump into. godot --headless --path daydream -s res://tools/walls.gd -- place[,stops done][:what's been done there, as name=value+name=value] ... [all | mend]
## mend: writes boxes for whatever's missing to places/<what it's made as>_hard.bin (scripts/place.gd puts them there), as well as those there are.
var m; var bad := 0
const REACH := 0.80
var step := 0.40
const SOFT := {"mall": [AABB(Vector3(9, 11.0, 6.5), Vector3(8, 3, 12))]}          # what you may go through

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json")); m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; m.begin()
	for a in OS.get_cmdline_user_args():
		if a in ["all", "mend"]: continue
		var q := a.split(":", true, 1); var id := q[0].split(",")[0]; var n := int(q[0].split(",")[1]) if "," in q[0] else 0; Keep.done = Keep.line().slice(0, n); Keep.rode = n > 0; Keep.past = n > 7; Keep.beds = {}; Keep.part = {id: {}}
		if q.size() > 1: for kv in q[1].split("+"): Keep.part[id][kv.split("=")[0]] = JSON.parse_string(kv.split("=")[1])
		m._arrive(id); m.busy = false; m.walker.set_physics_process(false); for i in 20: await physics_frame
		if id in ["drowned", "nobody", "lines", "closing", "late"]: m.place.set_process(false)          # (the head would go on turning)
		await look_round(id, "all" in OS.get_cmdline_user_args())
	print("WALLS: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)


## Every triangle there is to see that ought to be hard.
var names: Array = []
func gather(n: Node, faces: PackedVector3Array, own: PackedInt32Array) -> void:
	if n is Node3D and not n.visible: return
	if n.has_meta("soft"): return
	if n is MeshInstance3D and n.mesh and n.mesh is ArrayMesh:
		var mat = n.material_override; var sh: String = mat.shader.resource_path.get_file() if mat is ShaderMaterial and mat.shader else ""
		if not sh in ["foliage.gdshader", "sprout.gdshader", "mist.gdshader", "pond.gdshader", "sky.gdshader", "meadow.gdshader", "fish.gdshader", "deep.gdshader"]:
			var f: PackedVector3Array = n.mesh.get_faces(); var t: Transform3D = n.global_transform; names.append(("+" if n.get_parent() == m.place or n.get_parent().get_parent() == m.place and not m.place is Plain else "") + str(n.get_path()).get_slice("/", 4) + ":" + sh.get_basename()); var k := names.size() - 1
			for i in range(0, f.size(), 3): faces.append(t * f[i]); faces.append(t * f[i + 1]); faces.append(t * f[i + 2]); own.append(k)
	for c in n.get_children(): gather(c, faces, own)


## And everything there is to see, leaves and all, for finding walls that aren't there.
func whole(n: Node, faces: PackedVector3Array) -> void:
	if n is Node3D and not n.visible: return
	if n is MeshInstance3D and n.mesh: var f: PackedVector3Array = n.mesh.get_faces(); faces.append_array(n.global_transform * f)
	elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh and n.visibility_range_begin <= 0.0:
		var f: PackedVector3Array = n.multimesh.mesh.get_faces(); var c: int = n.multimesh.visible_instance_count; c = c if c >= 0 else n.multimesh.instance_count
		if f.size() * c < 9000000: for i in c: faces.append_array((n.global_transform * n.multimesh.get_instance_transform(i)) * f)
	for c in n.get_children(): whole(c, faces)


func look_round(id: String, every: bool) -> void:
	var w: Walker = m.walker; var place = m.place; var faces := PackedVector3Array(); var own := PackedInt32Array(); names = []; gather(place, faces, own); var tm := TriangleMesh.new(); tm.create_from_faces(faces)
	var space := root.world_3d.direct_space_state; var b: Rect2 = place.bounds; step = 0.40 if b.get_area() < 2500.0 else 0.65
	var been := {}; var queue: Array[Vector3] = []; var starts: Array = [place.start]; var trail := "%s/trail_%s.json" % [OS.get_environment("TRAILS"), id]          # (TRAILS=<folder>: and wherever line.gd has walked)
	if FileAccess.file_exists(trail): for q in JSON.parse_string(FileAccess.get_file_as_string(trail)): if q[0] == id: starts.append(Vector3(q[2], q[3], q[4]))
	for s: Vector3 in starts: var t0 := Transform3D(Basis.IDENTITY, s + Vector3.UP * 0.3); var h0 := KinematicCollision3D.new(); if w.test_move(t0, Vector3.DOWN * 3.0, h0): queue.append(t0.origin + h0.get_travel())
	var all := PackedVector3Array(); whole(place, all); var tm2 := TriangleMesh.new(); tm2.create_from_faces(all); var empty := {}
	var soft: Array = SOFT.get(id, []); var boxes := {}; var lo_ := Vector3.INF; var hi_ := -Vector3.INF; var seen := {}; var i := 0; var hit := KinematicCollision3D.new(); var high: float = -1e9
	while i < queue.size() and i < 60000:
		var p := queue[i]; i += 1; lo_ = lo_.min(p); hi_ = hi_.max(p)
		for e in [Vector3(step, 0, 0), Vector3(-step, 0, 0), Vector3(0, 0, step), Vector3(0, 0, -step)]:
			var to: Vector3 = p + e
			if not b.has_point(Vector2(to.x, to.z)): continue
			if w.test_move(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.69), e):          # (stopped, even with a jump: by what?)
				var d2: Vector3 = e.normalized(); var side2 := d2.cross(Vector3.UP); var there := false
				for hh in 22:
					var h := 0.66 + hh * 0.08
					for z: float in [0.0, -0.10, 0.10, -0.24, 0.24]: if not tm2.intersect_segment(p + Vector3.UP * h + side2 * z, p + Vector3.UP * h + side2 * z + d2 * 1.25).is_empty(): there = true
					if there: break
				if not there: var c3 := Vector3i((to * 0.8).floor()); if not empty.has(c3): empty[c3] = [0, p, d2]
				if not there: empty[Vector3i((to * 0.8).floor())][0] += 1
			for up in [0.0, 0.42, 0.68]:
				var t := Transform3D(Basis.IDENTITY, p)
				if up > 0.0 and w.test_move(t, Vector3.UP * up): break
				t.origin.y += up + 0.01
				if w.test_move(t, e): continue
				t.origin += e
				if not w.test_move(t, Vector3.DOWN * 6.0, hit) or hit.get_normal().y < 0.44: break
				t.origin += hit.get_travel(); var k := Vector3i(roundi(t.origin.x / step), roundi(t.origin.y / 0.5), roundi(t.origin.z / step))
				if not been.has(k): been[k] = true; queue.append(t.origin)
				break
		for h: float in [0.45, 0.72, 0.95, 1.20, 1.45]:
			var o := p + Vector3.UP * h
			for j in 12:
				var d := Vector3(sin(j * TAU / 12.0), 0, cos(j * TAU / 12.0)); var r := tm.intersect_segment(o, o + d * REACH)
				if r.is_empty() or absf(r.normal.y) > 0.75: continue
				var fi: int = r.face_index * 3; if Plane(faces[fi], faces[fi + 1], faces[fi + 2]).normal.dot(d) > -0.02 or soft.any(func(q: AABB): return q.has_point(r.position)): continue          # (you can't see it from this side; or it's a cloud)
				var l: float = o.distance_to(r.position); var q := PhysicsRayQueryParameters3D.create(o, o + d * (l + 0.22)); q.exclude = [w.get_rid()]; q.hit_from_inside = true
				if space.intersect_ray(q): continue
				# (thin things, narrower than your arm: is there more of it to either side, and above or below?)
				var side := d.cross(Vector3.UP) * 0.10; var wide := 0
				for z in [side, -side, Vector3.UP * 0.12, Vector3.DOWN * 0.12]: var r2 := tm.intersect_segment(o + z, o + z + d * (l + 0.12)); wide += int(not r2.is_empty())
				if wide < 3: continue
				var on: String = names[own[r.face_index]] if r.has("face_index") and r.face_index < own.size() else "?"
				if on.begins_with("+"): var c2 := Vector3i(((r.position + d * 0.05) * 5.0).floor()); var one := AABB(r.position + d * 0.02, Vector3.ZERO).expand(r.position + d * 0.12); boxes[c2] = one if not boxes.has(c2) else boxes[c2].merge(one)
				var c := Vector3i((r.position * 1.25).floor()); if not seen.has(c): seen[c] = [0, r.position, on, p]
				seen[c][0] += 1
		if i % 400 == 0: await process_frame
	var l3 := empty.values(); l3.sort_custom(func(x, y): return x[0] > y[0]); print("  %s: %d places with a wall that can't be seen" % [id, l3.size()]); for q in l3.slice(0, 14): print("      unseen x%d from %s going %s" % [q[0], (q[1] as Vector3).snapped(Vector3.ONE * 0.1), (q[2] as Vector3).snapped(Vector3.ONE)])
	if OS.has_environment("SPOTS"):          # (places to photograph from: as far from each other as can be, each looking where there's most to see)
		var pick := [0]; var far := PackedFloat32Array(); far.resize(queue.size()); far.fill(1e9); var out := []
		while pick.size() < 13:
			var best := 0
			for j in queue.size(): far[j] = minf(far[j], queue[j].distance_squared_to(queue[pick[-1]])); best = j if far[j] > far[best] else best
			pick.append(best)
		for j: int in pick.slice(1):
			var o := queue[j] + Vector3.UP * 1.6; var score := -1.0; var yaw := 0.0
			for k in 16: var d := Vector3(-sin(k * TAU / 16), 0, -cos(k * TAU / 16)); var r := tm2.intersect_segment(o, o + d * 60.0); var l: float = 30.0 if r.is_empty() else o.distance_to(r.position); l = minf(l, 24.0) + (k * 7 % 5) * 0.8; if l > score: score = l; yaw = k * TAU / 16
			out.append("%s:%.2f,%.2f,%.2f:%.3f:%.3f:0:en:bare*1,wait*1" % [id, queue[j].x, queue[j].y, queue[j].z, yaw, [0.0, -0.12, 0.18][out.size() % 3]])
		FileAccess.open("%s/%s.txt" % [OS.get_environment("SPOTS"), id], FileAccess.WRITE).store_string("\n".join(out) + "\n")
	# neighbours together
	var groups := []; var left := seen.keys().filter(func(k): return seen[k][0] >= 10)
	while not left.is_empty():
		var g := [left.pop_back()]; var j := 0
		while j < g.size():
			for k in left.duplicate(): if (k - g[j]).length_squared() <= 3: left.erase(k); g.append(k)
			j += 1
		groups.append(g)
	groups.sort_custom(func(x, y): return x.size() > y.size()); bad += groups.size()
	print("  %s %s: %d spots stood in (%s to %s), %d things to walk through" % ["ok   " if groups.is_empty() else "WRONG", id, i, lo_.snapped(Vector3.ONE * 0.1), hi_.snapped(Vector3.ONE * 0.1), groups.size()])
	var told := {}; for g in groups: for k in g: told[k] = true
	for c2 in boxes.keys(): if not told.has(Vector3i(((boxes[c2] as AABB).position * 1.25).floor())) and not told.has(Vector3i(((boxes[c2] as AABB).end * 1.25).floor())): boxes.erase(c2)          # (a leaf or a strip of trim that one ray found isn't worth being stopped by)
	if "mend" in OS.get_cmdline_user_args() and not boxes.is_empty():
		var file := "res://places/%s_hard.bin" % (place.made_as() if place is Plain else id); var l: Array = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else []; var was := l.size(); var todo: Array = boxes.values(); todo.sort_custom(func(x, y): return x.position.y < y.position.y)
		while not todo.is_empty():                 # (neighbours that make one box between them)
			var one: AABB = todo.pop_back().grow(0.01); var more := true
			while more:
				more = false
				for q in todo: var both := one.merge(q); if both.get_volume() < (one.get_volume() + q.get_volume()) * 1.25 + 0.0006: one = both; todo.erase(q); more = true; break
			var e := one.end; l.append([snappedf(one.position.x, 0.01), snappedf(one.position.y, 0.01), snappedf(one.position.z, 0.01), snappedf(e.x, 0.01), snappedf(e.y, 0.01), snappedf(e.z, 0.01)])
		var f := FileAccess.open(file, FileAccess.WRITE); f.store_string(JSON.stringify(l).replace("],", "],\n")); f.close(); print("      %d boxes written, %d there were" % [l.size() - was, was])
	for g in groups.slice(0, 400 if every else 40):
		var lo := Vector3.INF; var hi := -Vector3.INF; var n := 0
		for k in g: lo = lo.min(seen[k][1]); hi = hi.max(seen[k][1]); n += seen[k][0]
		print("      %.1f,%.1f,%.1f .. %.1f,%.1f,%.1f  (%d rays) %s  from %s" % [lo.x, lo.y, lo.z, hi.x, hi.y, hi.z, n, seen[g[0]][2], seen[g[0]][3].snapped(Vector3.ONE * 0.1)])
