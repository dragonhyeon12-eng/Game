class_name Garden
extends Node3D
## Flowers and grass that come up where you've rested. Everything's planted on the graphics card: a plant only knows when to start.

const MOST := 260                       # of each kind
var clock := 0.0
var light := Color(1, 1, 1)             # the light here, if there's no picture of it
var light_map: Image = null             # ...from above, over light_rect (x0, z0, x1, z1)
var light_rect := Rect2()
var gain := 1.0
var ground := func(_p: Vector3) -> Variant: return null    # a point near -> where a plant can stand, or null
var evening := Vector3.ONE
var density := 1.0
var _sets: Array = []                   # {mm, used, colours}
var _rng := RandomNumberGenerator.new()
var _mats: Array = []


func _ready() -> void:
	_rng.randomize()
	var kinds := Kit.kinds()
	kinds.push_front([Kit.tuft(6, 0.20, 0.035, 0.011, 2, 77, [Color(0.24, 0.36, 0.12), Color(0.66, 0.80, 0.34)]), [Color.WHITE]])
	for k in kinds:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = k[0]; mm.instance_count = MOST * (3 if _sets.is_empty() else 1); mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 150, 400)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := Kit.mat("sprout", {"evening_tint": evening}); mi.material_override = m; _mats.append(m); add_child(mi)
		_sets.append({"mm": mm, "used": 0, "colours": k[1], "next": 0})


func _process(delta: float) -> void:
	clock += delta
	for m in _mats: m.set_shader_parameter("now", clock)


func light_at(p: Vector3) -> Color:
	if light_map == null: return light
	var u := (p.x - light_rect.position.x) / light_rect.size.x; var v := (p.z - light_rect.position.y) / light_rect.size.y
	var c := light_map.get_pixel(clampi(int(u * light_map.get_width()), 0, light_map.get_width() - 1), clampi(int(v * light_map.get_height()), 0, light_map.get_height() - 1))
	return Color(minf(c.r * gain, 1.15), minf(c.g * gain, 1.15), minf(c.b * gain, 1.15))


## One plant. `after`: seconds until it starts (below zero: it's been here a while).
func plant(kind: int, p: Vector3, size: float, after: float) -> void:
	var s: Dictionary = _sets[kind]; var i: int = s.next; var mm: MultiMesh = s.mm
	s.next = (i + 1) % mm.instance_count; s.used = mini(s.used + 1, mm.instance_count); mm.visible_instance_count = s.used
	mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), p))
	var l := light_at(p); var c: Color = s.colours[_rng.randi() % s.colours.size()]
	mm.set_instance_color(i, Color(l.r, l.g, l.b, 1.0)); mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, clock + after))


## A ring of them round a point, `r0`..`r1` metres out, over the next few seconds.
func ring(at: Vector3, r0: float, r1: float, many: int, old := false, only := -1) -> void:
	for i in int(many * density):
		var a := _rng.randf() * TAU; var r := sqrt(_rng.randf_range(r0 * r0, r1 * r1)); var g = ground.call(at + Vector3(cos(a) * r, 0, sin(a) * r))
		if g == null: continue
		var k: int = 0 if _rng.randf() < 0.52 else (only if only > 0 and _rng.randf() < 0.75 else 1 + [0, 0, 0, 1, 1, 2, 2, 3, 3, 4][_rng.randi() % 10])
		plant(k, g, _rng.randf_range(0.7, 1.25), -9.0 if old else (r - r0) * 0.9 + _rng.randf() * 1.6)
