extends Node3D
## The plush Easter egg: is there one in every level, sat on the floor in a corner near the start, and does
## squeezing it send it up? Run headless:
##   godot --headless --path . res://tests/plush_probe.tscn -- [zone ...]

const ZONES := ["bedroom", "city", "remember", "maze", "deep", "seabed", "abyss", "compression", "tenement", "above",
	"blackout", "stilllife", "openspace", "pattern", "quiet", "rest1", "rest2", "rest3"]
var failures := 0


func _ready() -> void:
	Game.boot(self)
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	var only := Array(OS.get_cmdline_user_args()).filter(func(a): return not String(a).begins_with("--"))
	for z in (only if not only.is_empty() else ZONES):
		Game.hud.close_menu()
		Game.title_preview = false
		Game.enter_zone(z)
		Game.set_mode("game")
		await get_tree().create_timer(0.5).timeout
		var egg := Game.zone.get_node_or_null("PlushEgg") as PlushEgg
		if egg == null or not egg.visible:
			check(false, "%s: no plush" % z)
			continue
		var start: Vector3 = Game.zone.player_start().origin
		var p := egg.global_position
		check(true, "%s: plush at %s, %.1f m from the start" % [z, p.snapped(Vector3.ONE * 0.01), Vector2(p.x - start.x, p.z - start.z).length()])
		egg._area.interact()
		await get_tree().create_timer(0.8).timeout
		check(Game.has_flag("plush_" + z) and egg._model.position.y > 0.2, "%s: squeezed, it goes up" % z)
		var playing := Game.zone.get_children().filter(func(c): return c is AudioStreamPlayer and c.playing)
		var memes := playing.filter(func(c): return PlushEgg.ALL_AT_ONCE.any(func(y): return Sfx.streams.get(y) == c.stream))
		check(memes.size() == PlushEgg.ALL_AT_ONCE.size(), "%s: ...every sound at once (%d of %d)" % [z, memes.size(), PlushEgg.ALL_AT_ONCE.size()])
	print("PLUSH PROBE: %d problem(s)" % failures)
	get_tree().quit()
