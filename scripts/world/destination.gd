class_name DestinationZone
extends Zone
## THE DESTINATION - the end of the dream. An endless black, a floor like still black water, and far off an altar
## of light: white steps in rings, glass monoliths, floating slabs, and at the top a tall doorway full of light
## you can't see into. Around it, dozens of glass spheres, each with a world you've been through inside it, all
## strung together and to the altar with threads of light. Above and behind it all, something that bends light.
## Walk up to the door, and choose: FORGET, or REMEMBER (scripts/world/endings.gd).

const START := Vector3(0, 0.05, 58.0)
const STEPS := 6
const STEP_H := 0.3
const TOP_Y := 1.8
const DOOR_W := 2.4
const DOOR_H := 5.2
const HOLE := Vector3(0, 74, -160)
## In the order you lived them. [memory image, the thought when you look into it]
const JOURNEY := [
	["bedroom", "My room. Three in the morning. That's where it started."],
	["city", "The summer city. I was happy there. For a minute, I was happy."],
	["remember", "The park. I've been there before. Before all of this."],
	["maze", "Yellow rooms. Wet carpet. The hum that never stopped."],
	["deep", "The pool, and under it, the sea. All the way down."],
	["seabed", "It went over me and it didn't come down. Not quite."],
	["abyss", "The dark at the bottom of everything. I walked across it."],
	["rest", "The quiet room. The only place nothing followed me in."],
	["compression", "Smaller every time I looked away."],
	["tenement", "Floor four. Floor four. Floor four."],
	["above", "Up there in the wind. I didn't look down. I didn't."],
	["blackout", "Larkspur Lane. Keep to the lights."],
	["stilllife", "They only ever moved when I wasn't looking."],
	["openspace", "All that grass, all that sky. And I couldn't breathe."],
	["pattern", "Don't think about it. Don't think about it."],
	["quiet", "Ward 6. One visitor, every night. Me."],
]
const TINTS := {"bedroom": Color(0.7, 0.6, 1.0), "city": Color(0.6, 0.85, 1.0), "remember": Color(0.75, 1.0, 0.75), "maze": Color(1.0, 0.85, 0.4),
	"deep": Color(0.5, 0.9, 1.0), "seabed": Color(0.3, 0.9, 0.8), "abyss": Color(0.3, 0.5, 0.9), "rest": Color(1.0, 0.95, 0.85),
	"compression": Color(0.9, 0.6, 0.35), "tenement": Color(0.85, 0.55, 0.4), "above": Color(0.6, 0.65, 1.0), "blackout": Color(1.0, 0.7, 0.35),
	"stilllife": Color(1.0, 0.6, 0.9), "openspace": Color(0.8, 1.0, 0.7), "pattern": Color(0.95, 0.75, 0.65), "quiet": Color(0.7, 0.95, 0.9)}

var world: Node3D               # everything that's reflected in the floor
var _mirror: Node3D
var _moving: Array = []         # [node in world, its mirror twin, base transform, kind, phase]
var _door_light: OmniLight3D
var door_plane: MeshInstance3D
var door_glow: MeshInstance3D
var _rays: Array[MeshInstance3D] = []
var _t := 0.0
var _said := {}
var _arrived := false
var fade_world := 1.0           # (FORGET: the light going out behind you)
var _fade_mats: Array = []      # [material, base] of everything that dims


func has_dust() -> bool: return false
func age() -> float: return 0.0
func zone_id() -> String: return "destination"
func floor_surface() -> String: return "concrete"
func fear_gain() -> float: return 0.0
func fear_decay() -> float: return 10.0
func walk_speed() -> float: return 2.0
func sprint_speed() -> float: return 3.2


## The end of the dream keeps its glow, even on Low (only the shadows go); and nothing here is culled by distance:
## it's all meant to be seen from far off.
func cheapen() -> void:
	if Settings.quality >= 1:
		return
	for l in find_children("*", "Light3D", true, false):
		if not l is DirectionalLight3D:
			l.shadow_enabled = false
		else:
			l.shadow_enabled = false
	for e in _envs:
		e.ssao_enabled = false


