class_name StillLifeZone
extends Zone
## STILL LIFE - automatonophobia. The Emporium: one long shopping arcade after closing. Polished floor,
## palms, benches, a dry fountain; shops down both sides behind show windows full of mannequins, under
## bright neon - every sign a little wrong. The music still playing for nobody. Escalators at the far end
## up to the gallery and the staff exit. The mannequins never move while you can see them.
##
##  1 The arcade        the doors lock behind you. The escalators at the end are shut behind a grille;
##                      the security kiosk is empty: "BACK SOON - AT DINNER (HOME & FAMILY)".
##  2 Home & Family     THE PERFECT FAMILY at dinner, the guard at the head of the table, his keys by the
##                      empty place. Sit with them. Then every window display steps out of its window.
##  3 The escalators    unlock the grille, climb the stopped escalator.
##  4 LIFELIKE          the gallery: figures each more real than the last, then people you know, then an
##                      empty plinth with your card. The lights fail behind you. The staff exit.

const HALF := 10.0             # the arcade is 20 m wide (x -10..10): a wide, bright, empty concourse
const SHOP_D := 10.0           # shops are 10 m deep
const SHOP_W := 12.0
const SHOP_H := 4.2
const CEIL := 9.0
const FIRST := -4.0            # z where the first shops begin
const SHOPS := 7               # per side
const END_Z := FIRST - SHOPS * SHOP_W          # -88: the escalator hall
const STOREY := 5.0            # the gallery floor
const ESC := Vector3(-1.6, 0, -86.0)          # bottom of the working escalator, climbing toward -z
const ESC_RUN := 8.66
const GAL_Z0 := ESC.z - ESC_RUN + 0.1          # gallery floor starts where the escalator arrives
const GAL_Z1 := -131.0
const EXIT := Vector3(0, STOREY, GAL_Z1 + 0.3)
const FAMILY := Vector3(-12.5, 0, -34.0)      # the table, in HOME & FAMILY
const SEAT := FAMILY + Vector3(1.4, 0, 0.6)
const KIOSK := Vector3(0, 0, -46.0)

const FLOOR := Color(0.86, 0.85, 0.82)
const TRIM := Color(0.18, 0.18, 0.2)
const WALL := Color(0.92, 0.9, 0.86)

## [name, neon colour, kind, quirk]. Left side (x < 0) first, front to back; then the right side.
const SHOP_SPECS := [
	["EVERYB DY", Color(1.0, 0.3, 0.7), "clothes", ""],
	["SMILE +", Color(0.2, 0.9, 1.0), "beauty", "smile"],
	["HOME & FAMILY", Color(1.0, 0.75, 0.35), "home", "family"],
	["FOREVER YOUNG", Color(0.7, 0.4, 1.0), "kids", ""],
	["ALWAYS OPEN", Color(1.0, 0.2, 0.15), "shut", ""],
	["LOST & FOUND", Color(0.3, 0.5, 1.0), "lost", "backs"],
	["PHOTO-ME", Color(1.0, 0.9, 0.2), "photo", ""],
	["FUN", Color(0.3, 1.0, 0.45), "sport", "fun_run"],
	["PERFECT FIT", Color(1.0, 0.55, 0.15), "tailor", ""],
	["MIRRORS", Color(0.95, 0.95, 1.0), "mirrors", ""],
	["TOYS", Color(1.0, 0.45, 0.85), "kids", ""],
	["SHOES", Color(0.2, 1.0, 0.85), "shoes", ""],
	["SALE", Color(1.0, 0.25, 0.3), "clothes", "sale_stay"],
	["GIFTS FOR YOU", Color(0.9, 0.3, 1.0), "gifts", "upside"],
]

## Checkpoints (see Zone.checkpoint_at): keys in hand; the top of the escalator.
const CHECKPOINTS := {
	"arcade": [Vector3(0, 0.05, -3.0), 0.0, []],
	"keys": [Vector3(-5.5, 0.05, -38.0), 180.0, ["sl_family", "sl_key"]],
	"gallery": [Vector3(-1.6, STOREY + 0.05, GAL_Z0 - 1.5), 0.0, ["sl_family", "sl_key", "sl_escalator", "sl_level3"]],
	# upstairs (UP = (420, 0, 380)): the showroom hall; Level 3 past the keycard door; the shutter key in hand
	"showroom": [Vector3(422.0, 10.05, 312.0), 180.0, ["sl_family", "sl_key", "sl_escalator", "sl_level3", "sl_stairs"]],
	"offices": [Vector3(424.5, 15.05, 307.1), 90.0, ["sl_family", "sl_key", "sl_escalator", "sl_level3", "sl_stairs", "sl_card", "sl_l3"]],
	"shutter_key": [Vector3(417.0, 15.05, 337.0), 0.0, ["sl_family", "sl_key", "sl_escalator", "sl_level3", "sl_stairs", "sl_card", "sl_l3", "sl_shutter_key"]],
}

var observer: Observer
var _figures: Array[Mannequin] = []      # all of them
var _grille: StaticBody3D
var _keys: Node3D
var _family: Array[Mannequin] = []
var _sections: Array = []                # the gallery's light sections: {z, lights: [...], panels: [...], on}
var _pendants: Array = []                # [OmniLight3D, base]
var _signs: Array = []                   # [Label3D, light, base energy, quirk, alt text, normal text]
var _glass_mat: StandardMaterial3D
var _climax_t := -1.0
var _t := 0.0
var _hint := 0
var _creak_t := 0.0
var _look_acc := 0.0      # who's being looked at: asked ten times a second, not every frame (rays are dear)
var _obs_t := 30.0
var _seated := false


func age() -> float: return 0.55
func zone_id() -> String: return "stilllife"
func is_nightmare() -> bool: return true
func fear_floor() -> float: return 10.0
func fear_decay() -> float: return 1.5
func floor_surface() -> String: return "tiles_floor"
func walk_speed() -> float: return 2.6
func sprint_speed() -> float: return 4.2


func player_start() -> Transform3D:
	# level 2 of the Emporium's car park, by the pay machine, facing the link bridge
	return Transform3D(Basis(Vector3.UP, deg_to_rad(-20.0)), Vector3(-6.0, 0.05, 64.0))


# ------------------------------------------------------------------ build

var _entry_block: StaticBody3D
var _entry_leaves: Array[MeshInstance3D] = []
var _locked_in := false


func build() -> void:
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color(0.55, 0.65, 0.7, 0.1)
	_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_mat.roughness = 0.04
	_glass_mat.metallic_specular = 1.0
	_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arcade()
	for i in SHOP_SPECS.size():
		_shop(i)
	_middle()
	_escalators()
	_gallery()
	_upstairs()
	_car_park()
	puddle(Vector3(PARK.position.x + 10.5, 0, PARK.position.y + 9.5), Vector2(4.8, 3.4), 5.2)
	puddle(Vector3(2.5, 0, PARK.position.y + 13.0), Vector2(3.6, 4.4))
	observer = Observer.new()
	add_child(observer)
	observer.hide_now()
	observer.seen_max_distance = 50.0
	observer.seen.connect(func():
		Game.set_flag("observer_store")
		Game.player.dread.add_dread(observer.spot_dread))
	observer.vanished.connect(func(): _obs_t = randf_range(30.0, 60.0))
	var env := make_env(Color(0.7, 0.68, 0.78), 0.18)
	_env = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.03)
	env.glow_intensity = 0.9
	env.glow_bloom = 0.08
	environment(env)
	ambient("hum", Vector3(0, 6, -30), true, -14.0, 40.0)
	ambient("hum", Vector3(0, 6, -70), true, -14.0, 40.0)
	ambient("room_tone", Vector3.ZERO, false, -12.0)


## The arcade itself: floor, the high ceiling with a skylight strip, the entrance, pendants.
func _arcade() -> void:
	var length := -GAL_Z1 + 2.0
	box(Vector3(0, -0.1, (1.0 + END_Z - 14.0) * 0.5), Vector3(HALF * 2.0 + 0.4, 0.2, -(END_Z - 14.0) + 1.0), FLOOR, true, 0.0, "tiles_floor")
	# a darker border inlaid down both sides, and a pale runner down the middle
	for s in [-1.0, 1.0]:
		box(Vector3(s * (HALF - 0.6), 0.003, (FIRST + END_Z) * 0.5), Vector3(0.3, 0.006, FIRST - END_Z), Color(0.35, 0.33, 0.32), false, 0.0, "tiles_floor")
	# ceiling, with a long skylight onto the night
	for s in [-1.0, 1.0]:
		box(Vector3(s * (HALF * 0.5 + 1.0), CEIL + 0.1, -length * 0.5 + 1.0), Vector3(HALF - 2.0, 0.2, length), Color(0.82, 0.8, 0.76), true, 0.0, "plain@0.6")
	box(Vector3(0, CEIL + 0.4, -length * 0.5 + 1.0), Vector3(4.0, 0.1, length), Color(0.02, 0.03, 0.08), true, 0.0, "glass")
	for k in int(length / 4.0):
		box(Vector3(0, CEIL + 0.2, 1.0 - k * 4.0), Vector3(4.0, 0.15, 0.12), TRIM, false, 0.0, "metal")
	# the end walls; the entrance: glass doors (locked) onto the dark street
	for s in [-1.0, 1.0]:
		box(Vector3(s * (HALF + 2.5) * 0.5, 2.0, 0.6), Vector3(HALF - 2.5, 4.0, 0.15), Color(0.3, 0.35, 0.38), true, 0.0, "glass")
	# the doors: standing open (the link bridge comes in here) until you're in, then they lock behind you
	_entry_block = solid_box(Vector3(0, 1.2, 0.65), Vector3(5.0, 2.4, 0.12), Color.WHITE)
	(_entry_block.get_child(1) as MeshInstance3D).material_override = _glass_mat
	_entry_block.get_child(0).disabled = true
	for sd in [-1.0, 1.0]:
		var leaf := part("box", Vector3(sd * 3.7, 1.2, 0.72), Vector3(2.4, 2.4, 0.05), Color.WHITE)
		leaf.material_override = _glass_mat
		_entry_leaves.append(leaf)
	box(Vector3(0, 3.2, 0.6), Vector3(5, 1.6, 0.15), Color(0.3, 0.35, 0.38), true, 0.0, "glass")      # (over the doors)
	# the side walls between the entrance and the first shops (the arcade's wider than it was)
	for s in [-1.0, 1.0]:
		box(Vector3(s * (HALF + 0.15), CEIL * 0.5, (0.6 + FIRST) * 0.5), Vector3(0.3, CEIL, 0.6 - FIRST + 0.3), WALL, true, 0.0, "plain@0.45")
	box(Vector3(0, (4.0 + CEIL) * 0.5, 0.6), Vector3(HALF * 2.0, CEIL - 4.0, 0.4), WALL, true, 0.0, "plain@0.45")
	label(Vector3(0, 2.6, 0.5), 180, "PUSH", 0.08, Color(0.8, 0.8, 0.8), false)
	label(Vector3(0, 5.2, 0.38), 0, "THE EMPORIUM", 0.5, Color(1.0, 0.75, 0.35), true)
	omni(Vector3(0, 5.2, -0.4), Color(1.0, 0.75, 0.35), 0.8, 7.0, false)
	# pendants: big glowing globes on long wires, every 12 m
	for k in 8:
		var z := -6.0 - k * 11.5
		part("cylinder", Vector3(0, (CEIL + 6.6) * 0.5, z), Vector3(0.02, CEIL - 6.6, 0.02), TRIM)
		_globes.append(part("sphere", Vector3(0, 6.4, z), Vector3.ONE * 0.55, Color(1.0, 0.95, 0.85), null, Vector3.ZERO, 3.0))
		var l := omni(Vector3(0, 6.0, z), Color(1.0, 0.92, 0.8), 1.2, 16.0, false)
		_pendants.append([l, 1.2])
	# banners from the ceiling
	for spec in [[-18.0, "SUMMER SALE", Color(0.95, 0.3, 0.35)], [-58.0, "HAVE A NICE DAY  :)", Color(1.0, 0.85, 0.2)], [-78.0, "WE'RE SO GLAD YOU'RE HERE", Color(0.3, 0.75, 1.0)]]:
		part("box", Vector3(0, 7.6, spec[0]), Vector3(6.0, 0.9, 0.04), spec[2], null, Vector3.ZERO, 0.6, "fabric")
		label(Vector3(0, 7.6, spec[0] + 0.03), 0, spec[1], 0.16, Color(1, 1, 1), false)
		label(Vector3(0, 7.6, spec[0] - 0.03), 180, spec[1], 0.16, Color(1, 1, 1), false)


