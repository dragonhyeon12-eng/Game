class_name Blocks
extends RefCounted
## Shapes, put together into as few meshes as possible: boxes, posts, stairs, roofs. What the second half of the line is built from.
## A shape's colour says what it's made of too (`kind`: see shaders/block.gdshader and tools/bake/stuff.py). `here` moves whatever's built next.
## The real thing is made from the same shapes ahead of time (tools/bake/place.py): with edges, details and light. If there is one (`open`), only
## what can be walked into is made here; if not, the plain shapes are drawn.

enum {PLAIN, TILE, SLAB, PLANK, BRICK, LEAF, GRASS, ROAD, SHINGLE, LIT, GLASS, METAL, TOWN, BOARD, CONCRETE, GRAVEL, MOSS, EARTH, CLOTH, MARBLE, BARK, BUMPS}
static var made := {}                   # the place's real meshes: name -> [ArrayMesh, ...]
static var count := {}                  # how many of each sort have been asked for (their names are numbers, in order)
static var tape = null                  # an Array while everything asked for is being written down (tools/out.gd)
static var sum := 0                     # a number for all the shapes so far: the real thing has to be made of the same ones
static var wrong := ""
static var glass: Material              # what glass is drawn with
static var leaves: Material             # and leaves
var _ops := []
var _quiet := 0
var here := Transform3D.IDENTITY
var cell := 24.0                        # shapes this near each other go into one mesh
var solid := true                       # (new shapes can be walked into)
var body: StaticBody3D
var _bits := {}
var _shapes: Array = []                 # [Shape3D, Transform3D]


## Something's asked for: written down, or counted. -> whether it still has to be drawn.
func _op(what: Array) -> bool:
	if _quiet > 0: return made.is_empty()
	if tape != null: _ops.append(what)
	elif not made.is_empty(): sum = hash([sum, what[0], snappedf((what[2] if what[2] is Vector3 else Vector3.ZERO).length(), 0.01)]); return false
	return true


static func open(place: String) -> void:
	made = {}; count = {}; sum = 0; wrong = ""; Real._coats.clear()
	if tape == null and ResourceLoader.exists("res://places/%s_light.png" % place): made = Real.read(place)


## For something that has files of its own (the train): `swap` to them, and `back` again, past the `many` it's used up here.
static var _apart := {}
static func swap(place: String) -> Array:
	var was := [made, count, sum]
	if tape == null: open(place) if not _apart.has(place) else null; made = _apart.get_or_add(place, made); count = {}
	return was


static func back(was: Array, many: int) -> void:
	if tape != null: return
	made = was[0]; count = was[1]; sum = was[2]; count["d"] = count.get("d", 0) + many


static func _name(sort: String) -> String: var n: int = count.get(sort, 0); count[sort] = n + 1; return sort + str(n)


## The real one of this name, if there is one, put under `to`.
func _real(n: String, to: Node, mat: Material) -> Array:
	if made.is_empty(): return []
	var l: Array = made.get(n, []); var out := []
	for m in l:
		var mi := MeshInstance3D.new(); mi.mesh = m; if_part(mi, m); mi.material_override = _coat(m, mat); mi.visibility_range_end = m.get_meta("near", 0.0); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(mi); out.append(mi)
	return out


## Some of a place can be left undrawn from the rest of it: what's under a floor (tools/bake/real.py, where).
static func if_part(n: Node, m: Mesh) -> void: if m.has_meta("part"): n.add_to_group("part_" + m.get_meta("part"))


static func _coat(m: Mesh, mat: Material) -> Material: return glass if m.has_meta("glass") else leaves if m.has_meta("leaves") else Real.coat(m.get_meta("model"), mat) if m.has_meta("model") else mat


func _bit(at: Vector3) -> Dictionary:
	var k := Vector3i((at / cell).floor()) if cell > 0.0 else Vector3i.ZERO
	if not _bits.has(k): _bits[k] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array()}
	return _bits[k]


