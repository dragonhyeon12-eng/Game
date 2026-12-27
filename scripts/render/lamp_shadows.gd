class_name LampShadows
extends Node
## HIGH and ULTRA: the lamps nearest you throw real shadows, with an edge that softens the further it falls from what casts it
## (the desktop renderer's; the browser's shadows have one softness). Shadows cost the graphics chip a drawing of the room for
## each lamp, so only a few have them at a time, and they fade in and out as that changes instead of popping.

const MOST := [0, 0, 3, 6]
const REACH := 14.0

var _lamps: Array = []               # [light, had a shadow of its own]
var _t := 0.0


func start(z: Zone) -> void:
	for l in z.find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D:
			l.light_angular_distance = maxf(l.light_angular_distance, 0.5)      # the sun is half a degree wide
			continue
		if l.light_negative or z._owned_by_creature(l):
			continue
		(l as Light3D).light_size = 0.09
		_lamps.append([l, (l as Light3D).shadow_enabled])


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.4
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var near := []
		for e in _lamps:
			if not is_instance_valid(e[0]) or e[1]:
				continue
			var l := e[0] as Light3D
			var d := cam.global_position.distance_to(l.global_position)
			l.set_meta("shade", 0.0)
			if d < REACH and l.is_visible_in_tree() and l.light_energy > 0.05:
				near.append([d - (2.0 if l.shadow_enabled else 0.0), l])       # (one that has it keeps it a little longer)
		near.sort_custom(func(a, b): return a[0] < b[0])
		for i in mini(near.size(), MOST[Settings.tier()]):
			(near[i][1] as Light3D).set_meta("shade", 1.0)
	for e in _lamps:
		if e[1] or not is_instance_valid(e[0]):
			continue
		var l := e[0] as Light3D
		var want: float = l.get_meta("shade", 0.0)
		if want > 0.0 and not l.shadow_enabled:
			l.shadow_enabled = true
			l.shadow_opacity = 0.0
			l.shadow_bias = 0.05
		if l.shadow_enabled:
			l.shadow_opacity = move_toward(l.shadow_opacity, want, delta * 1.6)
			if want == 0.0 and l.shadow_opacity <= 0.0:
				l.shadow_enabled = false
