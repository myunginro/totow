## Plain names and text for the cards in a hand.
class_name Describe
extends RefCounted

const Names := preload("res://ui/names.gd")


## {"name", "text"} of a card: "R:", "C:" or "I:".
static func card(rules: Rules, p: PlayerState, c: String) -> Dictionary:
	var id := c.substr(2)
	match c.left(2):
		"R:":
			return {"name": Names.place(id), "text": _land(rules, rules.s.regions.get(id, {}))}
		"C:":
			if id.begins_with(Rules.RITE):
				var circle: Dictionary = Content.table("CIRCLES4").get(id.trim_prefix(Rules.RITE), {})
				if rules.has_v65_rules():
					return {"name": id, "text": "%s\nOvercast · %s" % [circle.get("text", ""), circle.get("over_text", "")]}
				return {"name": id, "text": "%s Spend %d Veil. Or %d Veil: %s" % [circle.get("text", ""),
					rules.veil.rite_veil(false), rules.veil.rite_veil(true), circle.get("over_text", "")]}
			var d: Dictionary = Content.table("CARDS4").get(id, {})
			var plus: bool = p.upgrades.get(c, "") == "plus" and d.has("plus")
			return {"name": id + (" (+)" if plus else ""), "text": d["plus"]["text"] if plus else d.get("text", "")}
		"I:":
			var k := id.split("@")
			var where := ""
			if k.size() > 1:
				where = " (%s)" % (Names.place(rules.s.T[k[1]]["h"]) if rules.s.T.has(k[1]) else k[1])
			return {"name": k[0] + where, "text": rules.iss.words(p, c) if rules.iss != null else ""}
	return {"name": c, "text": ""}


## A region's land, for its card: what it gives (the face draws these as icons) and its special places.
static func _land(rules: Rules, r: Dictionary) -> String:
	if r.is_empty():
		return ""
	var got: Dictionary = rules.dev.region_output(r) if rules.dev != null else {}
	var gives: Array = got.keys().filter(func(k): return got[k] > 0).map(func(k): return "%d %s" % [got[k], {"gold": "Gold", "works": "Works"}.get(k, k)])
	var places := {}
	for tid in r["terr"]:
		var place: String = rules.s.TTYPE.get(tid, "")
		if place != "":
			places[place] = int(places.get(place, 0)) + 1
	var said: Array = places.keys().map(func(k): return "%s ×%d" % [k, places[k]] if places[k] > 1 else k)
	var out := "%s." % (", ".join(gives) if not gives.is_empty() else "Gives nothing")
	return out + (" %s." % ", ".join(said) if not said.is_empty() else "")
