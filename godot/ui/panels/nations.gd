## The nations: the web of who stands how (ui/relations_web.gd) and, for the crest clicked, a card that slides in at its
## side: who they are, how you compare, the war, what an attack would cost, and what can be done. "Deal" turns the popup
## into the deal sheet (ui/panels/offer.gd). Pictures, bars and numbers; the sentences are in the tooltips.
extends RefCounted

const Offer := preload("res://ui/panels/offer.gd")
const Web := preload("res://ui/relations_web.gd")
const Diplomat := preload("res://ui/diplomat.gd")
const Words := preload("res://ui/panels/words.gd")
const Names := preload("res://ui/names.gd")
const Bits := preload("res://ui/bits.gd")

const CARD_W := 392.0
const TITLE_ICONS := {"Pacifist": "peace", "Peace Broker": "offer", "Merchant Prince": "caravan", "Militarist": "war",
	"Conqueror": "land", "Oathbreaker": "broken", "Tyrant": "burn"}
const WHY_ICONS := {"a battle won": "strength", "land occupied": "occupied", "a wonder occupied": "wonders",
	"armies on their soil": "men", "a harbour blockaded": "patrol", "land burned": "burn", "a development razed": "raze",
	"the stronger army": "infantry", "the richer realm": "gold", "their morale is low": "morale", "they broke a treaty": "broken",
	"spent on peace": "peace"}
const OP_ICONS := {"Dossier": "dossier", "Steal": "steal", "Sabotage": "sabotage", "Incite": "incite", "Propaganda": "secret"}
const TREATY_ICONS := {"Non-aggression": "pact", "Open Border": "alliance", "Spare": "raze", "Withdraw": "move",
	"Embargoed": "embargo", "Peace": "peace"}

static var chosen := {}       # viewer pid -> the nation on the card, or -1
static var dealing := {}      # viewer pid -> the nation on the deal sheet, or -1
static var aim := {}          # "viewer>rival" -> {"op", "tid", "what"}: the intrigue being aimed
static var keep := false      # the menu is being reopened where it was left (from the map, or the diplomat's slip)
static var _slid := ""        # the card last slid in


static func open_deal(g, pid: int) -> void:
	dealing[g.me] = pid
	chosen[g.me] = pid
	_reopen(g)


static func open_card(g, pid: int) -> void:
	dealing[g.me] = -1
	chosen[g.me] = pid
	_reopen(g)


static func _reopen(g) -> void:
	keep = true
	if g.menu == "Nations":
		g.refresh()
	else:
		g._open_menu("Nations")


