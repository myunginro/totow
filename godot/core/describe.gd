## Plain names and text for the cards in a hand.
class_name Describe
extends RefCounted

const Names := preload("res://ui/names.gd")


## {"name", "text"} of a card: "R:", "C:", "I:" or "T:".
static func card(rules: Rules, p: PlayerState, c: String) -> Dictionary:
	var id := c.substr(2)
	match c.left(2):
		"R:":
			return {"name": Names.place(id), "text": _land(rules, rules.s.regions.get(id, {}))}
		"C:":
			if id.begins_with(Rules.RITE):
				return {"name": id, "text": "The circle's rite: 1 Energy and 1 Veil."}
			var d: Dictionary = Content.table("CARDS4").get(id, {})
			var plus: bool = p.upgrades.get(c, "") == "plus" and d.has("plus")
			return {"name": id + (" (+)" if plus else ""), "text": d["plus"]["text"] if plus else d.get("text", "")}
		"I:":
			var k := id.split("@")
			var where := ""
			if k.size() > 1:
				where = " (%s)" % (Names.place(rules.s.T[k[1]]["h"]) if rules.s.T.has(k[1]) else k[1])
			var info: Dictionary = rules.iss.info(c) if rules.iss != null else {}
			return {"name": k[0] + where, "text": info.get("text", "")}
		"T:":
			var t: Dictionary = rules.dip.treaty_by_id(int(id)) if rules.dip != null else {}
			if t.is_empty():
				return {"name": "Treaty", "text": "It has ended."}
			var other: int = t["b"] if t["a"] == p.pid else t["a"]
			var given: Dictionary = Content.table("DIPLOMACY")["treaties"][t["kind"]]
			var gives: Array = []
			for g in given["card"]:
				gives.append("draw %d" % given["card"][g] if g == "draw" else "+%d %s" % [given["card"][g], {"gold": "Gold", "works": "Works"}.get(g, g)])
			return {"name": t["kind"], "text": "With %s. %s" % [rules.s.players[other].civ, ", ".join(gives).capitalize() if not gives.is_empty() else "Nothing to call on."]}
	return {"name": c, "text": ""}


## A region's land and what it yields, for the face of its card.
static func _land(rules: Rules, r: Dictionary) -> String:
	if r.is_empty():
		return ""
	var types := {}
	for tid in r["terr"]:
		var ty: String = rules.s.TTYPE.get(tid, "")
		types[ty] = types.get(ty, 0) + 1
	var parts: Array = types.keys().map(func(k): return "%s ×%d" % [k, types[k]] if types[k] > 1 else k)
	var got: Dictionary = rules.dev.region_output(r) if rules.dev != null else {}
	var gives: Array = got.keys().filter(func(k): return got[k] > 0).map(func(k): return "%d %s" % [got[k], {"gold": "Gold", "works": "Works"}.get(k, k)])
	return "%s. Yields %s." % [", ".join(parts), ", ".join(gives) if not gives.is_empty() else "nothing"]
