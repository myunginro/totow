## The goods ledger: one row to each good (held, change, how long it lasts, where from and where to), then what is being
## built, the trade routes and what is owed both ways.
extends RefCounted

const Words := preload("res://ui/panels/words.gd")
const PeopleView := preload("res://ui/people_view.gd")
const Standing := preload("res://core/v65/standing.gd")
const Alerts := preload("res://ui/alerts.gd")
const Bits := preload("res://ui/bits.gd")
const LandMarks := preload("res://ui/land_marks.gd")
## what the Exchange takes and gives
const TRADED := ["gold", "Grain", "Materiel", "Luxuries", "Fuel"]
const ModelPic := preload("res://ui/model_pic.gd")
const Wonders := preload("res://ui/panels/wonders.gd")

## a ledger line -> its icon; a territory type has its own picture, anything else is an Issue
const LINE_ICONS := {"Wonders and relics": "wonders", "Developments": "develop", "Industry": "develop", "People": "people",
	"Armies": "men", "Units": "men", "Rail": "railway", "Wide realm": "land", "Mercenaries": "infantry", "Army supply": "move", "Morale": "morale", "Trade routes": "route",
	"Routes to you": "trade", "Owed to you": "offer", "You owe": "debt", "Customs Tariff": "embargo"}
const PROJECT_ICONS := {"Fort": "walls", "Rail": "railway"}


static func fill(g, box: Control, p: PlayerState) -> void:
	var cols: Array = g._columns(box, [1.75, 1.0])
	cols[0].get_parent().add_theme_constant_override("separation", 14)
	_ledger(g, cols[0], p)
	if not g.m.rules.has_v65_rules():
		_exchange(g, cols[0], p)
	_projects(g, cols[1], p)
	_workshops(g, cols[1], p)
	if g.m.rules.has_v65_rules():
		_policies(g, cols[1], p)
	_routes(g, cols[1], p)
	_payments(g, cols[1], p)


static func _policies(g, box: Control, p: PlayerState) -> void:
	if p.policies.is_empty():
		return
	g._h(box, "Enacted policies", 18)
	for policy: String in p.policies:
		var title := FM.label(policy, 16, FM.INK, "strong")
		title.tooltip_text = Content.table("CARDS4").get(policy, {}).get("text", "")
		box.add_child(title)


static func _workshops(g, box: Control, p: PlayerState) -> void:
	if p.industry.is_empty():
		return
	g._h(box, "Workshops at last Upkeep", 18)
	for plant: Dictionary in p.industry:
		var detail: String = "%d Works" % plant["works"]
		if not plant["used"].is_empty():
			detail += " from " + Rules._spell(plant["used"])
		if plant["reason"] != "":
			detail += " · " + plant["reason"]
		var site: String = g.nice(g.m.state.T[plant["tid"]]["h"]) if g.m.state.T.has(plant["tid"]) else "Unknown site"
		box.add_child(FM.label("%s · %s\n%s" % [plant["name"], site, detail], 14))


# ------------------------------------------------------------------ the ledger
## Hunger, shortage or Debt, when what is held and sure to arrive falls short of the Upkeep: good -> sentence.
static func _warnings(g, p: PlayerState) -> Dictionary:
	var out := {}
	var food: Dictionary = g.m.rules.ppl.food(p)
	if food["short"] > 0:
		out["Grain"] = "Hunger is coming: %d Grain short. People leave and unfed armies lose morale." % food["short"]
	var costs: Dictionary = g.m.rules.ppl.running(p)
	for good in costs:
		var short: int = costs[good]["short"]
		if short > 0:
			out[good] = "%s%s shortage: %d short. You will choose what runs; the rest stands idle." % [
				out[good] + "\n" if out.has(good) else "", Words.goods_name(good), short]
	var cost: Dictionary = g.m.rules.upkeep_costs(p)
	var debt: int = Alerts.debt(g.m.rules, p, costs)
	if debt > 0:
		var unpaid := " Unpaid mercenaries will desert." if cost["mercs"] > 0 else ""
		out["gold"] = "Debt is coming: %d Gold short for upkeep.%s" % [debt, unpaid]
	return out


## What rail, buildings and units take of a good at each Upkeep, in words.
static func _running(c: Dictionary, good: String) -> String:
	if int(c.get("need", 0)) <= 0:
		return ""
	var parts: Array = []
	for part in [["rail", "rail"], ["devs", "buildings"], ["units", "units"]]:
		if c[part[0]] > 0:
			parts.append("%s %d" % [part[1], c[part[0]]])
	return "%d %s each Upkeep (%s)." % [c["need"], Words.goods_name(good), ", ".join(parts)]


