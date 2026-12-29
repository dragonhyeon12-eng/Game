extends Place
## THE ROOM ABOVE THE CLOUDS: one chair.

const CHAIR := Vector3(0.15, 0, -2.9)
var _sky: MeshInstance3D


func build() -> void:
	tune = "cloud"; air = "high"; under = "stone"; haze = Vector4(0.90, 0.84, 0.94, 0.002); bed = 4; dusk_time = 40.0; can_sit = true
	var parts := model("cloud", {"room": "cloud_room", "chair": "cloud_chair"}, "_late")
	_sky = sky({"around": Kit.pic("sky_sea"), "use_around": 1.0, "around_evening": Vector3(1.04, 0.86, 0.88), "glow": 0.0, "disc": 0.0})
	for c in [[0, Vector3(-60, -16, -150), 60], [3, Vector3(70, -22, -190), 90]]: cloud(c[0], c[1], c[2], Vector3(1.0, 0.98, 1.0), Vector3(1.0, 0.86, 0.88), 0.9)
	var shine := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(9.2, 9.2); shine.mesh = pm; shine.position.y = 0.003; add_child(shine)
	shine.material_override = Kit.mat("mirror", {"around": Kit.pic("cloud_pano"), "around2": Kit.pic("cloud_pano_late"), "ripples": Kit.ripples(), "taken_at": Vector3(0, 1.2, 0), "room_min": Vector3(-4.6, 0.0, -4.6), "room_max": Vector3(4.6, 3.7, 4.6), "body": 0.0, "waves": 0.0, "rough": 1.4, "shine": 0.62})
	var twin: MeshInstance3D = MeshInstance3D.new(); twin.mesh = parts.chair.mesh; twin.transform = parts.chair.transform; twin.material_override = Kit.mat("upside_down", {"day": Kit.pic("cloud_chair"), "evening": Kit.pic("cloud_chair_late"), "amount": 0.30}); twin.material_override.render_priority = 1; twin.extra_cull_margin = 4.0; add_child(twin)
	start = Vector3(-2.3, 0.02, 3.7); start_yaw = -0.36; bounds = Rect2(-4.3, -3.95, 8.6, 8.3); garden.light_map = load("res://places/cloud_plan.png"); garden.light_rect = Rect2(-4.6, -4.6, 9.2, 9.2); garden.evening = Vector3(1.0, 0.82, 0.84)
	seat(CHAIR + Vector3(0, 1.15, 0.05), 0.0, CHAIR + Vector3(0, 0.02, 0.75), 1.7, 0.02)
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
