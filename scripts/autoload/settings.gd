extends Node
## Player options (including the accessibility controls for horror intensity) and input bindings.
## Stored in user://settings.cfg, separate from progress.

signal changed

const PATH := "user://settings.cfg"

var mouse_sensitivity := 1.0
var invert_y := false
var fov := 80.0
var head_bob := true
var camera_effects := true
## 0..1: vignette/grain/desaturation/flicker depth/red flash.
var visual_intensity := 1.0
## Epilepsy-safe mode: no flashing, strobing or flicker anywhere (overrides visual_intensity's flashing parts).
var epilepsy_safe := false
## 0..1: drone, knocks, hum intensity.
var audio_intensity := 1.0
var master_volume := 0.8
var music_volume := 0.6
var text_scale := 1.0
var show_dread_meter := true
var menu_corruption := true
var self_unpause := true
## Graphics: LOW, MEDIUM, HIGH or ULTRA (what each one turns on: docs/RENDERING.md). `quality >= 1` means "not LOW".
enum {LOW, MEDIUM, HIGH, ULTRA}
var quality := 0.0 if OS.has_feature("web") else 2.0
## Which meaning of `quality` a saved file has (0: before the four tiers, when 1 was HIGH and ULTRA a switch of its own).
var graphics_version := 1
## 3D resolution: 1 = full, 0.5 = half (much faster on phones; the HUD stays sharp).
var render_scale := (0.65 if DisplayServer.is_touchscreen_available() else 0.8) if OS.has_feature("web") else 1.0
## LOW: the 3D picture's sharpness follows the frame rate (RangeRender works it out), below what render_scale says.
var auto_resolution := true
## Where that had got to (1: not lowered), so the next session starts there.
var auto_res := 1.0
## Draw distance (see RangeRender): 0 = AUTO (follows the frame rate), 1 = NEAR, 2 = MEDIUM, 3 = FAR, 4 = FULL.
var draw_distance := 0.0
## Where AUTO had got to, in metres (0: not worked out yet), so the next session starts there.
var auto_distance := 0.0
var show_objectives := true
## How many times the waking-up sequence has been seen (after the first, it can be skipped).
var deaths_seen := 0
## On-screen touch controls: 0 = automatic (when there is a touch screen), 1 = always, 2 = never.
var touch_controls := 0.0
## 0 = English, 1 = 한국어 (see Loc). Until it's chosen, it follows the system / browser language.
var language := 1.0 if OS.get_locale_language() == "ko" else 0.0

const KEYS := ["mouse_sensitivity", "invert_y", "fov", "head_bob", "camera_effects", "visual_intensity",
	"audio_intensity", "master_volume", "music_volume", "text_scale", "show_dread_meter", "menu_corruption", "self_unpause", "quality", "graphics_version", "show_objectives", "deaths_seen", "touch_controls", "language", "epilepsy_safe", "render_scale", "auto_resolution", "auto_res", "draw_distance", "auto_distance"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	load_settings()
	get_viewport().size_changed.connect(apply_resolution)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		var migrate := not cfg.has_section_key("settings", "render_scale")
		for k in KEYS:
			set(k, cfg.get_value("settings", k, get(k)))
		if migrate and OS.has_feature("web"):
			quality = 0.0     # settings saved before the performance pass: start the browser on LOW
		elif not cfg.has_section_key("settings", "graphics_version"):
			quality = 3.0 if cfg.get_value("settings", "super_shaders", false) else (2.0 if quality >= 1.0 else 0.0)
		graphics_version = 1
	apply()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in KEYS:
		cfg.set_value("settings", k, get(k))
	cfg.save(PATH)


func apply() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
	var t := tier()
	var vp := get_viewport()
	if vp:
		# (TAA is what makes ULTRA's noisy effects - volumetric fog, reflections - settle into a still picture)
		vp.msaa_3d = Viewport.MSAA_2X if t == ULTRA else Viewport.MSAA_DISABLED
		vp.use_taa = t == ULTRA
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		apply_resolution()
		vp.positional_shadow_atlas_size = [1024, 2048, 4096, 4096][t]
		vp.mesh_lod_threshold = [5.0, 2.0, 1.0, 0.7][t]     # LOW: models drop to simpler versions sooner
	# how many samples soften a shadow's edge (LOW: one)
	var soft: int = [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][t]
	RenderingServer.directional_soft_shadow_filter_set_quality(soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096, 4096][t], true)
	# the desktop renderer's own effects (areas switch them on: Zone.make_env); here, how finely each is worked out
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW,
		RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][t], t < HIGH, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_volumetric_fog_volume_size([48, 48, 64, 128][t], [48, 48, 64, 96][t])
	RenderingServer.environment_set_volumetric_fog_filter_active(t >= HIGH)
	RenderingServer.sub_surface_scattering_set_quality([RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED,
		RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_LOW, RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM,
		RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_HIGH][t])
	changed.emit()


