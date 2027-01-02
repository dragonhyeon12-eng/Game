class_name Touch
extends CanvasLayer
## Fingers: the left half is a stick that appears under your thumb, the right half looks round. Running and jumping are here too, since they need a second finger (the engine's
## own buttons only listen to the first). The other buttons belong to Ui.

const REACH := 92.0
const R := 46.0
const JUMP := Vector2(-88, -168)        # from the bottom right corner
const RUN := Vector2(-202, -146)
var main
var used := false                       # has anyone touched the screen? (then this is a tablet)
var _pad: Control
var _stick := -1
var _from := Vector2.ZERO
var _at := Vector2.ZERO
var _look := -1
var _seen := Vector2.ZERO                # where the looking finger was last
var _shown := 0.0
var _hop := 0.0                          # the jump button, lit for a moment
var _sign: Array = []
var _bar := 0.0


func _init() -> void: layer = 4


func _ready() -> void:
	used = DisplayServer.is_touchscreen_available() and not OS.has_feature("pc")
	_pad = Control.new(); _pad.set_anchors_preset(Control.PRESET_FULL_RECT); _pad.mouse_filter = Control.MOUSE_FILTER_IGNORE; _pad.draw.connect(_draw_pad); add_child(_pad)


func _process(delta: float) -> void:
	var was := _shown; _shown = move_toward(_shown, 1.0 if _stick >= 0 else 0.0, delta * 5.0)
	var w: Walker = main.walker; _hop = maxf(0.0, _hop - delta * 4.0); _bar = move_toward(_bar, 1.0 if w.stamina < 0.995 and main.mode == "play" and w.seat == null else 0.0, delta * 2.0)
	var sign := [_buttons(), w.run, w.in_water, w.tired, _hop, _bar, snappedf(w.stamina, 0.004), Keep.lang]
	if _shown > 0.0 or was > 0.0 or sign != _sign: _sign = sign; _pad.queue_redraw()
	if main.mode != "play" and _stick >= 0: _drop()


## Are the two buttons there?
func _buttons() -> bool: return used and main.mode == "play" and not main.busy and not main.walker.held and main.walker.seat == null


## One of them, if that's where the finger went.
func _button(at: Vector2) -> void:
	if not _buttons(): return
	if at.distance_to(_pad.size + JUMP) < R + 8.0: main.walker.jump(); _hop = 1.0
	elif at.distance_to(_pad.size + RUN) < R + 8.0 and not main.walker.tired and not main.walker.in_water: main.walker.run = not main.walker.run


func _round(at: Vector2, say: String, lit: bool, a: float) -> void:
	var c := _pad.size + at; _pad.draw_circle(c, R, Color(0.98, 0.80, 0.38, 0.92 * a) if lit else Color(1.0, 0.985, 0.965, 0.72 * a), true, -1.0, true)
	var f: Font = main.ui.font; var z := 20; var wide := f.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; _pad.draw_string(f, c + Vector2(-wide * 0.5, 7), say, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(Ui.INK, a))


func _drop() -> void: _stick = -1; main.walker.stick = Vector2.ZERO


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		used = true
		if not e.pressed:
			if e.index == _stick: _drop()
			if e.index == _look: _look = -1
		elif main.mode == "play":
			_button(e.position)              # (and the same finger can go on to look round)
			if e.position.x < _pad.size.x * 0.45 and _stick < 0: _stick = e.index; _from = e.position; _at = e.position
			elif _look < 0: _look = e.index; _seen = e.position
	elif e is InputEventScreenDrag:
		if e.index == _stick:
			_at = e.position; var d := _at - _from
			if d.length() > REACH: _from = _at - d.normalized() * REACH; d = _at - _from
			d /= REACH; main.walker.stick = d * (clampf((d.length() - 0.10) / 0.80, 0.0, 1.0) / maxf(d.length(), 0.001))
		elif e.index == _look:
			# (measured here, finger by finger. With two down, the browser engine's own `relative` can be the distance between them, and the view goes flying)
			var d: Vector2 = e.position - _seen; _seen = e.position
			if main.mode == "play": main.walker.turn(d * 1.9)


func _input(e: InputEvent) -> void:            # (letting go counts wherever the finger is)
	if e is InputEventScreenTouch and not e.pressed:
		if e.index == _stick: _drop()
		if e.index == _look: _look = -1


func _draw_pad() -> void:
	var w: Walker = main.walker
	if _bar > 0.0:                          # breath: a thin line, only when some of it's gone
		var c := Vector2(_pad.size.x * 0.5, _pad.size.y - 124.0); var c2 := Color(1.0, 0.62, 0.50) if w.tired else Color(1.0, 0.86, 0.48)
		_pad.draw_line(c - Vector2(84, 0), c + Vector2(84, 0), Color(0.25, 0.16, 0.22, 0.30 * _bar), 9.0, true); _pad.draw_line(c - Vector2(82, 0), c + Vector2(-82 + 164.0 * w.stamina, 0), Color(c2, 0.92 * _bar), 5.0, true)
	if _buttons():
		_round(JUMP, Words.t(("climb" if w.place and w.place.brink else "dive") if w.in_water else "jump"), _hop > 0.0, 1.0); _round(RUN, Words.t("run"), w.run, 0.4 if w.tired or w.in_water else 1.0)
	if _shown <= 0.0: return
	_pad.draw_circle(_from, REACH, Color(1, 1, 1, 0.10 * _shown)); _pad.draw_arc(_from, REACH, 0, TAU, 56, Color(1, 1, 1, 0.45 * _shown), 2.0, true)
	_pad.draw_circle(_at, 34.0, Color(1, 1, 1, 0.42 * _shown))
