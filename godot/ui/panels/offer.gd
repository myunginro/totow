## The deal sheet: two trays, yours and theirs, two slots each, and under each a palette of terms (click or drag).
## Amounts by steppers, land on small maps, the war score a peace costs as pips, the threat as a red seal. Below, your
## diplomat and what your estates and regions feel. Their offer to you is the same sheet, to read, with Yes and No.
extends RefCounted

const Bits := preload("res://ui/bits.gd")
const Names := preload("res://ui/names.gd")
const Words := preload("res://ui/panels/words.gd")
const Diplomat := preload("res://ui/diplomat.gd")
const RegionMap := preload("res://ui/region_map.gd")
const Alerts := preload("res://ui/alerts.gd")

const SLOT := Vector2(236, 132)

static var drafts := {}        # "me>other" -> {"give": [terms], "get": [terms], "threat"}
static var picking := {}       # "me>other" -> {"kind", "give": the side it adds to}, while something is being chosen
static var _sent_drafts := {}  # "me>other" -> what was last sent, to give back if the host turns it down


## The host refused an offer of `me`'s: put it back on the table as it was written.
static func returned(me: int, offer: Dictionary) -> void:
	var key := "%d>%d" % [me, int(offer.get("to", -1))]
	if _sent_drafts.has(key) and not drafts.has(key):
		drafts[key] = _sent_drafts[key]


static func _draft(me: int, other: int) -> Dictionary:
	var key := "%d>%d" % [me, other]
	if not drafts.has(key):
		drafts[key] = {"give": [], "get": [], "threat": ""}
	return drafts[key]


## The draft as the offer the rules read.
static func build(me: int, other: int) -> Dictionary:
	var d := _draft(me, other)
	return {"from": me, "to": other, "give": d["give"].duplicate(true), "get": d["get"].duplicate(true),
		"threat": d["threat"] if not d["get"].is_empty() else ""}


## Does this pair's sheet show their offer (to answer) or mine (waiting)?
static func _open_one(g, me: int, other: int) -> Dictionary:
	return g.m.rules.dip.open_offer(me, other)


static func fill(g, box: Control, p: PlayerState, q: PlayerState, back: Callable) -> void:
	var o := _open_one(g, p.pid, q.pid)
	var theirs: bool = not o.is_empty() and o["to"] == p.pid
	var waiting: bool = not o.is_empty() and o["from"] == p.pid
	var sending: bool = g.online != null and g.online.c.waiting.any(func(x): return x["kind"] == "offer" and x["args"]["offer"].get("to") == q.pid)
	box.add_child(_head(g, p, q, back))
	var key := "%d>%d" % [p.pid, q.pid]
	var read: bool = theirs or waiting
	if read:
		picking.erase(key)
	var shown: Dictionary = _draft(p.pid, q.pid)
	if theirs:
		shown = {"give": o["get"], "get": o["give"], "threat": o["threat"]}
	elif waiting:
		shown = o
	var trays := HBoxContainer.new()
	trays.add_theme_constant_override("separation", 6)
	trays.add_child(_tray(g, p, q, shown, true, read))
	trays.add_child(_middle(g, p, q, shown, theirs, read))
	trays.add_child(_tray(g, p, q, shown, false, read))
	box.add_child(trays)
	if picking.has(key):
		box.add_child(_picker(g, p, q, picking[key]))
		return
	box.add_child(_foot(g, p, q, o, theirs, waiting, sending))


static func _head(g, p: PlayerState, q: PlayerState, back: Callable) -> Control:
	var b := FM.button("Nations", back, "btn", 15)
	b.name = "Back"
	b.icon = FM.icon("tri_left")
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 16)
	b.custom_minimum_size = Vector2(124, 34)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = "Back\nTo the web of nations"
	var name := FM.title(q.civ, 24)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rep := Bits.count("reputation", str(q.reputation), "Reputation\nTheirs", FM.RED if g.m.rules.dip.hated(q.pid) else FM.INK, 26)
	rep.custom_minimum_size.x = 110
	var row := FM.row([b, name, rep], 10)
	return row