## The graphics setting as a whole number: LOW, MEDIUM, HIGH or ULTRA.
func tier() -> int:
	return clampi(roundi(quality), LOW, ULTRA)


## The desktop renderer (Forward+), which has effects the browser's doesn't: volumetric fog, SSR, SDFGI, shadows that soften.
func modern() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


const TIER_NAMES := ["LOW", "MEDIUM", "HIGH", "ULTRA"]
const RES_MIN := 0.35
const WEB_PIXELS := 1250000.0        # a tablet's screen has 4 million: far more than its chip can light sixty times a second


## The share of the screen's resolution the 3D picture is drawn at (the text on top stays sharp).
func resolution() -> float:
	var s := clampf(render_scale, 0.5, 1.0)
	if quality >= 1.0 or not auto_resolution:
		return s
	if OS.has_feature("web"):
		var px := Vector2(get_window().size)
		if px.x * px.y > 0.0:
			s = minf(s, sqrt(WEB_PIXELS / (px.x * px.y)))
	return maxf(s * clampf(auto_res, 0.5, 1.0), RES_MIN)


func apply_resolution() -> void:
	var vp := get_viewport()
	if vp and not is_equal_approx(vp.scaling_3d_scale, resolution()):
		vp.scaling_3d_scale = resolution()


## How strong flashing/flicker/distortion effects may be: 0 in epilepsy-safe mode.
func visual() -> float:
	return 0.0 if epilepsy_safe else visual_intensity


## May lights flicker, spark or strobe at all?
func flashing_ok() -> bool:
	return not epilepsy_safe


func set_value(key: String, value) -> void:
	set(key, value)
	save_settings()
	apply()


# ------------------------------------------------------------------ input

func _add(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for e in events:
		InputMap.action_add_event(action, e)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func _axis(axis: JoyAxis, dir: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = dir
	return e


func _setup_input() -> void:
	_add("move_forward", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1)])
	_add("move_back", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1)])
	_add("move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1)])
	_add("move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1)])
	_add("look_left", [_axis(JOY_AXIS_RIGHT_X, -1)])
	_add("look_right", [_axis(JOY_AXIS_RIGHT_X, 1)])
	_add("look_up", [_axis(JOY_AXIS_RIGHT_Y, -1)])
	_add("look_down", [_axis(JOY_AXIS_RIGHT_Y, 1)])
	_add("jump", [_key(KEY_SPACE), _pad(JOY_BUTTON_A)])
	_add("sprint", [_key(KEY_SHIFT), _pad(JOY_BUTTON_LEFT_STICK)])
	_add("crouch", [_key(KEY_CTRL), _key(KEY_C), _pad(JOY_BUTTON_RIGHT_STICK)])
	_add("interact", [_key(KEY_E), _key(KEY_F), _pad(JOY_BUTTON_X)])
	_add("manifest", [_key(KEY_Q), _pad(JOY_BUTTON_LEFT_SHOULDER)])
	_add("use_item", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1)])
	_add("throw_item", [_mouse(MOUSE_BUTTON_RIGHT), _axis(JOY_AXIS_TRIGGER_LEFT, 1)])
	_add("cycle_next", [_mouse(MOUSE_BUTTON_WHEEL_UP), _pad(JOY_BUTTON_DPAD_RIGHT)])
	_add("cycle_prev", [_mouse(MOUSE_BUTTON_WHEEL_DOWN), _pad(JOY_BUTTON_DPAD_LEFT)])
	_add("wake", [_key(KEY_T), _pad(JOY_BUTTON_DPAD_UP)])
	_add("notebook", [_key(KEY_N), _key(KEY_TAB), _pad(JOY_BUTTON_BACK)])
	_add("pause", [_key(KEY_ESCAPE), _key(KEY_P), _pad(JOY_BUTTON_START)])
	_add("choice_1", [_key(KEY_1)])
	_add("choice_2", [_key(KEY_2)])
	_add("choice_3", [_key(KEY_3)])
	_add("choice_4", [_key(KEY_4)])
	_add("choice_5", [_key(KEY_5)])
