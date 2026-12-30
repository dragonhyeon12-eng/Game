extends SceneTree
## The handles in the carriage: do they swing, stay sensible, and settle when it stops? godot --headless --fixed-fps 60 --path daydream -s res://tools/hang.gd
var m; var bad := 0
func ok(what: String, yes: bool) -> void:
	print("  ok    " if yes else "  WRONG ", what)
	if not yes: bad += 1
func most(t: float, place) -> float:
	var top := 0.0
	for i in int(t * 60): await process_frame; for b in place._bob: top = maxf(top, b.a.length())
	return rad_to_deg(top)

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json"))
	m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; m.begin(); Keep.rode = true; m._arrive("train"); m.busy = false; await process_frame
	var t = m.place; var a: float = await most(20.0, t); ok("they swing while it runs (%.1f degrees at most)" % a, a > 3.0 and a < 25.0)
	var apart := 0.0
	for i in 120: await process_frame; apart = maxf(apart, (t._bob[0].a - t._bob[3].a).length())
	ok("not all together (%.1f degrees apart)" % rad_to_deg(apart), apart > 0.005)
	m.busy = true; var b: float = await most(3.0, t); ok("a push when it slows (%.1f)" % b, b > 3.0 and b < 36.0); await most(12.0, t); var c: float = await most(2.0, t); ok("still when it's standing (%.2f)" % c, c < 1.0)
	var n := 0; for q in get_nodes_in_group("meadow"): n += (q.multimesh.visible_instance_count if q.multimesh.visible_instance_count >= 0 else q.multimesh.instance_count)
	ok("grass and flowers on the floor (%d)" % n, n > 1500)
	print("HANG: ", "all right" if bad == 0 else "%d wrong" % bad); quit(bad)
