class_name Mannequin
extends Node3D
## A shop mannequin: jointed plastic, a smooth egg for a head. It never moves while you can see it.
## Its zone decides when it hunts (see StillLifeZone); this is the body and its poses.
## Origin at the feet, facing +Z.

const POSES := {
	"stand": {"sh": [8, 8], "el": [10, 10], "hip": [0, 0], "kn": [0, 0], "neck": 0, "spread": [10, 10]},
	"hip": {"sh": [-10, 8], "el": [95, 10], "hip": [4, -6], "kn": [8, 0], "neck": 10, "spread": [35, 10]},
	"wave": {"sh": [8, 150], "el": [10, 40], "hip": [0, 0], "kn": [0, 0], "neck": -8, "spread": [10, 20]},
	"point": {"sh": [8, 85], "el": [10, 5], "hip": [6, -4], "kn": [0, 10], "neck": 15, "spread": [10, 5]},
	"reach": {"sh": [80, 85], "el": [15, 10], "hip": [-8, 18], "kn": [15, 4], "neck": 20, "spread": [8, 8]},
	"lunge": {"sh": [100, 60], "el": [30, 50], "hip": [-30, 35], "kn": [50, 10], "neck": 25, "spread": [15, 20]},
	"sit": {"sh": [30, 30], "el": [60, 60], "hip": [88, 88], "kn": [-88, -88], "neck": 0, "spread": [8, 8]},
	"crouch": {"sh": [60, 50], "el": [80, 70], "hip": [100, 95], "kn": [-130, -125], "neck": 30, "spread": [15, 15]},
	# the chase, in stop-motion: two strides, pitched forward, arms out for you
	"run_a": {"sh": [-35, 95], "el": [60, 20], "hip": [50, -25], "kn": [-25, -95], "neck": -20, "spread": [12, 12], "lean": 24, "yaw": 0, "roll": 6},
	"run_b": {"sh": [95, -35], "el": [20, 60], "hip": [-25, 50], "kn": [-95, -25], "neck": -20, "spread": [12, 12], "lean": 24, "yaw": 0, "roll": -6},
	"crawl": {"sh": [20, 35], "el": [10, 25], "hip": [85, 70], "kn": [-110, -95], "neck": -60, "spread": [22, 22], "lean": 72, "drop": 0.55, "yaw": 0, "roll": 12},
	# found like this when the lights come back
	"twist": {"sh": [8, 8], "el": [10, 10], "hip": [0, 0], "kn": [0, 0], "neck": 6, "spread": [10, 10], "yaw": 172, "roll": 18},
	"broken": {"sh": [8, -70], "el": [10, -75], "hip": [0, -6], "kn": [0, 38], "neck": 38, "spread": [10, 25], "yaw": -20, "roll": 40},
}

var pose := "stand"
var home := Vector3.ZERO
var hunting := false
var level_y := 0.0
var unseen_t := 0.0
var step_t := 0.0

var _plastic: Material
var _sh: Array[Node3D] = []
var _el: Array[Node3D] = []
var _hip: Array[Node3D] = []
var _kn: Array[Node3D] = []
var _neck: Node3D
var _pelvis: Node3D
var _chest: Node3D
var face: Node3D          # painted features, a wig... (the realistic ones)
## The parts are drawn as one mesh per material, rebuilt each time the pose changes (which is never while you
## watch): fifty-odd separate draws a figure was the heaviest thing in STILL LIFE.
## A figure from the sculpted model keeps its head as it is (it has its own detail levels, and it turns), and
## its body is one mesh per pose, shared by every figure, with detail levels made for it once.
var _parts: Array[MeshInstance3D] = []
var _baked: MeshInstance3D
var _modelled := false
static var _body_cache := {}     # pose -> [ArrayMesh (with detail levels), index of the plastic surface]


## realism 0: blank plastic. 1: painted eyes and mouth. 2: and a wig and lips.
func build(col := Color(0.9, 0.86, 0.8), realism := 0, h := 1.0) -> void:
	_plastic = Shapes.material(col, 0.28)
	if _build_model(col, realism, h):
		return
	_build_shapes(col, realism, h)


static var _model: PackedScene
static var _model_checked := false


