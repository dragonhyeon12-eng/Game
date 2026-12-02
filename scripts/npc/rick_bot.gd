class_name RickBot
extends Node3D
## THE LONG CHASE's chaser: a flat, singing picture (the rickroll, all forty frames of it), always turned to face
## you, gliding down the corridor through whatever's in the way. Same movement calls as the Stalker
## (move_to / watch / speed), so the chase drives it the same way.

const SHEET := preload("res://assets/rickroll/rick_sheet.jpg")
const COLS := 8
const FRAMES := 40
const FPS := 20.0
const HEIGHT := 2.7

var speed := 0.0
var scramble := false          # (the Stalker's; nothing to scramble with)
var _sprite: Sprite3D
var _t := 0.0


func _ready() -> void:
	_sprite = Sprite3D.new()
	_sprite.texture = SHEET
	_sprite.hframes = COLS
	_sprite.vframes = int(ceil(FRAMES / float(COLS)))
	_sprite.pixel_size = HEIGHT / (SHEET.get_height() / float(_sprite.vframes))
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.shaded = false
	_sprite.double_sided = true
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_sprite.position = Vector3(0, HEIGHT * 0.5 + 0.05, 0)
	add_child(_sprite)


## The current frame of the loop (the overlay plays the same one when it has you).
static func frame_at(t: float) -> int:
	return int(t * FPS) % FRAMES


## The region of `frame` on the sheet, for showing it on screen.
static func frame_rect(frame: int) -> Rect2:
	var rows := int(ceil(FRAMES / float(COLS)))
	var w := SHEET.get_width() / float(COLS)
	var h := SHEET.get_height() / float(rows)
	return Rect2((frame % COLS) * w, (frame / COLS) * h, w, h)


func watch(_point: Vector3) -> void:
	pass                       # (it always faces you)


func move_to(target: Vector3, spd: float, delta: float) -> bool:
	var to := target - global_position
	to.y = 0.0
	var d := to.length()
	if d < 0.05:
		speed = 0.0
		return true
	var step := minf(spd * delta, d)
	global_position += to / d * step
	speed = spd
	return d <= step


func _process(delta: float) -> void:
	_t += delta
	_sprite.frame = frame_at(_t)
	# a nextbot's float: a slow bob, and a jitter when it's moving fast
	var jit := 0.03 if speed > 5.0 else 0.0
	_sprite.position = Vector3(randf_range(-jit, jit), HEIGHT * 0.5 + 0.05 + sin(_t * 3.0) * 0.06, 0)
