extends Place
## THE ROOM ABOVE THE CLOUDS: one chair.

const CHAIR := Vector3(0.15, 0, -2.9)
var _sky: MeshInstance3D


func build() -> void:
	tune = "cloud"; air = "high"; under = "stone"; haze = Vector4(0.90, 0.84, 0.94, 0.002); film = {"low": Vector3(0.97, 0.98, 1.05), "high": Vector3(1.02, 1.0, 0.97), "contrast": 1.03, "lift": 0.01}; bed = 4; dusk_time = 40.0; can_sit = true
	var w := PackedVector4Array([Vector4(-1.795, 2.22, 1.855, 1.15), Vector4(1.915, 2.22, 1.735, 1.15)])       # two panes, with the post between them
	beams = {"open_at": w, "opens": w.size(), "holes_there": 1.0, "holes": Kit.pic("cloud_holes"), "pane": Vector4(0, 0, -1, 4.6), "pane_u": Vector3(1, 0, 0), "pane_at": Vector4(-4.6, 0.0, 1.0 / 9.2, 1.0 / 3.7), "air_lo": Vector3(-4.6, 0, -4.6), "air_hi": Vector3(4.6, 3.7, 4.6), "beam": Vector4(1.0, 0.88, 0.80, 0.33), "beam_late": 0.9, "sun_day": Vector3(0.42, 0.50, -0.88).normalized(), "sun_late": Vector3(-0.42, 0.34, -0.92).normalized()}
	room = {"around": Kit.pic("cloud_pano"), "around2": Kit.later("cloud_pano", "_late"), "taken_at": Vector3(0, 1.2, 0), "room_min": Vector3(-4.6, 0.0, -4.6), "room_max": Vector3(4.6, 3.7, 4.6)}
	motes = {"box": 5.0, "amount": 0.9, "colour": Vector3(1.0, 0.90, 0.88)}
	model("cloud", {"room": "cloud_room"}, "_late")
	_sky = sky({"around": Kit.pic("sky_sea"), "use_around": 1.0, "around_evening": Vector3(1.04, 0.86, 0.88), "glow": 0.0, "disc": 0.0})
	var shine := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(9.2, 9.2); shine.mesh = pm; shine.position.y = 0.003; add_child(shine)
	shine.material_override = Kit.mat("mirror", {"ripples": Kit.ripples(), "body": 0.0, "waves": 0.0, "rough": 1.4, "shine": 0.62}); polished.append(shine); mirrors = true
	for m in stood:                                                                       # the chair again, in the polished floor
		var twin := MeshInstance3D.new(); twin.mesh = m.mesh; twin.material_override = Kit.mat("upside_down", {"day": m.material_override.get_shader_parameter("coat"), "amount": 0.30, "only": Vector3(CHAIR.x, CHAIR.z, 0.9)}); twin.material_override.render_priority = 1; twin.extra_cull_margin = 4.0; twin.layers = Upside.TWIN; add_child(twin)
	start = Vector3(-2.3, 0.02, 3.7); start_yaw = -0.36; bounds = Rect2(-4.3, -3.95, 8.6, 8.3); garden.light_map = load("res://places/cloud_plan.png"); garden.light_rect = Rect2(-4.6, -4.6, 9.2, 9.2); garden.evening = Vector3(1.0, 0.82, 0.84)
	seat(CHAIR + Vector3(0, 1.15, 0.05), 0.0, CHAIR + Vector3(0, 0.02, 0.75), 1.7, 0.02)
	var sill := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.5, 0.34, 0.06); sill.mesh = bm; sill.position = Vector3(-2.4, -0.03, 4.635); var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.albedo_color = Color(0.36, 0.20, 0.26); sill.material_override = sm; add_child(sill)       # (behind the crack by the door)
	door(Vector3(-2.4, 1.15, 4.56), PI)
	main.ui.say("cloud_0", 5.0)


func foot_of(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z) if p.distance_to(CHAIR) > 1.0 else CHAIR


func breathed(n: int) -> void:
	dusk_to = maxf(dusk_to, minf(n / 4.0, 1.0))
	match n:
		1: main.ui.say("cloud_1")
		2: main.ui.say("cloud_2")
		3: main.ui.say("cloud_sit")
		4: main.ui.say("cloud_3"); finish()


func next() -> Array:
	return ["n_back", Vector3(-2.4, 1.25, 4.45)] if finished else ["n_sit", CHAIR + Vector3(0, 0.75, 0)]


func got_up() -> void: if not finished and main.count in [1, 2, 3]: main.ui.say("n_soon")