func cull_far() -> void:
	pass


func range_limited() -> bool: return false


func player_start() -> Transform3D:
	return Transform3D(Basis(), START)


func door_center() -> Vector3:
	return Vector3(0, TOP_Y + DOOR_H * 0.5, 0)


func build() -> void:
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	_environment()
	_floor()
	_altar()
	_doorway()
	_monoliths()
	_platforms()
	var orbs := _orbs()
	_threads(orbs)
	_stars()
	_black_hole()
	_reflection()


# ------------------------------------------------------------------ materials and meshes

func _mi(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot
	m.scale = scl
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else world).add_child(m)
	return m


func _glow(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	_fade_mats.append([m, energy])
	return m


func _white() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.91, 0.94)
	m.roughness = 0.18
	m.metallic_specular = 0.8
	m.emission_enabled = true
	m.emission = Color(0.82, 0.86, 1.0)
	m.emission_energy_multiplier = 0.22
	_fade_mats.append([m, 0.22])
	return m


func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.9, 1.0, 0.18)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	m.metallic_specular = 1.0
	m.emission_enabled = true
	m.emission = Color(0.8, 0.86, 1.0)
	m.emission_energy_multiplier = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fade_mats.append([m, 0.5])
	return m


func _ring(radius: float, tube: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = radius - tube
	t.outer_radius = radius + tube
	t.rings = maxi(48, int(radius * 12.0))
	t.ring_segments = 6
	return t


# ------------------------------------------------------------------ the place

func _environment() -> void:
	var env := make_env(Color(0.07, 0.075, 0.1), 1.0)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.004)
	env.glow_enabled = true
	env.glow_intensity = 1.15
	env.glow_bloom = 0.22
	env.glow_hdr_threshold = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.ssao_enabled = false
	environment(env)
	# the light from the door, over everything
	_door_light = OmniLight3D.new()
	_door_light.light_color = Color(1.0, 0.97, 0.92)
	_door_light.light_energy = 3.5
	_door_light.omni_range = 34.0
	_door_light.shadow_enabled = false
	_door_light.position = Vector3(0, TOP_Y + 2.6, 2.0)
	add_child(_door_light)
	omni(Vector3(0, 12, 0), Color(0.75, 0.8, 1.0), 0.6, 60.0, false)


func _floor() -> void:
	# still black water you can walk on: you see the altar in it (the reflection is built in _reflection)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.006, 0.007, 0.012, 0.62)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.metallic = 0.6
	fm.roughness = 0.08
	fm.render_priority = -10
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	_mi(pm, fm, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, self)
	solid(Vector3(0, -0.5, 0), Vector3(1400, 1.0, 1400))
	# lines of light across it: either side of the way in, out from the altar, in rings round it
	var line := _glow(Color(1.0, 0.86, 0.7), 2.2)
	var faint := _glow(Color(0.75, 0.82, 1.0), 1.1)
	var bm := BoxMesh.new()
	bm.size = Vector3(1, 1, 1)
	for sx in [-2.6, 2.6]:
		_mi(bm, line, Vector3(sx, 0.006, 40.0), Vector3.ZERO, Vector3(0.05, 0.01, 62.0), self)
	for k in 16:
		var a := TAU * (k + 0.5) / 16.0
		var d := Vector3(sin(a), 0, cos(a))
		var r0 := 9.6
		var r1 := 160.0
		var m := _mi(bm, faint, d * (r0 + r1) * 0.5 + Vector3(0, 0.005, 0), Vector3(0, rad_to_deg(a), 0), Vector3(0.035, 0.01, r1 - r0), self)
		m.visibility_range_end = 0.0
	for r in [12.0, 20.0, 31.0, 47.0]:
		_mi(_ring(r, 0.03), line if r < 15.0 else faint, Vector3(0, 0.008, 0), Vector3.ZERO, Vector3(1, 0.2, 1), self)