## Shop `i`: a lit interior behind a show window, a doorway, a neon sign over it.
func _shop(i: int) -> void:
	var spec: Array = SHOP_SPECS[i]
	var s := -1.0 if i < SHOPS else 1.0
	var k := i % SHOPS
	var z0 := FIRST - k * SHOP_W
	var zc := z0 - SHOP_W * 0.5
	var fx := s * HALF              # the shopfront plane
	var bx := s * (HALF + SHOP_D)   # the back wall
	var neon: Color = spec[1]
	var kind: String = spec[2]
	var quirk: String = spec[3]
	var inside := Color(0.9, 0.88, 0.84) if kind != "shut" else Color(0.3, 0.3, 0.32)
	# the box of the shop: floor, ceiling, back and side walls
	box(Vector3((fx + bx) * 0.5, -0.1, zc), Vector3(SHOP_D, 0.2, SHOP_W), Color(0.75, 0.7, 0.62) if kind != "home" else Color(0.55, 0.4, 0.3), true, 0.0, "wood" if kind in ["home", "tailor", "gifts"] else "tiles_floor")
	box(Vector3((fx + bx) * 0.5, SHOP_H + 0.1, zc), Vector3(SHOP_D, 0.2, SHOP_W), inside, true, 0.0, "plain@0.6")
	box(Vector3(bx + s * 0.1, SHOP_H * 0.5, zc), Vector3(0.2, SHOP_H, SHOP_W), inside.darkened(0.05), true, 0.0, "plain@0.6")
	for z in [z0, z0 - SHOP_W]:
		box(Vector3((fx + bx) * 0.5, SHOP_H * 0.5, z), Vector3(SHOP_D, SHOP_H, 0.2), inside.darkened(0.1), true, 0.0, "plain@0.6")
	# the front: pilasters, a knee wall, the show window, the doorway, the fascia, the wall up to the roof
	box(Vector3(fx, (SHOP_H + CEIL) * 0.5, zc), Vector3(0.3, CEIL - SHOP_H, SHOP_W), WALL, true, 0.0, "plain@0.45")
	box(Vector3(fx, SHOP_H - 0.6, zc), Vector3(0.36, 1.2, SHOP_W), Color(0.08, 0.08, 0.1), false, 0.0, "metal")   # the fascia
	for z in [z0 - 0.25, z0 - SHOP_W + 0.25]:
		box(Vector3(fx, SHOP_H * 0.5, z), Vector3(0.4, SHOP_H, 0.5), Color(0.75, 0.72, 0.68), true, 0.0, "concrete")
	var win0 := z0 - 0.5
	var win1 := z0 - 8.5
	var door0 := z0 - 9.0
	var door1 := z0 - 11.5
	box(Vector3(fx, 0.2, (win0 + win1) * 0.5), Vector3(0.3, 0.4, win0 - win1), TRIM, true, 0.0, "metal")
	box(Vector3(fx, (SHOP_H - 1.2) * 0.5, (win1 + door0) * 0.5), Vector3(0.3, SHOP_H - 1.2, win1 - door0), TRIM, true, 0.0, "metal")   # (the doorway runs up to the fascia)
	if kind == "shut":
		# ALWAYS OPEN: a roller shutter, down
		box(Vector3(fx, (SHOP_H - 1.2) * 0.5, (win0 + door1) * 0.5), Vector3(0.12, SHOP_H - 1.2, win0 - door1), Color(0.45, 0.45, 0.47), true, 0.0, "metal")
		for r in 14:
			part("box", Vector3(fx - s * 0.07, 0.15 + r * 0.2, (win0 + door1) * 0.5), Vector3(0.02, 0.03, win0 - door1), Color(0.3, 0.3, 0.32), null, Vector3.ZERO, 0.0, "metal")
	else:
		# the glass: you see in, you can't walk through it
		var g := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(win0 - win1, SHOP_H - 1.2 - 0.4)
		g.mesh = q
		g.material_override = _glass_mat
		g.position = Vector3(fx, 0.4 + (SHOP_H - 1.6) * 0.5, (win0 + win1) * 0.5)
		g.rotation_degrees.y = 90.0
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
		blocker(Vector3(fx, SHOP_H * 0.5, (win0 + win1) * 0.5), Vector3(0.1, SHOP_H, win0 - win1))
	# the sign
	var sign := label(Vector3(fx - s * 0.2, SHOP_H - 0.6, zc), -90.0 * s, spec[0], 0.34, neon, true)
	sign.outline_size = 18
	sign.outline_modulate = Color(neon.r, neon.g, neon.b, 0.35)
	if quirk == "upside":
		sign.rotation_degrees.z = 180.0
	var glow := omni(Vector3(fx - s * 1.2, SHOP_H - 0.6, zc), neon, 1.0, 7.0, false)
	var alt: String = {"fun_run": "RUN", "sale_stay": "STAY"}.get(quirk, "")
	_signs.append([sign, glow, 1.0, quirk, alt, spec[0]])
	# inside: a light, the window display, the stock
	if kind != "shut":
		omni(Vector3((fx + bx) * 0.5, SHOP_H - 0.4, zc), Color(1.0, 0.92, 0.82).lerp(neon, 0.25), 0.9, 9.0, false)
		if Settings.quality >= 1:      # (LOW: the shop light alone; every light is another pass over what it touches)
			omni(Vector3(fx + s * 1.2, 2.8, (win0 + win1) * 0.5), Color(1.0, 0.97, 0.92), 1.1, 6.0, false)   # the window spot
		# the display podium (not in HOME & FAMILY: there, the family at their dinner is the display)
		if quirk != "family":
			box(Vector3(fx + s * 1.3, 0.15, (win0 + win1) * 0.5), Vector3(2.0, 0.3, win0 - win1 - 0.6), Color(0.95, 0.95, 0.95), true, 0.0, "plaster")
		var n := 0 if quirk == "family" else (3 if kind in ["clothes", "lost", "kids"] else 2)
		for m_i in n:
			var mz := win0 - 1.3 - m_i * (win0 - win1 - 2.6) / maxf(n - 1, 1)
			var col: Color = [Color(0.9, 0.86, 0.8), Color(0.95, 0.95, 0.95), Color(0.25, 0.22, 0.2), Color(0.85, 0.72, 0.62)][(i + m_i) % 4]
			var yaw := -90.0 * s if quirk != "backs" else 90.0 * s
			var m := _mannequin(Vector3(fx + s * 1.3, 0.3, mz), yaw + randf_range(-20, 20), ["stand", "hip", "wave", "point"][(i + m_i) % 4], false,
				mini(1 + (k % 3), 2) if kind != "kids" else 0, col, 0.68 if kind == "kids" else 1.0)
			m.set_meta("window", true)
			if m_i == 0:
				m.set_meta("wakes", "sl_key")       # one from each window comes out; the rest just watch
		_stock(kind, s, fx, bx, zc, neon)
	if quirk == "family":
		_family_table()


## What's on sale.
func _stock(kind: String, s: float, fx: float, bx: float, zc: float, neon: Color) -> void:
	var mid := (fx + bx) * 0.5
	match kind:
		"clothes", "kids", "sport", "lost":
			for r in 3:
				_rack(Vector3(mid + s * (r - 1) * 2.2, 0, zc + (r - 1) * 2.5), 90.0, neon)
		"beauty":
			for r in 3:
				if not furnish("display_case", Vector3(mid + s * 1.5, 0, zc - 3.0 + r * 3.0), 90.0, Vector3(1.8, 1.0, 1.0), Vector3(0, 0.5, 0)):
					box(Vector3(mid + s * 1.5, 0.5, zc - 3.0 + r * 3.0), Vector3(1.0, 1.0, 1.8), Color(0.95, 0.95, 0.97), true, 0.0, "glass")
				for h in 4:   # heads on stands: a row of faces
					var hp := Vector3(mid + s * 1.5, 1.2, zc - 3.6 + r * 3.0 + h * 0.4)
					if scatter_prop("head_stand", Vector3(hp.x, 1.02, hp.z), -90.0 * s, 1.0, true):
						continue
					shape_at("cylinder", hp, Vector3(0.04, 0.2, 0.04), Color(0.2, 0.2, 0.2))
					part("sphere", hp + Vector3(0, 0.22, 0), Vector3(0.17, 0.24, 0.19), Color(0.9, 0.82, 0.75), null, Vector3.ZERO, 0.0, 0.25)
		"tailor":
			for r in 4:   # dress forms: torsos on poles, no heads
				var tp := Vector3(mid + s * ((r % 2) * 2.0 - 1.0), 0, zc - 3.0 + r * 2.0)
				if prop("dress_form", tp, -90.0 * s + randf_range(-25, 25)) != null:
					continue
				shape_at("cylinder", tp + Vector3(0, 0.6, 0), Vector3(0.04, 1.2, 0.04), Color(0.2, 0.15, 0.1))
				part("capsule", tp + Vector3(0, 1.45, 0), Vector3(0.36, 0.28, 0.24), Color(0.85, 0.8, 0.7), null, Vector3.ZERO, 0.0, "fabric")
		"mirrors":
			for r in 5:
				if prop("tall_mirror", Vector3(bx - s * 0.1, 0, zc - 4.0 + r * 2.0), -90.0 * s) != null:
					continue
				part("box", Vector3(bx - s * 0.12, 1.4, zc - 4.0 + r * 2.0), Vector3(0.04, 2.0, 1.2), Color(0.85, 0.9, 0.95), null, Vector3.ZERO, 0.0, "glass")
		"shoes", "gifts", "photo":
			for r in 4:
				if furnish("shoe_shelf", Vector3(bx - s * 0.4, 0, zc - 4.5 + r * 3.0), -90.0 * s, Vector3(2.2, 2.0, 0.6), Vector3(0, 1.0, 0)):
					continue
				box(Vector3(bx - s * 0.4, 1.0, zc - 4.5 + r * 3.0), Vector3(0.6, 2.0, 2.2), Color(0.85, 0.82, 0.78), true, 0.0, "wood")
				for h in 4:
					part("box", Vector3(bx - s * 0.5, 0.45 + h * 0.45, zc - 4.5 + r * 3.0), Vector3(0.3, 0.15, 0.5), neon.lerp(Color(0.9, 0.9, 0.9), 0.5), null, Vector3.ZERO, 0.0)
		"home":
			for spec in [[Vector3(mid - s * 2.5, 0, zc + 3.6), 0.0], [Vector3(mid + s * 2.0, 0, zc + 4.0), 0.0]]:
				var c: Vector3 = spec[0]
				if furnish("sofa", c, spec[1], Vector3(2.02, 0.9, 0.86), Vector3(0, 0.45, 0)):
					continue
				box(c + Vector3(0, 0.45, 0), Vector3(2.4, 0.5, 0.9), Color(0.55, 0.5, 0.45), true, spec[1], "fabric")
				box(c + Vector3(0, 0.85, -0.4), Vector3(2.4, 0.5, 0.2), Color(0.5, 0.45, 0.4), true, spec[1], "fabric")


func _rack(at: Vector3, yaw: float, neon: Color) -> void:
	if scatter_prop("clothes_rack", at, yaw, 1.0, true):
		var b := Basis(Vector3.UP, deg_to_rad(yaw))
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.56, 1.46, 0.5)
		cs.shape = bs
		cs.transform = Transform3D(b, at + Vector3(0, 0.73, 0))
		_body.add_child(cs)
		return
	shape_at("cylinder", at + Vector3(0, 1.4, 0), Vector3(0.03, 0.03, 1.6), Color(0.6, 0.6, 0.62), false, Vector3(90, yaw, 0), "metal")
	for e in [-0.75, 0.75]:
		var p := at + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, e)
		shape_at("cylinder", p + Vector3(0, 0.7, 0), Vector3(0.03, 1.4, 0.03), Color(0.6, 0.6, 0.62), true, Vector3.ZERO, "metal")
	for g in 7:
		var p := at + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -0.6 + g * 0.2)
		box(p + Vector3(0, 1.0, 0), Vector3(0.5, 0.75, 0.04), Color(0.8, 0.75, 0.7).lerp(neon, randf() * 0.5), false, yaw, "fabric")   # (across the rail, not along it)


## The arcade's middle: palms, benches, the directory, the security kiosk, the dry fountain.
func _middle() -> void:
	for z in [-12.0, -30.0, -64.0, -76.0]:
		for x in [-3.6, 3.6]:
			if not furnish("planter_round", Vector3(x, 0, z), 0.0, Vector3(1.2, 0.7, 1.2), Vector3(0, 0.35, 0)):
				shape_at("cylinder", Vector3(x, 0.35, z), Vector3(1.3, 0.7, 1.3), Color(0.3, 0.28, 0.26), true, Vector3.ZERO, "concrete")
			if not prop("tree_young", Vector3(x, 0.7, z), randf() * 360.0, 0.55):
				shape_at("cone", Vector3(x, 2.2, z), Vector3(1.6, 2.4, 1.6), Color(0.2, 0.4, 0.2), false)
		if prop("bench", Vector3(0, 0, z + 2.5), 90.0) != null:
			blocker(Vector3(0, 0.45, z + 2.5), Vector3(0.6, 0.9, 1.9))
	# the directory, by the doors
	var dir_at := Vector3(-4.2, 0, -3.0)
	if not furnish("mall_directory", dir_at, 0.0, Vector3(1.2, 2.2, 0.15), Vector3(0, 1.1, 0)):
		box(dir_at + Vector3(0, 1.1, 0), Vector3(1.2, 2.2, 0.15), Color(0.08, 0.08, 0.1), true, 0.0, "metal")
	label(dir_at + Vector3(0, 1.45, 0.09), 0, "THE EMPORIUM\n\nLEFT:   EVERYBODY . SMILE . HOME & FAMILY\n        FOREVER YOUNG . LOST & FOUND\nRIGHT:  FUN . PERFECT FIT . MIRRORS . TOYS\n\nSECURITY: CENTRE COURT\nGALLERY + STAFF EXIT: UPPER LEVEL\n\nYOU ARE HERE  (STAY THERE)", 0.032, Color(0.9, 0.88, 0.8), true)
	interactable(dir_at + Vector3(0, 1.2, 0.35), Vector3(1.2, 1.4, 0.5), func(): return "Read the directory",
		func():
			Game.set_flag("sl_directory")
			Game.hud.show_thought("Staff exit: the upper level, past the gallery. Up the escalators at the end. ...'Stay there.'", 4.0))
	# the security kiosk: an island, a chair, monitors full of the arcade - and nobody
	if not furnish("security_kiosk", KIOSK, 0.0, Vector3(3.2, 1.15, 2.0), Vector3(0, 0.57, 0)):
		box(KIOSK + Vector3(0, 0.55, 0), Vector3(3.2, 1.1, 2.0), Color(0.12, 0.13, 0.16), true, 0.0, "metal")
		box(KIOSK + Vector3(0, 1.12, 0), Vector3(3.4, 0.05, 2.2), Color(0.75, 0.72, 0.68), false, 0.0, "wood")
		for k in 3:
			var mp := KIOSK + Vector3(-0.9 + k * 0.9, 1.45, -0.4)
			part("box", mp, Vector3(0.7, 0.45, 0.06), Color(0.05, 0.05, 0.06), null, Vector3(0, 0, 0), 0.0, "metal")
			part("box", mp + Vector3(0, 0, 0.035), Vector3(0.62, 0.38, 0.01), Color(0.3, 0.45, 0.4), null, Vector3.ZERO, 1.2)
	label(KIOSK + Vector3(0, 2.5, 1.12), 0, "SECURITY", 0.12, Color(0.85, 0.85, 0.9), true)
	label(KIOSK + Vector3(0, 1.163, 0.6), -90, "BACK SOON\nAT DINNER\n(HOME & FAMILY)", 0.03, Color(0.15, 0.15, 0.2), false).rotation_degrees = Vector3(-90, 0, 0)
	part("box", KIOSK + Vector3(0, 1.156, 0.6), Vector3(0.3, 0.005, 0.22), Color(1.0, 0.97, 0.7))   # (lying on the desk, not in it)
	interactable(KIOSK + Vector3(0, 1.3, 1.2), Vector3(3.4, 0.6, 0.6), func(): return "Read the note",
		func():
			Game.set_flag("sl_note")
			Game.hud.show_thought("'Back soon. At dinner. Home & Family.' ...A shop. He's having dinner in a shop.", 4.0))
	omni(KIOSK + Vector3(0, 2.0, 0), Color(0.5, 0.7, 0.65), 0.6, 5.0, false)
	# the fountain: dry, coins in the bottom
	var f := Vector3(0, 0, -56.0)
	shape_at("cylinder", f + Vector3(0, 0.3, 0), Vector3(5.0, 0.6, 5.0), Color(0.82, 0.8, 0.76), true, Vector3.ZERO, "concrete")
	shape_at("cylinder", f + Vector3(0, 0.56, 0), Vector3(4.4, 0.1, 4.4), Color(0.4, 0.42, 0.42), false, Vector3.ZERO, "tiles_pool")   # (a centimetre above the basin's top)
	shape_at("cylinder", f + Vector3(0, 1.2, 0), Vector3(0.5, 1.4, 0.5), Color(0.82, 0.8, 0.76), true, Vector3.ZERO, "concrete")
	if not scatter_prop("fountain_coins", f + Vector3(0, 0.611, 0), 0.0, 1.0, false):
		for k in 30:
			var a := randf() * TAU
			var r := randf_range(0.5, 2.0)
			shape_at("cylinder", f + Vector3(cos(a) * r, 0.61, sin(a) * r), Vector3(0.025, 0.004, 0.025), Color(0.8, 0.65, 0.3), false, Vector3.ZERO, "metal")
	trigger(KIOSK + Vector3(0, 1.2, 4.0), Vector3(10, 2.4, 2), func():
		Game.hud.show_thought("Security. Nobody at the desk. ...There's a note.", 2.5))


