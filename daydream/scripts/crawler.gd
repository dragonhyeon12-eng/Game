class_name Crawler
extends Node3D
## What lives in the drowned baths: a thing with too many limbs, made of what fell off the walls. It hunts with its eyes and nothing else, and its eyes are
## lamps: where the yellow light falls it can see, and where it doesn't it can't. Behind something, behind it, or under the water (sit down in it, where it's up to your waist), it goes past.
## It was made in Blender (tools/bake/crawler/how.txt). shaders/crawler.gdshader draws it; the light it throws is in shaders/common.gdshaderinc (gaze_at).

enum {AWAY, WATCH, WALK, STOP, SAW, HUNT, LOST, STRIKE}
const EYES := [Vector3(0.0151, 0.2124, 0.1479), Vector3(-0.0808, 0.2121, 0.1277)]          # where they are in its head
const HEART := Vector3(0.02, 1.745, 0.13)              # the lamp in its chest, as it was made
const NECK := ["neck1", "neck2", "neck3", "neck4", "neck5", "neck6", "head"]
const DRAGS := ["cable_01", "chain_01", "line_01", "flex_01", "lane_01", "hank1_01", "hank2_01", "hank3_01", "hank4_01", "hank5_01"]
const STRIDE := 1.025                                  # metres a second it was made to walk at
const REACH := 17.0                                    # how far its light gets
const WIDE := 0.62                                     # half as wide as that is, in radians (common.gdshaderinc has the same)
const RAYS := 32
const BITE := 1.10                                     # when its teeth meet, in "lunge"; and how far in front of it that is
const ARM := 3.95
const FELT := 2.6                                      # this near, it doesn't need to see you; or this near, if you're under the water
const FELT_UNDER := 1.3

var place                                              # the place it's in, which says where it may go:
var rect := Rect2(-1000, -1000, 2000, 2000)            # ...inside this
var posts: Array = []                                  # ...and round these: Vector3(x, z, how near its middle may come)
var route: Array = []                                  # where it goes when there's nobody about: Vector2, one after another
var round_ := false                                    # from the last of them to the first again (or back the way it came)
var walk := 1.10
var chase := 3.0
var ground := 0.0
var state := AWAY
var blind := false                                     # (for tests that walk past it)
var yaw := 0.0
var seen := 0.0                                        # how sure it is there's somebody there: 1 is sure
var mat: ShaderMaterial
var eye := Vector3.ZERO                                # where its eyes are now, and which way they look
var way := Vector3(0, 0, 1)
var lit := 0.0                                         # how bright they are
var lit_to := 1.0
var _at := 0
var _on := 1
var _for := 0.0                                        # how long it's been doing what it's doing
var _t := 0.0
var _last := Vector3.ZERO                              # where it last saw you, and how long ago
var _since := 0.0
var _speed := 0.0
var _turned := 0.0                                     # how fast it's turning
var _lag := 0.0
var _near := PackedFloat32Array()                      # how far its light gets, each way
var _half := 0
var _rig: Node3D
var _skel: Skeleton3D
var _play: AnimationPlayer
var _neck: Array = []
var _drags: Array = []
var _chest := 0
var _heart := Vector3.ZERO
var _glows: Array = []
var _warm: MeshInstance3D
var _doing := ""
var _steps := 0.0
var _loop: Array = []                                  # what you hear of it dragging itself along: left and right
var _breath := 3.0
var _sink := 0.0
var _iris := Vector3(0, 0, 1)                          # its eyes turn in their sockets
var _struck := false
var _shut := 0.0                                       # how long it's been looking at you where it can't get at you: after a while it leaves you alone there


