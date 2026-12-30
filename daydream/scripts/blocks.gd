class_name Blocks
extends RefCounted
## Plain shapes, put together into as few meshes as possible: boxes, posts, stairs, roofs. What the second half of the line is built from for now.
## A shape's colour says what it's made of too (`kind`: see shaders/block.gdshader). `here` moves whatever's built next.

enum {PLAIN, TILE, SLAB, PLANK, BRICK, LEAF, GRASS, ROAD, SHINGLE, LIT, GLASS, METAL, TOWN, BOARD}
var here := Transform3D.IDENTITY
var cell := 24.0                        # shapes this near each other go into one mesh
var solid := true                       # (new shapes can be walked into)
var body: StaticBody3D
var _bits := {}
var _shapes: Array = []                 # [Shape3D, Transform3D]


func _bit(at: Vector3) -> Dictionary:
	var k := Vector3i((at / cell).floor()) if cell > 0.0 else Vector3i.ZERO
	if not _bits.has(k): _bits[k] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array()}
	return _bits[k]


func _tone(c: Color, kind: int, shade := 1.0) -> Color: return Color(c.r * shade, c.g * shade, c.b * shade, kind / 16.0)


## Four corners, anticlockwise from outside. `u`: the pattern's metres at each.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, kind := PLAIN, low := 1.0, high := 1.0, u := PackedVector2Array(), into := {}) -> void:
	var m: Dictionary = into if not into.is_empty() else _bit(here * ((a + c) * 0.5)); var p := [here * a, here * b, here * c, here * d]; var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if u.is_empty():
		var x := (b - a).length(); var y := (d - a).length(); u = [Vector2(0, 0), Vector2(x, 0), Vector2(x, y), Vector2(0, y)]
	var t := [_tone(col, kind, low), _tone(col, kind, low), _tone(col, kind, high), _tone(col, kind, high)]
	for i in [0, 2, 1, 0, 3, 2]: m.v.append(p[i]); m.n.append(n); m.c.append(t[i]); m.u.append(u[i])


func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, kind := PLAIN, u := PackedVector2Array()) -> void:
	var m := _bit(here * a); var p := [here * a, here * b, here * c]; var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if u.is_empty(): u = [Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y)]
	for i in [0, 2, 1]: m.v.append(p[i]); m.n.append(n); m.c.append(_tone(col, kind)); m.u.append(u[i])


## A box: the middle of it, its size, turned about the upright by `turn`. `faces`: which to draw, of "xXyYzZ" (small: the low side).
func box(c: Vector3, s: Vector3, col: Color, kind := PLAIN, turn := 0.0, hard := true, faces := "xXyYzZ", tilt := Vector3.ZERO) -> void:
	var was := here; here = here * Transform3D(Basis.from_euler(Vector3(tilt.x, turn, tilt.z)), c); var h := s * 0.5; var dim := clampf(1.0 - s.y * 0.10, 0.80, 0.97); var o := c if turn == 0.0 and tilt == Vector3.ZERO else Vector3.ZERO
	var x0 := o.x - h.x; var x1 := o.x + h.x; var y0 := o.y - h.y; var y1 := o.y + h.y; var z0 := o.z - h.z; var z1 := o.z + h.z; var m := _bit(here.origin)
	if "Z" in faces: quad(Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z), col, kind, dim, 1.0, [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)], m)
	if "z" in faces: quad(Vector3(h.x, -h.y, -h.z), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z), col, kind, dim, 1.0, [Vector2(x1, y0), Vector2(x0, y0), Vector2(x0, y1), Vector2(x1, y1)], m)
	if "X" in faces: quad(Vector3(h.x, -h.y, h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z), col, kind, dim, 1.0, [Vector2(z1, y0), Vector2(z0, y0), Vector2(z0, y1), Vector2(z1, y1)], m)
	if "x" in faces: quad(Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, -h.y, h.z), Vector3(-h.x, h.y, h.z), Vector3(-h.x, h.y, -h.z), col, kind, dim, 1.0, [Vector2(z0, y0), Vector2(z1, y0), Vector2(z1, y1), Vector2(z0, y1)], m)
	if "Y" in faces: quad(Vector3(-h.x, h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z), col, kind, 1.0, 1.0, [Vector2(x0, z1), Vector2(x1, z1), Vector2(x1, z0), Vector2(x0, z0)], m)
	if "y" in faces: quad(Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z), col, kind, 1.0, 1.0, [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)], m)
	if hard and solid: var b := BoxShape3D.new(); b.size = s; _shapes.append([b, here])
	here = was


