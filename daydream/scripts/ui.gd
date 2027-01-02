class_name Ui
extends CanvasLayer
## Everything written over the picture: the start, the menu, what you could do, what you're thinking, and the breath.

const INK := Color(0.36, 0.27, 0.33)
const PALE := Color(0.996, 0.976, 0.955)
var main
var font: Font
var _root: Control
var _veil: ColorRect
var _thought: Label
var _card: Label
var _aim: Label
var _prompt: Button
var _sit: Button
var _menu_b: Button
var _title: Control
var _menu: Control
var _ring: Control
var _breath := -1.0
var _in := true
var _words := false
var _ring_a := 0.0
var _queue: Array = []
var _busy := false
var _said := ""


func _init() -> void: layer = 5


func _ready() -> void:
	font = load("res://fonts/dream.ttf")
	_root = Control.new(); _root.set_anchors_preset(Control.PRESET_FULL_RECT); _root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_root)
	var th := Theme.new(); th.default_font = font; th.default_font_size = 24; _root.theme = th
	_ring = _layer(); _ring.draw.connect(_draw_ring)
	_thought = _text(27, 0.76); _card = _text(40, 0.30); _card.modulate.a = 0.0; _aim = _text(23, 0.115); _aim.modulate.a = 0.0; _aim_back.show_behind_parent = true; _aim_back.mouse_filter = Control.MOUSE_FILTER_IGNORE; _aim.add_child(_aim_back); _aim_back.draw.connect(_behind_aim); _aim.draw.connect(_aim_back.queue_redraw); _thought.modulate.a = 0.0
	_prompt = pill("", func(): main.act()); _root.add_child(_prompt); _place(_prompt, Vector2(0.5, 1.0), Vector2(0, -62)); _prompt.visible = false
	_sit = pill("", func(): main.sit_here(), 20); _root.add_child(_sit); _place(_sit, Vector2(1.0, 1.0), Vector2(-118, -62)); _sit.visible = false
	_menu_b = pill("", func(): main.menu(true), 20); _root.add_child(_menu_b); _place(_menu_b, Vector2(1.0, 0.0), Vector2(-76, 44)); _menu_b.visible = false
	_veil = ColorRect.new(); _veil.color = PALE; _veil.set_anchors_preset(Control.PRESET_FULL_RECT); _veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; _root.add_child(_veil)
	_words_again()


func _layer() -> Control:
	var c := Control.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _root.add_child(c); return c


func _text(size: int, y: float) -> Label:
	var l := Label.new(); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.anchor_left = 0.12; l.anchor_right = 0.88; l.anchor_top = y; l.anchor_bottom = y; l.offset_top = -50; l.offset_bottom = 50
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", Color(1, 0.995, 0.98)); l.add_theme_color_override("font_shadow_color", Color(0.25, 0.14, 0.22, 0.55)); l.add_theme_constant_override("shadow_outline_size", 9); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 1)
	_root.add_child(l); return l


func _place(c: Control, a: Vector2, off: Vector2) -> void:
	c.anchor_left = a.x; c.anchor_right = a.x; c.anchor_top = a.y; c.anchor_bottom = a.y; c.grow_horizontal = Control.GROW_DIRECTION_BOTH; c.grow_vertical = Control.GROW_DIRECTION_BOTH
	c.offset_left = off.x; c.offset_right = off.x; c.offset_top = off.y; c.offset_bottom = off.y


func pill(say: String, act: Callable, size := 24, strong := false) -> Button:
	var b := Button.new(); b.text = say; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", size)
	for s in ["normal", "hover", "pressed"]:
		var x := StyleBoxFlat.new(); x.set_corner_radius_all(40); x.content_margin_left = size * 1.25; x.content_margin_right = size * 1.25; x.content_margin_top = size * 0.5; x.content_margin_bottom = size * 0.55; x.anti_aliasing_size = 1.2
		x.bg_color = Color(0.98, 0.80, 0.38, 0.95) if strong else Color(1.0, 0.985, 0.965, 0.80)
		if s == "hover": x.bg_color = x.bg_color.lightened(0.25)
		if s == "pressed": x.bg_color = x.bg_color.darkened(0.08)
		x.shadow_color = Color(0.3, 0.15, 0.2, 0.12); x.shadow_size = 7; b.add_theme_stylebox_override(s, x)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(c, INK)
	b.pressed.connect(_pressed.bind(act))
	return b