static func _ledger(g, box: Control, p: PlayerState) -> void:
	var ledger: Dictionary = g.m.rules.ledger(p)
	var warn := _warnings(g, p)
	var running: Dictionary = g.m.rules.ppl.running(p)
	var table := FM.table(6, [], 8)
	table.name = "Ledger"
	table.headed = true
	box.add_child(table)
	for head in [["goods", "The good"], ["house", "Held now"], ["timer", "The change at the next Upkeep, income above and outgo below"],
			["short", "Upkeeps until it runs out"], ["up", "Where it comes from"], ["down", "Where it goes"]]:
		var c := CenterContainer.new()
		c.add_child(FM.icon_rect(head[0], 20))
		table.add_child(Bits.still(c, head[1]))
	var most := 1
	for key in Words.GOODS:
		var gross := [0, 0]
		for line in ledger[key]["lines"]:
			gross[0 if line[1] > 0 else 1] += absi(line[1])
		most = maxi(most, maxi(gross[0], gross[1]))
	for key in Words.GOODS:
		var entry: Dictionary = ledger[key]
		var held: int = int(p.gold if key == "gold" else p.stock.get(key, 0.0))
		var sure: int = entry["sure"]
		var said: String = Words.goods_name(key)
		var tip := "%s: %d held, %+d at the next Upkeep." % [said, held, sure]
		if running.has(key) and _running(running[key], key) != "":
			tip += "\n" + _running(running[key], key)
		table.add_child(_cell(FM.icon_rect(Bits.Box.GOODS[key], 30), said))
		table.add_child(_cell(Bits.figure_text(str(held), 18), tip))
		var bar := InOut.new()
		var parts: Array = []
		for line in entry["lines"]:
			bar.take(line[1])
			parts.append("%s %+d" % [line[0], line[1]])
		bar.most = most
		var n := Bits.figure_text("%+d" % sure if sure != 0 else "0", 18, FM.RED if sure < 0 else FM.GREEN.darkened(0.25) if sure > 0 else FM.INK_SOFT)
		n.custom_minimum_size.x = 34
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		table.add_child(_cell(FM.row([n, bar], 5), tip + ("\n" + "\n".join(parts) if not parts.is_empty() else "")))
		var lasts := FM.row([], 1)
		if warn.has(key):
			lasts.add_child(FM.icon_rect("debt" if key == "gold" else "hungry" if key == "Grain" else "short", 26))
			table.add_child(_cell(lasts, warn[key]))
		elif sure < 0:
			var left := held / -sure + 1
			lasts.add_child(FM.icon_rect("short", 20))
			lasts.add_child(Bits.figure_text(str(left), 17, FM.RED if left <= 2 else FM.INK))
			table.add_child(_cell(lasts, "At this rate the %s falls short at the %s." % [said,
				"next Upkeep" if left == 1 else "Upkeep %d rounds from now" % left]))
		else:
			table.add_child(lasts)
		_sides(table, entry["lines"])
	_labour(table, ledger)
	_people(g, table, p)


static func _cell(c: Control, tip: String) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if c is Label:
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.tooltip_text = Bits.Box.wrapped(tip)
		return c
	return Bits.still(c, Bits.Box.wrapped(tip))


static func _line_chip(label: String, n: int) -> Control:
	var icon: Control
	if LandMarks.pic(label) != null:
		icon = FM.figure(LandMarks.pic(label), Vector2(22, 22))
	elif label == "Land":
		icon = FM.icon_rect("land", 22)
	else:
		icon = FM.icon_rect(LINE_ICONS.get(label, "resolve"), 22)
	return Bits.chip([icon, Bits.figure_text("%+d" % n, 14, FM.RED if n < 0 else FM.INK)], "%s %+d" % [label, n])


static func _sides(table: GridContainer, lines: Array) -> void:
	for side in [1, -1]:
		var f := Bits.flow([], 2)
		f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		f.custom_minimum_size.x = 100
		for line in lines:
			if signi(line[1]) == side:
				f.add_child(_line_chip(line[0], line[1]))
		table.add_child(f)


