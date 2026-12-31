## What needs the player's attention this turn, worked out from the rules and the state: nothing is changed and only
## what this player may know is used. One function per alert, listed in CHECKS at the end of gather().
##
## An alert: {"key", "level": "urgent"|"notice"|"news", "icon", "text" (one short line), "tip" (why, and what to
## do), "go": {"kind": "territory"|"army"|"fleet"|"card"|"menu"|"", "ids": [...], "menu": name}, "n" (how many),
## "w" (how bad: a dismissed urgent alert comes back when this grows)}.
extends RefCounted

const Names := preload("res://ui/names.gd")
const Words := preload("res://ui/panels/words.gd")
const PeopleView := preload("res://ui/people_view.gd")

const LEVELS := ["urgent", "notice", "news"]
const ICON_OF := {"gold": "gold", "Grain": "grain", "Materiel": "steel", "Luxuries": "lux", "Fuel": "fuel"}


## `log`: the real game's log lines, for the news (a planner's copy keeps none).
static func gather(rules, p: PlayerState, log: Array = []) -> Array:
	var out: Array = []
	var s: GameState = rules.s
	if s.over or s.owned(p.pid).is_empty():
		return out
	var checks: Array = [
		# urgent
		_hunger, _armies_unfed, _shortages, _debt, _offers, _besieged, _occupied, _enemy_near, _rival_winning, _estate_rebellious, _mutiny, _far_from_home,
		# worth a look
		_sullen, _supply_cost, _works_lost, _energy_left, _no_orders, _standing_idle, _issues, _restless, _estate_low, _wonder, _free_route, _no_room,
		# news
		_news,
	]
	if rules.has_v65_rules():
		for check in [_works_lost, _energy_left, _no_orders]:
			checks.erase(check)
	var c := {"rules": rules, "s": s, "p": p, "log": log if not log.is_empty() else Array(s.log_lines)}
	for check in checks:
		check.call(c, out)
	# urgent first, then the rest, each in the order of the list
	var sorted: Array = []
	for level in LEVELS:
		sorted.append_array(out.filter(func(a): return a["level"] == level))
	return sorted


static func _add(out: Array, key: String, level: String, icon: String, text: String, tip: String, go := {}, n := 1, w := -1) -> void:
	out.append({"key": key, "level": level, "icon": icon, "text": text, "tip": tip, "go": go, "n": n, "w": w if w >= 0 else n})


static func _menu(name: String) -> Dictionary:
	return {"kind": "menu", "menu": name, "ids": []}


static func _go(kind: String, ids: Array) -> Dictionary:
	return {"kind": kind, "ids": ids}


static func _places(s: GameState, tids: Array) -> String:
	return ", ".join(tids.map(func(t): return Words.land(s, t)))


static func _own(c: Dictionary) -> Array:
	var tids: Array = c["rules"].territories_of(c["p"].pid)
	tids.sort()
	return tids


static func _running(c: Dictionary) -> Dictionary:
	if not c.has("running"):
		c["running"] = c["rules"].ppl.running(c["p"])
	return c["running"]


## Gold short for the wide realm and the mercenaries: Debt. (Buildings and units that cost Gold just stand idle.)
static func debt(rules, p: PlayerState, costs: Dictionary) -> int:
	var cost: Dictionary = rules.upkeep_costs(p)
	if cost["land"] + cost["mercs"] <= 0:
		return 0
	# the ledger takes all the upkeep off, running costs too
	return maxi(0, -(int(p.gold) + int(rules.ledger(p)["gold"]["sure"]) + int(costs["gold"]["need"])))


# ================================================================== urgent
## Grain short at the next Upkeep, split as the Upkeep does it: people eat first.
static func _meals(c: Dictionary) -> Dictionary:
	if not c.has("meals"):
		var food: Dictionary = c["rules"].ppl.food(c["p"])
		var people_short: int = maxi(0, food["people"] - food["eaten"])
		c["meals"] = {"people_short": people_short, "army_short": food["short"] - people_short,
			"army_grain": food["eaten"] - mini(food["people"], food["eaten"])}
	return c["meals"]