## THE PERFECT FAMILY at dinner, in Home & Family. The guard at the head of the table.
func _family_table() -> void:
	var t := FAMILY
	if not furnish("dining_table_long", t, 180.0, Vector3(1.2, 0.78, 2.4), Vector3(0, 0.39, 0)):
		box(t + Vector3(0, 0.75, 0), Vector3(1.2, 0.06, 2.4), Color(0.45, 0.3, 0.2), true, 0.0, "wood")
		box(t + Vector3(0, 0.37, 0), Vector3(0.2, 0.74, 0.2), Color(0.35, 0.25, 0.15), false, 0.0, "wood")
		for k in 4:
			shape_at("cylinder", t + Vector3(0, 0.79, -0.9 + k * 0.6), Vector3(0.28, 0.02, 0.28), Color(0.95, 0.95, 0.92))
		for k in 3:
			part("sphere", t + Vector3(0.0, 0.85, -0.9 + k * 0.6), Vector3(0.12, 0.08, 0.12), Color(0.45, 0.3, 0.15))   # plastic food
	label(t + Vector3(-3.0, 2.6, 0), 90, "THE PERFECT FAMILY", 0.14, Color(0.6, 0.15, 0.12), false)
	# the guard (in uniform), the mother, the child; the fourth chair empty, by the aisle
	var seats := [[t + Vector3(-1.4, 0, -0.6), 90.0, 1.0, Color(0.12, 0.14, 0.25), 1], [t + Vector3(-1.4, 0, 0.6), 90.0, 0.95, Color(0.88, 0.8, 0.74), 2],
		[t + Vector3(1.4, 0, -0.6), -90.0, 0.68, Color(0.9, 0.84, 0.78), 1]]
	for s in seats:
		_chair(s[0], s[1])
		var m := _mannequin(s[0], s[1], "sit", false, s[4], s[3], s[2])
		m.set_meta("wakes", "sl_family")
		_family.append(m)
	_chair(SEAT, -90.0)
	label(SEAT + Vector3(-0.55, 0.82, 0), -90, "~ YOU ~", 0.06, Color(0.2, 0.15, 0.1), false)
	# the keys, at your place
	_keys = group(t + Vector3(0.3, 0.79, 0.6))
	if prop("key", Vector3(0, 0.006, 0), 30.0, 1.0, _keys) == null:
		part("box", Vector3.ZERO, Vector3(0.06, 0.01, 0.06), Color(0.7, 0.68, 0.6), _keys, Vector3.ZERO, 0.0, "metal")
	else:
		prop("key", Vector3(0.03, 0.012, 0.02), 75.0, 1.0, _keys)
	interactable(SEAT + Vector3(0, 0.7, 0), Vector3(0.9, 1.0, 0.9), func(): return "Sit down" if not Game.has_flag("sl_family") else "",
		func(): _sit(), func(): return not Game.has_flag("sl_family"))
	trigger(Vector3(-HALF - 1.5, 1.2, FAMILY.z), Vector3(2, 2.4, 3), func():
		Game.hud.show_thought("A family at dinner. They've laid a place for one more. ...The guard's keys are on the empty plate.", 4.0))


func _chair(at: Vector3, yaw: float) -> void:
	if furnish("chair_wood", at, yaw, Vector3(0.45, 0.5, 0.45), Vector3(0, 0.25, 0)):
		return
	box(at + Vector3(0, 0.45, 0), Vector3(0.5, 0.06, 0.5), Color(0.5, 0.35, 0.22), true, yaw, "wood")
	var back := at + Vector3(0, 0.75, 0) + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -0.24)
	box(back, Vector3(0.5, 0.6, 0.05), Color(0.5, 0.35, 0.22), false, yaw, "wood")


func _sit() -> void:
	if _seated:
		return
	_seated = true
	Game.in_sequence = true
	Game.set_mode("cinematic")
	var pl: Player = Game.player
	var t := Game._seq
	# in the chair: still (no walking off), your eyes where a seated person's are - above the table, not under it
	pl.set_physics_process(false)
	pl.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(90)), SEAT + Vector3(0.12, 0.0, 0)))
	create_tween().tween_property(pl.head, "position:y", 1.18, 0.6).set_trans(Tween.TRANS_SINE)
	Game.look_toward(FAMILY + Vector3(-1.4, 0.9, -0.3), 0.6)
	Sfx.play("creak", -4.0, 0.9)
	await get_tree().create_timer(1.5, false).timeout
	if t != Game._seq:
		pl.set_physics_process(true)
		return
	# the lights go, for a moment
	for l in _pendants:
		l[0].visible = false
	Sfx.play("switch", 0.0, 0.7)
	Sfx.play("horror_swell", -2.0)
	Sfx.stop_music(0.05)
	await get_tree().create_timer(1.6, false).timeout
	if t != Game._seq:
		pl.set_physics_process(true)
		return
	for m in _family:
		m.face_toward(SEAT)
		m.set_pose("sit")
		m._neck.rotation_degrees = Vector3(10, 0, 0)
	for l in _pendants:
		l[0].visible = true
	Sfx.play("switch", -2.0, 0.9)
	Sfx.stinger("hit", -2.0)
	Game.player.dread.add_fear(12.0, "family")
	Game.hud.show_thought("They're all looking at me. They weren't looking at me.", 3.0)
	await get_tree().create_timer(2.0, false).timeout
	if t != Game._seq:
		pl.set_physics_process(true)
		return
	_keys.visible = false
	Sfx.play("page", -4.0, 1.4)
	Game.set_flag("sl_family")
	Game.set_flag("sl_key")
	Game.hud.show_thought("The keys. Thank you for having me. ...I have to go. Every window. Don't look away from the windows.", 4.5)
	Sfx.play_music("muzak", 1.0)
	# up, and a step back from the table
	pl.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(90)), SEAT + Vector3(0.75, 0.05, 0)))
	pl.set_physics_process(true)
	Game.in_sequence = false
	Game.set_mode("game")
	checkpoint_at("keys")
	_wake("sl_family")
	_wake("sl_key")


# ------------------------------------------------------------------ the escalators and the gallery

func _escalators() -> void:
	# the hall at the end: a glass balustrade along the gallery's edge, the escalators side by side
	_escalator(ESC, true)
	_escalator(ESC + Vector3(3.2, 0, 0), false)
	label(Vector3(0, 7.2, END_Z + 0.1), 0, "GALLERY  .  LIFELIKE", 0.22, Color(0.95, 0.3, 0.25), true)
	omni(Vector3(0, 7.0, END_Z - 1.0), Color(0.95, 0.3, 0.25), 0.6, 8.0, false)


## A stopped escalator climbing 5 m toward -z. Only the working one has a grille (and a way up); the other is
## fenced off at the top, its steps half gone.
func _escalator(bottom: Vector3, working: bool) -> void:
	var top := bottom + Vector3(0, STOREY, -ESC_RUN)
	var mid := (bottom + top) * 0.5
	var length := Vector3(0, STOREY, ESC_RUN).length()
	if working:
		var ramp := StaticBody3D.new()
		ramp.position = mid
		ramp.rotation_degrees.x = 30.0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.4, 0.1, length + 0.4)
		cs.shape = bs
		cs.position.y = -0.05
		ramp.add_child(cs)
		add_child(ramp)
	else:
		blocker(mid + Vector3(0, 0.5, 0), Vector3(1.4, 1.0, length))
		blocker(bottom + Vector3(0, 1.0, 0.4), Vector3(1.6, 2.0, 0.1))
	var steps := 26
	for k in steps:
		if not working and k > 18 and k % 3 != 0:
			continue
		var p := bottom.lerp(top, (k + 0.5) / steps)
		if scatter_prop("escalator_step", p, 0.0, 1.0, false):
			continue
		part("box", p + Vector3(0, -0.1, 0), Vector3(1.2, 0.2, ESC_RUN / steps + 0.02), Color(0.32, 0.32, 0.34), null, Vector3.ZERO, 0.0, "metal")
		part("box", p + Vector3(0, 0.005, -ESC_RUN / steps * 0.45), Vector3(1.2, 0.012, 0.03), Color(0.9, 0.75, 0.2), null, Vector3.ZERO, 0.6)   # yellow step edges
	for s in [-1.0, 1.0]:
		var side := solid_box(mid + Vector3(s * 0.75, 0.55, 0), Vector3(0.1, 1.1, length + 0.6), Color(0.75, 0.8, 0.82), null, "glass")
		side.rotation_degrees.x = 30.0
		part("box", mid + Vector3(s * 0.75, 1.13, 0), Vector3(0.12, 0.08, length + 0.6), Color(0.05, 0.05, 0.05), null, Vector3(30, 0, 0))
		part("box", mid + Vector3(s * 0.75, -0.45, 0), Vector3(0.3, 0.9, length + 0.4), Color(0.75, 0.75, 0.78), null, Vector3(30, 0, 0), 0.0, "metal")
	if working:
		_grille = solid_box(bottom + Vector3(0, 1.3, 0.6), Vector3(1.6, 2.6, 0.06), Color(0.4, 0.42, 0.44), null, "metal")
		(_grille.get_child(1) as MeshInstance3D).transparency = 0.35
		for k in 7:
			part("box", Vector3(-0.6 + k * 0.2, 0, 0.04), Vector3(0.03, 2.6, 0.04), Color(0.25, 0.25, 0.27), _grille, Vector3.ZERO, 0.0, "metal")
		label(bottom + Vector3(0, 2.0, 0.66), 0, "ESCALATOR CLOSED\nPLEASE SEE SECURITY", 0.06, Color(0.9, 0.2, 0.15), false)
		interactable(bottom + Vector3(0, 1.2, 0.9), Vector3(1.8, 2.0, 0.6),
			func(): return "Unlock the grille" if Game.has_flag("sl_key") else "Escalator grille",
			func(): _open_grille(), func(): return _grille != null)


