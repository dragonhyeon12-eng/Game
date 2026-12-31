extends SceneTree
## Writes down every shape a place is made of, for tools/bake/place.py to make the real thing from.
## godot --headless --path daydream --audio-driver Dummy -s res://tools/out.gd -- <folder> station:0 station:1 suburbia ...    (:n how far it's gone)
func plain(v):
	if v is Vector3: return [v.x, v.y, v.z]
	if v is Vector2: return [v.x, v.y]
	if v is Color: return [v.r, v.g, v.b]
	if v is Transform3D: var b: Basis = v.basis; return [b.x.x, b.y.x, b.z.x, v.origin.x, b.x.y, b.y.y, b.z.y, v.origin.y, b.x.z, b.y.z, b.z.z, v.origin.z]
	if v is Array or v is PackedVector2Array: return Array(v).map(plain)
	return v

func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json"))
	var m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; Keep.lang = "en"; await process_frame; m.begin()
	for w in a.slice(1):
		var id: String = w.split(":")[0]; var worn := int(w.split(":")[1]) if ":" in w else 0
		Keep.rode = true; Keep.past = true; Keep.part = {}; Keep.done = Keep.STOPS + Keep.DEEP.slice(0, worn); Blocks.tape = []; m._arrive(id); var out := []; var names := {}
		for t in Blocks.tape:
			if t.has("many"):
				if not t.many.has_meta("name"): continue
				var o = names[t.many.get_meta("name")]; var base: Transform3D = t.to.global_transform if t.to is Node3D else Transform3D.IDENTITY; o.at = (o.at if o.has("tints") else []) + t.at.map(func(q): return plain(base * q)); o["tints"] = plain(t.tints)
			else:
				var d := {"name": t.name, "own": t.own, "ops": plain(t.ops), "at": [plain(t.to.global_transform if t.has("to") and t.to is Node3D else Transform3D.IDENTITY)]}; out.append(d); names[t.name] = d
		Blocks.tape = null; var f := FileAccess.open("%s/%s.json" % [a[0], w.replace(":", "")], FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); var n := 0; for o in out: n += o.ops.size()
		if "_them" in m.place: f = FileAccess.open("%s/%s_who.json" % [a[0], id], FileAccess.WRITE); f.store_string(JSON.stringify(m.place._them.all.map(func(q): return plain(q.p)))); f.close()          # (where the dummies stand: nothing's to be put there)
		print("%s: %d things, %d shapes" % [w, out.size(), n])
	quit()