static func _hunger(c: Dictionary, out: Array) -> void:
	var short: int = _meals(c)["people_short"]
	if short > 0:
		_add(out, "hunger", "urgent", "grain", "People will go hungry",
			"%d Grain short at the next Upkeep: people will leave.\n%s" % [short,
				"Check the Ledger and ask another nation for Grain." if c["rules"].has_v65_rules() else
				"Levy farmland, trade for Grain or take it from a deal."],
			_menu("Goods"), 1, short)


## Armies eat in the order they were raised; an unfed one loses heart, and men when it has none left.
static func _armies_unfed(c: Dictionary, out: Array) -> void:
	if _meals(c)["army_short"] <= 0:
		return
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var mine: Array = rules.war.armies_of(p.pid)
	mine.sort_custom(func(a, b): return a["id"] < b["id"])
	var supply: int = _meals(c)["army_grain"] + maxi(0, rules.law(p, "grain_off"))
	var wanted := 0.0
	var unfed: Array = []
	var deserting: Array = []
	for a in mine:
		wanted += a["units"].size() * (0.5 if Terrain.has_spec(a, "Quartermaster") else 1.0) / 2.0
		if ceili(wanted) <= supply or a["units"].is_empty():
			continue
		if int(a.get("morale", 3)) - mini(3, int(a.get("hungry", 0)) + 1) <= 0:
			deserting.append(a["id"])
		else:
			unfed.append(a["id"])
	if not deserting.is_empty():
		var n := deserting.size()
		_add(out, "desert", "urgent", "s_eat", "%s about to desert" % ("An army is" if n == 1 else "%d armies are" % n),
			"Unfed again, with no heart left: a unit will walk off at the next Upkeep.\nFind Grain for them.", _go("army", deserting), n)
	if not unfed.is_empty():
		var n := unfed.size()
		_add(out, "unfed", "urgent", "s_eat", "%s will go unfed" % ("An army" if n == 1 else "%d armies" % n),
			"Not enough Grain after the people have eaten: they will lose morale.\nFind Grain, or keep fewer units.", _go("army", unfed), n)


## A good that buildings, engines or rail will be short of.
static func _shortages(c: Dictionary, out: Array) -> void:
	var costs := _running(c)
	for good in costs:
		var short: int = costs[good]["short"]
		if short <= 0:
			continue
		var name := Words.goods_name(good)
		_add(out, "short_" + good, "urgent", ICON_OF.get(good, "m_goods"), "%s short: something will idle" % name,
			"%d %s short at the next Upkeep, so not everything will run.\nFind more, or you will choose what goes without." % [short, name],
			_menu("Goods"), 1, short)


static func _debt(c: Dictionary, out: Array) -> void:
	var short := debt(c["rules"], c["p"], _running(c))
	if short > 0:
		var mercs: bool = c["rules"].upkeep_costs(c["p"])["mercs"] > 0
		_add(out, "debt", "urgent", "gold", "Debt is coming",
			"%d Gold short for upkeep.%s\nRaise Gold before the round ends." % [short, " Unpaid mercenaries will desert." if mercs else ""],
			_menu("Goods"), 1, short)


static func _offers(c: Dictionary, out: Array) -> void:
	var s: GameState = c["s"]
	var open: Array = s.offers.filter(func(o): return o["state"] == "open" and o["to"] == c["p"].pid)
	if open.is_empty():
		return
	var from: Array = open.map(func(o): return s.players[o["from"]].civ)
	_add(out, "offer", "urgent", "m_nations", "An offer awaits your answer" if open.size() == 1 else "%d offers await answers" % open.size(),
		"From %s. Answer your diplomat, or under Nations, before the round ends." % ", ".join(from), _menu("Nations"), open.size())


