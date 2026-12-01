class_name PlushEgg
extends Node3D
## The Easter egg: a little plush of a bored-looking guy, sat in a corner of every level, somewhere near where you
## come in. Squeeze him and he ascends - straight up into the sky in a shaft of light, screaming.
## Placed by itself once the level is built: it looks round from the start for two walls that meet.

var zone_type := ""
var _model: Node3D
var _area: Interactable
var _gone := false
var _calm: Node3D
var _rude: Node3D
var _flipping := false


## Come close, and he flips you off. Back off, and he puts it down again.
func _process(_delta: float) -> void:
	if _rude == null or _gone or Game.player == null:
		return
	var near := global_position.distance_to(Game.player.global_position) < 3.8
	if near != _flipping:
		_flip(near)


func _flip(on: bool) -> void:
	_flipping = on
	_rude.visible = on
	_calm.visible = not on
	if on and is_instance_valid(_model):
		_model.scale = Vector3(0.9, 1.15, 0.9)
		create_tween().tween_property(_model, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func place_in(zone: Zone, type: String) -> void:
	if Game.has_flag("plush_" + type) or not Props.has("plush_oc"):
		return
	var egg := PlushEgg.new()
	egg.name = "PlushEgg"
	egg.zone_type = type
	egg.visible = false
	zone.add_child(egg)


func _ready() -> void:
	# the level's collision isn't in the physics space until a step has run
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var spot = _find_corner()
	if spot == null:
		queue_free()
		return
	global_transform = spot
	_model = Node3D.new()             # the pivot he spins and rises on: the calm him, and the rude him
	add_child(_model)
	_calm = Props.instance("plush_oc")
	_model.add_child(_calm)
	Zone.tune_meshes(_calm)
	_rude = Props.instance("plush_oc_finger")
	if _rude:
		_model.add_child(_rude)
		Zone.tune_meshes(_rude)
		_rude.visible = false
	visible = true
	_area = Interactable.create(Vector3(0.5, 0.55, 0.5), func(): return "Squeeze the plush", _ascend, func(): return not _gone)
	_area.position = Vector3(0, 0.25, 0)
	add_child(_area)


func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.hit_back_faces = false
	return space.intersect_ray(q)


## Somewhere two walls meet, 2.5-11 m from the start, in plain sight of it, with floor under it and nothing on it.
func _find_corner() -> Variant:
	var zone := get_parent() as Zone
	var start: Transform3D = zone.player_start()
	if zone.has_method("plush_spot"):
		return zone.call("plush_spot")
	var space := get_world_3d().direct_space_state
	var p0 := start.origin
	var fl := _ray(space, p0 + Vector3(0, 1.0, 0), p0 + Vector3(0, -4.0, 0))
	var floor_y: float = fl.position.y if not fl.is_empty() else p0.y
	var eye := Vector3(p0.x, floor_y + 1.0, p0.z)      # (above tables and sofa backs)
	var head := Vector3(p0.x, floor_y + 1.55, p0.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(zone_type)
	var best: Variant = null
	var best_score := -INF
	for k in 72:
		var a := TAU * (k % 36) / 36.0
		eye.y = floor_y + (1.0 if k < 36 else 0.4)
		var d := Vector3(cos(a), 0, sin(a))
		var h := _ray(space, eye, eye + d * 14.0)
		if h.is_empty():
			continue
		var n: Vector3 = h.normal
		n.y = 0.0
		if n.length() < 0.7:
			continue
		n = n.normalized()
		var base: Vector3 = h.position + n * 0.24
		var tang := Vector3(-n.z, 0, n.x)
		for sgn in [-1.0, 1.0]:
			var h2 := _ray(space, base, base + tang * sgn * 10.0)
			if h2.is_empty():
				continue
			var n2: Vector3 = h2.normal
			n2.y = 0.0
			if n2.length() < 0.7:
				continue
			n2 = n2.normalized()
			if absf(n2.dot(n)) > 0.3 or n2.dot(tang * sgn) > -0.5:
				continue
			var c: Vector3 = h2.position + n2 * 0.22
			var dist := Vector2(c.x - eye.x, c.z - eye.z).length()
			if dist < 2.5 or dist > 11.0:
				continue
			var g := _ray(space, c + Vector3(0, 0.6, 0), c + Vector3(0, -1.5, 0))
			if g.is_empty() or (g.normal as Vector3).y < 0.85 or absf(g.position.y - floor_y) > 0.9:
				continue
			var gy: float = g.position.y
			if not _ray(space, Vector3(c.x, gy + 0.05, c.z), Vector3(c.x, gy + 0.6, c.z)).is_empty():
				continue                                  # under a shelf or a table
			var clear := true
			for off in [Vector3(0.16, 0, 0), Vector3(-0.16, 0, 0), Vector3(0, 0, 0.16), Vector3(0, 0, -0.16)]:
				var probe := Vector3(c.x, gy + 0.25, c.z)
				if not _ray(space, probe, probe + off).is_empty():
					clear = false
					break
			if not clear:
				continue
			var look := Vector3(c.x, gy + 0.3, c.z)
			var sight := _ray(space, head, look)
			if not sight.is_empty() and (sight.position as Vector3).distance_to(look) > 0.35:
				continue                                  # round a corner from the start: not this one
			var score := -absf(dist - 6.0) + rng.randf_range(0.0, 1.5)
			if score > best_score:
				best_score = score
				var out := (n + n2).normalized()
				best = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Vector3(c.x, gy, c.z))
	if best != null:
		return best
	# nowhere two walls meet: just sit him on the floor a little way off to the side
	eye.y = floor_y + 1.0
	for k in 16:
		var a := TAU * k / 8.0 + 0.3
		var dist := 2.2 if k < 8 else 1.4
		var dir := Vector3(cos(a), 0, sin(a))
		if not _ray(space, eye, eye + dir * (dist + 0.3)).is_empty():
			continue
		var c: Vector3 = eye + dir * dist
		var g := _ray(space, c + Vector3(0, 0.6, 0), c + Vector3(0, -1.5, 0))
		if not g.is_empty() and (g.normal as Vector3).y > 0.85:
			var face: Vector3 = (eye - c).normalized()
			return Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)), g.position)
	return null


