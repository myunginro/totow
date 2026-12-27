## What a computer takes from its Dispatch and buys at a Market.
extends RefCounted


## The Dispatch card worth more than the play it would crowd out, or null to take the Gold.
static func dispatch(rules, p: PlayerState, choices: Array) -> Variant:
	var best: Variant = null
	var top := bar(p)
	for o in choices:
		if o == null:
			continue
		var v := -999.0
		if o.has("card"):
			v = value(p, o["card"])
		elif o.has("market") and _spare(rules, p) >= float(Cpu.ai("weight")["market_gold"]):
			v = top + 3.0
		if v > top:
			top = v
			best = o
	return best


## The average worth of a card in p's deck: a land's play, or the court card's.
static func bar(p: PlayerState) -> float:
	var w: Dictionary = Cpu.ai("weight")
	var total := 0.0
	var n := 0
	for card in p.all_cards():
		if card.begins_with("R:"):
			total += float(w["region_play"])
			n += 1
		elif card.begins_with("C:"):
			total += value(p, card.substr(2))
			n += 1
	return total / maxi(1, n) + maxf(0.0, n - float(w["deck_full"])) * float(w["deck_crowd"])


## A court card's worth in general, from what is printed on it.
static func value(p: PlayerState, name: String) -> float:
	var d: Dictionary = Content.table("CARDS4").get(name, {})
	var e: Dictionary = d.get("effect", {})
	var w: Dictionary = Cpu.ai("weight")
	var base: Dictionary = Cpu.ai("price")
	var v := 0.0
	for k in e.get("gain", {}):
		v += float(base.get(k, 1.0)) * float(e["gain"][k])
	for k in e.get("cost", {}):
		v -= float(base.get(k, 1.0)) * float(e["cost"][k])
	v += float(w["pick_draw"]) * float(e.get("draw", 0)) + 3.0 * float(e.get("units", []).size())
	v += float(w["refugee"]) * float(e.get("refugees", 0))
	# Energy, and what bends the budget and the draw
	var pick: Dictionary = Cpu.ai("card")
	for k in e:
		if pick.has(k):
			v += float(pick[k]) * (float(e[k]) if k == "energy" else 1.0)
	for k in e.get("when_discarded", {}):
		v += float(base.get(k, 1.0)) * float(e["when_discarded"][k])
	if e.has("survey"):
		v += float(w["development"])
	# an action card is another region played; its price in morale or debt is counted below
	if e.has("act"):
		v += float(w["action_card"])
		v += float(e.get("militia", 0)) * 2.0 + float(e.get("people", 0)) + 2.0 * float(e.get("morale", 0))
	if d.get("fleeting", false):
		v -= 1.0
	if e.has("law") or e.has("calm") or e.has("cure") or e.has("expand_off"):
		v += 3.0
	if e.has("issue"):
		v -= 2.0
	var tags: Array = d.get("tags", [])
	if tags.has({"war": "war", "explore": "expand", "build": "build", "trade": "routes"}.get(p.focus, "")):
		v += 2.0
	# a card nobody plays costs no Energy
	return v - (0.0 if d.get("unplayable", false) else float(d.get("energy", 1)))


static func _weakest(p: PlayerState) -> String:
	var worst := ""
	var low := 999.0
	for card in p.all_cards():
		if card.begins_with("C:") and not card.begins_with("C:Rite: "):
			var v := value(p, card.substr(2))
			if v < low:
				low = v
				worst = card
	return worst


static func _spare(rules, p: PlayerState) -> float:
	var cost: Dictionary = rules.upkeep_costs(p)
	return p.gold - float(cost["land"] + cost["mercs"] + cost["supply"]) * 2.0 - float(Cpu.ai("weight")["gold_reserve"])


## The next ware to buy with Gold that upkeep won't want, or null.
static func ware(rules, p: PlayerState, wares: Array) -> Variant:
	var w: Dictionary = Cpu.ai("weight")
	var spare := _spare(rules, p)
	var fighting: bool = not rules.wars_of(p.pid).is_empty() or int(p.memory.get("target", -1)) >= 0
	var best: Variant = null
	var top := 0.0
	for o in wares:
		if o["ware"] == "close" or float(o["price"]) > spare:
			continue
		var v := 0.0
		match o["ware"]:
			"dev":
				v = 9.0
			"upgrade":
				v = 7.0
			"merc":
				v = 6.0 if fighting else 0.0
			"remove":
				var worst := _weakest(p)
				v = 4.0 if worst != "" and value(p, worst.substr(2)) < float(w["weak_card"]) else 0.0
			"card":
				v = value(p, o["card"]) - bar(p)
		if v > top:
			top = v
			best = o
	return best


## Which card, building or unit a ware is spent on.
static func target(rules, p: PlayerState, choices: Array, wanted: String) -> Variant:
	var real: Array = choices.filter(func(o): return o != null)
	if real.is_empty():
		return null
	match wanted:
		"remove":
			var worst := _weakest(p)
			for o in real:
				if o["card"] == worst:
					return o
		"upgrade":
			# a land that costs no Energy is worth most, the richest land first
			var best: Variant = null
			var top := -1.0
			for o in real:
				if o["upgrade"] == "cheaper" and o["card"].begins_with("R:") and rules.dev != null:
					var out: Dictionary = rules.dev.region_output(rules.s.regions.get(o["card"].substr(2), {"terr": {}}))
					var n := 1.0
					for k in out:
						n += float(out[k])
					if n > top:
						top = n
						best = o
			if best != null:
				return best
		"dev":
			var c := Cpu.context(rules, p)
			var best: Variant = real[0]
			var top := -999.0
			for o in real:
				var v := Cpu.plans_value(c, rules.s.regions[o["region"]])
				if v > top:
					top = v
					best = o
			return best
		"merc":
			var best: Variant = real[0]
			for o in real:
				if int(rules.war.unit(o["unit"]).get("power", 0)) > int(rules.war.unit(best["unit"]).get("power", 0)):
					best = o
			return best
	return real[0]
