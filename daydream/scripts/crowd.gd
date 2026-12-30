class_name Crowd
extends Node3D
## People, for the only time there are any: waiting, walking, sitting, looking at their phones, and then getting on.

enum {STAND, PHONE, SIT, SIT_PHONE, HOLD}
const TOPS := [Color(0.93, 0.90, 0.85), Color(0.30, 0.36, 0.48), Color(0.80, 0.45, 0.38), Color(0.55, 0.66, 0.60), Color(0.90, 0.72, 0.42), Color(0.24, 0.24, 0.27), Color(0.70, 0.62, 0.74), Color(0.62, 0.74, 0.86), Color(0.88, 0.70, 0.70), Color(0.47, 0.42, 0.38), Color(0.75, 0.78, 0.72), Color(0.98, 0.97, 0.95)]
static var _bodies: Array = []           # each kind, close up; then each kind from further off
var all: Array = []                     # {p, yaw, to: [Vector3...], pace, phase, go, what, seed, kind, i, wait, size}
var _sets: Array = []                   # a MultiMesh for each kind of body
var _who: Array = []                    # and who's in it
var _rng := RandomNumberGenerator.new()
var _turn := 0


## Rings of points up a limb, joined: [y, x, z, how wide, how deep].
static var _less := false
static func _tube(st: SurfaceTool, rings: Array, sides: int, part: int, limb: int, top := true) -> void:
	if _less: sides = maxi(4, sides / 2); rings = rings.duplicate(); for i in range(rings.size() - 2, 0, -2): if rings.size() > 4: rings.remove_at(i)
	var at := func(r: Array, k: int) -> Vector3: var a := TAU * k / sides; return Vector3(r[1] + cos(a) * r[3], r[0], r[2] + sin(a) * r[4])
	var way := func(r: Array, k: int) -> Vector3: var a := TAU * k / sides; return Vector3(cos(a) / maxf(r[3], 0.01), 0, sin(a) / maxf(r[4], 0.01)).normalized()
	for i in rings.size() - 1:
		for k in sides:
			for q in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				var r: Array = rings[q[0]]; var slope: float = (rings[mini(q[0] + 1, rings.size() - 1)][3] - rings[maxi(q[0] - 1, 0)][3]) / maxf(absf(rings[mini(q[0] + 1, rings.size() - 1)][0] - rings[maxi(q[0] - 1, 0)][0]), 0.01)
				var n: Vector3 = way.call(r, q[1]); st.set_normal((n - Vector3(0, clampf(slope * signf(rings[-1][0] - rings[0][0]), -2.0, 2.0) * signf(rings[-1][0] - rings[0][0]), 0)).normalized()); st.set_uv(Vector2(part, r[5] if r.size() > 5 else 1.0)); st.set_uv2(Vector2(limb, 0)); st.add_vertex(at.call(r, q[1]))
	if top:
		for e in [0, rings.size() - 1]:
			var r: Array = rings[e]; var up := Vector3.UP * (1.0 if (e == 0) == (rings[0][0] > rings[-1][0]) else -1.0)
			for k in sides:
				for v in [Vector3(r[1], r[0], r[2]), at.call(r, k), at.call(r, k + 1)]: st.set_normal(up); st.set_uv(Vector2(part, 0.95)); st.set_uv2(Vector2(limb, 0)); st.add_vertex(v)


static func _slab(st: SurfaceTool, c: Vector3, s: Vector3, part: int, limb: int) -> void:
	var b := BoxMesh.new(); b.size = s; var a := b.get_mesh_arrays()
	for i in a[Mesh.ARRAY_INDEX]: st.set_normal(a[Mesh.ARRAY_NORMAL][i]); st.set_uv(Vector2(part, 1.0)); st.set_uv2(Vector2(limb, 0)); st.add_vertex(a[Mesh.ARRAY_VERTEX][i] + c)


