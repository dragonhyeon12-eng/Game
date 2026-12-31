class_name Dummies
extends Node3D
## The dummies in the shopping district, after closing. All of them face the same way. (shaders/dummy.gdshader)

const FAR := 5.0
var all: Array = []                     # {p, yaw, head, kind, i, far, me, how, gone, size, top}
var _sets: Array = []
var _who: Array = []
var _rng := RandomNumberGenerator.new()
var _turn := 0


func setup(many: int, look := {}) -> void:
	_rng.seed = 1616
	for m in Crowd.bodies():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = many; mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Kit.mat("dummy", {"grain": Kit.grain(), "stuff": Real.stuff("stuff"), "stuff_relief": Real.stuff("stuff_relief")}.merged(look, true)); mi.custom_aabb = AABB(Vector3(-80, -8, -80), Vector3(160, 40, 160)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); _sets.append(mm); _who.append([])


func add(p: Vector3, yaw: float, gone := 0) -> Dictionary:
	var kind := _rng.randi() % Crowd.KINDS; var q := {"p": p, "yaw": yaw, "head": 0.0, "kind": kind, "i": 0, "far": 1, "in": "", "me": _rng.randf(), "how": _rng.randf(), "gone": gone, "size": _rng.randf_range(0.96, 1.04) * (0.95 if kind in Crowd.WOMEN else 1.0), "top": Crowd.TOPS[_rng.randi() % Crowd.TOPS.size()], "lean": Basis.IDENTITY}
	_in(q, 1); all.append(q); return q


## far: 0 near by, 1 further off, 2 not drawn at all
func _in(q: Dictionary, far: int) -> void:
	q.far = far; if far == 2: return
	var n: int = q.kind + (Crowd.KINDS if far == 1 else 0); var mm: MultiMesh = _sets[n]; q.i = _who[n].size(); _who[n].append(q); mm.visible_instance_count = q.i + 1; mm.set_instance_color(q.i, q.top); show_(q)


func _out(q: Dictionary) -> void:
	if q.far == 2: return
	var n: int = q.kind + (Crowd.KINDS if q.far == 1 else 0); var last: Dictionary = _who[n].pop_back(); _sets[n].visible_instance_count = _who[n].size()
	if last.i != q.i: last.i = q.i; _who[n][q.i] = last; _sets[n].set_instance_color(last.i, last.top); show_(last)


func show_(q: Dictionary) -> void:
	if q.far == 2: return
	var mm: MultiMesh = _sets[q.kind + (Crowd.KINDS if q.far == 1 else 0)]; mm.set_instance_transform(q.i, Transform3D(q.lean * Basis(Vector3.UP, q.yaw).scaled(Vector3.ONE * q.size), q.p)); mm.set_instance_custom_data(q.i, Color(q.me, q.head, q.how, q.gone))


## Which are near enough to be drawn properly, and which can't be seen from here. seen: the parts of the place that are drawn (all of them, if it's empty).
func near(you: Vector3, seen := {}, reach := 34.0) -> void:
	_turn = (_turn + 1) % 5
	for k in range(_turn, all.size(), 5):
		var q: Dictionary = all[k]; var d: float = q.p.distance_to(you); var to := 2 if d > reach + (1.0 if q.far != 2 else 0.0) or not seen.is_empty() and not seen.has(q.in) else 1 if d > FAR + (0.4 if q.far == 0 else -0.4) else 0
		if to != q.far: _out(q); _in(q, to)


## They look at `to`: some with all of themselves, some only with the head. (A body's front is -z.)
func attend(to: Vector3, some := Callable(), whole := 0.55) -> void:
	for q in all:
		if some.is_valid() and not some.call(q): continue
		var a := atan2(q.p.x - to.x, q.p.z - to.z); var d := angle_difference(q.yaw, a); var keep: float = whole if absf(d) < 1.15 / maxf(1.0 - whole, 0.01) else 1.0
		q.yaw = wrapf(q.yaw + d * keep * (0.85 + 0.15 * q.me), -PI, PI); q.head = clampf(angle_difference(q.yaw, a), -1.25, 1.25); show_(q)
