class_name Crowd
extends Node3D
## People, for the only time there are any: waiting, walking, sitting, looking at their phones, and then getting on.

enum {STAND, PHONE, SIT, SIT_PHONE, HOLD}
const KINDS := 8
const FAR := 4.2                        # metres: further off than this they're plainer
const WOMEN := [1, 2, 5, 7]
const TOPS := [Color(0.93, 0.90, 0.85), Color(0.30, 0.36, 0.48), Color(0.80, 0.45, 0.38), Color(0.55, 0.66, 0.60), Color(0.90, 0.72, 0.42), Color(0.24, 0.24, 0.27), Color(0.70, 0.62, 0.74), Color(0.62, 0.74, 0.86), Color(0.88, 0.70, 0.70), Color(0.47, 0.42, 0.38), Color(0.75, 0.78, 0.72), Color(0.98, 0.97, 0.95)]
static var _bodies: Array = []           # each kind, close up; then each kind from further off
var all: Array = []                     # {p, yaw, to: [Vector3...], pace, phase, go, what, seed, kind, i, wait, size}
var _sets: Array = []                   # a MultiMesh for each kind of body
var _shade: MultiMesh
var _who: Array = []                    # and who's in it
var _rng := RandomNumberGenerator.new()
var _turn := 0
var posts: Array = []                   # pillars to go round: Vector2(x, z)
var steps := {}                         # stairs they come down: {x, z (the foot), top, run, many, wide}


## The eight of them, close up, then from further off. They were made beforehand (tools/bake/people.py).
static func bodies() -> Array:
	if _bodies.is_empty(): var l := Real.read("people"); for far in ["near", "far"]: for i in KINDS: _bodies.append(l[far + str(i)][0])
	return _bodies


func setup(many: int, look := {}) -> void:
	_rng.seed = 37
	for m in bodies():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = many; mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Kit.mat("person", {"grain": Kit.grain(), "stuff": Real.stuff("stuff"), "stuff_relief": Real.stuff("stuff_relief")}.merged(look, true)); mi.custom_aabb = AABB(Vector3(-60, -4, -60), Vector3(120, 12, 120)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); _sets.append(mm); _who.append([])


	# the shade under each: two sheets, one round their feet, one as long as they are for when the sun's on them
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2: for c in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: st.set_uv2(Vector2(k, 0)); st.add_vertex(Vector3(c[0] * 0.5, 0, c[1] * 0.5))
	_shade = MultiMesh.new(); _shade.transform_format = MultiMesh.TRANSFORM_3D; _shade.mesh = st.commit(); _shade.instance_count = many; _shade.visible_instance_count = 0
	var under := MultiMeshInstance3D.new(); under.multimesh = _shade; under.material_override = Kit.mat("shade"); under.material_override.render_priority = 1; under.custom_aabb = AABB(Vector3(-60, -4, -60), Vector3(120, 12, 120)); add_child(under)


func add(p: Vector3, yaw: float, what := STAND, pace := 1.15) -> Dictionary:
	var kind := _rng.randi() % KINDS
	var q := {"p": p, "yaw": yaw, "to": [], "pace": pace * _rng.randf_range(0.86, 1.16), "phase": _rng.randf(), "go": 0.0, "what": what, "seed": _rng.randf(), "kind": kind, "i": 0, "wait": 0.0, "size": _rng.randf_range(0.92, 1.03) * (0.95 if kind in WOMEN else 1.0), "face": yaw, "then": Callable(), "far": false}
	q["top"] = TOPS[_rng.randi() % TOPS.size()]; _in(q, true); all.append(q); return q


## Into the set for how far off they are, and out of the other.
func _in(q: Dictionary, far: bool) -> void:
	q.far = far; var n: int = q.kind + (KINDS if far else 0); var mm: MultiMesh = _sets[n]; q.i = _who[n].size(); _who[n].append(q); mm.visible_instance_count = q.i + 1; mm.set_instance_color(q.i, q.top); _show(q)


func _out(q: Dictionary) -> void:
	var n: int = q.kind + (KINDS if q.far else 0); var last: Dictionary = _who[n].pop_back(); _sets[n].visible_instance_count = _who[n].size()
	if last.i != q.i: last.i = q.i; _who[n][q.i] = last; _sets[n].set_instance_color(last.i, last.top); _show(last)


