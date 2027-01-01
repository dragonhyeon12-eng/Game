class_name Hands
extends Node3D
## Your hands (tools/bake/shelf_hands.py). They swing when you walk, pump when you run, part the water when you swim, hold the torch where it's dark,
## and go to whatever you're doing: `reach` once, or `work` for as long as you keep asking. `startle` is for when something's there.

# the right hand's bones, as it was made: palm down, fingers along -z, thumb at -x. [where it bends, twice more, its tip], how thick, which way its back faces
const FINGERS := [
	[Vector3(-0.022, -0.011, -0.020), Vector3(-0.0485, -0.0165, -0.050), Vector3(-0.0660, -0.0175, -0.0810), Vector3(-0.0765, -0.0160, -0.1075), [0.0165, 0.0122, 0.0108], Vector3(-0.50, 0.84, -0.20)],
	[Vector3(-0.0260, 0.0035, -0.0880), Vector3(-0.0300, 0.0035, -0.1310), Vector3(-0.0322, 0.0025, -0.1565), Vector3(-0.0338, 0.0010, -0.1760), [0.0108, 0.0092, 0.0081], Vector3(-0.05, 1, 0)],
	[Vector3(-0.0045, 0.0055, -0.0915), Vector3(-0.0050, 0.0055, -0.1395), Vector3(-0.0052, 0.0045, -0.1690), Vector3(-0.0054, 0.0030, -0.1895), [0.0111, 0.0094, 0.0083], Vector3(0, 1, 0)],
	[Vector3(0.0155, 0.0038, -0.0860), Vector3(0.0186, 0.0038, -0.1298), Vector3(0.0204, 0.0028, -0.1572), Vector3(0.0217, 0.0013, -0.1772), [0.0105, 0.0089, 0.0079], Vector3(0.05, 1, 0)],
	[Vector3(0.0325, -0.0008, -0.0765), Vector3(0.0382, -0.0008, -0.1105), Vector3(0.0415, -0.0015, -0.1310), Vector3(0.0440, -0.0028, -0.1490), [0.0092, 0.0077, 0.0068], Vector3(0.14, 0.99, 0)]]
# how far each finger's bent at its three joints, thumb first; then how far they're spread
const SHAPES := {
	"easy": [[0.10, 0.25, 0.25], [0.35, 0.45, 0.25], [0.42, 0.50, 0.30], [0.48, 0.55, 0.30], [0.50, 0.50, 0.30], 0.0],
	"fist": [[0.62, 0.95, 0.85], [1.25, 1.45, 0.80], [1.30, 1.50, 0.85], [1.32, 1.50, 0.85], [1.30, 1.45, 0.80], -0.2],
	"hold": [[0.50, 0.55, 0.35], [0.98, 1.10, 0.62], [1.00, 1.16, 0.66], [1.02, 1.18, 0.66], [1.02, 1.12, 0.62], -0.1],
	"grip": [[0.35, 0.50, 0.35], [0.80, 1.00, 0.55], [0.82, 1.05, 0.58], [0.84, 1.05, 0.58], [0.84, 1.00, 0.55], 0.0],
	"flat": [[-0.05, 0.05, 0.05], [0.04, 0.10, 0.05], [0.02, 0.10, 0.05], [0.04, 0.12, 0.05], [0.06, 0.14, 0.06], 0.3],
	"point": [[0.40, 0.70, 0.50], [0.08, 0.14, 0.08], [1.10, 1.35, 0.75], [1.20, 1.40, 0.80], [1.20, 1.35, 0.75], 0.0],
	"pinch": [[0.42, 0.42, 0.30], [0.70, 0.85, 0.38], [0.78, 0.90, 0.42], [0.62, 0.78, 0.40], [0.52, 0.66, 0.36], 0.0],
	"bowl": [[-0.05, 0.25, 0.20], [0.20, 0.35, 0.25], [0.22, 0.38, 0.26], [0.22, 0.38, 0.26], [0.24, 0.36, 0.26], 0.25],
	"apart": [[-0.25, 0.10, 0.10], [-0.14, 0.22, 0.20], [-0.14, 0.22, 0.20], [-0.12, 0.24, 0.20], [-0.10, 0.26, 0.22], 1.0]}
