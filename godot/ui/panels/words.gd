## Shared wording and small widgets for the menu panels.
extends RefCounted

const Names := preload("res://ui/names.gd")

const GOODS := ["gold", "Grain", "Materiel", "Luxuries", "Fuel"]


static func goods_name(key: String) -> String:
	return {"gold": "Gold", "works": "Works"}.get(key, key)


static func goods(what: Dictionary) -> String:
	var parts: Array = []
	for k in ["gold", "works", "Grain", "Materiel", "Luxuries", "Fuel"]:
		if int(what.get(k, 0)) != 0:
			parts.append("%d %s" % [int(what[k]), goods_name(k)])
	return ", ".join(parts)


## A territory's name, as everywhere.
static func land(s: GameState, tid: String) -> String:
	return Names.territory(s, tid)


static func card(s: GameState, rules, c: String) -> String:
	if c.begins_with("R:"):
		return Names.place(c.substr(2))
	if c.begins_with("I:"):
		var x := c.substr(2).split("@")
		var where := "" if x.size() < 2 else " (%s)" % (land(s, x[1]) if s.T.has(x[1]) else x[1])
		return x[0] + where
	return c.substr(2)


## One side of an offer in words, or "nothing".
static func terms(s: GameState, list: Array) -> String:
	var parts: Array = []
	for x in list:
		match x["t"]:
			"goods":
				var rounds := int(x.get("rounds", 0))
				parts.append("%d %s%s" % [x["n"], goods_name(x["good"]), " a round for %d rounds" % rounds if rounds > 0 else ""])
			"nap":
				parts.append("a Non-aggression")
			"border":
				parts.append("an Open Border")
			"land":
				parts.append(land(s, x["tid"]))
			"end_war":
				var asked: Array = x.get("peace", []).map(func(y): return peace(s, y))
				parts.append("an end to the war" + ("" if asked.is_empty() else " with " + ", ".join(asked)))
			"forgive":
				parts.append("a Grievance forgiven")
			"withdraw":
				parts.append("to withdraw from " + Names.place(x["region"]))
			"spare":
				parts.append("a promise not to raze")
			"merchant":
				parts.append("a captured merchant")
	return "nothing" if parts.is_empty() else "; ".join(parts)


## One peace term in words.
static func peace(s: GameState, x: Dictionary) -> String:
	match x["p"]:
		"claim":
			return "a Claim of " + land(s, x["tid"])
		"reparations":
			return "reparations (6 %s over 3 rounds)" % goods_name(x.get("good", "gold"))
		"honours":
			return "Honours (2 points)"
		"settle":
			return "the border at " + land(s, x["tid"])
		"embargo":
			return "an embargo on " + s.players[int(x["against"])].civ
	return ""


## A button that is greyed, with the reason as its tooltip and in words beside it, when it can't be used.
static func action(box: Control, text: String, why: String, cb: Callable, style := "btn") -> Button:
	var b := FM.button(text, cb, style, 14)
	b.name = text
	b.disabled = why != ""
	b.tooltip_text = why
	var h := FM.row([b], 8)
	if why != "":
		var l := FM.wrap(FM.label(why, 14, FM.INK_SOFT, "italic"), 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
	box.add_child(h)
	return b