func _open_grille() -> void:
	if not Game.has_flag("sl_key"):
		Game.hud.show_thought("Locked. 'Please see security.' ...Security's at dinner, apparently.", 3.0)
		return
	Sfx.play_at("grind", self, _grille.global_position, -4.0, 20.0)
	var g := _grille
	_grille = null
	var tw := create_tween()
	tw.tween_property(g, "position:y", g.position.y + 2.6, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(g.queue_free)
	Game.set_flag("sl_escalator")


func _gallery() -> void:
	var y := STOREY
	var gl := GAL_Z0 - GAL_Z1
	var gz := (GAL_Z0 + GAL_Z1) * 0.5
	# the floor up there, its edge over the hall, the walls and ceiling round it
	box(Vector3(0, y - 0.15, gz), Vector3(HALF * 2.0, 0.3, gl), FLOOR, true, 0.0, "tiles_floor")
	box(Vector3(0, y * 0.5, END_Z - 12.0 + 0.2), Vector3(HALF * 2.0, y, 0.4), WALL, true, 0.0, "plain@0.45")
	for s in [-1.0, 1.0]:
		box(Vector3(s * (HALF + 0.2), CEIL * 0.5, (END_Z + GAL_Z1) * 0.5), Vector3(0.4, CEIL, END_Z - GAL_Z1), WALL, true, 0.0, "plain@0.45")
	box(Vector3(0, CEIL * 0.5, GAL_Z1 - 0.2), Vector3(HALF * 2.0, CEIL, 0.4), WALL, true, 0.0, "plain@0.45")
	box(Vector3(0, y * 0.5, (END_Z - 12.0 + GAL_Z1) * 0.5), Vector3(HALF * 2.0, y, END_Z - 12.0 - GAL_Z1), Color(0.3, 0.3, 0.3), true)   # (solid under the gallery's far end)
	# the balustrade along the gallery's edge (a gap where the escalator arrives)
	for seg in [[-HALF, ESC.x - 0.8], [ESC.x + 0.8, HALF]]:
		var c := Vector3((seg[0] + seg[1]) * 0.5, y + 0.55, GAL_Z0 + 0.05)
		box(c, Vector3(seg[1] - seg[0], 1.1, 0.06), Color(0.7, 0.78, 0.8), true, 0.0, "glass")
		box(c + Vector3(0, 0.57, 0), Vector3(seg[1] - seg[0], 0.06, 0.1), TRIM, false, 0.0, "metal")
	label(Vector3(0, y + 3.4, GAL_Z0 - 0.5), 180, "LIFELIKE", 0.3, Color(0.5, 0.12, 0.1), false)
	# light sections down the gallery: these are the ones that fail
	for k in 6:
		var z := GAL_Z0 - 3.0 - k * 5.5
		var panel := part("box", Vector3(0, CEIL - 0.05, z), Vector3(5.0, 0.05, 0.6), Color(0.95, 0.97, 1.0), null, Vector3.ZERO, 2.5)
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := omni(Vector3(0, CEIL - 0.6, z), Color(0.95, 0.97, 1.0), 1.2, 10.0, false)
		_sections.append({"z": z, "lights": [l], "panels": [panel], "on": true})
	# the studies: plinths in two rows, each figure more real than the last
	var rows := [-3.8, 3.8]
	for k in 4:
		var at := Vector3(rows[k % 2], y, GAL_Z0 - 4.0 - k * 3.0)
		var m := _mannequin(at, 180.0 if k % 2 == 0 else 160.0, ["stand", "hip", "point", "stand"][k], true, mini(k, 2))
		m.set_meta("wakes", "sl_lights3")
		label(at + Vector3(0, 0.3, 0.75), 0, "STUDY No. %d" % (k + 1), 0.05, Color(0.2, 0.2, 0.2), false)
	# then people. people you've met. frozen on plinths under spotlights.
	var people := [
		["MINA  (ice cream)", {"skin": Color(0.86, 0.64, 0.5), "hair": Color(0.32, 0.16, 0.07), "shirt": Color(0.95, 0.55, 0.62),
			"pants": Color(0.2, 0.25, 0.42), "apron": true, "cap": true, "cap_color": Color(0.98, 0.98, 0.95), "height": 0.95, "hair_style": "bun", "build": 0.92}],
		["MR. HALVORSEN  (pigeons)", {"skin": Color(0.84, 0.68, 0.58), "hair": Color(0.78, 0.78, 0.76), "shirt": Color(0.42, 0.47, 0.34),
			"pants": Color(0.33, 0.29, 0.24), "cap": true, "cap_color": Color(0.28, 0.28, 0.3), "sleeves": "long", "hair_style": "short", "build": 1.05}],
		["THEO  (kite)", {"skin": Color(0.58, 0.4, 0.28), "hair": Color(0.05, 0.04, 0.04), "shirt": Color(0.96, 0.8, 0.2), "pants": Color(0.25, 0.4, 0.62),
			"height": 0.68, "cap": true, "cap_color": Color(0.85, 0.15, 0.12), "hair_style": "curly", "build": 0.9}],
	]
	for k in people.size():
		var at := Vector3(rows[k % 2], y, GAL_Z0 - 17.0 - k * 4.0)
		shape_at("cylinder", at + Vector3(0, 0.06, 0), Vector3(0.9, 0.12, 0.9), TRIM, true, Vector3.ZERO, "metal")
		var hmn := Human.new()
		add_child(hmn)
		hmn.build(people[k][1])
		hmn.position = at + Vector3(0, 0.12, 0)
		hmn.rotation_degrees.y = 180.0
		hmn.set_frozen(true)
		label(at + Vector3(0, 0.3, 0.75), 0, people[k][0], 0.05, Color(0.2, 0.2, 0.2), false)
		spot(at + Vector3(0, 3.8, 1.2), at + Vector3(0, 1.2, 0), Color(1.0, 0.92, 0.8), 3.0, 7.0, 25.0, false)
	# the last plinth: empty. your card on it.
	var last := Vector3(0, y, GAL_Z1 + 3.5)
	shape_at("cylinder", last + Vector3(0, 0.06, 0), Vector3(0.9, 0.12, 0.9), TRIM, true, Vector3.ZERO, "metal")
	label(last + Vector3(0, 0.3, 0.75), 0, "YOU  (coming soon)", 0.06, Color(0.5, 0.1, 0.08), false)
	spot(last + Vector3(0, 3.8, 1.2), last + Vector3(0, 1.0, 0), Color(1.0, 0.92, 0.8), 3.0, 7.0, 25.0, false)
	for k in 6:
		var s := -1.0 if k % 2 == 0 else 1.0
		var at := Vector3(s * (HALF - 0.8), y, GAL_Z0 - 6.0 - k * 4.5)
		var m := _mannequin(at, -90.0 * s, ["stand", "wave", "hip"][k % 3], true, 1)
		m.set_meta("wakes", "sl_lights3")
	# the staff exit
	box(EXIT + Vector3(0, 1.15, 0.1), Vector3(1.4, 2.3, 0.1), Color(0.3, 0.32, 0.3), false, 0.0, "metal")
	part("box", EXIT + Vector3(0, 2.6, 0.2), Vector3(1.0, 0.25, 0.04), Color(0.1, 0.8, 0.3), null, Vector3.ZERO, 2.5)
	label(EXIT + Vector3(0, 2.6, 0.23), 0, "STAFF EXIT", 0.07, Color(1, 1, 1), true)
	interactable(EXIT + Vector3(0, 1.1, 0.5), Vector3(1.4, 2.0, 0.6), func(): return "Staff exit",
		func():
			Sfx.play("door_creak", -2.0, 0.8)
			Game.on_stilllife_exit())
	trigger(Vector3(ESC.x, y + 1.2, GAL_Z0 - 1.0), Vector3(3, 2.4, 2), func():
		if Game.has_flag("sl_level3"):
			return
		Game.set_flag("sl_level3")
		checkpoint_at("gallery")
		Game.hud.show_thought("'LIFELIKE.' ...The exit's at the far end. Past all of them.", 3.5))
	trigger(Vector3(0, y + 1.2, GAL_Z0 - 13.0), Vector3(HALF * 2.0, 2.4, 2), func(): _begin_climax())


# ------------------------------------------------------------------ mannequins

func _mannequin(pos: Vector3, yaw: float, pose: String, stand := true, realism := 0, col := Color(0.9, 0.86, 0.8), h := 1.0) -> Mannequin:
	var m := Mannequin.new()
	add_child(m)
	m.pose = pose
	m.build(col, realism, h)
	m.position = pos
	m.rotation_degrees.y = yaw
	m.home = pos
	m.level_y = floorf((pos.y + 0.5) / 5.0) * 5.0
	if stand:
		# a round plinth; when it walks off, the plinth stays
		shape_at("cylinder", Vector3(pos.x, m.level_y + 0.06, pos.z), Vector3(0.7, 0.12, 0.7), TRIM, true, Vector3.ZERO, "metal")
		m.position.y = m.level_y + 0.12
	_figures.append(m)
	return m


func _wake(flag: String) -> void:
	for m in _figures:
		if m.get_meta("wakes", "") == flag:
			m.hunting = true


## None of them ever leaves its plinth. But every one you can't see changes: a new stance, and its face
## turned to you. The restless ones (woken by what you've done) change sooner, and into worse.
func _update_figures(delta: float, p: Vector3) -> void:
	_creak_t -= delta
	for m in _figures:
		if not m.visible or m.pose == "sit" or m in _chasers:
			continue
		var head := m.head_position()
		var seen := Observation.is_observed(head + Vector3(0, -0.5, 0), 0.6) and _lit_at(m.global_position)
		if seen:
			m.unseen_t = 0.0
			continue
		m.unseen_t += delta
		var restless := m.hunting
		if m.unseen_t < (1.2 if restless else 3.0) or randf() > delta * (0.8 if restless else 0.25):
			continue
		var d := m.global_position.distance_to(p)
		if d > 18.0:
			continue
		m.unseen_t = 0.0
		var poses: Array = (["point", "reach", "reach", "lunge", "hip"] if restless else ["stand", "hip", "wave", "point"]).filter(func(q): return q != m.pose)
		m.set_pose(poses.pick_random())
		m.face_toward(p)
		if restless and _creak_t <= 0.0 and d < 12.0:
			_creak_t = randf_range(1.5, 3.0)
			Sfx.play_at("creak", self, m.global_position + Vector3(0, 1.0, 0), -10.0, 14.0)


## A step from `from` along `dir`, turning aside if something's in the way.
func _clear_step(from: Vector3, dir: Vector3, step: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	for a in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var d := dir.rotated(Vector3.UP, a)
		var o := from + Vector3(0, 0.9, 0)
		var q := PhysicsRayQueryParameters3D.create(o, o + d * (step + 0.3), 1)
		q.exclude = [Game.player.get_rid()]
		if space.intersect_ray(q).is_empty():
			return d * step
	return Vector3.ZERO


func _lit_at(pos: Vector3) -> bool:
	if pos.y < STOREY - 0.5 or pos.x > UP.x - 60.0:
		return _power > 0.5
	for s in _sections:
		if absf(pos.z - s.z) < 3.0:
			return s.on
	return true


func _begin_climax() -> void:
	if _climax_t >= 0.0:
		return
	_climax_t = 0.0
	Sfx.play_music("suspense", 0.4)
	Game.set_flag("sl_lights3")
	Sfx.stinger("braam", -2.0)
	Sfx.play("switch", 2.0, 0.5)
	Game.hud.show_thought("The lights - behind me - they're going out. ...Every one of them is turned this way now.", 4.5)
	_wake("sl_lights3")


func _update_climax(delta: float) -> void:
	if _climax_t < 0.0:
		return
	_climax_t += delta
	# a section every 2.5 s, from the top of the escalator toward the exit (never the last one, at the door)
	for k in _sections.size() - 1:
		var s: Dictionary = _sections[k]
		if s.on and _climax_t > 0.5 + k * 2.5:
			s.on = false
			for l in s.lights:
				l.visible = false
			for p in s.panels:
				p.material_override = Shapes.material(Color(0.2, 0.2, 0.2))
			Sfx.play("switch", -2.0, 0.6)
	# and it really is darker: the ambient goes with them, section by section
	var on := _sections.filter(func(x): return x.on).size()
	_gallery_dark = 1.0 - float(on) / maxf(float(_sections.size()), 1.0)


# ------------------------------------------------------------------ runtime

func on_player_entered(from_save: bool) -> void:
	_t = 0.0
	_hint = 2 if from_save else 0
	# back from a checkpoint: you've had dinner, you have the keys; maybe the grille's up
	if Game.has_flag("sl_family"):
		_seated = true
		_keys.visible = false
		for m in _family:
			m.face_toward(SEAT)
		_wake("sl_family")
		_wake("sl_key")
	if Game.has_flag("sl_escalator") and _grille != null:
		_grille.queue_free()
		_grille = null
	if Game.has_flag("sl_card"):
		_card.visible = false
		_open_aisle()
	if Game.has_flag("sl_l3") and _l3_block != null:
		_l3_block.queue_free()
		_l3_block = null
		open_door(_l3_door, -100.0, 0.01)
	if Game.has_flag("sl_shutter") and _shutter != null:
		_shutter.queue_free()
		_shutter = null


func _process(delta: float) -> void:
	_t += delta
	_look_acc += delta
	var look_dt := 0.0
	if _look_acc >= 0.1:
		look_dt = _look_acc
		_look_acc = 0.0
	_update_signs(delta, look_dt)
	var pl: Player = Game.player
	if pl == null or Game.in_sequence:
		return
	var p := pl.global_position
	if look_dt > 0.0:
		_update_figures(look_dt, p)
	_update_climax(delta)
	_update_power(delta, p)
	for l in _pendants:
		if l[0].visible and randf() < 0.003 and Settings.flashing_ok():
			l[0].light_energy = l[1] * 0.2 * _power
		else:
			l[0].light_energy = move_toward(l[0].light_energy, l[1] * _power, delta * 8.0)
	if _hint == 0 and _t > 2.0:
		_hint = 1
		Game.hud.show_thought("A car park. Level 2. ...And over there, the Emporium, every window lit. At three in the morning.", 4.5)
	elif _hint == 2 and _t > 7.0 and _locked_in:
		_hint = 3
		Game.hud.show_hint("They only move when you aren't looking.", 6.0)
	if not _locked_in and p.z < -2.5:
		_lock_in()
	if not observer.visible and p.y > STOREY - 0.5 and p.y < 9.5 and p.x < 100.0:
		_obs_t -= delta
		if _obs_t <= 0.0:
			_obs_t = 12.0
			observer.try_appear_at(Vector3(randf_range(-5, 5), STOREY, randf_range(GAL_Z1 + 4.0, GAL_Z0 - 4.0)))


## The neon: buzzing, the odd letter dropping out - and the ones that read differently when you look back.
func _update_signs(delta: float, look_dt: float) -> void:
	for s in _signs:
		var lb: Label3D = s[0]
		var quirk: String = s[3]
		if look_dt > 0.0 and quirk in ["fun_run", "sale_stay"]:
			var seen := Observation.is_observed(lb.global_position, 1.5)
			if not seen and randf() < look_dt * 0.3:
				lb.text = s[4] if lb.text == s[5] else s[5]
		if Settings.flashing_ok() and randf() < delta * 0.15 and _power > 0.5:
			lb.modulate.a = 0.35
			(s[1] as OmniLight3D).light_energy = s[2] * 0.3
		else:
			lb.modulate.a = move_toward(lb.modulate.a, lerpf(0.04, 1.0, _power), delta * 6.0)
			(s[1] as OmniLight3D).light_energy = move_toward((s[1] as OmniLight3D).light_energy, s[2] * _power, delta * 6.0)



# ------------------------------------------------------------------ the way in: the car park, the link bridge
# You come to the Emporium the way everybody does: level 2 of its multi-storey, at night. Columns and painted
# bays and tube lights (some dead), a handful of cars left overnight, the pay machine with somebody at it - a
# mannequin, standing there like it's finding change - and another by a car. The lift's out of order. Over the
# parapet, the town, dark but for its street lamps. Then the glass link bridge to the Emporium's front, every
# window lit; in through the doors, and they lock behind you.

const PARK := Rect2(-30, 20, 60, 50)       # level 2: x -30..30, z 20..70
const PARK_H := 2.8
const BRIDGE_Z := 20.0                     # the link bridge: x -2.5..2.5, z 1..20


func _car_park() -> void:
	var concrete := Color(0.55, 0.55, 0.53)
	var x0 := PARK.position.x
	var x1 := PARK.end.x
	var z0 := PARK.position.y
	var z1 := PARK.end.y
	box(Vector3(0, -0.15, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.3, z1 - z0), concrete.darkened(0.25), true, 0.0, "concrete")
	box(Vector3(0, PARK_H + 0.15, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.3, z1 - z0), concrete.darkened(0.1), true, 0.0, "concrete")
	# the sides: a parapet you can lean on, open above it to the night (and nothing over it: a wall you don't see)
	wall_run(Vector3(x0, 0, z0 + 0.15), Vector3(x0, 0, z1 + 0.15), 1.1, [], concrete, "concrete", 0.3)
	wall_run(Vector3(x1, 0, z0 + 0.15), Vector3(x1, 0, z1 + 0.15), 1.1, [], concrete, "concrete", 0.3)
	wall_run(Vector3(x0 - 0.15, 0, z1), Vector3(x1 + 0.15, 0, z1), 1.1, [], concrete, "concrete", 0.3)
	for b in [[Vector3(x0, 1.95, (z0 + z1) * 0.5), Vector3(0.3, 1.7, z1 - z0)], [Vector3(x1, 1.95, (z0 + z1) * 0.5), Vector3(0.3, 1.7, z1 - z0)],
			[Vector3(0, 1.95, z1), Vector3(x1 - x0, 1.7, 0.3)]]:
		blocker(b[0], b[1])
	# the north wall, the Emporium's side: the bridge, and the lifts
	wall_run(Vector3(x0 - 0.15, 0, z0), Vector3(x1 + 0.15, 0, z0), PARK_H, [[-2.35, 2.35, 2.6]], concrete, "concrete", 0.3)
	label(Vector3(0, 2.55, z0 + 0.17), 180.0, "THE EMPORIUM  -  LINK BRIDGE", 0.09, Color(1.0, 0.75, 0.35), true)
	# columns, the bays, the arrows on the floor
	var x := x0 + 6.0
	while x < x1 - 1.0:
		var z := z0 + 6.0
		while z < z1 - 1.0:
			box(Vector3(x, PARK_H * 0.5, z), Vector3(0.6, PARK_H, 0.6), concrete, true, 0.0, "concrete")
			box(Vector3(x, 0.5, z), Vector3(0.62, 1.0, 0.62), Color(0.85, 0.75, 0.2), false)      # yellow at the bottom
			z += 8.0
		x += 8.0
	for row in [z0 + 3.0, z0 + 13.0, z0 + 27.0, z0 + 37.0]:
		for k in 21:
			var bx := x0 + 2.0 + k * 2.6
			box(Vector3(bx, 0.004, row), Vector3(0.1, 0.008, 4.6), Color(0.9, 0.9, 0.86), false)
	for z in [z0 + 8.5, z0 + 32.5, z0 + 46.0]:
		for k in 4:
			box(Vector3(-15.0 + k * 10.0, 0.004, z), Vector3(1.6, 0.008, 0.35), Color(0.9, 0.9, 0.86), false, 0.0)
	label(Vector3(x0 + 6.31, 1.7, z0 + 14.0), 90.0, "P2", 0.5, Color(0.95, 0.85, 0.2), false)
	label(Vector3(x1 - 6.31, 1.7, z0 + 30.0), -90.0, "P2", 0.5, Color(0.95, 0.85, 0.2), false)
	# light: tubes in rows, a few dead, one that won't settle
	for k in 6:
		for j in 5:
			var lp := Vector3(x0 + 5.0 + k * 10.0, PARK_H - 0.04, z0 + 5.0 + j * 10.0)
			var dead := (k * 5 + j) % 7 == 3
			part("box", lp, Vector3(0.15, 0.05, 1.4), Color(0.9, 1.0, 0.92) if not dead else Color(0.25, 0.25, 0.25), null, Vector3.ZERO, 2.2 if not dead else 0.0)
			if not dead:                 # each its own pool of light, and gaps where the dead ones are
				omni(lp - Vector3(0, 0.36, 0), Color(0.88, 1.0, 0.9), 0.62, 8.5, false)
	ambient("hum", Vector3(0, PARK_H - 0.3, 45.0), true, -16.0, 30.0)
	ambient("wind", Vector3(0, 1.5, z1), true, -18.0, 30.0)
	# the cars left overnight
	for c in [[Vector3(-22.0, 0, z0 + 3.0), 0.0, 0], [Vector3(-9.0, 0, z0 + 13.0), 180.0, 1], [Vector3(14.6, 0, z0 + 3.0), 0.0, 2],
			[Vector3(22.4, 0, z0 + 27.0), 0.0, 3], [Vector3(-17.0, 0, z0 + 37.0), 180.0, 4], [Vector3(4.2, 0, z0 + 37.0), 180.0, 0]]:
		if prop("car_%d" % c[2], c[0], c[1]) == null:
			box(c[0] + Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 4.2), Color(0.4, 0.4, 0.45), true, c[1], "metal")
		blocker(c[0] + Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 4.2))
	# the pay machine, and somebody at it; somebody else by a car
	var pay := Vector3(-8.0, 0, 66.6)
	if not furnish("ticket_machine", pay, 180.0, Vector3(0.8, 1.7, 0.5), Vector3(0, 0.85, 0)):
		box(pay + Vector3(0, 0.85, 0), Vector3(0.8, 1.7, 0.5), Color(0.2, 0.35, 0.55), true, 0.0, "metal")
	label(pay + Vector3(0, 2.1, -0.3), 180.0, "PAY HERE", 0.07, Color(0.95, 0.85, 0.2), false)
	_mannequin(pay + Vector3(0.0, 0, -0.75), 0.0, "point", false, 2)
	_mannequin(Vector3(-15.6, 0, z0 + 37.4), 90.0, "stand", false, 1, Color(0.25, 0.22, 0.2))
	interactable(pay + Vector3(0, 1.1, -0.4), Vector3(0.9, 1.0, 0.5), func(): return "The pay machine",
		func(): Game.hud.show_thought("'PLEASE INSERT TICKET.' ...It's been asking that for a long time.", 3.5))
	# the lifts, out of order
	for k in 2:
		if prop("lift_door", Vector3(13.0 + k * 2.2 - 0.4, 0, z0 + 0.17), 180.0) != null:
			prop("lift_door", Vector3(13.0 + k * 2.2 + 0.4, 0, z0 + 0.17), 180.0)
			continue
		part("box", Vector3(13.0 + k * 2.2, 1.1, z0 + 0.17), Vector3(1.6, 2.2, 0.04), Color(0.55, 0.57, 0.6), null, Vector3.ZERO, 0.0, "metal")
	label(Vector3(14.1, 2.45, z0 + 0.19), 180.0, "OUT OF ORDER", 0.07, Color(0.85, 0.2, 0.15), false)
	interactable(Vector3(14.1, 1.2, z0 + 0.5), Vector3(4.4, 2.2, 0.4), func(): return "The lifts",
		func(): Game.hud.show_thought("Out of order. 'PLEASE USE THE LINK BRIDGE.' ...There's nowhere else to go but in.", 3.5))
	# the ramp down: chained off
	box(Vector3(26.0, -0.8, z0 + 40.0), Vector3(6.0, 0.2, 14.0), concrete.darkened(0.3), false, 0.0, "concrete")
	shape_at("cylinder", Vector3(23.0, 1.0, z0 + 33.0), Vector3(0.1, 0.1, 6.0), Color(0.85, 0.2, 0.15), false, Vector3(0, 90, 90))
	blocker(Vector3(26.0, 1.0, z0 + 33.0), Vector3(7.0, 2.0, 0.3))
	label(Vector3(26.0, 2.4, z0 + 32.9), 0.0, "RAMP CLOSED", 0.08, Color(0.9, 0.9, 0.85), false)
	trigger(Vector3(-8.0, 1.0, 66.0), Vector3(3, 2, 3), func():
		Game.hud.show_thought("Somebody at the machine - ...a mannequin. In a coat. Standing there like it's looking for change.", 4.0), true)
	_link_bridge()
	_the_town()


