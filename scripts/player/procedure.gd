class_name Procedure
extends Node
## Disobedience. The dream has a procedure, and somebody is watching whether you follow it. Stand there doing
## nothing for five minutes, throw things about, spin on the spot, jump like a maniac - you're warned once.
## Do it again and you're taken away (Game.disobey). Some things aren't warned: backing out of somewhere you've
## just been let into (the sea cave, the vent behind the stairs) - the zones report those themselves.

const STILL_WARN := 240.0
const STILL_SEND := 300.0
const SPIN_TURNS := 3.0          # whole turns...
const SPIN_WINDOW := 5.0         # ...inside this many seconds
const JUMPS := 10
const JUMP_WINDOW := 10.0
const THROWS := 5
const THROW_WINDOW := 25.0

var _t := 0.0
var _still := 0.0
var _still_warned := false
var _jumps: Array[float] = []
var _throws: Array[float] = []
var _turns: Array = []           # [time, yaw change]
var _last_yaw := 0.0
var _warned_at := -1000.0
var _zone_seen := ""
var enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func watching() -> bool:
	return enabled and Game.mode == "game" and not Game.in_sequence and not Game.title_preview \
		and Game.zone != null and not Game.zone_type in ["destination", "bedroom_morning", "fall", ""] and not Game.zone_type in Game.PUNISHMENTS \
		and Game.player != null and not Game.player.controls_locked


func note_jump() -> void:
	if watching():
		_jumps.append(_t)
		_trim(_jumps, JUMP_WINDOW)
		if _jumps.size() >= JUMPS:
			_jumps.clear()
			_strike("jumping")


func note_throw() -> void:
	if watching():
		_throws.append(_t)
		_trim(_throws, THROW_WINDOW)
		if _throws.size() >= THROWS:
			_throws.clear()
			_strike("throwing")


func _trim(list: Array[float], window: float) -> void:
	while not list.is_empty() and _t - list[0] > window:
		list.pop_front()


func _physics_process(delta: float) -> void:
	_t += delta
	var pl := Game.player
	if pl == null:
		return
	if Game.zone_type != _zone_seen:        # a new place: a clean slate (but not a second warning)
		_zone_seen = Game.zone_type
		_still = 0.0
		_still_warned = false
		_turns.clear()
		_jumps.clear()
		_throws.clear()
		_last_yaw = pl.rotation.y
	if not watching():
		_last_yaw = pl.rotation.y
		return
	# standing still
	var moving := Vector2(pl.velocity.x, pl.velocity.z).length() > 0.08 \
		or Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.1
	_still = 0.0 if moving else _still + delta
	if _still > STILL_WARN and not _still_warned:
		_still_warned = true
		_warn("Are you still there? Please continue.")
	if _still > STILL_SEND:
		_still = 0.0
		Game.disobey("idle")
		return
	# spinning on the spot
	var dy := wrapf(pl.rotation.y - _last_yaw, -PI, PI)
	_last_yaw = pl.rotation.y
	if absf(dy) > 0.0005:
		_turns.append([_t, dy])
	while not _turns.is_empty() and _t - float(_turns[0][0]) > SPIN_WINDOW:
		_turns.pop_front()
	var sum := 0.0
	for e in _turns:
		sum += float(e[1])
	if absf(sum) > TAU * SPIN_TURNS:
		_turns.clear()
		_strike("spinning")


func _strike(what: String) -> void:
	if _t - _warned_at < 90.0:
		Game.disobey(what)
		return
	_warned_at = _t
	var lines := {"jumping": "Please stop jumping. Please follow procedure.",
		"throwing": "Please stop throwing things. Please follow procedure.",
		"spinning": "Please stop that. Please follow procedure."}
	_warn(lines.get(what, "Please follow procedure."))


func _warn(text: String) -> void:
	Sfx.play("ding", -4.0, 0.7)
	Sfx.play("static_burst", -18.0)
	Game.hud.show_hint(text.to_upper(), 5.0)
