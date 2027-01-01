extends Place
## THE HOUSE ON THE HILL: a field, a kite somebody left, a very big soft hill, and a house for later.

const Z := -78.0
const HUE := Vector3(0.90, 1.04, 0.92)
var y := 0.0
var kite: MeshInstance3D
var held := false
var tied := false
var _line := ImmediateMesh.new()
var _at := Vector3.ZERO
var _v := Vector3.ZERO
var _tail: Array = []
var _t := 0.0


func build() -> void:
	var sun := Vector3(0.88, 0.38, 0.28).normalized(); tune = "hill"; air = "wind"; under = "grass"; haze = Vector4(0.66, 0.82, 0.97, 0.0016); bed = 1
	field = Field.new(); add_child(field); field.setup("hill", sun, Vector4(0, Z, 3.3, 2.8), HUE, 0.92, 0.78, 0.92); field.footing(Rect2(-75, -135, 150, 178), 2)
	sunny = Vector4(sun.x, sun.y, sun.z, 0.55); cloudy = 0.85; film = {"sat": 0.90, "high": Vector3(1.02, 1.0, 0.95), "low": Vector3(0.95, 1.0, 1.05), "vivid": 0.06, "contrast": 1.04}
	beams = {"beam": Vector4(1.0, 0.94, 0.82, 0.0), "sun_day": sun, "sun_late": sun}
	room = {"around": Kit.plain_sky(Color(0.22, 0.42, 0.80), Color(0.70, 0.85, 0.97), Color(0.30, 0.44, 0.16)), "around2": null, "room_min": Vector3.ONE * -900, "room_max": Vector3.ONE * 900}
	motes = {"box": 8.0, "amount": 0.45, "open": 1.0, "size": 1.3, "colour": Vector3(1.0, 0.98, 0.86), "drift": Vector3(0.22, 0.02, 0.10)}
	var parts := model("hill", {"house": "hill_house", "ground": "hill_ground"}); parts.ground.material_override = Kit.mat("ground", {"day": Kit.pic("hill_ground"), "grain": Kit.grain(), "relief": Kit.relief(), "gain": HUE, "meadow": Kit.pic("meadow"), "rich": 0.92})
	sky({"top": Vector3(0.20, 0.40, 0.79), "middle": Vector3(0.40, 0.61, 0.90), "low": Vector3(0.70, 0.85, 0.97), "sun": sun, "glow": 0.35, "wisp": Kit.grain(), "wisps": 0.62, "disc": 0.6, "hills": 0.052})
	field.woods([[Vector2(-104, 44), Vector2(-104, -165), 5.0, 0.36, [0, 1, 0, 5, 2, 4]], [Vector2(104, 44), Vector2(104, -165), 5.0, 0.40, [0, 1, 5, 3, 4]], [Vector2(-100, 47), Vector2(100, 47), 5.5, 0.38, [0, 1, 5, 7, 4]], [Vector2(-100, -164), Vector2(100, -164), 5.0, 0.30, [3, 3, 0, 5, 1]]],
		[[-88, 12, 0, 13.0], [-91, -34, 7, 10.5], [89, -8, 1, 11.0], [86, 27, 7, 10.0], [98, -30, 6, 13.0], [-86, -78, 2, 13.0], [-90, -82, 2, 14.0]], Vector3(0.98, 1.04, 0.92))
	for c in [[1, Vector3(-560, 110, -120), 210], [3, Vector3(520, 130, 330), 230], [0, Vector3(-300, 150, 520), 200], [2, Vector3(180, 230, 560), 170]]: cloud(c[0], c[1], c[2], Vector3.ONE, Vector3.ONE, 0.9)
	cloud(0, Vector3(-300, 120, -560), 90, Vector3.ONE, Vector3.ONE, 0.95); cloud(2, Vector3(420, 90, -420), 120, Vector3.ONE, Vector3.ONE, 0.8)
	y = field.height(0, Z); start = Vector3(0.6, field.height(0.6, 26) + 0.05, 26); bounds = Rect2(-70, -130, 140, 168); garden.light = Color(1.0, 0.98, 0.92)
	kite = prop("kite"); kite.scale = Vector3.ONE * 1.25; _at = Vector3(-2.0, field.height(-2.0, 17.5) + 0.40, 17.5); kite.position = _at; kite.rotation = Vector3(-1.05, 0.5, 0.2)
	for i in 9: _tail.append(_at)
	var li := MeshInstance3D.new(); li.mesh = _line; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; li.material_override = m; li.custom_aabb = AABB(Vector3(-300, -50, -300), Vector3(600, 300, 600)); add_child(li)
	spot(_at, 2.6, "kite", _take, func(): return not held and not tied)
	spot(Vector3(1.35, y + 1.1, Z + 6.2), 2.2, "tie", _tie, func(): return held)
	door(Vector3(0, y + 1.3, Z + 2.36), 0.0)
	seat(Vector3(-1.85, y + 1.24, Z + 2.86), PI, Vector3(-1.85, y + 0.1, Z + 3.7), 1.7, -0.10)
	main.ui.say("hill_0", 5.0)