func _link_bridge() -> void:
	# glass both sides, a roof, a carpet runner; the Emporium's front ahead, lit
	var z0 := 1.0
	var z1 := BRIDGE_Z
	box(Vector3(0, -0.1, (z0 + z1) * 0.5), Vector3(5.3, 0.2, z1 - z0), Color(0.45, 0.45, 0.47), true, 0.0, "tiles_floor")   # (wide enough for the glass to stand on)
	box(Vector3(0, 0.004, (z0 + z1) * 0.5), Vector3(2.0, 0.008, z1 - z0), Color(0.45, 0.12, 0.15), false, 0.0, "carpet")
	box(Vector3(0, 3.05, (z0 + z1) * 0.5), Vector3(5.4, 0.1, z1 - z0), Color(0.3, 0.32, 0.34), true, 0.0, "metal")
	for sx in [-2.55, 2.55]:
		glass_pane(Vector3(sx, 1.5, (0.62 + z1) * 0.5), Vector3(0.03, 3.0, z1 - 0.62))      # (right up to the Emporium's front)
		box(Vector3(sx, 0.08, (z0 + z1) * 0.5), Vector3(0.12, 0.16, z1 - z0), Color(0.3, 0.32, 0.34), false, 0.0, "metal")
		var z := z0 + 2.0
		while z < z1:
			box(Vector3(sx, 1.5, z), Vector3(0.08, 3.0, 0.08), Color(0.3, 0.32, 0.34), false, 0.0, "metal")
			z += 3.0
	for z in [5.0, 11.0, 17.0]:
		part("box", Vector3(0, 2.98, z), Vector3(0.8, 0.04, 0.3), Color(1.0, 0.95, 0.85), null, Vector3.ZERO, 2.0)
		omni(Vector3(0, 2.6, z), Color(1.0, 0.92, 0.8), 0.7, 6.0, false)
	label(Vector3(-2.4, 1.6, 9.0), 90.0, "THE EMPORIUM\nOPEN LATE", 0.09, Color(1.0, 0.75, 0.35), true)
	# the Emporium's front, either side of the arcade's glass, up to its roofline
	for sx in [-1.0, 1.0]:
		box(Vector3(sx * 20.0, 6.0, 0.75), Vector3(20.0, 12.0, 0.3), Color(0.85, 0.83, 0.78), true, 0.0, "plaster")
	box(Vector3(0, 10.5, 0.75), Vector3(20.0, 3.0, 0.3), Color(0.85, 0.83, 0.78), true, 0.0, "plaster")
	for k in 8:
		part("box", Vector3(-14.0 + k * 4.0, 11.6, 0.95), Vector3(0.3, 0.3, 0.05), Color(1.0, 0.8, 0.45), null, Vector3.ZERO, 3.0)
	trigger(Vector3(0, 1.3, 15.0), Vector3(4.5, 2.6, 1.0), func():
		Game.hud.show_thought("The Emporium. Every shop lit. The music playing. ...For nobody. At three in the morning.", 4.0))


func _the_town() -> void:
	# far below and away: the town, dark, but for rows of street lamps going off into the distance
	box(Vector3(0, -12.0, 120.0), Vector3(600.0, 0.2, 600.0), Color(0.03, 0.03, 0.04), false)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Shapes.mesh("sphere")
	var pts := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for row in 9:
		var a := rng.randf() * PI
		var start := Vector3(rng.randf_range(-200.0, 200.0), -11.5, rng.randf_range(90.0, 300.0))
		var dir := Vector3(cos(a), 0, sin(a))
		for k in 24:
			pts.append(start + dir * (k * 9.0 - 100.0))
	for k in 60:
		pts.append(Vector3(rng.randf_range(-260.0, 260.0), rng.randf_range(-11.0, 4.0), rng.randf_range(80.0, 340.0)))      # a window lit here and there
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.6), pts[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.62, 0.25)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## In through the doors - and they slide shut, and lock.
func _lock_in() -> void:
	_locked_in = true
	_hint = maxi(_hint, 2)
	_entry_block.get_child(0).disabled = false
	for k in _entry_leaves.size():
		var leaf := _entry_leaves[k]
		create_tween().tween_property(leaf, "position:x", -1.25 if k == 0 else 1.25, 0.8).set_trans(Tween.TRANS_SINE)
	Sfx.play("thud", -2.0, 0.7)
	checkpoint_at("arcade")
	Game.hud.show_thought("The doors - they've shut. Locked. Behind me. ...Well. In, then.", 3.5)


# ------------------------------------------------------------------ the power
# Every lamp, sign and glowing globe on the shop floor, and the light in the air itself, follows the power. Once
# you're locked in, every so often it goes: a flicker, a thunk, the music dies - and in the dark, with only the
# green EXIT lights, the nearest of them step down off their plinths and come for you. You'll hear them: plastic
# on tile, quick. In the dark you can't hold them with your eyes unless they're right in front of you. Then the
# power comes back, and they're wherever they'd got to.

var _env: Environment
var _globes: Array[MeshInstance3D] = []
var _floor_lights: Array = []        # [Light3D, base energy]: everything on the shop floor that isn't a pendant/sign
var _power := 1.0                    # 1 lit, 0 dark
var _power_to := 1.0
var _gallery_dark := 0.0             # the finale: how much of the gallery has gone dark
var _blackout_t := -1.0              # seconds of dark left (< 0: none)
var _next_blackout := 55.0
var _flicker := 0.0
var _blackouts := 0
var _chasers: Array[Mannequin] = []
var _emergency: Array[OmniLight3D] = []
var _step_t := 0.0
var no_blackouts := false            # (tests)


func _collect_floor_lights() -> void:
	var skip := {}
	for l in _pendants:
		skip[l[0]] = true
	for s in _signs:
		skip[s[1]] = true
	for s in _sections:
		for l in s.lights:
			skip[l] = true
	for n in find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l is DirectionalLight3D or skip.has(l):
			continue
		var at := l.global_position
		var upstairs := at.distance_to(UP) < 200.0 and at.y > L2_Y - 0.5 and not l in _stair_lights
		if (at.y < STOREY - 0.5 and at.z < 1.0 and at.x < 100.0) or upstairs:   # the shop floors (not the car park, gallery, stairs)
			_floor_lights.append([l, l.light_energy])
	# the emergency lights: dim green, over the shop doors, on only in the dark
	for k in 5:
		var e := omni(Vector3(-HALF + 0.6 if k % 2 == 0 else HALF - 0.6, 3.2, FIRST - 6.0 - k * 17.0), Color(0.3, 1.0, 0.45), 0.0, 7.0, false)
		_emergency.append(e)
	for lv in [L2_Y, L3_Y]:
		for k in 4:
			_emergency.append(omni(_u(Vector3(-HALF + 0.6 if k % 2 == 0 else 5.4, lv + 3.0, -10.0 - k * 18.0)), Color(0.3, 1.0, 0.45), 0.0, 8.0, false))


