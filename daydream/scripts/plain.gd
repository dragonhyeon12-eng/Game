class_name Plain
extends Place
## What the places made of plain shapes share: the shapes, writing, pictures, water, fog, things that grow, and being let back in where you left off.

const GREEN := [Color(0.20, 0.31, 0.09), Color(0.62, 0.78, 0.27)]
var b := Blocks.new()
var look: ShaderMaterial
var around: Array = []                  # where the picture for reflections was taken, and the walls it's bent to fit
var shaded := Vector4(0, 0, 0, 0)       # out of doors: the ground whose light's been worked out (x0, z0, 1 / width, 1 / depth), from above
var shade_out := Vector3.ONE            # and how light it is anywhere else
var clean: ShaderMaterial              # the same, for what nothing's grown on: machines, trains, anything that moves
var _texts: Array = []                  # [Label3D, its name in Words]


## The light here: `values` for shaders/block.gdshader.
func light(values: Dictionary) -> void:
	var n := made_as(); Blocks.open(n); look = Kit.mat("block", {"grain": Kit.grain(), "caustic": Kit.caustic(), "stuff": Real.stuff("stuff"), "stuff_relief": Real.stuff("stuff_relief")}.merged(values, true)); clean = look
	if not Blocks.made.is_empty(): _lighten(look, n)
	if values.get("moss", 0.0) > 0.0: clean = Kit.twin(look); clean.set_shader_parameter("moss", 0.0)


## Which switch a lamp's on: the same question shaders/block.gdshader asks (own_light).
func lamp_on(at: Vector3) -> float:
	if look == null: return 1.0
	var two = look.get_shader_parameter("lots_on"); if two == null or two < 0.5: return 1.0
	var a = look.get_shader_parameter("on2"); var c = look.get_shader_parameter("on3"); var on := [a.x, a.y, a.z, c.x, c.y, c.z] if a != null and c != null else [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]; var l = look.get_shader_parameter("lots"); var g := 1.0
	for i in l.size(): var q: Vector4 = l[i]; if at.x > q.x and at.x < q.z and at.z > q.y and at.z < q.w: g = on[i]
	return g


## What the real thing's files are called.
func made_as() -> String: return id


## How the leaves are here, if it's not as usual. (Before light().)
var leafy := {}

## The light that was worked out for this place, and what shiny things show of it.
## `around`: the middle of the room the picture for reflections was taken in, then its walls.
func _lighten(m: ShaderMaterial, n: String) -> void:
	for k in {"light": "_light", "lean": "_lean", "light2": "_light2", "light3": "_light3"}: var t := Kit.pic(n + {"light": "_light", "lean": "_lean", "light2": "_light2", "light3": "_light3"}[k]); if t: m.set_shader_parameter(k, t)
	m.set_shader_parameter("lit", 1.0); m.set_shader_parameter("shine", 0.0)
	if m != look: m.set_shader_parameter("shine", look.get_shader_parameter("shine")); return
	var leaf := {"leaves": Kit.pic("leaves"), "stuff": Real.stuff("stuff"), "stuff_relief": Real.stuff("stuff_relief"), "grain": Kit.grain(), "light": Kit.pic(n + "_light"), "lit": 1.0}
	for k in ["to_key", "key", "above", "outside", "bright", "shaft", "many"]: if look.get_shader_parameter(k) != null: leaf[k] = look.get_shader_parameter(k)
	Blocks.leaves = Kit.mat("foliage", leaf.merged(leafy, true))
	if Kit.pic(n + "_shade"): m.set_shader_parameter("from_above", Kit.pic(n + "_shade")); m.set_shader_parameter("shade_at", shaded); m.set_shader_parameter("shade_out", shade_out)
	Blocks.glass = Kit.mat("pane", {"grain": Kit.grain(), "shine": 0.0}); Blocks.glass.render_priority = 3
	if around.size() == 3 and Kit.pic(n + "_pano0"):
		for q: ShaderMaterial in [m, Blocks.glass]: q.set_shader_parameter("around", Kit.pic(n + "_pano0")); q.set_shader_parameter("around2", Kit.pic(n + "_pano0")); q.set_shader_parameter("taken_at", around[0]); q.set_shader_parameter("room_min", around[1]); q.set_shader_parameter("room_max", around[2]); q.set_shader_parameter("shine", 1.0)
	if Blocks.made.has("solids"):          # what's been added that can be walked into
		var body := StaticBody3D.new(); add_child(body)
		for q in Blocks.made.solids: var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(q[3] - q[0], q[4] - q[1], q[5] - q[2]); c.shape = s; c.position = Vector3(q[3] + q[0], q[4] + q[1], q[5] + q[2]) * 0.5; body.add_child(c)