func _pressed(act: Callable) -> void:
	main.sound.play("tap", -10.0); act.call()


func _words_again() -> void:
	_sit.text = Words.t("sit"); _menu_b.text = Words.t("menu")


func swap_language() -> void:
	Keep.lang = "en" if Keep.lang == "ko" else "ko"; Keep.save(); _words_again()
	if _title: title()
	elif _menu: menu(true)
	if main.place and main.place.has_method("words"): main.place.words()


# ---------------------------------------------------------------- the start

func title() -> void:
	if _title: _title.queue_free()
	_veil.move_to_front()
	_title = _layer(); _root.move_child(_title, _veil.get_index()); _menu_b.visible = false
	var box := VBoxContainer.new(); box.alignment = BoxContainer.ALIGNMENT_CENTER; box.add_theme_constant_override("separation", 12); box.set_anchors_preset(Control.PRESET_FULL_RECT); box.mouse_filter = Control.MOUSE_FILTER_IGNORE; _title.add_child(box)
	var big := _line("SOLAS 0:37", 84); var fv := FontVariation.new(); fv.base_font = font; fv.spacing_glyph = 9; big.add_theme_font_override("font", fv); box.add_child(big)
	box.add_child(_line(Words.t("sub"), 23)); box.add_child(_gap(26))
	var on := not Keep.done.is_empty() or Keep.breaths > 0
	box.add_child(_mid(pill(Words.t("resume" if on else "start"), func(): main.begin(), 30, true)))
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 14); row.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(_gap(4)); box.add_child(row)
	row.add_child(pill(Words.t("language"), swap_language, 19))
	if on:
		var b := pill(Words.t("again"), func(): pass, 19); b.pressed.connect(_again.bind(b)); row.add_child(b)
	box.add_child(_gap(18)); var tip := _line(Words.t("tip_touch" if main.touch.used else "tip_keys"), 19); tip.modulate.a = 0.92; box.add_child(tip)
	if _veil.modulate.a > 0.5: veil(0.0, 2.5)


func _again(b: Button) -> void:
	if b.text != Words.t("again_sure"): b.text = Words.t("again_sure"); return
	Keep.again(); main._arrive("station"); main.walker.held = true; title()


## Straight in, without the title.
func board() -> void: _words_again(); main.begin(); veil(0.0, 3.0)


func _line(s: String, size: int) -> Label:
	var l := _text(size, 0.0); _root.remove_child(l); l.text = s; l.custom_minimum_size = Vector2(0, size * 1.3); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return l
func _gap(h: float) -> Control: var c := Control.new(); c.custom_minimum_size.y = h; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
func _mid(c: Control) -> Control: c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; return c


func play() -> void:
	_menu_b.visible = true
	if _title:
		var t := _title; _title = null
		for b in t.find_children("*", "Button", true, false): b.disabled = true
		var w := create_tween(); w.tween_property(t, "modulate:a", 0.0, 1.0); w.tween_callback(t.queue_free)