func _take() -> void: held = true; _v = Vector3(0, 6, 0); main.sound.play("whoosh"); main.ui.say("hill_1", 7.0)
func _tie() -> void: held = false; tied = true; main.sound.note(4); main.ui.say("hill_3", 1.5); finish()
func breathed(n: int) -> void: if n == 2: main.ui.say("hill_sit")


func tick(delta: float) -> void:
	_t += delta; var w: Walker = main.walker; _line.clear_surfaces()
	if held and w.position.y > 23.0: main.ui.say("hill_2")
	if held: main.hands.bear("string")
	if not held and not tied: return
	var hand: Vector3 = Vector3(1.35, y + 1.3, Z + 6.2) if tied else w.cam.global_position + w.cam.global_basis * Vector3(0.185, -0.225, -0.405)
	var gust := sin(_t * 0.7) * 0.5 + sin(_t * 1.31 + 1.0) * 0.3
	# it flies up and ahead, off to the left, where you can see it as you climb
	var off := Vector3(-3.6 + sin(_t * 0.43) * 2.0, 7.2 + gust * 1.1, -8.5 + cos(_t * 0.31) * 1.2)
	# near the house it leans away from it, so nothing ends up in the roof
	var away := Vector3(hand.x, 0, hand.z - Z); var near := smoothstep(26.0, 13.0, away.length()); away = away.normalized() if away.length() > 0.5 else Vector3.BACK
	off = off.lerp(away * 5.0 + Vector3(-away.z, 0, away.x) * (2.6 + sin(_t * 0.43) * 1.2) + Vector3(0, 8.0 + gust, 0), near)
	var to := _clear(hand + off * (1.0 if held else 0.8), 1.7)
	_v += ((to - _at) * 2.4 - _v * 1.9) * minf(delta, 0.05); _at = _clear(_at + _v * minf(delta, 0.05), 1.1)
	var up := (Vector3(0, 1, 0) + (_at - hand).normalized() * 0.55 + Vector3(_v.x, 0, _v.z) * 0.10).normalized(); var face := (hand - _at).normalized()
	var x := up.cross(face).normalized(); kite.global_transform = Transform3D(Basis(x, up, x.cross(up)).rotated(face, sin(_t * 1.9) * 0.10).scaled(Vector3.ONE * 1.25), _at)
	_line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 17: var k := i / 16.0; var p := hand.lerp(_at, k); p.y -= sin(k * PI) * 0.55; p = _clear(p, 0.10); _line.surface_set_color(Color(1, 1, 1)); _line.surface_add_vertex(p)
	_line.surface_end()
	# the tail: each bit follows the one before
	var root := kite.to_global(Vector3(0, -0.53, 0))
	_tail[0] = root
	for i in range(1, _tail.size()):
		var before: Vector3 = _tail[i - 1]; var want := before + Vector3(-0.10 + sin(_t * 3.0 - i * 0.8) * 0.10, -0.17, -0.10 + cos(_t * 2.3 - i * 0.7) * 0.07); _tail[i] = (_tail[i] as Vector3).lerp(want, 1.0 - exp(-delta * 11.0)); _tail[i] = _clear(_tail[i], 0.18)
	var side := w.cam.global_basis.x * 0.028; _line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var tones := [Color(0.95, 0.55, 0.55), Color(1.0, 0.88, 0.55), Color(0.58, 0.78, 0.88)]
	for i in _tail.size(): var p: Vector3 = _tail[i]; var c: Color = tones[i % 3]; var ww := side * (1.0 if i % 2 == 0 else 0.35); _line.surface_set_color(c); _line.surface_add_vertex(p - ww); _line.surface_set_color(c); _line.surface_add_vertex(p + ww)
	_line.surface_end()


## The nearest place to here that isn't inside the house (or within `by` of it), or in the ground.
func _clear(p: Vector3, by: float) -> Vector3:
	p.y = maxf(p.y, field.height(p.x, p.z) + minf(by, 0.3))
	var top := y + 5.45 - absf(p.x) * 0.72                              # the roof, and the chimney
	if absf(p.x - 1.6) < 0.4 + by and absf(p.z - Z + 0.9) < 0.4 + by: top = maxf(top, y + 6.0)
	var inx := 3.55 + by - absf(p.x); var inz := 2.72 + by - absf(p.z - Z); var iny := top + by * 1.25 - p.y
	if inx <= 0.0 or inz <= 0.0 or iny <= 0.0: return p
	if iny < inx and iny < inz: p.y += iny
	elif inx < inz: p.x += inx * (1.0 if p.x >= 0.0 else -1.0)
	else: p.z += inz * (1.0 if p.z >= Z else -1.0)
	return p


func allowed(p: Vector3) -> bool: return not (absf(p.x) < 3.3 and absf(p.z - Z) < 2.8)


func next() -> Array:
	if finished: return ["n_house", Vector3(0, y + 1.3, Z + 2.5)]
	if tied: return []
	return ["n_post", Vector3(1.35, y + 1.2, Z + 6.2)] if held else ["n_kite", _at]
