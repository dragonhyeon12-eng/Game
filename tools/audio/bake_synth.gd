extends Node
## Do the sound synthesis here, once, instead of on every player's device at every start: runs all of Sfx's
## synthesis (80 effects, 9 music tracks) and saves the results, QOA-compressed (a fifth of the size, loops stay
## sample-exact, almost free to decode), as assets/audio/synth/*.res, which Sfx loads. The maths in sfx.gd is still
## the source: change a sound there, then run this again.
##   godot --headless --path . res://tools/audio/bake_synth.tscn

const OUT := "res://assets/audio/synth/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Sfx._rng.seed = 1337                       # (as at startup: the same sounds every time)
	Sfx.streams.clear()
	Sfx._build_all()
	var lib := Resource.new()
	var raw := 0
	for n in Sfx.streams:
		var st = Sfx.streams[n]
		if st is AudioStreamWAV:
			raw += st.data.size()
			var q := _qoa(st)
			lib.set_meta(n, st if _noise_db(st, q) > -13.0 else q)     # (a few sharp cracks don't survive it: kept whole)
	ResourceSaver.save(lib, OUT + "effects.res", ResourceSaver.FLAG_COMPRESS)
	for t in Sfx.TRACKS:
		var w := Sfx._to_wav(Sfx._track_data(t), true)
		raw += w.data.size()
		ResourceSaver.save(_qoa(w), OUT + "music_%s.res" % t, ResourceSaver.FLAG_COMPRESS)
		print("baked %s (%.1f s)" % [t, w.get_length()])
	var out := 0
	for f in DirAccess.get_files_at(OUT):
		out += FileAccess.get_file_as_bytes(OUT + f).size()
	print("synth baked: %.1f MB of samples -> %.2f MB" % [raw / 1e6, out / 1e6])
	get_tree().quit()


## How loud the difference is next to the sound itself.
static func _noise_db(a: AudioStreamWAV, b: AudioStreamWAV) -> float:
	var pa := a.instantiate_playback()
	var pb := b.instantiate_playback()
	pa.start(0.0)
	pb.start(0.0)
	var fa := pa.mix_audio(1.0, 16384)
	var fb := pb.mix_audio(1.0, 16384)
	var sig := 0.0
	var err := 0.0
	for i in mini(fa.size(), fb.size()):
		sig += fa[i].x * fa[i].x
		err += pow(fa[i].x - fb[i].x, 2.0)
	return 10.0 * log(maxf(err / maxf(sig, 1e-9), 1e-9)) / log(10.0)


static func _qoa(w: AudioStreamWAV) -> AudioStreamWAV:
	var tmp := "user://bake_tmp.wav"
	w.save_to_wav(tmp)
	var q := AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(tmp), {"compress/mode": 2, "force/mono": false,
		"force/8_bit": false, "force/max_rate": false, "edit/trim": false, "edit/normalize": false, "edit/loop_mode": 0})
	q.loop_mode = w.loop_mode
	q.loop_begin = w.loop_begin
	q.loop_end = w.loop_end
	return q