func _altar() -> void:
	var white := _white()
	var edge := _glow(Color(1.0, 0.93, 0.82), 3.2)
	for i in STEPS:
		var r := 9.0 - i * 0.9
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = STEP_H
		cm.radial_segments = 96
		_mi(cm, white, Vector3(0, i * STEP_H + STEP_H * 0.5, 0))
		_mi(_ring(r, 0.022), edge, Vector3(0, (i + 1) * STEP_H, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = STEP_H
		cs.shape = sh
		body.add_child(cs)
		body.position = Vector3(0, i * STEP_H + STEP_H * 0.5, 0)
		add_child(body)
	# the halo over the top, and a ring round the door at its middle, and a tilted one further out
	var halo := _glow(Color(1.0, 0.9, 0.72), 4.0)
	var r1 := _mi(_ring(7.5, 0.045), halo, Vector3(0, TOP_Y + 3.0, 0))
	var r2 := _mi(_ring(11.5, 0.03), _glow(Color(0.85, 0.88, 1.0), 2.4), Vector3(0, 8.5, 0), Vector3(14, 0, -6))
	var r3 := _mi(_ring(15.0, 0.025), _glow(Color(1.0, 0.8, 0.6), 1.8), Vector3(0, 5.0, 0), Vector3(-8, 0, 12))
	_animate(r1, "spin", 0.05)
	_animate(r2, "spin", -0.03)
	_animate(r3, "spin", 0.02)


func _doorway() -> void:
	var frame := _glow(Color(1.0, 0.98, 0.95), 3.0)
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var px := DOOR_W * 0.5 + 0.22
	for sx in [-px, px]:
		_mi(bm, frame, Vector3(sx, TOP_Y + (DOOR_H + 0.45) * 0.5, 0), Vector3.ZERO, Vector3(0.44, DOOR_H + 0.45, 0.55))
		solid(Vector3(sx, TOP_Y + DOOR_H * 0.5, 0), Vector3(0.44, DOOR_H, 0.55))
	_mi(bm, frame, Vector3(0, TOP_Y + DOOR_H + 0.22, 0), Vector3.ZERO, Vector3(DOOR_W + 0.88, 0.44, 0.55))
	# the opening: nothing but light
	var light := StandardMaterial3D.new()
	light.albedo_color = Color(0, 0, 0)
	light.emission_enabled = true
	light.emission = Color(1.0, 0.99, 0.97)
	light.emission_energy_multiplier = 3.2
	var qm := QuadMesh.new()
	qm.size = Vector2(DOOR_W, DOOR_H)
	door_plane = _mi(qm, light, Vector3(0, TOP_Y + DOOR_H * 0.5, 0.0))
	solid(Vector3(0, TOP_Y + DOOR_H * 0.5, -0.1), Vector3(DOOR_W, DOOR_H, 0.3))
	# its glow, and shafts of light from it
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.albedo_texture = _soft_dot()
	gm.albedo_color = Color(1.0, 0.95, 0.88, 0.42)
	gm.no_depth_test = false
	gm.proximity_fade_enabled = true
	gm.proximity_fade_distance = 3.0
	gm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	gm.distance_fade_min_distance = 2.0
	gm.distance_fade_max_distance = 9.0
	var gq := QuadMesh.new()
	gq.size = Vector2(12, 12)
	door_glow = _mi(gq, gm, Vector3(0, TOP_Y + DOOR_H * 0.5, 0.4))
	var sh := load("res://scripts/world/light_ray.gdshader")
	for k in 7:
		var d := Vector3(randf_range(-0.35, 0.35), randf_range(-0.12, 0.25), 1.0).normalized()
		var length := randf_range(18.0, 34.0)
		var width := randf_range(1.6, 3.6)
		for twist in [0.0, 90.0]:
			var m := ShaderMaterial.new()
			m.shader = sh
			m.set_shader_parameter("seed", k * 1.7 + twist)
			m.set_shader_parameter("intensity", randf_range(0.07, 0.15))
			var q := QuadMesh.new()
			q.size = Vector2(width, length)
			var mi := MeshInstance3D.new()
			mi.mesh = q
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# the quad's -Y runs out along d (UV.y = 0 at the door)
			var yv := -d
			var xv := yv.cross(Vector3.UP).normalized()
			var zv := xv.cross(yv).normalized()
			var bas := Basis(xv, yv, zv).rotated(d, deg_to_rad(twist))
			mi.transform = Transform3D(bas, door_center() + Vector3(randf_range(-0.6, 0.6), randf_range(-1.6, 1.6), 0.2) + d * length * 0.5)
			world.add_child(mi)
			_rays.append(mi)


func _monoliths() -> void:
	var glass := _glass()
	var edge := _glow(Color(1.0, 0.96, 0.9), 2.6)
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	# flanking the door on the top platform, and standing on the steps round the sides and back
	var spots := [[-2.4, -0.6, 3.2], [2.4, -0.6, 3.2], [-3.4, 0.3, 2.0], [3.4, 0.3, 2.0], [-1.6, -2.6, 4.6], [1.6, -2.6, 4.6]]
	for k in 10:                                   # round the sides and the back: the front (+z, the way up) stays clear
		var side := 1.0 if k % 2 == 0 else -1.0
		var a := deg_to_rad(48.0 + (k / 2) * 22.0)
		var r := 6.0 if (k / 2) % 2 == 0 else 7.6
		spots.append([side * sin(a) * r, -cos(a) * r, randf_range(1.6, 4.4)])
	for sp in spots:
		var x: float = sp[0]
		var z: float = sp[1]
		var h: float = sp[2]
		var rr := Vector2(x, z).length()
		var base := TOP_Y if rr < 4.4 else STEP_H * maxi(0, STEPS - int((rr - 4.5) / 0.9) - 1)
		var yaw := rad_to_deg(atan2(x, z))
		_mi(bm, glass, Vector3(x, base + h * 0.5, z), Vector3(0, yaw, 0), Vector3(0.5, h, 0.22))
		_mi(bm, edge, Vector3(x, base + h * 0.5, z), Vector3(0, yaw, 0), Vector3(0.52, h, 0.02))
		solid(Vector3(x, base + h * 0.5, z), Vector3(0.5, h, 0.22), yaw)


func _platforms() -> void:
	var glass := _glass()
	var edge := _glow(Color(0.9, 0.92, 1.0), 2.0)
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for k in 11:
		var a := deg_to_rad(-150.0 + k * 30.0 + rng.randf_range(-8, 8))
		if absf(wrapf(rad_to_deg(a), -180, 180)) > 150.0:
			continue                                    # (keep the way in clear)
		var r := rng.randf_range(10.0, 17.0)
		var g := Node3D.new()
		g.position = Vector3(sin(a) * r, rng.randf_range(2.5, 8.0), -cos(a) * r)
		g.rotation_degrees = Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 180), rng.randf_range(-10, 10))
		world.add_child(g)
		var size := Vector3(rng.randf_range(1.8, 4.8), 0.12, rng.randf_range(1.0, 2.6))
		_mi(bm, glass, Vector3.ZERO, Vector3.ZERO, size, g)
		_mi(bm, edge, Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(size.x, 0.015, size.z * 0.06), g)
		_mi(bm, edge, Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(size.x * 0.04, 0.015, size.z), g)
		_animate(g, "float", rng.randf() * 10.0)