const ARM := 0.62                       # as far as you can reach
const SHAPE := {"push": "flat", "press": "point", "take": "pinch", "pull": "grip", "untie": "pinch", "turn": "grip", "crank": "grip", "rail": "grip", "grip": "grip"}
var main
var _side: Array = []                   # right, left: {s, bones, mat, at, turn, bend, root}
var _torch: MeshInstance3D
var _job := ""                          # what they're at, where, how long since anybody asked
var _spot := Vector3.ZERO
var _since := 9.0
var _once := 0.0                        # a reach: how long it's to last, and how far through it is
var _gone := 0.0
var _busy := 0.0                        # 0..1, how much they're at it
var _fright := 0.0
var _up := 0.0                          # 0..1: walking brings them into sight
var _wet := 0.0
var _t := 0.0
var _step := 0.0
var _place = null
var _lit: Image                         # how light the air is over the floor (tools/bake/airlight.py)
var _of := {}
var _now := 1.0


func _ready() -> void:
	if not ResourceLoader.exists("res://places/m_hands.png"): return
	for s in [1.0, -1.0]: _side.append(_hand(s))
	if ResourceLoader.exists("res://places/m_night.png"):
		_torch = MeshInstance3D.new(); _torch.mesh = Real.shelf_mesh("night", "torch"); _torch.material_override = Kit.mat("hand", {"coat": Kit.pic("m_night"), "relief": Kit.pic("m_night_relief"), "soft": 0.0}); _plain(_torch); add_child(_torch); _torch.visible = false
	visible = false


func _plain(n: GeometryInstance3D) -> void: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3.ONE * -2, Vector3.ONE * 4); n.layers = 1 << 17          # (the water's second eye doesn't see them)


# ---------------------------------------------------------------- made

func _hand(s: float) -> Dictionary:
	var q: Array = Real.shelf("hands")["hand"]; var flip := Vector3(s, 1, 1); var p: PackedVector3Array = q[0].duplicate(); var m: PackedVector3Array = q[1].duplicate(); var f: PackedInt32Array = q[3][0].duplicate(); var bones := PackedInt32Array(); var heavy := PackedFloat32Array(); bones.resize(p.size() * 4); heavy.resize(p.size() * 4)
	for i in p.size():
		var w := _weigh(p[i]); for k in 4: bones[i * 4 + k] = w[k][0]; heavy[i * 4 + k] = w[k][1]
		p[i] *= flip; m[i] *= flip
	if s < 0.0: for i in range(0, f.size(), 3): var k := f[i + 1]; f[i + 1] = f[i + 2]; f[i + 2] = k
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = m; a[Mesh.ARRAY_TEX_UV] = q[2]; a[Mesh.ARRAY_INDEX] = f; a[Mesh.ARRAY_BONES] = bones; a[Mesh.ARRAY_WEIGHTS] = heavy; var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var b := Skeleton3D.new(); b.add_bone("hand"); b.add_bone("arm"); b.set_bone_parent(1, 0)
	for j in 5: for k in 3: var i := b.get_bone_count(); b.add_bone("f%d_%d" % [j, k]); b.set_bone_parent(i, 0 if k == 0 else i - 1); b.set_bone_rest(i, Transform3D(Basis.IDENTITY, (FINGERS[j][k] - (FINGERS[j][k - 1] if k > 0 else Vector3.ZERO)) * flip))
	b.reset_bone_poses(); add_child(b); var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.skin = b.create_skin_from_rest_transforms(); mi.material_override = Kit.mat("hand", {"coat": Kit.pic("m_hands"), "relief": Kit.pic("m_hands_relief")}); _plain(mi); b.add_child(mi); mi.skeleton = NodePath("..")
	return {"s": s, "bones": b, "mat": mi.material_override, "at": Vector3(0.24 * s, -0.6, -0.2), "turn": Quaternion.IDENTITY, "bend": SHAPES.easy.duplicate(true)}


