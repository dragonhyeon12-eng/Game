class_name Stalker
extends Node3D
## THE BACKROOMS' entity (models/creatures/stalker.glb, tools/creatures/player.py build_stalker):
## too tall, too thin, arms past its knees. It stands perfectly still until the power comes back on.
## Then it walks - a long lurching stride, arms swinging loose and late, head twitching - and runs.
##
## It has no pathfinding of its own: its zone gives it points to walk to (see MazeZone).
## Same rig as the player's body, posed the same way (skeleton-space rotations, see PlayerBody).

const ARM_REST_DEG := 50.0

var speed := 0.0               # current ground speed (set by move_to)
var _model: Node3D
var _sk: Skeleton3D
var _ids := {}
var _B := {}
var _L := {}
var _R := {}
var _hip_rest := Vector3.ZERO
var _phase := 0.0
var _t := 0.0
var _twitch := 0.0
var _twitch_t := 0.0
var _fallback: MeshInstance3D


func _ready() -> void:
	_model = Models.instance(["creatures/stalker"])
	if _model == null:
		# no model: a tall black shape will do
		_fallback = MeshInstance3D.new()
		_fallback.mesh = Shapes.mesh("capsule")
		_fallback.scale = Vector3(0.4, 1.2, 0.3)
		_fallback.position.y = 1.2
		_fallback.material_override = Shapes.material(Color(0.6, 0.6, 0.58), 0.8)
		add_child(_fallback)
		return
	add_child(_model)
	var found := _model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	_sk = found[0]
	for i in _sk.get_bone_count():
		var n := _sk.get_bone_name(i)
		_ids[n] = i
		_B[n] = _sk.get_bone_global_rest(i).basis.get_rotation_quaternion()
		_L[n] = _sk.get_bone_rest(i).basis.get_rotation_quaternion()
	_hip_rest = _sk.get_bone_rest(_ids["hips"]).origin


## Walk toward a point at a speed; returns true when there.
func move_to(target: Vector3, spd: float, delta: float) -> bool:
	var to := target - global_position
	to.y = 0.0
	var d := to.length()
	if d < 0.05:
		speed = 0.0
		return true
	var step := minf(spd * delta, d)
	global_position += to / d * step
	speed = spd
	var want := atan2(to.x, to.z) + PI     # the model faces -Z
	rotation.y = lerp_angle(rotation.y, want, clampf(delta * 8.0, 0.0, 1.0))
	return d <= step


func face(point: Vector3, delta: float) -> void:
	var to := point - global_position
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z) + PI, clampf(delta * 6.0, 0.0, 1.0))


func _rot(bone: String, axis: Vector3, deg: float) -> void:
	if _ids.has(bone):
		_R[bone] = Quaternion(axis, deg_to_rad(deg)) * _R.get(bone, Quaternion.IDENTITY)


## Smooth periodic curve through keyframes [[phase 0..1, value], ...] (wraps around).
static func _curve(keys: Array, p: float) -> float:
	p = fposmod(p, 1.0)
	for k in keys.size():
		var a: Array = keys[k]
		var b: Array = keys[(k + 1) % keys.size()]
		var pb: float = b[0] if k + 1 < keys.size() else b[0] + 1.0
		if p >= a[0] and p <= pb:
			var pa: float = a[0]
			var f: float = (p - pa) / maxf(pb - pa, 0.0001)
			f = f * f * (3.0 - 2.0 * f)
			return lerpf(float(a[1]), float(b[1]), f)
	return float(keys[0][1])


# One stride = two steps. Left leg at phase p, right at p + 0.5. Positive thigh = forward, knee = bend.
const THIGH_WALK := [[0.0, 26.0], [0.5, -22.0], [0.72, -6.0], [0.88, 34.0]]
const KNEE_WALK := [[0.0, 6.0], [0.12, 22.0], [0.45, 8.0], [0.68, 64.0], [0.85, 30.0]]
const THIGH_RUN := [[0.0, 38.0], [0.42, -34.0], [0.6, -10.0], [0.8, 62.0]]
const KNEE_RUN := [[0.0, 18.0], [0.15, 40.0], [0.4, 22.0], [0.62, 118.0], [0.82, 70.0]]