func _tone(c: Color, kind: int, shade := 1.0) -> Color: return Color(c.r * shade, c.g * shade, c.b * shade, kind / 32.0)


## Four corners, anticlockwise from outside. `u`: the pattern's metres at each.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, kind := PLAIN, low := 1.0, high := 1.0, u := PackedVector2Array(), into := {}) -> void:
	if not _op(["quad", here, a, b, c, d, col, kind, u]): return
	var m: Dictionary = into if not into.is_empty() else _bit(here * ((a + c) * 0.5)); var p := [here * a, here * b, here * c, here * d]; var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if u.is_empty():
		var x := (b - a).length(); var y := (d - a).length(); u = [Vector2(0, 0), Vector2(x, 0), Vector2(x, y), Vector2(0, y)]
	var t := [_tone(col, kind, low), _tone(col, kind, low), _tone(col, kind, high), _tone(col, kind, high)]
	for i in [0, 2, 1, 0, 3, 2]: m.v.append(p[i]); m.n.append(n); m.c.append(t[i]); m.u.append(u[i])


func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, kind := PLAIN, u := PackedVector2Array()) -> void:
	if not _op(["tri", here, a, b, c, col, kind, u]): return
	var m := _bit(here * a); var p := [here * a, here * b, here * c]; var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if u.is_empty(): u = [Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y)]
	for i in [0, 2, 1]: m.v.append(p[i]); m.n.append(n); m.c.append(_tone(col, kind)); m.u.append(u[i])


## A box: the middle of it, its size, turned about the upright by `turn`. `faces`: which to draw, of "xXyYzZ" (small: the low side).
func box(c: Vector3, s: Vector3, col: Color, kind := PLAIN, turn := 0.0, hard := true, faces := "xXyYzZ", tilt := Vector3.ZERO) -> void:
	var draw := _op(["box", here, c, s, col, kind, turn, faces, tilt]); var was := here; here = here * Transform3D(Basis.from_euler(Vector3(tilt.x, turn, tilt.z)), c)
	if hard and solid: var b := BoxShape3D.new(); b.size = s; _shapes.append([b, here])
	if not draw: here = was; return
	_quiet += 1; var h := s * 0.5; var dim := clampf(1.0 - s.y * 0.10, 0.80, 0.97); var o := c if turn == 0.0 and tilt == Vector3.ZERO else Vector3.ZERO
	var x0 := o.x - h.x; var x1 := o.x + h.x; var y0 := o.y - h.y; var y1 := o.y + h.y; var z0 := o.z - h.z; var z1 := o.z + h.z; var m := _bit(here.origin)
	if "Z" in faces: quad(Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z), col, kind, dim, 1.0, [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)], m)
	if "z" in faces: quad(Vector3(h.x, -h.y, -h.z), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z), col, kind, dim, 1.0, [Vector2(x1, y0), Vector2(x0, y0), Vector2(x0, y1), Vector2(x1, y1)], m)
	if "X" in faces: quad(Vector3(h.x, -h.y, h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z), col, kind, dim, 1.0, [Vector2(z1, y0), Vector2(z0, y0), Vector2(z0, y1), Vector2(z1, y1)], m)
	if "x" in faces: quad(Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, -h.y, h.z), Vector3(-h.x, h.y, h.z), Vector3(-h.x, h.y, -h.z), col, kind, dim, 1.0, [Vector2(z0, y0), Vector2(z1, y0), Vector2(z1, y1), Vector2(z0, y1)], m)
	if "Y" in faces: quad(Vector3(-h.x, h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z), col, kind, 1.0, 1.0, [Vector2(x0, z1), Vector2(x1, z1), Vector2(x1, z0), Vector2(x0, z0)], m)
	if "y" in faces: quad(Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z), col, kind, 1.0, 1.0, [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)], m)
	_quiet -= 1; here = was