func setup() -> void:
	super()
	# (where you last sat and grew flowers is where you start again)
	var beds: Array = Keep.beds.get(id, [])
	if (id in Keep.DEEP or id in Keep.NIGHT) and not id in Keep.done and not beds.is_empty() and Keep.part.has(id): var l: Array = beds[-1]; start = Vector3(l[0], l[1] + 0.03, l[2])


## Told again about the sunbeams and the reflections, when they've changed: you're in another hall.
var _told_of: Array = []
func tell(n: Node, values: Dictionary) -> void:
	if _told_of.is_empty(): _gather(n)
	for m: ShaderMaterial in _told_of: for k in values: if Kit.knows(m.shader, k): m.set_shader_parameter(k, values[k])


func _gather(n: Node) -> void:
	var m = n.material_override if n is GeometryInstance3D else null
	if m is ShaderMaterial and not m in _told_of and (Kit.knows(m.shader, "open_at") or Kit.knows(m.shader, "room_min")): _told_of.append(m)
	for c in n.get_children(): _gather(c)


## What's been done here so far, kept in case you leave in the middle.
func note(k: String, v) -> void: Keep.part.get_or_add(id, {})[k] = v; Keep.save()
func noted(k: String, or_else) -> Variant: return Keep.part.get(id, {}).get(k, or_else)


func finish() -> void: Keep.part.erase(id); super()


func label(at: Vector3, turn: float, s: String, high: float, c := Color(0.20, 0.17, 0.20), wide := 0.0, key := "") -> Label3D:
	var l := Label3D.new(); l.font = main.ui.font; l.font_size = 64; l.pixel_size = high / 64.0; l.modulate = c; l.outline_size = 0; l.double_sided = false; l.shaded = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; l.position = at; l.rotation.y = turn; l.text = s if key == "" else Words.t(key); l.line_spacing = -12.0; add_child(l)
	if wide > 0.0: l.set_meta("wide", wide); l.set_meta("high", high); _fit(l)
	if key != "": _texts.append([l, key])
	return l


func _fit(l: Label3D) -> void:
	var w := 1.0
	for s in l.text.split("\n"): w = maxf(w, main.ui.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	l.pixel_size = minf(l.get_meta("high") / 64.0, l.get_meta("wide") / w)


func words() -> void:
	for t in _texts:
		t[0].text = Words.t(t[1])
		if t[0].has_meta("wide"): _fit(t[0])


## A picture on a wall: one of the cards in the train (0..7), from `sheet`.
func picture(at: Vector3, turn: float, high: float, which: int, sheet := "train_cards", frame := true) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(high * 336.0 / 256.0, high); var mi := MeshInstance3D.new(); mi.mesh = q; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = Kit.pic(sheet) if Kit.pic(sheet) else Kit.pic("train_cards"); m.uv1_scale = Vector3(0.25, 0.5, 1); m.uv1_offset = Vector3((which % 4) * 0.25, (which / 4) * 0.5, 0); m.albedo_color = Color(0.94, 0.94, 0.94); mi.material_override = m; mi.position = at; mi.rotation.y = turn; add_child(mi)
	if frame: var was := b.here; b.here = Transform3D(Basis(Vector3.UP, turn), at); b.put("frame", Vector3(0, 0, -0.022), 0.0, Color.WHITE, Vector2.ZERO, Vector3(high / 1.5, high / 1.5, 1.0)); b.here = was
	return mi


## Light through a crack: a tall soft sheet.
func ray(at: Vector3, turn: float, wide: float, high: float, strength := 0.35, c := Vector3(1.0, 0.97, 0.88), lean := 0.25) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(wide, high); var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = Kit.mat("mist", {"grain": Kit.grain(), "ray": 1.0, "colour": c, "strength": strength}); mi.position = at; mi.rotation = Vector3(0, turn, lean); mi.material_override.render_priority = 10; add_child(mi); return mi


func mist(at: Vector3, turn: float, size: Vector2, strength := 0.6, c := Vector3(0.90, 0.90, 0.94)) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = size; var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = Kit.mat("mist", {"grain": Kit.grain(), "colour": c, "strength": strength}); mi.position = at; mi.rotation.y = turn; mi.material_override.render_priority = 8; add_child(mi); return mi


func pond(x0: float, x1: float, z0: float, z1: float, y: float, values := {}) -> MeshInstance3D:
	var pm := PlaneMesh.new(); pm.size = Vector2(x1 - x0, z1 - z0); var mi := MeshInstance3D.new(); mi.mesh = pm; mi.position = Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5); var pano := Kit.pic(made_as() + "_pano0"); var shows := {"mirrored": 1.0, "around": pano, "around2": pano, "taken_at": around[0], "room_min": around[1], "room_max": around[2]} if pano and around.size() == 3 else {}
	mi.material_override = Kit.mat("pond", {"ripples": Kit.ripples(), "caustic": Kit.caustic(), "grain": Kit.grain()}.merged(shows).merged(values, true)); mi.material_override.render_priority = 2; add_child(mi); waters.append(mi); return mi


