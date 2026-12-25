## The one offer screen: what you give, what you get, a treaty and its bond, with the offers already on the table.
extends RefCounted

const Words := preload("res://ui/panels/words.gd")

static var drafts := {}       # "me>other" -> the half-written offer
static var _sent_drafts := {} # "me>other" -> what was last sent, to give back if the host turns it down


## The host refused an offer of `me`'s: put it back on the table as it was written.
static func returned(me: int, offer: Dictionary) -> void:
	var key := "%d>%d" % [me, int(offer.get("to", -1))]
	if _sent_drafts.has(key) and not drafts.has(key):
		drafts[key] = _sent_drafts[key]


static func _draft(me: int, other: int) -> Dictionary:
	var key := "%d>%d" % [me, other]
	if not drafts.has(key):
		drafts[key] = {"give": {}, "get": {}, "treaty": "", "rounds": 0, "public": true, "against": -1,
			"bond_from": {}, "bond_to": {}, "counter": 0}
	return drafts[key]


static func _clean(t: Dictionary) -> Dictionary:
	var out := {}
	for k in t:
		if k in Words.GOODS and int(t[k]) <= 0:
			continue
		if k == "cede" and t[k].is_empty():
			continue
		if k == "spare" and not t[k]:
			continue
		out[k] = t[k]
	# rounds mean nothing without goods to spread over them
	if out.has("rounds") and (int(out["rounds"]) <= 0 or not Words.GOODS.any(func(g): return out.has(g))):
		out.erase("rounds")
	return out


## The draft as the offer the rules read.
static func build(me: int, other: int) -> Dictionary:
	var d := _draft(me, other)
	var o := {"from": me, "to": other, "give": _clean(d["give"]), "get": _clean(d["get"]), "treaty": {}, "surety": {}}
	if d["treaty"] != "":
		o["treaty"] = {"kind": d["treaty"], "rounds": d["rounds"], "public": d["public"]}
		if d["treaty"] == "Embargo":
			o["treaty"]["against"] = d["against"]
		if d["treaty"] != "Peace":
			for side in [["from", "bond_from"], ["to", "bond_to"]]:
				var bond := _clean(d[side[1]])
				if not bond.is_empty():
					o["surety"][side[0]] = bond
	return o


