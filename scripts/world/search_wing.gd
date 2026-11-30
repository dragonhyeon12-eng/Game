class_name SearchWing
extends Node3D
## A wing of rooms to hunt through: a long corridor, fourteen rooms off it behind shut doors, and in every room
## drawers, cabinets, lockers and boxes to go through one by one. What you came for is in one of them (a
## different one every dream); the rest hold rubbish - and now and then something worth having (pills, a music
## box). A clipboard by the door gives you half a clue. One or two doors are locked.
##
## It's built well away from the rest of its realm and reached through a door that takes you there (it's a
## dream: the stores are bigger than the building). Zone.search_wing() builds one and its door back.
##
## style: {
##   "name": "PLANT & STORAGE",              the sign over the door
##   "wall": Color, "wall_s": "concrete",    walls and their surface
##   "floor": Color, "floor_s": "concrete",
##   "ceil": Color, "light": Color,
##   "door": Color,
##   "containers": [[slot, "cabinet", Vector3(w, h, d)], ...],   searchable furniture (model, what it's called, size)
##   "decor": [[slot, Vector3(w, h, d)], ...],                    furniture that's just there
##   "junk": ["Old invoices.", ...],                              what you find instead
##   "rooms": ["STORE", "PLANT", ...],                            what the rooms are called
## }
## item: {"flag": "deep_handle", "name": "LEVER HANDLE", "found": "A lever handle...", "take": Callable (optional)}

const PITCH := 4.8          # one room along the corridor
const CW := 1.4             # half the corridor's width
const D := 4.6              # a room's depth from the corridor
const H := 2.7
const PER_SIDE := 7

var zone: Zone
var origin := Vector3.ZERO
var style := {}
var item := {}
var back_xf := Transform3D.IDENTITY     # where the way out leaves you
var _rng := RandomNumberGenerator.new()
var _flicker: Array = []                # [OmniLight3D, base energy, phase]
var _t := 0.0
var _containers: Array = []             # {"node": Interactable, "name": String, "room": int, "holds": "", "searched": bool}
var _busy := false


func entry_xf() -> Transform3D:
	return Transform3D(Basis.IDENTITY, origin + Vector3(0, 0.05, -1.0))     # just inside, facing down the corridor


func build(z: Zone, at: Vector3, s: Dictionary, it: Dictionary, back: Transform3D, seed_value: int) -> void:
	zone = z
	origin = at
	style = s
	item = it
	back_xf = back
	_rng.seed = seed_value
	var end_z := -2.0 - PER_SIDE * PITCH
	var ww: Color = style.get("wall", Color(0.6, 0.6, 0.58))
	var ws: String = style.get("wall_s", "plaster")
	var fl: Color = style.get("floor", Color(0.4, 0.4, 0.4))
	var fs: String = style.get("floor_s", "concrete")
	var ce: Color = style.get("ceil", Color(0.8, 0.8, 0.78))
	var half := CW + D
	var mid := end_z * 0.5
	# floor and ceiling
	z.box(_at(0, -0.1, mid), Vector3(half * 2 + 0.6, 0.2, -end_z + 0.6), fl, true, 0.0, fs)
	z.box(_at(0, H + 0.1, mid), Vector3(half * 2 + 0.6, 0.2, -end_z + 0.6), ce, true, 0.0, "plaster")
	# the corridor's walls, a doorway into every room; the ends
	for sd in [-1.0, 1.0]:
		var gaps := []
		for k in PER_SIDE:
			var zc := _room_z(k)
			gaps.append([origin.z + zc - 0.5, origin.z + zc + 0.5, 2.1])
		z.wall_run(_at(sd * CW, 0, 0.15), _at(sd * CW, 0, end_z), H, gaps, ww, ws, 0.2)
		z.wall_run(_at(sd * half, 0, -1.9), _at(sd * half, 0, end_z), H, [], ww, ws, 0.3)
		for k in PER_SIDE + 1:
			var zz := -2.0 - k * PITCH
			z.wall_run(_at(sd * CW, 0, zz), _at(sd * half, 0, zz), H, [], ww, ws, 0.2)
	z.wall_run(_at(-CW - 0.1, 0, 0.0), _at(CW + 0.1, 0, 0.0), H, [], ww, ws, 0.3)
	z.wall_run(_at(-CW - 0.1, 0, end_z), _at(CW + 0.1, 0, end_z), H, [], ww, ws, 0.3)
	# the way back out
	z.door(_at(0, 0, -0.12), 180.0, style.get("door", Color(0.4, 0.4, 0.42)))
	z.interactable(_at(0, 1.0, -0.3), Vector3(1.0, 2.0, 0.3), func(): return "Go back", func(): _leave())
	z.label(_at(0, 2.35, -0.17), 180.0, String(style.get("name", "STORES")), 0.09, Color(0.15, 0.15, 0.15), false)
	# the clipboard: half a clue
	var pick := _rng.randi_range(0, PER_SIDE * 2 - 1)     # which room has it
	var side_of_pick := -1.0 if pick % 2 == 0 else 1.0
	var number_of := func(i: int) -> int: return 101 + i
	z.part("box", _at(CW - 0.03, 1.4, -1.0), Vector3(0.02, 0.32, 0.24), Color(0.55, 0.4, 0.25))
	z.part("box", _at(CW - 0.045, 1.38, -1.0), Vector3(0.01, 0.26, 0.2), Color(0.92, 0.9, 0.84))
	var clue := "INVENTORY.  %s: room 1__. ...The rest is a coffee ring. Under it, in pencil: \"%s numbers.\"" % [
		String(item.get("name", "?")), "odd" if side_of_pick < 0 else "even"]
	z.interactable(_at(CW - 0.15, 1.4, -1.0), Vector3(0.3, 0.5, 0.5), func(): return "Read the clipboard", func():
		Sfx.play("page", -6.0, 1.1)
		Game.hud.show_thought(clue, 6.0))
	# the rooms
	var locked := []
	for n in 2:
		var l := _rng.randi_range(0, PER_SIDE * 2 - 1)
		if l != pick:
			locked.append(l)
	var bonus := [_rng.randi_range(0, PER_SIDE * 2 - 1), _rng.randi_range(0, PER_SIDE * 2 - 1)]
	var names: Array = style.get("rooms", ["STORE"])
	for i in PER_SIDE * 2:
		var sd := -1.0 if i % 2 == 0 else 1.0
		var k := i / 2
		_room(i, sd, k, number_of.call(i), String(names[_rng.randi_range(0, names.size() - 1)]), i in locked)
	# hide what you came for, and a couple of things worth having
	var in_room := _containers.filter(func(c): return c.room == pick)
	if in_room.is_empty():
		in_room = _containers
	in_room[_rng.randi_range(0, in_room.size() - 1)].holds = "item"
	for b in bonus:
		var cands := _containers.filter(func(c): return c.room == b and c.holds == "" and not (b in locked))
		if not cands.is_empty():
			cands[_rng.randi_range(0, cands.size() - 1)].holds = "pills" if _rng.randf() < 0.7 else "music_box"
	# corridor lights
	var zz := -3.0
	while zz > end_z + 1.0:
		var l := z.omni(_at(0, H - 0.25, zz), style.get("light", Color(1.0, 0.9, 0.75)), 0.7, 6.5, false)
		z.part("box", _at(0, H - 0.02, zz), Vector3(0.25, 0.04, 1.1), Color(1.0, 0.97, 0.9), null, Vector3.ZERO, 2.0)
		if _rng.randf() < 0.3:
			_flicker.append([l, l.light_energy, _rng.randf() * 10.0])
		zz -= 5.5


