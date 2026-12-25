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
	_lock.unlock()
	_ids = null


## "Dorguko (pious)": a kingdom shown under its seat's title.
static func kingdom(k: String) -> String:
	var i := k.find(" (")
	if i > 0:
		_lock.lock()
		var title := String(titles.get(k.substr(0, i), ""))
		_lock.unlock()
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