## Something hit the ground or a wall: kind "foot" or "hand", side -1 (left) / 1 (right), where.
signal planted(kind: String, side: int, where: Vector3)

var scramble := false     # the chase: hunched almost flat, galloping, dragging itself along by its hands
var grip_side := 0        # scrambling along a wall: -1 left, 1 right, 0 none (that hand claws the wall)
var grab_bars := false    # at the bars: arms through, shaking them
var _prev_p := {}
var _held := 0.0          # a stutter: the pose freezes for a moment while it keeps moving
var _hold_t := 3.0
var _look_target := Vector3.ZERO
var _look_w := 0.0
## Crouched in a corner, face to the wall, rocking, hands up on both walls (behind the glass; or when it can't get
## to you). Getting up is slow and comes in jerks.
var crouch := false
var _crouch_w := 0.0
var _lb := 0.0            # 0 facing the corner, 1 head turned right round to look at you
var _lb_want := 0.0
var _rise_hold := 0.0
var _tilt := 0.0          # stared at: the head lolls over sideways, slowly, much too far
var _tilt_side := 1.0


## Where its head turns to (the player, usually). Its body doesn't have to agree.
func watch(point: Vector3) -> void:
	_look_target = point
	_look_w = 1.0


## Crouched in the corner: turn the head right round to look at `point` (on) - or back to the wall (off).
func look_back(on: bool, point := Vector3.ZERO) -> void:
	_lb_want = 1.0 if on else 0.0
	if on:
		_look_target = point