func _orbs() -> Array:
	var sh := load("res://scripts/world/memory_orb.gdshader")
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3120
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 48
	sm.rings = 24
	var made := func(name: String, pos: Vector3, radius: float, glow: float) -> MeshInstance3D:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("memory", load("res://assets/textures/memories/%s.jpg" % name))
		m.set_shader_parameter("tint", TINTS.get(name, Color(0.8, 0.85, 1.0)))
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("seed", rng.randf() * 10.0)
		_fade_mats.append([m, -1.0])
		var mi := _mi(sm, m, pos, Vector3(0, rng.randf_range(0, 360), 0), Vector3.ONE * radius)
		_animate(mi, "bob", rng.randf() * 10.0)
		out.append(mi)
		return mi
	# along the way in, low enough to look into: the journey, in order
	for k in JOURNEY.size() / 2:
		var spec: Array = JOURNEY[k]
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := Vector3(side * rng.randf_range(4.6, 6.4), rng.randf_range(1.5, 2.3), 52.0 - k * 5.4)
		made.call(spec[0], p, rng.randf_range(0.55, 0.85), 1.1)
		var line: String = spec[1]
		interactable(p, Vector3(2.0, 2.0, 2.0), func(): return "Look into the memory", func():
			Sfx.play("chime", -14.0, randf_range(0.7, 0.9))
			Game.hud.show_thought(line, 4.0))
	# the rest, big, hanging round the altar
	for k in range(JOURNEY.size() / 2, JOURNEY.size()):
		var spec: Array = JOURNEY[k]
		var i := k - JOURNEY.size() / 2
		var a := deg_to_rad(-135.0 + i * (270.0 / 7.0))
		var r := rng.randf_range(15.0, 26.0)
		made.call(spec[0], Vector3(sin(a) * r, rng.randf_range(5.0, 15.0), -cos(a) * r), rng.randf_range(2.0, 3.6), 1.25)
	# and dozens more, small and far: every memory again, from somewhere else
	for k in 30:
		var a := rng.randf_range(-PI, PI)
		if absf(a) > deg_to_rad(155.0) and rng.randf() < 0.8:
			a *= 0.8
		var r := rng.randf_range(9.0, 48.0)
		var y := rng.randf_range(2.0, 26.0)
		var name: String = JOURNEY[rng.randi_range(0, JOURNEY.size() - 1)][0]
		made.call(name, Vector3(sin(a) * r, y, -cos(a) * r), rng.randf_range(0.25, 1.1), 0.8)
	return out