static func _labour(table: GridContainer, ledger: Dictionary) -> void:
	var labour: Dictionary = ledger["labour"]
	var tip := "Works, labour this round: %d. %d into projects, %d with nothing to do (lost)." % [labour["have"], labour["projects"], labour["wasted"]]
	table.add_child(_cell(FM.icon_rect("works", 30), "Works: labour, not kept from round to round."))
	table.add_child(_cell(Bits.figure_text(str(int(labour["have"])), 18), tip))
	table.add_child(Control.new())
	table.add_child(Control.new())
	_sides(table, ledger["works"]["lines"].filter(func(l): return l[1] > 0))
	# the second of the two is where it goes
	var out: Control = table.get_child(table.get_child_count() - 1)
	if labour["projects"] > 0:
		out.add_child(Bits.chip([FM.icon_rect("building", 22), Bits.figure_text(str(int(labour["projects"])), 14)], "Into projects: %d" % labour["projects"]))
	if labour["wasted"] > 0:
		out.add_child(Bits.chip([FM.icon_rect("idle", 22), Bits.figure_text(str(int(labour["wasted"])), 14, FM.RED)], "Nothing to do, and lost: %d Works" % labour["wasted"]))


static func _people(g, table: GridContainer, p: PlayerState) -> void:
	var rules = g.m.rules
	var ppl = rules.ppl
	var next: Dictionary = ppl.forecast(p)
	var change: int = next["arrive"].size() - next["leave"].size()
	var food: Dictionary = ppl.food(p)
	var counted: int = ppl.total(p.pid)
	var per := int(rules.q["score"].get("people_per", 8))
	table.add_child(_cell(FM.icon_rect("people", 30), "People"))
	table.add_child(_cell(Bits.figure_text(str(counted), 18), "%d people." % counted))
	table.add_child(_cell(Bits.figure_text("%+d" % change if change != 0 else "0", 18, FM.RED if change < 0 else FM.GREEN.darkened(0.25) if change > 0 else FM.INK_SOFT),
		"At the next Upkeep: %s." % ("no change" if change == 0 else "%+d people" % change)))
	table.add_child(Control.new())
	var feed := Bits.chip([FM.icon_rect("grain", 22), Bits.figure_text("%+d" % food["spare"] if food["spare"] != 0 else "0", 14, FM.RED if food["spare"] < 0 else FM.INK)],
		"Grain: %d made. People need %d, armies %d. %d spare." % [food["harvest"], food["people"], food["armies"], food["spare"]])
	var row := FM.row([feed], 4)
	if rules.has_v65_rules():
		table.add_child(row)
		var residents := float(Standing.metrics(rules, p)["Prosperity"])
		table.add_child(_cell(Bits.figure_text("%.1f" % residents, 15),
			"Effective residents for Prosperity after food, morale and security."))
		return
	var going: Dictionary = rules.settle.parties(p)
	var sent := Bits.chip([FM.icon_rect("caravan", 22), Bits.figure_text(str(going["n"]), 14, FM.INK if going["n"] > 0 else FM.INK_SOFT)],
		"Homesteaders at the next Upkeep: %d%s. %d Grain each." % [going["n"], "" if going["n"] == 0 else ", to " + " and ".join(going["tids"].map(g._tname)),
			int(rules.q["homestead"]["grain"])])
	sent.name = "Homesteaders"
	row.add_child(sent)
	table.add_child(row)
	var points := FM.row([FM.icon_rect("vp", 22), Bits.figure_text(str(counted / per), 15), FM.meter(counted % per, per, FM.GOLD, Vector2(60, 11))], 4)
	table.add_child(_cell(points, "Prosperity: %d point%s. %d more %s for the next." % [counted / per, "" if counted / per == 1 else "s",
		per - counted % per, "person" if per - counted % per == 1 else "people"]))


# ------------------------------------------------------------------ the Exchange
## Three of one good for one of another: what to give and what to get as icon toggles, and one button.
static func _exchange(g, box: Control, p: PlayerState) -> void:
	var rules = g.m.rules
	if not g._my_turn():
		return
	var deal: Dictionary = g.get_meta("exchange", {"give": "Grain", "get": "gold"})
	var rate: Dictionary = rules.q["exchange"]
	g._h(box, "Exchange", 18)
	var row := FM.row([], 6)
	row.name = "Exchange"
	for side in ["give", "get"]:
		row.add_child(Bits.figure_text(str(int(rate[side])), 20))
		var set_side: Callable = func(k):
			var next := deal.duplicate()
			next[side] = k
			g.set_meta("exchange", next)
			g.refresh()
		var options: Array = TRADED.map(func(k): return [k, Bits.Box.GOODS[k], "%s %s" % ["Give" if side == "give" else "Get", Bits.word_of(k)]])
		var picks := Bits.pick(options, deal[side], set_side, 22)
		picks.name = side.capitalize()
		picks.custom_minimum_size.x = 196
		picks.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		row.add_child(picks)
		if side == "give":
			row.add_child(Bits.figure_text("→", 22))
	var why: String = rules.why_no_exchange(p, deal["give"], deal["get"])
	if why == "":
		why = g.host_busy(["exchange"])
	var b := Bits.act("exchange", "Trade", func():
		g.send({"type": "exchange", "give": deal["give"], "get": deal["get"]})
		g.refresh(), {"why": why, "px": 22, "width": 52.0, "tip": "Exchange %d %s for %d %s. Once a round." % [int(rate["give"]),
			Bits.word_of(deal["give"]), int(rate["get"]), Bits.word_of(deal["get"])]})
	b.name = "Trade"
	row.add_child(b)
	box.add_child(row)


