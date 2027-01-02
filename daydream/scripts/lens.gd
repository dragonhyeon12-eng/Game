class_name Lens
extends CanvasLayer
## How you see it. The place is drawn into a picture of its own, no bigger than the device can manage, and that picture goes to the screen through
## lens.gdshader: edges that bend a little, soft colours, and moments when it all goes soft and grainy, like behind your eyelids. Drawing it this way costs no more than letting the engine scale the picture up, which it did before.

enum {LOW, MEDIUM, HIGH, ULTRA}
const PIXELS := [1.15e6, 1.45e6, 2.6e6, 4.6e6]           # the most the place is ever drawn at, on each setting
const BEND := 0.16                                      # the fisheye, with its slider in the middle
var main
var eye: SubViewport
var cam: Camera3D
var _glass: ShaderMaterial
var _soft: Array = []                                   # bright things: smaller and smaller, then back up again
const DEEP := 5                                         # how many sizes
var _meters: Array = []
var below: Upside                                       # what the water shows
var air: Vapour                                         # mist, ripples, small lights
var _turn := 0
var _fresh := 3                                         # frames until the meter may be slow again
var _swell := 0.0
var doze := 0.0                                         # how soft and grainy it is now, 0 to 1
var _was := Basis.IDENTITY                              # which way you were looking a moment ago, and how fast that's changing (in pictures a second)
var _rate := Vector2.ZERO
var _looked := false
var fear := 0.0                                         # something's near: it can't clear while it is (0 to 1; whoever's near sets it)
var hold_ := -1.0                                       # (for photographs: this much, and no changes)
var _next := 40.0                                       # seconds to the next moment of it, how long it's been going, how long it lasts
var _gone := -1.0
var _lasts := 4.0
var wet := 0.0                                          # water on the glass, after you come up
var _under := 0.0
var _wide := 68.0
var _still := false


func _init() -> void: layer = 0


func _ready() -> void:
	process_priority = 100                              # (after everything that moves the head)
	var over := self as Node
	for i in range(DEEP * 2 - 2, -1, -1): var v := _view(Vector2i(16, 16), "lens_bright" if i == 0 else "lens_blur"); over.add_child(v); over = v; _soft.push_front(v)          # (the inner ones are drawn first)
	eye = SubViewport.new(); eye.render_target_update_mode = SubViewport.UPDATE_ALWAYS; eye.gui_disable_input = true; over.add_child(eye); eye.world_3d = get_viewport().find_world_3d()
	cam = Camera3D.new(); eye.add_child(cam); cam.current = true
	air = Vapour.new(); add_child(air); air.begin(self, eye); below = Upside.new(); below.begin(self, eye)          # (inside the eye: worked out before it looks)
	for i in 2: var m := _view(Vector2i(2, 2), "lens_meter"); m.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(m); _meters.append(m)
	_say(_soft[0], "from", eye); for i in range(1, _soft.size()): _say(_soft[i], "from", _soft[i - 1])
	for i in range(DEEP, _soft.size()): _say(_soft[i], "up", 1.0); _say(_soft[i], "own", _soft[DEEP * 2 - 2 - i]); _say(_soft[i], "wide", [0.62, 0.60, 0.56, 0.50][i - DEEP])
	for i in 2: _say(_meters[i], "from", eye); _say(_meters[i], "before", _meters[1 - i])
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(r)
	_glass = Kit.mat("lens", {"eye": eye.get_texture(), "soft": _soft[-1].get_texture(), "snow": _snow()}); r.material = _glass
	get_viewport().disable_3d = true                    # (the window itself draws only what's flat)
	if OS.has_feature("web") and JavaScriptBridge.eval("matchMedia('(prefers-reduced-motion: reduce)').matches"): _still = true; _glass.set_shader_parameter("still", 1.0)
	fit(); like()


func _exit_tree() -> void: get_viewport().disable_3d = false


func _view(s: Vector2i, sh: String) -> SubViewport:
	var v := SubViewport.new(); v.size = s; v.disable_3d = true; v.gui_disable_input = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.material = Kit.mat(sh); v.add_child(r); v.set_meta("m", r.material); return v


func _say(v: SubViewport, k: String, x) -> void: v.get_meta("m").set_shader_parameter(k, x.get_texture() if x is SubViewport else x)


func _snow() -> ImageTexture:
	var rng := RandomNumberGenerator.new(); rng.seed = 37; var b := PackedByteArray(); b.resize(256 * 256 * 3)
	for i in b.size(): b[i] = rng.randi() & 255
	return ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RGB8, b))


## How big a picture to draw the place at.
func fit() -> void:
	var s := Vector2(DisplayServer.window_get_size()) if DisplayServer.get_name() != "headless" else Vector2(1280, 720)
	if s.x < 1.0 or s.y < 1.0: return
	var k := clampf(sqrt(PIXELS[Keep.tier()] / (s.x * s.y)), 0.25, 1.0) * Keep.fine; var to := Vector2i((s * k).round()).max(Vector2i(64, 64))
	if eye.size != to: eye.size = to
	var a := s.x / s.y; var h := 150; _glass.set_shader_parameter("aspect", a)
	for i in _soft.size():
		var k2: int = i if i < DEEP else DEEP * 2 - 2 - i; var z := Vector2i(int(h * a) >> k2, h >> k2).max(Vector2i(4, 4))
		if _soft[i].size != z: _soft[i].size = z
	_say(_soft[0], "px", Vector2(1.0 / (h * a), 1.0 / h)); for i in range(1, _soft.size()): _say(_soft[i], "px", Vector2.ONE / Vector2(_soft[i - 1].size))


