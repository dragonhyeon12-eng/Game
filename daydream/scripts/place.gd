class_name Place
extends Node3D
## Somewhere you can be. Each stop is one of these: what's there, what there is to do, and what changes when you've rested.

var main                                # the Main that's showing it
var id := ""
var start := Vector3.ZERO
var start_yaw := 0.0
var bounds := Rect2(-500, -500, 1000, 1000)
var lowest := -8.0
var under := "stone"                    # what your steps sound like
var spots: Array = []                   # {at, r, say, act, when}: things to do. `at` where to look, `r` how near
var garden: Garden
var field: Field = null
var dusk := 0.0                         # where the light is, and where it's going
var dusk_to := 0.0
var dusk_time := 14.0
var finished := false                   # the way on is open
var can_sit := true                     # anywhere you like
var bed := -1                           # which kind of flower grows here most
var haze := Vector4(0.8, 0.85, 0.9, 0.0)
var tune := "theme"
var air := ""                           # what you hear
var film := {}                          # how the camera sees this place (Lens.like)
var beams := {}                         # how the sun gets in, and the air it lights (shaders/air.gdshaderinc)
var room := {}                          # what its shiny things show of it (shaders/around.gdshaderinc)
var sunny := Vector4(0, 1, 0, 0)        # out of doors: toward the sun, and how much the haze shines round it
var sunny_late := Vector4(0, 1, 0, 0)
var cloudy := 0.0                       # the shadows of clouds
var litter := {}                        # what lies about on the floors (scripts/litter.gd)
var _litter: Litter
var motes := {}                         # dust, or pollen: the values for shaders/motes.gdshader
var lamp := 0.0                         # the one in your hand (the third stage): how bright
var dark := 0.0                         # how much of a place's own light has gone
var vapour := {}                        # mist that lies about here (scripts/vapour.gd): body (how thick, up to what height, how soon it thins, how uneven), own (its colour, as light)...
var glows: Array = []                   # every soft light: it shines on what's round it
var waters: Array = []                  # water you can walk in or swim in
var polished: Array = []                # floors that show things, as water does
var mirrors := false                    # does that water show what's over it, exactly (scripts/upside.gd)?
var hands_light := {}                   # what falls on your hands here, if it's not as usual (scripts/hands.gd): above, below, key, to_key
var rain := 0.0                         # drops a second in the water round you
var _aim := Vector3.FORWARD
var _dust: MultiMesh
var _glow: MeshInstance3D


func build() -> void: pass
func tick(_delta: float) -> void: pass
func breathed(_n: int) -> void: pass


## The picture quality: how much of what's worked out as you look (sunbeams, reflections, relief) there is.
func like() -> void:
	var t := Keep.tier(); RenderingServer.global_shader_parameter_set("fine", float(t))
	if _litter: _litter.like()
	if _dust: _dust.visible_instance_count = [0, 90, 170, 300][t]


func carry(_w: Walker, _delta: float) -> bool: return false
func wade(_p: Vector3) -> float: return 0.0          # how deep the water is there, if you can walk in it and get under it


## The side of a pool. It's a wall: you stop at it. Facing it with your head out, a jump pulls you up over it.
const BODY := 0.32                       # how near the side you can get
var brink := false                       # at the side, and there's room to stand up there
var _climb_ := {}                          # climbing out: {from, to, t}
func climbing(w: Walker, delta: float) -> bool:
	if _climb_.is_empty(): return false
	_climb_.t += delta / 0.95; var t := minf(_climb_.t, 1.0); var a: Vector3 = _climb_.from; var b: Vector3 = _climb_.to; var up := smoothstep(0.0, 0.72, t); var over := smoothstep(0.38, 1.0, t)
	w.position = Vector3(lerpf(a.x, b.x, over), lerpf(a.y, b.y, up), lerpf(a.z, b.z, over)); w.velocity = Vector3.ZERO; w.sink = 0.0; brink = false
	if t >= 1.0: _climb_ = {}; w.in_water = false; main.sound.play("drip", -10.0)
	return true