## Which bones a point of it goes with, and how much.
func _weigh(p: Vector3) -> Array:
	var arm := smoothstep(-0.012, 0.040, p.z); var out := [[0, 1.0 - arm], [1, arm], [0, 0.0], [0, 0.0]]
	if p.z > -0.012: return out
	var best := -1; var least := 1e9
	for j in 5:
		var d := 1e9; for k in 3: d = minf(d, Geometry3D.get_closest_point_to_segment(p, FINGERS[j][k], FINGERS[j][k + 1]).distance_to(p) - FINGERS[j][4][k])
		if d < least: least = d; best = j
	var f: Array = FINGERS[best]; var r: Array = f[4]; var go := []
	for k in 3: var d: Vector3 = (f[k + 1] - f[maxi(k - 1, 0)]).normalized(); var far: float = r[k] * (0.85 if k > 0 else 1.15); go.append(smoothstep(-far, far, (p - f[k]).dot(d)))
	go[0] *= smoothstep(r[0] * 0.9, r[0] * 0.15, least) if best > 0 else smoothstep(r[0] * 1.0, 0.0, least) * 0.9          # (the palm isn't a finger)
	go[1] *= go[0]; go[2] *= go[1]; out[0][1] = (1.0 - go[0]) * (1.0 - arm); var i := 2 + best * 3; var w := [go[0] - go[1], go[1] - go[2], go[2]]
	if arm <= 0.0: out = [[0, 1.0 - go[0]], [i, w[0]], [i + 1, w[1]], [i + 2, w[2]]]
	return out


# ---------------------------------------------------------------- asked

## Once: out to `at`, and back. push, press, take, pull.
func reach(what: String, at: Vector3, secs := 0.95) -> void: _job = what; _spot = at; _once = secs; _gone = 0.0; _since = 0.0
## Every frame for as long as it takes. untie, turn, crank, rail.
func work(what: String, at: Vector3) -> void: _job = what; _spot = at; _once = 0.0; _since = 0.0
## Every frame for as long as you've something in your right hand: letter (between finger and thumb), string (in your fist), boat, bulb (on your palm).
func bear(what: String) -> void: _what = what; _bore = 0.0
var _what := ""
var _bore := 9.0
var _full := 0.0
## Something's there.
func startle(how := 1.0) -> void: _fright = maxf(_fright, how)


# ---------------------------------------------------------------- moved

func _process(delta: float) -> void:
	if _side.is_empty() or main == null or main.place == null: return
	var w: Walker = main.walker; var dt := minf(delta, 0.05); visible = main.mode == "play" and not main.busy; if not visible: _busy = 0.0; return
	_t += dt; _since += delta; _gone += delta; _bore += delta; _full = move_toward(_full, 1.0 if _bore < 0.15 else 0.0, dt * 3.5); if _place != main.place: _somewhere()
	var at_it := (_once > 0.0 and _gone < _once) or (_once == 0.0 and _since < 0.15); _busy = move_toward(_busy, 1.0 if at_it else 0.0, dt * 4.5); _fright = move_toward(_fright, 0.0, dt * 0.45); _wet = 1.0 if w.in_water else move_toward(_wet, 0.0, dt * 0.08)
	var go := Vector2(w.velocity.x, w.velocity.z).length(); var on := go > 0.3 and w.seat == null and not w.held; _up = move_toward(_up, 1.0 if on else 0.0, dt * (1.6 if on else 0.5)); _step = w._bob; var torch: bool = main.place.lamp > 0.0 and w.seat == null
	for i in 2: _one(_side[i], i == 0 and torch, dt, w)
	if _torch: _torch.visible = torch and _side[0].bones.visible; if torch: _light_up()
	_shade()