func _ascend() -> void:
	if _gone:
		return
	if _rude and not _flipping:
		_flip(true)                       # one last gesture on the way up
	_gone = true
	Game.set_flag("plush_" + zone_type)
	var found := 0
	for f in Game.flags:
		if String(f).begins_with("plush_"):
			found += 1
	_area.queue_free()
	var base := global_position
	# the shaft of light he goes up in
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.32
	cm.height = 80.0
	cm.radial_segments = 20
	cm.cap_top = false
	cm.cap_bottom = false
	beam.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(1.0, 0.92, 0.6, 0.0)
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(beam)
	beam.global_position = base + Vector3(0, 40.0, 0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.9, 0.6)
	glow.light_energy = 0.0
	glow.omni_range = 4.0
	glow.shadow_enabled = false
	_model.add_child(glow)
	glow.position = Vector3(0, 0.3, 0)
	# every one of them, all at once
	_all_at_once()
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3(1.25, 0.7, 1.25), 0.1)          # eep
	tw.tween_property(_model, "scale", Vector3(0.9, 1.3, 0.9), 0.12)
	tw.tween_property(_model, "scale", Vector3.ONE, 0.15)
	tw.parallel().tween_property(bm, "albedo_color:a", 0.35, 0.3)
	tw.parallel().tween_property(glow, "light_energy", 2.5, 0.3)
	tw.tween_property(_model, "position:y", 46.0, 3.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_model, "rotation:y", TAU * 7.0, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_model, "rotation:z", 0.35, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(bm, "albedo_color:a", 0.0, 1.0)
	tw.tween_callback(func():
		beam.queue_free()
		queue_free())
	if Game.hud:
		var lines := ["...He's free now.", "He has ascended.", "Goodbye, little guy.", "He was bored of it here anyway."]
		Game.hud.show_thought("%s  (plushes set free: %d)" % [lines[(found - 1) % lines.size()], found], 4.0)


const YELLS := ["plush_auuugh", "plush_cena", "plush_raaar", "plush_no_stop", "plush_good_boy"]
const OUTROS := ["plush_outro", "plush_spiderman", "plush_credits"]
const ALL_AT_ONCE := ["plush_auuugh", "plush_cena", "plush_raaar", "plush_no_stop", "plush_good_boy",
	"plush_outro", "plush_spiderman", "plush_credits", "plush_ak47"]


## A sound on a player of its own (the shared ones get taken by footsteps): it plays to the end, in the zone.
func _own_player(sound: String, db: float) -> AudioStreamPlayer:
	if not Sfx.streams.has(sound):
		return null
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.streams[sound]
	p.volume_db = db
	p.bus = "Master"
	get_parent().add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


## Squeezed: every yell, every outro and the gun, all at the same moment (each a little quieter, so the pile-up
## doesn't just clip). After ten seconds whatever's still going fades out and the level's own sound comes back.
func _all_at_once() -> void:
	var host := get_parent()
	var players: Array[AudioStreamPlayer] = []
	for s in ALL_AT_ONCE:
		if not Sfx.streams.has(s):
			continue
		var p := AudioStreamPlayer.new()          # (kept until the end: the short ones just sit finished)
		p.stream = Sfx.streams[s]
		p.volume_db = -7.0
		p.bus = "Master"
		host.add_child(p)
		p.play()
		players.append(p)
	if players.is_empty():
		return
	var tw := host.create_tween().set_parallel()
	for p in players:
		tw.tween_property(p, "volume_db", -60.0, 3.0).set_delay(10.0)
	tw.chain().tween_callback(func():
		for p in players:
			if is_instance_valid(p):
				p.queue_free())