## The settings, and what this place is like.
func like() -> void:
	var t := Keep.tier(); var b := BEND * Keep.fisheye * 2.0
	eye.msaa_3d = [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][t]
	eye.mesh_lod_threshold = [3.5, 1.8, 1.0, 1.0][t]          # (how soon the plainer ones will do)
	for v in _soft: v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if t >= MEDIUM else SubViewport.UPDATE_DISABLED
	var f: Dictionary = {"exposure": 1.0, "key": 0.30, "bloom": 0.55, "film": 0.64, "vignette": 0.30, "sat": 1.0, "vivid": 0.0, "contrast": 1.0, "lift": 0.0, "murk": Vector3(0.015, 0.10, 0.10), "low": Vector3.ONE, "mid": Vector3.ONE, "high": Vector3.ONE}
	if main and main.place: f.merge(main.place.film, true)
	if t < MEDIUM: f.bloom = 0.0
	f.merge({"bend": b, "fringe": 0.0 if t < MEDIUM else 1.0, "adapt": 0.0 if t < MEDIUM else 0.35}, true)
	for k in f: _glass.set_shader_parameter(k, f[k])
	_wide = rad_to_deg(2.0 * atan(tan(deg_to_rad(main.walker.cam.fov if main else 68.0) * 0.5) * (1.0 + b))); cam.fov = _wide
	if air: air.like()
	fit()


## Turn fast and it smears, the way you turned. Looking about slowly it stays sharp. (Not for people who've asked their device for less movement.)
const SHUT := 0.024                                     # how long the eye's open
func _smear(delta: float) -> void:
	var b := cam.global_basis.orthonormalized(); var to := Vector2.ZERO
	if _looked and delta > 0.0 and Keep.smear and not _still and main.mode == "play":
		var f := b.inverse() * -_was.z; var t := tan(deg_to_rad(cam.fov) * 0.5)
		if f.z < -0.3: to = Vector2(f.x / (t * eye.size.x / eye.size.y), -f.y / t) / -f.z * 0.5 / maxf(delta, 0.004)          # (any further in one go was no turn, but being put somewhere)
	_was = b; _looked = true; _rate = _rate.lerp(to, 1.0 - exp(-delta * 30.0)); var v := _rate.length()
	_glass.set_shader_parameter("sweep", _rate / maxf(v, 0.001) * minf(v * SHUT * smoothstep(0.55, 1.5, v), 0.062))


## How often your eyes go, here, and how far: seldom in the kind dreams, more as it goes on, and sitting down puts a stop to it.
func _sleepy() -> Array: var id: String = main.place.id; return [22.0, 42.0, 0.85] if id in Keep.NIGHT else [34.0, 64.0, 0.62] if id in Keep.DEEP else [60.0, 110.0, 0.42]


## A breath, sitting down: it's clear again, and stays so for a good while.
func clear_up() -> void: _gone = -1.0; _next = maxf(_next, 75.0)


func _drowse(delta: float) -> void:
	_swell = maxf(0.0, _swell - delta * 0.40); var k := smoothstep(0.0, 1.0, _swell); var w: Walker = main.walker
	if main.mode == "play" and not main.busy and not w.held and w.seat == null:
		var how := _sleepy()
		if _gone < 0.0:
			_next -= delta
			if _next <= 0.0: _gone = 0.0; _lasts = randf_range(3.0, 5.5); _next = randf_range(how[0], how[1])
		else:
			_gone += delta; var u := _gone / _lasts; k = maxf(k, how[2] * smoothstep(0.0, 0.35, u) * smoothstep(1.0, 0.50, u) * (0.86 + 0.14 * sin(_gone * 5.0)))
			if u >= 1.0: _gone = -1.0
		k = maxf(k, 0.45 * smoothstep(0.30, 0.0, w.stamina))          # (out of breath)
	elif w.seat != null: _gone = -1.0
	k = maxf(k, fear) * minf(Keep.hiss * 2.0, 1.5); doze = move_toward(doze, k, delta * (1.6 if k > doze else 0.9)) if _swell < 0.9 else k
	if hold_ >= 0.0: doze = hold_
	_glass.set_shader_parameter("doze", minf(doze, 1.4))


## Somewhere new: your eyes open on it, and start again.
func arrive() -> void: _swell = 1.0; _gone = -1.0; _next = randf_range(25.0, 45.0); fear = 0.0; _looked = false; _rate = Vector2.ZERO; _fresh = 3; wet = 0.0; _under = 0.0; _glass.set_shader_parameter("wet", 0.0); _glass.set_shader_parameter("under", 0.0); like(); air.arrive(main.place); below.arrive(main.place)


func _process(delta: float) -> void:
	if main == null: return
	var c: Camera3D = main.walker.cam; cam.global_transform = c.global_transform; cam.h_offset = c.h_offset; cam.v_offset = c.v_offset; cam.near = c.near; cam.far = c.far
	if not _still: cam.fov = _wide + main.walker.running * 4.0
	var w: Walker = main.walker; var below := w.in_water and c.global_position.y < w.surface - 0.03
	if below: wet = 1.0
	elif wet > 0.0:
		if wet == 1.0: main.sound.play("drip", -9.0)
		wet = maxf(0.0, wet - delta / 7.0)
	_under = move_toward(_under, 1.0 if below else 0.0, delta * 7.0); _glass.set_shader_parameter("under", _under); _glass.set_shader_parameter("wet", 0.0 if below else wet)
	_drowse(delta); _smear(delta)
	if Keep.tier() >= MEDIUM:
		_say(_meters[_turn], "rate", 1.0 if _fresh > 0 else 1.0 - exp(-delta * 0.9)); _fresh = maxi(_fresh - 1, 0)
		_meters[_turn].render_target_update_mode = SubViewport.UPDATE_ONCE; _glass.set_shader_parameter("meter", _meters[1 - _turn].get_texture()); _turn = 1 - _turn
