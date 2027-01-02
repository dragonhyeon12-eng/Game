class_name Keep
extends RefCounted
## What's remembered between visits: where you've been, where you've sat (so the flowers are still there), and how you like things.

const PATH := "user://daydream.json"
static var STOPS := ["hill", "verge", "baths", "terrace", "pool", "arches", "cloud"].filter(func(s): return ResourceLoader.exists("res://places/%s.glb" % s))

const DEEP := ["suburbia", "complex", "highwires", "mall", "last"]          # the ones that aren't on the map
const LIT := ["drowned", "nobody", "lines", "closing", "late"]          # which of those are finished; the others only open with DARK=1 in the environment, to work on them
static var NIGHT := ["drowned", "nobody", "lines", "closing", "late"].filter(func(s): return s in LIT or OS.has_environment("DARK") or OS.has_environment("PLAIN"))          # and the same ones again, after the last train: dark, and broken
static var rode := false                # you've been on the train (until you have, there are people)
static var past := false                # you've got off where there isn't a stop
static var at := ""                     # the last place you finished
static var back := ""                   # where something got you: that's the next one, whatever else has been done
static var part := {}                   # place -> what's been done there, if you left in the middle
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
static var smear := true                # fast turns blur
static var hiss := 0.5                  # the soft, grainy moments, the same way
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
	smear = bool(d.get("smear", true)); picture = clampi(int(d.get("picture", -1)), -1, 3); found = clampi(int(d.get("found", -1)), -1, 3); fisheye = clampf(float(d.get("fisheye", 0.5)), 0.0, 1.0); hiss = clampf(float(d.get("hiss", 0.5)), 0.0, 1.0)
	done = []; at = str(d.get("at", "")); back = str(d.get("back", "")); if not back in line(): back = ""
	part = d.part if d.get("part") is Dictionary else {}
	for s in d.get("done", []):
		if s in line() and not s in done: done.append(s)
	rode = bool(d.get("rode", false)); past = bool(d.get("past", false))
	if ended and not line()[-1] in done: ended = false          # (they'd finished it when it had fewer stops: there's more of it now)
	if d.get("beds") is Dictionary: beds = d.beds


static func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lang": lang, "done": done, "beds": beds, "breaths": breaths, "ended": ended, "volume": volume, "look": look, "picture": picture, "found": found, "fisheye": fisheye, "hiss": hiss, "smear": smear, "rode": rode, "past": past, "at": at, "back": back, "part": part}))


## LOW, MEDIUM, HIGH or ULTRA, as it is now.
static func tier() -> int:
	if picture >= 0: return picture
	if found < 0: found = Lens.MEDIUM if OS.has_feature("web") else Lens.HIGH
	return found


static func again() -> void:
	done = []; beds = {}; breaths = 0; ended = false; rode = false; past = false; at = ""; back = ""; part = {}; save()


static func line() -> Array: return STOPS + DEEP + NIGHT


## The next one along from wherever you were last that you haven't finished. "": you've seen them all.
static func next_stop() -> String:
	if back != "": return back
	var l := line(); var from := l.find(at) + 1
	for i in l.size(): var s: String = l[(from + i) % l.size()]; if not s in done: return s
	return ""


## You've been to every stop on the map, and the train's still going.
static func unlisted() -> bool: return rode and not past and STOPS.all(func(s): return s in done)


## The last train's gone, and this is the one after it.
static func night() -> bool: return (not ended or back != "") and next_stop() in NIGHT


## How far the later maps have got into the station: 0..5
static func worn() -> int:
	for i in range(DEEP.size() - 1, -1, -1): if DEEP[i] in done: return i + 1
	return 0


## One flower less: the last that grew there; or if there weren't any, the last that grew at the stop before it, and so on back, and then on. Were there any at all?
static var lost := 0
static func lose(from: String) -> bool:
	var l := line(); var k := maxi(l.find(from), 0); var where: Array = [from] + range(k - 1, -1, -1).map(func(i): return l[i]) + l.slice(k + 1); var had := false
	for s in where:
		if beds.get(s, []).is_empty(): continue
		var b: Array = beds[s]; b[-1][3] = int(b[-1][3]) - 1; if b[-1][3] < 1: b.pop_back()
		if b.is_empty(): beds.erase(s)
		had = true; break
	lost += 1; save(); return had


## How overgrown the train is, 0..1
static func grown() -> float:
	if not rode: return 0.10                # (an ordinary train, nearly)
	if not ended and next_stop() == "mall" and "highwires" in done: return 0.62          # some of them have gone
	return 1.0 if ended else 0.52 + 0.45 * STOPS.filter(func(s): return s in done).size() / maxf(STOPS.size(), 1.0)