func _at(x: float, y: float, zz: float) -> Vector3:
	return origin + Vector3(x, y, zz)


func _room_z(k: int) -> float:
	return -2.0 - (k + 0.5) * PITCH


func _room(i: int, sd: float, k: int, number: int, what: String, locked: bool) -> void:
	var z := zone
	var zc := _room_z(k)
	var cx := sd * (CW + D * 0.5)
	# the door: shut. Open it (or find it's locked)
	var dpos := _at(sd * CW + sd * 0.02, 0, zc)
	var d := z.door(dpos, -90.0 * sd, style.get("door", Color(0.6, 0.6, 0.6)), 0.95, 2.05)
	var block := z.solid_box(dpos + Vector3(0, 1.0, 0), Vector3(0.2, 2.0, 1.0), Color(0, 0, 0))
	block.get_child(1).visible = false
	z.label(_at(sd * CW - sd * 0.12, 2.3, zc), -90.0 * sd, "%d\n%s" % [number, what], 0.1, Color(0.12, 0.12, 0.12), false)
	var state := {"open": false}
	z.interactable(_at(sd * CW - sd * 0.15, 1.0, zc), Vector3(0.3, 2.0, 1.0),
		func(): return ("Locked: %d" % number) if locked else "Open %d" % number,
		func():
			if locked:
				Sfx.play("knock", -8.0, 1.2)
				Game.hud.show_thought(["Locked.", "Locked. Something in there, though. ...No. Nothing.", "Won't budge."][_rng.randi_range(0, 2)], 2.5)
				return
			state.open = true
			Sfx.play("door_creak", -8.0, randf_range(0.9, 1.15))
			z.open_door(d, -95.0, 0.9)
			block.get_child(0).disabled = true,
		func(): return not state.open)
	# a light (some rooms' are dead, some flicker)
	var r := _rng.randf()
	if r > 0.15:
		var l := z.omni(_at(cx, H - 0.3, zc), style.get("light", Color(1.0, 0.9, 0.75)), 0.85, 5.5, false)
		z.part("sphere", _at(cx, H - 0.08, zc), Vector3(0.18, 0.1, 0.18), Color(1.0, 0.95, 0.85), null, Vector3.ZERO, 2.5)
		if r < 0.35:
			_flicker.append([l, l.light_energy, _rng.randf() * 10.0])
	# furniture: the back wall (two spots), the two side walls - each a container, something that's just there, or nothing
	var back_x := sd * (CW + D - 0.15)
	var spots := [
		[Vector3(back_x, 0, zc - 1.15), -90.0 * sd, "x"], [Vector3(back_x, 0, zc + 1.15), -90.0 * sd, "x"],
		[Vector3(sd * (CW + D * 0.62), 0, zc + PITCH * 0.5 - 0.1), 180.0, "z+"], [Vector3(sd * (CW + D * 0.62), 0, zc - PITCH * 0.5 + 0.1), 0.0, "z-"],
		[Vector3(sd * (CW + 0.1), 0, zc - 1.7), 90.0 * sd, "c"], [Vector3(sd * (CW + 0.1), 0, zc + 1.7), 90.0 * sd, "c"],
	]
	var conts: Array = style.get("containers", [])
	var decor: Array = style.get("decor", [])
	var made := 0
	for sp in spots:
		var roll := _rng.randf()
		var use_cont: bool = roll < 0.72 or (made == 0 and sp == spots[-1])
		var pick: Array
		if use_cont and not conts.is_empty():
			pick = conts[_rng.randi_range(0, conts.size() - 1)]
		elif roll < 0.9 and not decor.is_empty():
			pick = decor[_rng.randi_range(0, decor.size() - 1)]
			use_cont = false
		else:
			continue
		var size: Vector3 = pick[-1]
		if sp[2] == "c" and size.x > 1.0:
			continue                        # (by the door: only small things, or you couldn't get in)
		var wall: Vector3 = sp[0]
		var inward := Vector3(-sd, 0, 0) if sp[2] == "x" else (Vector3(0, 0, -1) if sp[2] == "z+" else (Vector3(sd, 0, 0) if sp[2] == "c" else Vector3(0, 0, 1)))
		var pos := origin + wall + inward * (size.z * 0.5 + 0.04)
		z.furnish(String(pick[0]), pos, sp[1], size, Vector3(0, size.y * 0.5, 0))
		if use_cont:
			made += 1
			var c := {"name": String(pick[1]), "room": i, "holds": "", "searched": false}
			var ia := z.interactable(pos + Vector3(0, minf(size.y * 0.5, 1.0), 0) + inward * 0.15, Vector3(maxf(size.x, size.z) + 0.2, minf(size.y, 1.6), maxf(size.x, size.z) + 0.2),
				func(): return "Search the " + c.name,
				func(): _search(c),
				func(): return not c.searched and not _busy)
			c["node"] = ia
			_containers.append(c)


