extends SceneTree
## Everything there is to see in a place, written down as plain triangles with the name of what each belongs to, so that tools/loose.py can look for
## things that touch nothing. And every material with a picture missing. OUT=<folder> godot --headless --path daydream -s res://tools/loose.gd -- place[,stops done][:name=value+...] ...
const MAYBE := ["holes", "gobo", "around", "around2", "light2", "light3", "from_above", "caustic", "stuff", "stuff_relief"]          # (only looked at where there is one)
const AIR := ["glow", "mist", "motes", "sky", "panels", "fish", "deep", "sea", "pond", "mirror", "dark_water", "rain", "cloud", "snow", "dummy", "person", "perched", "colossus", "under"]
var m

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json")); m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; m.begin()
	for a in OS.get_cmdline_user_args():
		var q := a.split(":", true, 1); var id := q[0].split(",")[0]; var n := int(q[0].split(",")[1]) if "," in q[0] else 0; Keep.done = Keep.line().slice(0, n); Keep.rode = n > 0; Keep.past = n > 7; Keep.beds = {}; Keep.part = {id: {}}
		if q.size() > 1: for kv in q[1].split("+"): Keep.part[id][kv.split("=")[0]] = JSON.parse_string(kv.split("=")[1])
		m._arrive(id); m.busy = false; m.walker.set_physics_process(false); for i in 20: await physics_frame
		var at := "%s/%s" % [OS.get_environment("OUT"), a.replace(",", "_").replace(":", "_").replace("=", "").replace("+", "_")]; names = []; bare = {}; file = FileAccess.open(at + ".tri", FileAccess.WRITE); gather(m.place, true); file.close()
		FileAccess.open(at + ".names", FileAccess.WRITE).store_string(JSON.stringify({"names": names, "start": [m.place.start.x, m.place.start.y, m.place.start.z]})); print(a, ": ", names.size(), " meshes"); for b in bare: print("  BARE   ", a, " ", b, "   ", bare[b])
	quit()

var file: FileAccess
var names: Array = []
var bare := {}
func gather(n: Node, seen: bool) -> void:
	if n is Node3D and not n.visible: seen = false
	if n is GeometryInstance3D:
		var mats: Array = [n.material_override]; var ms: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if ms: for i in ms.get_surface_count(): mats.append(ms.surface_get_material(i))
		if n.material_override == null and ms and mats.all(func(x): return x == null): bare["%s has no material" % m.place.get_path_to(n)] = ""
		for mt in mats: if mt is ShaderMaterial: _pictures(n, mt)
		var sh: String = mats[0].shader.resource_path.get_file().get_basename() if mats[0] is ShaderMaterial and mats[0].shader else ""
		if seen and ms and not sh in AIR and n.visibility_range_begin <= 0.0:
			var f := ms.get_faces(); var all: Array = [n.global_transform]
			if n is MultiMeshInstance3D: all = []; var c: int = n.multimesh.visible_instance_count; for i in (c if c >= 0 else n.multimesh.instance_count): all.append(n.global_transform * n.multimesh.get_instance_transform(i))
			if f.size() * all.size() < 1500000 and (all.size() == 1 or f.size() * all.size() < 400000):
				for t: Transform3D in all: names.append(str(m.place.get_path_to(n)) + " [" + sh + "]"); file.store_32(names.size() - 1); file.store_32(f.size()); var g: PackedVector3Array = t * f; file.store_buffer(g.to_byte_array())
			else: print("  (too many of ", m.place.get_path_to(n), ")")
	for c in n.get_children(): gather(c, seen)


func _pictures(n: Node, mt: ShaderMaterial) -> void:
	for u in mt.shader.get_shader_uniform_list():
		if u.type == TYPE_OBJECT and not u.name in MAYBE and mt.get_shader_parameter(u.name) == null and RenderingServer.shader_get_parameter_default(mt.shader.get_rid(), u.name) == null:
			var k := "%s: no '%s'" % [mt.shader.resource_path.get_file(), u.name]; bare[k] = str(m.place.get_path_to(n)) if not bare.has(k) else bare[k]
