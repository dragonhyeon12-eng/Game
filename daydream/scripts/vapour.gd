class_name Vapour
extends Node
## The air, and what moves in the water. Mist you can walk through, lit by whatever shines near it (shaders/vapour.gdshader): sixteen sheets of it going
## away from you, drawn small, which every surface here then looks itself up in (in_air in shaders/common.gdshaderinc). The rings your steps make in
## shallow water go in a corner of the same picture. And the small lights nobody worked out beforehand, for the surfaces round them.

const RINGS := 24
const LAMPS := 12
var main
var lens
var _a: SubViewport                     # how thick it is, and how light, bit by bit
var _b: SubViewport                     # the same, added up; and the water
var _rings: Array = []                  # [x, z, how long ago, how hard]
var _lamps: Array = []                  # what was found shining when this place was made: [where, which way, light, how big] (tools/bake/embers.py)
var _near: Array = []
var _small: Array = []
var _look := 0.0
var _last := Vector3.ZERO
var _went := 0.0
var _place = null
var _drop := 0.0


func _view(s: Vector2i, sh: String) -> SubViewport:
	var v: SubViewport = lens._view(s, sh); v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_DISABLED; return v          # (or there'd be no room for how much you see through it)


func begin(l, inside: Node) -> void:
	lens = l; main = l.main; _b = _view(Vector2i(512, 512), "vapour_sum"); _a = _view(Vector2i(512, 320), "vapour"); _b.add_child(_a); inside.add_child(_b); lens._say(_b, "from", _a); lens._say(_a, "grain", Kit.grain())
	RenderingServer.global_shader_parameter_set("air_map", _b.get_texture())


func _off() -> void:
	for k in ["air_on", "wake_at"]: RenderingServer.global_shader_parameter_set(k, Vector4(0, 1, 1, 0))
	RenderingServer.global_shader_parameter_set("embers", 0.0)


func _exit_tree() -> void: _off()


## Somewhere new.
func arrive(p) -> void:
	_place = p; _rings.clear(); _near.clear(); _small.clear(); _look = 0.0; _lamps.clear(); _last = main.walker.position; var file := "res://places/%s_embers.bin" % (p.made_as() if p.has_method("made_as") else p.id)
	if FileAccess.file_exists(file):
		for q in JSON.parse_string(FileAccess.get_file_as_string(file)): _lamps.append([Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), Vector3(q[6], q[7], q[8]), float(q[9])])
	var m: Dictionary = p.vapour; var own: Vector3 = m.get("own", _opened(Vector3(p.haze.x, p.haze.y, p.haze.z)))
	var v := {"body": m.get("body", Vector4(0.0, 0.5, 1.5, 0.7)), "floor_": m.get("floor", 0.0), "own": own, "drift": m.get("drift", Vector3(0.10, 0.0, 0.05)), "sheets": Vector4(m.get("near", 0.6), m.get("per", 2.4), 0, 0)}
	var made: String = p.made_as() if p.has_method("made_as") else p.id; var lit := Kit.pic(made + "_air") if ResourceLoader.exists("res://places/%s_air.png" % made) else null; v["floor_at"] = Vector4.ZERO
	if lit: var of: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://places/floors.bin"))[made]; var n: int = of.storeys.size(); var one: float = of.at[2] * 8.0; v["by_floor"] = lit; v["floors"] = float(n); v["floor_at"] = Vector4(of.at[0], of.at[1], 1.0 / (lit.get_width() * one), n / (lit.get_height() * one)); v["storeys"] = Vector3(of.storeys[0], of.storeys[1] if n > 1 else 900.0, of.storeys[2] if n > 2 else 900.0)
	for k in v: lens._say(_a, k, v[k])
	like()


static func _opened(c: Vector3) -> Vector3: c = c.min(Vector3.ONE) * c.min(Vector3.ONE); return c / (Vector3.ONE - c * 0.86)


func like() -> void:
	var w: int = [256, 256, 512, 512][Keep.tier()]
	if _b.size.x != w: _b.size = Vector2i(w, w); _a.size = Vector2i(w, w * 5 / 8)


func misty() -> bool: return _place != null and not _place.vapour.is_empty() and Keep.tier() > Lens.LOW


