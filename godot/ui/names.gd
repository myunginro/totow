## Display names for the internal ids ("P0 Capital", "Sea0", "chancery_desk").
extends RefCounted

# computers plan on worker threads, which put names in their log lines while a screen may be setting them
static var _lock := Mutex.new()
static var civs: Array = []:
	set(v):
		_lock.lock()
		if v != civs:
			civs = v
		_lock.unlock()
static var titles: Dictionary = {}     # region id -> the name players see
static var _ids: RegEx = null
static var _land := {}                 # {"key", "at": {tid: middle}, "by": {region id: [tids]}}: from the map only


## Take the region titles of the game about to be shown.
static func use(state: GameState) -> void:
	var t := {}
	for n in state.regions:
		var r: Dictionary = state.regions[n]
		if r.has("title"):
			t[String(n).get_slice("~", 0)] = r["title"]
	_lock.lock()
	if t != titles:
		titles = t
	_fill(state)
	_lock.unlock()
	_ids = null


static func _land_key(state: GameState) -> Array:
	return [state.world_seed, state.T.size()]


## Where every territory lies and which region it belongs to. Called with the lock held.
static func _fill(state: GameState) -> void:
	var at := {}
	var by := {}
	var mh = state.mhex
	for tid in state.T:
		var base := String(state.T[tid]["h"]).get_slice("~", 0)
		if not by.has(base):
			by[base] = []
		by[base].append(tid)
		var sum := Vector2.ZERO
		var list: Array = mh.hexes_of.get(tid, []) if mh != null else []
		for i in list:
			var k: Vector2i = mh.keys[i]
			sum += Vector2(1.7320508 * (k.x + 0.5 * (k.y & 1)), 1.5 * k.y)
		at[tid] = sum / maxi(1, list.size())
	_land = {"key": _land_key(state), "at": at, "by": by}


## A territory's name: its region and its special place, or else its ground, with a compass word where the region has
## two or more alike.
const GROUND := {"plains": "Fields", "steppe": "Steppe", "forest": "Woods", "jungle": "Jungle", "hills": "Hills",
	"mountains": "Heights", "marsh": "Fens", "urban": "Town"}

static func territory(state: GameState, tid: String) -> String:
	if not state.T.has(tid):
		return place(tid)
	var base := String(state.T[tid]["h"]).get_slice("~", 0)
	var kind := _kind(state, tid)
	_lock.lock()
	if _land.get("key", []) != _land_key(state):
		_fill(state)
	var same: Array = _land["by"].get(base, []).filter(func(t): return _kind(state, t) == kind)
	var word := _compass(same, _land["at"], tid) if same.size() > 1 and same.has(tid) else ""
	var region := _place(base).trim_suffix(" Capital")
	_lock.unlock()
	if word != "":
		return "%s %s %s" % [region, word, kind]
	return region if region.ends_with(" " + kind) else "%s %s" % [region, kind]


static func _kind(state: GameState, tid: String) -> String:
	var special := String(state.TTYPE.get(tid, ""))
	return special if special != "" else String(GROUND.get(state.TT.get(tid, "plains"), "Land"))


static func _compass(same: Array, at: Dictionary, tid: String) -> String:
	var box := Rect2(at[same[0]], Vector2.ZERO)
	for t in same:
		box = box.expand(at[t])
	var tall := box.size.y >= box.size.x
	same.sort_custom(func(a, b):
		var x: float = at[a].y if tall else at[a].x
		var y: float = at[b].y if tall else at[b].x
		return a < b if is_equal_approx(x, y) else x < y)
	var first := "North" if tall else "West"
	var last := "South" if tall else "East"
	var words: Array = [first, last]
	match same.size():
		3: words = [first, "Middle", last]
		4: words = ["Far " + first, first, last, "Far " + last]
		5: words = ["Far " + first, first, "Middle", last, "Far " + last]
		6: words = ["Far " + first, first, "Upper Middle", "Lower Middle", last, "Far " + last]
	var i := same.find(tid)
	return words[i] if i < words.size() else str(i + 1)


## "Dorguko (pious)": a kingdom shown under its seat's title. "Dorguko (city)": "the Free City of Dorguko".
static func kingdom(k: String) -> String:
	var i := k.find(" (")
	if i > 0:
		_lock.lock()
		var title := String(titles.get(k.substr(0, i), ""))
		_lock.unlock()
		if k.ends_with(" (city)"):
			return "the Free City of " + (title if title != "" else k.substr(0, i))
		if title != "":
			return title + k.substr(i)
	return k


## A log line with every region and sea id in it replaced by its display name.
static func prose(text: String) -> String:
	if _ids == null:
		var ids: Array = titles.keys()
		ids.sort_custom(func(a, b): return a.length() > b.length())
		ids.append("Sea\\d+")
		_ids = RegEx.create_from_string("(?<![\\p{L}\\d])(?:%s)(?:~\\d+(?:\\.\\d+)?)?(?![\\p{L}\\d])" % "|".join(ids))
	var out := ""
	var last := 0
	for m in _ids.search_all(text):
		out += text.substr(last, m.get_start() - last) + place(m.get_string())
		last = m.get_end()
	return out + text.substr(last)


static func short(civ: String) -> String:
	for a in ["Order of ", "Haus ", "Hierarchy of ", "Lords of ", "Peoples of the ", "Confederated Holds of ", "The Crowns of ",
			"Kingdom of ", "The "]:
		civ = civ.trim_prefix(a)
	for b in [" Kingdom", " Empire", " Coalition"]:
		civ = civ.trim_suffix(b)
	return civ


static func place(n: String) -> String:
	_lock.lock()
	var out := _place(n)
	_lock.unlock()
	return out


static func _place(n: String) -> String:
	var i := n.find("~")
	if i > 0:
		n = n.substr(0, i)
	if titles.has(n):
		return titles[n]
	if n.ends_with(")"):
		return kingdom(n)
	if n.length() > 3 and n[0] == "P" and n[1].is_valid_int() and n[2] == " " and int(n[1]) < civs.size():
		return "%s %s" % [short(civs[int(n[1])]), n.substr(3)]
	if n.begins_with("Sea") and n.substr(3).is_valid_int():
		return "Sea %d" % (int(n.substr(3)) + 1)
	return n