static func _besieged(c: Dictionary, out: Array) -> void:
	var tids: Array = _own(c).filter(func(t): return c["rules"].ppl.besieged(t) and not c["s"].occ.has(t))
	if not tids.is_empty():
		_add(out, "besieged", "urgent", "s_siege", "Under siege: %s" % (Words.land(c["s"], tids[0]) if tids.size() == 1 else "%d places" % tids.size()),
			"%s. It lives off its own output.\nBreak the siege with an army." % _places(c["s"], tids), _go("territory", tids), tids.size())


static func _occupied(c: Dictionary, out: Array) -> void:
	var tids: Array = _own(c).filter(func(t): return c["s"].occ.has(t))
	if not tids.is_empty():
		_add(out, "occupied", "urgent", "m_war", "Occupied: %s" % (Words.land(c["s"], tids[0]) if tids.size() == 1 else "%d places" % tids.size()),
			"%s. It gives you nothing while the enemy stays.\nDrive them out, or make peace." % _places(c["s"], tids), _go("territory", tids), tids.size())


## Regions at 0: two rounds there bring a Disorder.
static func _mutiny(c: Dictionary, out: Array) -> void:
	var names: Array = c["s"].owned(c["p"].pid).filter(func(r): return c["rules"].morale.of(r) == 0).map(func(r): return r["name"])
	if not names.is_empty():
		_add(out, "mutiny", "urgent", "morale", "Mutiny in %s" % (Names.place(names[0]) if names.size() == 1 else "%d regions" % names.size()),
			"%s: output halved, and a Disorder after 2 rounds at this.\nKeep the land free and unburnt; morale comes back with time." % ", ".join(names.map(func(n): return Names.place(n))),
			_go("territory", _tids_of(c, names)), names.size())


static func _sullen(c: Dictionary, out: Array) -> void:
	var names: Array = c["s"].owned(c["p"].pid).filter(func(r): return c["rules"].morale.of(r) == 1).map(func(r): return r["name"])
	if not names.is_empty():
		var low: bool = c["rules"].morale.low(c["p"])
		_add(out, "sullen", "notice", "morale", "%s sullen" % (Names.place(names[0]) if names.size() == 1 else "%d regions" % names.size()),
			"%s: a quarter less output.%s" % [", ".join(names.map(func(n): return Names.place(n))),
				"\nNational morale is Low: War Weariness while Hostile." if low else ""], _go("territory", _tids_of(c, names)), names.size())


static func _tids_of(c: Dictionary, names: Array) -> Array:
	var out: Array = []
	for n in names:
		out.append_array(c["s"].regions[n]["terr"].keys())
	return out


## An army so far from home that it loses heart.
static func _far_from_home(c: Dictionary, out: Array) -> void:
	var ids: Array = c["rules"].war.armies_of(c["p"].pid).filter(func(a):
		return not a["units"].is_empty() and int(c["rules"].war.supply(a)["morale"]) != 0).map(func(a): return a["id"])
	if not ids.is_empty():
		_add(out, "far", "urgent", "infantry", "%s too far from home" % ("An army is" if ids.size() == 1 else "%d armies are" % ids.size()),
			"Long supply lines: they lose morale each round.\nMarch nearer, or hold occupied land for a round so that it feeds them.", _go("army", ids), ids.size())


static func _supply_cost(c: Dictionary, out: Array) -> void:
	var ids: Array = c["rules"].war.armies_of(c["p"].pid).filter(func(a):
		return not a["units"].is_empty() and int(c["rules"].war.supply(a)["gold"]) > 0 and int(c["rules"].war.supply(a)["morale"]) == 0).map(func(a): return a["id"])
	var gold: int = c["rules"].war.supply_of(c["p"].pid)
	if not ids.is_empty():
		_add(out, "supply", "notice", "gold", "Supply costs %d Gold" % gold,
			"Armies far from home are paid for at each Upkeep, %d Gold in all." % gold, _go("army", ids), ids.size())