func _search(c: Dictionary) -> void:
	_busy = true
	c.searched = true
	Sfx.play(["page", "creak", "thud"][_rng.randi_range(0, 2)], -10.0, randf_range(0.9, 1.3))
	await get_tree().create_timer(0.6, false).timeout
	_busy = false
	if not is_inside_tree():
		return
	match c.holds:
		"item":
			Game.set_flag(String(item.flag))
			Sfx.play("chime", -6.0, 1.2)
			if item.has("take"):
				(item.take as Callable).call()
			Game.hud.show_thought(String(item.get("found", "Found it.")), 4.5)
		"pills":
			Game.items.add("pills")
			Sfx.play("page", -6.0, 1.6)
			Game.hud.show_thought("A strip of pills. ...I'll keep these.", 3.0)
		"music_box":
			Game.items.add("music_box")
			Sfx.play("chime", -10.0, 1.6)
			Game.hud.show_thought("A little music box. It still winds.", 3.0)
		_:
			var junk: Array = style.get("junk", []) + ["Nothing.", "Empty.", "Just dust.", "Nothing in the " + c.name + ".",
				"Nothing. ...Was that a drawer closing, somewhere behind me?"]
			Game.hud.show_thought(String(junk[_rng.randi_range(0, junk.size() - 1)]), 2.5)


func _leave() -> void:
	SearchWing.go(back_xf)


## Through a door to somewhere else in the same dream: a moment's dark, and you're there.
static func go(xf: Transform3D) -> void:
	if Game.in_sequence:
		return
	Game.in_sequence = true
	Sfx.play("door_creak", -6.0, 1.0)
	Game.hud.fade_to(1.0, 0.25)
	await Game.get_tree().create_timer(0.3, false).timeout
	Game.player.teleport(xf)
	Game.player.rotation.y = xf.basis.get_euler().y
	Game.player.velocity = Vector3.ZERO
	Game.hud.fade_to(0.0, 0.45)
	Game.in_sequence = false


## Containers still to search (tests).
func unsearched() -> Array:
	return _containers.filter(func(c): return not c.searched)


func _process(delta: float) -> void:
	_t += delta
	for f in _flicker:
		var l: OmniLight3D = f[0]
		var v := sin(_t * 13.0 + f[2]) * sin(_t * 3.1 + f[2] * 2.0)
		l.light_energy = f[1] * (0.15 if v > 0.82 else 1.0)