## The sculpted mannequin (tools/creatures/mannequin.py): its parts hung on the same pivots the poses turn.
func _build_model(col: Color, realism: int, h: float) -> bool:
	if not _model_checked:
		_model_checked = true
		var path := Models.find("creatures/mannequin")
		_model = load(path) as PackedScene if path != "" else null
	if _model == null:
		return false
	var src := _model.instantiate()
	var parts := {}
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		parts[String(mi.name)] = (mi as MeshInstance3D).mesh
	src.free()
	if not parts.has("Torso"):
		return false
	var gloss := StandardMaterial3D.new()     # glossy fibreglass, tinted per figure
	gloss.resource_name = "mannequin"
	gloss.albedo_color = col
	gloss.roughness = 0.2
	gloss.metallic_specular = 0.7
	gloss.clearcoat_enabled = Settings.quality >= 1
	gloss.clearcoat = 0.6
	_plastic = gloss
	var hang := func(parent: Node3D, part: String, own_material := false) -> void:
		if not parts.has(part):
			return
		var m := MeshInstance3D.new()
		m.mesh = parts[part]
		if not own_material:
			for i in m.mesh.get_surface_count():
				var nm := String(m.mesh.surface_get_material(i).resource_name) if m.mesh.surface_get_material(i) else ""
				if not nm.contains("seam"):
					m.set_surface_override_material(i, gloss)
		parent.add_child(m)
	scale = Vector3.ONE * h
	_modelled = true
	_pelvis = _pivot(self, Vector3(0, 0.95, 0))
	var chest := _pivot(_pelvis, Vector3(0, 0.05, 0))
	_chest = chest
	hang.call(chest, "Torso")
	_neck = _pivot(chest, Vector3(0, 0.56, 0))
	hang.call(_neck, "Head")
	face = Node3D.new()
	_neck.add_child(face)
	if realism >= 1:
		hang.call(face, "Eyes", true)
	if realism >= 2:
		hang.call(face, "Lips", true)
		hang.call(face, "Hair", true)
	for side in [-1.0, 1.0]:
		var sh := _pivot(chest, Vector3(0.2 * side, 0.44, 0))
		hang.call(sh, "UpperArm")
		var el := _pivot(sh, Vector3(0, -0.3, 0))
		hang.call(el, "Forearm_L" if side > 0 else "Forearm_R")
		_sh.append(sh)
		_el.append(el)
		var hip := _pivot(_pelvis, Vector3(0.1 * side, -0.05, 0))
		hang.call(hip, "Thigh")
		var kn := _pivot(hip, Vector3(0, -0.45, 0))
		hang.call(kn, "Shin")
		_hip.append(hip)
		_kn.append(kn)
	set_pose(pose)
	return true