func _ready() -> void:
	_rig = load("res://places/crawler.glb").instantiate(); add_child(_rig); _skel = _rig.find_child("Skeleton3D", true, false); _play = _rig.find_child("AnimationPlayer", true, false); _play.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for a in ["crawl", "wait"]: _play.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	var body: MeshInstance3D = _skel.find_child("crawler", false, false); mat = Kit.mat("crawler", {"coat": Kit.pic("crawler_coat"), "relief": Kit.pic("crawler_relief"), "glow": Kit.pic("crawler_glow"), "grain": Kit.grain(), "stuff": Real.stuff("stuff"), "stuff_relief": Real.stuff("stuff_relief")})
	body.material_override = mat; body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; body.custom_aabb = AABB(Vector3(-4, -1, -7), Vector3(8, 5, 12))
	for n in NECK: _neck.append(_skel.find_bone(n))
	for n in DRAGS: _drags.append(_skel.find_bone(n))
	_chest = _skel.find_bone("spine3"); _heart = _skel.get_bone_global_rest(_chest).affine_inverse() * HEART
	_near.resize(RAYS); _near.fill(REACH)
	for i in 2: var g: MeshInstance3D = place.glow(Vector3.ZERO, 0.4, Vector3(1.0, 0.70, 0.12), 0.0); g.set_meta("reach", 2.2); _glows.append(g)
	_warm = place.glow(Vector3.ZERO, 1.5, Vector3(1.0, 0.46, 0.14), 0.0); _warm.set_meta("reach", 5.0)
	for s in ["l", "r"]: var p := AudioStreamPlayer.new(); p.stream = place.main.sound._file("crawler_drag_" + s); p.volume_db = -80.0; add_child(p); _loop.append(p); if p.stream: p.stream.loop = true
	gone()


func _exit_tree() -> void: RenderingServer.global_shader_parameter_set("gaze", Vector4.ZERO)


# ---------------------------------------------------------------- what it's told

## It isn't here.
func gone() -> void:
	state = AWAY; visible = false; lit = 0.0; seen = 0.0; _say(); RenderingServer.global_shader_parameter_set("gaze", Vector4.ZERO); place.main.lens.fear = 0.0
	for g in _glows + [_warm]: g.material_override.set_shader_parameter("strength", 0.0)
	for p in _loop: p.stop()


## Out there, looking at you, and not coming.
func watch(at: Vector3) -> void:
	ground = at.y; position = at; state = WATCH; _for = 0.0; lit = 0.0; lit_to = 0.0; _sink = 0.0; visible = true; yaw = _to_you(); _do("wait", 0.0); _play.advance(randf() * 2.0)


func sink() -> void: if state == WATCH and _sink <= 0.0: _sink = 0.001


## Here, going round. `from`: which of the places on its way it's at.
func begin(from := 0, on := 1) -> void:
	_at = from; _on = on; if not round_ and (from == 0 and on < 0 or from == route.size() - 1 and on > 0): _on = -on
	position = Vector3(route[from].x, ground, route[from].y); var q: Vector2 = route[_next()]; yaw = atan2(q.x - position.x, q.y - position.z); way = Vector3(sin(yaw), -0.25, cos(yaw)).normalized(); state = WALK; _for = 0.0; seen = 0.0; lit = 0.0; lit_to = 1.0; visible = true; _do("crawl", 0.0)
	for p in _loop: if p.stream: p.play(randf() * p.stream.get_length() if p == _loop[0] else _loop[0].get_playback_position())


func farthest(p: Vector3) -> int:
	var best := 0
	for i in route.size(): if route[i].distance_to(Vector2(p.x, p.z)) > route[best].distance_to(Vector2(p.x, p.z)): best = i
	return best


func hunting() -> bool: return state in [SAW, HUNT, STRIKE]


# ---------------------------------------------------------------- what it sees

func _you() -> Vector3: return place.main.walker.cam.global_position
func _to_you() -> float: var d: Vector3 = place.main.walker.position - position; return atan2(d.x, d.z)


