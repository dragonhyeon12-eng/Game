class_name Place
extends Node3D
## Somewhere you can be. Each stop is one of these: what's there, what there is to do, and what changes when you've rested.

var main                                # the Main that's showing it
var id := ""
var start := Vector3.ZERO
var start_yaw := 0.0
var bounds := Rect2(-500, -500, 1000, 1000)
var lowest := -8.0
var under := "stone"                    # what your steps sound like
var spots: Array = []                   # {at, r, say, act, when}: things to do. `at` where to look, `r` how near
var garden: Garden
var field: Field = null
var dusk := 0.0                         # where the light is, and where it's going
var dusk_to := 0.0
var dusk_time := 14.0
var finished := false                   # the way on is open
var can_sit := true                     # anywhere you like
var bed := -1                           # which kind of flower grows here most
var haze := Vector4(0.8, 0.85, 0.9, 0.0)
var tune := "theme"
var air := ""                           # what you hear
var _glow: MeshInstance3D


func build() -> void: pass
func tick(_delta: float) -> void: pass
func breathed(_n: int) -> void: pass
func carry(_w: Walker, _delta: float) -> bool: return false


func setup() -> void:
	garden = Garden.new(); garden.ground = _where; add_child(garden)
	build()
	RenderingServer.global_shader_parameter_set("haze", haze); RenderingServer.global_shader_parameter_set("dusk", dusk)
	for b in Keep.beds.get(id, []): garden.ring(Vector3(b[0], b[1], b[2]), 0.25, 0.7 + 0.42 * float(b[3]), int(26 * float(b[3])), true, bed)


func _process(delta: float) -> void:
	if not is_equal_approx(dusk, dusk_to):
		dusk = move_toward(dusk, dusk_to, delta / dusk_time); RenderingServer.global_shader_parameter_set("dusk", smoothstep(0.0, 1.0, dusk))
	if field: field.follow(main.walker.cam)
	tick(delta)


## The baked things in a model: `parts` = {node name: picture}; an evening picture's used if there is one (its name + `later`).
func model(file: String, parts: Dictionary, later := "", lift := 1.0, rich := 1.0) -> Dictionary:
	var s: Node3D = load("res://places/%s.glb" % file).instantiate(); add_child(s); var out := {}
	for n in parts:
		var mi: MeshInstance3D = s.find_child(n, true, false)
		if mi == null: push_warning("no %s in %s" % [n, file]); continue
		var two = Kit.pic(parts[n] + later) if later != "" else null
		mi.material_override = Kit.mat("baked", {"day": Kit.pic(parts[n]), "evening": two if two else Kit.pic(parts[n]), "two": 1.0 if two else 0.0, "grain": Kit.grain(), "lift": lift, "rich": rich}); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; out[n] = mi
	return out


func sky(values: Dictionary) -> MeshInstance3D:
	var m := SphereMesh.new(); m.radius = 900; m.height = 1800; m.radial_segments = 32; m.rings = 16
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = Kit.mat("sky", values); mi.material_override.render_priority = -100; mi.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000); add_child(mi)
	return mi


func cloud(n: int, at: Vector3, wide: float, day := Vector3.ONE, evening := Vector3(0.8, 0.6, 0.7), thick := 1.0) -> void:
	var q := QuadMesh.new(); q.size = Vector2(wide, wide * 0.625); var mi := MeshInstance3D.new(); mi.mesh = q
	mi.material_override = Kit.mat("cloud", {"picture": Kit.pic("cloud_%d" % n), "tint": day, "tint2": evening, "thick": thick}); mi.material_override.render_priority = -50; add_child(mi)
	mi.look_at_from_position(at, Vector3(0, at.y * 0.5, 0), Vector3.UP, true)


func glow(at: Vector3, size: float, colour: Vector3, strength: float, flicker := 0.0) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2.ONE; var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = Kit.mat("glow", {"colour": colour, "strength": strength, "flicker": flicker}); mi.position = at; mi.scale = Vector3.ONE * size; add_child(mi)
	return mi


func prop(n: String, tint := Vector3.ONE, tint2 := Vector3.ONE) -> MeshInstance3D:
	var s: Node3D = load("res://places/props.glb").instantiate(); var mi: MeshInstance3D = s.find_child(n, true, false); mi.get_parent().remove_child(mi); mi.owner = null; s.free()
	mi.material_override = Kit.mat("prop", {"day": Kit.pic("prop_" + n), "tint": tint, "tint2": tint2}); mi.transform = Transform3D.IDENTITY; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	return mi


func spot(at: Vector3, r: float, say, act: Callable, when := Callable()) -> Dictionary:
	var s := {"at": at, "r": r, "say": say, "act": act, "when": when}; spots.append(s); return s


## Somewhere to sit: your eyes at `eye`, facing `face`; `foot` is where you stand up to (and where the flowers come from).
func seat(eye: Vector3, face: float, foot: Vector3, r := 1.5, pitch := -0.04) -> void:
	var s := {"eye": eye, "yaw": face, "stand": foot, "foot": foot, "pitch": pitch}
	spot(eye + Vector3(0, -0.35, 0), r, "sit", func(): main.sit(s))


## The yellow door. Shut until you've done what there is to do here.
func door(at: Vector3, face: float) -> void:
	var out := Vector3(sin(face), 0, cos(face))
	_glow = glow(at + Vector3(0, 0.1, 0) + out * 0.12, 0.01, Vector3(1.0, 0.86, 0.55), 0.55)
	spot(at, 1.9, "door_train", func(): main.ride("train"), func(): return finished)


## That was what there was to do. The door's open; you can stay as long as you like.
func finish() -> void:
	if finished: return
	finished = true; main.visited(id)
	if _glow: create_tween().tween_property(_glow, "scale", Vector3(2.4, 3.0, 1.0), 5.0).set_trans(Tween.TRANS_SINE)


## Where a plant could stand near `p`, or null: on the floor, not on the furniture, not under it.
func _where(p: Vector3) -> Variant:
	if field: return Vector3(p.x, field.height(p.x, p.z), p.z) if field.height(p.x, p.z) > -0.1 and allowed(p) else null
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.1, 0), p - Vector3(0, 0.5, 0)); q.exclude = [main.walker.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < 0.9 or absf(hit.position.y - p.y) > 0.12 or not allowed(p): return null
	return hit.position


func allowed(_p: Vector3) -> bool: return true
func foot_of(p: Vector3) -> Vector3: return p
