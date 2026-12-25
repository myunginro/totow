## The goods ledger: what the next Upkeep will bring, the trade routes, and what is owed both ways.
extends RefCounted

const Words := preload("res://ui/panels/words.gd")
const PeopleView := preload("res://ui/people_view.gd")
const Alerts := preload("res://ui/alerts.gd")


static func fill(g, box: Control, p: PlayerState) -> void:
	var ledger: Dictionary = g.m.rules.ledger(p)
	_warnings(g, box, p)
	var cols: Array = g._columns(box, [1.0, 1.0])
	_resources(g, cols[0], p, ledger)
	_population(g, cols[1], p)
	_running(g, cols[1], p)
	_projects(g, cols[1], p)
	_routes(g, cols[1], p)
	_payments(g, cols[1], p)


## Hunger, cold or Debt, when what is held and sure to arrive falls short of the Upkeep.
static func _warnings(g, box: Control, p: PlayerState) -> void:
	var food: Dictionary = g.m.rules.ppl.food(p)
	if food["short"] > 0:
		g._line(box, "Hunger is coming: %d Grain short. People leave and unfed armies lose morale." % food["short"], 16, FM.RED, "strong")
	var costs: Dictionary = g.m.rules.ppl.running(p)
	for good in costs:
		var short: int = costs[good]["short"]
		if short > 0:
			g._line(box, "%s shortage: %d short. You will choose what runs; the rest stands idle." % [Words.goods_name(good), short], 16, FM.RED, "strong")
	var cost: Dictionary = g.m.rules.upkeep_costs(p)
	var debt: int = Alerts.debt(g.m.rules, p, costs)
	if debt > 0:
		var unpaid := " Unpaid mercenaries will desert." if cost["mercs"] > 0 else ""
		g._line(box, "Debt is coming: %d Gold short for upkeep.%s" % [debt, unpaid], 16, FM.RED, "strong")


static func _resources(g, box: Control, p: PlayerState, ledger: Dictionary) -> void:
	g._h(box, "By the next Upkeep", 20)
	for key in Words.GOODS:
		var entry: Dictionary = ledger[key]
		var held: int = int(p.gold if key == "gold" else p.stock.get(key, 0.0))
		var name := FM.label(Words.goods_name(key), 17, FM.INK, "strong")
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sure: int = entry["sure"]
		box.add_child(FM.row([name, FM.label("have %d" % held, 15, FM.INK_SOFT),
			FM.label("%+d" % sure, 17, FM.RED if sure < 0 else FM.GREEN if sure > 0 else FM.INK_SOFT, "strong")], 12))
		for line in entry["lines"]:
			g._line(box, "    %s  %+d" % [line[0], line[1]], 14, FM.INK_SOFT)
		box.add_child(FM.rule())
	var labour: Dictionary = ledger["labour"]
	g._line(box, "Works, labour this round: %d" % labour["have"], 16, FM.INK, "strong")
	g._line(box, "%d into projects, %d will be lost. Next round: %d." % [labour["projects"], labour["wasted"], ledger["works"]["sure"]], 14, FM.INK_SOFT)


static func _population(g, box: Control, p: PlayerState) -> void:
	var rules = g.m.rules
	var ppl = rules.ppl
	g._h(box, "Population", 20)
	var people := 0
	var room := 0
	for tid in rules.territories_of(p.pid):
		people += ppl.count(tid)
		room += ppl.capacity(tid)
	g._line(box, "%d people, room for %d." % [people, room], 16, FM.INK, "strong")
	g._line(box, "%d of %d people live off the land." % ppl.living_off_land(p), 14, FM.INK_SOFT)
	var food: Dictionary = ppl.food(p)
	g._line(box, "Grain: %d made. People need %d, armies %d. %d spare." % [food["harvest"], food["people"], food["armies"], food["spare"]], 14)
	var next: Dictionary = ppl.forecast(p)
	var change: int = next["arrive"].size() - next["leave"].size()
	g._line(box, "At the next Upkeep: %s." % ("no change" if change == 0 else "%+d people" % change), 14,
		FM.RED if change < 0 else FM.GREEN if change > 0 else FM.INK_SOFT)
	var per := int(rules.q["score"].get("people_per", 8))
	var counted: int = ppl.total(p.pid)
	g._line(box, "Prosperity: %d point%s. %d more %s for the next." % [counted / per, "" if counted / per == 1 else "s", per - counted % per, "person" if per - counted % per == 1 else "people"], 14)