func menu(on: bool) -> void:
	if _menu: _menu.queue_free(); _menu = null
	_menu_b.visible = not on; _aim.visible = not on; _prompt.visible = false; _sit.visible = false
	if not on: return
	_menu = _layer(); _menu.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new(); dim.color = Color(0.97, 0.90, 0.87, 0.62); dim.set_anchors_preset(Control.PRESET_FULL_RECT); dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; _menu.add_child(dim)
	var box := VBoxContainer.new(); box.alignment = BoxContainer.ALIGNMENT_CENTER; box.set_anchors_preset(Control.PRESET_FULL_RECT); box.add_theme_constant_override("separation", 14); _menu.add_child(box)
	var g := goal_text(main.place.goal()); if g != "": var l := _line(g, 24); l.add_theme_color_override("font_color", INK); l.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; box.add_child(l)
	box.add_child(_mid(pill(Words.t("back"), func(): main.menu(false), 27, true)))
	for k in ["sound", "look", "fisheye", "hiss"]: box.add_child(_mid(_slider(k)))
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 14); box.add_child(row)
	var q := pill(_quality(), func(): pass, 21); q.pressed.connect(func(): Keep.picture = Keep.picture + 1 if Keep.picture < 3 else -1; Keep.fine = 1.0; Keep.save(); main.lens.like(); main.place.like(); q.text = _quality()); row.add_child(q)
	var sm := pill(Words.t("smear_on" if Keep.smear else "smear_off"), func(): pass, 21); sm.pressed.connect(func(): Keep.smear = not Keep.smear; Keep.save(); sm.text = Words.t("smear_on" if Keep.smear else "smear_off")); row.add_child(sm)
	row.add_child(pill(Words.t("language"), swap_language, 21))
	box.add_child(_mid(pill(Words.t("stops"), func(): main.menu(false); choose(func(to): hush(); main.get_up(); main.ride(to)), 21)))
	if not main.place.id in ["train", "station"]: box.add_child(_mid(pill(Words.t("to_train"), func(): main.menu(false); hush(); main.get_up(); main.ride("train"), 21)))
	else: box.add_child(_mid(pill(Words.t("to_title"), func(): get_tree().reload_current_scene(), 21)))


func _quality() -> String: return Words.t("picture") + (Words.t("q%d" % Keep.picture) if Keep.picture >= 0 else Words.t("q_auto") + " (" + Words.t("q%d" % Keep.tier()) + ")")


func _slider(k: String) -> Control:
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 18); var l := Label.new(); l.text = Words.t(k); l.custom_minimum_size.x = 150; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; l.add_theme_color_override("font_color", INK); l.add_theme_font_size_override("font_size", 22); row.add_child(l)
	var s := HSlider.new(); s.custom_minimum_size = Vector2(300, 44); s.min_value = 0.3 if k == "look" else 0.0; s.max_value = 2.2 if k == "look" else 1.0; s.step = 0.01; s.value = {"sound": Keep.volume, "look": Keep.look, "fisheye": Keep.fisheye, "hiss": Keep.hiss}[k]; s.focus_mode = Control.FOCUS_NONE
	var g := StyleBoxFlat.new(); g.bg_color = Color(1, 1, 1, 0.85); g.set_corner_radius_all(6); g.content_margin_top = 5; g.content_margin_bottom = 5; s.add_theme_stylebox_override("slider", g); var f := g.duplicate(); f.bg_color = Color(0.98, 0.80, 0.38); s.add_theme_stylebox_override("grabber_area", f); s.add_theme_stylebox_override("grabber_area_highlight", f)
	var knob := GradientTexture2D.new(); knob.width = 34; knob.height = 34; knob.fill = GradientTexture2D.FILL_RADIAL; knob.fill_from = Vector2(0.5, 0.5); knob.fill_to = Vector2(1.0, 0.5); var gr := Gradient.new(); gr.offsets = [0.0, 0.86, 0.96]; gr.colors = [Color(1, 1, 1), Color(1, 0.98, 0.95), Color(1, 1, 1, 0)]; knob.gradient = gr
	for n in ["grabber", "grabber_highlight"]: s.add_theme_icon_override(n, knob)
	s.value_changed.connect(_slid.bind(k))
	s.drag_ended.connect(func(_c): Keep.save()); row.add_child(s); var pad := Control.new(); pad.custom_minimum_size.x = 80; row.add_child(pad); return row


func _slid(v: float, k: String) -> void:
	match k:
		"sound": Keep.volume = v; main.sound.level(v)
		"look": Keep.look = v
		"fisheye": Keep.fisheye = v; main.lens.like()
		"hiss": Keep.hiss = v; main.lens.like()