## Grass and flowers, there to begin with. `where`: [the middle of a patch, half its size (across, along)]; `per`: how many to a square metre;
## `flowers`: how many of them are; `big`: how tall.
func sow(where: Array, per: float, flowers: float, seed_ := 1, big := 1.0, to: Node = null, shade := Color(0.98, 0.97, 0.95), tall := 1.0) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_; var kinds := Kit.kinds(); var sorts := [[Kit.tuft(6, 0.26, 0.06, 0.013, 2, 77, GREEN), [Color(1, 1, 1), Color(1.06, 1.0, 0.86), Color(0.90, 0.98, 0.92)]]] + kinds; var bits := {}
	for w in where:
		var c: Vector3 = w[0]; var h: Vector2 = w[1]; var n := h.x * h.y * 4.0 * per; var many := int(n) + (1 if rng.randf() < n - int(n) else 0)
		for i in many:
			var p := c + Vector3(rng.randf_range(-h.x, h.x), 0, rng.randf_range(-h.y, h.y)); var k: int = 0 if rng.randf() > flowers else 1 + [0, 0, 0, 0, 1, 1, 2, 2, 3, 4][rng.randi() % 10]; var key := Vector3i(int(floorf(p.x / 13.0)), k, int(floorf(p.z / 13.0)))
			var s := rng.randf_range(0.65, 1.25) * big; var col: Color = sorts[k][1][rng.randi() % sorts[k][1].size()]
			if not bits.has(key): bits[key] = []
			bits[key].append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * tall, s)), p), col])
	for key in bits:
		var l: Array = bits[key]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = sorts[key.y][0]; mm.instance_count = l.size()
		for i in l.size(): var g := rng.randf_range(0.88, 1.0); mm.set_instance_transform(i, l[i][0]); mm.set_instance_color(i, Color(shade.r * g, shade.g * g, shade.b * g, 0.9 if key.y == 0 else 1.0)); mm.set_instance_custom_data(i, Color(l[i][1].r, l[i][1].g, l[i][1].b, -10.0))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Kit.mat("sprout", {"wind": 1.0, "now": 0.0}); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (to if to else self).add_child(mi); _sown.append(mi)
	_thin()


## How far off they still stand, by the quality of the picture (further away they've sunk into the ground, a little at a time, and aren't drawn).
var _sown: Array = []
func _thin() -> void:
	var far: float = [22.0, 32.0, 0.0, 0.0][Keep.tier()]
	for mi in _sown: if is_instance_valid(mi): mi.visibility_range_end = far + 11.0 if far > 0.0 else 0.0; mi.material_override.set_shader_parameter("ends", far)


func like() -> void: super(); _thin()