## How much of its light gets to `p`: what shaders/common.gdshaderinc draws (gaze_at), and what's in between asked exactly.
func light_at(p: Vector3) -> float:
	var o := p - eye; var d := o.length(); if d > REACH or d < 0.05: return 0.0
	var r := acos(clampf(o.dot(way) / d, -1.0, 1.0)); if r > 0.50: return 0.0
	var k := (0.75 * smoothstep(0.50, 0.24, r) + 0.55 * exp(-r * r * 22.0)) * smoothstep(REACH, REACH * 0.55, d); return k if k > 0.02 and clear(eye, p) else 0.0


func clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b); q.exclude = [place.main.walker.get_rid()]; return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _felt() -> float: var w: Walker = place.main.walker; return FELT_UNDER if w.in_water and _you().y < w.surface - 0.03 else FELT


## Can it see you? 0: no, 1: as well as it ever could.
func sees() -> float:
	var w: Walker = place.main.walker; if blind or lit < 0.3 or _shut > 6.0 and place.safe_from_it(w.position): return 0.0
	var e := _you(); if w.in_water and e.y < w.surface - 0.03: return 0.0          # (nothing shows through that water)
	return maxf(light_at(e), light_at(e - Vector3(0, 0.55, 0))) * lit


# ---------------------------------------------------------------- what it does

func _next() -> int: return posmod(_at + _on, route.size()) if round_ else clampi(_at + _on, 0, route.size() - 1)


func _process(delta: float) -> void:
	if state == AWAY: return
	var main = place.main; if main.mode == "menu": for p in _loop: p.volume_db = -80.0
	if main.mode == "menu" or main.place != place: return
	delta = minf(delta, 0.1); _t += delta; _for += delta; var k := sees() if state != WATCH else 0.0; var you: Vector3 = main.walker.position; var far := Vector2(you.x - position.x, you.z - position.z).length()
	_shut = minf(_shut + delta, 30.0) if hunting() and place.safe_from_it(you) else maxf(0.0, _shut - delta * (1.0 if place.safe_from_it(you) else 10.0)); if _shut > 6.0 and hunting(): _shut = 30.0
	if state in [WALK, STOP, LOST]:
		if k > 0.03: seen = minf(1.0, seen + delta * k * lerpf(2.6, 0.75, clampf(far / REACH, 0.0, 1.0)) * (1.6 if state == LOST else 1.0)); _last = you
		elif far < _felt() and not blind and clear(position + Vector3(0, 1.7, 0), _you()): seen = minf(1.0, seen + delta * 2.0); _last = you
		else: seen = maxf(0.0, seen - delta * 0.30)
		if seen >= 1.0: _be(SAW); _last = you; main.sound.play("crawler_saw", -3.0)
	match state:
		WATCH: _watch(delta)
		WALK:
			var q: Vector2 = route[_next()]; var wary := seen > 0.22
			_go(q, walk if not wary else 0.0, delta); _look_to(Vector3(sin(yaw + 0.62 * sin(_t * 0.62) + 0.14 * sin(_t * 1.9)), -0.27 + 0.05 * sin(_t * 0.9), cos(yaw + 0.62 * sin(_t * 0.62) + 0.14 * sin(_t * 1.9))) if not wary else _last + Vector3(0, 1.2, 0) - eye, 1.6 if not wary else 3.2, delta)
			if Vector2(position.x, position.z).distance_to(q) < 0.8:
				_at = _next()
				if not round_ and (_at == 0 or _at == route.size() - 1): _on = -_on; _be(STOP)
		STOP:          # it stands there and looks about
			_go(Vector2(position.x, position.z), 0.0, delta); var a := yaw + 1.15 * sin(_for * 0.95); _look_to(Vector3(sin(a), -0.24, cos(a)) if seen <= 0.22 else _last + Vector3(0, 1.2, 0) - eye, 2.2, delta)
			if _for > 6.6 and seen <= 0.22: _be(WALK)
		SAW:           # up on its back legs, and what it does isn't a shout
			yaw = _turn(_to_you(), 2.4, delta); _speed = move_toward(_speed, 0.0, delta * 6.0); _look_to(_you() - eye, 7.0, delta)
			if k > 0.0: _last = you
			if _for > 0.85: _be(HUNT); _since = 0.0
		HUNT:
			if k > 0.02 or far < _felt(): _last = you; _since = 0.0
			else: _since += delta
			_go(Vector2(_last.x, _last.z), chase if _since < 0.1 else chase * clampf((Vector2(_last.x - position.x, _last.z - position.z).length() - 1.9) / 2.6, 0.12, 1.0), delta)          # (once it can't see you it slows up, short of where you were)
			_look_to(_last + Vector3(0, 1.3, 0) - eye, 5.0, delta); seen = 1.0; var off := absf(angle_difference(yaw, _to_you()))
			if not place.safe_from_it(you) and far < 4.9 and off < 0.45 and _since < 0.3 and absf(you.y - ground) < 1.3 and not main.busy and clear(position + Vector3(0, 1.9, 0), _you()): _be(STRIKE); _struck = false; _do("lunge", 0.12); _play.seek(0.34, true)
			elif _since > 4.0 or _since > 0.7 and Vector2(_last.x - position.x, _last.z - position.z).length() < 3.0 or _since > 1.2 and _speed < 0.25: _be(LOST)
		LOST:          # where did you go
			_go(Vector2(_last.x, _last.z), walk if Vector2(_last.x - position.x, _last.z - position.z).length() > 2.6 and _for < 4.0 else 0.0, delta); var b := yaw + 1.25 * sin(_for * 1.35); _look_to(Vector3(sin(b), -0.22, cos(b)) if seen <= 0.5 else _last + Vector3(0, 1.2, 0) - eye, 3.0, delta)
			if _for < 0.05: seen = 0.45
			if _for > 8.5: _nearest(); _be(WALK); place.lost_you()
		STRIKE: _bite(you, far, delta)
	lit = move_toward(lit, lit_to * (1.0 if state != SAW or fposmod(_for * 11.0, 1.0) > 0.25 else 0.35), delta * 5.0); _pose(delta); _shine(delta); _hear(delta, far)
	main.lens.fear = move_toward(main.lens.fear, (0.34 * smoothstep(13.0, 4.0, far) + (0.22 if hunting() else 0.0)) if state != WATCH else 0.0, delta * 0.6)