func _process(delta: float) -> void:
	_t += delta
	if _sk == null:
		return
	# the stutter: every few seconds the animation hangs for a split second, then jerks on
	_hold_t -= delta
	if _held > 0.0:
		_held -= delta
		return
	if _hold_t <= 0.0:
		_hold_t = randf_range(1.8, 4.5)
		_held = randf_range(0.08, 0.22)
	_R.clear()
	_lb = move_toward(_lb, _lb_want, delta * (5.5 if _lb_want > _lb else 0.9))     # snaps round; turns back slowly
	if crouch or _crouch_w > 0.0:
		if crouch:
			_crouch_w = move_toward(_crouch_w, 1.0, delta * 3.0)
		else:
			# getting up: in jerks - a heave, a stop, a heave
			_rise_hold -= delta
			if _rise_hold <= 0.0:
				_crouch_w = move_toward(_crouch_w, 0.0, delta * 2.6)
				if randf() < delta * 5.0:
					_rise_hold = randf_range(0.12, 0.3)
		if _crouch_w > 0.001:
			_pose_crouch(_crouch_w)
			return
	if grab_bars:
		_pose_bars()
		_apply(0.0)
		return
	if scramble and speed > 0.1:
		_pose_scramble(delta)
		return
	var moving := speed > 0.1
	var run := clampf((speed - 2.0) / 1.7, 0.0, 1.0)
	var walk := clampf(speed / 1.2, 0.0, 1.0)
	# stride length grows with speed; the cadence is slow and heavy when walking, frantic when running
	_phase += delta * speed / lerpf(2.1, 3.4, run)
	var X := Vector3.RIGHT
	var Z := Vector3.BACK
	var Y := Vector3.UP

	# --- legs, with a limp: the right leg drags (shorter forward swing, stiffer knee) while walking
	var hip_drop := 0.0
	for side in ["L", "R"]:
		var p := _phase + (0.0 if side == "L" else 0.5)
		var limp := 0.55 if side == "R" else 1.0
		limp = lerpf(1.0, limp, 1.0 - run)
		var th := lerpf(_curve(THIGH_WALK, p), _curve(THIGH_RUN, p), run) * walk
		var kn := lerpf(_curve(KNEE_WALK, p), _curve(KNEE_RUN, p), run) * walk
		if th > 0.0:
			th *= limp
		kn *= lerpf(limp, 1.0, 0.4)
		_rot("thigh." + side, X, th + 8.0 * run)
		_rot("shin." + side, X, -kn - 4.0)
		# the foot: toes up as the heel strikes, pointed as it leaves the ground
		_rot("foot." + side, X, kn * 0.35 - th * 0.25)
		# a slight outward splay: it walks wide
		_rot("thigh." + side, Z, (4.0 if side == "L" else -4.0) * walk)
		if side == "R" and fposmod(p, 1.0) < 0.5:
			hip_drop = sin(fposmod(p, 1.0) * TAU) * 0.06 * (1.0 - run) * walk   # dropping onto the bad leg

	# --- body: pitched forward, rolling with each step, twisting against the legs
	var s := sin(_phase * TAU)
	var lean := 10.0 + 30.0 * run
	_rot("hips", X, -lean * 0.4)
	_rot("spine", X, -lean * 0.6 - 6.0)
	_rot("chest", X, -lean * 0.5 - 8.0)
	_rot("spine", Y, s * 9.0 * walk)
	_rot("chest", Y, -s * 14.0 * walk)
	_rot("hips", Z, s * 5.0 * walk + hip_drop * 60.0)
	_rot("chest", Z, -s * 6.0 * walk)

	# --- arms: too long, hanging, swinging late and loose; flailing behind it when it runs
	for side in ["L", "R"]:
		var sg := 1.0 if side == "L" else -1.0
		var p := _phase + (0.5 if side == "L" else 0.0) - 0.12      # opposite the leg, and late
		var swing := sin(p * TAU)
		# (positive X = forward for a hanging arm)
		_rot("upperarm." + side, Z, sg * (ARM_REST_DEG - 1.0))
		# the torso leans forward; the arms still hang down (gravity), then swing
		var torso_pitch := lean * 1.5 + 14.0
		_rot("upperarm." + side, X, torso_pitch * 0.92 + (swing * (22.0 + 14.0 * run) + 6.0 * run) * walk)
		var elbow := 10.0 + 14.0 * walk + 38.0 * run * (0.4 + 0.6 * maxf(swing, 0.0))
		_rot("forearm." + side, X, elbow)
		_rot("forearm." + side, Y, sg * 10.0 * run)
		# hands flop at the wrist
		_rot("hand." + side, X, 18.0 * sin(p * TAU - 1.2) * walk + 10.0)

	# --- head: twitching; while running it stays locked level (the body heaves under it)
	_twitch_t -= delta
	if _twitch_t <= 0.0:
		_twitch_t = randf_range(0.3, 2.0) if moving else randf_range(0.8, 3.5)
		_twitch = randf_range(-40.0, 40.0) if randf() < 0.6 else randf_range(-85.0, 85.0)
	_rot("neck", X, 10.0 + lean * 0.7)          # counter the lean: the face stays on you
	_rot("head", X, lean * 0.3)
	_rot("head", Z, _twitch * (0.25 if moving else 0.8))
	_rot("head", Y, _twitch * 0.3)
	# watching you (being watched): the head goes over, slowly, to lie almost on its shoulder; fingers working
	_look_w = maxf(_look_w - delta * 1.5, 0.0)
	if _look_w > 0.5 and absf(_tilt) < 1.0:
		_tilt_side = -1.0 if randf() < 0.5 else 1.0
	_tilt = move_toward(_tilt, 68.0 * _tilt_side if _look_w > 0.5 else 0.0, delta * (22.0 if _look_w > 0.5 else 60.0))
	_rot("neck", Z, _tilt * 0.45)
	_rot("head", Z, _tilt * 0.55)
	if absf(_tilt) > 5.0:
		for side in ["L", "R"]:
			_rot("hand." + side, X, sin(_t * 9.0 + (0.0 if side == "L" else 1.7)) * 22.0)
	if not moving:
		# standing: barely swaying, breathing, the head creeping round
		var br := sin(_t * 1.1)
		_rot("chest", X, br * 2.5)
		_rot("spine", Z, sin(_t * 0.37) * 3.0)
		_rot("upperarm.L", X, br * 3.0)
		_rot("upperarm.R", X, -br * 3.0)

	if moving:
		for side in [-1, 1]:
			_plant_check("foot", side, fposmod(_phase + (0.0 if side < 0 else 0.5), 1.0), 0.0)
	# the hips bob: lowest as each foot lands; lower overall when running
	var bob := (0.07 * absf(cos(_phase * TAU)) - 0.035) * walk - 0.12 * run - hip_drop
	_apply(bob, 0.05 * run)


