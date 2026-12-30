extends Place
## THE SUNSET ROOF: three arches with lamps in them, a green pool, and a sky that puts its stars out one at a time, wherever you're looking.

const EDGE := [Vector2(-9.0, -2.4), Vector2(-6.0, -2.4), Vector2(-3.0, -2.4), Vector2(0.0, -2.4), Vector2(1.9, -2.3), Vector2(2.9, -1.7), Vector2(3.0, -0.8), Vector2(2.3, 0.0), Vector2(1.55, 0.9), Vector2(1.25, 2.0), Vector2(1.35, 3.2), Vector2(1.8, 4.4), Vector2(2.0, 5.4), Vector2(1.5, 6.3),
	Vector2(0.3, 6.6), Vector2(-3.0, 6.6), Vector2(-6.0, 6.6), Vector2(-9.0, 6.6), Vector2(-9.35, 6.3), Vector2(-9.35, 2.0), Vector2(-9.35, -2.1)]          # the pool (tools/bake/arches.py has the same points)
const TOP := -0.10
const AT := [-6.1, 0.0, 6.1]                    # the arches
const LAMPS := [Vector3(-0.62, 2.35, -5.7), Vector3(0.0, 2.72, -5.5), Vector3(0.60, 2.40, -5.9)]
const FAR := 420.0                              # how far off a star is
const STARS := 7
const KITE := [Vector2(0.0, 0.17), Vector2(0.105, 0.035), Vector2(0.0, -0.13), Vector2(-0.105, 0.035), Vector2(0.035, -0.20), Vector2(-0.02, -0.265), Vector2(0.03, -0.33)]       # where they end up
const JOIN := [[0, 1], [1, 2], [2, 3], [3, 0], [0, 2], [1, 3], [2, 4], [4, 5], [5, 6]]
var lit := [false, false, false]
var stars: Array = []                           # {n, way}
var kite := false
var _edge := PackedVector2Array()
var _wires: Array = []
var _glows: Array = [[], [], []]
var _cords: Array = []
var _sky: ShaderMaterial
var _look := Vector3.DOWN                       # where you're looking, and for how long
var _held := 0.0
var _coming: MeshInstance3D
var _t := 0.0