## A bird that belongs here: sitting, or going somewhere.
func bird(at: Vector3, turn := 0.0, size := 1.0) -> MeshInstance3D: var n := prop("bird"); n.position = at; n.rotation.y = turn; n.scale = Vector3.ONE * size; return n


## One part that moves, made of its own shapes. `make` gets the Blocks to put them in.
func part(make: Callable, hard := false, to: Node = null) -> Node3D:
	var g := Node3D.new(); (to if to else self).add_child(g); var p := Blocks.new(); p.cell = 0.0; p.solid = hard; make.call(p); p.done(g, clean); return g


## Something hard that goes where `n` goes.
func moves(n: Node3D, size: Vector3, at: Vector3) -> AnimatableBody3D:
	var a := AnimatableBody3D.new(); a.sync_to_physics = false; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; c.position = at; a.add_child(c); n.add_child(a); return a


## A flat bit of floor at `y`.
func flat(x0: float, x1: float, za: float, zb: float, y: float, c: Color, kind: int) -> void:
	var a := minf(za, zb); var e := maxf(za, zb); b.quad(Vector3(x0, y, e), Vector3(x1, y, e), Vector3(x1, y, a), Vector3(x0, y, a), c, kind, 1.0, 1.0, [Vector2(x0, e), Vector2(x1, e), Vector2(x1, a), Vector2(x0, a)])


## To the platform, when somebody walks far enough into the way out.
func leave() -> void: if not main.busy: main.ride("station")


## Where the train lets you off in the open: a small platform with a bench and a sign, its steps to the east. `o`: the middle of it.
func halt(o: Vector3, key: String, back := 60.0, on := 60.0) -> void:
	var was := b.here; b.here = Transform3D(Basis.IDENTITY, o + Vector3(10, 0, 0.5)); var white := Color(0.96, 0.95, 0.93); var green := Color(0.52, 0.72, 0.70); var steel := Color(0.45, 0.46, 0.47)
	b.span(Vector3(-14.0, 0, -4.4), Vector3(-6.0, 0.28, 3.4), Color(0.88, 0.86, 0.82), Blocks.SLAB); b.stairs(Vector3(-5.3, 0, -0.5), Vector3(-6.0, 0.28, -0.5), 4.0, Color(0.84, 0.82, 0.78), Blocks.SLAB, 0.14)
	for s in [-0.72, 0.72]: b.span(Vector3(-16.4 + s, 0.02, -back), Vector3(-16.33 + s, 0.14, on), Color(0.62, 0.60, 0.60), Blocks.METAL, false)
	for i in 60: if i - 30 > -back and i - 30 < on: b.box(Vector3(-16.36, 0.02, -30 + i * 1.0), Vector3(2.3, 0.10, 0.26), Color(0.50, 0.42, 0.36), Blocks.BOARD, 0.0, false, "xXYzZ")
	for z in [-4.2, 3.2]:
		for x in [-12.6, -10.5, -8.4]: b.put("halt_fence", Vector3(x, 0.28, z))
		b.bar(Vector3(-14, 0, z - 0.1), Vector3(-6.0, 1.3, z + 0.1))
	for x in [-11.5, -8.6]: b.post(Vector3(x, 0.28, 2.4), Vector3(x, 2.75, 2.4), 0.06, green, Blocks.PLAIN, 10)
	b.box(Vector3(-10.05, 2.82, 2.0), Vector3(4.4, 0.10, 2.2), green, Blocks.PLANK, 0.0, false); b.put("halt_seat", Vector3(-10.05, 0.28, 2.6)); b.bar(Vector3(-11.0, 0.28, 2.38), Vector3(-9.1, 0.75, 2.82))
	b.put("halt_sign", Vector3(-7.4, 0.28, -3.6), 0.6)
	b.here = was; var c := o + Vector3(10, 0, 0.5); seat(c + Vector3(-10.05, 1.42, 2.5), -0.6, c + Vector3(-9.6, 0.30, 1.7), 1.6, 0.10)
	label(c + Vector3(-7.4, 1.92, -3.6) + Vector3(sin(0.6), 0, cos(0.6)) * 0.045, 0.6, "", 0.24, Color(0.24, 0.18, 0.22), 1.7, key)
