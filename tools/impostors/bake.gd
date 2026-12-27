extends Node
## Paints the far-off trees' pictures (assets/impostors/*.png, for scripts/render/impostor.gd). Run after changing a
## tree model, on a machine with a display:
##   godot --rendering-method gl_compatibility --path . res://tools/impostors/bake.tscn
## Each tree from the front, straight on, in its plain colours (the light is added in the game).

const TREES := ["tree_oak", "tree_lime", "tree_young", "tree_elm", "tree_maple", "park_oak", "park_linden", "park_plane",
	"park_birch", "park_maple_red"]
const SIZE := Vector2i(256, 320)


func _ready() -> void:
	Settings.quality = 1.0           # (the trees' own materials, not the stand-ins)
	Props.set_wind(0.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Impostor.DIR))
	var v := SubViewport.new()
	v.size = SIZE * 3                # painted big, then shrunk: soft edges
	v.own_world_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	v.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	for slot in TREES:
		var parts := Props.parts(slot)
		if parts.is_empty():
			print("no ", slot)
			continue
		var root := Node3D.new()
		v.add_child(root)
		for p in parts:
			var mi := MeshInstance3D.new()
			mi.mesh = p[0]
			mi.transform = p[1]
			mi.lod_bias = 100.0
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, _flat(mi.mesh.surface_get_material(i)))
			root.add_child(mi)
		# the frame, squeezed into the picture's shape
		var f := Impostor.frame(slot)
		var high := f.z - f.y
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.size = high
		root.scale = Vector3(high * SIZE.x / SIZE.y / (f.x * 2.0), 1.0, 1.0)
		cam.position = Vector3(0.0, (f.y + f.z) * 0.5, 60.0)
		cam.far = 200.0
		for i in 4:
			await RenderingServer.frame_post_draw
		var img := v.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()        # (the see-through part takes the leaves' colour, or they'd get a black rim)
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_BILINEAR)
		img.fix_alpha_edges()
		img.save_png(ProjectSettings.globalize_path(Impostor.DIR + slot + ".png"))
		print("IMP ", slot, " ", f)
		root.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _flat(m: Material) -> Material:
	if m is ShaderMaterial:
		var s := (m as ShaderMaterial).duplicate() as ShaderMaterial
		var sh := Shader.new()
		sh.code = (m as ShaderMaterial).shader.code.replace("render_mode ", "render_mode unshaded, ")
		s.shader = sh
		return s
	var b := m.duplicate() as BaseMaterial3D
	b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return b
