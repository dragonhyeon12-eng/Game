class_name Keep
extends RefCounted
## What's remembered between visits: where you've been, where you've sat (so the flowers are still there), and how you like things.

const PATH := "user://daydream.json"
static var STOPS := ["hill", "verge", "baths", "terrace", "pool", "arches", "cloud"].filter(func(s): return ResourceLoader.exists("res://places/%s.glb" % s))

static var lang := "en"
static var done: Array = []             # stops you've been to, in order
static var beds := {}                   # place -> [[x, y, z, breaths], ...]: where flowers have grown
static var breaths := 0
static var ended := false
static var volume := 0.8
static var look := 1.0
static var fine := 1.0                  # how sharp the picture is (it finds this by itself)
static var auto := true
static var picture := -1                # the quality: -1 finds its own, or Lens.LOW..ULTRA
static var found := -1                  # what it has found
static var fisheye := 0.5               # 0: none, 0.5: as meant, 1: twice that
static var hiss := 0.5                  # the static, the same way
static var wiped := false


static func open() -> void:
	lang = "ko" if OS.get_locale_language() == "ko" else "en"
	if not FileAccess.file_exists(PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary:
		return
	lang = str(d.get("lang", lang)); breaths = int(d.get("breaths", 0)); ended = bool(d.get("ended", false))
	volume = clampf(float(d.get("volume", 0.8)), 0.0, 1.0); look = clampf(float(d.get("look", 1.0)), 0.3, 2.5)
	picture = clampi(int(d.get("picture", -1)), -1, 3); found = clampi(int(d.get("found", -1)), -1, 3); fisheye = clampf(float(d.get("fisheye", 0.5)), 0.0, 1.0); hiss = clampf(float(d.get("hiss", 0.5)), 0.0, 1.0)
	done = []
	for s in d.get("done", []):
		if s in STOPS and not s in done: done.append(s)
	if d.get("beds") is Dictionary: beds = d.beds


static func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lang": lang, "done": done, "beds": beds, "breaths": breaths, "ended": ended, "volume": volume, "look": look, "picture": picture, "found": found, "fisheye": fisheye, "hiss": hiss}))


## LOW, MEDIUM, HIGH or ULTRA, as it is now.
static func tier() -> int:
	if picture >= 0: return picture
	if found < 0: found = Lens.MEDIUM if OS.has_feature("web") else Lens.HIGH
	return found


static func again() -> void:
	done = []; beds = {}; breaths = 0; ended = false; save()


static func next_stop() -> String:
	for s in STOPS:
		if not s in done: return s
	return ""


## How overgrown the train is, 0..1
static func grown() -> float:
	return 1.0 if ended else 0.52 + 0.45 * done.size() / maxf(STOPS.size(), 1.0)