## From one corner to the opposite one.
func span(a: Vector3, b: Vector3, col: Color, kind := PLAIN, hard := true, faces := "xXyYzZ") -> void: box((a + b) * 0.5, (b - a).abs(), col, kind, 0.0, hard, faces)


## Something to stop you that can't be seen.
func bar(a: Vector3, b: Vector3) -> void: var s := BoxShape3D.new(); s.size = (b - a).abs(); _shapes.append([s, here * Transform3D(Basis.IDENTITY, (a + b) * 0.5)])


## A round post, or a cone, from `a` to `b`.
func post(a: Vector3, b: Vector3, r: float, col: Color, kind := PLAIN, sides := 10, r2 := -1.0, hard := false, caps := true) -> void:
	if r2 < 0.0: r2 = r
	var d := (b - a).normalized(); var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized(); var y := d.cross(x); var m := _bit(here * ((a + b) * 0.5)); var long := (b - a).length(); var up := clampf(1.0 - long * 0.10, 0.80, 0.97) if absf(d.y) > 0.7 else 1.0
	for i in sides:
		var q := [TAU * i / sides, TAU * (i + 1) / sides]; var n := [(x * cos(q[0]) + y * sin(q[0])), (x * cos(q[1]) + y * sin(q[1]))]
		var p := [a + n[0] * r, a + n[1] * r, b + n[1] * r2, b + n[0] * r2]; var nn := [n[0], n[1], n[1], n[0]]; var u := [Vector2(q[0] * r, 0), Vector2(q[1] * r, 0), Vector2(q[1] * r, long), Vector2(q[0] * r, long)]
		for k in [0, 2, 1, 0, 3, 2]: m.v.append(here * p[k]); m.n.append((here.basis * nn[k]).normalized()); m.c.append(_tone(col, kind, up if k < 2 else 1.0)); m.u.append(u[k])
		if caps:
			for e in [[b, r2, d, 1, 0], [a, r, -d, 0, 1]]:
				if e[1] < 0.004: continue
				for v in [e[0], e[0] + n[e[3]] * e[1], e[0] + n[e[4]] * e[1]]: m.v.append(here * v); m.n.append((here.basis * e[2]).normalized()); m.c.append(_tone(col, kind)); m.u.append(Vector2(v.x, v.z))
	if hard and solid:
		var s := CylinderShape3D.new(); s.radius = maxf(r, r2); s.height = long; _shapes.append([s, here * Transform3D(Basis(x, d, x.cross(d)), (a + b) * 0.5)])


## A soft lump: a bush, the top of a tree, a cushion, a head.
func lump(c: Vector3, s: Vector3, col: Color, kind := LEAF, rough := 0.0, rings := 6, sides := 10, seed_ := 1) -> void:
	var m := _bit(here * c); var at := func(i: int, j: int) -> Vector3:
		var a := PI * i / rings; var b := TAU * (j % sides) / sides; var w := 1.0 + rough * (sin(b * 3.0 + seed_ * 1.7 + a * 2.0) * 0.5 + sin(a * 5.0 + b * 2.0 + seed_) * 0.5) * sin(a)
		return Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * w
	for i in rings:
		for j in sides:
			for q in [[i, j], [i + 1, j + 1], [i, j + 1], [i, j], [i + 1, j], [i + 1, j + 1]]:
				var e: Vector3 = at.call(q[0], q[1]); m.v.append(here * (c + e * s)); m.n.append((here.basis * (e / s)).normalized()); m.c.append(_tone(col, kind, 0.86 + 0.14 * e.y)); m.u.append(Vector2(e.x * s.x + e.z * s.z, e.y * s.y))


