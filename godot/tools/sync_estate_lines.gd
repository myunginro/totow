## Keeps data/v4/estate_lines.json in step with the estates: every occasion each one can speak on gets a slot.
##   godot --headless --path . -s tools/sync_estate_lines.gd              rewrite the file
##   godot --headless --path . -s tools/sync_estate_lines.gd -- --check   only report; exit 1 on problems
## `--data <dir>` works on the estates.json and estate_lines.json in another folder.
## A written line is never changed or deleted: what no longer applies moves to "unused".
extends SceneTree

## Which forms core/v4/foresight.gd can foretell an event in: "" now and sure, "maybe", "later". An event that is
## not here is only spoken of once it has happened.
const FORETOLD := {"paid": ["", "maybe", "later"], "mustered": [""], "warship_built": [""], "built": ["", "later"],
	"issue_resolved": [""], "route_opened": [""], "operation_won": ["maybe"], "battle_won": ["maybe"],
	"coast_landed": ["maybe"], "territory_gained": ["", "maybe"], "territory_lost": ["", "maybe"],
	"treaty_signed": ["", "maybe"], "peace_signed": ["", "maybe"], "rail_built": ["", "later"], "rift_closed": [""],
	"rite_cast_in": [""], "word_broken": ["", "maybe"], "war_with_partner": ["", "maybe"], "route_cut": ["", "maybe"]}
## Slots every occasion has, those an objective's occasions add, and those an event brings.
const ALWAYS := ["nation", "favour", "round", "rounds_left"]
const OF_GOAL := ["progress", "need", "left"]
const OF_EVENT := {"paid": ["goods", "n"], "mustered": ["unit"], "built": ["building"], "route_opened": ["place"],
	"treaty_signed": ["treaty", "rival"], "peace_signed": ["rival"], "war_with_partner": ["rival"],
	"word_broken": ["rival"], "battle_won": ["rival"], "operation_won": ["rival"], "rite_cast_in": ["place"],
	"rift_closed": ["place"], "rail_built": ["place"], "territory_gained": ["place"], "territory_lost": ["place"]}
## The longest each slot is taken to be when a line's length is checked.
const WIDTH := {"nation": 16, "rival": 16, "place": 18, "unit": 16, "goods": 9, "n": 2, "progress": 2, "need": 2,
	"left": 2, "favour": 1, "round": 2, "rounds_left": 2, "treaty": 18, "building": 22}
const LENGTH := 80
const GUIDE := [
	"Lines the estates speak in small speech notes. Setting: the 1890s. Write in the estate's own voice (see its \"voice\").",
	"Fill the empty lists under \"estates\": 3 or more variations per slot. No estate name needed: the portrait shows who speaks.",
	"A line must fit a small bubble: at most 80 characters once filled.",
	"Use only the {slots} listed for that occasion in \"moments\" (for a goal key, drop the node id to find it).",
	"before.* = the player is about to do it; after.* = it has happened. \".maybe\" hangs on a battle, a roll or consent: word it as a condition. \".later\" comes in a later round.",
	"Fallback: the estate's key, then without .maybe/.later, then \"defaults\", so an empty list is safe.",
	"Do not add or rename keys: run tools/sync_estate_lines.gd after the estates change. \"unused\" keeps lines whose occasion is gone."]

var problems: Array[String] = []


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var check := args.has("--check")
	var at: int = args.find("--data")
	var dir: String = args[at + 1] if at >= 0 and at + 1 < args.size() else "res://data/v4"
	var path := dir.path_join("estate_lines.json")
	var estates: Variant = _read(dir.path_join("estates.json"))
	var before := FileAccess.get_file_as_string(path)
	var old: Variant = {} if before == "" else JSON.parse_string(before)
	if not estates is Dictionary or not old is Dictionary:
		print("can't read estates.json or estate_lines.json in ", dir)
		quit(1)
		return
	var table: Dictionary = old.get("ESTATE_LINES", {})
	var built := _build(estates, table)
	_check(built)
	var text := _write(built)
	if check and text != before:
		problems.append("estate_lines.json is out of step: run the tool without --check")
	if not check and text != before:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	_report(built)
	print("unchanged" if text == before else ("not written (--check)" if check else "written: " + path))
	quit(1 if check and not problems.is_empty() else 0)


