extends SceneTree
## Looks for what isn't there: from every couple of metres of the way somebody walks (line.gd, with TRAIL=<file>), all round, is there anywhere you
## see the back of something (a wall that's only drawn from the other side), or, indoors, the sky? (dark: or something the light was never worked out for?)
## godot --path daydream --rendering-driver opengl3 -s res://tools/holes.gd -- <out dir> <trail file> [sky | dark] [place,stops done,x,y,z ...]      (sky: count that too; places to stand in instead of the trail, each kept as a picture)
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var spots := []
	for x in a.slice(2): if "," in x: spots.append(x)
	var sky := "sky" in a; var all: Array = JSON.parse_string(FileAccess.get_file_as_string(a[1])) if spots.is_empty() else spots.map(func(x): var v: Array = Array(x.split(",")); return [v[0], int(v[1]), float(v[2]), float(v[3]), float(v[4])]); Keep.auto = false
	var m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; m.begin(); m.ui._root.visible = false; Keep.picture = Lens.MEDIUM; m.lens.like()
	dark = "dark" in a; var back := ShaderMaterial.new(); back.shader = Shader.new(); back.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled; void fragment() { ALBEDO = FRONT_FACING ? vec3(0.0, 0.0, 0.2) : vec3(1.0, 0.0, 1.0); }"
	var up := ShaderMaterial.new(); up.shader = Shader.new(); up.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled; void fragment() { ALBEDO = vec3(0.0, 1.0, 0.0); }"
	var here := ""; var been := []; var found := []; var n := 0
	for q in all:
		var k := "%s%d" % [q[0], q[1]]; var p := Vector3(q[2], q[3], q[4])
		if k != here:
			here = k; been = []; Keep.done = Keep.line().slice(0, int(q[1])); Keep.rode = true; Keep.past = true; Keep.part = {}; Keep.beds = {}; m._arrive(q[0]); m.busy = false; m.walker.set_physics_process(false); await process_frame; await process_frame; dress(m.place, back, up)
		if been.any(func(b): return b.distance_to(p) < 2.0): continue
		been.append(p); n += 1
		for look in [[0.0, 0.0], [1.571, 0.0], [3.142, 0.0], [-1.571, 0.0], [0.785, 0.75], [-2.356, 0.75], [0.0, -0.7], [3.142, -0.7]]:
			m.walker.put(p, look[0], look[1]); await process_frame; await process_frame
			var g: Image = m.lens.eye.get_texture().get_image(); if spots.is_empty(): g.resize(160, 120, Image.INTERPOLATE_NEAREST)
			else: g.save_png("%s/hole_%d_%d.png" % [a[0], n, int(look[0] * 100 + look[1] * 10)])
			var c := 0; var s := 0
			for y in g.get_height(): for x in g.get_width(): var t := g.get_pixel(x, y); c += int(t.r > 0.7 and t.b > 0.7 and t.g < 0.4); s += int(t.g > 0.7 and t.r < 0.3 and t.b < 0.4)
			if c > 12 or sky and s > 12: found.append([maxi(c, s if sky else 0), k, p, look, c, s])
	found.sort_custom(func(x, y): return x[0] > y[0]); print("HOLES: %d places stood in, %d views with something" % [n, found.size()])
	for i in mini(found.size(), 24):
		var f: Array = found[i]; print("  %s  at %.1f,%.2f,%.1f  looking %.2f:%.2f   backs %d  sky %d" % [f[1], f[2].x, f[2].y, f[2].z, f[3][0], f[3][1], f[4], f[5]])
	quit()


var dark := false; var _dk: Shader
## What has a place in the light picture, and nothing there: magenta.
func _dark() -> Shader:
	if _dk == null: _dk = Shader.new(); _dk.code = "shader_type spatial; render_mode unshaded, cull_back; uniform sampler2D light : filter_linear, repeat_disable; void fragment() { vec3 l = texture(light, UV2).rgb; ALBEDO = UV2.x > 0.0 && int(round(COLOR.a * 32.0)) != 4 && max(l.r, max(l.g, l.b)) < 0.03 ? vec3(1.0, 0.0, 1.0) : vec3(0.0, 0.0, 0.2) + l * 0.3; }"
	return _dk


func dress(n: Node, back: Material, up: Material) -> void:
	if n is GeometryInstance3D:
		var s: String = n.material_override.shader.resource_path.get_file() if n.material_override is ShaderMaterial and n.material_override.shader else ""
		if s == "block.gdshader" and dark: var m := ShaderMaterial.new(); m.shader = _dark(); m.set_shader_parameter("light", n.material_override.get_shader_parameter("light")); n.material_override = m
		elif s == "block.gdshader": n.material_override = back
		elif s == "sky.gdshader": n.material_override = up
		else: n.visible = false
	for c in n.get_children(): dress(c, back, up)