## At the side, which is that way (`n`, level): can you get up there from `p`, and do you want to?
func side(w: Walker, p: Vector3, n: Vector3, top: float) -> void:
	brink = false
	if p.y < top - 1.75 or (Basis(Vector3.UP, w.yaw) * Vector3.FORWARD).dot(n) < 0.35: return
	var to := Vector3(p.x, 0.02, p.z) + n * (BODY + 0.36)
	if not bounds.has_point(Vector2(to.x, to.z)) or w.test_move(Transform3D(Basis.IDENTITY, to + Vector3.UP * 0.05), Vector3.UP * 0.02): return
	brink = true
	if not has_meta("told"): set_meta("told", true); main.ui.say("climb_touch" if main.touch.visible else "climb_keys", 4.0)
	if w._ask > 0.0: w._ask = 0.0; _climb_ = {"from": p, "to": to, "t": 0.0}; main.hands.reach("rail", Vector3(p.x, 0.02, p.z) + n * (BODY + 0.10), 0.85); main.sound.play("splash", -15.0, 1.15)


## Into the water: you float, with your chin just over it, and climb out at the side. `out`: how far a point is outside the water (below zero: in it).
var _float_t := 0.0
func swim(w: Walker, delta: float, top: float, out: Callable, say: String) -> bool:
	var p := w.position
	if not w.in_water:
		if out.call(p) > 0.0 or p.y > 0.05: return false           # (over it, in the middle of a jump)
		w.in_water = true; w.surface = top; w.sink = minf(w.velocity.y, 0.0); main.sound.play("splash", -9.0 if w.sink > -2.0 else -4.0); main.ui.say(say, 4.0)
	if climbing(w, delta): return true
	_float_t += delta; var was: float = out.call(p); p += Vector3(w.velocity.x, 0, w.velocity.z) * delta; w.velocity.y = 0.0; var n := Vector3.ZERO
	for k in 3:                          # (three times, for the corners)
		var d: float = out.call(p); if d <= -BODY - 0.03: break
		var g := Vector3(out.call(p + Vector3(0.02, 0, 0)) - out.call(p - Vector3(0.02, 0, 0)), 0, out.call(p + Vector3(0, 0, 0.02)) - out.call(p - Vector3(0, 0, 0.02))).normalized()
		if k == 0: n = g
		p -= g * maxf(0.0, d - maxf(-BODY, was - delta * 1.6))          # (stepping in, you drift clear of it; you don't jump)
	w.sink += ((top - 1.36 + sin(_float_t * 1.2) * 0.018 - p.y) * 9.0 - w.sink * 3.2) * delta; p.y = maxf(p.y + w.sink * delta, top - 2.45)
	w.position = p; brink = false
	if n != Vector3.ZERO: side(w, p, n, top)
	return true


func setup() -> void:
	garden = Garden.new(); garden.ground = _where; add_child(garden); Blocks.open("")
	build()
	RenderingServer.set_default_clear_color(Color(haze.x, haze.y, haze.z) if dark > 0.0 else Color(0.96, 0.89, 0.86)); RenderingServer.global_shader_parameter_set("haze", haze); RenderingServer.global_shader_parameter_set("dusk", dusk); RenderingServer.global_shader_parameter_set("cloudy", cloudy); RenderingServer.global_shader_parameter_set("sunny", sunny)
	_litter = Litter.begin(self)
	if not motes.is_empty(): _motes()
	RenderingServer.global_shader_parameter_set("thrown", Vector4.ZERO); _aim = -main.walker.cam.global_basis.z; RenderingServer.global_shader_parameter_set("torch", Vector4.ZERO); RenderingServer.global_shader_parameter_set("torch_way", Vector4(0, 0, -1, dark))
	share(self); like(); _harden(call("made_as") if has_method("made_as") else id)
	for b in Keep.beds.get(id, []): garden.ring(Vector3(b[0], b[1], b[2]), 0.25, 0.7 + 0.42 * float(b[3]), int(26 * float(b[3])), true, bed)


## Small things that would otherwise be walked through (tools/walls.gd finds them): boxes, [x0, y0, z0, x1, y1, z1].
func _harden(n: String) -> void:
	var file := "res://places/%s_hard.bin" % n
	if not FileAccess.file_exists(file): return
	var body := StaticBody3D.new(); add_child(body)
	for q in JSON.parse_string(FileAccess.get_file_as_string(file)): var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(q[3] - q[0], q[4] - q[1], q[5] - q[2]); c.shape = s; c.position = Vector3(q[3] + q[0], q[4] + q[1], q[5] + q[2]) * 0.5; body.add_child(c)


## What there is to do next, for somebody who hasn't found it: [its name in Words (`name`_a: a passing thought, `name`_b: a plainer one), where it is or null].
## Empty when there's nothing to say.
func next() -> Array: return []