## At war: an enemy army in sight next to your land, with no army of yours in or beside that land.
static func _enemy_near(c: Dictionary, out: Array) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var mh: MiniHex = s.mhex
	if mh == null:
		return
	var foes: Array = s.armies.filter(func(a): return a["owner"] != p.pid and not a["units"].is_empty() and rules.war.hostile(p.pid, a["owner"]))
	if foes.is_empty():
		return
	var own := {}
	for t in _own(c):
		own[t] = true
	var guarded := {}
	for a in rules.war.armies_of(p.pid):
		if not a["units"].is_empty():
			for t in _touched(mh, mh.footprint(a)):
				guarded[t] = true
	var near: Array = []           # [foe, the territory it threatens]
	for a in foes:
		for t in _touched(mh, mh.footprint(a)):
			if own.has(t) and not guarded.has(t) and not s.occ.has(t):
				near.append([a, t])
				break
	if near.is_empty():
		return
	var sight := _sight(mh, s, p.pid)     # the one dear question: asked only when a foe stands by our land
	var tids: Array = []
	var n := 0
	for x in near:
		if mh.footprint(x[0]).any(func(k): return sight[mh.index[k]] == 2):
			n += 1
			if not tids.has(x[1]):
				tids.append(x[1])
	if n > 0:
		_add(out, "enemy_near", "urgent", "m_war", "%s at your border" % ("An enemy army" if n == 1 else "%d enemy armies" % n),
			"Next to %s, with none of your armies there or beside it." % _places(s, tids), _go("territory", tids), n)


## The territories a shape of hexes stands on or beside.
static func _touched(mh: MiniHex, hexes: Array) -> Array:
	var out := {}
	for k in hexes:
		for h in [k] + MiniHex.neighbours(k):
			var i: int = mh.index.get(h, -1)
			if i >= 0 and mh.tid[i] != "":
				out[mh.tid[i]] = true
	return out.keys()


## What p sees now. Looking also writes the player's memory of the map, which is put back as it was.
static func _sight(mh: MiniHex, s: GameState, pid: int) -> PackedByteArray:
	var where: Array = [s.get_instance_id(), s.turn, pid, s.treaties.size(), s.trade.size()]
	for a in s.armies:
		where.append([a["owner"], a.get("ter", ""), a.get("hex"), a.get("cover"), a["units"].size()])
	for f in s.fleets:
		where.append([f["owner"], f["sea"], f["ships"].size()])
	var key := hash(where)
	if _seen.get("key") == key:
		return _seen["out"]
	var had: bool = s.explored.has(pid)
	var before: Dictionary = s.explored.get(pid, {}).duplicate()
	var out: PackedByteArray = mh.fog(s, pid)
	if had:
		var mem: Dictionary = s.explored[pid]
		mem.clear()
		mem.merge(before)
	else:
		s.explored.erase(pid)
	_seen = {"key": key, "out": out}
	return out


static var _seen := {}      # the last look, until something moves


static func _rival_winning(c: Dictionary, out: Array) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	if rules.has_v65_rules():
		if s.stats.has("countdown_from"):
			var remaining := maxi(0, s.rounds - s.turn)
			var highest: int = s.players.map(func(q): return q.vp).max()
			var leaders: Array = s.players.filter(func(q): return q.vp == highest).map(func(q): return q.civ)
			_add(out, "countdown", "urgent", "vp", "The final session is underway",
				"%s. %s at %d standing." % ["This is the final round" if remaining == 0 else
					"%d rounds after this one" % remaining, ", ".join(leaders), highest],
				_menu("Score"), 1, 1000 - remaining)
		return
	var target := int(rules.q["targets"].get(str(s.seats), 18))
	var close: Array = s.players.filter(func(q): return q.pid != c["p"].pid and q.vp >= target - 2 and not s.owned(q.pid).is_empty())
	var who: Array = close.map(func(q): return "%s %d" % [q.civ, q.vp])
	if s.stats.has("countdown_from"):
		var left: int = s.rounds - s.turn
		_add(out, "countdown", "urgent", "vp", "The final countdown runs",
			"%s. The game ends on points.%s" % ["This is the last round" if left <= 0 else "%d more round%s after this" % [left, "" if left == 1 else "s"],
			"" if who.is_empty() else "\nNear the target of %d: %s." % [target, ", ".join(who)]], _menu("Score"), 1, 1000 - maxi(0, left))
	elif not close.is_empty():
		var top := 0
		for q in close:
			top = maxi(top, q.vp)
		_add(out, "rival", "urgent", "vp", "%s near victory" % (close[0].civ if close.size() == 1 else "%d rivals" % close.size()),
			"Target %d points: %s.\nSee what they score from, and get in the way." % [target, ", ".join(who)], _menu("Score"), close.size(), top * 10 + close.size())


