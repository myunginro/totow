## The nations: one row each, and for the chosen one its treaties, war, offers and your spies there.
extends RefCounted

const Words := preload("res://ui/panels/words.gd")
const Offer := preload("res://ui/panels/offer.gd")
const Names := preload("res://ui/names.gd")

static var chosen := {}       # viewer pid -> the nation opened
static var armed := {}        # viewer pid -> what a second click will do ("war:2", "break:14")
static var spying := {}       # "viewer>rival" -> {"tid", "what"}


static func fill(g, box: Control, p: PlayerState) -> void:
	_home(g, box, p)
	var cols: Array = g._columns(box, [1.0, 1.7])
	var others: Array = g.m.state.players.filter(func(q): return q.pid != p.pid)
	if not chosen.has(p.pid) or chosen[p.pid] == p.pid:
		chosen[p.pid] = others[0].pid
	g._h(cols[0], "Nations", 20)
	g._line(cols[0], "Your Renown %d%s" % [p.renown, "  ·  Pariah: nobody will sign with you" if g.m.rules.dip.pariah(p.pid) else ""],
		14, FM.RED if g.m.rules.dip.pariah(p.pid) else FM.INK_SOFT, "italic")
	for q in others:
		_row(g, cols[0], p, q)
	_detail(g, cols[1], p, g.m.state.players[chosen[p.pid]])


## Matters at home: agents you host, and rebels you stirred up and may take.
static func _home(g, box: Control, p: PlayerState) -> void:
	var rules = g.m.rules
	var hosted := 0
	for q in g.m.state.players:
		if q != p:
			hosted += rules.spy.agents(q, p.pid)
	if hosted > 0:
		var why := "" if p.hand.has("C:Sweep") else "Needs a Sweep card in hand"
		if why == "":
			why = rules.check_play(p, "C:Sweep", "card", {})["why"]
		g._line(box, "You host %d foreign agent%s; whose, you don't know." % [hosted, "" if hosted == 1 else "s"], 15, FM.RED)
		Words.action(box, "Sweep", _turn(g, why), func(): g.send({"type": "play", "card": "C:Sweep", "action": "card", "arg": {}}))
	for tid in rules.claimable(p):
		var cost := int(Content.table("OPERATIONS")["annex_rebel_gold"])
		Words.action(box, "Take the rebel %s (%d Gold)" % [Words.land(g.m.state, tid), cost], _turn(g, "" if p.gold >= cost else "Not enough Gold"),
			func(): g.send({"type": "claim_rebel", "tid": tid}))


static func _turn(g, why: String) -> String:
	if not g._my_turn():
		return "Not your turn"
	return why if why != "" else g.host_busy(["play"])


static func _relation(g, p: PlayerState, q: PlayerState) -> String:
	if g.m.rules.at_war(p.pid, q.pid):
		return "at war"
	for kind in [["Defensive Alliance", "allied"], ["Non-Aggression Pact", "non-aggression pact"], ["Trade Pact", "trade pact"]]:
		if not g.m.rules.dip.treaty(p.pid, q.pid, kind[0]).is_empty():
			return kind[1]
	return "at peace"