func _be(s: int) -> void:
	state = s; _for = 0.0
	match s:
		WALK, HUNT: _do("crawl", 0.25)
		STOP, LOST: _do("wait", 0.5)
		SAW: _do("lunge", 0.2); _play.seek(0.0, true)
	place.it_did(s)


## The stop on its way that's nearest to where it's ended up.
func _nearest() -> void:
	var best := 1e9
	for i in route.size(): var d: float = route[i].distance_to(Vector2(position.x, position.z)); if d < best and i != (_at if round_ else -1): best = d; _at = posmod(i - _on, route.size()) if round_ else clampi(i - _on, 0, route.size() - 1)


func _turn(to: float, fast: float, delta: float) -> float:
	var d := angle_difference(yaw, to); var s := clampf(d * 2.4, -fast, fast); _turned = lerpf(_turned, s, 1.0 - exp(-delta * 5.0)); return yaw + _turned * delta


## Toward there, round whatever's in the way.
func _go(to: Vector2, fast: float, delta: float) -> void:
	var p := Vector2(position.x, position.z); var aim := to
	for o: Vector3 in posts:
		var c := Vector2(o.x, o.y); var way_ := to - p; var long := way_.length(); if long < 0.01: break
		var d := way_ / long; var along := clampf((c - p).dot(d), 0.0, long); var by := p + d * along - c
		if along > 0.0 and by.length() < o.z: var side := by.normalized() if by.length() > 0.05 else Vector2(-d.y, d.x); aim = c + side * (o.z + 0.7); break          # (by its nearer side)
	var go := aim - p; var want := yaw
	if go.length() > 0.3 and fast > 0.0: want = atan2(go.x, go.y)
	yaw = wrapf(_turn(want, 0.85 if fast < 2.0 else 1.9, delta), -PI, PI); var off := absf(angle_difference(yaw, want)); _speed = move_toward(_speed, fast * clampf(1.25 - off * 0.95, 0.0, 1.0) * clampf(go.length() * 0.8, 0.0, 1.0), delta * (1.6 if fast < 2.0 else 3.4))
	p += Vector2(sin(yaw), cos(yaw)) * _speed * delta
	for o: Vector3 in posts: var c := Vector2(o.x, o.y); if p.distance_to(c) < o.z: p = c + (p - c).normalized() * o.z
	p = p.clamp(rect.position, rect.end); position = Vector3(p.x, ground, p.y)