func build() -> void:
	tune = "arches"; air = "eve"; under = "stone"; haze = Vector4(1.0, 0.82, 0.70, 0.0018); bed = 2; dusk_time = 20.0
	var sun := Vector3(-0.46, 0.20, -0.86).normalized(); var late := Vector3(-0.50, -0.06, -0.86).normalized()
	beams = {"beam": Vector4(1.0, 0.80, 0.56, 0.0), "sun_day": sun, "sun_late": Vector3(-0.50, 0.03, -0.86).normalized(), "beam_late": 0.0}
	room = {"around": Kit.pic("arches_pano"), "around2": Kit.later("arches_pano", "_dusk"), "taken_at": Vector3(0, 1.0, 0.5), "room_min": Vector3(-26, -1.3, -5.6), "room_max": Vector3(26, 60, 40)}
	motes = {"box": 7.0, "amount": 0.45, "open": 1.0, "colour": Vector3(1.0, 0.86, 0.66), "drift": Vector3(0.03, 0.01, 0.04)}
	sunny = Vector4(sun.x, sun.y, sun.z, 0.6); sunny_late = Vector4(-0.50, 0.03, -0.86, 0.35)
	var parts := model("arches", {"rest": "arches_rest", "floor": "arches_floor"}, "_dusk", 0.90, 0.88)
	parts.floor.material_override.set_shader_parameter("tiles", Vector4(2.0, 1.2, 0.0035, 0.45)); parts.floor.material_override.set_shader_parameter("tiled", Vector2(-0.01, 0.002)); parts.floor.material_override.set_shader_parameter("ripples", Kit.ripples())
	var s: Node = parts.rest.get_parent()
	for k in 3:
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.62, 0.50, 0.38); m.cull_mode = BaseMaterial3D.CULL_DISABLED; var mi: MeshInstance3D = s.find_child("wires%d" % k, true, false); mi.material_override = m; _wires.append(m)
		for l in LAMPS: _glows[k].append(glow(l + Vector3(AT[k], 0, 0), 0.9, Vector3(1.0, 0.76, 0.46), 0.0)); _glows[k].append(glow(l + Vector3(AT[k], 0, 0), 0.17, Vector3(1.0, 0.92, 0.76), 0.0))
		_cord(k)
	var water: MeshInstance3D = s.find_child("water", true, false); water.material_override = Kit.mat("mirror", {"ripples": Kit.ripples(), "tint": Vector3(0.36, 0.50, 0.43), "body": 0.26, "depth": 1.2, "waves": 0.045, "late": 0.5})
	for l in [[Vector3(4.3, 0.30, 3.0), 1.1], [Vector3(4.95, 0.26, 2.35), 0.9]]: glow(l[0], l[1], Vector3(1.0, 0.78, 0.48), 0.42, 0.7)
	var sm := sky({"top": Vector3(0.50, 0.62, 0.86), "middle": Vector3(0.80, 0.76, 0.86), "low": Vector3(1.0, 0.76, 0.56), "top2": Vector3(0.10, 0.15, 0.36), "middle2": Vector3(0.34, 0.32, 0.56), "low2": Vector3(0.96, 0.60, 0.46), "sun": sun, "sun2": late, "sun_colour": Vector3(1.0, 0.74, 0.46), "glow": 0.75, "disc": 1.0, "wisp": Kit.grain(), "wisps": 0.75, "stars": 0.0}); _sky = sm.material_override
	for c in [[1, Vector3(-330, 130, -420), 230], [3, Vector3(60, 170, -500), 260], [0, Vector3(330, 110, -400), 210], [2, Vector3(-120, 74, -560), 190], [3, Vector3(520, 150, 60), 230], [1, Vector3(-520, 120, 160), 220]]: cloud(c[0], c[1], c[2], Vector3(1.0, 0.86, 0.72), Vector3(0.62, 0.44, 0.58), 0.72)
	var sea := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2600, 2600); sea.mesh = pm; sea.position = Vector3(0, -34, 0); add_child(sea)
	sea.material_override = Kit.mat("sea", {"ripples": Kit.ripples(), "deep": Vector3(0.50, 0.58, 0.68), "far_c": Vector3(1.0, 0.80, 0.66), "deep2": Vector3(0.20, 0.24, 0.42), "far2": Vector3(0.82, 0.54, 0.50), "sun": sun, "sun2": late, "sun_colour": Vector3(1.0, 0.76, 0.50), "scale": 0.05})
	_edge = _smooth(EDGE); _groove(); _planting()
	start = Vector3(2.7, 0.02, 4.3); start_yaw = 0.30; bounds = Rect2(-12.2, -7.1, 22.4, 16.0); garden.light_map = load("res://places/arches_plan.png"); garden.light_rect = Rect2(-13, -10, 24, 20); garden.evening = Vector3(0.66, 0.60, 0.74)
	seat(Vector3(0.0, 1.12, -5.72), PI, Vector3(0.0, 0.02, -4.65), 1.5, 0.16)
	for l in [[AT[0] - 1.5, -5.75, -5.0], [AT[0], -5.75, 0.0], [AT[0] + 1.5, -5.75, 5.0], [AT[2] - 1.5, -5.75, -5.0], [AT[2], -5.75, 0.0], [AT[2] + 1.5, -5.75, 5.0], [6.6, -0.6, -28.0], [8.2, -0.2, -34.0]]:
		var a := deg_to_rad(l[2]); var f := Vector3(sin(a), 0, cos(a)); var p := Vector3(l[0], 0, l[1]); seat(p - f * 0.42 + Vector3(0, 0.92, 0), a + PI, p + f * 1.3 + Vector3(0, 0.02, 0), 1.6, 0.30)
	door(Vector3(9.96, 1.15, 4.0), -PI * 0.5)
	main.ui.say("arches_0", 5.0)


static func _smooth(p: Array) -> PackedVector2Array:
	var out := PackedVector2Array(); var k := p.size()
	for i in k:
		for j in 6: out.append(p[i].cubic_interpolate(p[(i + 1) % k], p[i - 1], p[(i + 2) % k], j / 6.0))
	return out


## How far outside the water a point is.
func _dry(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	if q.x > 3.6 or q.y < -3.0 or q.y > 7.2 or q.x < -10.0: return 1.0
	var d := 1e9
	for i in _edge.size(): d = minf(d, q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q, _edge[i], _edge[(i + 1) % _edge.size()])))
	return -sqrt(d) if Geometry2D.is_point_in_polygon(q, _edge) else sqrt(d)


## The thin dark gap where the stone round the pool meets the floor.
func _groove() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n := _edge.size()
	for i in n + 1:
		var p := _edge[i % n]; var t := (_edge[(i + 1) % n] - _edge[posmod(i - 1, n)]).normalized(); var out := Vector2(t.y, -t.x)
		if Geometry2D.is_point_in_polygon(p + out * 0.1, _edge): out = -out
		for by in [0.296, 0.332]: st.add_vertex(Vector3(p.x + out.x * by, 0.004, p.y + out.y * by))
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(0.30, 0.23, 0.25); mi.material_override = m; add_child(mi)