## What you're here to do, in so many words: [its name in Words, how many are done, of how many] or [its name]. Said when you get here and whenever it
## changes, and always in the menu. (The first seven stops haven't any: there's nothing you have to do there.)
func goal() -> Array: return []
var _goal := []
var _arrived := 0.0
func _say_goal(delta: float) -> void:
	if main.mode != "play" or main.busy or main.walker.held: return
	_arrived += delta; var g := goal(); if g == _goal or _arrived < 4.5: return
	_goal = g; main.ui.goal(g)


var _stuck := ""                        # what they haven't found yet, for how long, and how near they've been to it
var _idle := 0.0
var _told := 0
var _nearest := 1e9
var _lamp: MeshInstance3D
const FIRST := 45.0                     # seconds of getting nowhere before the first nudge, then between the rest
const THEN := 40.0

## Never while you're sitting, and never while you're getting closer. A thought; later a plainer one; both times a soft light where it is.
func _nudge(delta: float) -> void:
	if main.mode != "play" or main.busy or main.walker.held: return
	var n := next(); var k: String = n[0] if n.size() > 0 else ""
	if k != _stuck: _stuck = k; _idle = 0.0; _told = 0; _nearest = 1e9
	if k == "" or main.walker.seat != null: return
	_idle += delta * (1.0 if goal().is_empty() else 1.7)          # (where there's something to find, they come sooner)
	if n[1] != null:
		var d: float = main.walker.position.distance_to(n[1])
		if d < _nearest - 2.5: _nearest = d; _idle = minf(_idle, FIRST * 0.35)
	if _idle < (FIRST if _told == 0 else THEN * (1.0 if _told < 3 else 2.0)) or main.ui._busy: return          # (never on the heels of something else that's being said)
	_idle = 0.0; _told += 1; main.ui.say(k + ("_a" if _told == 1 else "_b"))
	if n[1] != null: _show(n[1])


## A soft light there for a while, and one quiet note.
func _show(at: Vector3) -> void:
	main.sound.note(4, "bell", -19.0)
	if _lamp and is_instance_valid(_lamp): _lamp.queue_free()
	_lamp = glow(at, 0.01, Vector3(1.0, 0.84, 0.52), 0.0); var g := _lamp; var far: float = clampf(main.walker.position.distance_to(at) * 0.055, 0.0, 3.0); g.scale = Vector3.ONE * (0.8 + far)
	var w := create_tween(); w.tween_method(func(t: float): g.material_override.set_shader_parameter("strength", sin(t * PI) * (0.55 + 0.12 * sin(t * 25.0))), 0.0, 1.0, 9.0); w.tween_callback(g.queue_free)


## Your lamp: held low on the right, and a little behind where you look.
func _hold(delta: float) -> void:
	var c: Camera3D = main.walker.cam; var g := c.global_transform; var f := -g.basis.z; _aim = _aim.normalized().slerp(f.normalized(), 1.0 - exp(-delta * 9.0)).normalized() if _aim.dot(f) > -0.5 else f; var from := g * Vector3(0.24, -0.26, -0.05); var at := g.origin + _aim * 14.0; var d := (at - from).normalized()
	RenderingServer.global_shader_parameter_set("torch", Vector4(from.x, from.y, from.z, lamp)); RenderingServer.global_shader_parameter_set("torch_way", Vector4(d.x, d.y, d.z, dark))
	# some of it comes back up off water, if that's what it lands on
	var far := 16.0; var on := 0.0
	if lamp > 0.0 and d.y < -0.02:
		for w in waters:
			if not is_instance_valid(w) or not (w is MeshInstance3D) or not w.is_visible_in_tree(): continue
			var y: float = w.global_position.y; var t := (from.y - y) / -d.y; if t <= 0.05 or t >= far: continue
			var p := from + d * t; var box: AABB = w.global_transform * w.get_aabb(); if p.x < box.position.x or p.x > box.end.x or p.z < box.position.z or p.z > box.end.z: continue
			var q := PhysicsRayQueryParameters3D.create(from, p); q.exclude = [main.walker.get_rid()]
			if get_world_3d().direct_space_state.intersect_ray(q).is_empty(): far = t; _back_y = y; on = 0.16 + 0.60 * pow(1.0 + d.y, 2.0)
	_back_ = move_toward(_back_, on, delta * 2.5); RenderingServer.global_shader_parameter_set("thrown", Vector4(_back_y, _back_, 0, 0))
var _back_ := 0.0
var _back_y := 0.0