static func _row(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var dip = g.m.rules.dip
	var war: bool = g.m.rules.at_war(p.pid, q.pid)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(FM.figure(g._emblem(q.civ), Vector2(40, 44)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pid: int = q.pid
	var name := FM.button(q.civ, func():
		chosen[p.pid] = pid
		armed.erase(p.pid)
		g.refresh(), "btn", 14)
	name.name = q.civ
	name.toggle_mode = true
	name.button_pressed = chosen[p.pid] == q.pid
	v.add_child(name)
	g._line(v, "%s  ·  %d point%s  ·  Renown %d%s" % [_relation(g, p, q), q.vp, "" if q.vp == 1 else "s", q.renown, "  ·  Pariah" if dip.pariah(q.pid) else ""],
		14, FM.RED if war else FM.INK_SOFT, "italic")
	if war:
		g._line(v, "War score: you %d, them %d" % [dip.war_score(p.pid, q.pid), dip.war_score(q.pid, p.pid)], 14, FM.RED)
	var causes: Array = []
	if dip.grievance(p.pid, q.pid):
		causes.append("you have cause against them")
	if dip.grievance(q.pid, p.pid):
		causes.append("they have cause against you")
	if not causes.is_empty():
		g._line(v, "; ".join(causes), 14, FM.SEPIA)
	h.add_child(v)
	box.add_child(h)


static func _detail(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	g._h(box, q.civ, 20)
	_dossier(g, box, p, q)
	_treaties(g, box, p, q)
	_war(g, box, p, q)
	Offer.fill(g, box, p, q)
	_intrigue(g, box, p, q)


## A button that asks once more before doing something that can't be undone.
static func _confirm(g, box: Control, p: PlayerState, key: String, text: String, why: String, cmd: Dictionary) -> void:
	var sure: bool = armed.get(p.pid, "") == key
	Words.action(box, ("Confirm: " if sure else "") + text, why, func():
		if sure:
			armed.erase(p.pid)
			g.send(cmd)
		else:
			armed[p.pid] = key
			g.refresh(), "btn_red")


static func _treaties(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	var cost := int(Content.table("DIPLOMACY")["renown"]["break"])
	for t in s.treaties:
		if not ([t["a"], t["b"]].has(p.pid) and [t["a"], t["b"]].has(q.pid)) or t["kind"] == "Peace":
			continue
		var left: int = int(t["until"]) - s.turn
		match t["kind"]:
			"Spare":
				g._line(box, "%s not to raze while this war lasts." % ("You have promised" if t["a"] == p.pid else "They have promised"), 14)
				continue
			"Embargoed":
				g._line(box, "%s an embargo on %s, %d rounds left." % ["You keep" if t["a"] == p.pid else "They keep",
					s.players[int(t["data"]["against"])].civ, maxi(0, left)], 14)
				continue
		var bond: Dictionary = t["surety"].get(p.pid, {})
		g._line(box, "%s (%s): %s" % [t["kind"], "public" if t["public"] else "secret",
			"ends at this Upkeep" if left <= 0 else "%d rounds left" % left], 15)
		var price := "Break it (%d Renown, a Broken Seal%s)" % [cost, "" if bond.is_empty() else ", forfeit " + Words.terms(s, bond)]
		_confirm(g, box, p, "break:%d" % t["id"], price, _turn(g, ""), {"type": "break", "treaty": t["id"]})
	# what others have signed in the open
	for t in s.treaties:
		if t["public"] and [t["a"], t["b"]].has(q.pid) and not [t["a"], t["b"]].has(p.pid) and t["kind"] in Content.table("DIPLOMACY")["treaties"]:
			var third: int = t["a"] if t["b"] == q.pid else t["b"]
			g._line(box, "%s with %s" % [t["kind"], s.players[third].civ], 14, FM.INK_SOFT, "italic")


static func _war(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	var dip = g.m.rules.dip
	if g.m.rules.at_war(p.pid, q.pid):
		for tid in s.occ:
			if s.occ[tid] != p.pid or g.m.rules.owner_of(tid) != q.pid:
				continue
			var why: String = dip.annex_check(p, tid)
			if why == "":
				_confirm(g, box, p, "annex:" + tid, "Annex " + Words.land(s, tid), _turn(g, ""), {"type": "annex", "tid": tid})
		return
	var costs: Dictionary = Content.table("DIPLOMACY")["renown"]
	var price: Array = []
	if dip.grievance(p.pid, q.pid):
		var held: Dictionary = s.grievances.get("%d|%d" % [p.pid, q.pid], {})
		g._line(box, "You have cause for war: %s." % held.get("why", "they are a Pariah"), 14)
		if held.get("spy", false) and not dip.pariah(q.pid):
			g._line(box, "A war over spying can't take land or Honours.", 14, FM.INK_SOFT, "italic")
	else:
		price.append("%d Renown, no cause" % costs["unjust"])
	if _relation(g, p, q) != "at peace":
		price.append("%d Renown for breaking your pacts" % costs["break"])
	var text := "Declare war" + ("" if price.is_empty() else " (%s)" % "; ".join(price))
	_confirm(g, box, p, "war:%d" % q.pid, text, _turn(g, ""), {"type": "declare", "on": q.pid})


## What a fresh Dossier on them shows.
static func _dossier(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	if int(p.dossiers.get(q.pid, -9)) < s.turn - 1:
		return
	g._h(box, "Dossier", 18)
	var cards: Array = q.hand.map(func(c): return Words.card(s, g.m.rules, c))
	g._line(box, "Hand: " + (", ".join(cards) if not cards.is_empty() else "empty"), 14)
	var ledger: Dictionary = g.m.rules.ledger(q)
	var stores: Array = []
	for k in Words.GOODS:
		var have: int = int(q.gold if k == "gold" else q.stock.get(k, 0.0))
		stores.append("%s %d (%+d)" % [Words.goods_name(k), have, ledger[k]["sure"]])
	g._line(box, "Ledger: " + ", ".join(stores), 14)
	for t in s.treaties:
		if not t["public"] and [t["a"], t["b"]].has(q.pid) and t["kind"] != "Peace":
			g._line(box, "Secret: %s with %s" % [t["kind"], s.players[t["a"] if t["b"] == q.pid else t["b"]].civ], 14)
	var sent: Array = []
	for o in s.offers:
		if o["from"] == q.pid and o["round"] == s.turn and not sent.has(s.players[o["to"]].civ):
			sent.append(s.players[o["to"]].civ)
	g._line(box, "Offers sent this round: " + (", ".join(sent) if not sent.is_empty() else "none"), 14)


# ------------------------------------------------------------------ intrigue
## The card in hand that can do this: the operation's own, else a Spymaster.
static func _card_for(p: PlayerState, op: String) -> String:
	for c in (["C:Spymaster"] if op == "" else ["C:" + op, "C:Spymaster"]):
		if p.hand.has(c):
			return c
	return ""


static func _play(g, box: Control, p: PlayerState, text: String, op: String, arg: Dictionary) -> void:
	var card := _card_for(p, op)
	var why := ""
	if card == "":
		why = "Needs a %sSpymaster card in hand" % ("" if op == "" else op + " or ")
	else:
		why = g.m.rules.check_play(p, card, "card", arg)["why"]
		text += " (%s)" % card.substr(2)
	Words.action(box, text, _turn(g, why), func(): g.send({"type": "play", "card": card, "action": "card", "arg": arg}))


static func _intrigue(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	var spy = g.m.rules.spy
	var rules: Dictionary = Content.table("OPERATIONS")
	g._h(box, "Intrigue", 18)
	g._line(box, "Your agents there: %d of %d" % [spy.agents(p, q.pid), rules["agents_max"]], 15)
	_play(g, box, p, "Place an agent", "", {"pid": q.pid})
	var key := "%d>%d" % [p.pid, q.pid]
	if not spying.has(key):
		spying[key] = {"tid": "", "what": "gold"}
	var aim: Dictionary = spying[key]
	if aim["tid"] != "" and g.m.rules.owner_of(aim["tid"]) != q.pid:
		aim["tid"] = ""
	g._line(box, "Steal what:", 14)
	Words.choices(box, Words.GOODS.map(func(k): return [k, Words.goods_name(k)]), aim["what"], func(k):
		aim["what"] = k
		g.refresh())
	var where: String = "no territory chosen" if aim["tid"] == "" else Words.land(s, aim["tid"])
	g._line(box, "Sabotage and Incite strike at: " + where, 14)
	Words.action(box, "Choose territory", "", func():
		g.pick_place("Click one of their territories", func(tid): return g.m.rules.owner_of(tid) == q.pid, func(tid):
			aim["tid"] = tid
			g._open_menu("Nations")))
	for op in rules["ops"]:
		var arg := {"pid": q.pid, "op": op}
		if op == "Steal":
			arg["what"] = aim["what"]
		if rules["ops"][op] == "territory":
			if aim["tid"] == "":
				g._line(box, "%s: choose a territory to see the odds." % op, 14, FM.INK_SOFT, "italic")
				continue
			arg["tid"] = aim["tid"]
		var odds: Dictionary = spy.odds(p, op, arg)
		g._line(box, "%s: success %d%%, quiet failure %d%%, exposed %d%%" % [op, roundi(100 * odds["success"]),
			roundi(100 * odds["quiet"]), roundi(100 * odds["exposed"])], 15)
		_play(g, box, p, "Run " + op, op, arg)