static func _estate_rebellious(c: Dictionary, out: Array) -> void:
	_estates_at(c, out, 0, "estate_zero", "urgent", "%s rebellious", "Favour 0: their penalty is in force.\nDo what they like, or meet their aim.")


static func _estate_low(c: Dictionary, out: Array) -> void:
	_estates_at(c, out, 1, "estate_low", "notice", "%s near revolt", "Favour 1: one step from Rebellious.\nDo what they like before they fall further.")


static func _estates_at(c: Dictionary, out: Array, favour: int, key: String, level: String, text: String, tip: String) -> void:
	var p: PlayerState = c["p"]
	var at: Array = p.estates.filter(func(e): return int(p.favour.get(e, 3)) == favour)
	if not at.is_empty():
		_add(out, key, level, "s_unrest", text % (("The %s" % at[0]) if at.size() == 1 else "%d estates" % at.size()),
			"%s. %s" % [", ".join(at), tip], _menu("Estates"), at.size())


# ================================================================== worth a look
static func _works_lost(c: Dictionary, out: Array) -> void:
	var lost: int = PeopleView.labour(c["rules"], c["p"])["lost"]
	if lost > 0:
		_add(out, "works", "notice", "works", "%d Works will be lost" % lost,
			"No open project takes them, and Works don't keep.\nBuild something, or start a project.", _menu("Goods"), 1, lost)


## Cards in hand the Energy left would still play.
static func _energy_left(c: Dictionary, out: Array) -> void:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	if p.energy <= 0:
		return
	var cards: Array = p.hand.filter(func(card: String) -> bool:
		if card.begins_with("I:"):
			return rules.iss != null and rules.iss.can_resolve(p, card)
		return p.energy >= rules.card_cost(p, card, "levy" if card.begins_with("R:") else "card"))
	if not cards.is_empty():
		_add(out, "energy", "notice", "energy", "%d Energy unspent" % p.energy,
			"%d card%s in hand can still be played. Energy doesn't keep." % [cards.size(), "" if cards.size() == 1 else "s"],
			_go("card", cards), 1, p.energy)


static func _no_orders(c: Dictionary, out: Array) -> void:
	var ids: Array = c["rules"].war.armies_of(c["p"].pid).filter(func(a):
		return not a["units"].is_empty() and a.get("order", {}).is_empty() and not a.has("siege")).map(func(a): return a["id"])
	if not ids.is_empty():
		var n := ids.size()
		_add(out, "orders", "notice", "infantry", "%d arm%s without orders" % [n, "y" if n == 1 else "ies"],
			"They stay where they stand. Click to go through them:\nmarch, hold or entrench.", _go("army", ids), n)