func _read(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


# ------------------------------------------------------------------ the slots
func _build(data: Dictionary, table: Dictionary) -> Dictionary:
	var rules: Dictionary = data["ESTATES"]
	var goods: Array = _read("res://data/v4/diplomacy.json")["DIPLOMACY"]["goods"]
	var names: Array = data["ESTATES4"].keys()
	for n in _named(rules):
		if not names.has(n):
			problems.append("a nation has an estate without rules: " + n)
	var moments := {}
	var keys := {}
	for e in names:
		keys[e] = _keys(data["ESTATES4"][e], rules, goods, moments)

	var unused: Dictionary = table.get("unused", {}).duplicate(true)
	var written: Dictionary = table.get("estates", {})
	var out := {}
	for e in names:
		var was: Dictionary = written.get(e, {})
		out[e] = {"voice": was.get("voice", ""), "lines": _slots(keys[e], was.get("lines", {}), unused, e)}
		if out[e]["voice"] == "" and unused.get(e, {}).has("voice"):
			out[e]["voice"] = unused[e]["voice"]
			unused[e].erase("voice")
	for e in written:
		if not out.has(e):
			_slots([], written[e].get("lines", {}), unused, e)
			if written[e].get("voice", "") != "":
				_keep(unused, e, "voice", written[e]["voice"])

	# the defaults: a slot for every plain occasion; a writer may add .maybe, .later and broad ones
	var voice := load("res://core/v4/estate_voice.gd")
	var plain: Array = []
	var allowed := {}
	var order: Array = moments.keys()
	order.sort()
	for m in order:
		allowed[m] = true
		allowed[voice.parent(m)] = true
		var b: String = voice.base(m)
		allowed[b] = true
		if not plain.has(b):
			plain.append(b)
	var had: Dictionary = table.get("defaults", {})
	var wanted: Array = []
	var every: Array = allowed.keys()
	every.sort()
	for k in every:
		if plain.has(k) or had.has(k) and not had[k].is_empty() or unused.get("_defaults", {}).has(k):
			wanted.append(k)
	var defaults := _slots(wanted, had, unused, "_defaults")
	var sorted := {}
	for m in order:
		sorted[m] = moments[m]
	for e in unused.keys():
		if unused[e].is_empty():
			unused.erase(e)
	return {"_guide": table.get("_guide", GUIDE), "moments": sorted, "defaults": defaults, "estates": out, "unused": unused}


## Every estate a nation or the common list names.
func _named(rules: Dictionary) -> Array:
	var out: Array = rules.get("common", []).duplicate()
	for n in _read("res://data/content.json").get("NATIONS", {}).values():
		out.append_array(n.get("estates", []))
	return out


## Lines for these keys, taken from what was written or set aside; written lines of other keys are set aside.
func _slots(keys: Array, was: Dictionary, unused: Dictionary, owner: String) -> Dictionary:
	var out := {}
	for k in keys:
		var lines: Array = was.get(k, []).duplicate()
		if unused.get(owner, {}).has(k):
			for l in unused[owner][k]:
				if not lines.has(l):
					lines.append(l)
			unused[owner].erase(k)
		out[k] = lines
	for k in was:
		if not out.has(k) and not was[k].is_empty():
			_keep(unused, owner, k, was[k])
	return out


func _keep(unused: Dictionary, owner: String, key: String, value: Variant) -> void:
	if not unused.has(owner):
		unused[owner] = {}
	if value is Array and unused[owner].has(key):
		for l in value:
			if not unused[owner][key].has(l):
				unused[owner][key].append(l)
	else:
		unused[owner][key] = value


## The slots of one estate, in reading order; each occasion is also noted in `moments`.
func _keys(estate: Dictionary, rules: Dictionary, goods: Array, moments: Dictionary) -> Array:
	var out: Array = []
	var likes := _events(estate["like"])
	var hates := _events(estate["hate"])
	var nodes: Dictionary = estate["tree"]["nodes"]
	var root: String = estate["tree"]["root"]
	var reached: Array = [root]
	for id in nodes:
		for r in nodes[id]["rewards"]:
			if nodes.has(r["next"]) and not reached.has(r["next"]):
				reached.append(r["next"])
	var ids: Array = nodes.keys().filter(func(id): return reached.has(id))

	for side in [["like", likes, estate["like"], "like"], ["hate", hates, estate["hate"], "hate"]]:
		for event in side[1]:
			for v in _forms(event, side[2].get("match", {}), goods):
				var key: String = "before.%s.%s%s" % [side[0], event, _dot(v)]
				out.append(key)
				var slots: Array = OF_EVENT.get(event, [])
				if event == "territory_gained" and v == "maybe":
					slots = []          # settlers may not have picked a territory
				_moment(moments, key, "About to do something it %ss (%s)%s" % [side[0], event, _when(v)], slots)
	for id in ids:
		var need: Dictionary = nodes[id]["need"]
		# a state can already be partly there when the game starts, which raises the root's number
		var steps: bool = int(need["n"]) > 1 or (id == root and need["check"] != "event")
		for v in _need_forms(need, goods):
			if steps:
				out.append("before.goal.%s%s" % [id, _dot(v)])
				_moment(moments, "before.goal%s" % _dot(v), "About to move its objective on, short of done" + _when(v), OF_GOAL)
			out.append("before.goal_met.%s%s" % [id, _dot(v)])
			_moment(moments, "before.goal_met%s" % _dot(v), "About to meet its objective" + _when(v), OF_GOAL)

	for side in [["like", likes, estate["like"]], ["hate", hates, estate["hate"]]]:
		for event in side[1]:
			var key: String = "after.%s.%s" % [side[0], event]
			out.append(key)
			# only what the notes beforehand knew in every form can be carried over
			var slots: Array = []
			var forms := _forms(event, side[2].get("match", {}), goods)
			if not forms.is_empty() and not (event == "territory_gained" and forms.has("maybe")):
				slots = OF_EVENT.get(event, [])
			_moment(moments, key, "Something it %ss has just happened (%s)" % [side[0], event], slots)
	for id in ids:
		out.append("after.goal_met." + id)
	_moment(moments, "after.goal_met", "Its objective has just been met: rewards are offered", [])
	for id in ids:
		out.append("goal.new." + id)
	_moment(moments, "goal.new", "It has just set this objective", OF_GOAL)

	var moods: Array = rules["moods"]
	for f in range(1, int(rules["max"]) + 1):
		if moods[f] != moods[f - 1]:
			var up := "mood.%s.up" % moods[f]
			var down := "mood.%s.down" % moods[f - 1]
			for pair in [[up, "Favour has just risen into " + moods[f]], [down, "Favour has just fallen into " + moods[f - 1]]]:
				if not out.has(pair[0]):
					out.append(pair[0])
					_moment(moments, pair[0], pair[1], [])
	for pair in [["neglect.soon", "The neglect check is this round and its favour has not risen"],
			["neglect.hit", "It has just lost favour through neglect"],
			["grievance.sent", "It has just sent an Estate Grievance card"],
			["reward.waiting", "Pointed at while its reward waits to be chosen"]]:
		out.append(pair[0])
		_moment(moments, pair[0], pair[1], [])
	var said: Array = []
	for mood in moods:
		if not said.has(mood):
			said.append(mood)
			out.append("idle." + mood)
			_moment(moments, "idle." + mood, "Clicked or pointed at while " + mood, [])
	out.append("greeting")
	_moment(moments, "greeting", "The start of the game", OF_GOAL)
	return out


func _moment(moments: Dictionary, key: String, when: String, slots: Array) -> void:
	moments[key] = {"when": when, "slots": ALWAYS + slots, "length": LENGTH}


func _events(spec: Dictionary) -> Array:
	return spec["event"] if spec["event"] is Array else [spec["event"]]


func _dot(v: String) -> String:
	return "" if v == "" else "." + v


func _when(v: String) -> String:
	return {"": "", "maybe": "; it hangs on a battle, a roll or consent", "later": "; it comes in a later round"}[v]


## Spending a good that nations can't trade is never a matter of consent.
func _forms(event: String, match_: Dictionary, goods: Array) -> Array:
	if event == "paid" and not goods.has(match_.get("key", "")):
		return ["", "later"]
	return FORETOLD.get(event, [])


## The forms in which progress on an objective can be foretold.
func _need_forms(need: Dictionary, goods: Array) -> Array:
	match need["check"]:
		"event":
			return _forms(need["event"], need.get("match", {}), goods)
		"territories", "regions", "coast":
			return ["", "maybe"]
		"own_type", "developed":
			return ["", "maybe", "later"]
		"routes":
			return ["later"]
		"treaties":
			return ["", "maybe"]
		"agents", "units", "ships":
			return [""]
		"have":
			return ["", "maybe", "later"] if goods.has(need["key"]) else [""]
		"big_towns":
			return []
	problems.append("unknown objective check, no notes beforehand: " + str(need["check"]))
	return []


# ------------------------------------------------------------------ checks and report
func _check(table: Dictionary) -> void:
	var voice := load("res://core/v4/estate_voice.gd")
	var moments: Dictionary = table["moments"]
	var braces := RegEx.create_from_string("\\{([^{}]*)\\}")
	var owners := {"defaults": table["defaults"]}
	for e in table["estates"]:
		owners[e] = table["estates"][e]["lines"]
	for owner in owners:
		var seen := {}
		for key in owners[owner]:
			var m: String = voice.moment(key) if owner != "defaults" else key
			# a broad default may only use what every occasion under it has
			var slots: Array = moments[m]["slots"] if moments.has(m) else ALWAYS
			if owner == "defaults":
				seen = {}
			for line in owners[owner][key]:
				var where := "%s %s: \"%s\"" % [owner, key, line]
				if seen.has(line):
					problems.append("duplicate (also in %s) %s" % [seen[line], where])
				seen[line] = key
				var length: int = line.length()
				for found in braces.search_all(line):
					var slot := found.get_string(1)
					if not slots.has(slot):
						problems.append("unknown {%s} in %s" % [slot, where])
					length += int(WIDTH.get(slot, 0)) - found.get_string().length()
				var left: String = braces.sub(line, "", true)
				if left.contains("{") or left.contains("}"):
					problems.append("stray brace in " + where)
				if length > LENGTH:
					problems.append("too long (%d) %s" % [length, where])
				if line.strip_edges() == "":
					problems.append("empty line in " + where)
		if owner == "defaults":
			for m in moments:
				var covered := false
				for k in [m, voice.base(m), voice.parent(m)]:
					covered = covered or not owners[owner].get(k, []).is_empty()
				if not covered:
					problems.append("no default line for " + m)


func _report(table: Dictionary) -> void:
	var total := 0
	var filled := 0
	var thin := 0
	for e in table["estates"]:
		var lines: Dictionary = table["estates"][e]["lines"]
		var n: int = lines.values().filter(func(l): return not l.is_empty()).size()
		thin += lines.values().filter(func(l): return not l.is_empty() and l.size() < 3).size()
		total += lines.size()
		filled += n
		print("%-30s %3d slots, %3d filled" % [e, lines.size(), n])
	var spare := 0
	for owner in table["unused"]:
		spare += table["unused"][owner].size()
	print("estates %d, moments %d, slots %d: filled %d, empty %d, under 3 variations %d, unused %d" % [table["estates"].size(),
		table["moments"].size(), total, filled, total - filled, thin, spare])
	for p in problems:
		print("PROBLEM ", p)
	print("problems ", problems.size())


# ------------------------------------------------------------------ writing
## One key to a line and one written line to a line, so changes read well in a diff.
func _write(table: Dictionary) -> String:
	return "{\"ESTATE_LINES\": " + _json(table, "") + "}\n"


func _json(v: Variant, indent: String) -> String:
	var deeper := indent + " "
	if v is Dictionary:
		if v.is_empty():
			return "{}"
		# a moment reads best on one line
		if v.has("when"):
			return JSON.stringify(v, "", false).replace(".0", "")
		var parts: Array = []
		for k in v:
			parts.append("%s%s: %s" % [deeper, JSON.stringify(k), _json(v[k], deeper)])
		return "{\n" + ",\n".join(parts) + "\n" + indent + "}"
	if v is Array:
		if v.is_empty():
			return "[]"
		var parts: Array = []
		for x in v:
			parts.append(deeper + _json(x, deeper))
		return "[\n" + ",\n".join(parts) + "\n" + indent + "]"
	return JSON.stringify(v)
