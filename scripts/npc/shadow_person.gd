class_name ShadowPerson
extends Node3D
## BLACKOUT's shadow people (models/creatures/shadow.glb, tools/creatures/player.py build_shadow): matte black, as
## if cut out of the dark, too tall, broken - one arm dragging past its ankle, the other a short withered thing bent
## the wrong way at the elbow, a knee bent backwards - and two red points of eyes.
##
## It doesn't walk while you watch. You look away; you look back; it's nearer, and standing differently: hunched
## with its long arm on the ground, or its head lying on its shoulder and both hands out to you, or low on all fours,
## or up tall with its arms spread, or with its head turned upside down. Watched, it only breathes, and twitches.
## Same rig as the stalker (skeleton-space rotations, see Stalker).

const ARM_REST := 49.0
## The poses: [hip drop, {bone: [[axis, degrees], ...]}]. Axes: X pitch, Z roll, Y yaw (skeleton space).
## Signs as the stalker's: thigh +X forward, shin -X bends the knee (so +X bends it backwards), upperarm Z hangs
## the arm (sg * ARM_REST), +X swings it forward, forearm +X bends the elbow (-X: the wrong way), spine -X stoops.
const HUNCH := 0
const REACH := 1
const LOW := 2
const TALL := 3
const UPSIDE := 4
const POSES := [
	[-0.16, {"hips": [["x", -12]], "spine": [["x", -24]], "chest": [["x", -20], ["z", 6]], "neck": [["x", 28]], "head": [["z", 40], ["x", 8]],
		"upperarm.L": [["z", 49], ["x", 24]], "forearm.L": [["x", 8]], "hand.L": [["x", 45]],
		"upperarm.R": [["z", -20], ["x", 70]], "forearm.R": [["x", -38]], "hand.R": [["x", 75]],
		"thigh.L": [["x", 16]], "shin.L": [["x", -32]], "thigh.R": [["x", -6]], "shin.R": [["x", 26]], "foot.R": [["x", -18]]}],
	[0.0, {"spine": [["x", -10]], "chest": [["x", -6]], "neck": [["x", 8], ["z", 30]], "head": [["z", 44], ["y", 12]],
		"upperarm.L": [["z", 38], ["x", 88]], "forearm.L": [["x", 12]], "hand.L": [["x", -25]],
		"upperarm.R": [["z", -36], ["x", 96]], "forearm.R": [["x", -22]], "hand.R": [["x", -30]],
		"thigh.L": [["x", 6]], "shin.L": [["x", -10]], "thigh.R": [["x", -4]], "shin.R": [["x", 16]]}],
	[-0.72, {"hips": [["x", -58]], "spine": [["x", -30]], "chest": [["x", -18]], "neck": [["x", 72]], "head": [["x", 26], ["z", 22]],
		"upperarm.L": [["z", 46], ["x", 78]], "forearm.L": [["x", 18]], "hand.L": [["x", 30]],
		"upperarm.R": [["z", -44], ["x", 86]], "forearm.R": [["x", 30]], "hand.R": [["x", 40]],
		"thigh.L": [["x", 72], ["z", -12]], "shin.L": [["x", -104]], "foot.L": [["x", 30]],
		"thigh.R": [["x", 66], ["z", 12]], "shin.R": [["x", -96]], "foot.R": [["x", 30]]}],
	[0.02, {"spine": [["x", 6]], "chest": [["x", 10]], "neck": [["x", -12]], "head": [["x", -30], ["z", 16]],
		"upperarm.L": [["z", -22], ["x", 16]], "forearm.L": [["x", -20]], "hand.L": [["x", 50]],
		"upperarm.R": [["z", 26], ["x", 22]], "forearm.R": [["x", -30]], "hand.R": [["x", 60]],
		"thigh.R": [["x", -3]], "shin.R": [["x", 12]]}],
	[-0.1, {"spine": [["x", -14]], "chest": [["x", -10]], "neck": [["z", 62], ["x", 10]], "head": [["z", 92], ["y", -10]],
		"upperarm.L": [["z", 49], ["x", 10]], "forearm.L": [["x", 6]], "hand.L": [["x", 20]],
		"upperarm.R": [["z", -40], ["x", 30]], "forearm.R": [["x", -45]], "hand.R": [["x", 80]],
		"thigh.L": [["x", 10]], "shin.L": [["x", -18]], "thigh.R": [["x", -8]], "shin.R": [["x", 30]], "foot.R": [["x", -22]]}],
]

var pose := HUNCH
var watched := false             # (set by the zone each moment: while watched, it doesn't move)
var _model: Node3D
var _sk: Skeleton3D
var _ids := {}
var _B := {}
var _L := {}
var _R := {}
var _hip_rest := Vector3.ZERO
var _t := 0.0
var _jerk := 0.0
var _jerk_t := 2.0
var _jerk_v := Vector3.ZERO
var _fallback: MeshInstance3D