## Buildings, engines and rail that went without at the last Upkeep.
static func _standing_idle(c: Dictionary, out: Array) -> void:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var costs := _running(c)
	if costs.values().all(func(x): return int(x.get("short", 0)) <= 0):
		return                   # the goods are there now: all of it runs again at Upkeep
	var tids: Array = []
	var n := 0
	var names: Array = []
	for tid in _own(c):
		for d in PeopleView.standing(c["s"], tid):
			if d.get("cold", false) and not d.get("ruin", false):
				n += 1
				tids.append(tid)
				names.append("%s in %s" % [d["id"], Names.territory(c["s"], tid)])
	var engines := 0
	for a in rules.war.armies_of(p.pid):
		engines += a["units"].filter(func(u): return u.get("cold", false)).size()
	for f in c["s"].fleets:
		if f["owner"] == p.pid:
			engines += f["ships"].filter(func(u): return u.get("cold", false)).size()
	if engines > 0:
		n += engines
		names.append("%d unit%s" % [engines, "" if engines == 1 else "s"])
	if p.rail_cold:
		n += 1
		names.append("the railways")
	if n > 0:
		_add(out, "idle", "notice", "works", "%s idle for want of goods" % (names[0].split(" in ")[0].capitalize() if n == 1 else "%d things" % n),
			"Standing still: %s.\nThey run again once their goods can be paid at Upkeep." % ", ".join(names),
			_go("territory", tids) if not tids.is_empty() else _menu("Goods" if engines == 0 else "Units"), n)


## Issues bite at the end of the Plan: those that can be answered now.
static func _issues(c: Dictionary, out: Array) -> void:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	if rules.iss == null:
		return
	var cards: Array = p.hand.filter(func(card: String): return card.begins_with("I:") and rules.iss.can_resolve(p, card))
	if not cards.is_empty():
		var names: Array = cards.map(func(card): return Words.card(c["s"], rules, card))
		_add(out, "issues", "notice", "s_unrest", "%s to resolve" % (cards[0].substr(2).split("@")[0] if cards.size() == 1 else "%d Issues" % cards.size()),
			"%s. An Issue still in hand bites when you end your turn;\nyou can pay it off now." % ", ".join(names), _go("card", cards), cards.size())


static func _restless(c: Dictionary, out: Array) -> void:
	var tids: Array = _own(c).filter(func(t): return c["s"].restless.has(t))
	if not tids.is_empty():
		_add(out, "restless", "notice", "s_unrest", "Restless: %s" % (Words.land(c["s"], tids[0]) if tids.size() == 1 else "%d places" % tids.size()),
			"%s. It gives nothing, and may rebel.\nResolve the Disorder, or put an army there." % _places(c["s"], tids), _go("territory", tids), tids.size())


static func _wonder(c: Dictionary, out: Array) -> void:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	if rules.won == null:
		return
	var tids: Array = _own(c).filter(func(t): return rules.won.why_restore(p, t) == "")
	if not tids.is_empty():
		var s: GameState = c["s"]
		_add(out, "wonder", "notice", "vp", "%s can be restored" % (s.wonders[tids[0]]["name"] if tids.size() == 1 else "%d wonders" % tids.size()),
			"%s: you hold it and can pay, or start it as a project." % _places(s, tids), _menu("Wonders"), tids.size())


## A free route slot, and a card in hand whose town can send a merchant. (Destinations are too dear to ask here.)
static func _free_route(c: Dictionary, out: Array) -> void:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var free: int = rules.trade.slots(p) - rules.trade.used(p)
	if free <= 0:
		return
	if rules.has_v65_rules():
		if p.hand.has("C:Freight Charter") and rules.plays_for(p, "C:Freight Charter").any(func(play): return play["ok"]):
			_add(out, "route", "notice", "route", "A freight route is available",
				"Choose a Freight Charter destination to establish the route.",
				_go("card", ["C:Freight Charter"]), 1, free)
		return
	var cards: Array = p.hand.filter(func(card: String) -> bool:
		if not card.begins_with("R:") or p.energy < rules.card_cost(p, card, "caravan"):
			return false
		var r: Dictionary = c["s"].regions.get(card.substr(2), {})
		return not r.is_empty() and (rules.trade.origin(p, r, false) != "" or rules.trade.origin(p, r, true) != ""))
	if not cards.is_empty():
		_add(out, "route", "notice", "gold", "A trade route slot is free",
			"%d free. Play %s and choose Caravan." % [free, " or ".join(cards.map(func(x): return Names.place(x.substr(2))))],
			_go("card", cards), 1, free)