## A real model (tools/bake/shelf_*.py). It's put there, and lit, when the place is made for real; it can't be walked into unless there's a bar() too.
func put(name: String, at := Vector3.ZERO, turn := 0.0, tint := Color.WHITE, tilt := Vector2.ZERO, big := Vector3.ONE) -> void: _op(["model", here, at, name, turn, tint, tilt, big])


## From one corner to the opposite one.
func span(a: Vector3, b: Vector3, col: Color, kind := PLAIN, hard := true, faces := "xXyYzZ") -> void: box((a + b) * 0.5, (b - a).abs(), col, kind, 0.0, hard, faces)


## Something to stop you that can't be seen.
func bar(a: Vector3, b: Vector3) -> void: var s := BoxShape3D.new(); s.size = (b - a).abs(); _shapes.append([s, here * Transform3D(Basis.IDENTITY, (a + b) * 0.5)])


## A round post, or a cone, from `a` to `b`.
func post(a: Vector3, b: Vector3, r: float, col: Color, kind := PLAIN, sides := 10, r2 := -1.0, hard := false, caps := true) -> void:
	if r2 < 0.0: r2 = r
	var d := (b - a).normalized(); var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
	if hard and solid: var s := CylinderShape3D.new(); s.radius = maxf(r, r2); s.height = a.distance_to(b); _shapes.append([s, here * Transform3D(Basis(x, d, x.cross(d)), (a + b) * 0.5)])
	if not _op(["post", here, a, b, r, r2, col, kind, sides, caps]): return
	var y := d.cross(x); var m := _bit(here * ((a + b) * 0.5)); var long := (b - a).length(); var up := clampf(1.0 - long * 0.10, 0.80, 0.97) if absf(d.y) > 0.7 else 1.0
	for i in sides:
		var q := [TAU * i / sides, TAU * (i + 1) / sides]; var n := [(x * cos(q[0]) + y * sin(q[0])), (x * cos(q[1]) + y * sin(q[1]))]
		var p := [a + n[0] * r, a + n[1] * r, b + n[1] * r2, b + n[0] * r2]; var nn := [n[0], n[1], n[1], n[0]]; var u := [Vector2(q[0] * r, 0), Vector2(q[1] * r, 0), Vector2(q[1] * r, long), Vector2(q[0] * r, long)]
		for k in [0, 2, 1, 0, 3, 2]: m.v.append(here * p[k]); m.n.append((here.basis * nn[k]).normalized()); m.c.append(_tone(col, kind, up if k < 2 else 1.0)); m.u.append(u[k])
		if caps:
			for e in [[b, r2, d, 1, 0], [a, r, -d, 0, 1]]:
				if e[1] < 0.004: continue
				for v in [e[0], e[0] + n[e[3]] * e[1], e[0] + n[e[4]] * e[1]]: m.v.append(here * v); m.n.append((here.basis * e[2]).normalized()); m.c.append(_tone(col, kind)); m.u.append(Vector2(v.x, v.z))