## Four sorts: short hair and trousers; long hair and trousers; a skirt; a long coat. They face -z.
static func bodies() -> Array:
	if not _bodies.is_empty(): return _bodies
	for n in 8:
		var kind := n % 4; _less = n > 3
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var slim := 0.92 if kind in [1, 2] else 1.0; var w := func(x: float) -> float: return x * slim
		var hips: float = 0.80 if kind == 2 else 1.0
		_tube(st, [[0.83, 0, 0, w.call(0.176) * hips, 0.128 * hips, 0.80], [0.94, 0, 0, w.call(0.176) * hips, 0.126 * hips, 0.90], [1.06, 0, 0, w.call(0.150), 0.106, 0.94], [1.20, 0, -0.004, w.call(0.166), 0.116], [1.32, 0, -0.002, w.call(0.182), 0.114], [1.40, 0, 0.004, w.call(0.178), 0.098], [1.445, 0, 0.008, w.call(0.128), 0.078], [1.47, 0, 0.010, 0.066, 0.060]], 14, 2, 0)
		_tube(st, [[1.44, 0, 0.008, 0.054, 0.054, 0.76], [1.50, 0, 0.004, 0.049, 0.052, 0.80], [1.555, 0, -0.002, 0.050, 0.054, 0.80]], 10, 0, 0, false)
		var head := [[1.535, 0, -0.030, 0.026, 0.030, 0.90], [1.548, 0, -0.026, 0.047, 0.058, 0.93], [1.575, 0, -0.016, 0.062, 0.080, 0.98], [1.61, 0, -0.008, 0.071, 0.090], [1.65, 0, -0.004, 0.075, 0.096], [1.69, 0, 0.0, 0.073, 0.095], [1.725, 0, 0.004, 0.060, 0.080], [1.748, 0, 0.006, 0.034, 0.048], [1.756, 0, 0.006, 0.006, 0.008]]
		_tube(st, head, 12, 0, 0)
		_tube(st, [[1.603, 0, -0.100, 0.013, 0.012, 0.97], [1.612, 0, -0.107, 0.012, 0.013], [1.640, 0, -0.098, 0.007, 0.010]], 6, 0, 0)          # a nose
		for s in [-1, 1]: _tube(st, [[1.602, s * 0.074, 0.006, 0.008, 0.014, 0.90], [1.630, s * 0.078, 0.004, 0.011, 0.020, 0.95], [1.650, s * 0.076, 0.006, 0.006, 0.014, 0.95]], 6, 0, 0); _tube(st, [[1.640, s * 0.029, -0.0945, 0.0085, 0.005], [1.645, s * 0.029, -0.097, 0.011, 0.005], [1.650, s * 0.029, -0.0945, 0.0085, 0.005]], 6, 1, 0)
		_slab(st, Vector3(0, 1.578, -0.0945), Vector3(0.036, 0.005, 0.006), 1, 0)
		# hair: over the top and the back, not the face
		var cap := [[1.602, 0, 0.034, 0.074, 0.072, 0.86], [1.640, 0, 0.026, 0.083, 0.086, 0.94], [1.680, 0, 0.012, 0.084, 0.101], [1.722, 0, 0.004, 0.073, 0.094], [1.754, 0, 0.004, 0.046, 0.062], [1.768, 0, 0.004, 0.006, 0.008]]
		if kind in [1, 2]: cap = [[1.36, 0, 0.092, 0.078, 0.022, 0.72], [1.45, 0, 0.082, 0.094, 0.036, 0.80], [1.54, 0, 0.050, 0.094, 0.064, 0.88], [1.60, 0, 0.036, 0.091, 0.078, 0.92], [1.650, 0, 0.022, 0.088, 0.092, 0.97], [1.692, 0, 0.008, 0.086, 0.104], [1.730, 0, 0.004, 0.072, 0.092], [1.760, 0, 0.004, 0.044, 0.058], [1.772, 0, 0.004, 0.006, 0.008]]
		_tube(st, cap, 12, 1, 0)
		for s in [-1, 1]:
			var limb := 1 if s < 0 else 2; var bare := kind == 2
			_tube(st, [[0.94, s * 0.070, 0, 0.066, 0.076, 0.80], [0.82, s * 0.084, 0, 0.078, 0.088, 0.90], [0.62, s * 0.090, -0.004, 0.066, 0.074, 0.96], [0.50, s * 0.090, -0.006, 0.057, 0.064, 0.98], [0.40, s * 0.090, 0.004, 0.056, 0.064], [0.24, s * 0.090, 0.008, 0.045 if bare else 0.052, 0.050 if bare else 0.060], [0.085, s * 0.090, 0.008, 0.034 if bare else 0.054, 0.038 if bare else 0.064, 0.90]], 10, 0 if bare else 3, limb, false)
			_tube(st, [[0.0, s * 0.092, -0.052, 0.046, 0.128, 0.70], [0.022, s * 0.092, -0.052, 0.049, 0.132, 0.90], [0.060, s * 0.092, -0.036, 0.045, 0.112], [0.105, s * 0.091, 0.004, 0.042, 0.054]], 10, 4, limb)
			limb = 3 if s < 0 else 4; var x := 0.192 * slim
			_tube(st, [[1.432, s * (x - 0.034), 0.004, 0.030, 0.040, 0.95], [1.405, s * x, 0.004, 0.052, 0.054], [1.30, s * (x + 0.014), 0.004, 0.049, 0.052, 0.97], [1.13, s * (x + 0.026), 0.002, 0.041, 0.044, 0.95], [1.00, s * (x + 0.030), 0.0, 0.038, 0.040, 0.95], [0.885, s * (x + 0.032), -0.002, 0.034, 0.037, 0.92]], 9, 2, limb, false)
			_tube(st, [[0.90, s * (x + 0.032), -0.002, 0.024, 0.028, 0.88], [0.85, s * (x + 0.032), -0.006, 0.026, 0.038], [0.79, s * (x + 0.028), -0.010, 0.020, 0.036], [0.745, s * (x + 0.024), -0.012, 0.010, 0.022]], 8, 0, limb)
			if s > 0: _slab(st, Vector3(x + 0.028, 0.800, -0.040), Vector3(0.074, 0.150, 0.010), 6, 4); _slab(st, Vector3(x + 0.028, 0.800, -0.0335), Vector3(0.062, 0.134, 0.004), 8, 4)          # (the screen faces them)
		if kind == 2: _tube(st, [[1.055, 0, 0, 0.146, 0.114, 0.92], [0.95, 0, 0, 0.174, 0.132, 0.94], [0.75, 0, -0.004, 0.200, 0.165, 0.96], [0.56, 0, -0.006, 0.222, 0.196]], 16, 3, 5, false)
		if kind == 3: _tube(st, [[1.38, 0, 0.004, 0.190, 0.116, 0.96], [1.20, 0, 0, 0.184, 0.134], [1.04, 0, 0, 0.176, 0.134, 0.96], [0.88, 0, 0, 0.196, 0.148, 0.97], [0.66, 0, 0.004, 0.212, 0.164, 0.98], [0.52, 0, 0.004, 0.220, 0.172]], 16, 2, 5, false)
		_slab(st, Vector3(0, 1.20, 0.185), Vector3(0.27, 0.36, 0.14), 5, 0); _slab(st, Vector3(0, 1.13, 0.262), Vector3(0.20, 0.16, 0.03), 5, 0)
		for s in [-1, 1]: _slab(st, Vector3(s * 0.105, 1.26, -0.112), Vector3(0.030, 0.32, 0.012), 5, 0)
		_bodies.append(st.commit())
	return _bodies