## The hedge behind the arches, and what grows in the two pots.
func _planting() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rng := RandomNumberGenerator.new(); rng.seed = 12
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.4, 0.4); var out := Vector3(cos(a), rng.randf_range(0.25, 0.9), sin(a)).normalized(); var side := out.cross(Vector3.UP).normalized() * rng.randf_range(0.028, 0.044); var l := rng.randf_range(0.16, 0.26); var g := rng.randf_range(0.8, 1.1)
		var mid := out * l * 0.55; var tip := out * l + Vector3(0, -0.05, 0)
		for v in [[Vector3.ZERO, 0.6], [mid + side, 0.95], [tip, 1.12], [Vector3.ZERO, 0.6], [tip, 1.12], [mid - side, 0.86]]: st.set_color(Color(g * v[1], g * v[1], g * v[1])); st.add_vertex(v[0])
	var one := st.commit(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = one; mm.instance_count = 2300
	var tones := [Color(0.42, 0.50, 0.26), Color(0.50, 0.55, 0.28), Color(0.36, 0.46, 0.28), Color(0.60, 0.58, 0.32)]
	for i in 2300:
		var p := Vector3(rng.randf_range(-12.4, 10.2), 0, -8.35 + rng.randfn() * 0.20); var tall := 0.42 + 0.22 * sin(p.x * 1.7) + 0.16 * sin(p.x * 4.1 + 1.0); var up := pow(rng.randf(), 0.7); p.y = 0.60 + tall * up; var k := 0.55 + 0.55 * up
		if i < 520: var s := -1.0 if i % 2 else 1.0; var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(); p = Vector3(s * 1.95, 0.66, -6.1) + d * Vector3(0.42, 0.44, 0.42) * sqrt(rng.randf_range(0.4, 1.0)); k = 0.62 + 0.30 * d.y
		var c: Color = tones[rng.randi() % 4]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.25) * (0.62 if i < 520 else 1.0)), p)); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(c.r * k * 1.05, c.g * k, c.b * k * 0.9, rng.randf()))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Kit.mat("leaves", {"evening_tint": Vector3(0.46, 0.46, 0.62)}); mi.custom_aabb = AABB(Vector3(-14, 0, -10), Vector3(26, 3, 6)); add_child(mi)


func _cord(k: int) -> void:
	var n := Node3D.new(); n.position = Vector3(AT[k] + 0.0, 4.05, -4.78); add_child(n); var c := CylinderMesh.new(); c.top_radius = 0.0035; c.bottom_radius = 0.0035; c.height = 2.42; c.radial_segments = 5; c.rings = 0; var b := SphereMesh.new(); b.radius = 0.028; b.height = 0.062; b.radial_segments = 12; b.rings = 6
	for q in [[c, Vector3(0, -1.21, 0), Color(0.72, 0.60, 0.48)], [b, Vector3(0, -2.45, 0), Color(0.93, 0.70, 0.24)]]: var mi := MeshInstance3D.new(); mi.mesh = q[0]; mi.position = q[1]; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = q[2]; mi.material_override = m; n.add_child(mi)
	_cords.append(n); spot(n.position + Vector3(0, -2.45, 0), 1.8, "cord", func(): _pull(k), func(): return not lit[k])


func _pull(k: int) -> void:
	lit[k] = true; var n: Node3D = _cords[k]; var home := n.position; var w := create_tween(); w.tween_property(n, "position", home + Vector3(0, -0.07, 0), 0.12); w.tween_property(n, "position", home, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); main.sound.play("tap", -4.0)
	var many := lit.count(true); dusk_to = many / 3.0; await get_tree().create_timer(0.16).timeout
	create_tween().tween_property(_wires[k], "albedo_color", Color(1.0, 0.86, 0.62), 1.2)
	for i in 6: var g: ShaderMaterial = _glows[k][i].material_override; create_tween().tween_method(func(t: float): g.set_shader_parameter("strength", t), 0.0, 0.62 if i % 2 == 0 else 1.0, 1.4).set_delay((i / 2) * 0.22)
	for i in 3: main.sound.note([0, 2, 4][many - 1] + i * 2, "bell", -13.0); await get_tree().create_timer(0.22).timeout
	main.ui.say("arches_1" if many == 1 else "arches_2", 2.0) if many != 2 else null


# ---------------------------------------------------------------- the stars