# ------------------------------------------------------------------ projects
static func _projects(g, box: Control, p: PlayerState) -> void:
	var rows: Array = PeopleView.labour(g.m.rules, p)["rows"]
	g._h(box, "Projects", 18)
	if rows.is_empty():
		box.add_child(Bits.still(FM.row([FM.icon_rect("building", 26), Bits.figure_text("—", 15, FM.INK_SOFT)], 6),
			"None open. Work too big for one round can be started as a project, two at a time."))
	for row in rows:
		box.add_child(_project(g, row))


static func _project_pic(g, pr: Dictionary) -> Control:
	if pr["kind"] == "restore":
		var t: Texture2D = Wonders.art(g.m.state.wonders.get(pr["tid"], {}).get("name", ""))
		if t != null:
			return FM.figure(t, Vector2(54, 54))
	var what := String(pr["what"])
	if PROJECT_ICONS.has(what):
		return FM.icon_rect(PROJECT_ICONS[what], 48)
	var pic := ArtMap.tex("buildings", what)
	if pic != null:
		return FM.figure(pic, Vector2(54, 54))
	var model: String = Content.table("DEVELOPMENTS").get(what, {}).get("model", "")
	return ModelPic.of(model, 54) if model != "" else FM.icon_rect("building", 48)


static func _project(g, row: Dictionary) -> Control:
	var s: GameState = g.m.state
	var pr: Dictionary = row["pr"]
	var total := maxi(1, int(pr["cost"]["works"]))
	var done := total - int(pr["left"])
	var stopped: bool = g.m.rules.ppl.project_blocked(pr)
	var tip := "%s · %d of %d Works" % [PeopleView.project_name(s, pr), done, total]
	if s.T.has(pr["tid"]):
		tip += " · %s" % Words.land(s, pr["tid"])
	tip += "\nPaused until the site is secure." if stopped else "\n+%d Works flow into it this Upkeep." % row["in"]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name := FM.label(PeopleView.project_name(s, pr), 14, FM.INK, "strong")
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(name)
	v.add_child(FM.row([FM.meter(done, total, FM.GOLD, Vector2(80, 12)), FM.icon_rect("works", 18), Bits.figure_text("%d/%d" % [done, total], 14)], 4))
	var flow := FM.row([FM.icon_rect("up" if row["in"] > 0 else "idle", 16), Bits.figure_text("+%d" % row["in"], 14, FM.INK if row["in"] > 0 else FM.RED)], 2)
	v.add_child(flow)
	var pic := _project_pic(g, pr)
	if stopped:
		Bits.marked(pic, "occupied")
	var tile := Bits.tile(FM.row([pic, v], 8))
	Bits.still(tile, tip)
	return tile


# ------------------------------------------------------------------ trade
static func _crest(civ: String) -> Control:
	var t := ArtMap.crest(civ)
	return FM.figure(t, Vector2(32, 34)) if t != null else FM.icon_rect("kingdom", 30)