func _look_to(d: Vector3, fast: float, delta: float) -> void:
	d = d.normalized(); var a := clampf(angle_difference(yaw, atan2(d.x, d.z)), -1.5, 1.5) + yaw; var y := clampf(asin(clampf(d.y, -1.0, 1.0)), -0.75, 0.35); var to := Vector3(sin(a) * cos(y), sin(y), cos(a) * cos(y)); var far := way.angle_to(to)
	if far > 0.001: way = way.slerp(to, minf(1.0, (1.0 - exp(-delta * fast)) if far < 3.0 else 0.2)).normalized()


## Out on the water, with only its eyes over it.
func _watch(delta: float) -> void:
	yaw = lerp_angle(yaw, _to_you(), 1.0 - exp(-delta * 0.9)); _look_to(_you() - eye, 2.0, delta)
	if _sink > 0.0: _sink += delta; position.y = ground - 0.30 * _sink * _sink; if _sink > 2.6: gone()
	else: position.y = ground + 0.035 * sin(_t * 0.8)


## It rears up, and then it's where you are.
func _bite(you: Vector3, far: float, delta: float) -> void:
	var main = place.main; var t := _play.current_animation_position; _look_to(_you() - eye, 9.0, delta); _speed = 0.0
	if not _struck:
		yaw = _turn(_to_you(), 2.2, delta)
		if t > 0.96:
			if not place.safe_from_it(you) and far < 5.4 and absf(angle_difference(yaw, _to_you())) < 0.55 and not main.busy and clear(position + Vector3(0, 1.9, 0), _you()): _struck = true; main.walker.held = true; main.walker.stand(); main.sound.play("crawler_bite", 0.0); main.hands.startle(1.0)
			elif t > 1.3: main.sound.play("crawler_bite", -7.0, 0.9); _struck = false; if t > 1.75: _be(HUNT); _since = 0.0
	if _struck:          # (so that it's face to face, whatever you were standing on)
		var d := Vector2(you.x - position.x, you.z - position.z).normalized(); var at := Vector2(you.x, you.z) - d * ARM; var k := 1.0 - exp(-delta * 22.0); position = position.lerp(Vector3(at.x, you.y, at.y), k); yaw = lerp_angle(yaw, atan2(d.x, d.y), k)
		var e := eye - _you(); var w: Walker = main.walker; w.yaw = lerp_angle(w.yaw, atan2(-e.x, -e.z), k); w.pitch = lerpf(w.pitch, clampf(atan2(e.y, Vector2(e.x, e.z).length()), -0.6, 0.9), k)
		if t > BITE + 0.16: state = AWAY; main.caught()


# ---------------------------------------------------------------- how it holds itself

func _do(a: String, over: float) -> void: _doing = a; _play.play(a, over)