func _process(delta: float) -> void:
	if lamp > 0.0 or dark > 0.0: _hold(delta)
	_nudge(delta); _say_goal(delta)
	if not is_equal_approx(dusk, dusk_to):
		dusk = move_toward(dusk, dusk_to, delta / dusk_time); RenderingServer.global_shader_parameter_set("dusk", smoothstep(0.0, 1.0, dusk))
		if sunny_late.w > 0.0: RenderingServer.global_shader_parameter_set("sunny", sunny.lerp(sunny_late, smoothstep(0.0, 1.0, dusk)))
	if field: field.follow(main.walker.cam)
	tick(delta)


## Everything in here that knows about sunbeams and reflections is told the same things about them.
func share(n: Node) -> void:
	var m = n.material_override if n is GeometryInstance3D else null
	if m is ShaderMaterial:
		for from in [beams, room]: for k in from: if Kit.knows(m.shader, k) and m.get_shader_parameter(k) == null: m.set_shader_parameter(k, from[k])
	for c in n.get_children(): share(c)


## Specks in the air: one draw, all of it worked out on the graphics chip.
func _motes() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var q := QuadMesh.new(); _dust = MultiMesh.new()
	_dust.transform_format = MultiMesh.TRANSFORM_3D; _dust.use_custom_data = true; _dust.mesh = q; _dust.instance_count = 300
	for i in 300: _dust.set_instance_transform(i, Transform3D.IDENTITY); _dust.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = _dust; mi.custom_aabb = AABB(Vector3.ONE * -600, Vector3.ONE * 1200); mi.material_override = Kit.mat("motes", motes); mi.material_override.render_priority = 20; add_child(mi)


## The baked things in a model: `parts` = {node name: picture}; an evening picture's used if there is one (its name + `later`).
func model(file: String, parts: Dictionary, later := "", lift := 1.0, rich := 1.0) -> Dictionary:
	var s: Node3D = load("res://places/%s.glb" % file).instantiate(); add_child(s); var out := {}
	for n in parts:
		var mi: MeshInstance3D = s.find_child(n, true, false)
		if mi == null: push_warning("no %s in %s" % [n, file]); continue
		var two = Kit.pic(parts[n] + later) if later != "" else null
		mi.material_override = Kit.mat("baked", {"day": Kit.pic(parts[n]), "evening": two if two else Kit.pic(parts[n]), "two": 1.0 if two else 0.0, "grain": Kit.grain(), "lift": lift, "rich": rich}); _surface(mi.material_override, parts[n]); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; out[n] = mi
	_furnish(file, later != "", lift, rich); return out


## What stands about in there (tools/bake/kit.py: stand), if anything does.
var stood: Array[MeshInstance3D] = []
func _furnish(file: String, evening: bool, lift: float, rich: float) -> void:
	var all := {}; Real._stand(file, all); var coats := {}; stood = []
	for m: Mesh in all.get("d0", []):
		var g: String = m.get_meta("model")
		if not coats.has(g): coats[g] = Kit.mat("model", {"coat": Kit.pic("m_" + g), "relief": Kit.pic("m_%s_relief" % g), "grain": Kit.grain(), "lit": 1.0, "two": 1.0 if evening else 0.0, "lift": lift, "rich": rich})
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = coats[g]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = m.get_meta("near", 0.0); add_child(mi); stood.append(mi)


## One of the models by itself, to be moved about. What's falling on it: `light` (to_key, key, above, below...).
func thing(g: String, n: String, light := {}) -> MeshInstance3D:
	var s: Array = Real.shelf(g)[n]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = s[0]; a[Mesh.ARRAY_NORMAL] = s[1]; a[Mesh.ARRAY_TEX_UV] = s[2]; a[Mesh.ARRAY_INDEX] = s[3][0]; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = Kit.mat("model", {"coat": Kit.pic("m_" + g), "relief": Kit.pic("m_%s_relief" % g), "grain": Kit.grain()}.merged(light)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); return mi


## A bulb, a lens: a model that shines as much as it's told to (k: 0..1, in what colour).
func shining(n: String, big := 1.0) -> MeshInstance3D: var mi := thing("common", n, {"shine": 0.25}); mi.scale = Vector3.ONE * big; shine_on(mi, 0.0); return mi


func shine_on(mi: MeshInstance3D, k: float, c := Vector3(1.0, 0.86, 0.56), off := Vector3(0.42, 0.40, 0.42)) -> void:
	if mi.has_meta("k") and mi.get_meta("k") == [k, c]: return
	mi.set_meta("k", [k, c]); var m: ShaderMaterial = mi.material_override; m.set_shader_parameter("above", off.lerp(c * 2.6, k)); m.set_shader_parameter("below", (off * 0.75).lerp(c * 2.3, k)); m.set_shader_parameter("key", (off * 0.7).lerp(c * 0.7, k))


