class_name Sound
extends Node
## Music that melts from one place into the next, the air of each place, and small sounds.

var _music: Array = []
var _air: AudioStreamPlayer
var _pool: Array = []
var _on := 0
var _now := ""
var _melt: Tween
var _small := {}
var _air_now := ""
const NOTES := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21]      # (everything that chimes is in the music's own scale)


func _ready() -> void:
	for i in 2: var p := AudioStreamPlayer.new(); p.volume_db = -60; add_child(p); _music.append(p)
	_air = AudioStreamPlayer.new(); _air.volume_db = -60; add_child(_air)
	for i in 10: var p := AudioStreamPlayer.new(); add_child(p); _pool.append(p)


func level(v: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001))); AudioServer.set_bus_mute(0, v < 0.005)


func _file(n: String) -> AudioStream:
	var p := "res://audio/%s.ogg" % n
	return load(p) if ResourceLoader.exists(p) else null


## In a browser every sound is handed over whole, and the browser keeps it. So small ones are loaded once and held on to,
## and long ones are taken back when they're done (tools/web/build.sh adds daydreamForget to the engine's script).
func _let_go(s: AudioStream) -> void:
	if s and OS.has_feature("web"): JavaScriptBridge.eval("window.daydreamForget && daydreamForget('%d')" % s.get_instance_id(), true)


func arrive(tune: String, air: String) -> void:
	if tune != _now:
		_now = tune; var old: AudioStreamPlayer = _music[_on]; _on = 1 - _on; var p: AudioStreamPlayer = _music[_on]; p.stream = _file("music_" + tune)
		if p.stream: p.stream.loop = true; p.volume_db = -30; p.play()
		if _melt: _melt.kill()
		_melt = create_tween().set_parallel(); var w := _melt; w.tween_property(old, "volume_db", -60.0, 3.0); w.tween_property(p, "volume_db", -5.0, 3.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); w.chain().tween_callback(func(): old.stop(); _let_go(old.stream); old.stream = null)
	else: create_tween().tween_property(_music[_on], "volume_db", -5.0, 3.0)
	if air != _air_now:
		_air_now = air; _air.stop(); _let_go(_air.stream); _air.stream = _file("air_" + air) if air != "" else null
		if _air.stream: _air.stream.loop = true; _air.volume_db = -40; _air.play(); create_tween().tween_property(_air, "volume_db", -9.0, 3.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func hush() -> void: create_tween().tween_property(_music[_on], "volume_db", -18.0, 1.4)


func play(n: String, db := -6.0, pitch := 1.0) -> void:
	if not _small.has(n): _small[n] = _file(n)
	var s: AudioStream = _small[n]
	if s == null: return
	for p: AudioStreamPlayer in _pool:
		if not p.playing: p.stream = s; p.volume_db = db; p.pitch_scale = pitch; p.play(); return


var _foot := 0
func step(under: String) -> void:                       # (four of each, never the same one twice running)
	_foot = (_foot + 1 + randi() % 3) % 4; play("step_%s%d" % [under, _foot + 1], -15.0 + randf() * 2.5, randf_range(0.93, 1.06))


func note(i: int, n := "bell", db := -9.0) -> void: play(n, db, pow(2.0, (NOTES[posmod(i, NOTES.size())] + 12 * floori(float(i) / NOTES.size())) / 12.0))


func bloom(k: int) -> void:
	for i in 3:
		note((k * 2 + i * 2) % 8, "bell", -15.0 + i); await get_tree().create_timer(0.16 + 0.05 * i).timeout