## Which stop to get off at.
func choose(act: Callable) -> void:
	main.mode = "menu"; main.walker.held = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _menu: _menu.queue_free()
	_menu_b.visible = false; _prompt.visible = false; _sit.visible = false; _menu = _layer(); _menu.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new(); dim.color = Color(0.97, 0.90, 0.87, 0.68); dim.set_anchors_preset(Control.PRESET_FULL_RECT); dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; _menu.add_child(dim)
	var box := VBoxContainer.new(); box.alignment = BoxContainer.ALIGNMENT_CENTER; box.set_anchors_preset(Control.PRESET_FULL_RECT); box.add_theme_constant_override("separation", 13); _menu.add_child(box)
	var two := GridContainer.new(); two.columns = 3; two.add_theme_constant_override("h_separation", 14); two.add_theme_constant_override("v_separation", 13); two.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(two)
	var all := Keep.line()
	for i in all.size(): var s: String = all[i]; var p := pill("%d  %s" % [i + 1, Words.t(s)], func(): main.menu(false); act.call(s), 22, s == Keep.next_stop()); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; two.add_child(p)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 14); box.add_child(_gap(6)); box.add_child(row)
	row.add_child(pill(Words.t("first"), func(): main.menu(false); Keep.rode = false; act.call("station"), 20)); row.add_child(pill(Words.t("back"), func(): main.menu(false), 20))


# ---------------------------------------------------------------- while you're there

func veil(to: float, time: float) -> void:
	var w := create_tween(); w.tween_property(_veil, "modulate:a", to, time).set_trans(Tween.TRANS_SINE); await w.finished


## Shut, all at once, and it isn't light behind them.
func black(on: bool) -> void: _veil.color = Color(0.010, 0.006, 0.008) if on else PALE; _veil.modulate.a = 1.0 if on else 0.0


func prompt(s: String, small := false) -> void:
	_prompt.visible = s != ""
	if s != "" and _prompt.text != s: _prompt.text = s; _prompt.reset_size(); _place(_prompt, Vector2(0.5, 1.0), Vector2(0, -62))
	_prompt.modulate.a = 0.75 if small else 1.0
	var under := "duck" if main.can_duck() else "sit"; if _sit.text != Words.t(under): _sit.text = Words.t(under); _sit.reset_size(); _place(_sit, Vector2(1.0, 1.0), Vector2(-118, -62))
	_sit.visible = main.mode == "play" and main.walker.seat == null and not main.busy and main.place.can_sit and not main.walker.in_water and s == "" and not main.walker.held


func name_card(s: String) -> void:
	_card.text = s; var w := create_tween(); w.tween_property(_card, "modulate:a", 1.0, 1.4).set_delay(0.6); w.tween_interval(2.0); w.tween_property(_card, "modulate:a", 0.0, 1.8)


