## Converts the campaign's checked plays into destinations and quotes for the map.
extends RefCounted

const LandMarks := preload("res://ui/land_marks.gd")
const Names := preload("res://ui/names.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const LAND_RITES := ["close_rift", "see", "wreck", "blight", "calm", "heal"]


static func kind(rules: Rules, p: PlayerState, card: String) -> String:
	if not rules.has_v65_rules() or not card.begins_with("C:"):
		return ""
	var name := card.substr(2)
	if name.begins_with(Rules.RITE):
		var info: Dictionary = Content.table("CIRCLES4").get(name.trim_prefix(Rules.RITE), {})
		for mode in ["rite", "over"]:
			if _land_rite(info.get(mode, {})):
				return "rite"
		return ""
	var effect := rules.card_effect(p, name)
	if effect.has("commission"):
		return "build"
	if effect.has("survey_land"):
		return "survey"
	var action: String = effect.get("act", "")
	return action if action in ["expand", "rail", "caravan", "muster"] else ""


static func targets(rules: Rules, p: PlayerState, card: String, action: String) -> Dictionary:
	var out := {}
	var s := rules.s
	var name := card.substr(2)
	var effect := rules.card_effect(p, name)
	match action:
		"build", "survey":
			var sites := Rules.Industry.targets(rules, p, effect["commission"]) if action == "build" else Rules.Survey.targets(rules, p)
			for tid: String in sites:
				_add(out, rules, p, card, tid, {"tid": tid}, effect.get("commission", "Survey expedition"))
		"expand", "rail":
			for play in rules.plays_for(p, card):
				if not play["ok"]:
					continue
				var args: Dictionary = play["arg"]
				if action == "expand":
					_add(out, rules, p, card, args["tids"][0], args, "Settle from " + Names.place(args["region"]))
				else:
					for tid: String in rules.dev.unrailed(s.regions[args["region"]]):
						if not s.occ.has(tid):
							_add(out, rules, p, card, tid, args, "Lay rail across " + Names.place(args["region"]))
		"caravan":
			for holding in s.owned(p.pid):
				for route in rules.trade.destinations(p, holding):
					if route["rumour"]:
						continue
					var args := {"region": holding["name"], "dest": {"to": route["to"], "sea": route["sea"]}}
					var origin: String = rules.trade.origin(p, holding, route["sea"])
					var title := "%s from %s" % ["Merchantman" if route["sea"] else "Caravan", Names.territory(s, origin)]
					_add(out, rules, p, card, route["to"], args, title, route)
		"muster":
			var types: Array = rules.war.roster(p, false) + rules.war.roster(p, true)
			for tid: String in rules.territories_of(p.pid):
				for unit: String in types:
					_add(out, rules, p, card, tid, {"region": s.T[tid]["h"], "tid": tid, "units": [unit]},
						"Raise " + str(UnitCard.data(unit).get("title", unit)))
		"rite":
			var circle := name.trim_prefix(Rules.RITE)
			var info: Dictionary = Content.table("CIRCLES4")[circle]
			var site: String = rules.veil.circle_at(circle)
			if not rules.veil.allied_circles(p).has(site):
				return out
			var limit := int(Content.table("MAGIC")["rites_per_round"].get(rules.veil.stance(p), 0))
			if limit > 0 and s.stats.get("rites_%d_%d" % [p.pid, s.turn], 0) >= limit:
				return out
			var explored: Dictionary = s.explored.get(p.pid, {})
			for over in [false, true]:
				var effects: Dictionary = info["over" if over else "rite"]
				if not _land_rite(effects):
					continue
				for tid: String in s.T:
					if rules.owner_of(tid) != p.pid and not s.mhex.hexes_of.get(tid, []).any(func(i): return explored.has(s.mhex.keys[i])):
						continue
					if effects.keys().all(func(key): return rules.veil._can(p, site, key, 0 if key == "gain" else int(effects[key]), tid)):
						_add(out, rules, p, card, tid, {"over": over, "target": tid}, "Overcast" if over else "Cast",
							{"effect_text": info["over_text" if over else "text"]})
	return out


static func _land_rite(effects: Dictionary) -> bool:
	for key in LAND_RITES:
		if effects.has(key) and int(effects[key]) < 99:
			return true
	return false


static func _add(out: Dictionary, rules: Rules, p: PlayerState, card: String, tid: String, args: Dictionary,
		title: String, extra := {}) -> void:
	var quote := rules.check_play(p, card, "card", args)
	if quote["why"] != "":
		return
	if not out.has(tid):
		out[tid] = []
	out[tid].append({"arg": args, "title": title, "price": quote["price"], "project": quote["project"], "extra": extra})


static func preview(rules: Rules, tid: String, action: String, option: Dictionary, dev: String) -> String:
	var s := rules.s
	match action:
		"build":
			var data: Dictionary = rules.dev.data(dev)
			var lines: Array[String] = []
			if option["project"]:
				lines.append("Start construction here. Spare labour supplies the Works.")
			else:
				lines.append("Commission here at the next Upkeep.")
			var goods: Dictionary = data.get("effect", {}).get("out", {})
			if not goods.is_empty():
				lines.append("At full staffing, adds %s per Upkeep." % LandMarks.words(goods))
			if int(data.get("housing", 0)) > 0:
				lines.append("Housing capacity +%d." % int(data["housing"]))
			var recipe: Dictionary = data.get("recipe", {})
			if not recipe.is_empty():
				lines.append("Each supplied batch makes %d Works from %s." % [recipe["works"], LandMarks.words(recipe["inputs"])])
			return "\n".join(lines)
		"survey":
			return "Survey this site during resolution. A discovery may offer a card in Dispatch."
		"expand":
			var text := "Claim this entire territory during resolution if the settlement succeeds."
			var goods: Dictionary = rules.dev.base_out(tid)
			return text if goods.is_empty() else text + "\nLocal potential · " + LandMarks.words(goods)
		"rail":
			var r: Dictionary = s.regions[option["arg"]["region"]]
			var sites: Array = rules.dev.unrailed(r).filter(func(t): return not s.occ.has(t))
			return "%s rail across %d sites in %s. Supplied rail speeds armies and carries more freight." % [
				"Start a project to lay" if option["project"] else "Lay", sites.size(), Names.place(r["name"])]
		"caravan":
			var route: Dictionary = option["extra"]
			var arrival := "Arrives in %d rounds · %s risk." % [route["rounds"], route["risk"]]
			return arrival + ("\nShips against actual demand and capacity." if route["owner"] is int else
				"\nPays %d Gold per round while open." % route["income"])
		"muster":
			var unit: String = option["arg"]["units"][0]
			var upkeep: Dictionary = rules.war.running(unit)
			return "%s here during resolution.%s" % [option["title"], "\nUpkeep · " + LandMarks.words(upkeep) if not upkeep.is_empty() else ""]
		"rite":
			return option["extra"]["effect_text"]
	return ""


## Printed prices do not enumerate destinations or assume a particular unit. The drop quote is exact.
static func printed_price(rules: Rules, p: PlayerState, card: String) -> Dictionary:
	if card.begins_with("I:"):
		return rules.iss.price(p, card)["cost"]
	if not card.begins_with("C:"):
		return {}
	var name := card.substr(2)
	if name.begins_with(Rules.RITE):
		return {"veil": "%d/%d" % [rules.veil.rite_veil(false), rules.veil.rite_veil(true)]}
	var effect := rules.card_effect(p, name)
	if effect.has("survey_almanac"):
		return effect["cost"].merged({"veil": 1})
	match effect.get("act", ""):
		"expand":
			return {"works": "?"}
		"rail":
			var price := {}
			for key in rules.q["develop"]["rail"]:
				price[key] = "?"
			return price
		"muster":
			return {"works": "?", "goods": "?"}
		"caravan":
			var routes: Dictionary = Content.table("ROUTES")
			var land: Dictionary = routes["caravan"]
			var sea: Dictionary = routes["merchantman"]
			var price := {}
			for key in land.keys() + sea.keys():
				var a := int(land.get(key, 0))
				var b := int(sea.get(key, 0))
				price[key] = str(a) if a == b else "%d/%d" % [a, b]
			return price
	return effect.get("cost", {})