static func _routes(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var trade = g.m.rules.trade
	g._h(box, "Trade routes", 18)
	var used: int = trade.used(p)
	var slots: int = trade.slots(p)
	var tip := "Play a Freight Charter from a Market or Harbour." if g.m.rules.has_v65_rules() else "Play a region card with a Market or Harbour."
	box.add_child(Bits.pips("route", used, maxi(used, slots), "%d of %d slots used. %s" % [used, slots, tip], 24))
	for r in s.trade:
		if r["owner"] == p.pid:
			box.add_child(_route(g, p, r))
	for r in s.trade:
		if r["owner"] != p.pid and r["state"] != "captured" and g.m.rules.owner_of(r["to"]) == p.pid:
			var civ: String = s.players[r["owner"]].civ
			var receipt: String = _cargo(r) if g.m.rules.has_v65_rules() else "+%d Gold a round" % r["gain"]
			var line := FM.row([_crest(civ), FM.icon_rect("trade", 24), FM.label(receipt, 14)], 5)
			box.add_child(Bits.still(line, "%s trades to your %s." % [civ, Words.land(s, r["to"])]))


static func _cargo(r: Dictionary) -> String:
	var delivery: Dictionary = r.get("delivery", {})
	var goods: Dictionary = delivery.get("goods", {})
	return "Awaiting deliveries" if goods.is_empty() else "%s for %d Gold" % [Words.goods(goods), delivery["paid"]]


static func _route(g, p: PlayerState, r: Dictionary) -> Control:
	var s: GameState = g.m.state
	var tid: String = r["to"]
	var owner: int = g.m.rules.owner_of(tid)
	var civ: String = s.players[owner].civ if owner >= 0 else g.m.rules.king.kingdom_of(tid)
	var line := FM.row([_crest(civ), FM.icon_rect("ship" if r["sea"] else "caravan", 28)], 5)
	var tip := "%s to %s" % ["Ship" if r["sea"] else "Caravan", Words.land(s, tid)]
	if r["state"] == "captured":
		var by: String = s.players[r["captor"]].civ
		tip += "\nCaptured by %s. Offer them something for it under Nations." % by
		line.add_child(FM.icon_rect("occupied", 26))
		line.add_child(_crest(by))
	else:
		var risk: Dictionary = g.m.rules.trade.danger(p, r["from"], [tid])
		var near := ""
		if r["path"].any(func(c): return risk.has(Vector2i(c[0], c[1]))):
			near = "pirates on the way" if r["sea"] else "armies on the way"
		var physical: bool = owner >= 0 and g.m.rules.has_v65_rules()
		if physical:
			line.add_child(FM.label(_cargo(r), 14))
		else:
			line.add_child(FM.icon_rect("gold", 20))
			line.add_child(Bits.figure_text("+%d" % r["pay"], 15, FM.RED if r["cut"] else FM.INK))
		line.add_child(FM.icon_rect("move" if r["state"] == "journey" else "timer", 20))
		line.add_child(Bits.figure_text(str(int(r["left"])), 15))
		if r["cut"]:
			line.add_child(FM.icon_rect("cutoff", 24))
		if near != "":
			line.add_child(FM.icon_rect("war", 24))
		var head: String = "On the road, arrives in %d" % r["left"] if r["state"] == "journey" else "Standing, %d rounds left" % r["left"]
		var terms := _cargo(r) if physical else "%d Gold a round" % r["pay"]
		if g.m.rules.has_v65_rules() and not physical:
			terms += " in charter income"
		tip += "\n%s%s · %s · %s" % [head, " · cut off" if r["cut"] else "", terms, near if near != "" else "clear"]
	Bits.still(line, tip)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var map := Bits.act("pin", "", func(): g.show_place(tid), {"tip": "Show on the map", "px": 24, "width": 34.0})
	map.name = "Show " + tid
	map.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Bits.tile(FM.row([line, map], 4), false)


static func _payments(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var list: Array = s.payments.filter(func(x): return x["to"] == p.pid or x["from"] == p.pid)
	if list.is_empty():
		return
	g._h(box, "Payments owed", 18)
	for pay in list:
		var mine: bool = pay["from"] == p.pid
		var other: int = pay["to"] if mine else pay["from"]
		var who: String = "an ally" if other < 0 else s.players[other].civ      # -1: an ally's one-off help
		var goods := Bits.goods(pay["what"], false, 20)
		goods.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		goods.custom_minimum_size.x = 100
		var line := FM.row([FM.icon_rect("down" if mine else "up", 18), _crest(who) if other >= 0 else FM.icon_rect("alliance", 28), goods,
			FM.icon_rect("timer", 20), Bits.figure_text("×%d" % pay["left"], 15)], 5)
		box.add_child(Bits.still(line, "%s %s: %s a round, %d more time%s." % ["You owe" if mine else "Owed to you by", who,
			Words.goods(pay["what"]), pay["left"], "" if pay["left"] == 1 else "s"]))


## What comes in above, what goes out below, on one scale for all the goods.
class InOut extends Control:
	var coming := 0
	var going := 0
	var most := 1

	func _init() -> void:
		custom_minimum_size = Vector2(56, 20)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func take(n: int) -> void:
		if n > 0:
			coming += n
		else:
			going -= n

	func _draw() -> void:
		var rows := [[coming, FM.GREEN, 2.0], [going, FM.RED, 11.0]]
		for r in rows:
			draw_rect(Rect2(0, r[2], size.x, 7), FM.SHADE)
			draw_rect(Rect2(0, r[2], size.x * r[0] / float(maxi(1, most)), 7), r[1])
		draw_line(Vector2(0.5, 0), Vector2(0.5, size.y), FM.INK, 1.2)