func _surface(m: ShaderMaterial, n: String) -> void:
	var s = Kit.pic(n + "_surf")
	if s: m.set_shader_parameter("surf", s); m.set_shader_parameter("relief", Kit.relief()); m.set_shader_parameter("shiny", 1.0)


func sky(values: Dictionary) -> MeshInstance3D:
	var m := SphereMesh.new(); m.radius = 900; m.height = 1800; m.radial_segments = 32; m.rings = 16
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = Kit.mat("sky", values); mi.material_override.render_priority = 100; mi.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000); add_child(mi)
	return mi


func cloud(n: int, at: Vector3, wide: float, day := Vector3.ONE, evening := Vector3(0.8, 0.6, 0.7), thick := 1.0) -> void:
	var q := QuadMesh.new(); q.size = Vector2(wide, wide * 0.625); var mi := MeshInstance3D.new(); mi.mesh = q
	mi.material_override = Kit.mat("cloud", {"picture": Kit.pic("cloud_%d" % n), "tint": day, "tint2": evening, "thick": thick}); mi.material_override.render_priority = -50; add_child(mi)
	mi.look_at_from_position(at, Vector3(0, at.y * 0.5, 0), Vector3.UP, true)


func glow(at: Vector3, size: float, colour: Vector3, strength: float, flicker := 0.0) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2.ONE; var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = Kit.mat("glow", {"colour": colour, "strength": strength, "flicker": flicker}); mi.position = at; mi.scale = Vector3.ONE * size; add_child(mi); glows.append(mi)
	return mi


## The same round a lamp whose light on the walls was worked out beforehand: only the air's told about it.
func _baked_glow(at: Vector3, size: float, colour: Vector3, strength: float) -> MeshInstance3D: var g := glow(at, size, colour, strength); g.set_meta("baked", true); return g


## How much the lamp that was there when this place was made is on, just now.
func lamp_on(_at: Vector3) -> float: return 1.0


func prop(n: String, tint := Vector3.ONE, tint2 := Vector3.ONE, file := "props") -> MeshInstance3D:
	var s: Node3D = load("res://places/%s.glb" % file).instantiate(); var mi: MeshInstance3D = s.find_child(n, true, false); mi.get_parent().remove_child(mi); mi.owner = null; s.free()
	mi.material_override = Kit.mat("prop", {"day": Kit.pic("prop_" + n), "tint": tint, "tint2": tint2}); mi.transform = Transform3D.IDENTITY; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	return mi


func spot(at: Vector3, r: float, say, act: Callable, when := Callable()) -> Dictionary:
	var s := {"at": at, "r": r, "say": say, "act": act, "when": when}; spots.append(s); return s


## Somewhere to sit: your eyes at `eye`, facing `face`; `foot` is where you stand up to (and where the flowers come from).
func seat(eye: Vector3, face: float, foot: Vector3, r := 1.5, pitch := -0.04) -> void:
	var s := {"eye": eye, "yaw": face, "stand": foot, "foot": foot, "pitch": pitch}
	spot(eye + Vector3(0, -0.35, 0), r, "sit", func(): main.sit(s))


## The yellow door. Shut until you've done what there is to do here.
func door(at: Vector3, face: float) -> void:
	var out := Vector3(sin(face), 0, cos(face))
	_glow = glow(at + Vector3(0, 0.1, 0) + out * 0.12, 0.01, Vector3(1.0, 0.86, 0.55), 0.55)
	spot(at, 1.9, func(): return Words.t("door_train" if Keep.unlisted() else "door_out"), func(): main.home(), func(): return finished)


## That was what there was to do. The door's open; you can stay as long as you like.
func finish() -> void:
	if finished: return
	finished = true; main.visited(id)
	if _glow: create_tween().tween_property(_glow, "scale", Vector3(2.4, 3.0, 1.0), 5.0).set_trans(Tween.TRANS_SINE)


## Where a plant could stand near `p`, or null: on the floor, not on the furniture, not under it.
func _where(p: Vector3) -> Variant:
	if field: return Vector3(p.x, field.height(p.x, p.z), p.z) if field.height(p.x, p.z) > -0.1 and allowed(p) else null
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.1, 0), p - Vector3(0, 0.5, 0)); q.exclude = [main.walker.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < 0.9 or absf(hit.position.y - p.y) > 0.12 or not allowed(p): return null
	return hit.position


func allowed(_p: Vector3) -> bool: return true
func foot_of(p: Vector3) -> Vector3: return p
