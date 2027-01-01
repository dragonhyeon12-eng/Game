class_name Sound
extends Node
## Music that melts from one place into the next, the air of each place, and small sounds.

var _music: Array = []
var _airs: Array = []                                   # two of the same one, at different places in it
var _which := 0
var _turn := 0.0                                        # until the other one takes over
var _been := 0.0                                        # how long this tune's been going
var _rest := 0.0                                        # how much longer it's quiet
var _pool: Array = []
var _on := 0
var _now := ""
var _melt: Tween
var _small := {}
var _air_now := ""
const NOTES := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21]      # (everything that chimes is in the music's own scale)


func _ready() -> void:
	for i in 2: var p := AudioStreamPlayer.new(); p.volume_db = -60; add_child(p); _music.append(p)
	for i in 2: _airs.append(_player(-60.0))
	for i in 14: _pool.append(_player(0.0))


func level(v: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001))); AudioServer.set_bus_mute(0, v < 0.005)


func _file(n: String) -> AudioStream:
	var p := "res://audio/%s.ogg" % n
	return load(p) if ResourceLoader.exists(p) else null


## In a browser every sound is handed over whole, and the browser keeps it. So small ones are loaded once and held on to,
## and long ones are taken back when they're done (tools/web/build.sh adds daydreamForget to the engine's script).
func _let_go(s: AudioStream) -> void:
	if s and OS.has_feature("web"): JavaScriptBridge.eval("window.daydreamForget && daydreamForget('%d')" % s.get_instance_id(), true)


func arrive(tune: String, air: String) -> void:
	_been = 0.0; _rest = 0.0
	if tune != _now:
		_now = tune; var old: AudioStreamPlayer = _music[_on]; _on = 1 - _on; var p: AudioStreamPlayer = _music[_on]; p.stream = _file("music_" + tune)
		if p.stream: p.stream.loop = true; p.volume_db = -30; p.play()
		if _melt: _melt.kill()
		_melt = create_tween().set_parallel(); var w := _melt; w.tween_property(old, "volume_db", -60.0, 3.0); w.tween_property(p, "volume_db", -5.0, 3.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); w.chain().tween_callback(func(): old.stop(); _let_go(old.stream); old.stream = null)
	else:
		if not _music[_on].playing: _music[_on].play()
		create_tween().tween_property(_music[_on], "volume_db", -5.0, 3.0)
	if air != _air_now:
		_air_now = air; var was: AudioStream = _airs[0].stream; for p in _airs: _ease(p, -60.0, 0.9)
		var late := _airs.duplicate(); _airs = [_player(-60.0), _player(-60.0)]; get_tree().create_timer(1.0).timeout.connect(func(): for p in late: p.stop(); p.queue_free(); _let_go(was))
		if air != "": var s := _file("air_" + air); for p in _airs: p.stream = s
		if _airs[0].stream: _airs[0].stream.loop = true; _which = 1; _next_air(3.0)


func _player(db: float) -> AudioStreamPlayer: var p := AudioStreamPlayer.new(); p.volume_db = db; add_child(p); return p
func _ease(p: AudioStreamPlayer, db: float, t: float) -> void:
	if p.has_meta("tw"): p.get_meta("tw").kill()
	var w := create_tween(); p.set_meta("tw", w); w.tween_property(p, "volume_db", db, t).set_ease(Tween.EASE_OUT if db > p.volume_db else Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC); if db < -50.0: w.tween_callback(p.stop)


## The air of a place is half a minute long. So that the same bird isn't there on the dot every half a minute, it's never let go round:
## before it does, it melts into itself from somewhere else in it.
func _next_air(t: float) -> void:
	var old: AudioStreamPlayer = _airs[_which]; _which = 1 - _which; var p: AudioStreamPlayer = _airs[_which]; var long: float = p.stream.get_length(); var at := randf() * long
	if old.playing and absf(at - old.get_playback_position()) < 6.0: at = fposmod(at + long * 0.5, long)
	p.volume_db = -40.0; p.pitch_scale = randf_range(0.97, 1.03); p.play(at); _ease(p, -9.0, t); _turn = long * randf_range(0.42, 0.80); if old.playing: _ease(old, -60.0, t * 1.5)


## And a tune has a rest after it's been round twice: half a minute with only the air, then it begins again.
func _process(delta: float) -> void:
	if _airs[_which].stream: _turn -= delta; if _turn < 0.0: _next_air(5.0)
	var p: AudioStreamPlayer = _music[_on]; if p.stream == null: return
	if _rest > 0.0:
		_rest -= delta; if _rest <= 0.0: _been = 0.0; p.volume_db = -30.0; p.play(); create_tween().tween_property(p, "volume_db", -5.0, 4.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		return
	var was := _been; _been += delta; var end := p.stream.get_length() * 2.0
	if was < end - 7.0 and _been >= end - 7.0: create_tween().tween_property(p, "volume_db", -60.0, 7.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	if _been >= end: p.stop(); _rest = randf_range(18.0, 34.0)


func hush() -> void: create_tween().tween_property(_music[_on], "volume_db", -18.0, 1.4)


const TUNED := ["bell", "whistle", "hum", "chirp", "chirp_l", "chirp_r", "chime", "pips", "phone_ring"]          # (these are notes: they stay where they are)
var _last := {}
var heard = null                                        # (a list, when a test wants to know what was played and when)
func play(n: String, db := -6.0, pitch := 1.0) -> void:
	if heard != null: heard.append([n, Engine.get_physics_frames(), db])
	if not _small.has(n): _small[n] = _file(n)
	var s: AudioStream = _small[n]; var now := Engine.get_physics_frames(); var tuned := n in TUNED
	if s == null or not tuned and now - _last.get(n, -99) < 3: return          # (twice in the same moment is only louder)
	_last[n] = now; if not tuned and pitch == 1.0: pitch = randf_range(0.965, 1.035); db += randf_range(-1.5, 0.5)          # (nothing real sounds the same twice)
	var free: AudioStreamPlayer = null; var same: Array = []
	for p: AudioStreamPlayer in _pool:
		if p.playing and p.stream == s: same.append(p)
		elif not p.playing and free == null: free = p
	if same.size() >= (6 if tuned else 3) or free == null:          # (too many of it, or too much at once: the one that's nearly over makes room)
		var l: Array = same if not same.is_empty() else _pool; free = l.reduce(func(a, b): return a if a.get_playback_position() / a.stream.get_length() > b.get_playback_position() / b.stream.get_length() else b); free.stop()
	free.stream = s; free.volume_db = db; free.pitch_scale = pitch; free.play()


var _foot := 0
func step(under: String) -> void:                       # (four of each, never the same one twice running)
	_foot = (_foot + 1 + randi() % 3) % 4; play("step_%s%d" % [under, _foot + 1], -15.0 + randf() * 2.5, randf_range(0.93, 1.06))


func note(i: int, n := "bell", db := -9.0) -> void: play(n, db, pow(2.0, (NOTES[posmod(i, NOTES.size())] + 12 * floori(float(i) / NOTES.size())) / 12.0))


func bloom(k: int) -> void:
	for i in 3:
		note((k * 2 + i * 2) % 8, "bell", -15.0 + i); await get_tree().create_timer(0.16 + 0.05 * i).timeout