func _pose(delta: float) -> void:
	rotation.y = yaw; var rate := 1.0
	if _doing == "crawl": rate = maxf(_speed / STRIDE, absf(_turned) * 1.1) if state != HUNT else clampf(_speed / STRIDE, 0.6, 2.6)
	elif _doing == "wait": rate = 1.0 if state != WATCH else 0.6
	elif state == SAW: rate = 0.9
	_play.advance(delta * rate)
	# the ropes swing wide when it turns
	_lag = lerpf(_lag, clampf(-_turned * 0.30, -0.5, 0.5), 1.0 - exp(-delta * 2.5))
	if absf(_lag) > 0.01:
		for b in _drags: var up := (_skel.get_bone_global_pose(_skel.get_bone_parent(b)).basis.orthonormalized().inverse() * Vector3.UP).normalized(); _skel.set_bone_pose_rotation(b, Quaternion(up, _lag) * _skel.get_bone_pose_rotation(b))
	# and its neck bends to where it's looking, a bit at every joint
	var h := _skel.get_bone_global_pose(_neck[-1]); var is_ := h.basis.z.normalized(); var to := (Basis(Vector3.UP, -yaw) * way); to = Vector3(to.x, to.y - 0.06, to.z).normalized(); var turn := Quaternion(is_, to) if is_.dot(to) > -0.98 else Quaternion.IDENTITY; var much := turn.get_angle(); var k := 1.0
	if state == STRIKE or state == SAW: k = 0.55 if not _struck else 0.25
	if much > 0.02:
		var axis := is_.cross(to).normalized(); var was: Array = []; for b in _neck: was.append(_skel.get_bone_global_pose(b).basis.get_rotation_quaternion())
		var over := _skel.get_bone_global_pose(_skel.get_bone_parent(_neck[0])).basis.get_rotation_quaternion()
		for i in _neck.size(): var q: Quaternion = Quaternion(axis, much * k * (i + 1) / _neck.size()) * was[i]; _skel.set_bone_pose_rotation(_neck[i], over.inverse() * q); over = q
	var g := global_transform; var hd := g * _skel.get_bone_global_pose(_neck[-1]); var both := [hd * EYES[0], hd * EYES[1]]; eye = (both[0] + both[1]) * 0.5; var c: Vector3 = g * (_skel.get_bone_global_pose(_chest) * _heart); var cam := _you(); var hide_: float = place._lv if place.get("_lv") != null else -1000.0
	mat.set_shader_parameter("heart", Vector4(c.x, c.y, c.z, 0.55 * (0.82 + 0.18 * sin(_t * 1.7)))); mat.set_shader_parameter("water", hide_)
	var facing := smoothstep(-0.10, 0.45, way.dot((cam - eye).normalized())); var d := cam.distance_to(eye); var shut := 0.0 if fposmod(_t, 7.3) < 0.13 and state != STRIKE else 1.0; var x: Vector3 = (both[0] - both[1]).normalized()
	var at_you := (cam - eye).normalized() if seen > 0.22 or state == WATCH else way; var front := hd.basis.z.normalized(); at_you = front.slerp(at_you, minf(1.0, 1.05 / maxf(front.angle_to(at_you), 0.01))) if front.angle_to(at_you) < 3.0 else front; _iris = _iris.lerp(at_you, 1.0 - exp(-delta * 14.0)).normalized()
	mat.set_shader_parameter("ball_a", both[0]); mat.set_shader_parameter("ball_b", both[1]); mat.set_shader_parameter("iris", _iris)
	for i in 2:
		var q: MeshInstance3D = _glows[i]; var at := eye + x * ((1.0 if i == 0 else -1.0) * maxf(0.049, d * (0.0098 if state != WATCH else 0.0125))); at += (cam - at).normalized() * 0.14; q.global_position = at; q.scale = Vector3.ONE * clampf(0.09 + d * 0.0185, 0.12, 1.5) * (1.0 if state != WATCH else 1.9); q.material_override.set_shader_parameter("strength", (0.95 if at.y > hide_ - 0.02 else 0.0) * facing * shut * clampf(0.16 + d * 0.06, 0.20, 0.95) * (1.0 if state != WATCH else 1.7) * (1.0 if state != WATCH or _sink < 1.6 else 0.0))
	mat.set_shader_parameter("eyes", shut * (1.0 + 0.5 * seen)); _warm.global_position = c; _warm.material_override.set_shader_parameter("strength", 0.30 if c.y > hide_ else 0.0)