## Threads of light: every sphere to the altar, and to its nearest neighbours; and long ones out into the dark,
## bent toward the thing above.
func _threads(orbs: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var halo_at := func(p: Vector3) -> Vector3:
		var d := Vector3(p.x, 0, p.z).normalized()
		return Vector3(0, TOP_Y + 3.0, 0) + d * 7.5
	for o in orbs:
		var p: Vector3 = (o as Node3D).position
		var r: float = (o as Node3D).scale.x
		var big := r > 0.5
		if big:                       # the memories you lived: each tied to the altar
			_curve(st, p, halo_at.call(p), Vector3(0, -2.0 - rng.randf() * 3.0, 0), 0.016, rng.randf() * 10.0)
		var near := orbs.duplicate()
		near.sort_custom(func(a, b): return (a as Node3D).position.distance_to(p) < (b as Node3D).position.distance_to(p))
		var q: Vector3 = (near[1] as Node3D).position
		if q.distance_to(p) < 20.0:  # and each to its nearest
			_curve(st, p, q, Vector3(0, -0.8 - r, 0), 0.012, rng.randf() * 10.0)
	for k in 12:
		var a := rng.randf_range(-PI, PI)
		var far := Vector3(sin(a) * rng.randf_range(90, 220), rng.randf_range(-10, 70), -cos(a) * rng.randf_range(90, 220))
		var from: Vector3 = halo_at.call(far) if k % 2 == 0 else (orbs[rng.randi_range(0, orbs.size() - 1)] as Node3D).position
		var bend := (HOLE - (from + far) * 0.5) * rng.randf_range(0.3, 0.7)
		_curve(st, from, far, bend, 0.035, rng.randf() * 10.0)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/world/light_thread.gdshader")
	m.set_shader_parameter("intensity", 0.55)
	_fade_mats.append([m, -2.0])
	_mi(st.commit(), m, Vector3.ZERO)


## A thin tube along a curve from a to b, pulled by `sag` at its middle. UV.x runs along it; COLOR.r is its seed.
func _curve(st: SurfaceTool, a: Vector3, b: Vector3, sag: Vector3, radius: float, seed: float) -> void:
	var n := 28
	var ctrl := (a + b) * 0.5 + sag
	var pts := []
	for i in n + 1:
		var t := float(i) / n
		pts.append(a * (1 - t) * (1 - t) + ctrl * 2.0 * t * (1 - t) + b * t * t)
	var sides := 4
	var prev: Array = []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var tan: Vector3 = (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).normalized()
		var u := tan.cross(Vector3.UP if absf(tan.y) < 0.95 else Vector3.RIGHT).normalized()
		var v := tan.cross(u)
		var ring := []
		for s in sides:
			var ang := TAU * s / sides
			ring.append(p + (u * cos(ang) + v * sin(ang)) * radius)
		if not prev.is_empty():
			for s in sides:
				var s2 := (s + 1) % sides
				var quad := [prev[s], prev[s2], ring[s2], ring[s]]
				var uvx := [float(i - 1) / n, float(i - 1) / n, float(i) / n, float(i) / n]
				for idx in [0, 1, 2, 0, 2, 3]:
					st.set_color(Color(seed, 0, 0))
					st.set_uv(Vector2(uvx[idx], 0.5))
					st.add_vertex(quad[idx])
		prev = ring


func _stars() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = 1600
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in mm.instance_count:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.25, 1), rng.randf_range(-1, 1)).normalized()
		var p := d * rng.randf_range(380.0, 520.0)
		var s := rng.randf_range(0.4, 2.2) * (3.0 if rng.randf() < 0.03 else 1.0)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), p))
		var c := Color(1, 1, 1).lerp(Color(0.6, 0.75, 1.0) if rng.randf() < 0.5 else Color(1.0, 0.8, 0.55), rng.randf_range(0, 0.6))
		mm.set_instance_color(i, c * rng.randf_range(0.4, 1.4))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _soft_dot()
	m.vertex_color_use_as_albedo = true
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# motes drifting round the altar
	var dust := CPUParticles3D.new()
	dust.amount = 110
	dust.lifetime = 22.0
	dust.preprocess = 22.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(45, 14, 45)
	dust.position = Vector3(0, 12, 10)
	dust.direction = Vector3(0, 1, 0)
	dust.spread = 180.0
	dust.initial_velocity_min = 0.05
	dust.initial_velocity_max = 0.25
	dust.gravity = Vector3.ZERO
	dust.scale_amount_min = 0.02
	dust.scale_amount_max = 0.06
	var dq := QuadMesh.new()
	dq.size = Vector2(1, 1)
	dust.mesh = dq
	var dm := m.duplicate() as StandardMaterial3D
	dm.vertex_color_use_as_albedo = false
	dm.albedo_color = Color(1.0, 0.9, 0.75, 0.45)
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust.material_override = dm
	add_child(dust)