## What there is to do here, under the top of the screen: for a while, whenever it changes.
func goal_text(g: Array) -> String: return "" if g.is_empty() else Words.t(g[0]) + ("   %d / %d" % [g[1], g[2]] if g.size() > 2 else "")
## Something dark and soft behind it, so that it can be read against anything.
func _behind_aim() -> void:
	if _aim.text == "": return
	var w := 0.0; var s := _aim.get_theme_font_size("font_size"); var n := maxi(1, _aim.get_line_count()); w = minf(font.get_string_size(_aim.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x, _aim.size.x); var h := n * _aim.get_line_height() + 14.0
	_aim_back.draw_style_box(_soft, Rect2(Vector2((_aim.size.x - w) * 0.5 - 20.0, (_aim.size.y - h) * 0.5), Vector2(w + 40.0, h)))
var _aim_back := Control.new()
var _soft := _softly()
static func _softly() -> StyleBoxFlat: var b := StyleBoxFlat.new(); b.bg_color = Color(0.10, 0.07, 0.11, 0.46); b.set_corner_radius_all(22); b.anti_aliasing = true; return b
var _aims: Tween
func goal(g: Array) -> void:
	if _aims: _aims.kill()
	if g.is_empty(): _aim.modulate.a = 0.0; return
	_aims = create_tween(); _aims.tween_property(_aim, "modulate:a", 0.0, 0.3 if _aim.modulate.a > 0.0 else 0.01); _aims.tween_callback(func(): _aim.text = goal_text(g)); _aims.tween_property(_aim, "modulate:a", 1.0, 0.8); _aims.tween_interval(7.0); _aims.tween_property(_aim, "modulate:a", 0.0, 1.5)


## Something crosses your mind. One at a time, never twice in a row.
func say(k: String, after := 0.0) -> void:
	if k == _said or _queue.any(func(q): return q[0] == k): return
	_queue.append([k, after])
	if not _busy: _next()


## You've gone somewhere else from the menu: what was being said there stays there.
var _saying: Tween
var _moved := 0
func hush() -> void:
	_queue.clear(); _moved += 1; _said = ""
	if _saying and _saying.is_valid(): _saying.set_speed_scale(8.0)


func _next() -> void:
	_busy = true
	while not _queue.is_empty():
		var q: Array = _queue.pop_front(); _said = q[0]; var here := _moved
		if q[1] > 0.0: await get_tree().create_timer(q[1]).timeout
		if here != _moved: continue
		_thought.text = Words.t(q[0]); _saying = create_tween(); _saying.tween_property(_thought, "modulate:a", 1.0, 0.9); _saying.tween_interval(2.2 + _thought.text.length() * (0.10 if Keep.lang == "ko" else 0.045)); _saying.tween_property(_thought, "modulate:a", 0.0, 1.1); await _saying.finished
	_busy = false


func last_words(lines: Array, big: String) -> void:
	await veil(1.0, 5.0)
	for k in lines + [big]:
		var l := _text(46 if k == big else 28, 0.48); l.text = Words.t(k); l.modulate.a = 0.0; l.add_theme_color_override("font_color", INK); l.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0))
		var w := create_tween(); w.tween_property(l, "modulate:a", 1.0, 1.8); w.tween_interval(3.4 if k != big else 4.5); w.tween_property(l, "modulate:a", 0.0, 1.6); await w.finished; l.queue_free()


func quiet() -> void: _queue.clear()


func ring(k: float, going_in: bool, words := false) -> void: _breath = k; _in = going_in; _words = words


func _process(delta: float) -> void:
	var was := _ring_a; _ring_a = move_toward(_ring_a, 1.0 if _breath >= 0.0 and main.mode == "play" else 0.0, delta * 1.2)
	if _ring_a > 0.0 or was > 0.0: _ring.queue_redraw()


## A flower that opens as you breathe in and closes as you breathe out.
func _draw_ring() -> void:
	if _ring_a <= 0.0: return
	var k := smoothstep(0.0, 1.0, clampf(_breath, 0.0, 1.0)); var c := Vector2(_ring.size.x * 0.5, _ring.size.y * 0.60); var r := lerpf(20.0, 46.0, k); var a := _ring_a * 0.34
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8 + k * 0.35); var p := PackedVector2Array(); var n := Vector2(-d.y, d.x)
		for j in 18: var t := TAU * j / 18; p.append(c + d * (r * 0.62 + cos(t) * r * 0.52) + n * sin(t) * r * 0.27)
		_ring.draw_colored_polygon(p, Color(1, 0.985, 0.96, a))
	_ring.draw_circle(c, lerpf(6.0, 10.0, k), Color(1.0, 0.82, 0.36, _ring_a * 0.85))
	if _words:
		var s := Words.t("in" if _in else "out"); var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x; var at := c + Vector2(-w * 0.5, 92)
		_ring.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 8, Color(0.25, 0.14, 0.22, 0.20 * _ring_a)); _ring.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1, 1, 1, 0.92 * _ring_a))