## One side: the giver's crest, two slots, and the palette of what could go in.
static func _tray(g, p: PlayerState, q: PlayerState, d: Dictionary, give: bool, read: bool) -> PanelContainer:
	var giver: PlayerState = p if give else q
	var taker: PlayerState = q if give else p
	var side := "give" if give else "get"
	var terms: Array = d[side]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	var head := FM.row([FM.figure(g._emblem(giver.civ), Vector2(30, 34)), FM.title("You give" if give else "You get", 19)], 6)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Bits.still(head, "%s\nFrom %s to %s" % ["You give" if give else "You get", giver.civ, taker.civ]))
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 5)
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	var most := int(Content.table("DIPLOMACY")["terms_max"])
	for i in most:
		slots.add_child(_slot(g, p, q, d, give, i, read))
	v.add_child(slots)
	var pc := Bits.tile(v)
	pc.name = "tray_" + side
	if read:
		return pc
	if not picking.has("%d>%d" % [p.pid, q.pid]):
		v.add_child(_palette(g, p, q, d, give))
	var can := func(_at: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("term") and _offered(g, p, q, d, give).any(func(x): return x[0] == data["term"])
	var drop := func(_at: Vector2, data: Variant) -> void:
		_add(g, p, q, d, give, data["term"])
	for c in [pc] + slots.get_children():
		c.set_drag_forwarding(Callable(), can, drop)
	return pc


## The terms that could go on this side now: [[key, icon, word, tip]]. Goods are "goods:Grain" and so on.
static func _offered(g, p: PlayerState, q: PlayerState, d: Dictionary, give: bool) -> Array:
	var s: GameState = g.m.state
	var dip = g.m.rules.dip
	var giver: PlayerState = p if give else q
	var taker: PlayerState = q if give else p
	var war: bool = g.m.rules.at_war(p.pid, q.pid)
	var countdown: bool = s.stats.has("countdown_from")
	var ending: bool = (d["give"] + d["get"]).any(func(x): return x["t"] == "end_war")
	var out: Array = []
	if not countdown:
		for good in Content.table("DIPLOMACY")["goods"]:
			var tip := "%s\n%s" % [Words.goods_name(good), "Paid now, or each round for some rounds"]
			if give:
				tip += ". You have %d" % int(p.gold if good == "gold" else p.stock.get(good, 0.0))
			out.append(["goods:" + good, Bits.Box.GOODS.get(good, good), Words.goods_name(good), tip])
	var extra: Array = []
	if war:
		extra.append(["end_war", "End War\nStop being Hostile, with any peace terms the war score allows"])
	if not war or ending:
		extra.append(["nap", "Non-aggression\n%s no hostile act against %s" % ["You commit" if give else "They commit", q.civ if give else "you"]])
	if not countdown:
		if not war or ending:
			extra.append(["border", "Open Border\n%s armies may pass, and sight is shared" % ("Their" if give else "Your")])
		if g.m.rules.territories_of(giver.pid).any(func(t): return s.TTYPE.get(t, "") != "Capital"):
			extra.append(["land", "Territory\nNever a capital; land given this way never scores Conquest"])
		if dip.grievance(giver.pid, taker.pid):
			extra.append(["forgive", "Forgive a Grievance\n%s theirs against %s" % ["You drop yours" if give else "They drop", "them" if give else "you"]])
		extra.append(["withdraw", "Withdraw from a region\n%s armies leave it and stay out 2 rounds" % ("Your" if give else "Their")])
		if war:
			extra.append(["spare", "Spare developments\n%s not to raze" % ("You promise" if give else "They promise")])
		if _captives(g, giver.pid, taker.pid).size() > 0:
			extra.append(["merchant", "Captured merchant\nReturned to its owner"])
	for e in extra:
		out.append([e[0], Diplomat.TERMS[e[0]][0], Diplomat.TERMS[e[0]][1], e[1]])
	return out


static func _captives(g, captor: int, owner: int) -> Array:
	return g.m.state.trade.filter(func(r): return r["state"] == "captured" and r["owner"] == owner and r.get("captor", -1) == captor)


static func _full(d: Dictionary, give: bool) -> bool:
	return d["give" if give else "get"].size() >= int(Content.table("DIPLOMACY")["terms_max"])


static func _index(terms: Array, key: String) -> int:
	for i in terms.size():
		var t: Dictionary = terms[i]
		if t["t"] == key or (t["t"] == "goods" and key == "goods:" + str(t.get("good", ""))):
			return i
	return -1


## A term asked for from the palette.
static func _add(g, p: PlayerState, q: PlayerState, d: Dictionary, give: bool, key: String) -> void:
	var terms: Array = d["give" if give else "get"]
	var at := _index(terms, key)
	var pick := "%d>%d" % [p.pid, q.pid]
	if key.begins_with("goods:"):
		if at >= 0:
			terms[at]["n"] = mini(int(terms[at]["n"]) + 1, int(Content.table("DIPLOMACY")["goods_cap"]))
		elif not _full(d, give):
			terms.append({"t": "goods", "good": key.trim_prefix("goods:"), "n": 1, "rounds": 0})
	elif key in ["land", "withdraw", "merchant"]:
		if key != "withdraw" and key != "merchant" and _full(d, give) and at < 0:
			return
		picking[pick] = {"kind": key, "give": give}
	elif at >= 0:
		terms.remove_at(at)
	elif not _full(d, give):
		var t := {"t": key}
		if key in ["nap", "border"]:
			t["rounds"] = int(Content.table("DIPLOMACY")["treaties"][key]["rounds"])
		if key == "end_war":
			t["peace"] = []
		terms.append(t)
	g.refresh()


static func _palette(g, p: PlayerState, q: PlayerState, d: Dictionary, give: bool) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 3)
	flow.add_theme_constant_override("v_separation", 3)
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	var terms: Array = d["give" if give else "get"]
	for e in _offered(g, p, q, d, give):
		var key: String = e[0]
		var at := _index(terms, key)
		var why := "Both slots are full" if at < 0 and _full(d, give) else ""
		var b := Bits.act(e[1], e[2], func(): _add(g, p, q, d, give, key),
			{"tip": e[3], "why": why, "px": 30, "width": 66.0, "chosen": at >= 0})
		b.name = "%s_%s" % ["give" if give else "get", key.replace(":", "_")]
		b.set_drag_forwarding(func(_at: Vector2) -> Variant:
			if b.disabled:
				return null
			var ghost := FM.icon_rect(e[1], 40)
			ghost.size = Vector2(40, 40)
			b.set_drag_preview(ghost)
			return {"term": key}, Callable(), Callable())
		flow.add_child(b)
	return flow