func _update_power(delta: float, p: Vector3) -> void:
	if _floor_lights.is_empty() and _emergency.is_empty():
		_collect_floor_lights()
	# when it goes, and for how long
	var downstairs := _on_shop_floor(p)
	if _blackout_t < 0.0:
		if _locked_in and downstairs and not no_blackouts and _climax_t < 0.0 and not Game.in_sequence:
			_next_blackout -= delta
			if _next_blackout <= 0.0:
				_start_blackout(p)
	else:
		_blackout_t -= delta
		_update_chase(delta, p)
		if _blackout_t <= 0.0 or not downstairs:
			_end_blackout()
	# the flicker either side of it
	if _flicker > 0.0:
		_flicker -= delta
		_power = randf_range(0.05, 0.9) if Settings.flashing_ok() else lerpf(_power, _power_to, 0.5)
		if _flicker <= 0.0:
			_power = _power_to
	else:
		_power = move_toward(_power, _power_to, delta * 3.0)
	# apply it
	for e in _floor_lights:
		(e[0] as Light3D).light_energy = float(e[1]) * _power
	for g in _globes:
		g.visible = _power > 0.35
	for e in _emergency:
		e.light_energy = 0.32 * (1.0 - _power)
	if _env:
		var in_gallery := p.y > STOREY - 0.5 and p.y < 9.5 and p.x < 100.0
		var gallery := lerpf(1.0, 0.08, _gallery_dark) if in_gallery else 1.0
		_env.ambient_light_energy = lerpf(0.012, 0.18, _power) * gallery


## The arcade, and the upper floors (not the gallery - it has its own dark - nor the stairs, nor the stores).
func _on_shop_floor(p: Vector3) -> bool:
	if p.x < 100.0:
		return p.y < STOREY - 0.5
	var l := p - UP
	var in_tower := l.x > TW_X0 and l.z < TW_Z0 and l.z > TW_Z1
	return absf(l.x) < 12.0 and l.z < 1.0 and l.z > -81.0 and p.y > L2_Y - 0.5 and p.y < 21.0 and not in_tower


func _start_blackout(p: Vector3) -> void:
	_blackouts += 1
	_blackout_t = randf_range(9.0, 13.0)
	_power_to = 0.0
	_flicker = 0.9
	Sfx.play("switch", 2.0, 0.5)
	Sfx.play("sub_drop", -2.0)
	Sfx.stop_music(0.1)
	Game.player.dread.add_fear(10.0, "the power")
	if _blackouts == 1:
		Game.hud.show_thought("The power - ...no. No no no. Something's moving. Plastic. On the tiles.", 4.0)
	# the nearest ones, not yet out of their windows... all of them, eventually
	var hunting_now := Game.has_flag("sl_family")
	var cands := _figures.filter(func(m): return m.visible and m.pose != "sit" and not m in _family \
		and absf(m.global_position.y - p.y) < 2.5 and m.global_position.distance_to(p) < 26.0)
	cands.sort_custom(func(a, b): return a.global_position.distance_to(p) < b.global_position.distance_to(p))
	_chasers.clear()
	for m in cands.slice(0, 5 if hunting_now else 3):
		_chasers.append(m)
		m.hunting = true
		if m.global_position.y > m.level_y + 0.05:
			m.global_position.y = m.level_y        # off the plinth
	_step_t = 0.0


func _end_blackout() -> void:
	_blackout_t = -1.0
	_power_to = 1.0
	_flicker = 0.7
	_next_blackout = randf_range(50.0, 85.0)
	Sfx.play("switch", 0.0, 0.9)
	Sfx.play_music("muzak", 1.5)
	for m in _chasers:
		m.set_pose(["reach", "lunge", "twist", "broken"].pick_random())
		m.face_toward(Game.player.global_position)
		m.unseen_t = 0.0
	if _blackouts == 1 and not _chasers.is_empty():
		Game.hud.show_thought("...They're out. They're not in the windows any more. They're HERE.", 3.5)
	_chasers.clear()


## In the dark: they come. Stop-motion - a snap from stride to stride - and only a glimpse holds them: one right in
## front of you (in the green light, close enough to see) stops dead.
func _update_chase(delta: float, p: Vector3) -> void:
	_step_t -= delta
	var snap := _step_t <= 0.0
	if snap:
		_step_t = randf_range(0.14, 0.22)
	for m in _chasers:
		var d := m.global_position.distance_to(p)
		var seen := d < 3.5 and Observation.is_observed(m.head_position() + Vector3(0, -0.4, 0), 0.6)
		if seen:
			continue
		var to := p - m.global_position
		to.y = 0.0
		if to.length() < 0.05:
			continue
		var spd := lerpf(2.4, 3.3, clampf(1.0 - _blackout_t / 12.0, 0.0, 1.0))
		var len := minf(spd * delta, maxf(d - 0.6, 0.0))
		var step := _clear_step(m.global_position, to.normalized(), len)
		if step == Vector3.ZERO:
			step = to.normalized() * len         # (boxed in - a window, a counter: in the dark, it just comes through)
		m.global_position += step
		m.face_toward(p)
		if snap:
			m.set_pose("crawl" if d < 3.0 and randf() < 0.5 else ("run_b" if m.pose == "run_a" else "run_a"))
			if d < 18.0:
				Sfx.play_at("knock", self, m.global_position + Vector3(0, 0.1, 0), -14.0 + (18.0 - d) * 0.5, 22.0, randf_range(1.5, 1.9))
		if d < 1.1 and not Game.in_sequence:
			_end_blackout()
			Game.entity_death("mannequin", m)
			return


# ------------------------------------------------------------------ upstairs
# LIFELIKE is shuttered ("PRIVATE VIEW"). The key's with the manager - upstairs, through the STAFF STAIRS door on
# the gallery landing: a stair tower (it's a dream: the building is bigger inside) up to
#   LEVEL 2  HOME & LIVING   a furniture showroom you have to walk the whole way round (FOLLOW THE ARROWS): room
#                            set after room set, families of mannequins at home in them. Level 3 needs a staff
#                            keycard; it's at the tills at the far end. Take it, and the lights go. The staff
#                            corridor down the side opens - one way - back to the stairs.
#   LEVEL 3  OFFICES         keycard door; desks, staff at them, the security room; MANAGEMENT - a wing of offices
#                            to turn over for the SHUTTER KEY.
# Then all the way back down, and the shutter.

const UP := Vector3(420.0, 0.0, 380.0)       # where the stair tower and the upper floors are
const L2_Y := 10.0
const L3_Y := 15.0
const TW_X0 := 6.0                           # the stair tower, site-local: x 6..10, z -72..-80
const TW_X1 := 10.0
const TW_Z0 := -72.0
const TW_Z1 := -80.0
const DOOR_Z := -72.9                        # the doorway on every landing (west wall)
const SHUTTER_Z := -98.0
const LANE_WALLS := [-62.0, -52.0, -42.0, -32.0, -22.0, -12.0]
const UPSTAIRS := Color(0.9, 0.88, 0.84)

var _shutter: StaticBody3D
var _card: Node3D
var _aisle_doors: Array = []                 # [door, blocker]
var _l3_door: Node3D
var _l3_block: StaticBody3D


func _u(v: Vector3) -> Vector3:
	return UP + v


func _upstairs() -> void:
	_shutter_build()
	_stair_tower()
	_level2()
	_level3()


## Where the stairs go from, on the gallery landing; and the shutter across LIFELIKE.
func _shutter_build() -> void:
	var y := STOREY
	_shutter = solid_box(Vector3(0, y + 2.0, SHUTTER_Z), Vector3(HALF * 2.0, 4.0, 0.12), Color(0.5, 0.52, 0.55), null, "metal")
	for k in 13:
		part("box", Vector3(0, -1.9 + k * 0.32, 0.07), Vector3(HALF * 2.0, 0.04, 0.03), Color(0.36, 0.37, 0.4), _shutter, Vector3.ZERO, 0.0, "metal")
	label(Vector3(0, y + 2.6, SHUTTER_Z + 0.1), 0, "LIFELIKE  .  PRIVATE VIEW", 0.12, Color(0.5, 0.12, 0.1), false)
	label(Vector3(0, y + 2.2, SHUTTER_Z + 0.1), 0, "CLOSED.  KEYS: MANAGEMENT (LEVEL 3)", 0.06, Color(0.2, 0.2, 0.22), false)
	interactable(Vector3(0, y + 1.2, SHUTTER_Z + 0.5), Vector3(4.0, 2.0, 0.6),
		func(): return "Unlock the shutter" if Game.has_flag("sl_shutter_key") else "Shutter",
		func(): _open_shutter(), func(): return _shutter != null)
	# the staff stairs: a door in the landing's east wall
	var dpos := Vector3(HALF - 0.02, y, -96.3)
	door(dpos, 90.0, Color(0.55, 0.57, 0.6), 0.95, 2.1, "metal")
	label(dpos + Vector3(-0.1, 2.45, 0), -90.0, "STAFF STAIRS", 0.07, Color(0.15, 0.15, 0.15), false)
	label(dpos + Vector3(-0.1, 2.25, 0), -90.0, "LEVELS 2 - 3", 0.05, Color(0.3, 0.3, 0.3), false)
	part("box", dpos + Vector3(-0.08, 2.7, 0), Vector3(0.04, 0.2, 0.6), Color(0.1, 0.8, 0.3), null, Vector3.ZERO, 2.0)
	interactable(dpos + Vector3(-0.3, 1.0, 0), Vector3(0.6, 2.0, 1.2), func(): return "Staff stairs",
		func():
			SearchWing.go(Transform3D(Basis(), _u(Vector3(7.0, 5.05, -72.9))))
			if not Game.has_flag("sl_stairs"):
				Game.set_flag("sl_stairs")
				get_tree().create_timer(1.0, false).timeout.connect(func():
					Game.hud.show_thought("Bare concrete. Stairs, going up a long way. ...This building wasn't this tall from outside.", 4.0)))


func _open_shutter() -> void:
	if not Game.has_flag("sl_shutter_key"):
		Game.hud.show_thought("Locked. 'Keys: management, Level 3.' ...Up the staff stairs, then.", 3.0)
		return
	Sfx.play_at("grind", self, _shutter.global_position, -2.0, 25.0, 0.8)
	var s := _shutter
	_shutter = null
	var tw := create_tween()
	tw.tween_property(s, "position:y", s.position.y + 4.2, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(s.queue_free)
	Game.set_flag("sl_shutter")


## Concrete stairs in a concrete shaft: a landing at every level (5, 10, 15), two flights between.
func _stair_tower() -> void:
	var wall := Color(0.62, 0.62, 0.6)
	var conc := Color(0.55, 0.55, 0.54)
	var y0 := 5.0
	var y1 := 20.0
	var cx := (TW_X0 + TW_X1) * 0.5
	var cz := (TW_Z0 + TW_Z1) * 0.5
	box(_u(Vector3(cx, y0 - 0.15, cz)), Vector3(4.2, 0.3, 8.2), conc, true, 0.0, "concrete")
	box(_u(Vector3(cx, y1 + 0.1, cz)), Vector3(4.4, 0.2, 8.4), conc, true, 0.0, "concrete")
	box(_u(Vector3(cx, (y0 + y1) * 0.5, TW_Z0 - 0.1)), Vector3(4.2, y1 - y0, 0.2), wall, true, 0.0, "concrete")
	box(_u(Vector3(cx, (y0 + y1) * 0.5, TW_Z1 + 0.1)), Vector3(4.2, y1 - y0, 0.2), wall, true, 0.0, "concrete")
	box(_u(Vector3(TW_X1 - 0.1, (y0 + y1) * 0.5, cz)), Vector3(0.2, y1 - y0, 8.2), wall, true, 0.0, "concrete")
	# the west wall, a doorway on each landing
	var dz0 := DOOR_Z + 0.65
	var dz1 := DOOR_Z - 0.65
	for lv in [5.0, 10.0, 15.0]:
		box(_u(Vector3(TW_X0 + 0.1, lv + 2.5, (TW_Z0 + dz0) * 0.5)), Vector3(0.2, 5.0, absf(dz0 - TW_Z0)), wall, true, 0.0, "concrete")
		box(_u(Vector3(TW_X0 + 0.1, lv + 2.5, (dz1 + TW_Z1) * 0.5)), Vector3(0.2, 5.0, absf(TW_Z1 - dz1)), wall, true, 0.0, "concrete")
		box(_u(Vector3(TW_X0 + 0.1, lv + 3.65, DOOR_Z)), Vector3(0.2, 2.7, 1.3), wall, true, 0.0, "concrete")
		label(_u(Vector3(TW_X0 + 0.22, lv + 2.6, DOOR_Z - 1.1)), 90.0, "LEVEL %d" % int(lv / 5.0), 0.12, Color(0.85, 0.85, 0.8), false)
		var l := omni(_u(Vector3(cx, lv + 3.8, cz)), Color(0.9, 0.95, 0.85), 0.8, 8.0, false)
		_stair_lights.append(l)
	for yS in [5.0, 10.0]:
		_flight(_u(Vector3(7.05, yS, -73.8)), _u(Vector3(7.05, yS + 2.5, -78.2)))
		_flight(_u(Vector3(8.95, yS + 2.5, -78.2)), _u(Vector3(8.95, yS + 5.0, -73.8)))
		box(_u(Vector3(cx, yS + 2.35, -79.1)), Vector3(4.0, 0.3, 1.8), conc, true, 0.0, "concrete")        # half-way landing
		box(_u(Vector3(cx, yS + 4.85, -72.9)), Vector3(4.0, 0.3, 1.8), conc, true, 0.0, "concrete")        # the next level's
		box(_u(Vector3(8.0, yS + 2.5, -76.0)), Vector3(0.12, 5.0, 4.4), wall, true, 0.0, "concrete")       # between the flights
	# the bottom: the door back down to the gallery
	door(_u(Vector3(TW_X0 + 0.22, 5.0, DOOR_Z)), -90.0, Color(0.55, 0.57, 0.6), 0.95, 2.1, "metal")
	interactable(_u(Vector3(TW_X0 + 0.45, 6.0, DOOR_Z)), Vector3(0.6, 2.0, 1.2), func(): return "Back down to the gallery",
		func(): SearchWing.go(Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(HALF - 1.0, STOREY + 0.05, -96.3))))
	label(_u(Vector3(TW_X0 + 0.22, 7.3, DOOR_Z)), 90.0, "GALLERY", 0.07, Color(0.15, 0.15, 0.15), false)


var _stair_lights: Array[OmniLight3D] = []