## Its light, and how far that gets each way: half of them one time, half the next.
func _shine(_delta: float) -> void:
	var on := lit if state != WATCH else 0.0
	if on > 0.0:
		var space := get_world_3d().direct_space_state; var f := atan2(way.z, way.x); var y := ground + 1.25; var from := Vector3(eye.x, y, eye.z); var ok := clear(position + Vector3(0, 1.9, 0), eye); _half = 1 - _half
		for i in range(_half, RAYS, 2):
			if not ok: _near[i] = 0.0; continue
			var a := f + (float(i) / (RAYS - 1) * 2.0 - 1.0) * WIDE; var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(cos(a), 0, sin(a)) * REACH); q.exclude = [place.main.walker.get_rid()]; var hit := space.intersect_ray(q); _near[i] = REACH * 1.5 if hit.is_empty() else from.distance_to(hit.position)
		RenderingServer.global_shader_parameter_set("gaze_a", _sixteen(0)); RenderingServer.global_shader_parameter_set("gaze_b", _sixteen(16))
	RenderingServer.global_shader_parameter_set("gaze_way", Vector4(way.x, way.y, way.z, REACH)); RenderingServer.global_shader_parameter_set("gaze", Vector4(eye.x, eye.y, eye.z, on * (1.9 + 0.7 * seen)))


func _sixteen(o: int) -> Projection:
	var l: Array = []; for c in 4: l.append(Vector4(_near[o + c * 4], _near[o + c * 4 + 1], _near[o + c * 4 + 2], _near[o + c * 4 + 3]))
	return Projection(l[0], l[1], l[2], l[3])


func _say() -> void: if mat: mat.set_shader_parameter("eyes", 0.0)


# ---------------------------------------------------------------- what you hear of it

func _hear(delta: float, far: float) -> void:
	var main = place.main; var c: Camera3D = main.walker.cam; var side := clampf(c.global_basis.x.dot((position - c.global_position).normalized()), -1.0, 1.0); var near := clampf(1.0 - far / 26.0, 0.0, 1.0); var hid := 1.0 if clear(position + Vector3(0, 1.9, 0), c.global_position) else 0.55
	var loud := near * near * hid * clampf((_speed + absf(_turned) * 0.5) / 1.4, 0.0, 1.0)
	for i in 2: var p: AudioStreamPlayer = _loop[i]; var s := (1.0 - side if i == 0 else 1.0 + side) * 0.5; p.volume_db = linear_to_db(maxf(loud * lerpf(0.25, 1.0, s) * 0.60, 0.0001)); p.pitch_scale = lerpf(p.pitch_scale, 0.9 + 0.22 * clampf(_speed / 3.0, 0.0, 1.0), 0.1); if p.stream and not p.playing and state != WATCH: p.play()
	if state == WATCH: return
	# a hand or a foot, somewhere, comes down
	_steps += delta * maxf(_speed / STRIDE, absf(_turned) * 0.9) / 1.6 * 5.0
	if _steps > 1.0:
		_steps = fposmod(_steps, 1.0) + randf_range(-0.25, 0.1); if near > 0.02: main.sound.play("crawler_step%d" % (1 + randi() % 4), linear_to_db(maxf(near * near * hid, 0.001)) - 5.0, randf_range(0.86, 1.10))
		if place.get("_lv") != null and place._lv > ground + 0.04 and far < 20.0: main.lens.air.ring(position + Vector3(randf_range(-2.2, 2.2), 0, randf_range(-2.4, 2.2)), 0.9)
	_breath -= delta
	if _breath < 0.0: _breath = randf_range(5.5, 10.0) if not hunting() else randf_range(1.6, 2.6); if near > 0.05: main.sound.play("crawler_breath", linear_to_db(maxf(near * hid, 0.001)) - 6.0, randf_range(0.9, 1.08) if not hunting() else randf_range(1.15, 1.3))