func _one(h: Dictionary, lamp: bool, dt: float, w: Walker) -> void:
	var s: float = h.s; var beat := sin(_step * PI) * s; var breath := sin(_t * 1.5) * 0.004; var at: Vector3; var turn: Vector3; var shape := "easy"; var run: float = w.running
	# walking, a little of them; running, all of them
	at = Vector3(0.235, -0.335 + breath, -0.30).lerp(Vector3(0.205, -0.245, -0.31), run) + Vector3(0, -0.13 * (1.0 - _up), 0.05 * (1.0 - _up)); at += Vector3(-0.012 * beat, 0.016 * beat, -0.055 * beat).lerp(Vector3(-0.035 * beat, 0.075 * beat, -0.085 * beat), run) * _up
	turn = Vector3(0.10, 0.20, -1.05).lerp(Vector3(0.55 + 0.30 * beat, 0.42, -1.20), run); shape = "fist" if run > 0.45 else "easy"
	if not w.is_on_floor() and not w.in_water and w.seat == null: at += Vector3(0.03, 0.09, 0.0); turn.x += 0.15
	if w.in_water:                         # out, round, and back together
		var c := fposmod(_t * (0.55 if Vector2(w.velocity.x, w.velocity.z).length() > 0.25 else 0.28), 1.0); var out := smoothstep(0.0, 0.35, c) * (1.0 - smoothstep(0.72, 1.0, c)); var wide := smoothstep(0.35, 0.72, c) * (1.0 - smoothstep(0.80, 1.0, c)); var much := 1.0 if Vector2(w.velocity.x, w.velocity.z).length() > 0.25 else 0.45
		at = Vector3(0.085 + 0.20 * wide * much, -0.235 - 0.05 * wide, -0.26 - 0.17 * out * much); turn = Vector3(-0.05 + 0.1 * out, 0.35 - 0.75 * wide, -0.15 - 0.65 * wide); shape = "flat"
	if lamp:
		at = Vector3(0.205, -0.215 + breath, -0.335) + Vector3(-0.006 * beat, 0.007 * absf(beat), -0.008 * beat).lerp(Vector3(-0.02 * beat, 0.035 * beat, -0.02 * beat), run) * _up; shape = "hold"
	var q := _held_way() if lamp else Quaternion.from_euler(Vector3(turn.x, turn.y * s, turn.z * s))
	if not lamp: at.x *= s
	if _full > 0.0 and s > 0.0 and not lamp:
		var k := smoothstep(0.0, 1.0, _full); var up := not _what in ["letter", "string"]; at = at.lerp(Vector3(0.150, -0.232 + breath, -0.345) if up else Vector3(0.205, -0.232 + breath, -0.315), k); var t3 := Vector3(0.10, 0.30, -2.85) if up else Vector3(0.45, 0.35, -0.75); q = q.slerp(Quaternion.from_euler(t3), k); if k > 0.3: shape = "bowl" if up else ("fist" if _what == "string" else "pinch")
	# at work
	var eye: Transform3D = get_parent().global_transform
	if _busy > 0.0 and not (lamp and _job != "crank" and _job != "turn"):
		var both := _job in ["untie", "turn", "rail"]; var k := smoothstep(0.0, 1.0, _busy)
		if both or s > 0.0 or (main.place.lamp > 0.0 and s < 0.0):
			var to := eye.affine_inverse() * _spot; var off := Vector3.ZERO; var wt := Vector3(0.35, 0.10 * s, -0.55 * s); var tip := 0.150          # (the tips of the fingers go there, not the wrist)
			match _job:
				"untie": var a := _t * 5.2 + (0.0 if s > 0.0 else 2.4); off = Vector3(s * (0.046 + 0.022 * maxf(sin(a), 0.0)), 0.010 * cos(a), 0.012 * sin(a * 0.5) + 0.004); wt = Vector3(0.30 + 0.12 * sin(a), 0.52 * s, (-0.62 - 0.22 * cos(a)) * s); tip = 0.128
				"turn": var a := sin(_t * 1.9) * 0.55; off = Vector3(cos(a) * 0.15 * s, sin(a) * 0.15 * s, 0.02); wt = Vector3(0.35, 0.05 * s, (-1.25) * s + a); tip = 0.100
				"crank": var a := _t * 4.2; off = Vector3(0.0, sin(a) * 0.085, cos(a) * 0.085); wt = Vector3(0.15, 0.15 * s, -0.25 * s); tip = 0.095
				"rail": off = Vector3(0.14 * s, 0, 0); wt = Vector3(0.55, 0.0, 0.0); tip = 0.090
				"press": wt = Vector3(0.10, 0.12 * s, -0.25 * s); tip = 0.172
				"push": wt = Vector3(1.05, 0.10 * s, -0.10 * s); tip = 0.100; off = Vector3(0, -0.03, 0)
				"pull": wt = Vector3(0.20, 0.15 * s, -1.10 * s); tip = 0.100
			var there := Quaternion.from_euler(wt); var wrist := to + off - there * Vector3(0, 0, -tip) - there * Vector3(0, -0.02, 0); var far := wrist.length(); if far > ARM: wrist *= ARM / far
			if wrist.z > -0.10: wrist.z = -0.10
			if _once > 0.0:                # out, a push or a pull, and home
				var f := clampf(_gone / _once, 0.0, 1.0); k = smoothstep(0.0, 0.38, f) * (1.0 - smoothstep(0.60, 1.0, f)); wrist += Vector3(0, 0, 0.05 * sin(smoothstep(0.38, 0.75, f) * PI) * (-0.5 if _job in ["push", "press"] else 1.0))
			at = at.lerp(wrist, k); q = q.slerp(there, k); if k > 0.3: shape = SHAPE.get(_job, "easy")
	if _fright > 0.0 and not lamp:
		var k := smoothstep(0.0, 0.35, _fright); var shake := Vector3(sin(_t * 41.0 + s), sin(_t * 37.0), sin(_t * 33.0 + s * 2.0)) * 0.004 * _fright; at = at.lerp(Vector3(0.155 * s, -0.115, -0.34) + shake, k); q = q.slerp(Quaternion.from_euler(Vector3(1.15, 0.25 * s, 0.10 * s)), k); if k > 0.4: shape = "apart"
	var ease_ := 1.0 - exp(-dt * (16.0 if _busy > 0.5 or run > 0.4 or _fright > 0.3 else 10.0)); h.at = (h.at as Vector3).lerp(at, ease_); h.turn = (h.turn as Quaternion).slerp(q.normalized(), ease_).normalized()
	var b: Skeleton3D = h.bones; b.transform = Transform3D(Basis(h.turn), h.at); b.visible = h.at.y > -0.43 or h.at.z < -0.36
	if not b.visible: return
	# the arm, to an elbow that's out of sight
	var elbow := b.transform.affine_inverse() * (Vector3(0.27 * s, -0.56, -0.06) if not lamp else Vector3(0.30, -0.52, -0.16)); elbow = elbow.normalized(); var z := Vector3.BACK; var bent := Quaternion(z, elbow) if z.dot(elbow) > -0.98 else Quaternion.IDENTITY; b.set_bone_pose_rotation(1, bent)
	var want: Array = SHAPES[shape]; var slow := 1.0 - exp(-dt * 11.0); var flip := Vector3(s, 1, 1)
	for j in 5:
		var f: Array = FINGERS[j]; var back: Vector3 = f[5].normalized()
		for k in 3:
			var more := 0.0
			if _job == "untie" and _busy > 0.5: more = 0.16 * sin(_t * 5.2 + (0.0 if s > 0.0 else 2.4) + j * 0.5) * (1.0 if j < 3 else 0.4)
			else: more = 0.025 * sin(_t * 0.9 + j * 1.3 + s)          # (they're never quite still)
			h.bend[j][k] = lerpf(h.bend[j][k], want[j][k], slow); var d: Vector3 = (f[k + 1] - f[k]).normalized(); var axis := back.cross(d).normalized(); var r := Basis(axis, h.bend[j][k] + more)
			if k == 0 and j > 0: r = Basis(back, [0.0, 0.10, 0.02, -0.06, -0.15][j] * h.bend[5]) * r
			if s < 0.0: r = Basis(Vector3(r.x.x, -r.x.y, -r.x.z), Vector3(-r.y.x, r.y.y, r.y.z), Vector3(-r.z.x, r.z.y, r.z.z))
			b.set_bone_pose_rotation(2 + j * 3 + k, r.get_rotation_quaternion())
	h.bend[5] = lerpf(h.bend[5], want[5], slow)