## A soft lump: a bush, the top of a tree, a cushion, a head.
func lump(c: Vector3, s: Vector3, col: Color, kind := LEAF, rough := 0.0, rings := 6, sides := 10, seed_ := 1) -> void:
	if not _op(["lump", here, c, s, col, kind, rough, seed_]): return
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
	if under and solid:                  # (and from the side they're not hollow)
		var c := ConvexPolygonShape3D.new(); var w := wide * 0.5 - 0.01; var run := flat.length(); c.points = PackedVector3Array([Vector3(-w, 0, 0.05), Vector3(w, 0, 0.05), Vector3(-w, 0, run), Vector3(w, 0, run), Vector3(-w, up - 0.03, run), Vector3(w, up - 0.03, run)]); _shapes.append([c, here])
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
	if not _op(["arch", here, c, r, outer, z0, z1, col, kind, from, to]): return
	_quiet += 1
	for i in n:
		var b := from + (to - from) * i / n; var a := from + (to - from) * (i + 1) / n; var pa := Vector3(cos(a), sin(a), 0); var pb := Vector3(cos(b), sin(b), 0); var ua := a * r; var ub := b * r
		quad(c + pa * r + Vector3(0, 0, z0), c + pb * r + Vector3(0, 0, z0), c + pb * r + Vector3(0, 0, z1), c + pa * r + Vector3(0, 0, z1), col, kind, 1.0, 1.0, [Vector2(ua, z0), Vector2(ub, z0), Vector2(ub, z1), Vector2(ua, z1)])
		if outer > r:
			quad(c + pa * r + Vector3(0, 0, z1), c + pb * r + Vector3(0, 0, z1), c + pb * outer + Vector3(0, 0, z1), c + pa * outer + Vector3(0, 0, z1), col, kind)
			quad(c + pb * r + Vector3(0, 0, z0), c + pa * r + Vector3(0, 0, z0), c + pa * outer + Vector3(0, 0, z0), c + pb * outer + Vector3(0, 0, z0), col, kind)
			quad(c + pb * outer + Vector3(0, 0, z0), c + pa * outer + Vector3(0, 0, z0), c + pa * outer + Vector3(0, 0, z1), c + pb * outer + Vector3(0, 0, z1), col, kind)
	_quiet -= 1


## Everything so far, as one mesh (for putting in many places).
func mesh() -> ArrayMesh:
	var n := _name("m")
	if tape != null: tape.append({"name": n, "ops": _ops, "at": [Transform3D.IDENTITY], "own": true}); _ops = []
	elif not made.is_empty(): var real: ArrayMesh = made[n][0] if made.has(n) else ArrayMesh.new(); real.set_meta("all", made.get(n, [])); return real
	var all := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array()}
	for k in _bits: var m: Dictionary = _bits[k]; all.v.append_array(m.v); all.n.append_array(m.n); all.c.append_array(m.c); all.u.append_array(m.u)
	var it := _made(all); it.set_meta("name", n); return it


static func _made(m: Dictionary) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = m.v; a[Mesh.ARRAY_NORMAL] = m.n; a[Mesh.ARRAY_COLOR] = m.c; a[Mesh.ARRAY_TEX_UV] = m.u
	var out := ArrayMesh.new(); if not m.v.is_empty(): out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


## Into the world, under `to`.
func done(to: Node, mat: Material) -> Array:
	var n := _name("d")
	if tape != null and not _ops.is_empty(): tape.append({"name": n, "ops": _ops, "to": to, "own": to is not Place}); _ops = []
	var out := _real(n, to, mat)
	for k in _bits:
		var mi := MeshInstance3D.new(); mi.mesh = _made(_bits[k]); mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(mi); out.append(mi)
	if not _shapes.is_empty():
		body = StaticBody3D.new()
		for s in _shapes: var c := CollisionShape3D.new(); c.shape = s[0]; c.transform = s[1]; body.add_child(c)
		to.add_child(body)
	_bits = {}; _shapes = []; return out