func tick(delta: float) -> void:
	_t += delta
	for k in 3: _cords[k].rotation = Vector3(sin(_t * 0.9 + k) * 0.012, 0, sin(_t * 0.7 + k * 2.0) * 0.016)
	if kite or lit.has(false) or dusk < 0.72 or main.mode != "play" or main.busy: return
	var c: Camera3D = main.walker.cam; var d := -c.global_basis.z
	if d.angle_to(_look) > 0.05 or not _empty(c.global_position, d): _let_go(); _look = d; _held = 0.0; return
	_held += delta
	if _held > 0.35 and _coming == null: _coming = _star(_look)
	if _coming: _coming.material_override.set_shader_parameter("strength", smoothstep(0.35, 1.7, _held) * 0.95)
	if _held > 1.7:
		stars.append({"n": _coming, "way": _look}); _coming = null; _held = 0.0; main.sound.note([3, 4, 6, 5, 3, 2, 8][stars.size() - 1] + 5, "bell", -10.0)
		if stars.size() == 1: main.ui.say("arches_3", 2.5)
		if stars.size() >= STARS: _kite()


## Is there only sky that way, and no star yet?
func _empty(from: Vector3, d: Vector3) -> bool:
	if d.y < 0.17: return false
	for s in stars: if d.angle_to(s.way) < 0.09: return false
	var q := PhysicsRayQueryParameters3D.create(from, from + d * 60.0); q.exclude = [main.walker.get_rid()]; q.hit_back_faces = true; return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _let_go() -> void:
	if _coming == null: return
	var n := _coming; _coming = null; var w := create_tween(); var m: ShaderMaterial = n.material_override; var from: float = m.get_shader_parameter("strength"); w.tween_method(func(t: float): m.set_shader_parameter("strength", t), from, 0.0, 0.5); w.tween_callback(n.queue_free)


func _star(way: Vector3) -> MeshInstance3D:
	var g := glow(way * FAR, 11.0, Vector3(1.0, 0.96, 0.86), 0.0, 0.8); g.material_override.render_priority = 10; g.extra_cull_margin = 60.0
	return g


## Seven of them. They drift, and it turns out what they are.
func _kite() -> void:
	kite = true; await get_tree().create_timer(1.4).timeout
	var mid := Vector3.ZERO
	for s in stars: mid += s.way
	mid.y = 0.0; mid = (mid.normalized() if mid.length() > 0.2 else Vector3(0, 0, 1)); mid = (mid * cos(0.72) + Vector3.UP * sin(0.72)).normalized()
	var side := mid.cross(Vector3.UP).normalized(); var up := side.cross(mid); var left := stars.duplicate(); var to := []
	for k in KITE.size():                       # each corner takes the star that's nearest
		var p: Vector3 = (mid + side * KITE[k].x * 1.25 + up * KITE[k].y * 1.25).normalized(); left.sort_custom(func(a, b): return a.way.angle_to(p) < b.way.angle_to(p)); to.append([left.pop_front(), p])
	for k in to.size():
		var s: Dictionary = to[k][0]; var a: Vector3 = s.way; var b: Vector3 = to[k][1]; create_tween().tween_method(func(t: float): s.way = a.slerp(b, t); s.n.position = s.way * FAR, 0.0, 1.0, 5.0 + 0.3 * k).set_trans(Tween.TRANS_SINE)
	create_tween().tween_method(func(t: float): _sky.set_shader_parameter("stars", t), 0.0, 0.9, 12.0); await get_tree().create_timer(6.4).timeout
	for i in JOIN.size():
		_line(to[JOIN[i][0]][1] * FAR, to[JOIN[i][1]][1] * FAR); main.sound.note([0, 2, 4, 5, 7, 6, 4, 2, 0][i] + 3, "bell", -14.0); await get_tree().create_timer(0.34).timeout
	main.ui.say("arches_4", 1.0); finish()


func _line(a: Vector3, b: Vector3) -> void:
	var n := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(a.distance_to(b) - 7.0, 0.55); n.mesh = q; var x := (b - a).normalized(); var z := -((a + b) * 0.5).normalized(); var y := z.cross(x).normalized(); n.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5); add_child(n)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(0, 0, 0); m.render_priority = 9; n.material_override = m; create_tween().tween_property(m, "albedo_color", Color(0.42, 0.40, 0.38), 1.6)


func carry(w: Walker, delta: float) -> bool: return swim(w, delta, TOP, _dry, "arches_swim")
func breathed(n: int) -> void: if n == 1: main.ui.say("arches_sit")
func allowed(p: Vector3) -> bool: return _dry(p) > 0.45


func next() -> Array:
	if finished: return ["n_roof", Vector3(9.8, 1.25, 4.0)]
	if kite: return []
	var p: Vector3 = main.walker.position
	if lit.has(false):
		var best := Vector3.ZERO; var d := 1e9
		for k in 3: var q: Vector3 = _cords[k].position + Vector3(0, -2.4, 0); if not lit[k] and q.distance_to(p) < d: d = q.distance_to(p); best = q
		return ["n_cord", best]
	return ["n_star", null]