func _show(q: Dictionary) -> void:
	var mm: MultiMesh = _sets[q.kind + (KINDS if q.far else 0)]; mm.set_instance_transform(q.i, Transform3D(Basis(Vector3.UP, q.yaw).scaled(Vector3.ONE * q.size), q.p)); mm.set_instance_custom_data(q.i, Color(q.seed, q.phase, q.what, q.go))


## Everybody a step further. They keep out of each other's way, and out of yours.
func step(delta: float, you: Vector3) -> void:
	_turn = (_turn + 1) % 3
	for k in all.size():
		var q: Dictionary = all[k]
		if q.has("out"): continue
		var off := Vector3.ZERO; var o: Vector3 = q.p - you; o.y = 0.0; var d := o.length()
		if (k + _turn) % 3 == 0 and (d > FAR) != q.far and absf(d - FAR) > 0.4: _out(q); _in(q, d > FAR)
		if d < 0.62 and q.what < SIT: off += o / maxf(d, 0.05) * (0.62 - d) * 3.0
		if q.to.is_empty() and off == Vector3.ZERO and q.go < 0.01 and is_equal_approx(q.yaw, q.face): continue
		if q.wait > 0.0: q.wait -= delta
		elif not q.to.is_empty():
			var to: Vector3 = q.to[0] - q.p; var up := to.y; to.y = 0.0
			if to.length() < 0.16 or (q.to.size() > 1 and to.length() < 0.35):
				q.to.pop_front()
				if q.to.is_empty() and q.then.is_valid(): q.then.call(q)
			else:
				if (k + _turn) % 3 == 0 or not q.has("side"):
					var side := Vector3.ZERO; var way := to.normalized()
					for j in all.size():
						if j == k: continue
						var e: Vector3 = q.p - all[j].p; e.y = 0.0; var f := e.length_squared()
						if f < 0.50 and f > 0.0001: var l := sqrt(f); side += e / l * (0.71 - l) * (1.5 if way.dot(e) < 0.0 else 0.5)
					for c: Vector2 in posts:
						var e := Vector3(q.p.x - c.x, 0, q.p.z - c.y); var l := e.length()
						if l < 0.95 and l > 0.01 and way.dot(e) < 0.2: var past := Vector3(-e.z, 0, e.x) / l; side += e / l * (0.95 - l) * 2.4 + past * signf(past.dot(way) + 0.01) * 0.5
					q["side"] = side.limit_length(0.9)
				var v: Vector3 = (to.normalized() + q.side).limit_length(1.0) * q.pace; q.p += Vector3(v.x, 0, v.z) * delta; _feet(q, up, delta); q.face = atan2(-v.x, -v.z) if v.length() > 0.12 else q.face; q.go = move_toward(q.go, clampf(v.length() / 1.1, 0.0, 1.0), delta * 4.0); q.phase = fposmod(q.phase + v.length() * delta / (1.32 * q.size), 1.0); q["still"] = 0.0
		if q.to.is_empty(): q.go = move_toward(q.go, 0.0, delta * 4.0); q.face = q.get("rest", q.face)
		q.p += off * delta; q.yaw = lerp_angle(q.yaw, q.face, 1.0 - exp(-delta * 6.0))
		if absf(angle_difference(q.yaw, q.face)) < 0.004: q.yaw = q.face
		_show(q)
	_shade.visible_instance_count = all.size()
	for k in all.size(): _shade.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (all[k].size if not all[k].has("out") else 0.001)), all[k].p))
	if all.any(func(q): return q.has("out")): all = all.filter(func(q): return not q.has("out"))


## What's under them: on stairs, the step they're on.
func _feet(q: Dictionary, up: float, delta: float) -> void:
	if steps.is_empty() or q.p.z < steps.z - 0.05 or absf(q.p.x - steps.x) > 2.3: q.p.y = move_toward(q.p.y, q.to[0].y, delta * 1.2 * (absf(up) + 0.2)); return
	q.p.x = clampf(q.p.x, steps.x - steps.wide, steps.x + steps.wide); q.p.y = move_toward(q.p.y, tread(q.p.z), delta * 1.1)


func tread(z: float) -> float: return clampf(ceilf((z - steps.z) / steps.run * steps.many), 0.0, steps.many) * steps.top / steps.many


## They've left.
func gone(q: Dictionary) -> void: _out(q); q["out"] = true