func _black_hole() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/world/black_hole.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var bh := MeshInstance3D.new()
	bh.mesh = q
	bh.material_override = m
	bh.position = HOLE
	bh.scale = Vector3.ONE * 270.0
	bh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bh.extra_cull_margin = 200.0
	add_child(bh)
	_fade_mats.append([m, -3.0])


## The floor is a mirror: everything in `world` again, upside down beneath it.
func _reflection() -> void:
	_mirror = world.duplicate() as Node3D
	_mirror.name = "Reflection"
	_mirror.scale = Vector3(1, -1, 1)
	add_child(_mirror)
	for e in _moving:
		e[1] = _mirror.get_node(world.get_path_to(e[0]))


func _animate(n: Node3D, kind: String, phase: float) -> void:
	n.name = "Moving%d" % _moving.size()          # (a name of its own, so its twin in the reflection can be found)
	_moving.append([n, null, n.transform, kind, phase])


# ------------------------------------------------------------------ the walk

func on_player_entered(_from_save: bool) -> void:
	Sfx.music_gain = 0.75
	Game.player.dread.set_values(0.0, 100.0)
	_say("start", "...It's so quiet.", 3.0, 1.5)


func _say(key: String, text: String, seconds: float, delay := 0.0) -> void:
	if _said.has(key):
		return
	_said[key] = true
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	if is_inside_tree():
		Game.hud.show_thought(text, seconds)