## One flight: steps to look at, a slope to walk on.
func _flight(a: Vector3, b: Vector3) -> void:
	var run := b - a
	var horiz := Vector2(run.x, run.z).length()
	var ramp := StaticBody3D.new()
	ramp.position = (a + b) * 0.5
	ramp.rotation_degrees.x = rad_to_deg(atan2(run.y, horiz)) * (1.0 if run.z < 0.0 else -1.0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.85, 0.1, run.length() + 0.2)
	cs.shape = bs
	cs.position.y = -0.05
	ramp.add_child(cs)
	add_child(ramp)
	var steps := 15
	var dz := run.z / steps
	for k in steps:
		var p := a + Vector3(0, run.y * (k + 1) / steps, dz * (k + 0.5))
		box(p - Vector3(0, run.y / steps * 0.5, 0), Vector3(1.85, run.y / steps, absf(dz) + 0.01), Color(0.55, 0.55, 0.54), false, 0.0, "concrete")
	box((a + b) * 0.5 + Vector3(0, -0.45, 0), Vector3(1.85, 0.15, run.length()), Color(0.5, 0.5, 0.5), false, 0.0, "concrete")


## A slab, a ceiling, the outside walls of one upper level (x -10..10, z 0..-80, the tower cut out).
func _level_shell(y: float, ceil_h: float) -> void:
	var fl := Color(0.78, 0.74, 0.68) if y < L3_Y else Color(0.55, 0.56, 0.58)
	var surf := "wood" if y < L3_Y else "carpet"
	box(_u(Vector3(0, y - 0.15, -36.0)), Vector3(HALF * 2.0, 0.3, 72.0), fl, true, 0.0, surf)
	box(_u(Vector3(-2.0, y - 0.15, -76.0)), Vector3(16.0, 0.3, 8.0), fl, true, 0.0, surf)
	box(_u(Vector3(0, y + ceil_h + 0.1, -35.9)), Vector3(HALF * 2.0 + 0.4, 0.2, 72.2), Color(0.86, 0.85, 0.82), true, 0.0, "plain@0.6")
	box(_u(Vector3(-2.1, y + ceil_h + 0.1, -76.1)), Vector3(16.2, 0.2, 8.2), Color(0.86, 0.85, 0.82), true, 0.0, "plain@0.6")
	for s in [-1.0, 1.0]:
		box(_u(Vector3(s * (HALF + 0.1), y + ceil_h * 0.5, -40.0)), Vector3(0.2, ceil_h, 80.4), UPSTAIRS, true, 0.0, "plain@0.45")
	box(_u(Vector3(0, y + ceil_h * 0.5, 0.1)), Vector3(HALF * 2.0, ceil_h, 0.2), UPSTAIRS, true, 0.0, "plain@0.45")
	box(_u(Vector3(-2.0, y + ceil_h * 0.5, TW_Z1 - 0.1)), Vector3(16.0, ceil_h, 0.2), UPSTAIRS, true, 0.0, "plain@0.45")


## A piece of furniture: the model if there is one, else a box of its size.
func _fur(slot: String, pos: Vector3, yaw: float, size: Vector3, col := Color(0.6, 0.55, 0.5), solid := true) -> void:
	if furnish(slot, pos, yaw, size if solid else Vector3.ZERO, Vector3(0, size.y * 0.5, 0)):
		return
	box(pos + Vector3(0, size.y * 0.5, 0), size, col, solid, yaw, "plain")


func _level2() -> void:
	var y := L2_Y
	_level_shell(y, 4.6)
	label(_u(Vector3(TW_X0 - 0.12, y + 3.2, -68.0)), -90.0, "HOME & LIVING", 0.3, Color(0.75, 0.45, 0.2), false)
	label(_u(Vector3(TW_X0 - 0.12, y + 2.6, -68.0)), -90.0, "EVERYTHING FOR THE PERFECT FAMILY", 0.08, Color(0.3, 0.3, 0.3), false)
	# the serpentine: a partition between every lane, the gap at alternate ends
	for k in LANE_WALLS.size():
		var z: float = LANE_WALLS[k]
		var x0 := -8.0 if k % 2 == 0 else -5.6
		var x1 := 7.4 if k % 2 == 0 else HALF
		box(_u(Vector3((x0 + x1) * 0.5, y + 1.6, z)), Vector3(x1 - x0, 3.2, 0.16), Color(0.94, 0.92, 0.88), true, 0.0, "plain@0.45")
		if k == 0:        # the hall's side of the staff corridor's exit: wall up to the ceiling, a doorway in it
			box(_u(Vector3(-9.75, y + 2.3, z)), Vector3(0.5, 4.6, 0.16), UPSTAIRS, true, 0.0, "plain@0.45")
			box(_u(Vector3(-8.25, y + 2.3, z)), Vector3(0.5, 4.6, 0.16), UPSTAIRS, true, 0.0, "plain@0.45")
			box(_u(Vector3(-9.0, y + 3.4, z)), Vector3(1.0, 2.4, 0.16), UPSTAIRS, true, 0.0, "plain@0.45")
		# arrows on the floor toward the gap
		var gap_x := 8.7 if k % 2 == 0 else -6.8
		for a in 3:
			var ax: float = lerpf(0.0, gap_x, 0.25 + a * 0.25)
			var arrow := label(_u(Vector3(ax, y + 0.02, z - 4.0 if k < LANE_WALLS.size() else z)), 0.0, ">>>" if gap_x > 0.0 else "<<<", 0.14, Color(0.85, 0.2, 0.15), false)
			arrow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	# the staff corridor down the west side: walled off; doors at each end that open once you have the card
	box(_u(Vector3(-8.0, y + 2.3, -2.75)), Vector3(0.16, 4.6, 5.5), UPSTAIRS, true, 0.0, "plain@0.45")
	box(_u(Vector3(-8.0, y + 2.3, -34.25)), Vector3(0.16, 4.6, 55.5), UPSTAIRS, true, 0.0, "plain@0.45")
	box(_u(Vector3(-8.0, y + 3.4, -6.0)), Vector3(0.16, 2.4, 1.0), UPSTAIRS, true, 0.0, "plain@0.45")
	for spec in [[Vector3(-9.0, y, -62.0), 0.0, "EXIT ONLY  ->  STAIRS"], [Vector3(-8.0, y, -6.0), 90.0, "STAFF ONLY"]]:
		var d := door(_u(spec[0]), spec[1], Color(0.7, 0.72, 0.74), 0.95, 2.1, "metal")
		var blk := solid_box(_u(spec[0]) + Vector3(0, 1.05, 0), Vector3(1.0, 2.1, 1.0) if spec[1] == 0.0 else Vector3(1.0, 2.1, 1.0), Color(0, 0, 0))
		blk.get_child(1).visible = false
		_aisle_doors.append([d, blk])
		label(_u(spec[0]) + Vector3(0.0 if spec[1] == 0.0 else 0.12, 2.4, -0.12 if spec[1] == 0.0 else 0.0), 180.0 if spec[1] == 0.0 else 90.0, spec[2], 0.06, Color(0.6, 0.1, 0.08), false)
	for k in 6:
		omni(_u(Vector3(-9.0, y + 4.0, -4.0 - k * 11.0)), Color(0.85, 0.95, 0.9), 0.5, 7.0, false)
	interactable(_u(Vector3(-9.0, y + 1.0, -62.6)), Vector3(1.2, 2.0, 0.6), func(): return "Exit only",
		func(): Game.hud.show_thought("'Exit only.' No handle on this side.", 2.5), func(): return not Game.has_flag("sl_card"))
	# the room sets: three to a lane, the paths between
	var sets := [["living", "kitchen", "dining"], ["bedroom", "kids", "bathroom"], ["study", "nursery", "living"],
		["dining", "mirrors", "kitchen"], ["bedroom", "living", "yours"]]
	for i in 5:
		var zn: float = LANE_WALLS[i + 1]        # the lane's north wall
		var zs: float = LANE_WALLS[i]            # and its south
		_room_set(sets[i][0], Vector3(-3.2, y, zn - 1.7), 180.0)
		_room_set(sets[i][1], Vector3(3.6, y, zn - 1.7), 180.0)
		_room_set(sets[i][2], Vector3(0.2, y, zs + 1.7), 0.0)
		omni(_u(Vector3(-3.0, y + 4.1, (zn + zs) * 0.5)), Color(1.0, 0.9, 0.78), 0.9, 9.0, false)
		omni(_u(Vector3(4.0, y + 4.1, (zn + zs) * 0.5)), Color(1.0, 0.9, 0.78), 0.9, 9.0, false)
	omni(_u(Vector3(0.0, y + 4.1, -70.0)), Color(1.0, 0.9, 0.78), 1.0, 12.0, false)
	_tills()
	trigger(_u(Vector3(-2.0, y + 1.2, -68.0)), Vector3(14.0, 2.4, 6.0), func():
		checkpoint_at("showroom")
		Game.hud.show_thought("A showroom. Living rooms, kitchens... somebody at home in every one. 'FOLLOW THE ARROWS.'", 4.0))


## The tills at the far end: a counter, an assistant behind it, the keycard by the register.
func _tills() -> void:
	var y := L2_Y
	var c := Vector3(3.5, y, -5.0)
	_fur("counter", c, 180.0, Vector3(2.4, 1.0, 0.7), Color(0.85, 0.85, 0.82))
	prop("cash_register", _u(c + Vector3(-0.5, 1.0, 0.05)), 180.0)
	label(_u(c + Vector3(0, 2.8, 0.0)), 180.0, "TILLS", 0.16, Color(0.75, 0.45, 0.2), false)
	var m := _mannequin(_u(c + Vector3(0.3, 0, 0.9)), 180.0, "stand", false, 2, Color(0.88, 0.82, 0.76))   # behind the counter
	m.set_meta("wakes", "sl_card")
	_card = group(_u(c + Vector3(0.4, 1.01, 0.1)))
	part("box", Vector3.ZERO, Vector3(0.09, 0.006, 0.055), Color(0.95, 0.95, 0.95), _card)
	part("box", Vector3(0, 0.004, 0), Vector3(0.05, 0.003, 0.02), Color(0.8, 0.15, 0.12), _card, Vector3.ZERO, 0.6)
	interactable(_u(c + Vector3(0.4, 1.2, -0.5)), Vector3(1.0, 0.8, 0.6), func(): return "Take the keycard",
		func(): _take_card(), func(): return not Game.has_flag("sl_card"))
	omni(_u(c + Vector3(0, 3.6, 1.0)), Color(1.0, 0.95, 0.85), 1.0, 8.0, false)


func _take_card() -> void:
	if Game.has_flag("sl_card"):
		return
	Game.set_flag("sl_card")
	_card.visible = false
	Sfx.play("page", -4.0, 1.4)
	_wake("sl_card")
	_open_aisle()
	Game.hud.show_thought("'STAFF ACCESS - LEVEL 3.' ...And the lights-", 2.5)
	get_tree().create_timer(1.2, false).timeout.connect(func():
		if not is_inside_tree() or Game.player == null:
			return
		_start_blackout(Game.player.global_position)
		_blackout_t = 16.0
		Game.hud.show_hint("The staff corridor's open. Behind you. RUN.", 5.0))


func _open_aisle() -> void:
	for d in _aisle_doors:
		if is_instance_valid(d[1]):
			(d[1] as Node).queue_free()
		open_door(d[0], 100.0, 0.8)
	_aisle_doors.clear()