## A ring in the water there. `hard`: 1 is a step.
func ring(at: Vector3, hard := 1.0) -> void:
	if Keep.tier() == Lens.LOW: return
	if _rings.size() >= RINGS: _rings.pop_front()
	_rings.append([at.x, at.z, 0.0, hard])


## How deep the water is you're standing in (0: you aren't).
func depth_at(p: Vector3) -> float:
	if _place == null: return 0.0
	for w in _place.waters:
		if not is_instance_valid(w) or not w.visible: continue
		var o: Vector3 = w.global_transform.affine_inverse() * p; var box: AABB = w.mesh.get_aabb()
		if o.x < box.position.x or o.x > box.end.x or o.z < box.position.z or o.z > box.end.z or o.y > 0.06 or o.y < -2.4: continue
		var s = w.material_override.get_shader_parameter("shore") if w.material_override is ShaderMaterial else null
		if s is Vector4 and (s.w == 1.0 and (p.x - s.x) * s.y < 1.2 or s.w == 2.0 and Vector2(o.x / box.size.x, o.z / box.size.z).length() > 0.34): continue
		return maxf(-o.y, 0.01)
	return 0.0


func stepped(hard := 1.0) -> bool:
	var d := depth_at(main.walker.position)
	if d <= 0.0 or main.walker.in_water: return false
	ring(main.walker.position + Basis(Vector3.UP, main.walker.yaw) * Vector3(randf_range(-0.14, 0.14), 0, -0.12), hard * (0.9 + 0.5 * main.walker.running)); return true


func _process(delta: float) -> void:
	if _place == null or not is_instance_valid(_place): return
	var c: Camera3D = lens.cam; var eye := c.global_position; var t := Keep.tier()
	# ---- what shines near here
	_look -= delta
	if _look <= 0.0: _look = 0.25; _choose(eye)
	var at := PackedVector4Array(); var of := PackedVector4Array(); at.resize(4); of.resize(4); var n := 0
	for g in _small:
		if not is_instance_valid(g): continue
		var l := _light_of(g); if l == Vector3.ZERO: continue
		var p: Vector3 = g.global_position; at[n] = Vector4(p.x, p.y, p.z, g.get_meta("reach", clampf(g.scale.x * 2.6 + 1.2, 1.4, 9.0))); of[n] = Vector4(l.x, l.y, l.z, 0); n += 1
		if n == 4: break
	RenderingServer.global_shader_parameter_set("embers", float(n)); if n > 0: RenderingServer.global_shader_parameter_set("ember_at", Projection(at[0], at[1], at[2], at[3])); RenderingServer.global_shader_parameter_set("ember_c", Projection(of[0], of[1], of[2], of[3]))
	# ---- the water
	_stir(delta)
	# ---- the mist
	var fog := misty()
	if fog:
		var up := tan(deg_to_rad(c.fov) * 0.5); var wide: float = up * lens.eye.size.x / lens.eye.size.y; var b := c.global_basis.orthonormalized(); var x := b.x * wide; var y := b.y * up; var z := -b.z
		var tr = _place.get("train"); if tr is Node3D: lens._say(_a, "dry_at", tr.global_position + Vector3(0, 1.12, 0)); lens._say(_a, "dry_half", Vector3(_place.PITCH + 7.85, 1.20, 1.36))
		lens._say(_a, "sunk", _place.vapour.get("sunk", 0.0) if main.walker.in_water and eye.y < main.walker.surface - 0.03 else 0.0); lens._say(_a, "eye", eye); lens._say(_a, "look", Projection(Vector4(x.x, x.y, x.z, 0), Vector4(y.x, y.y, y.z, 0), Vector4(z.x, z.y, z.z, 0), Vector4(0, 0, 0, 1))); x = b.x / wide; y = b.y / up
		RenderingServer.global_shader_parameter_set("air_eye", Projection(Vector4(x.x, x.y, x.z, 0), Vector4(y.x, y.y, y.z, 0), Vector4(z.x, z.y, z.z, 0), Vector4(0, 0, 0, 1)))
		var lp: Array = []; var lc: Array = []; var gain: float = _place.vapour.get("lamps", 1.0)
		for l in _near:
			var col: Vector3; var p: Vector3; var down := 0.0
			if l is Array: var on: float = _place.lamp_on(l[0]); col = l[2] * (minf(l[3], 3.0) * 0.055 * on); p = l[0]; down = 1.0 if l[1].y < -0.35 else 0.0
			elif is_instance_valid(l): col = _light_of(l) * 1.5; p = l.global_position
			if col.x + col.y + col.z < 0.003: continue
			lp.append(Vector4(p.x, p.y, p.z, 12.0)); lc.append(Vector4(col.x * gain, col.y * gain, col.z * gain, down))
			if lp.size() == LAMPS: break
		lens._say(_a, "lamps", lp.size()); if not lp.is_empty(): lens._say(_a, "lamp_at", lp); lens._say(_a, "lamp_c", lc)
		RenderingServer.global_shader_parameter_set("air_on", Vector4(1.0, _place.vapour.get("near", 0.6), _place.vapour.get("per", 2.4), 1.0 / _b.size.x))
	else: RenderingServer.global_shader_parameter_set("air_on", Vector4(0, 1, 1, 0))
	lens._say(_b, "some", 1.0 if fog else 0.0); _a.render_target_update_mode = SubViewport.UPDATE_ALWAYS if fog else SubViewport.UPDATE_DISABLED; _b.render_target_update_mode = SubViewport.UPDATE_ALWAYS if fog or not _rings.is_empty() else SubViewport.UPDATE_DISABLED