# ------------------------------------------------------------------ the slots
static func _slot(g, p: PlayerState, q: PlayerState, d: Dictionary, give: bool, i: int, read: bool) -> Control:
	var terms: Array = d["give" if give else "get"]
	var slot := PanelContainer.new()
	slot.name = "slot_%s_%d" % ["give" if give else "get", i]
	slot.custom_minimum_size = SLOT
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if i >= terms.size():
		slot.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var empty := Control.new()
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.draw.connect(func():
			var r := Rect2(Vector2(4, 4), empty.size - Vector2(8, 8))
			var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
			for k in 4:
				empty.draw_dashed_line(c[k], c[(k + 1) % 4], Color(FM.INK, 0.28), 1.3, 7.0)
			if not read:
				var mid := r.get_center()
				empty.draw_line(mid - Vector2(9, 0), mid + Vector2(9, 0), Color(FM.INK, 0.28), 2.0)
				empty.draw_line(mid - Vector2(0, 9), mid + Vector2(0, 9), Color(FM.INK, 0.28), 2.0))
		slot.add_child(empty)
		return slot
	var t: Dictionary = terms[i]
	slot.add_theme_stylebox_override("panel", FM.box("panel_single", 10, 8, FM.SKY.lightened(0.55)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	slot.add_child(v)
	var taker: PlayerState = q if give else p
	var giver: PlayerState = p if give else q
	match t["t"]:
		"goods":
			var good: String = t["good"]
			var top := FM.row([FM.icon_rect(Bits.Box.GOODS.get(good, good), 40)], 8)
			top.alignment = BoxContainer.ALIGNMENT_CENTER
			top.add_child(FM.label(str(int(t["n"])), 26, FM.INK, "strong") if read else
				_stepper(g, "amount", int(t["n"]), 1, int(Content.table("DIPLOMACY")["goods_cap"]), func(n): t["n"] = n, "%s\nHow much" % Words.goods_name(good), 24))
			v.add_child(Bits.still(top, "") if read else top)
			var rounds := int(t.get("rounds", 0))
			var when := FM.row([FM.icon_rect("timer", 20)], 6)
			when.alignment = BoxContainer.ALIGNMENT_CENTER
			var tip := "When\nPaid once, now" if rounds == 0 else "When\nPaid each round, for %d rounds, at Upkeep" % rounds
			if read:
				when.add_child(FM.label("now" if rounds == 0 else "×%d" % rounds, 16, FM.INK, "strong"))
				Bits.still(when, tip)
			else:
				when.add_child(_stepper(g, "rounds", rounds, 0, int(Content.table("DIPLOMACY")["held_max"]), func(n): t["rounds"] = n, tip, 16, "now", "×%d"))
			v.add_child(when)
		"nap", "border":
			var top := FM.row([FM.icon_rect(Diplomat.TERMS[t["t"]][0], 42), FM.label(Diplomat.TERMS[t["t"]][1], 17, FM.INK, "strong")], 8)
			top.alignment = BoxContainer.ALIGNMENT_CENTER
			v.add_child(Bits.still(top, "Non-aggression\nNo hostile act for its rounds" if t["t"] == "nap" else "Open Border\nArmies pass, sight is shared"))
			var spec: Dictionary = Content.table("DIPLOMACY")["treaties"][t["t"]]
			var n: int = g.m.rules.dip.rounds_of(t)
			var when := FM.row([FM.icon_rect("timer", 20)], 6)
			when.alignment = BoxContainer.ALIGNMENT_CENTER
			if read:
				when.add_child(FM.label(str(n), 16, FM.INK, "strong"))
			else:
				when.add_child(_stepper(g, "rounds", n, 1, int(spec["max"]), func(x): t["rounds"] = x, "Rounds\nHow long it holds", 16))
			v.add_child(when)
		"end_war":
			var top := FM.row([FM.icon_rect("peace", 30), FM.label("End War", 16, FM.INK, "strong")], 6)
			top.alignment = BoxContainer.ALIGNMENT_CENTER
			v.add_child(Bits.still(top, "End War\nThe terms under it are what %s grant%s" % ["you" if give else "they", ""]))
			_peace(g, v, p, q, t, give, read)
		"land":
			var tid: String = t["tid"]
			var s: GameState = g.m.state
			var pic := FM.figure(FM.place(s.TTYPE.get(tid, "")), Vector2(54, 54))
			pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(pic)
			var name := FM.label(Names.territory(s, tid), 14, FM.INK, "strong")
			name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name.clip_text = true
			v.add_child(name)
			Bits.still(v, "Territory\n" + Words.land(s, tid))
			v.mouse_filter = Control.MOUSE_FILTER_PASS
		"withdraw":
			var top := FM.row([FM.icon_rect("move", 40)], 6)
			top.alignment = BoxContainer.ALIGNMENT_CENTER
			v.add_child(top)
			var name := FM.label(Names.place(t["region"]), 14, FM.INK, "strong")
			name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name.clip_text = true
			v.add_child(name)
			Bits.still(v, "Withdraw\n%s armies leave %s and stay out 2 rounds" % ["Your" if give else "Their", Names.place(t["region"])])
			v.mouse_filter = Control.MOUSE_FILTER_PASS
		_:
			var look: Array = Diplomat.TERMS[t["t"]]
			var pic := FM.icon_rect(look[0], 48)
			pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(pic)
			var name := FM.label(look[1], 16, FM.INK, "strong")
			name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(name)
			Bits.still(v, "%s\n%s" % [look[1], {"forgive": "A Grievance is cleared", "spare": "No razing while the war lasts",
				"merchant": "A captured merchant goes home"}.get(t["t"], "")])
			v.mouse_filter = Control.MOUSE_FILTER_PASS
	if not read:
		var x := _small("cross", "Remove\nTake it out of the deal", func():
			terms.remove_at(i)
			g.refresh())
		x.name = "remove"
		x.size_flags_horizontal = Control.SIZE_SHRINK_END
		x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		slot.add_child(x)
	return slot


static func _small(icon: String, tip: String, cb: Callable) -> Button:
	var b := FM.button("", cb, "btn", 14)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.icon = FM.icon(icon)
	b.expand_icon = true
	b.custom_minimum_size = Vector2(18, 18)
	b.tooltip_text = tip
	return b


## − value +. `zero`: the word for 0; `shape`: how other values are written.
static func _stepper(g, nm: String, n: int, low: int, high: int, changed: Callable, tip: String, px: int, zero := "", shape := "%d") -> Control:
	var h := FM.row([], 4)
	for by in [-1, 1]:
		var b := FM.button("−" if by < 0 else "+", func():
			changed.call(clampi(n + by, low, high))
			g.refresh(), "btn", 17)
		b.name = ("minus " if by < 0 else "plus ") + nm
		b.disabled = (by < 0 and n <= low) or (by > 0 and n >= high)
		b.custom_minimum_size = Vector2(28, 28)
		b.tooltip_text = tip
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb: StyleBox = FM.box("panel_single", 6, 0, Color.WHITE if st != "hover" else FM.SKY)
			b.add_theme_stylebox_override(st, sb)
		h.add_child(b)
	var l := FM.label(zero if n == 0 and zero != "" else shape % n, px, FM.INK, "strong")
	l.custom_minimum_size.x = px * 2.2
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(l)
	h.move_child(l, 1)
	return h


# ------------------------------------------------------------------ peace
## What one side yields for peace, as toggles, and the war score it costs the other against what they have.
static func _peace(g, v: VBoxContainer, p: PlayerState, q: PlayerState, t: Dictionary, give: bool, read: bool) -> void:
	var s: GameState = g.m.state
	var dip = g.m.rules.dip
	var giver: PlayerState = p if give else q
	var taker: PlayerState = q if give else p
	var peace: Array = t["peace"]
	var row := FM.row([], 3)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	if read:
		for x in peace:
			var look: Array = Diplomat.PEACE[x["p"]]
			var said: String = Words.peace(s, x)
			var chip: Array = [FM.icon_rect(look[0], 26)]
			if x["p"] == "embargo":
				chip.append(FM.figure(g._emblem(s.players[int(x["against"])].civ), Vector2(22, 26)))
			row.add_child(Bits.still(FM.row(chip, 1), "%s\n%s" % [look[1], said]))
		var lost: Array = peace.filter(func(x): return x["p"] == "claim").map(func(x): return Names.territory(s, x["tid"]))
		if not lost.is_empty():
			var names := FM.label(", ".join(lost), 13, FM.INK, "strong")
			names.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			names.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			names.max_lines_visible = 2
			v.add_child(names)
		if peace.is_empty():
			row.add_child(FM.italic("nothing more", 13))
	else:
		var lands: Array = g.m.rules.territories_of(giver.pid).filter(func(tid): return s.occ.get(tid, -1) == taker.pid)
		var shut := "" if not lands.is_empty() else "%s occupy no land of %s" % ["They" if give else "You", "yours" if give else "theirs"]
		var claims: int = peace.filter(func(x): return x["p"] == "claim").size()
		var b := Bits.act("land", str(claims) if claims > 0 else "", func():
			picking["%d>%d" % [p.pid, q.pid]] = {"kind": "claim", "give": give}
			g.refresh(), {"tip": "Claim\nOccupied land changes hands (war score 3; wonder 5, capital 8)", "why": shut, "px": 24, "width": 38.0,
				"chosen": claims > 0})
		b.name = "claim"
		row.add_child(b)
		for kind in ["reparations", "honours", "settle"]:
			var term := {"p": kind}
			if kind == "settle":
				var at: Array = []
				for x in g.m.rules.settle.disputes():
					if dip.disputed(x["tid"], giver.pid, taker.pid):
						at.append(x["tid"])
				if at.is_empty():
					continue
				term["tid"] = at[0]
			row.add_child(_term_button(g, peace, term, {"reparations": "Reparations\n6 Gold over 3 rounds", "honours":
				"Honours\n2 points; needs two battles, once a game", "settle": "Border\nThe disputed border is settled their way"}[kind]))
		var third: Array = s.players.filter(func(x): return x.pid != p.pid and x.pid != q.pid)
		if not third.is_empty():
			var on: Array = peace.filter(func(x): return x["p"] == "embargo")
			var eb := Bits.act("embargo", "", func():
				if not on.is_empty():
					peace.erase(on[0])
				else:
					picking["%d>%d" % [p.pid, q.pid]] = {"kind": "embargo", "give": give}
				g.refresh(), {"tip": "Embargo\nA nation of the winner's choice is embargoed for 6 rounds (war score 2)", "px": 24, "width": 38.0,
					"chosen": not on.is_empty()})
			eb.name = "embargo"
			if not on.is_empty():
				var crest := FM.figure(g._emblem(s.players[int(on[0]["against"])].civ), Vector2(18, 20))
				crest.size = Vector2(18, 20)
				crest.position = Vector2(20, 22)
				eb.add_child(crest)
			row.add_child(eb)
	var need: int = dip.price(peace)
	var have: int = dip.war_score(taker.pid, giver.pid)
	if need > 0:
		var pips := Pips.new()
		pips.have = have
		pips.need = need
		pips.custom_minimum_size = Vector2(mini(maxi(have, need), 14) * 13.0 + 2.0, 13)
		pips.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var short: bool = need > have or have < dip.war_score(giver.pid, taker.pid)
		var line := FM.row([FM.icon_rect("war", 20), pips], 5)
		line.name = "warscore"
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		pips.short = short
		v.add_child(Bits.still(line, "War score\n%s %d; these terms cost %d%s" % ["They have" if give else "You have", have, need,
			", and need the upper hand" if short else ""]))


static func _term_button(g, peace: Array, term: Dictionary, tip: String) -> Button:
	var on: Array = peace.filter(func(x): return x["p"] == term["p"])
	var look: Array = Diplomat.PEACE[term["p"]]
	var b := Bits.act(look[0], "", func():
		if on.is_empty():
			peace.append(term)
		else:
			peace.erase(on[0])
		g.refresh(), {"tip": tip, "px": 24, "width": 38.0, "chosen": not on.is_empty()})
	b.name = term["p"]
	return b


## War score as pips: filled are had, ringed are what the terms cost, red where it falls short.
class Pips extends Control:
	var have := 0
	var need := 0
	var short := false

	func _draw() -> void:
		var n := mini(maxi(have, need), 14)
		for i in n:
			var c := Vector2(7 + i * 13.0, size.y * 0.5)
			if i < have:
				draw_circle(c, 4.6, FM.RED if short and i < need else (FM.GOLD if i < need else FM.SHADE))
			draw_arc(c, 4.8, 0, TAU, 16, FM.RED if short and i < need else FM.INK, 2.0 if i < need else 1.0, true)


# ------------------------------------------------------------------ between the trays, and below
static func _middle(g, p: PlayerState, q: PlayerState, d: Dictionary, theirs: bool, read: bool) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size.x = 66
	var arrows := Control.new()
	arrows.custom_minimum_size = Vector2(66, 60)
	arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrows.draw.connect(func():
		for side in [[16.0, 1.0, p.color], [44.0, -1.0, q.color]]:
			var y: float = side[0]
			var tail := Vector2(33 - 27 * side[1], y)
			var tip := Vector2(33 + 27 * side[1], y)
			arrows.draw_line(tail, tip - Vector2(10 * side[1], 0), side[2].darkened(0.15), 6.0, true)
			var head := PackedVector2Array([tip, tip + Vector2(-14 * side[1], -9), tip + Vector2(-14 * side[1], 9)])
			arrows.draw_colored_polygon(head, side[2].darkened(0.15))
			arrows.draw_polyline(PackedVector2Array([head[0], head[1], head[2], head[0]]), FM.INK, 1.2, true))
	v.add_child(arrows)
	var threat: bool = d.get("threat", "") == "war"
	if read and not threat:
		return v
	var b := Button.new()
	b.name = "Threat"
	b.flat = true
	b.custom_minimum_size = Vector2(66, 66)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.disabled = read or d["get"].is_empty()
	b.tooltip_text = "Or war\nIf they refuse, you gain a cause against them" + ("" if read or not d["get"].is_empty() else "\nAsk for something first")
	b.draw.connect(func():
		var mid := b.size * 0.5
		var tint := Color.WHITE if threat else Color(0.62, 0.62, 0.62, 0.45)
		b.draw_texture_rect(ArtMap.tex("ui", "seal"), Rect2(mid - Vector2(32, 32), Vector2(64, 64)), false, tint)
		b.draw_texture_rect(FM.icon("war"), Rect2(mid - Vector2(17, 17), Vector2(34, 34)), false, Color(1, 1, 1, 1.0 if threat else 0.6)))
	if not read:
		b.pressed.connect(func():
			d["threat"] = "" if threat else "war"
			g.refresh())
	v.add_child(b)
	var word := FM.label("or war", 14, FM.RED if threat else FM.INK_SOFT, "strong")
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(word)
	return v


static func _foot(g, p: PlayerState, q: PlayerState, o: Dictionary, theirs: bool, waiting: bool, sending: bool) -> Control:
	var s: GameState = g.m.state
	var dip = g.m.rules.dip
	var offer: Dictionary = o if theirs or waiting else build(p.pid, q.pid)
	var empty: bool = offer["give"].is_empty() and offer["get"].is_empty()
	var row := FM.row([], 12)
	row.name = "foot"
	row.custom_minimum_size.y = 80
	row.add_child(Diplomat.face(s, p.pid, 76))
	var says := VBoxContainer.new()
	says.add_theme_constant_override("separation", 3)
	says.alignment = BoxContainer.ALIGNMENT_CENTER
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(says)
	says.add_child(FM.italic(Diplomat.name_of(s, p.pid), 14))
	if not empty:
		says.add_child(Diplomat.voices(g, dip.reactions(p, offer)))
	var note := ""
	if theirs:
		var turn: String = g.host_busy(["answer"]) if g._my_turn() else "Not your turn"
		var why: String = turn if turn != "" else dip.check(o, true)
		var yes := {"type": "answer", "id": o["id"], "yes": true}
		var no := Bits.act("cross", "No", func(): g.send({"type": "answer", "id": o["id"], "yes": false}),
			{"why": turn, "tip": "No\nRefuse the deal" + ("\nThey will have a cause against you" if o["threat"] == "war" else ""),
				"danger": true, "px": 36, "width": 108.0, "sure": true})
		var accept := Bits.act("tick_on", "Yes", func(): g.send(yes), {"why": why, "tip": "Yes\nThe deal binds at once", "px": 36, "width": 108.0, "sure": true})
		g.foresee_cmd(accept, yes)
		if why != turn:
			note = why
		if note != "":
			says.add_child(FM.label(note, 14, FM.RED, "italic"))
		row.add_child(no)
		row.add_child(accept)
		return row
	if waiting or sending:
		var line := FM.row([FM.icon_rect("timer", 24), FM.label("Waiting for their answer" if waiting else "Sending…", 16, FM.INK, "strong")], 6)
		line.name = "waiting"
		row.add_child(Bits.still(line, "Sent\nAn offer can't be taken back"))
		return row
	# how the last one went
	for x in s.offers:
		if x["from"] == p.pid and x["to"] == q.pid and x["state"] != "open":
			var yes: bool = x["state"] == "accepted"
			var line := FM.row([FM.icon_rect("tick_on" if yes else "cross", 22), FM.label("Accepted" if yes else "Refused", 14, FM.GREEN if yes else FM.RED, "strong")], 4)
			line.name = "last"
			says.add_child(Bits.still(line, "Your last offer\n%s%s" % ["Accepted" if yes else "Refused", "" if str(x.get("why", "")) == "" else ": " + str(x["why"])]))
			break
	var why: String = "" if empty else dip.check(offer)
	if empty:
		why = "Put something in"
	if not g._my_turn():
		why = "Not your turn"
	elif g.host_busy(["offer", "answer"]) != "":
		why = g.host_busy(["offer", "answer"])
	if why != "" and not empty:
		var l := FM.wrap(FM.label(why, 14, FM.RED, "italic"), 260)
		l.name = "why"
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
	var clear := Bits.act("cross", "Clear", func():
		drafts.erase("%d>%d" % [p.pid, q.pid])
		g.refresh(), {"tip": "Clear\nStart over", "px": 36, "width": 90.0, "why": "Nothing to clear" if empty else ""})
	row.add_child(clear)
	var cmd := {"type": "offer", "offer": offer}
	var send := Bits.act("offer", "Send", func():
		var key := "%d>%d" % [p.pid, q.pid]
		_sent_drafts[key] = _draft(p.pid, q.pid).duplicate(true)
		drafts.erase(key)
		g.send(cmd), {"why": why, "tip": "Send\nAn offer can't be taken back.", "px": 36, "width": 120.0, "sure": true})
	g.foresee_cmd(send, cmd)
	row.add_child(send)
	return row


# ------------------------------------------------------------------ choosing
static func _picker(g, p: PlayerState, q: PlayerState, pick: Dictionary) -> Control:
	var s: GameState = g.m.state
	var key := "%d>%d" % [p.pid, q.pid]
	var d := _draft(p.pid, q.pid)
	var give: bool = pick["give"]
	var giver: PlayerState = p if give else q
	var taker: PlayerState = q if give else p
	var terms: Array = d["give" if give else "get"]
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	var all := FM.row([v], 10)
	all.name = "picker"
	var done := Bits.act("tick_on", "Done", func():
		picking.erase(key)
		g.refresh(), {"tip": "Done\nBack to the deal", "px": 30, "width": 76.0})
	done.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	all.add_child(done)
	var closed := func():
		picking.erase(key)
		g.refresh()
	match pick["kind"]:
		"land", "claim":
			var cols := HBoxContainer.new()
			cols.add_theme_constant_override("separation", 14)
			var claim: bool = pick["kind"] == "claim"
			var war_term: int = _index(terms, "end_war")
			# both lands side by side; a Claim is chosen from the yielding side's only
			for mine in [true, false]:
				if claim and mine != give:
					continue
				var from: PlayerState = p if mine else q
				var to: PlayerState = q if mine else p
				var list: Array = d["give" if mine else "get"]
				var allowed := func(tid: String) -> bool:
					if g.m.rules.owner_of(tid) != from.pid:
						return false
					if claim:
						return s.occ.get(tid, -1) == to.pid
					return s.TTYPE.get(tid, "") != "Capital"
				var chosen: Array = []
				if claim:
					if war_term >= 0:
						chosen = list[war_term]["peace"].filter(func(x): return x["p"] == "claim").map(func(x): return x["tid"])
				else:
					chosen = list.filter(func(x): return x["t"] == "land").map(func(x): return x["tid"])
				var toggle := func(tid: String):
					if not allowed.call(tid):
						return
					if claim:
						var peace: Array = list[war_term]["peace"]
						var had: Array = peace.filter(func(x): return x["p"] == "claim" and x["tid"] == tid)
						if had.is_empty():
							peace.append({"p": "claim", "tid": tid})
						else:
							peace.erase(had[0])
					else:
						var had: Array = list.filter(func(x): return x["t"] == "land" and x["tid"] == tid)
						if not had.is_empty():
							list.erase(had[0])
						elif list.size() < int(Content.table("DIPLOMACY")["terms_max"]):
							list.append({"t": "land", "tid": tid})
					g.refresh()
				var col := _maps(g, from, allowed, chosen, toggle)
				col.name = "maps_give" if mine else "maps_get"
				cols.add_child(col)
			v.add_child(cols)
		"withdraw":
			var regions: Array = []
			for r in s.owned(taker.pid):
				regions.append(r["name"])
			var seen := _seen(g, giver.pid)
			for a in seen:
				if not regions.has(a["reg"]) and s.regions.has(a["reg"]):
					regions.append(a["reg"])
			var items: Array = []
			for rn in regions:
				var name: String = rn
				var b := FM.button(Names.place(rn), func():
					terms.assign(terms.filter(func(x): return x["t"] != "withdraw"))
					if terms.size() < int(Content.table("DIPLOMACY")["terms_max"]):
						terms.append({"t": "withdraw", "region": name})
					closed.call(), "btn", 14)
				b.name = name
				b.tooltip_text = "%s\n%s armies leave and stay out 2 rounds" % [Names.place(rn), "Your" if give else "Their"]
				items.append(b)
			v.add_child(Bits.flow(items, 5))
		"merchant":
			var items: Array = []
			for r in _captives(g, giver.pid, taker.pid):
				var id: int = r["id"]
				var b := Bits.act("caravan", Names.territory(s, r["to"]), func():
					terms.assign(terms.filter(func(x): return x["t"] != "merchant"))
					if terms.size() < int(Content.table("DIPLOMACY")["terms_max"]):
						terms.append({"t": "merchant", "id": id})
					closed.call(), {"tip": "Captured merchant\nSent home", "px": 34})
				b.name = "merchant %d" % id
				items.append(b)
			v.add_child(Bits.flow(items, 5))
		"embargo":
			var items: Array = []
			var war_term: int = _index(terms, "end_war")
			for x in s.players:
				if x.pid == p.pid or x.pid == q.pid or war_term < 0:
					continue
				var pid: int = x.pid
				var b := Bits.act("embargo", Names.short(x.civ), func():
					terms[war_term]["peace"].append({"p": "embargo", "against": pid})
					closed.call(), {"tip": "%s\nThe loser embargoes them for 6 rounds" % x.civ, "pic": FM.figure(g._emblem(x.civ), Vector2(36, 42)), "px": 36})
				b.name = x.civ
				items.append(b)
			v.add_child(Bits.flow(items, 5))
	return all


## The armies of `pid` the viewer can see.
static func _seen(g, pid: int) -> Array:
	var list: Array = g.m.rules.war.armies_of(pid)
	var mh: MiniHex = g.m.state.mhex
	if pid == g.me or not g.fog_on or mh == null:
		return list
	var sight := Alerts._sight(mh, g.m.state, g.me)
	return list.filter(func(a): return mh.footprint(a).any(func(k): return sight[mh.index[k]] == 2))


## A nation's regions as small maps; a tick on what is in the deal, a padlock on what can't be.
static func _maps(g, from: PlayerState, allowed: Callable, chosen: Array, toggle: Callable) -> Control:
	var s: GameState = g.m.state
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := FM.row([FM.figure(g._emblem(from.civ), Vector2(24, 28)), FM.label("Yours" if from.pid == g.me else "Theirs", 15, FM.INK, "strong")], 5)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(head)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 166
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 6)
	sc.add_child(flow)
	var flow_map = null
	if g.map3d != null and g.map3d.ink:
		flow_map = g.map3d.flow
	var regions: Array = s.owned(from.pid).filter(func(r): return r["terr"].keys().any(allowed))
	for r in regions:
		var map := RegionMap.new()
		map.name = "map " + str(r["name"])
		map.setup(s, r["name"], from.color.lightened(0.35), flow_map)
		map.custom_minimum_size = Vector2(204, 156)
		map.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var marks := Control.new()
		marks.set_anchors_preset(Control.PRESET_FULL_RECT)
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tids: Array = map.geo.get("tids", [])
		marks.draw.connect(func():
			for tid in tids:
				if not map.geo.get("spot", {}).has(tid):
					continue
				var at: Vector2 = map.spot(tid) + Vector2(2, 2)
				if chosen.has(tid):
					marks.draw_circle(at + Vector2(9, 9), 12.0, FM.PAPER)
					marks.draw_arc(at + Vector2(9, 9), 12.0, 0, TAU, 24, FM.INK, 1.4, true)
					marks.draw_texture_rect(FM.icon("tick_on"), Rect2(at, Vector2(18, 18)), false)
				elif not allowed.call(tid):
					marks.draw_texture_rect(FM.icon("locked"), Rect2(at, Vector2(16, 16)), false, Color(1, 1, 1, 0.75)))
		map.add_child(marks)
		map.chosen_patch.connect(func(tid): toggle.call(tid))
		flow.add_child(map)
	if regions.is_empty():
		flow.add_child(FM.italic("Nothing here can change hands", 14))
	return col