## A room set, open on the side facing the path (`face`: its local +Z points at the path).
func _room_set(kind: String, c: Vector3, face: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(face))
	var at := func(v: Vector3) -> Vector3: return _u(c + b * v)
	var y := c.y
	# low side walls, a rug, a price on a stand
	for s in [-1.0, 1.0]:
		box(at.call(Vector3(s * 2.9, 0.6, -0.4)), Vector3(0.1, 1.2, 2.4), Color(0.9, 0.88, 0.84), true, face, "plain@0.45")
	prop("rug_rect", at.call(Vector3(0, 0.01, -0.2)), face)
	var names := {"living": "THE LIVING ROOM", "kitchen": "THE KITCHEN", "dining": "SUNDAY LUNCH", "bedroom": "THE MASTER BEDROOM",
		"kids": "THEIR FIRST ROOM", "bathroom": "THE BATHROOM", "study": "THE STUDY", "nursery": "THE NURSERY",
		"mirrors": "THE DRESSING ROOM", "yours": "YOUR ROOM"}
	label(at.call(Vector3(2.4, 1.0, 1.4)), face, String(names.get(kind, "")), 0.05, Color(0.25, 0.22, 0.2), false)
	part("box", at.call(Vector3(2.4, 0.5, 1.4)), Vector3(0.03, 1.0, 0.03), Color(0.2, 0.2, 0.2), null, Vector3(0, face, 0), 0.0, "metal")
	var fig := func(v: Vector3, yaw: float, pose: String, h := 1.0, realism := 1) -> Mannequin:
		var m := _mannequin(at.call(v), face + yaw, pose, false, realism, Color(0.9, 0.86, 0.8), h)
		m.set_meta("wakes", "sl_card")
		return m
	match kind:
		"living":
			_fur("sofa", at.call(Vector3(0, 0, -1.0)), face, Vector3(2.0, 0.85, 0.9), Color(0.4, 0.42, 0.5))
			_fur("coffee_table", at.call(Vector3(0, 0, 0.2)), face, Vector3(1.1, 0.45, 0.6), Color(0.45, 0.32, 0.22))
			_fur("floor_lamp", at.call(Vector3(-2.3, 0, -1.0)), face, Vector3(0.4, 1.6, 0.4), Color(0.8, 0.78, 0.7), false)
			_fur("tv_stand", at.call(Vector3(2.2, 0, 0.0)), face - 90.0, Vector3(1.4, 0.5, 0.45), Color(0.3, 0.25, 0.2))
			prop("tv_crt", at.call(Vector3(2.2, 0.5, 0.0)), face - 90.0)
			fig.call(Vector3(-0.5, 0, -0.75), 0.0, "sit")
			fig.call(Vector3(0.5, 0, -0.75), 0.0, "sit", 0.95, 2)
		"kitchen":
			for k in 3:
				_fur("kitchen_cabinet", at.call(Vector3(-1.5 + k * 1.0, 0, -1.2)), face, Vector3(1.0, 0.9, 0.6), Color(0.85, 0.85, 0.8))
			_fur("stove", at.call(Vector3(1.5, 0, -1.2)), face, Vector3(0.7, 0.9, 0.65), Color(0.9, 0.9, 0.9))
			_fur("fridge", at.call(Vector3(-2.4, 0, -1.2)), face, Vector3(0.7, 1.8, 0.7), Color(0.92, 0.92, 0.92))
			_fur("kitchen_table", at.call(Vector3(0, 0, 0.4)), face, Vector3(1.2, 0.75, 0.8), Color(0.55, 0.4, 0.28))
			fig.call(Vector3(1.5, 0, -0.55), 180.0, "twist", 0.95, 2)          # at the stove, back to you - face not
		"dining":
			_fur("dining_table_long", at.call(Vector3(0, 0, -0.3)), face + 90.0, Vector3(1.2, 0.78, 2.4), Color(0.45, 0.3, 0.2))
			for s in [-1.0, 1.0]:
				_chair(at.call(Vector3(s * 1.0, 0, -1.1)), face)
			_chair(at.call(Vector3(-1.0, 0, 0.5)), face + 180.0)
			fig.call(Vector3(-1.0, 0, -1.1), 0.0, "sit")
			fig.call(Vector3(1.0, 0, -1.1), 0.0, "sit", 0.68)
			fig.call(Vector3(-1.0, 0, 0.5), 180.0, "sit", 0.95, 2)
			label(at.call(Vector3(1.0, 0.8, 0.2)), face + 180.0, "~ YOU ~", 0.05, Color(0.2, 0.15, 0.1), false)
		"bedroom":
			_fur("bed_white", at.call(Vector3(0, 0, -0.6)), face, Vector3(1.6, 0.9, 2.1), Color(0.9, 0.9, 0.92))
			_fur("nightstand", at.call(Vector3(-1.2, 0, -1.2)), face, Vector3(0.5, 0.55, 0.45), Color(0.5, 0.38, 0.28))
			prop("table_lamp", at.call(Vector3(-1.2, 0.55, -1.2)), face)
			_fur("wardrobe", at.call(Vector3(2.2, 0, -1.1)), face, Vector3(1.2, 2.0, 0.6), Color(0.5, 0.38, 0.28))
			fig.call(Vector3(0.3, 0, 0.35), 0.0, "sit", 0.95, 2)               # on the end of the bed, waiting
		"kids":
			_fur("kids_bed", at.call(Vector3(-1.2, 0, -0.6)), face, Vector3(0.9, 0.8, 1.7), Color(0.6, 0.75, 0.9))
			_fur("toy_box", at.call(Vector3(1.2, 0, -1.1)), face, Vector3(0.8, 0.5, 0.5), Color(0.9, 0.5, 0.3))
			_fur("rocking_horse", at.call(Vector3(1.0, 0, 0.3)), face + 30.0, Vector3(0.9, 0.8, 0.35), Color(0.8, 0.6, 0.4))
			prop("teddy_bear", at.call(Vector3(-1.2, 0.8, -1.2)), face)
			fig.call(Vector3(2.4, 0, -1.3), 135.0, "twist", 0.6)                # in the corner, face to the wall...
			fig.call(Vector3(-2.4, 0, -1.3), -135.0, "twist", 0.55)             # ...both of them
		"bathroom":
			_fur("bathtub", at.call(Vector3(-1.2, 0, -0.9)), face, Vector3(1.7, 0.6, 0.8), Color(0.95, 0.95, 0.95))
			_fur("toilet", at.call(Vector3(1.4, 0, -1.1)), face, Vector3(0.4, 0.8, 0.65), Color(0.95, 0.95, 0.95))
			_fur("sink_basin", at.call(Vector3(2.3, 0, -1.2)), face, Vector3(0.55, 0.97, 0.42), Color(0.95, 0.95, 0.95))
			fig.call(Vector3(-1.2, 0.35, -0.9), 0.0, "stand", 1.0, 2)           # standing in the bath, fully clothed in nothing
		"study":
			_fur("desk_wood", at.call(Vector3(0, 0, -1.0)), face, Vector3(1.3, 0.75, 0.65), Color(0.45, 0.32, 0.22))
			_fur("bookshelf_books", at.call(Vector3(-2.2, 0, -1.2)), face, Vector3(1.0, 1.9, 0.35), Color(0.45, 0.32, 0.22))
			prop("desk_lamp", at.call(Vector3(0.4, 0.75, -1.1)), face)
			_chair(at.call(Vector3(0, 0, -0.35)), face + 180.0)
			fig.call(Vector3(0, 0, -0.35), 180.0, "sit", 1.0, 1)                 # at the desk, its back to you
		"nursery":
			_fur("kids_bed", at.call(Vector3(0, 0, -0.9)), face, Vector3(0.9, 0.8, 1.2), Color(0.95, 0.9, 0.85))
			_fur("rocking_horse", at.call(Vector3(-2.0, 0, -0.6)), face + 20.0, Vector3(0.9, 0.8, 0.35), Color(0.8, 0.6, 0.4))
			prop("nightlight", at.call(Vector3(1.6, 0.0, -1.3)), face)
			fig.call(Vector3(0.0, 0, -0.1), 180.0, "reach", 0.95, 2)            # bent over the cot
		"mirrors":
			for k in 4:
				_fur("tall_mirror", at.call(Vector3(-2.2 + k * 1.45, 0, -1.3)), face, Vector3(0.6, 1.8, 0.1), Color(0.8, 0.85, 0.9))
			_fur("dress_form", at.call(Vector3(1.6, 0, -0.2)), face, Vector3(0.5, 1.6, 0.5), Color(0.85, 0.8, 0.75))
			fig.call(Vector3(-0.6, 0, -0.3), 180.0, "stand", 1.0, 2)             # looking at itself
		"yours":
			_fur("bed_single", at.call(Vector3(-1.4, 0, -0.6)), face, Vector3(1.0, 0.8, 2.0), Color(0.3, 0.35, 0.5))
			_fur("desk_wood", at.call(Vector3(1.4, 0, -1.0)), face, Vector3(1.3, 0.75, 0.65), Color(0.45, 0.32, 0.22))
			prop("pc_set", at.call(Vector3(1.4, 0.75, -1.1)), face)
			prop("notebook", at.call(Vector3(0.9, 0.76, -0.8)), face + 15.0)
			prop("led_clock", at.call(Vector3(-0.6, 0.55, -1.25)), face)
			label(at.call(Vector3(-0.6, 0.75, -1.2)), face, "3:12", 0.06, Color(1.0, 0.2, 0.15), true)
			fig.call(Vector3(-1.4, 0, 0.6), 0.0, "sit", 1.0, 0)                  # on the end of your bed: blank
			trigger(at.call(Vector3(0, 1.2, 2.2)), Vector3(5.0, 2.4, 1.5), func():
				Game.hud.show_thought("That's... my room. My desk. My notebook. It says 3:12. ...Who's sitting on my bed?", 4.0))


func _level3() -> void:
	var y := L3_Y
	_level_shell(y, 4.4)
	# the offices are the south half; the north half is behind hoardings ("REFURBISHMENT")
	box(_u(Vector3(0, y + 2.2, -40.0)), Vector3(HALF * 2.0, 4.4, 0.2), Color(0.85, 0.82, 0.7), true, 0.0, "plain@0.6")
	label(_u(Vector3(-5.0, y + 2.4, -40.12)), 180.0, "PARDON OUR DUST - REFURBISHMENT", 0.1, Color(0.3, 0.3, 0.3), false)
	# the keycard door from the stairs
	_l3_door = door(_u(Vector3(TW_X0 + 0.22, y, DOOR_Z)), -90.0, Color(0.65, 0.67, 0.7), 0.95, 2.1, "metal")
	_l3_block = solid_box(_u(Vector3(TW_X0 - 0.1, y + 1.05, DOOR_Z)), Vector3(0.2, 2.1, 1.0), Color(0, 0, 0))
	_l3_block.get_child(1).visible = false
	interactable(_u(Vector3(TW_X0 + 0.45, y + 1.0, DOOR_Z)), Vector3(0.6, 2.0, 1.2),
		func(): return "Swipe the keycard" if Game.has_flag("sl_card") else "LEVEL 3 - STAFF ONLY",
		func(): _open_l3(), func(): return _l3_block != null)
	label(_u(Vector3(TW_X0 + 0.22, y + 2.35, DOOR_Z)), 90.0, "OFFICES - STAFF ONLY - KEYCARD", 0.05, Color(0.6, 0.1, 0.08), false)
	part("box", _u(Vector3(TW_X0 + 0.2, y + 1.2, DOOR_Z - 0.75)), Vector3(0.04, 0.14, 0.09), Color(0.15, 0.15, 0.15), null, Vector3.ZERO, 0.0, "metal")
	# desks in rows; staff at a few of them, facing their screens
	var who := 0
	for r in 4:
		var z := -47.0 - r * 6.0
		for c in 3:
			var x := -7.0 + c * 5.0
			_fur("desk_long", _u(Vector3(x, y, z)), 0.0, Vector3(2.4, 0.75, 0.8), Color(0.75, 0.75, 0.72))
			prop("pc_set", _u(Vector3(x - 0.5, y + 0.75, z - 0.15)), 0.0)
			_fur("office_chair", _u(Vector3(x - 0.5, y, z + 0.75)), 180.0, Vector3(0.6, 1.06, 0.63), Color(0.2, 0.2, 0.22))
			if (r + c) % 2 == 0:
				var m := _mannequin(_u(Vector3(x - 0.5, y, z + 0.7)), 180.0, "sit", false, 1 + (who % 2), Color(0.88, 0.84, 0.78))
				m.set_meta("wakes", "sl_shutter_key")
				who += 1
		omni(_u(Vector3(-2.0, y + 4.0, z)), Color(0.92, 0.97, 1.0), 0.9, 10.0, false)
	_fur("water_cooler", _u(Vector3(4.5, y, -42.0)), 0.0, Vector3(0.4, 1.3, 0.4), Color(0.8, 0.85, 0.9))
	_fur("office_printer", _u(Vector3(-9.2, y, -60.0)), 90.0, Vector3(0.6, 1.0, 0.5), Color(0.85, 0.85, 0.85))
	# the security room: glass, screens of snow, the guard's chair empty (he's at dinner)
	box(_u(Vector3(-5.0, y + 1.6, -71.0)), Vector3(10.0, 3.2, 0.1), Color(0.6, 0.7, 0.75), true, 0.0, "glass")
	label(_u(Vector3(-5.0, y + 2.9, -70.9)), 0.0, "SECURITY", 0.1, Color(0.2, 0.2, 0.25), false)
	for k in 6:
		var mon := part("box", _u(Vector3(-8.5 + k * 1.3, y + 1.4 + (k % 2) * 0.55, -79.5)), Vector3(1.1, 0.5, 0.05), Color(0.55, 0.6, 0.62), null, Vector3.ZERO, 1.2)
		mon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		label(_u(Vector3(-8.5 + k * 1.3, y + 1.2 + (k % 2) * 0.55, -79.44)), 0.0, ["CAM 1 ARCADE", "CAM 2 HOME&FAMILY", "CAM 3 GALLERY", "CAM 4 LEVEL 2", "CAM 5 STAIRS", "CAM 6 YOU"][k], 0.035, Color(0.1, 0.1, 0.1), false)
	_fur("desk_long", _u(Vector3(-5.0, y, -78.4)), 0.0, Vector3(2.4, 0.75, 0.8), Color(0.3, 0.3, 0.32))
	_fur("office_chair", _u(Vector3(-5.0, y, -77.4)), 180.0, Vector3(0.6, 1.06, 0.63), Color(0.2, 0.2, 0.22))
	omni(_u(Vector3(-5.0, y + 3.6, -75.0)), Color(0.75, 0.85, 1.0), 0.6, 7.0, false)
	# MANAGEMENT: through the hoarding, a wing of offices to turn over
	search_wing(_u(Vector3(-3.0, y, -40.12)), 0.0, {
		"name": "MANAGEMENT",
		"wall": Color(0.86, 0.84, 0.8), "wall_s": "plaster", "floor": Color(0.5, 0.52, 0.56), "floor_s": "carpet",
		"ceil": Color(0.9, 0.9, 0.88), "light": Color(0.95, 0.97, 1.0), "door": Color(0.65, 0.67, 0.7),
		"containers": [["filing_cabinet", "filing cabinet", Vector3(0.48, 1.32, 0.63)], ["metal_desk", "desk", Vector3(1.6, 0.8, 0.9)],
			["records_shelf", "shelf", Vector3(1.2, 1.5, 0.6)], ["tall_cabinet", "cabinet", Vector3(1.2, 2.0, 0.55)],
			["desk_wood", "desk", Vector3(1.3, 0.75, 0.65)], ["locker", "locker", Vector3(0.85, 2.0, 0.56)]],
		"decor": [["office_chair", Vector3(0.6, 1.06, 0.63)], ["potted_plant", Vector3(0.5, 1.2, 0.5)], ["water_cooler", Vector3(0.4, 1.3, 0.4)],
			["dress_form", Vector3(0.5, 1.6, 0.5)]],
		"junk": ["Sales figures. Every week the same: one sold. One returned.", "A staff photo. Everyone smiling. No faces.",
			"Price guns. Every one set to the same price: YOU.", "A complaint form, filled in: 'They watch.' Signed by everyone.",
			"Name badges. Hundreds. 'HAPPY TO HELP'.", "A rota. Every shift, the same name: STILL.", "Spare hands. Plastic. A box of them."],
		"rooms": ["MANAGER", "ACCOUNTS", "HR", "STOCK", "VISUAL MERCH", "MEETING", "ARCHIVE"],
	}, {"flag": "sl_shutter_key", "name": "SHUTTER KEY", "found": "'LIFELIKE - SHUTTER.' ...Somewhere out on the floor, a chair just rolled back.",
		"take": func():
			_wake("sl_shutter_key")
			checkpoint_at("shutter_key")}, Vector3(-600.0, 140.0, 300.0))


func _open_l3() -> void:
	if not Game.has_flag("sl_card"):
		Game.hud.show_thought("A card reader. 'Staff only.' ...The tills downstairs, maybe.", 3.0)
		return
	Sfx.play("ding", -4.0, 1.2)
	_l3_block.queue_free()
	_l3_block = null
	open_door(_l3_door, -100.0, 1.0)
	Game.set_flag("sl_l3")
	checkpoint_at("offices")
