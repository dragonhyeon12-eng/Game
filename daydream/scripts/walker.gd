class_name Walker
extends CharacterBody3D
## You. A slow walk, a look round, a place to sit.

const EYE := 1.60
const PACE := 1.45
const QUICK := 2.2
const STRIDE := 1.12                    # steps to a metre
var cam: Camera3D
var place = null
var yaw := 0.0
var pitch := 0.0
var held := false                       # the world has you for a moment (fading, sitting down)
var stick := Vector2.ZERO               # from the touch screen
var seat = null                         # {eye, yaw, stand} while sitting
var eye := EYE
var in_water := false
signal stepped
signal wants_up
var _bob := 0.0
var _blend := 0.0
var _quick := 0.0
var _look_to := Vector2.ZERO            # where the eyes are drifting to, while sitting down
var _drift := 0.0


func _init() -> void:
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.28; s.height = 1.66; c.shape = s; c.position.y = 0.83; add_child(c)
	floor_max_angle = deg_to_rad(64); floor_snap_length = 0.35; safe_margin = 0.005
	cam = Camera3D.new(); cam.fov = 68; cam.near = 0.04; cam.far = 1200.0; add_child(cam)


func put(t: Vector3, face: float, up := 0.0) -> void:
	position = t; yaw = face; pitch = up; velocity = Vector3.ZERO; seat = null; eye = EYE; in_water = false; _drift = 0.0; _apply(0.0)


func turn(d: Vector2) -> void:
	if held and seat == null: return
	_drift = 0.0; yaw = wrapf(yaw - d.x * 0.0024 * Keep.look, -PI, PI); pitch = clampf(pitch - d.y * 0.0024 * Keep.look, -1.45, 1.45)


func sit(s: Dictionary) -> void:
	seat = s; velocity = Vector3.ZERO; _look_to = Vector2(s.yaw, s.get("pitch", 0.0)); _drift = 1.0


func stand() -> void:
	if seat == null: return
	position = seat.stand; seat = null


func _physics_process(delta: float) -> void:
	var want := stick
	if want.length() < 0.05:
		want = Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))).limit_length(1.0)
	if held: want = Vector2.ZERO
	if seat != null:
		if want.length() > 0.6: wants_up.emit()
		if _drift > 0.0:
			var k := 1.0 - exp(-delta * 2.2); yaw = lerp_angle(yaw, _look_to.x, k); pitch = lerpf(pitch, _look_to.y, k); _drift = maxf(0.0, _drift - delta * 0.35)
		_blend = move_toward(_blend, 0.0, delta * 3.0); _apply(delta)
		return
	# hold it all the way forward and you go a little quicker, by and by
	_quick = move_toward(_quick, 1.0 if (want.length() > 0.92 and (stick.length() > 0.0 or Input.is_physical_key_pressed(KEY_SHIFT))) else 0.0, delta * (0.55 if stick.length() > 0.0 else 2.0))
	var pace := lerpf(PACE, QUICK, _quick) * (0.55 if in_water else 1.0)
	var v := Basis(Vector3.UP, yaw) * Vector3(want.x, 0, want.y) * pace; var k2 := 1.0 - exp(-delta * (3.0 if in_water else 9.0))
	velocity.x = lerpf(velocity.x, v.x, k2); velocity.z = lerpf(velocity.z, v.z, k2)
	var free: bool = place != null and place.carry(self, delta)       # (a place can take over how you move: floating in the pool)
	if not free:
		velocity.y = -0.5 if is_on_floor() else velocity.y - 14.0 * delta
		move_and_slide()
	if place != null:
		var b: Rect2 = place.bounds; position.x = clampf(position.x, b.position.x, b.end.x); position.z = clampf(position.z, b.position.y, b.end.y)
		if position.y < place.lowest: put(place.start, place.start_yaw)
	var speed := Vector2(velocity.x, velocity.z).length()
	_blend = move_toward(_blend, clampf(speed / PACE, 0.0, 1.0) if not in_water else 0.0, delta * 4.0)
	var was := _bob; _bob += speed * delta * STRIDE
	if not in_water and is_on_floor() and int(was) != int(_bob): stepped.emit()
	_apply(delta)


func _apply(delta: float) -> void:
	var at: Vector3 = Vector3(0, EYE, 0) if seat == null else seat.eye - position
	if delta <= 0.0: cam.position = at
	else: cam.position = cam.position.lerp(at, 1.0 - exp(-delta * (2.4 if seat != null else 7.0)))
	var b := sin(_bob * PI * 2.0) * 0.5; var o := Vector3(cos(_bob * PI) * 0.012, absf(b) * -0.034, 0) * _blend
	cam.rotation = Vector3(pitch, yaw, cos(_bob * PI) * 0.0035 * _blend); cam.h_offset = o.x; cam.v_offset = o.y