static func _no_room(c: Dictionary, out: Array) -> void:
	var tids := _own(c)
	if tids.is_empty() or tids.any(func(t): return c["rules"].ppl.count(t) < c["rules"].ppl.capacity(t)):
		return
	var spare: int = c["rules"].ppl.food(c["p"])["spare"]
	if spare > 0:
		_add(out, "full", "notice", "s_men", "No room to grow",
			"Every territory is full, and %d Grain goes spare.\nBuild housing, or take new land." % spare, _menu("Goods"))


# ================================================================== news of the round just resolved
## The log tells it: lines of the last round that name this nation. {key, pattern with %s for the nation, ...}
const NEWS := [
	{"key": "war", "re": [" and %s are now Hostile$", "^%s and .* are now Hostile$"], "icon": "m_war", "one": "A war begins", "many": "%d wars begin", "menu": "Nations"},
	{"key": "peace", "re": ["^%s and .* make peace$", " and %s make peace$", "^%s and .* are no longer Hostile$", " and %s are no longer Hostile$"], "icon": "m_ally", "one": "Peace is made", "many": "%d peaces made", "menu": "Nations"},
	{"key": "broken", "re": ["breaks its .* with %s$"], "icon": "m_ally", "one": "A treaty is broken", "many": "%d treaties broken", "menu": "Nations"},
	{"key": "lost_land", "re": ["^%s loses .* to ", " rebels against %s$"], "icon": "m_war", "one": "Territory lost", "many": "%d territories lost", "menu": "Log"},
	{"key": "gained_land", "re": ["^%s (takes|annexes|occupies) ", "^%s is first to land ", " loses .* to %s$"], "icon": "vp", "one": "Territory gained", "many": "%d gains of land", "menu": "Log"},
	{"key": "battle_lost", "re": [" beats %s at ", "^%s's army surrenders"], "icon": "infantry", "one": "A battle lost", "many": "%d battles lost", "menu": "Log"},
	{"key": "battle_won", "re": ["^%s beats ", "^%s wins at sea"], "icon": "infantry", "one": "A battle won", "many": "%d battles won", "menu": "Log"},
	{"key": "exposed", "re": ["intrigue is exposed in %s$", "^%s's intrigue is exposed"], "icon": "m_spy", "one": "Intrigue is exposed", "many": "%d plots exposed", "menu": "Nations"},
	{"key": "built", "re": ["^%s (builds a|restores) "], "icon": "works", "one": "Building finished", "many": "%d buildings finished", "menu": "Log"},
	{"key": "merchants", "re": ["captures a merchant of %s$", "^A route of %s is cut$"], "icon": "gold", "one": "Trade disturbed", "many": "%d trade troubles", "menu": "Goods"},
	{"key": "deserted", "re": ["deserts %s's "], "icon": "s_eat", "one": "Soldiers deserted", "many": "%d desertions", "menu": "Units"},
]

static var _res := {}


static func _news(c: Dictionary, out: Array) -> void:
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var head := "R%d: " % (s.turn - 1)
	var lines: Array = []
	var log: Array = c["log"]
	for i in range(log.size() - 1, -1, -1):
		var line: String = log[i]
		if line.begins_with(head):
			lines.push_front(line.substr(head.length()))
		elif not line.begins_with("R%d: " % s.turn):
			break
	for kind in NEWS:
		var res: Array = []
		for pattern in kind["re"]:
			var text: String = pattern % p.civ
			if not _res.has(text):
				_res[text] = RegEx.create_from_string(text)
			res.append(_res[text])
		var found: Array = lines.filter(func(line): return res.any(func(re): return re.search(line) != null))
		if found.is_empty():
			continue
		var n := found.size()
		var shown: Array = found.slice(0, 6).map(func(l): return Names.prose(l))
		_add(out, "news_" + kind["key"], "news", kind["icon"], kind["one"] if n == 1 else kind["many"] % n,
			"Last round:\n%s%s" % ["\n".join(shown), "\n(and more: see the Log)" if n > 6 else ""], _menu(kind["menu"]), n)
