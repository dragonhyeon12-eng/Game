extends SceneTree
## How often your eyes go soft and grainy, for how long, and whether sitting down and breathing puts a stop to it:
## godot --headless --path daydream -s res://tools/drowse.gd
var bad := 0
func ok(what: String, yes: bool) -> void:
	print("  ok    " if yes else "  WRONG ", what)
	if not yes: bad += 1

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://daydream.json"))
	var m = load("res://main.tscn").instantiate(); root.add_child(m); Keep.auto = false; await process_frame; await process_frame; m.begin(); Keep.rode = true; Keep.past = true
	for q in [["hill", []], ["suburbia", []], ["nobody", ["suburbia", "complex", "highwires", "mall", "last", "drowned"]]]:
		Keep.done = Keep.STOPS + q[1]; m._arrive(q[0]); await process_frame; await process_frame; m.walker.held = false; m.busy = false; var l = m.lens; var w = m.walker
		ok("%s: soft on arriving" % q[0], l._swell > 0.8)
		var t := 0.0; var cleared := -1.0; var times := 0; var soft := 0.0; var most := 0.0; var was := false
		while t < 600.0:
			l._drowse(0.05); t += 0.05
			if cleared < 0.0:
				if l.doze < 0.01: cleared = t
				continue
			if l.doze > 0.05 and not was: times += 1
			was = l.doze > 0.05; most = maxf(most, l.doze); soft += 0.05 if was else 0.0
		ok("clear %.1f s after arriving" % cleared, cleared > 1.0 and cleared < 5.0); ok("%d times in ten minutes, %.0f s of it in all, %.2f at most" % [times, soft, most], times >= 4 and times <= 22 and soft < 110.0 and most > 0.3)
		l.clear_up(); t = 0.0; most = 0.0
		for i in 20 * 70: l._drowse(0.05); most = maxf(most, l.doze) if i > 40 else most
		ok("after a breath, clear for over a minute (%.2f)" % most, most < 0.01)
		w.stamina = 0.0; for i in 40: l._drowse(0.05)
		ok("out of breath: %.2f" % l.doze, l.doze > 0.3); w.stamina = 1.0; l.fear = 1.0; for i in 40: l._drowse(0.05)
		ok("something near: %.2f" % l.doze, l.doze > 0.9); Keep.hiss = 0.0; for i in 60: l._drowse(0.05)
		ok("none at all with the slider down", l.doze == 0.0); Keep.hiss = 0.5; l.fear = 0.0
	print("DROWSE: all right" if bad == 0 else "DROWSE: %d wrong" % bad); quit(bad)