# ---------------------------------------------------------------- the torch, and the light

const ALONG := Vector3(0.84, 0.10, -0.54)          # which way it lies in a fist: out past the little finger
## How the hand's turned, so that what's in it points where your lamp does.
func _held_way() -> Quaternion:
	var eye: Basis = get_parent().global_basis; var f: Vector3 = (eye.inverse() * main.place._aim).normalized(); f = (f + Vector3(-0.045, 0.055, 0)).normalized(); var a := ALONG.normalized(); var y := (Vector3.UP - a * a.y).normalized(); var from := Basis(a, y, a.cross(y))
	var up := Vector3(0.93, 0.36, 0.0); up = (up - f * up.dot(f)).normalized(); return (Basis(f, up, f.cross(up)) * from.inverse()).get_rotation_quaternion()


func _light_up() -> void:
	var b: Skeleton3D = _side[0].bones; var a := ALONG.normalized(); var x := Vector3.UP.cross(a).normalized(); _torch.transform = b.transform * Transform3D(Basis(x, a.cross(x), a), Vector3(0.001, -0.0335, -0.080) + a * 0.030)
	var glass := _torch.global_transform * Vector3(0, 0, 0.100); var v := Vector4(glass.x, glass.y, glass.z, main.place.lamp); _torch.material_override.set_shader_parameter("lens_at", v); for h in _side: h.mat.set_shader_parameter("lens_at", v)


