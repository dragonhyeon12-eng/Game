class_name Walker
extends CharacterBody3D
## You. A slow walk, a run while your breath lasts, a jump, a look round, a place to sit.

const EYE := 1.60
const PACE := 1.45
const RUN := 3.8
const LEAP := 4.5                       # how fast you leave the ground (0.7 m up)
const STEP := 0.42                      # as high as you can go without jumping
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
var surface := 0.0                      # where the water is, while you're in it
var sink := 0.0                         # how fast you're going up or down in it
var run := false                        # asked to (the button; on a keyboard it's Shift)
var running := 0.0                      # 0..1, how much you are
var stamina := 1.0
var drag := 1.0                         # how much the place slows you (wading), or how well you swim
var tired := false                      # out of breath: not again until some of it is back
signal stepped
signal landed
signal wants_up
var _bob := 0.0
var _blend := 0.0
var _rest := 0.0
var _ask := 0.0                         # a jump asked for a moment ago still counts
var _ground := 0.0                      # and so does ground you've only just left
var _fell := 0.0
var _look_to := Vector2.ZERO            # where the eyes are drifting to, while sitting down
var _drift := 0.0


func _init() -> void:
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.28; s.height = 1.66; c.shape = s; c.position.y = 0.83; add_child(c)
	floor_max_angle = deg_to_rad(64); floor_snap_length = 0.35; safe_margin = 0.005
	cam = Camera3D.new(); cam.fov = 68; cam.near = 0.04; cam.far = 1200.0; add_child(cam)


func put(t: Vector3, face: float, up := 0.0) -> void:
	position = t; yaw = face; pitch = up; velocity = Vector3.ZERO; seat = null; eye = EYE; in_water = false; _drift = 0.0; run = false; sink = 0.0; drag = 1.0; _ask = 0.0; _fell = 0.0; _apply(0.0)


func turn(d: Vector2) -> void:
	if held and seat == null: return
	_drift = 0.0; yaw = wrapf(yaw - d.x * 0.0024 * Keep.look, -PI, PI); pitch = clampf(pitch - d.y * 0.0024 * Keep.look, -1.45, 1.45)


## Up, or if you're in the water, under it.
func jump() -> void:
	if held or seat != null: return
	if in_water:
		if place.brink: _ask = 0.3; return          # (at the side: out)
		if absf(sink) < 1.0: sink = -3.4; place.main.sound.play("splash", -15.0, 1.25)
	else: _ask = 0.16


## Something low in the way: up on to it, instead of stopping dead.
func _climb(v: Vector3) -> void:
	var flat := Vector3(v.x, 0, v.z)
	if flat.length() < 0.2 or velocity.y > 1.0: return
	var ahead := flat.normalized() * 0.13; var t := global_transform; var most := STEP if is_on_floor() else STEP * 0.6; var hit := KinematicCollision3D.new()
	if not test_move(t, ahead, hit) or hit.get_normal().y > 0.44: return         # (nothing there, or it's a slope)
	var up := Vector3.UP * most
	if test_move(t, up): return
	t.origin += up
	if test_move(t, ahead): return
	t.origin += ahead
	if not test_move(t, -up, hit) or hit.get_normal().y < 0.44: return
	var to := t.origin + hit.get_travel()
	if to.y - position.y < 0.015: return
	cam.position -= to - position; position = to; velocity.y = 0.0


func sit(s: Dictionary) -> void:
	run = false; seat = s; velocity = Vector3.ZERO; _look_to = Vector2(s.yaw, s.get("pitch", 0.0)); _drift = 1.0


func stand() -> void:
	if seat == null: return
	position = seat.stand; if seat.has("duck"): in_water = false; place.main.sound.play("drip", -10.0)
	seat = null


func _physics_process(delta: float) -> void:
	var want := stick
	if want.length() < 0.05:
		want = Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))).limit_length(1.0)
	if held: want = Vector2.ZERO
	_ask -= delta; _ground -= delta; _rest -= delta
	if seat != null:
		stamina = minf(1.0, stamina + delta * 0.3); tired = tired and stamina < 0.35; running = 0.0
		if want.length() > 0.6: wants_up.emit()
		if _drift > 0.0:
			var k := 1.0 - exp(-delta * 2.2); yaw = lerp_angle(yaw, _look_to.x, k); pitch = lerpf(pitch, _look_to.y, k); _drift = maxf(0.0, _drift - delta * 0.35)
		_blend = move_toward(_blend, 0.0, delta * 3.0); _apply(delta)
		return
	# running takes breath, and it comes back when you stop
	if want.length() < 0.3: run = false
	var go := (run or Input.is_physical_key_pressed(KEY_SHIFT)) and want.length() > 0.5 and not tired and not in_water
	if go:
		if Vector2(velocity.x, velocity.z).length() > 1.0: stamina = maxf(0.0, stamina - delta / 8.0)         # (not for pushing at a wall)
		_rest = 0.8
		if stamina <= 0.0: tired = true; run = false
	elif _rest <= 0.0: stamina = minf(1.0, stamina + delta / 6.0)
	if tired and stamina > 0.35: tired = false
	running = move_toward(running, 1.0 if go else 0.0, delta * 3.0)
	var pace := lerpf(PACE, RUN, running) * (0.55 if in_water else 1.0) * drag
	var v := Basis(Vector3.UP, yaw) * Vector3(want.x, 0, want.y) * pace; var k2 := 1.0 - exp(-delta * (3.0 if in_water else (9.0 if is_on_floor() else 2.5)))
	velocity.x = lerpf(velocity.x, v.x, k2); velocity.z = lerpf(velocity.z, v.z, k2)
	var free: bool = place != null and place.carry(self, delta)       # (a place can take over how you move: floating in the pool)
	if not free:
		var was_on := is_on_floor()
		if was_on: _ground = 0.12
		velocity.y = -0.5 if was_on else velocity.y - 14.0 * delta
		if _ask > 0.0 and _ground > 0.0: velocity.y = LEAP; _ask = 0.0; _ground = 0.0; stepped.emit()
		_climb(v); _fell = velocity.y
		move_and_slide()
		if is_on_floor() and not was_on and _fell < -2.0: cam.position.y -= clampf(-_fell * 0.018, 0.0, 0.14); landed.emit()
	if place != null:
		var b: Rect2 = place.bounds; position.x = clampf(position.x, b.position.x, b.end.x); position.z = clampf(position.z, b.position.y, b.end.y)
		if position.y < place.lowest: put(place.start, place.start_yaw)
	var speed := Vector2(velocity.x, velocity.z).length()
	_blend = move_toward(_blend, clampf(speed / PACE, 0.0, 1.0) if not in_water else 0.0, delta * 4.0)
	var was := _bob; _bob += speed * delta * lerpf(STRIDE, 0.80, running) * (1.0 if is_on_floor() else 0.0)
	if not in_water and is_on_floor() and int(was) != int(_bob): stepped.emit()
	_apply(delta)


func _apply(delta: float) -> void:
	var at: Vector3 = Vector3(0, EYE, 0) if seat == null else seat.eye - position
	if delta <= 0.0: cam.position = at
	else: cam.position = cam.position.lerp(at, 1.0 - exp(-delta * (2.4 if seat != null else 7.0)))
	var b := sin(_bob * PI * 2.0) * 0.5; var o := Vector3(cos(_bob * PI) * 0.012, absf(b) * -0.034, 0) * _blend * (1.0 + running * 0.9)
	cam.rotation = Vector3(pitch, yaw, cos(_bob * PI) * 0.0035 * _blend); cam.h_offset = o.x; cam.v_offset = o.y
