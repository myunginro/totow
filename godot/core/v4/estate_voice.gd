## What the estates say. The lines are data (data/v4/estate_lines.json, kept in step with the estates by
## tools/sync_estate_lines.gd); this looks one up and fills its {slots}. No state: it may run on any thread.
##
## A key names an occasion: "before.like.built.later", "before.goal.a3.maybe", "after.hate.hunger",
## "mood.Restive.down", "goal.new.a", "neglect.soon", "idle.Content", "greeting".
extends RefCounted

const Names := preload("res://ui/names.gd")
## Words that are only internal keys.
const GOODS := {"gold": "Gold", "works": "Works", "reputation": "Reputation"}


## The salt a caller passes: the same all round for one seat.
static func salt(rules, p: PlayerState) -> int:
	return rules.s.turn * 64 + p.pid


## {"text", "key": the slot the text came from, "own": the estate's own line}. "" when there is no line at all.
static func line(estate: String, key: String, vars: Dictionary, salt_: int) -> Dictionary:
	var table: Variant = Content.table("ESTATE_LINES")
	if not table is Dictionary:
		return {"text": "", "key": "", "own": false}
	var own: Dictionary = table.get("estates", {}).get(estate, {}).get("lines", {})
	var defaults: Dictionary = table.get("defaults", {})
	var plain := base(key)
	for step in [[own, key, true], [own, plain, true], [defaults, moment(key), false], [defaults, moment(plain), false],
			[defaults, parent(key), false]]:
		var fit: Array = []
		for text in step[0].get(step[1], []):
			var full := fill(text, vars)
			if full != "":
				fit.append(full)
		if not fit.is_empty():
			return {"text": fit[posmod(hash([salt_, estate, key]), fit.size())], "key": step[1], "own": step[2]}
	return {"text": "", "key": "", "own": false}


## The line with its slots filled, or "" when a slot has nothing to go in it.
static func fill(text: String, vars: Dictionary) -> String:
	for k in vars:
		var v := str(vars[k])
		if v != "":
			text = text.replace("{%s}" % k, v)
	return "" if text.contains("{") or text.contains("}") else text


# ------------------------------------------------------------------ keys
## The key without its .maybe or .later.
static func base(key: String) -> String:
	return key.trim_suffix(".maybe").trim_suffix(".later")


## The key as "moments" and "defaults" spell it: without the objective's node id, which differs by estate.
static func moment(key: String) -> String:
	var parts := Array(key.split("."))
	if parts.size() > 2 and (parts[1] in ["goal", "goal_met"] or (parts[0] == "goal" and parts[1] == "new")):
		parts.remove_at(2)
	return ".".join(parts)


## The broadest default of a key: "before.like", "mood", "idle".
static func parent(key: String) -> String:
	var parts := key.split(".")
	if parts[0] in ["before", "after", "goal"] and parts.size() > 1:
		return parts[0] + "." + parts[1]
	return parts[0]


## The "after." key for something foretold by `key`, or "" (progress short of an objective has none).
static func after_key(key: String) -> String:
	var plain := base(key)
	if not plain.begins_with("before.") or plain.begins_with("before.goal."):
		return ""
	return "after." + plain.trim_prefix("before.")


## The "mood." key for favour going from `was` to `now`, or "" when the mood stays.
static func mood_key(was: int, now: int) -> String:
	var moods: Array = Content.table("ESTATES")["moods"]
	if moods[was] == moods[now]:
		return ""
	return "mood.%s.%s" % [moods[now], "up" if now > was else "down"]


# ------------------------------------------------------------------ slots
## The vocabulary filled from a deed's (or event's) info and the state as it stands. Only what is known is there.
static func vars_of(rules, p: PlayerState, estate: String, info: Dictionary) -> Dictionary:
	var s: GameState = rules.s
	var out := {"nation": Names.short(p.civ), "round": s.turn, "rounds_left": maxi(0, s.rounds - s.turn)}
	if p.favour.has(estate):
		out["favour"] = p.favour[estate]
		var obj: Dictionary = p.objectives.get(estate, {})
		if obj.get("id", "") != "":
			var node: Dictionary = rules.est.data(estate)["tree"]["nodes"][obj["id"]]
			out["need"] = rules.est.goal(obj, node)
			out["progress"] = mini(rules.est.progress(p, obj, node["need"]), out["need"])
	for k in ["progress", "need"]:
		if info.has(k):
			out[k] = info[k]
	if out.has("need"):
		out["left"] = maxi(0, int(out["need"]) - int(out["progress"]))
	# who it concerns: a nation or an old kingdom
	for k in ["rival", "on", "against"]:
		var q: Variant = info.get(k)
		if q is int and q >= 0 and q < s.players.size():
			out["rival"] = Names.short(s.players[q].civ)
		elif q is String and q != "":
			out["rival"] = Names.kingdom(q)
	for k in ["tid", "to"]:
		var tid: Variant = info.get(k)
		if tid is String and s.T.has(tid):
			var region: String = s.T[tid]["h"]
			var shown: String = s.regions[region].get("title", "")
			if shown == "":
				shown = Names.place(region)
			# an id the names do not know yet must not reach a player
			if shown != region or not (region.begins_with("P") and region.substr(1, 1).is_valid_int()):
				out["place"] = shown
	if info.has("unit"):
		out["unit"] = rules.war.unit(info["unit"])["title"]
	if info.get("id", "") is String and info.get("id", "") != "":
		out["building"] = info["id"]
	if info.has("key"):
		out["goods"] = GOODS.get(info["key"], info["key"])
		if info.has("n"):
			out["n"] = info["n"]
	if info.get("kind", "") != "":
		out["treaty"] = info["kind"]
	return out