func _somewhere() -> void:
	_place = main.place; _lit = null; var n: String = _place.made_as() if _place.has_method("made_as") else _place.id; for h in _side: h.mat.set_shader_parameter("lens_at", Vector4.ZERO)
	if ResourceLoader.exists("res://places/%s_air.png" % n): _lit = Kit.pic(n + "_air").get_image(); _of = JSON.parse_string(FileAccess.get_file_as_string("res://places/floors.bin"))[n]; if _lit.is_compressed(): _lit.decompress()
	_now = _how_light()


## How light it is where you are, compared with the middle of the place.
func _how_light() -> float:
	if _lit == null: return 1.0
	var p: Vector3 = main.walker.position; var n: int = _of.storeys.size(); var at := 0; for i in n: if absf(_of.storeys[i] - p.y) < absf(_of.storeys[at] - p.y): at = i
	var one: float = _of.at[2] * 8.0; var high := _lit.get_height() / n; var x := clampi(int((p.x - _of.at[0]) / one), 0, _lit.get_width() - 1); var y := clampi(int((p.z - _of.at[1]) / one), 0, high - 1); return clampf(_lit.get_pixel(x, y + at * high).r * 4.0, 0.25, 1.8)


func _shade() -> void:
	_now = lerpf(_now, _how_light(), 0.06); var p = main.place; var v := {"above": Vector3(0.66, 0.68, 0.72), "below": Vector3(0.44, 0.42, 0.40), "key": Vector3(0.22, 0.21, 0.18), "to_key": Vector3(0.45, 0.80, 0.40)}
	if "look" in p and p.look != null: for k in v: var q = p.look.get_shader_parameter(k); if q != null: v[k] = q
	for k in p.hands_light: v[k] = p.hands_light[k]
	var late: float = smoothstep(0.0, 1.0, p.dusk); var tone := Vector3.ONE.lerp(Vector3(0.86, 0.68, 0.64), late) * pow(_now, 0.45); var under := Vector3(0.62, 0.86, 0.92) if main.walker.in_water and main.walker.cam.global_position.y < main.walker.surface else Vector3.ONE
	for m in _side.map(func(h): return h.mat) + ([_torch.material_override] if _torch else []):
		for k in ["above", "below", "key"]: m.set_shader_parameter(k, v[k] * tone * under)
		m.set_shader_parameter("to_key", v.to_key); m.set_shader_parameter("wet", _wet)