## The light a glow gives: the size it is, and how strong just now.
func _light_of(g: MeshInstance3D) -> Vector3:
	if not g.is_visible_in_tree(): return Vector3.ZERO
	var m: ShaderMaterial = g.material_override; var s: float = m.get_shader_parameter("strength"); if s < 0.02: return Vector3.ZERO
	var c: Vector3 = m.get_shader_parameter("colour"); var f = m.get_shader_parameter("flicker"); var t := Time.get_ticks_msec() * 0.001; var p := g.global_position
	return c * c * (s * clampf(g.scale.x, 0.15, 3.0) * float(g.get_meta("gives", 0.32)) * (1.0 + (f if f else 0.0) * 0.18 * (sin(t * 9.0 + p.z * 7.0) + sin(t * 14.3 + p.x * 5.0) * 0.6)))


func _choose(eye: Vector3) -> void:
	_small.clear(); _near.clear(); var all: Array = []
	for g in _place.glows:
		if not is_instance_valid(g): continue
		var d: float = eye.distance_to(g.global_position); if d > 40.0: continue
		all.append([d, g]); if d < 16.0 and not g.has_meta("baked"): _small.append([d, g])
	_small.sort_custom(func(a, b): return a[0] < b[0]); _small = _small.map(func(q): return q[1])
	if misty():
		for l in _lamps: var d := eye.distance_to(l[0]); if d < 40.0: all.append([d / sqrt(minf(l[3], 3.0) + 0.02), l])
		all.sort_custom(func(a, b): return a[0] < b[0]); _near = all.slice(0, LAMPS * 2).map(func(q): return q[1])


func _stir(delta: float) -> void:
	var w: Walker = main.walker; var p := w.position; var go := Vector2(p.x - _last.x, p.z - _last.z).length(); _last = p
	if go < 1.0: _went += go          # (not when you've been put somewhere else)
	if _went > (0.55 if w.in_water else 0.34):
		_went = 0.0; if w.in_water: ring(p, 0.55 + 0.5 * w.running)
		elif depth_at(p) > 0.03: ring(p, 0.22)
	if _place.rain > 0.0:
		_drop += delta * _place.rain
		while _drop > 1.0: _drop -= 1.0; ring(p + Vector3(randf_range(-5.0, 5.0), 0, randf_range(-5.0, 5.0)), randf_range(0.10, 0.30))
	for r in _rings: r[2] += delta
	while not _rings.is_empty() and _rings[0][2] > 4.5: _rings.pop_front()
	if _rings.is_empty(): RenderingServer.global_shader_parameter_set("wake_at", Vector4(0, 0, 1, 0)); return
	const WIDE := 8.0; var x := snappedf(p.x - WIDE * 0.5, WIDE / 192.0); var z := snappedf(p.z - WIDE * 0.5, WIDE / 192.0); RenderingServer.global_shader_parameter_set("wake_at", Vector4(x, z, 1.0 / WIDE, 1.0))
	lens._say(_b, "around_", Vector4(x, z, WIDE, 0)); lens._say(_b, "many", _rings.size()); lens._say(_b, "rings", _rings.map(func(r): return Vector4(r[0], r[1], r[2], r[3])))