## Steps from `a` (the foot, in the middle) up to `b`, with a slope under them so walking's smooth.
func stairs(a: Vector3, b: Vector3, wide: float, col: Color, kind := PLAIN, rise := 0.17, under := true) -> void:
	var up := b.y - a.y; var n := maxi(1, roundi(up / rise)); var flat := Vector3(b.x - a.x, 0, b.z - a.z); var d := flat.normalized(); var turn := atan2(d.x, d.z); var deep := flat.length() / n; var was := here
	here = here * Transform3D(Basis(Vector3.UP, turn), a)
	for i in n:
		var y := up * (i + 1) / n; var h := up / n; var low := 0.0 if under else maxf(0.0, y - h - 0.12)
		box(Vector3(0, (y + low) * 0.5, deep * (i + 0.5)), Vector3(wide, y - low, deep), col.darkened(0.04 * (i % 2)), kind, 0.0, false, "xXYzZ" if i == n - 1 or not under else "xXYz")
	here = was; ramp(a, b, wide)


## Only what your feet find on some stairs: a slope.
func ramp(a: Vector3, b: Vector3, wide: float) -> void:
	var up := b.y - a.y; var flat := Vector3(b.x - a.x, 0, b.z - a.z); var d := flat.normalized(); var was := here; here = here * Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), a)
	var run := flat.length(); var long := sqrt(run * run + up * up); var tilt := -atan2(up, run); var s := BoxShape3D.new(); s.size = Vector3(wide, 0.2, long + 0.1)
	if solid: _shapes.append([s, here * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, up * 0.5, run * 0.5) + Basis(Vector3.RIGHT, tilt) * Vector3(0, -0.10 + 0.12, 0))])
	here = was


## A wall in the plane from `a` to `b` (on the ground), `y0`..`y1`, with openings: [[from, to, low, high], ...] in metres along it.
func wall(a: Vector3, b: Vector3, y0: float, y1: float, thick: float, col: Color, kind := PLAIN, holes := [], hard := true) -> void:
	var was := here; var d := Vector3(b.x - a.x, 0, b.z - a.z); var long := d.length(); here = here * Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), Vector3(a.x, 0, a.z)); var x := 0.0; var all := holes.duplicate(); all.sort_custom(func(p, q): return p[0] < q[0])
	for h in all:
		if h[0] > x + 0.001: span(Vector3(x, y0, -thick * 0.5), Vector3(h[0], y1, thick * 0.5), col, kind, hard)
		if h[2] > y0 + 0.001: span(Vector3(h[0], y0, -thick * 0.5), Vector3(h[1], h[2], thick * 0.5), col, kind, hard)
		if h[3] < y1 - 0.001: span(Vector3(h[0], h[3], -thick * 0.5), Vector3(h[1], y1, thick * 0.5), col, kind, hard)
		x = h[1]
	if x < long - 0.001: span(Vector3(x, y0, -thick * 0.5), Vector3(long, y1, thick * 0.5), col, kind, hard)
	here = was


