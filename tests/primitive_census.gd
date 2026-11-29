extends Node3D
## Model hunting: what's still made of primitive shapes (boxes, cylinders, spheres...) rather than a model?
## Every shape a realm builds notes the line of code that placed it; walls, floors and other big structure are
## left out. Grouped by code line (one line = one kind of thing, placed once or a hundred times), biggest first.
##   godot --headless --path . res://tests/primitive_census.tscn -- [zone ...] [--all]

const ZONES := ["bedroom", "city", "remember", "maze", "deep", "seabed", "abyss", "compression", "tenement", "above",
	"blackout", "stilllife", "openspace", "pattern", "quiet", "rest1"]


func _ready() -> void:
	Game.boot(self)
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	var args := Array(OS.get_cmdline_user_args())
	var only := args.filter(func(a): return not String(a).begins_with("--"))
	var grand := 0
	var grand_lines := 0
	for z in (only if not only.is_empty() else ZONES):
		Game.hud.close_menu()
		Zone.census.clear()
		Zone.census_on = true
		Game.enter_zone(z)
		Zone.census_on = false
		var groups := {}
		for r in Zone.census:
			var sz: Vector3 = (r[4] as Vector3).abs()
			var big := maxf(sz.x, maxf(sz.y, sz.z))
			var flat_big := (sz.x >= 2.0 and sz.z >= 2.0) or (sz.x >= 2.0 and sz.y >= 2.0) or (sz.y >= 2.0 and sz.z >= 2.0)
			if big >= 6.0 or (flat_big and r[5]):
				continue      # structure: walls, floors, slabs
			var k := "%s:%d %s" % [r[0], r[2], r[1]]
			if not groups.has(k):
				groups[k] = [0, {}]
			groups[k][0] += 1
			groups[k][1][r[3]] = true
		var keys := groups.keys()
		keys.sort_custom(func(a, b): return groups[a][0] > groups[b][0])
		var n := 0
		for k in keys:
			n += groups[k][0]
		grand += n
		grand_lines += keys.size()
		print("== %s: %d primitive pieces from %d lines of code" % [z, n, keys.size()])
		for k in keys.slice(0, 400 if args.has("--all") else 25):
			print("   %4d  %-44s %s" % [groups[k][0], k, ",".join(groups[k][1].keys())])
	print("CENSUS: %d primitive pieces from %d lines of code" % [grand, grand_lines])
	get_tree().quit()