static func fill(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	# a refresh leaves the last build in `box` until the frame ends: none there means the menu was just opened
	var fresh: bool = not box.get_children().any(func(c): return c.has_meta("nations"))
	if fresh and not keep:
		dealing[p.pid] = -1
		chosen[p.pid] = -1
		_slid = ""
		for o in s.offers:
			if o["state"] == "open" and o["to"] == p.pid:
				chosen[p.pid] = o["from"]
				break
	keep = false
	var at: int = chosen.get(p.pid, -1)
	if at >= s.players.size():
		at = -1
	var deal: int = dealing.get(p.pid, -1)
	if deal >= 0 and deal != p.pid and deal < s.players.size():
		var mark := Control.new()
		mark.set_meta("nations", true)
		box.add_child(mark)
		Offer.fill(g, box, p, s.players[deal], func():
			dealing[p.pid] = -1
			Offer.picking.clear()
			g.refresh())
		return
	var room := _room(g)
	var both := HBoxContainer.new()
	both.set_meta("nations", true)
	both.add_theme_constant_override("separation", 10)
	box.add_child(both)
	var web := Web.new()
	web.setup(g, p, at)
	web.custom_minimum_size.y = room
	web.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	web.picked.connect(func(pid: int):
		chosen[p.pid] = -1 if chosen.get(p.pid, -1) == pid else pid
		g.refresh())
	both.add_child(web)
	if at < 0:
		_slid = ""
		return
	var sc := ScrollContainer.new()
	sc.name = "NationCard"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(CARD_W + 10.0, room)
	both.add_child(sc)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", FM.box("panel_single", 12, 9))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	card.add_child(v)
	if at == p.pid:
		_own(g, v, p)
	else:
		_card(g, v, p, s.players[at])
	var key := "%d>%d" % [p.pid, at]
	if key != _slid:
		_slid = key
		_slide(card)


## The card comes in from the side.
static func _slide(card: Control) -> void:
	FM.Feel.ease_in(card, null)
	if FM.Feel.reduced():
		return
	card.offset_transform_enabled = true
	card.offset_transform_visual_only = true
	card.offset_transform_position = Vector2(60, 0)
	var move := func():
		var t := card.create_tween()
		t.tween_property(card, "offset_transform_position", Vector2.ZERO, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	move.call_deferred()


## The height the web and card may take before the whole popup would scroll.
static func _room(g) -> float:
	var vp: Vector2 = g.get_viewport_rect().size
	var top: float = g.head_plate.position.y + g.head_plate.size.y + 6.0
	return minf(vp.y - 120.0, vp.y - top - 10.0) - g.menu_pop.get_combined_minimum_size().y - 30.0


# ------------------------------------------------------------------ their card
static func _card(g, v: VBoxContainer, p: PlayerState, q: PlayerState) -> void:
	_head(g, v, p, q)
	_medals(g, v, q)
	_compare(g, v, p, q)
	if g.m.rules.at_war(p.pid, q.pid):
		_war(g, v, p, q)
	_ties(g, v, p, q)
	if not g.m.rules.at_war(p.pid, q.pid):
		_attack(g, v, p, q)
	_acts(g, v, p, q)
	_intrigue(g, v, p, q)
	_dossier(g, v, p, q)


static func _head(g, v: VBoxContainer, p: PlayerState, q: PlayerState) -> void:
	var h := FM.row([], 8)
	var face := ArtMap.leader(q.civ)
	if face != null:
		var pic := FM.figure(face, Vector2(78, 82))
		pic.tooltip_text = "%s\nTheir leader" % q.civ
		h.add_child(pic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name := FM.title(q.civ, 22 if q.civ.length() < 20 else 19)
	name.clip_text = true
	name.tooltip_text = q.civ
	name.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(name)
	col.add_child(FM.row([FM.figure(g._emblem(q.civ), Vector2(32, 36)), _gauge(g, q)], 7))
	h.add_child(col)
	var x := Offer._small("cross", "Close\nBack to the whole web", func():
		chosen[p.pid] = -1
		g.refresh())
	x.name = "CloseCard"
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(x)
	v.add_child(h)


static func _gauge(g, q: PlayerState) -> Control:
	var gauge := Gauge.new()
	gauge.n = q.reputation
	gauge.tint = FM.RED if g.m.rules.dip.hated(q.pid) else (FM.GOLD if q.reputation >= 7 else FM.SLATE)
	gauge.custom_minimum_size = Vector2(130, 14)
	gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var said := "Reputation\n%d of 10" % q.reputation
	if g.m.rules.dip.hated(q.pid):
		said += "\n3 or less: anyone may attack them at no cost, and their routes pay less"
	return Bits.still(FM.row([FM.icon_rect("reputation", 24), gauge, FM.label(str(q.reputation), 17, gauge.tint, "strong")], 5), said)


## The titles the world gives them, as medals.
static func _medals(g, v: VBoxContainer, q: PlayerState) -> void:
	if q.titles.is_empty():
		return
	var row := FM.row([], 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for t in q.titles:
		var d: Dictionary = Content.table("TITLES")[t]
		var one := FM.row([_medal(t, 34, true), FM.label(t, 14, FM.INK, "strong")], 5)
		row.add_child(Bits.still(one, "%s\n%s\nEarned: %s" % [t, g.m.rules.titles.effect_text(t), d["earn"]]))
	v.add_child(row)


static func _medal(title: String, px: int, held: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func():
		var mid := c.size * 0.5
		var r := px * 0.46
		if held:
			for side in [-1.0, 1.0]:
				c.draw_colored_polygon(PackedVector2Array([mid + Vector2(side * 2, 0), mid + Vector2(side * r * 1.05, r * 0.85),
					mid + Vector2(side * r * 0.55, r * 0.8), mid + Vector2(side * r * 0.3, r * 1.2)]), FM.RED)
		c.draw_circle(mid, r, FM.STRAW if held else FM.SHADE)
		c.draw_arc(mid, r, 0, TAU, 28, FM.INK, 1.4, true)
		c.draw_arc(mid, r - 3.0, 0, TAU, 28, Color(FM.INK, 0.5), 1.0, true)
		var side := px * 0.62
		c.draw_texture_rect(FM.icon(TITLE_ICONS.get(title, "honours")), Rect2(mid - Vector2.ONE * side * 0.5, Vector2.ONE * side), false,
			Color.WHITE if held else Color(1, 1, 1, 0.4)))
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return c


## Units of theirs that are in sight.
static func _men(g, pid: int) -> int:
	var n := 0
	for a in Offer._seen(g, pid):
		n += a["units"].size()
	return n


static func _people(g, pid: int) -> int:
	var n := 0
	for tid in g.m.rules.territories_of(pid):
		n += int(g.m.state.people.get(tid, 0))
	return n


static func _compare(g, v: VBoxContainer, p: PlayerState, q: PlayerState) -> void:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	v.add_child(list)
	var rules = g.m.rules
	var rows := [
		["infantry", _men(g, p.pid), _men(g, q.pid), "Army\nUnits: yours, and those of theirs you can see"],
		["land", rules.territories_of(p.pid).size(), rules.territories_of(q.pid).size(), "Land\nTerritories"],
		["people", _people(g, p.pid), _people(g, q.pid), "People"],
		["vp", p.vp, q.vp, "Points"],
	]
	var head := FM.row([FM.icon_rect("card", 1), _side_name("You", p.color, HORIZONTAL_ALIGNMENT_LEFT),
		_side_name("They", q.color, HORIZONTAL_ALIGNMENT_RIGHT)], 4)
	head.get_child(0).custom_minimum_size = Vector2(24, 0)
	head.get_child(0).modulate.a = 0.0
	list.add_child(head)
	for r in rows:
		var bar := Tug.new()
		bar.mine = r[1]
		bar.theirs = r[2]
		bar.unknown = r[0] == "infantry" and r[2] == 0
		bar.left = p.color
		bar.right = q.color
		bar.custom_minimum_size = Vector2(200, 17)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := FM.row([FM.icon_rect(r[0], 24), bar], 4)
		row.name = "cmp_" + str(r[0])
		list.add_child(Bits.still(row, str(r[3])))


static func _side_name(word: String, col: Color, side: int) -> Label:
	var l := FM.label(word, 13, col.darkened(0.35), "strong")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = side
	return l


## The war: a tug of the two war scores, and under each side what earned it.
static func _war(g, v: VBoxContainer, p: PlayerState, q: PlayerState) -> void:
	var w: Dictionary = g.m.state.wars[g.m.rules.war.war_key(p.pid, q.pid)]
	var dip = g.m.rules.dip
	var bar := Tug.new()
	bar.mine = dip.war_score(p.pid, q.pid)
	bar.theirs = dip.war_score(q.pid, p.pid)
	bar.left = FM.GREEN
	bar.right = FM.RED
	bar.full = 10
	bar.custom_minimum_size = Vector2(200, 22)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := FM.row([FM.icon_rect("war", 30), bar], 4)
	row.name = "warbar"
	v.add_child(Bits.still(row, "War score\nYou %d, them %d. It buys the terms of a peace." % [bar.mine, bar.theirs]))
	var both := FM.row([], 6)
	for side in [[p.pid, BoxContainer.ALIGNMENT_BEGIN], [q.pid, BoxContainer.ALIGNMENT_END]]:
		var flow := HFlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.alignment = side[1]
		flow.add_theme_constant_override("h_separation", 7)
		for note in w.get("why", {}).get(str(side[0]), []):
			if int(note[1]) == 0:
				continue
			var why: String = note[0]
			var icon: String = WHY_ICONS.get(why, "land" if why.begins_with("Claim") else "war")
			var one := FM.row([FM.icon_rect(icon, 20), FM.label("%+d" % note[1], 14, FM.INK, "strong")], 1)
			flow.add_child(Bits.still(one, "War score %+d\n%s" % [note[1], why.substr(0, 1).to_upper() + why.substr(1)]))
		both.add_child(flow)
	v.add_child(both)


## Treaties and routes between you, then what they have signed with others.
static func _ties(g, v: VBoxContainer, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	var chips: Array = []
	for t in s.treaties:
		if not [t["a"], t["b"]].has(q.pid) or t["kind"] == "Peace":
			continue
		var other: int = t["a"] if t["b"] == q.pid else t["b"]
		var left: int = int(t["until"]) - s.turn
		var items: Array = [FM.icon_rect(TREATY_ICONS.get(t["kind"], "offer"), 26)]
		var said := "%s\n" % t["kind"]
		if other != p.pid:
			items.append(FM.figure(g._emblem(s.players[other].civ), Vector2(22, 26)))
			said += "Between them and %s" % s.players[other].civ
		else:
			var givers: Array = t["data"].get("giver", []) if t["data"].get("giver", []) is Array else [t["data"]["giver"]]
			said += "Given by " + ("both of you" if givers.size() > 1 else ("you" if givers.has(p.pid) else "them"))
		if t["kind"] != "Spare":
			items.append(FM.label(str(maxi(0, left)), 15, FM.INK, "strong"))
			said += ", %d rounds left" % maxi(0, left)
		var chip := Bits.chip(items, said, FM.SKY.lightened(0.5) if other == p.pid else Color.WHITE)
		chip.name = "treaty " + str(t["kind"])
		chips.append(chip)
	var routes: int = g.m.rules.dip._routes_between(p.pid, q.pid)
	if routes > 0:
		chips.append(Bits.chip([FM.icon_rect("caravan", 26), FM.label(str(routes), 15, FM.INK, "strong")], "Trade\nRoutes between you"))
	for w in s.wars.values():
		if w["b"] is int and [w["a"], w["b"]].has(q.pid) and not [w["a"], w["b"]].has(p.pid):
			var other: int = w["a"] if w["b"] == q.pid else w["b"]
			chips.append(Bits.chip([FM.icon_rect("war", 26), FM.figure(g._emblem(s.players[other].civ), Vector2(22, 26))],
				"Hostile\nThey and %s" % s.players[other].civ))
	for side in [[p.pid, q.pid, "You hold a Grievance against them"], [q.pid, p.pid, "They hold a Grievance against you"]]:
		if g.m.rules.dip.grievance(side[0], side[1]):
			var held: Dictionary = s.grievances["%d|%d" % [side[0], side[1]]]
			var who := FM.figure(g._emblem(s.players[side[0]].civ), Vector2(22, 26))
			var left: int = g.m.rules.dip.grievance_left(side[0], side[1])
			chips.append(Bits.chip([FM.icon_rect("short", 24), who, FM.label(str(left), 15, FM.INK, "strong")],
				"Cause for war\n%s: %s. It fades in %d rounds" % [side[2], held.get("why", ""), left]))
	if not chips.is_empty():
		var flow := Bits.flow(chips, 5)
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
		v.add_child(flow)


## What turning on them would cost, in icons.
static func _attack(g, v: VBoxContainer, p: PlayerState, q: PlayerState) -> void:
	var cost: Dictionary = g.m.rules.dip.attack_cost(p.pid, q.pid)
	var items: Array = [FM.icon_rect("war", 26), FM.label("Attack:", 14, FM.INK_SOFT, "italic")]
	var said: Array = ["If you attack them"]
	if int(cost["reputation"]) < 0:
		items.append(Bits.count("reputation", "−%d" % -int(cost["reputation"]), "", FM.RED, 24))
		said.append("Reputation %d" % cost["reputation"])
	if not cost["regions"].is_empty():
		items.append(Bits.count("morale", "−1 ×%d" % cost["regions"].size(), "", FM.RED, 24))
		said.append("Morale −1 in " + ", ".join(cost["regions"].map(func(r): return Names.place(r))))
	if not cost["breaks"].is_empty():
		items.append(FM.icon_rect("broken", 24))
		said.append("Breaks your Non-aggression with them")
	var free: bool = int(cost["reputation"]) == 0 and cost["regions"].is_empty() and cost["breaks"].is_empty()
	if cost["cause"] != "" or free:
		items.append(FM.row([FM.icon_rect("tick_on", 22), FM.label("cause" if cost["cause"] != "" else "free", 14, FM.GREEN, "strong")], 2))
		said.append("You have a cause: %s" % cost["cause"] if cost["cause"] != "" else "Nothing: their reputation is too low")
	var row := FM.row(items, 8)
	row.name = "attack"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Bits.still(row, "\n".join(said)))


static func _acts(g, v: VBoxContainer, p: PlayerState, q: PlayerState) -> void:
	var dip = g.m.rules.dip
	var o: Dictionary = dip.open_offer(p.pid, q.pid)
	var theirs: bool = o.get("to", -1) == p.pid
	var why: String = dip.can_deal(p.pid, q.pid)
	var pid: int = q.pid
	var deal := Bits.act("offer", "Answer" if theirs else ("Waiting" if not o.is_empty() else "Deal"), func(): open_deal(g, pid),
		{"why": why, "tip": "Answer\nTheir offer waits for you" if theirs else "Deal\nWrite them an offer", "px": 36, "width": 100.0, "chosen": theirs})
	deal.name = "Deal"
	var home: String = g.m.rules.capital_territory(q)
	var map := Bits.act("pin", "Map", func(): g.show_place(home), {"why": "" if home != "" else "They hold no land",
		"tip": "Show on the map\nTheir capital", "px": 36, "width": 100.0})
	map.name = "Map"
	var row := FM.row([deal, map], 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)


# ------------------------------------------------------------------ intrigue
## The intrigue cards in hand: op -> card.
static func _cards(p: PlayerState) -> Dictionary:
	var out := {}
	for c in p.hand:
		if c.begins_with("C:"):
			var op: String = Content.table("CARDS4").get(c.substr(2), {}).get("effect", {}).get("op", "")
			if op != "":
				out[op] = c
	return out


static func _why(g, p: PlayerState, card: String, arg: Dictionary) -> String:
	if not g._my_turn():
		return "Not your turn"
	var why: String = g.m.rules.check_play(p, card, "card", arg)["why"]
	return why if why != "" else g.host_busy(["play"])


static func _intrigue(g, v: VBoxContainer, p: PlayerState, q: PlayerState) -> void:
	var cards := _cards(p)
	if cards.is_empty():
		return
	var spy = g.m.rules.spy
	var key := "%d>%d" % [p.pid, q.pid]
	if not aim.has(key):
		aim[key] = {"op": "", "tid": "", "what": "gold"}
	var a: Dictionary = aim[key]
	if a["tid"] != "" and g.m.rules.owner_of(a["tid"]) != q.pid:
		a["tid"] = ""
	var row := FM.row([], 5)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for op in Content.table("OPERATIONS")["ops"]:
		if not cards.has(op):
			continue
		var card: String = cards[op]
		var territory: bool = Content.table("OPERATIONS")["ops"][op] == "territory"
		var direct: bool = not territory and op != "Steal"
		var arg := {"pid": q.pid}
		var d := {"px": 30, "width": 70.0, "cost": g.m.rules.card_cost(p, card, "card"), "tip": "%s\n%s" % [op, g._card_body(card)]}
		var run: Callable
		if direct:
			d["why"] = _why(g, p, card, arg)
			d["sure"] = true
			d["tip"] += "\n%d%% success; failing, you are found out" % spy.odds(p, op, arg)
			var cmd := {"type": "play", "card": card, "action": "card", "arg": arg}
			run = func(): g.send(cmd)
		else:
			d["chosen"] = a["op"] == op
			run = func():
				a["op"] = "" if a["op"] == op else op
				g.refresh()
		var b := Bits.act(OP_ICONS[op], op, run, d)
		b.name = "Run " + op
		if direct:
			g.foresee_cmd(b, {"type": "play", "card": card, "action": "card", "arg": arg})
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		col.add_child(b)
		var pct := FM.label("%d%%" % spy.odds(p, op, arg), 13, FM.INK_SOFT, "strong")
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(pct)
		row.add_child(col)
	var op: String = a["op"]
	if op == "" or not cards.has(op) or (op != "Steal" and Content.table("OPERATIONS")["ops"][op] != "territory"):
		return
	var card: String = cards[op]
	var arg := {"pid": q.pid}
	var line := FM.row([], 8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(line)
	if op == "Steal":
		arg["what"] = a["what"]
		var goods: Array = Content.table("DIPLOMACY")["goods"].map(func(k): return [k, Bits.Box.GOODS.get(k, k), Words.goods_name(k)])
		var picks: HFlowContainer = Bits.pick(goods, a["what"], func(k):
			a["what"] = k
			g.refresh(), 20)
		picks.custom_minimum_size.x = 5 * 34 + 4 * 4
		picks.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for b in picks.get_children():
			b.name = "steal " + b.name
		line.add_child(picks)
	else:
		arg["tid"] = a["tid"]
		line.add_child(_target(g, q, a))
	var why := "Choose a territory" if op != "Steal" and a["tid"] == "" else _why(g, p, card, arg)
	var chance: int = spy.odds(p, op, arg)
	var cmd := {"type": "play", "card": card, "action": "card", "arg": arg}
	var run := Bits.act(OP_ICONS[op], "Run", func(): g.send(cmd), {"why": why, "tip": "Run %s\n%d%% success; failing, you are found out" % [op, chance],
		"sure": true, "px": 22, "width": 56.0})
	run.name = "Run it"
	if why == "":
		g.foresee_cmd(run, cmd)
	line.add_child(run)
	var bar := Bits.odds(chance / 100.0, 0.0, 1.0 - chance / 100.0, Vector2(200, 15))
	bar.tooltip_text = "Odds\n%d%% success\n%d%% found out" % [chance, 100 - chance]
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(bar)


## The territory Sabotage and Incite strike at, chosen on the map.
static func _target(g, q: PlayerState, a: Dictionary) -> Control:
	var s: GameState = g.m.state
	var tid: String = a["tid"]
	var b := Bits.act("pin", "Choose" if tid == "" else Names.territory(s, tid), func():
		g.pick_place("Click one of their territories", func(t): return g.m.rules.owner_of(t) == q.pid, func(t):
			a["tid"] = t
			keep = true
			g._open_menu("Nations")), {"tip": "Target\n" + ("Choose it on the map" if tid == "" else Words.land(s, tid)), "px": 22, "width": 90.0})
	b.name = "Choose territory"
	return b


## What a fresh Dossier on them shows: their hand and stores.
static func _dossier(g, v: VBoxContainer, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	if int(p.dossiers.get(q.pid, -9)) < s.turn - 1:
		return
	var held: Array = q.hand.map(func(c): return Words.card(s, g.m.rules, c))
	var row := FM.row([FM.icon_rect("dossier", 24), Bits.count("card", str(held.size()), "Their hand\n" + (", ".join(held) if not held.is_empty() else "Empty"), FM.INK, 22)], 8)
	for k in Content.table("DIPLOMACY")["goods"]:
		var have := int(q.gold if k == "gold" else q.stock.get(k, 0.0))
		row.add_child(Bits.count(Bits.Box.GOODS.get(k, k), str(have), "%s\nIn their store" % Words.goods_name(k), FM.INK, 22))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.name = "dossier"
	v.add_child(row)


# ------------------------------------------------------------------ your own card
static func _own(g, v: VBoxContainer, p: PlayerState) -> void:
	var h := FM.row([], 8)
	var face := ArtMap.leader(p.civ)
	if face != null:
		h.add_child(FM.figure(face, Vector2(78, 82)))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var name := FM.title(p.civ, 22 if p.civ.length() < 20 else 19)
	name.clip_text = true
	col.add_child(name)
	col.add_child(FM.row([FM.figure(g._emblem(p.civ), Vector2(32, 36)), _gauge(g, p)], 7))
	h.add_child(col)
	var x := Offer._small("cross", "Close\nBack to the whole web", func():
		chosen[p.pid] = -1
		g.refresh())
	x.name = "CloseCard"
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(x)
	v.add_child(h)
	v.add_child(FM.rule())
	# every title, held ones in gold, with how far you are
	for t in g.m.rules.titles.view(p):
		var row := FM.row([_medal(t["name"], 32, t["held"]), FM.label(t["name"], 14, FM.INK if t["held"] else FM.INK_SOFT, "strong")], 6)
		row.get_child(1).custom_minimum_size.x = 118
		var bar := FM.meter(t["progress"], t["need"], FM.GOLD if t["held"] else FM.SLATE, Vector2(120, 11))
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		var n := FM.label("%d/%d" % [t["progress"], t["need"]], 13, FM.INK_SOFT, "strong")
		n.custom_minimum_size.x = 30
		row.add_child(n)
		row.name = "title " + str(t["name"])
		v.add_child(Bits.still(row, "%s\n%s\nEarned: %s" % [t["name"], t["text"], t["earn"]]))


# ------------------------------------------------------------------ bars
## Reputation in ten parts.
class Gauge extends Control:
	var n := 0
	var tint := Color.WHITE

	func _draw() -> void:
		var w := size.x / 10.0
		for i in 10:
			var r := Rect2(i * w + 1, 1, w - 2, size.y - 2)
			draw_rect(r, tint if i < n else FM.SHADE)
			draw_rect(r, Color(FM.INK, 0.7), false, 1.0)


## Yours against theirs: each number at its end, the bar split by their shares (or, with `full`, grown from the middle).
class Tug extends Control:
	var mine := 0
	var theirs := 0
	var left := Color.WHITE
	var right := Color.WHITE
	var full := 0
	var unknown := false       # theirs can't be seen

	func _draw() -> void:
		var f := FM.font("strong")
		var pad := 28.0
		var wide := size.x - pad * 2.0
		var h := size.y - 4.0
		var mid := pad + wide * 0.5
		draw_rect(Rect2(pad, 2, wide, h), FM.SHADE)
		var a := 0.0
		var b := 0.0
		if full > 0:
			var top := float(maxi(full, maxi(mine, theirs)))
			a = wide * 0.5 * mine / top
			b = wide * 0.5 * theirs / top
			draw_rect(Rect2(mid - a, 2, a, h), Color(left, 0.85))
			draw_rect(Rect2(mid, 2, b, h), Color(right, 0.85))
		elif unknown:
			a = wide * 0.5
			draw_rect(Rect2(pad, 2, a, h), Color(left.lightened(0.15), 0.9))
			for x in range(int(mid) + 4, int(pad + wide) - int(h), 9):
				draw_line(Vector2(x, 2 + h), Vector2(x + h, 2), Color(FM.INK, 0.25), 1.2)
		elif mine + theirs > 0:
			a = wide * mine / (mine + theirs)
			draw_rect(Rect2(pad, 2, a, h), Color(left.lightened(0.15), 0.9))
			draw_rect(Rect2(pad + a, 2, wide - a, h), Color(right.lightened(0.15), 0.9))
			draw_line(Vector2(pad + a, 2), Vector2(pad + a, 2 + h), FM.INK, 2.0)
		FM.Ink.poly(get_canvas_item(), PackedVector2Array([Vector2(pad, 2), Vector2(pad + wide, 1.6), Vector2(pad + wide - 0.3, 2 + h),
			Vector2(pad + 0.4, 2.4 + h), Vector2(pad, 2)]), FM.INK, 1.1)
		draw_line(Vector2(mid, 0), Vector2(mid, size.y), Color(FM.INK, 1.0 if full > 0 else 0.45), 1.4)
		var base := size.y * 0.5 + 5.0
		draw_string(f, Vector2(0, base), str(mine), HORIZONTAL_ALIGNMENT_RIGHT, pad - 4, 14, FM.INK)
		draw_string(f, Vector2(pad + wide + 4, base), "?" if unknown else str(theirs), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, FM.INK)