func _apply(bob: float, fwd := 0.0) -> void:
	for bone in _ids:
		var q: Quaternion = _R.get(bone, Quaternion.IDENTITY)
		var b: Quaternion = _B[bone]
		_sk.set_bone_pose_rotation(_ids[bone], _L[bone] * (b.inverse() * q * b))
	_sk.set_bone_pose_position(_ids["hips"], _hip_rest + Vector3(0, bob, fwd))


## Fires `planted` when a limb's phase passes the moment it lands.
func _plant_check(kind: String, side: int, p: float, at: float) -> void:
	var key := kind + str(side)
	var was: float = _prev_p.get(key, p)
	_prev_p[key] = p
	var crossed := (was < at and p >= at) if at > 0.0 else (p < was - 0.5)
	if crossed:
		var right := global_transform.basis.x * -1.0          # the model faces -Z, so its right is -X
		var where := global_position + right * side * (0.3 if kind == "foot" else 0.9) + Vector3(0, 0.05 if kind == "foot" else 1.3, 0)
		planted.emit(kind, side, where)


# A bound: both legs nearly together; the hands reach far ahead, plant, and haul the body through.
const ARM_REACH := [[0.0, -35.0], [0.32, 105.0], [0.42, 95.0], [1.0, -35.0]]
const ELBOW_REACH := [[0.0, 75.0], [0.28, 12.0], [0.42, 22.0], [0.8, 65.0]]
const THIGH_BOUND := [[0.0, 55.0], [0.4, -40.0], [0.6, -15.0], [0.85, 75.0]]
const KNEE_BOUND := [[0.0, 30.0], [0.2, 55.0], [0.45, 25.0], [0.65, 125.0], [0.85, 85.0]]


func _pose_scramble(delta: float) -> void:
	_phase += delta * speed / 2.7
	var X := Vector3.RIGHT
	var Z := Vector3.BACK
	var Y := Vector3.UP
	var s := sin(_phase * TAU)
	# hunched almost flat, the spine heaving with each bound
	var heave := sin(_phase * TAU * 2.0) * 6.0
	_rot("hips", X, -40.0)
	_rot("spine", X, -34.0 - heave)
	_rot("chest", X, -26.0 + heave * 0.5)
	_rot("spine", Y, s * 6.0)
	_rot("chest", Y, -s * 10.0)
	_rot("chest", Z, -s * 8.0)
	var pitch := 100.0
	# legs: a gallop, the right a beat behind the left
	for side in [-1, 1]:
		var nm := "L" if side < 0 else "R"
		var p := _phase + (0.0 if side < 0 else 0.12)
		_rot("thigh." + nm, X, _curve(THIGH_BOUND, p) * 0.8 + 38.0)
		_rot("shin." + nm, X, -_curve(KNEE_BOUND, p) * 0.75 - 4.0)
		_rot("foot." + nm, X, _curve(KNEE_BOUND, p) * 0.3)
		_rot("thigh." + nm, Z, side * -9.0)
		_plant_check("foot", side, fposmod(p, 1.0), 0.0)
	# arms: alternating, reaching far ahead and hauling back; the wall-side arm reaches out to the wall
	for side in [-1, 1]:
		var nm := "L" if side < 0 else "R"
		var sg := 1.0 if side < 0 else -1.0
		var p := _phase + (0.0 if side < 0 else 0.5)
		var on_wall: bool = grip_side == side
		var reach := _curve(ARM_REACH, p) * (0.7 if on_wall else 1.0)
		_rot("upperarm." + nm, Z, sg * (ARM_REST_DEG - 1.0 - (62.0 if on_wall else 12.0)))
		_rot("upperarm." + nm, X, pitch * 0.92 + reach)
		_rot("forearm." + nm, X, _curve(ELBOW_REACH, p))
		_rot("forearm." + nm, Y, sg * 14.0)
		# fingers splayed and hooked while it holds on
		_rot("hand." + nm, X, 35.0 if fposmod(p, 1.0) > 0.42 else -10.0)
		_plant_check("hand" if not on_wall else "wall", side, fposmod(p, 1.0), 0.42)
	# the head, cranked up: eyes forward, on you, twitching
	_twitch_t -= delta
	if _twitch_t <= 0.0:
		_twitch_t = randf_range(0.15, 0.9)
		_twitch = randf_range(-35.0, 35.0)
	_rot("neck", X, 55.0)
	_rot("head", X, 30.0)
	_rot("head", Z, _twitch * 0.5)
	_rot("head", Y, _twitch * 0.2)
	var bob := -0.42 + 0.12 * absf(sin(_phase * TAU))
	_apply(bob, 0.25)


