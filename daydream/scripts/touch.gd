class_name Touch
extends CanvasLayer
## Fingers: the left half is a stick that appears under your thumb, the right half looks round. Buttons belong to Ui.

const REACH := 92.0
var main
var used := false                       # has anyone touched the screen? (then this is a tablet)
var _pad: Control
var _stick := -1
var _from := Vector2.ZERO
var _at := Vector2.ZERO
var _look := -1
var _seen := Vector2.ZERO                # where the looking finger was last
var _shown := 0.0


func _init() -> void: layer = 4


func _ready() -> void:
	used = DisplayServer.is_touchscreen_available() and not OS.has_feature("pc")
	_pad = Control.new(); _pad.set_anchors_preset(Control.PRESET_FULL_RECT); _pad.mouse_filter = Control.MOUSE_FILTER_IGNORE; _pad.draw.connect(_draw_pad); add_child(_pad)


func _process(delta: float) -> void:
	var was := _shown; _shown = move_toward(_shown, 1.0 if _stick >= 0 else 0.0, delta * 5.0)
	if _shown > 0.0 or was > 0.0: _pad.queue_redraw()
	if main.mode != "play" and _stick >= 0: _drop()


func _drop() -> void: _stick = -1; main.walker.stick = Vector2.ZERO


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		used = true
		if not e.pressed:
			if e.index == _stick: _drop()
			if e.index == _look: _look = -1
		elif main.mode == "play":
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
	if _shown <= 0.0: return
	_pad.draw_circle(_from, REACH, Color(1, 1, 1, 0.10 * _shown)); _pad.draw_arc(_from, REACH, 0, TAU, 56, Color(1, 1, 1, 0.45 * _shown), 2.0, true)
	_pad.draw_circle(_at, 34.0, Color(1, 1, 1, 0.42 * _shown))