func _ready() -> void:
	_t = randf() * 10.0
	_model = Models.instance(["creatures/shadow"])
	if _model == null:
		_fallback = MeshInstance3D.new()
		_fallback.mesh = Shapes.mesh("capsule")
		_fallback.scale = Vector3(0.35, 1.15, 0.25)
		_fallback.position.y = 1.15
		_fallback.material_override = Shapes.material(Color(0.01, 0.01, 0.012), 0.95)
		add_child(_fallback)
		return
	add_child(_model)
	var eyes := PackedVector3Array()
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # (it is one)
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat and "eye" in mat.resource_name.to_lower():
				m.set_surface_override_material(i, _eye_mat())
				eyes.append_array(m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
			else:
				m.set_surface_override_material(i, _body_mat())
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
	_eye_glows(eyes)


## Black as a hole, with a faint red-black edge where it turns away from you: in the pitch dark you see the outline
## of it - the shape that's wrong - and nothing else.
static var _body: ShaderMaterial
static var _eye: StandardMaterial3D
static var _glow: StandardMaterial3D


static func _body_mat() -> ShaderMaterial:
	if _body == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, cull_back;
uniform vec4 edge : source_color = vec4(0.36, 0.02, 0.05, 1.0);
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = vec3(0.004, 0.003, 0.005) + edge.rgb * f;
}
"""
		_body = ShaderMaterial.new()
		_body.shader = sh
	return _body


static func _eye_mat() -> StandardMaterial3D:
	if _eye == null:
		_eye = StandardMaterial3D.new()
		_eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_eye.albedo_color = Color(1.0, 0.16, 0.08)
	return _eye


## A soft red halo round each eye, facing you, so the eyes carry in the dark (even without the glow effect).
func _eye_glows(verts: PackedVector3Array) -> void:
	if verts.is_empty() or not _ids.has("head"):
		return
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 1, 1, 0.55))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_glow.albedo_texture = gt
		_glow.albedo_color = Color(0.85, 0.07, 0.04)
		_glow.no_depth_test = false
	# the two eyes: the eye surface's vertices, split left and right
	var mid := Vector3.ZERO
	for v in verts:
		mid += v
	mid /= verts.size()
	var head_rest := _sk.get_bone_global_rest(_ids["head"])
	var att := BoneAttachment3D.new()
	att.bone_name = "head"
	_sk.add_child(att)
	for side in [-1.0, 1.0]:
		var c := Vector3.ZERO
		var n := 0
		for v in verts:
			if signf(v.x - mid.x) == side:
				c += v
				n += 1
		if n == 0:
			continue
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.17, 0.17)
		q.mesh = qm
		q.material_override = _glow
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = head_rest.affine_inverse() * (c / n)
		att.add_child(q)


func face(point: Vector3) -> void:
	var to := point - global_position
	rotation.y = atan2(to.x, to.z) + PI          # the model faces -Z


func _rot(bone: String, axis: Vector3, deg: float) -> void:
	if _ids.has(bone):
		_R[bone] = Quaternion(axis, deg_to_rad(deg)) * _R.get(bone, Quaternion.IDENTITY)


func _process(delta: float) -> void:
	_t += delta
	if _sk == null or not visible:
		return
	_R.clear()
	var spec: Array = POSES[clampi(pose, 0, POSES.size() - 1)]
	var axes := {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}
	var bones: Dictionary = spec[1]
	for bone in bones:
		for r in bones[bone]:
			_rot(bone, axes[r[0]], float(r[1]))      # (arm rolls are written per side in the table)
	# the living part: a slow heave of breath, fingers working, the head creeping over; and now and then a jerk
	var br := sin(_t * 0.9)
	_rot("chest", Vector3.RIGHT, br * 3.0)
	_rot("spine", Vector3.RIGHT, br * 1.5)
	_rot("head", Vector3.BACK, sin(_t * 0.31) * 8.0)
	for side in ["L", "R"]:
		_rot("hand." + side, Vector3.RIGHT, sin(_t * (6.0 if side == "L" else 7.3)) * 14.0)
	_jerk_t -= delta
	if _jerk_t <= 0.0:
		_jerk_t = randf_range(1.2, 4.0) if watched else randf_range(0.4, 1.5)
		_jerk = randf_range(0.06, 0.16)
		_jerk_v = Vector3(randf_range(-25, 25), randf_range(-20, 20), randf_range(-35, 35))
	if _jerk > 0.0:
		_jerk -= delta
		_rot("head", Vector3.BACK, _jerk_v.z)
		_rot("neck", Vector3.UP, _jerk_v.y)
		_rot("chest", Vector3.RIGHT, _jerk_v.x * 0.3)
	for bone in _ids:
		var q: Quaternion = _R.get(bone, Quaternion.IDENTITY)
		var b: Quaternion = _B[bone]
		_sk.set_bone_pose_rotation(_ids[bone], _L[bone] * (b.inverse() * q * b))
	_sk.set_bone_pose_position(_ids["hips"], _hip_rest + Vector3(0, float(spec[0]) + br * 0.01, 0))


## Where its eyes are (for whether you're looking at it).
func head_position() -> Vector3:
	if _sk and _ids.has("head"):
		return _sk.global_transform * _sk.get_bone_global_pose(_ids["head"]).origin + Vector3(0, 0.1, 0)
	return global_position + Vector3(0, 2.1, 0)