## What rail, buildings and units take from the stores at each Upkeep, good by good.
static func _running(g, box: Control, p: PlayerState) -> void:
	var costs: Dictionary = g.m.rules.ppl.running(p)
	g._h(box, "Running costs", 20)
	var any := false
	for good in Words.GOODS:
		var c: Dictionary = costs[good]
		if c["need"] <= 0:
			continue
		any = true
		var parts: Array = []
		for part in [["rail", "rail"], ["devs", "buildings"], ["units", "units"]]:
			if c[part[0]] > 0:
				parts.append("%s %d" % [part[1], c[part[0]]])
		g._line(box, "%d %s each Upkeep (%s)." % [c["need"], Words.goods_name(good), ", ".join(parts)], 14,
			FM.RED if c["short"] > 0 else FM.INK)
	if not any:
		g._line(box, "Nothing you have needs keeping up.", 14, FM.INK_SOFT, "italic")


static func _projects(g, box: Control, p: PlayerState) -> void:
	var rows: Array = PeopleView.labour(g.m.rules, p)["rows"]
	g._h(box, "Projects", 20)
	if rows.is_empty():
		g._line(box, "None open. Work too big for one round can be started as a project, two at a time.", 14, FM.INK_SOFT, "italic")
	for row in rows:
		PeopleView.project_row(g, box, row)


static func _routes(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var trade = g.m.rules.trade
	g._h(box, "Trade routes", 20)
	g._line(box, "%d of %d slots used. A new route is opened by playing a region with a Market Town or Harbour." % [
		trade.used(p), trade.slots(p)], 14, FM.INK_SOFT, "italic")
	for r in s.trade:
		if r["owner"] != p.pid:
			continue
		var tid: String = r["to"]
		Words.action(box, "%s to %s" % ["Ship" if r["sea"] else "Caravan", Words.land(s, tid)], "",
			func(): g.show_place(tid))
		g._line(box, _route_state(g, p, r), 14, FM.RED if r["cut"] or r["state"] == "captured" else FM.INK)
	for r in s.trade:
		if r["owner"] != p.pid and r["state"] != "captured" and g.m.rules.owner_of(r["to"]) == p.pid:
			g._line(box, "%s trades to your %s: you get %d Gold a round." % [s.players[r["owner"]].civ,
				Words.land(s, r["to"]), r["gain"]], 14, FM.INK_SOFT)


static func _route_state(g, p: PlayerState, r: Dictionary) -> String:
	var s: GameState = g.m.state
	if r["state"] == "captured":
		return "Captured by %s. Offer them something for it under Nations." % s.players[r["captor"]].civ
	var risk: Dictionary = g.m.rules.trade.danger(p, r["from"], [r["to"]])
	var near := "clear"
	if r["path"].any(func(c): return risk.has(Vector2i(c[0], c[1]))):
		near = "pirates on the way" if r["sea"] else "armies on the way"
	var head := "On the road, arrives in %d" % r["left"] if r["state"] == "journey" else "Standing, %d rounds left" % r["left"]
	return "%s%s · %d Gold a round · %s" % [head, " · cut off" if r["cut"] else "", r["pay"], near]


static func _payments(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	g._h(box, "Payments owed", 20)
	var any := false
	for pay in s.payments:
		if pay["to"] != p.pid and pay["from"] != p.pid:
			continue
		any = true
		var mine: bool = pay["from"] == p.pid
		var other: int = pay["to"] if mine else pay["from"]
		var who: String = "an ally" if other < 0 else s.players[other].civ      # -1: an ally's one-off help
		g._line(box, "%s %s: %s a round, %d more time%s." % ["You owe" if mine else "Owed to you by", who,
			Words.goods(pay["what"]), pay["left"], "" if pay["left"] == 1 else "s"], 15, FM.RED if mine else FM.INK)
	if not any:
		g._line(box, "Nothing is owed either way.", 14, FM.INK_SOFT, "italic")