## The same mesh in many places, in one go. `near`: only this close (0: always), `from`: only this far off. (Those come in squares, so each can be left out by itself.)
static func many(to: Node, m: Mesh, at: Array, mat: Material, tints := [], near := 0.0, from := 0.0) -> Node3D:
	if near == 0.0 and from == 0.0 and at.size() > 8 and m.has_meta("all") and m.get_meta("all").any(func(q): return q.has_meta("leaves") and q.surface_get_array_index_len(0) > 1200): from = 0.01
	if from == 0.01:          # (trees and hedges: half the leaves, and bigger, from further off)
		var two := many(to, m, at, mat, tints, 40.0); var all2: Array = m.get_meta("all").map(func(q): return thinner(q) if q.has_meta("leaves") else q); var few: Mesh = m.duplicate(); few.set_meta("all", all2); many(to, few, at, mat, tints, 0.0, 40.0); return two
	if tape != null: tape.append({"many": m, "at": at, "to": to, "tints": tints})
	var bits := {}; var all: Array = m.get_meta("all") if m.has_meta("all") else [m]; var side := 24.0 if near > 0.0 or from > 0.0 or all.any(func(q): return q.has_meta("near")) else 1e6; var root := Node3D.new(); to.add_child(root)
	for i in at.size(): var o: Vector3 = at[i].origin; bits.get_or_add(Vector2i(int(floorf(o.x / side)), int(floorf(o.z / side))), []).append(i)
	for one: Mesh in all:
		for k in bits:
			var l: Array = bits[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = one; mm.instance_count = l.size()
			for i in l.size(): mm.set_instance_transform(i, at[l[i]]); mm.set_instance_color(i, tints[l[i]] if l[i] < tints.size() and not one.has_meta("model") else Color.WHITE)
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _coat(one, mat); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = minf(near if near > 0.0 else 1e6, one.get_meta("near", 1e6)) if near > 0.0 or one.has_meta("near") else 0.0; mi.visibility_range_begin = from; root.add_child(mi)
	return root


## Every other spray of leaves, half as big again.
static func thinner(m: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if p.size() % 4 != 0 or x.size() != p.size() / 4 * 6: return m
	var y := PackedInt32Array()
	for i in p.size() / 4:
		if i % 2: continue
		var c := (p[i * 4] + p[i * 4 + 1] + p[i * 4 + 2] + p[i * 4 + 3]) * 0.25; y.append_array(x.slice(i * 6, i * 6 + 6))
		for k in 4: p[i * 4 + k] = c + (p[i * 4 + k] - c) * 1.42
	a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_INDEX] = y; var n := ArrayMesh.new(); n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); for k in m.get_meta_list(): n.set_meta(k, m.get_meta(k))
	return n


## Bushes and round trees: the simplest of either, a few different ones, dealt out in turn.
static func bushes(to: Node, at: Array, mat: Material, sorts := 3) -> void: for i in sorts: many(to, bush(i), at.filter(func(q): return at.find(q) % sorts == i), mat, [], 90.0 if not made.is_empty() else 0.0)
static func trees(to: Node, at: Array, mat: Material, sorts := 3) -> void: for i in sorts: many(to, tree(i), at.filter(func(q): return at.find(q) % sorts == i), mat)


static func bush(which := 0) -> ArrayMesh:
	var p := Blocks.new(); p.cell = 0.0; p.lump(Vector3(0, 0.42, 0), Vector3(0.62, 0.55, 0.58), Color(0.42, 0.58, 0.24), LEAF, 0.16, 6, 9, 1 + which)
	for i in 7: var a := i * 2.4; p.lump(Vector3(cos(a) * 0.46, 0.55 + 0.25 * sin(i * 3.0), sin(a) * 0.44), Vector3(0.07, 0.07, 0.07), Color(0.98, 0.90, 0.92), PLAIN, 0.0, 4, 6)
	return p.mesh()


static func tree(which := 0) -> ArrayMesh:
	var p := Blocks.new(); p.cell = 0.0; p.post(Vector3.ZERO, Vector3(0.1, 2.4, 0), 0.17, Color(0.46, 0.36, 0.28), ROAD, 9, 0.11)
	for i in 6: var a := i * 1.7 + which; p.lump(Vector3(cos(a) * 0.95, 3.1 + 0.55 * sin(i * 2.1), sin(a) * 0.9), Vector3(1.25, 1.05, 1.2) * (0.85 + 0.2 * sin(i * 1.9)), Color(0.38, 0.55, 0.20).lerp(Color(0.52, 0.66, 0.28), 0.5 + 0.5 * sin(i * 2.7)), LEAF, 0.18, 7, 10, i)
	return p.mesh()