func setup(many: int, look := {}) -> void:
	_rng.seed = 37
	for m in bodies():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = many; mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Kit.mat("person", look); mi.custom_aabb = AABB(Vector3(-60, -4, -60), Vector3(120, 12, 120)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); _sets.append(mm); _who.append([])


func add(p: Vector3, yaw: float, what := STAND, pace := 1.15) -> Dictionary:
	var kind := _rng.randi() % 4; var small := _rng.randf() < 0.06 and what != SIT and what != SIT_PHONE
	var q := {"p": p, "yaw": yaw, "to": [], "pace": pace * _rng.randf_range(0.86, 1.16), "phase": _rng.randf(), "go": 0.0, "what": what, "seed": _rng.randf(), "kind": kind, "i": 0, "wait": 0.0, "size": 0.72 if small else _rng.randf_range(0.93, 1.06), "face": yaw, "then": Callable(), "far": false}
	q["top"] = TOPS[_rng.randi() % TOPS.size()]; _in(q, true); all.append(q); return q


## Into the set for how far off they are, and out of the other.
func _in(q: Dictionary, far: bool) -> void:
	q.far = far; var n: int = q.kind + (4 if far else 0); var mm: MultiMesh = _sets[n]; q.i = _who[n].size(); _who[n].append(q); mm.visible_instance_count = q.i + 1; mm.set_instance_color(q.i, q.top); _show(q)


func _out(q: Dictionary) -> void:
	var n: int = q.kind + (4 if q.far else 0); var last: Dictionary = _who[n].pop_back(); _sets[n].visible_instance_count = _who[n].size()
	if last.i != q.i: last.i = q.i; _who[n][q.i] = last; _sets[n].set_instance_color(last.i, last.top); _show(last)


func _show(q: Dictionary) -> void:
	var mm: MultiMesh = _sets[q.kind + (4 if q.far else 0)]; mm.set_instance_transform(q.i, Transform3D(Basis(Vector3.UP, q.yaw).scaled(Vector3.ONE * q.size), q.p)); mm.set_instance_custom_data(q.i, Color(q.seed, q.phase, q.what, q.go))


## Everybody a step further. They keep out of each other's way, and out of yours.
func step(delta: float, you: Vector3) -> void:
	_turn = (_turn + 1) % 3
	for k in all.size():
		var q: Dictionary = all[k]
		if q.has("out"): continue
		var off := Vector3.ZERO; var o: Vector3 = q.p - you; o.y = 0.0; var d := o.length()
		if (k + _turn) % 3 == 0 and (d > 8.0) != q.far and absf(d - 8.0) > 0.5: _out(q); _in(q, d > 8.0)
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
					q["side"] = side.limit_length(0.9)
				var v: Vector3 = (to.normalized() + q.side).limit_length(1.0) * q.pace; q.p += Vector3(v.x, 0, v.z) * delta; q.p.y = move_toward(q.p.y, q.to[0].y, delta * 1.2 * (absf(up) + 0.2)); q.face = atan2(-v.x, -v.z) if v.length() > 0.12 else q.face; q.go = move_toward(q.go, clampf(v.length() / 1.1, 0.0, 1.0), delta * 4.0); q.phase = fposmod(q.phase + v.length() * delta / (1.32 * q.size), 1.0); q["still"] = 0.0
		if q.to.is_empty(): q.go = move_toward(q.go, 0.0, delta * 4.0); q.face = q.get("rest", q.face)
		q.p += off * delta; q.yaw = lerp_angle(q.yaw, q.face, 1.0 - exp(-delta * 6.0))
		if absf(angle_difference(q.yaw, q.face)) < 0.004: q.yaw = q.face
		_show(q)
	if all.any(func(q): return q.has("out")): all = all.filter(func(q): return not q.has("out"))


## They've left.
func gone(q: Dictionary) -> void: _out(q); q["out"] = true