func _process(delta: float) -> void:
	_t += delta
	for e in _moving:
		var n: Node3D = e[0]
		var base: Transform3D = e[2]
		var ph: float = e[4]
		var xf := base
		match e[3]:
			"spin":
				xf = Transform3D(base.basis * Basis(Vector3.UP, _t * ph), base.origin)
			"float":
				xf = Transform3D(base.basis * Basis(Vector3.UP, sin(_t * 0.07 + ph) * 0.3), base.origin + Vector3(0, sin(_t * 0.4 + ph) * 0.35, 0))
			"bob":
				xf = Transform3D(base.basis * Basis(Vector3.UP, _t * 0.05), base.origin + Vector3(0, sin(_t * 0.5 + ph) * 0.18, 0))
		n.transform = xf
		if e[1]:
			(e[1] as Node3D).transform = xf
	# the light breathes
	var breath := 0.92 + 0.08 * sin(_t * 0.6)
	_door_light.light_energy = 3.5 * breath * fade_world
	(door_glow.material_override as StandardMaterial3D).albedo_color.a = 0.42 * breath * fade_world
	var pl := Game.player
	if pl == null or Game.in_sequence:
		return
	var p := pl.global_position
	# the music swells as you come close
	Sfx.music_gain = lerpf(0.7, 1.0, clampf(1.0 - (p.z - 8.0) / 50.0, 0.0, 1.0))
	if p.z < 46.0:
		_say("glass", "Everywhere I've been. All of it, in glass.", 3.5)
	if p.z < 30.0:
		_say("door", "A door. Of course there's a door. There was always going to be a door.", 4.0)
	if p.z < 13.0:
		_say("steps", "Every step closer, it gets quieter.", 3.0)
	if not _arrived and p.y > TOP_Y - 0.3 and Vector2(p.x, p.z).length() < 3.6:
		_arrived = true
		_arrive()


## At the door: the choice.
func _arrive() -> void:
	Game.in_sequence = true
	Game.set_mode("cinematic")
	var pl := Game.player
	var tw := create_tween().set_parallel()
	tw.tween_property(pl, "rotation:y", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(v: float):
		pl._pitch = v
		pl.head.rotation.x = v, pl._pitch, deg_to_rad(5.0), 1.6).set_trans(Tween.TRANS_SINE)
	Game.hud.show_thought("So this is where it ends.", 3.2)
	await get_tree().create_timer(3.6, false).timeout
	if not is_inside_tree():
		return
	Game.hud.show_thought("If I go through, I don't think I come back.\nIf I turn around... I wake up. I think.", 5.0)
	await get_tree().create_timer(5.4, false).timeout
	if not is_inside_tree():
		return
	Game.set_mode("menu")
	Game.hud.show_choice([["FORGET", "Turn away. Wake up."], ["REMEMBER", "Open the door."]], func(i: int):
		Game.set_mode("cinematic")
		Endings.begin("forget" if i == 0 else "remember"))


## Dimming everything (FORGET: the light going small behind you), 1 = as it was, 0 = gone.
func set_fade(v: float) -> void:
	fade_world = v
	for e in _fade_mats:
		var m = e[0]
		var base: float = e[1]
		if m is StandardMaterial3D:
			(m as StandardMaterial3D).emission_energy_multiplier = base * v
		elif m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("fade", v)
	for r in _rays:
		(r.material_override as ShaderMaterial).set_shader_parameter("fade", v)
	var dm := door_plane.material_override as StandardMaterial3D
	dm.emission_energy_multiplier = 3.2 * maxf(v, 0.15)