static func fill(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	_incoming(g, box, p, q)
	_sent(g, box, p, q)
	_compose(g, box, p, q)


static func _incoming(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	for o in s.offers:
		if o["from"] != q.pid or o["to"] != p.pid or o["state"] != "open":
			continue
		g._h(box, "Their offer", 18)
		g._line(box, "They give: " + Words.terms(s, o["give"]))
		g._line(box, "They ask: " + Words.terms(s, o["get"]))
		if not o["treaty"].is_empty():
			var open: bool = o["treaty"].get("public", true)
			g._line(box, "Treaty: %s (%s)%s" % [o["treaty"]["kind"], "public" if open else "secret",
				" against " + s.players[int(o["treaty"]["against"])].civ if o["treaty"]["kind"] == "Embargo" else ""])
		for side in [["from", "Their bond"], ["to", "Your bond"]]:
			if not o["surety"].get(side[0], {}).is_empty():
				g._line(box, "%s: %s" % [side[1], Words.terms(s, o["surety"][side[0]])])
		var id: int = o["id"]
		var turn: String = g.host_busy(["answer"]) if g._my_turn() else "Not your turn"
		var row := HBoxContainer.new()
		box.add_child(row)
		var why: String = g.m.rules.dip.check(o, true)
		Words.action(row, "Accept", turn if turn != "" else why, func(): g.send({"type": "answer", "id": id, "yes": true}))
		Words.action(row, "Refuse", turn, func(): g.send({"type": "answer", "id": id, "yes": false}), "btn_red")
		if not o.get("counter", false):
			Words.action(row, "Counter", turn, func(): _start_counter(g, p.pid, q.pid, o))


## A counter starts from their offer seen from this side.
static func _start_counter(g, me: int, other: int, o: Dictionary) -> void:
	var d := _draft(me, other)
	var spec: Dictionary = o["treaty"]
	d["give"] = o["get"].duplicate(true)
	d["get"] = o["give"].duplicate(true)
	d["treaty"] = spec.get("kind", "")
	d["rounds"] = int(spec.get("rounds", 0))
	d["public"] = spec.get("public", true)
	d["against"] = int(spec.get("against", -1))
	d["bond_from"] = o["surety"].get("to", {}).duplicate(true)
	d["bond_to"] = o["surety"].get("from", {}).duplicate(true)
	d["counter"] = o["id"]
	g.refresh()


static func _sent(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	if g.online != null and g.online.c.waiting.any(func(o): return (o["kind"] == "offer" and o["args"]["offer"].get("to") == q.pid) \
			or (o["kind"] == "answer" and o["args"].get("counter", {}).get("to") == q.pid)):
		g._line(box, "Your offer is on its way…", 14, FM.INK_SOFT, "italic")
	for o in s.offers:
		if o["from"] != p.pid or o["to"] != q.pid:
			continue
		var state: String = {"open": "waiting for an answer", "accepted": "accepted", "countered": "answered with a counter-offer",
			"refused": "refused"}[o["state"]]
		if o.has("why"):
			state += ": " + String(o["why"])
		g._line(box, "Your offer (you give %s; you get %s): %s" % [Words.terms(s, o["give"]), Words.terms(s, o["get"]), state],
			14, FM.INK_SOFT, "italic")


static func _compose(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	var dip = g.m.rules.dip
	var d := _draft(p.pid, q.pid)
	g._h(box, "Counter-offer" if d["counter"] > 0 else "Make an offer", 18)
	_treaties(g, box, p, q, d)
	var sides: Array = g._columns(box, [1.0, 1.0])
	_side(g, sides[0], p, q, d, true)
	_side(g, sides[1], p, q, d, false)
	if d["treaty"] != "" and d["treaty"] != "Peace":
		var bonds: Array = g._columns(box, [1.0, 1.0])
		_bond(g, bonds[0], p, d, "bond_from", "Your bond, paid if you break it")
		_bond(g, bonds[1], q, d, "bond_to", "Their bond, paid if they break it")
	var offer := build(p.pid, q.pid)
	var why: String = dip.check(offer)
	if not g._my_turn():
		why = "Not your turn"
	elif g.host_busy(["offer", "answer"]) != "":
		why = g.host_busy(["offer", "answer"])
	var id: int = d["counter"]
	Words.action(box, "Send counter-offer" if id > 0 else "Send offer", why, func():
		var cmd: Dictionary = {"type": "answer", "id": id, "yes": false, "counter": offer} if id > 0 else {"type": "offer", "offer": offer}
		var key := "%d>%d" % [p.pid, q.pid]
		_sent_drafts[key] = d.duplicate(true)
		drafts.erase(key)
		g.send(cmd))
	Words.action(box, "Start over", "", func():
		drafts.erase("%d>%d" % [p.pid, q.pid])
		g.refresh())


## The treaties that could be signed with them now.
static func _treaties(g, box: Control, p: PlayerState, q: PlayerState, d: Dictionary) -> void:
	var s: GameState = g.m.state
	var dip = g.m.rules.dip
	var thirds: Array = s.players.filter(func(x): return x.pid != p.pid and x.pid != q.pid)
	var options: Array = [["", "No treaty"]]
	for kind in Content.table("DIPLOMACY")["treaties"]:
		var probe := {"from": p.pid, "to": q.pid, "treaty": {"kind": kind, "against": thirds[0].pid if not thirds.is_empty() else -1}}
		if dip.check(probe) == "":
			options.append([kind, kind])
	if not options.any(func(o): return o[0] == d["treaty"]):
		d["treaty"] = ""
	Words.choices(box, options, d["treaty"], func(kind):
		d["treaty"] = kind
		d["rounds"] = int(Content.table("DIPLOMACY")["treaties"].get(kind, {}).get("rounds", 0))
		if kind == "Embargo" and d["against"] < 0:
			d["against"] = thirds[0].pid
		g.refresh())
	if d["treaty"] == "" or d["treaty"] == "Peace":
		return
	if d["treaty"] == "Embargo":
		g._line(box, "Against:", 14)
		Words.choices(box, thirds.map(func(x): return [x.pid, x.civ]), d["against"], func(pid):
			d["against"] = pid
			g.refresh())
	box.add_child(Words.stepper("Rounds", d["rounds"], 1, 12, func(n):
		d["rounds"] = n
		g.refresh()))
	Words.choices(box, [[true, "Public"], [false, "Secret"]], d["public"], func(open):
		d["public"] = open
		g.refresh())


## Would the rules let this one term stand on its own side?
static func _valid(g, p: PlayerState, q: PlayerState, d: Dictionary, give: bool, term: Dictionary) -> bool:
	var probe := {"from": p.pid, "to": q.pid, "give" if give else "get": term}
	if d["treaty"] == "Peace":
		probe["treaty"] = {"kind": "Peace"}
	return g.m.rules.dip.check(probe) == ""


static func _side(g, box: Control, p: PlayerState, q: PlayerState, d: Dictionary, give: bool) -> void:
	var s: GameState = g.m.state
	var t: Dictionary = d["give" if give else "get"]
	var giver: PlayerState = p if give else q
	var taker: PlayerState = q if give else p
	g._line(box, "You give" if give else "You get", 17, FM.INK, "strong")
	for k in Words.GOODS:
		# their stores are hidden, so what you ask has no ceiling to read them by
		var high: int = int(p.gold if k == "gold" else p.stock.get(k, 0.0)) if give and int(t.get("rounds", 0)) == 0 else 99
		box.add_child(Words.stepper(Words.goods_name(k), int(t.get(k, 0)), 0, high, func(n):
			t[k] = n
			g.refresh()))
	if Words.GOODS.any(func(k): return int(t.get(k, 0)) > 0):
		box.add_child(Words.stepper("Over rounds", int(t.get("rounds", 0)), 0, 8, func(n):
			t["rounds"] = n
			g.refresh()))
	_land(g, box, p, q, d, t, giver)
	_disputes(g, box, p, q, d, give, t)
	_one_off(g, box, p, q, d, give, t, giver, taker)


## Land is chosen on the map; only what could be ceded can be clicked.
static func _land(g, box: Control, p: PlayerState, q: PlayerState, d: Dictionary, t: Dictionary, giver: PlayerState) -> void:
	var s: GameState = g.m.state
	for tid in t.get("cede", []):
		Words.action(box, "Remove " + Words.land(s, tid), "", func():
			t["cede"].erase(tid)
			g.refresh())
	var side := giver == p
	var allowed := func(tid: String) -> bool: return g.m.rules.owner_of(tid) == giver.pid and not t.get("cede", []).has(tid) and _valid(g, p, q, d, side, {"cede": [tid]})
	if not g.m.rules.territories_of(giver.pid).any(allowed):
		return
	Words.action(box, "Add land you give" if giver == p else "Add land you want", "", func():
		g.pick_place("Click the territory to be ceded", allowed, func(tid):
			if not t.has("cede"):
				t["cede"] = []
			t["cede"].append(tid)
			g._open_menu("Nations")))


static func _disputes(g, box: Control, p: PlayerState, q: PlayerState, d: Dictionary, give: bool, t: Dictionary) -> void:
	var s: GameState = g.m.state
	if g.m.rules.settle == null:
		return
	for x in g.m.rules.settle.disputes():
		var tid: String = x["tid"]
		if not _valid(g, p, q, d, give, {"settle": tid}):
			continue
		_toggle(g, box, t, "settle", tid, ("Yield" if give else "Claim") + " the border at " + Words.land(s, tid))


static func _toggle(g, box: Control, t: Dictionary, key: String, value: Variant, text: String) -> void:
	var on: bool = t.has(key) and t[key] == value
	var b := FM.button(("✓ " if on else "") + text, func():
		if on:
			t.erase(key)
		else:
			t[key] = value
		g.refresh(), "btn", 13)
	b.name = text
	b.toggle_mode = true
	b.button_pressed = on
	box.add_child(b)


static func _one_off(g, box: Control, p: PlayerState, q: PlayerState, d: Dictionary, give: bool, t: Dictionary,
		giver: PlayerState, taker: PlayerState) -> void:
	var s: GameState = g.m.state
	for r in s.trade:
		if r["state"] == "captured" and _valid(g, p, q, d, give, {"merchant": r["id"]}):
			_toggle(g, box, t, "merchant", r["id"], "%s captured merchant (%s)" % ["Return the" if give else "Ask for your",
				Words.land(s, r["to"])])
	# you can pass on what you know; what they know is not yours to see
	if give:
		for pid in p.dossiers:
			if _valid(g, p, q, d, true, {"dossier": pid}):
				_toggle(g, box, t, "dossier", pid, "Share the Dossier on " + s.players[pid].civ)
	if d["treaty"] == "Peace":
		for term in [["honours", "Honours: 2 points (war score 4)"], ["reparations", "Reparations (war score 3)"]]:
			if _valid(g, p, q, d, give, {term[0]: 1}):
				_toggle(g, box, t, term[0], 1, term[1])
		for x in s.players:
			if x != p and x != q and _valid(g, p, q, d, give, {"embargo": x.pid}):
				_toggle(g, box, t, "embargo", x.pid, "%s embargo %s (war score 2)" % ["You" if give else "They", x.civ])
	elif g.m.rules.at_war(p.pid, q.pid):
		_toggle(g, box, t, "spare", true, "%s not to raze" % ("You promise" if give else "They promise"))


static func _bond(g, box: Control, who: PlayerState, d: Dictionary, key: String, title: String) -> void:
	var t: Dictionary = d[key]
	g._line(box, title, 14, FM.INK_SOFT, "italic")
	for k in Words.GOODS:
		box.add_child(Words.stepper(Words.goods_name(k), int(t.get(k, 0)), 0, 99, func(n):
			t[k] = n
			g.refresh()))