func _build_shapes(col: Color, realism: int, h: float) -> void:
	var joints := Settings.quality >= 1      # LOW graphics: no separate ball joints (a third fewer parts)
	scale = Vector3.ONE * h
	_pelvis = _pivot(self, Vector3(0, 0.95, 0))
	_mesh(_pelvis, "sphere", Vector3.ZERO, Vector3(0.32, 0.2, 0.2))
	var chest := _pivot(_pelvis, Vector3(0, 0.05, 0))
	_chest = chest
	_mesh(chest, "capsule", Vector3(0, 0.27, 0), Vector3(0.3, 0.26, 0.19))
	_mesh(chest, "sphere", Vector3(0, 0.46, 0), Vector3(0.38, 0.14, 0.2))
	_neck = _pivot(chest, Vector3(0, 0.56, 0))
	_mesh(_neck, "cylinder", Vector3(0, 0.05, 0), Vector3(0.08, 0.12, 0.08))
	_mesh(_neck, "sphere", Vector3(0, 0.22, 0.01), Vector3(0.19, 0.26, 0.21))       # the egg
	face = Node3D.new()
	_neck.add_child(face)
	if realism >= 1:
		for s in [-1.0, 1.0]:
			_mesh(face, "sphere", Vector3(0.045 * s, 0.25, 0.1), Vector3(0.04, 0.022, 0.012), Shapes.material(Color(0.08, 0.06, 0.05), 0.3))
			_mesh(face, "box", Vector3(0.045 * s, 0.28, 0.1), Vector3(0.05, 0.008, 0.01), Shapes.material(Color(0.25, 0.18, 0.12)))
		_mesh(face, "box", Vector3(0, 0.155, 0.105), Vector3(0.06, 0.012, 0.01), Shapes.material(Color(0.55, 0.2, 0.2) if realism >= 2 else Color(0.3, 0.25, 0.22)))
	if realism >= 2:
		_mesh(face, "sphere", Vector3(0, 0.3, -0.02), Vector3(0.21, 0.2, 0.23), Shapes.material(Color(0.2, 0.13, 0.08), 0.7))
	for side in [-1.0, 1.0]:
		var sh := _pivot(chest, Vector3(0.2 * side, 0.44, 0))
		if joints:
			_mesh(sh, "sphere", Vector3.ZERO, Vector3.ONE * 0.08)
		_mesh(sh, "capsule", Vector3(0, -0.15, 0), Vector3(0.075, 0.15, 0.075))
		var el := _pivot(sh, Vector3(0, -0.3, 0))
		if joints:
			_mesh(el, "sphere", Vector3.ZERO, Vector3.ONE * 0.06)
		_mesh(el, "capsule", Vector3(0, -0.14, 0), Vector3(0.06, 0.14, 0.06))
		_mesh(el, "capsule", Vector3(0, -0.32, 0.01), Vector3(0.06, 0.05, 0.03))    # a hand like a paddle
		_sh.append(sh)
		_el.append(el)
		var hip := _pivot(_pelvis, Vector3(0.1 * side, -0.05, 0))
		_mesh(hip, "capsule", Vector3(0, -0.22, 0), Vector3(0.11, 0.22, 0.11))
		var kn := _pivot(hip, Vector3(0, -0.45, 0))
		if joints:
			_mesh(kn, "sphere", Vector3.ZERO, Vector3.ONE * 0.08)
		_mesh(kn, "capsule", Vector3(0, -0.21, 0), Vector3(0.08, 0.21, 0.08))
		_mesh(kn, "capsule", Vector3(0, -0.44, 0.05), Vector3(0.07, 0.05, 0.12))
		_hip.append(hip)
		_kn.append(kn)
	set_pose(pose)


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _mesh(parent: Node3D, kind: String, pos: Vector3, s: Vector3, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Shapes.mesh(kind)
	mi.position = pos
	mi.scale = s
	mi.material_override = mat if mat else _plastic
	parent.add_child(mi)
	return mi


func set_pose(name: String) -> void:
	pose = name
	var p: Dictionary = POSES.get(name, POSES.stand)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_sh[i].rotation_degrees = Vector3(-float(p.sh[i]), 0, side * float(p.spread[i]))
		_el[i].rotation_degrees = Vector3(-float(p.el[i]), 0, 0)
		_hip[i].rotation_degrees = Vector3(-float(p.hip[i]), 0, 0)
		_kn[i].rotation_degrees = Vector3(-float(p.kn[i]), 0, 0)
	_neck.rotation_degrees = Vector3(float(p.neck), float(p.get("yaw", randf_range(-25, 25))), float(p.get("roll", randf_range(-8, 8))))
	_chest.rotation_degrees = Vector3(float(p.get("lean", 0.0)), 0, 0)
	_pelvis.position.y = 0.95 if name != "crouch" else 0.5
	if name == "sit":
		_pelvis.position.y = 0.55
	if p.has("drop"):
		_pelvis.position.y = float(p.drop)
	_bake()


## Where a part sits relative to the figure (works before the figure is in the tree).
func _rel(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c: Node = n
	while c != null and c != self:
		t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


func _bake() -> void:
	if _baked == null:
		for mi in find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).mesh == null:
				continue
			if _modelled and (mi == _neck or _neck.is_ancestor_of(mi)):
				continue          # (the head stays a head)
			_parts.append(mi)
			mi.visible = false
		_baked = MeshInstance3D.new()
		_baked.name = "Baked"
		add_child(_baked)
	if _modelled:
		if not _body_cache.has(pose):
			_body_cache[pose] = _bake_shared()
		var c: Array = _body_cache[pose]
		_baked.mesh = c[0]
		if c[1] >= 0:
			_baked.set_surface_override_material(c[1], _plastic)
		return
	var tools := {}
	var mats := {}
	for mi in _parts:
		var xf := _rel(mi)
		for i in mi.mesh.get_surface_count():
			var mat := _material_of(mi, i)
			var key := mat.get_instance_id() if mat else 0
			if not tools.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[key] = st
				mats[key] = mat
			(tools[key] as SurfaceTool).append_from(mi.mesh, i, xf)
	var am := ArrayMesh.new()
	for key in tools:
		(tools[key] as SurfaceTool).commit(am)
		if mats[key]:
			am.surface_set_material(am.get_surface_count() - 1, mats[key])
	_baked.mesh = am


static func _material_of(mi: MeshInstance3D, i: int) -> Material:
	var mat: Material = mi.material_override
	if mat == null:
		mat = mi.get_surface_override_material(i)
	if mat == null:
		mat = mi.mesh.surface_get_material(i)
	return mat


## The body in this pose as one mesh, with detail levels: the plastic surface left blank for each figure's own.
func _bake_shared() -> Array:
	var tools := {}
	var mats := {}
	for mi in _parts:
		var xf := _rel(mi)
		for i in mi.mesh.get_surface_count():
			var mat := _material_of(mi, i)
			var key: Variant = "plastic" if mat == _plastic else (mat.get_instance_id() if mat else 0)
			if not tools.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[key] = st
				mats[key] = null if key is String else mat
			(tools[key] as SurfaceTool).append_from(mi.mesh, i, xf)
	var im := ImporterMesh.new()
	var plastic := -1
	for key in tools:
		if key is String:
			plastic = im.get_surface_count()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, (tools[key] as SurfaceTool).commit_to_arrays(), [], {}, mats[key])
	im.generate_lods(25.0, 60.0, [])
	return [im.get_mesh(), plastic]


func head_position() -> Vector3:
	return _neck.global_position + Vector3(0, 0.2 * scale.y, 0)


func face_toward(p: Vector3) -> void:
	var to := p - global_position
	to.y = 0.0
	if to.length() > 0.05:
		rotation.y = atan2(to.x, to.z)