## A round-topped opening's surround, or the inside of a vault: from `r` out to `R`, along z from z0 to z1, centred at c.
func arch(c: Vector3, r: float, outer: float, z0: float, z1: float, col: Color, kind := PLAIN, from := 0.0, to := PI, n := 14) -> void:
	for i in n:
		var b := from + (to - from) * i / n; var a := from + (to - from) * (i + 1) / n; var pa := Vector3(cos(a), sin(a), 0); var pb := Vector3(cos(b), sin(b), 0); var ua := a * r; var ub := b * r
		quad(c + pa * r + Vector3(0, 0, z0), c + pb * r + Vector3(0, 0, z0), c + pb * r + Vector3(0, 0, z1), c + pa * r + Vector3(0, 0, z1), col, kind, 1.0, 1.0, [Vector2(ua, z0), Vector2(ub, z0), Vector2(ub, z1), Vector2(ua, z1)])
		if outer > r:
			quad(c + pa * r + Vector3(0, 0, z1), c + pb * r + Vector3(0, 0, z1), c + pb * outer + Vector3(0, 0, z1), c + pa * outer + Vector3(0, 0, z1), col, kind)
			quad(c + pb * r + Vector3(0, 0, z0), c + pa * r + Vector3(0, 0, z0), c + pa * outer + Vector3(0, 0, z0), c + pb * outer + Vector3(0, 0, z0), col, kind)
			quad(c + pb * outer + Vector3(0, 0, z0), c + pa * outer + Vector3(0, 0, z0), c + pa * outer + Vector3(0, 0, z1), c + pb * outer + Vector3(0, 0, z1), col, kind)


## Everything so far, as one mesh (for putting in many places).
func mesh() -> ArrayMesh:
	var all := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array()}
	for k in _bits: var m: Dictionary = _bits[k]; all.v.append_array(m.v); all.n.append_array(m.n); all.c.append_array(m.c); all.u.append_array(m.u)
	return _made(all)


static func _made(m: Dictionary) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = m.v; a[Mesh.ARRAY_NORMAL] = m.n; a[Mesh.ARRAY_COLOR] = m.c; a[Mesh.ARRAY_TEX_UV] = m.u
	var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return out


## Into the world, under `to`.
func done(to: Node, mat: Material) -> Array:
	var out := []
	for k in _bits:
		var mi := MeshInstance3D.new(); mi.mesh = _made(_bits[k]); mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(mi); out.append(mi)
	if not _shapes.is_empty():
		body = StaticBody3D.new()
		for s in _shapes: var c := CollisionShape3D.new(); c.shape = s[0]; c.transform = s[1]; body.add_child(c)
		to.add_child(body)
	_bits = {}; _shapes = []; return out


## The same mesh in many places, in one go.
static func many(to: Node, m: Mesh, at: Array, mat: Material, tints := []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = m; mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, at[i]); mm.set_instance_color(i, tints[i] if i < tints.size() else Color.WHITE)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(mi); return mi


## A bush with flowers on it, and a round tree: the simplest of either.
static func bush() -> ArrayMesh:
	var p := Blocks.new(); p.cell = 0.0; p.lump(Vector3(0, 0.42, 0), Vector3(0.62, 0.55, 0.58), Color(0.42, 0.58, 0.24), LEAF, 0.16, 6, 9)
	for i in 7: var a := i * 2.4; p.lump(Vector3(cos(a) * 0.46, 0.55 + 0.25 * sin(i * 3.0), sin(a) * 0.44), Vector3(0.07, 0.07, 0.07), Color(0.98, 0.90, 0.92), PLAIN, 0.0, 4, 6)
	return p.mesh()


static func tree() -> ArrayMesh:
	var p := Blocks.new(); p.cell = 0.0; p.post(Vector3.ZERO, Vector3(0.1, 2.4, 0), 0.17, Color(0.46, 0.36, 0.28), ROAD, 9, 0.11)
	for i in 6: var a := i * 1.7; p.lump(Vector3(cos(a) * 0.95, 3.1 + 0.55 * sin(i * 2.1), sin(a) * 0.9), Vector3(1.25, 1.05, 1.2) * (0.85 + 0.2 * sin(i * 1.9)), Color(0.38, 0.55, 0.20).lerp(Color(0.52, 0.66, 0.28), 0.5 + 0.5 * sin(i * 2.7)), LEAF, 0.18, 7, 10, i)
	return p.mesh()