func _pose_bars() -> void:
	var X := Vector3.RIGHT
	var Z := Vector3.BACK
	var shake := sin(_t * 31.0) * 7.0 + sin(_t * 13.0) * 4.0
	_rot("spine", X, -8.0)
	_rot("chest", X, -10.0 + shake * 0.3)
	for side in [-1, 1]:
		var nm := "L" if side < 0 else "R"
		var sg := 1.0 if side < 0 else -1.0
		_rot("upperarm." + nm, Z, sg * (ARM_REST_DEG - 30.0))
		_rot("upperarm." + nm, X, 78.0 + shake * sg)
		_rot("forearm." + nm, X, 55.0 - shake)
		_rot("hand." + nm, X, 40.0)
		_rot("thigh." + nm, X, 10.0 if side < 0 else -6.0)
		_rot("shin." + nm, X, -14.0)
	_twitch_t -= get_process_delta_time()
	if _twitch_t <= 0.0:
		_twitch_t = randf_range(0.1, 0.6)
		_twitch = randf_range(-50.0, 50.0)
	_rot("neck", X, 12.0)
	_rot("head", Z, _twitch * 0.8)
	_rot("head", Vector3.UP, _twitch * 0.3)


## Squatting in the corner, face in it, rocking; long fingers up on both walls, scratching. When it looks back at
## you, the head comes round further than a head should - over its shoulder and on round - tilted, twitching.
func _pose_crouch(k: float) -> void:
	var X := Vector3.RIGHT
	var Z := Vector3.BACK
	var Y := Vector3.UP
	var rock := sin(_t * 1.7) * 5.0 + sin(_t * 4.3) * 1.2
	_rot("hips", X, -16.0 * k)
	_rot("spine", X, (-26.0 - rock) * k)
	_rot("chest", X, (-20.0 - rock * 0.6) * k)
	for side in [-1, 1]:
		var nm := "L" if side < 0 else "R"
		var sg := 1.0 if side < 0 else -1.0
		_rot("thigh." + nm, X, 112.0 * k)
		_rot("thigh." + nm, Z, side * -10.0 * k)
		_rot("shin." + nm, X, -142.0 * k)
		_rot("foot." + nm, X, 34.0 * k)
		var scratch := sin(_t * (5.0 + side * 0.7) + side) * 7.0 * (1.0 - _lb * 0.6)
		_rot("upperarm." + nm, Z, sg * (ARM_REST_DEG - 1.0 - 58.0 * k))
		_rot("upperarm." + nm, X, (148.0 + scratch) * k)
		_rot("forearm." + nm, X, (62.0 - scratch * 1.5) * k)
		_rot("hand." + nm, X, -40.0 * k)
	# the look back
	_twitch_t -= get_process_delta_time()
	if _twitch_t <= 0.0:
		_twitch_t = randf_range(0.08, 0.5) if _lb > 0.5 else randf_range(0.8, 2.5)
		_twitch = randf_range(-14.0, 14.0)
	var yaw := 0.0
	if _lb > 0.0:
		var lt := global_transform.basis.inverse() * (_look_target - (global_position + Vector3(0, 1.0, 0)))
		yaw = clampf(rad_to_deg(atan2(-lt.x, -lt.z)), -172.0, 172.0)
	var lb := _lb * _lb * (3.0 - 2.0 * _lb)
	_rot("neck", X, (-20.0 * (1.0 - lb) + 6.0 * lb) * k)
	_rot("head", X, -10.0 * k)
	_rot("chest", Y, yaw * 0.12 * lb)
	_rot("neck", Y, yaw * 0.48 * lb)
	_rot("head", Y, (yaw * 0.40 + _twitch * 0.4) * lb)
	_rot("head", Z, (24.0 * signf(yaw) + _twitch) * lb + _twitch * 0.15 * (1.0 - lb))
	_apply(-0.92 * k, 0.12 * k)
