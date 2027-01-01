## The deal sheet: up to two terms a side, what changes next Upkeep, and on hover what each gives and what breaks it.
## Offers received are answered at its head.
extends RefCounted

const C := preload("res://ui/v66/sheets/common.gd")
const Bits := preload("res://ui/bits.gd")
const Names := preload("res://ui/names.gd")
const WIDE := 1120.0
const MOST := 2
## kind -> [word, icon, what breaks it]
const KINDS := {
	"goods": ["Goods or Gold", "goods", "Paid once: nothing can break it."],
	"contract": ["Contract", "caravan", "Breaking it at once costs trust; ending gives one round's notice. War stops it."],
	"transit": ["Transit", "route", "Closing the way early costs trust. War ends it."],
	"nap": ["Non-aggression", "pact", "Any hostile act breaks it; every witness turns Wary."],
	"guarantee": ["Guarantee", "alliance", "Failing to defend, or attacking, costs trust."],
	"region": ["Region", "land", "Given for good. Only war takes it back."],
	"claim": ["Drop a claim", "claim", "Given for good."],
	"peace": ["Peace", "peace", "Attacking again costs trust and gives them a just cause."],
	"map": ["Share maps", "sight", "Ends when its rounds run out, or with war."],
}


static func title(sh) -> String:
	if _free_name(sh) != "":
		return "Deal with %s" % Names.kingdom(_free_name(sh))
	var other := _other(sh)
	return "Deals" if other < 0 else "Deal with %s" % C.civ(sh, other)


static func _other(sh) -> int:
	var v: Variant = sh.ui.get("pid", sh.arg.get("pid", sh.arg.get("to", -1)) if sh.arg is Dictionary else sh.arg)
	var pid := int(v) if v is int or v is float else -1
	return pid if pid >= 0 and pid < sh.s.players.size() and pid != sh.me else -1


## The independent people dealt with, or "".
static func _free_name(sh) -> String:
	var v: Variant = sh.ui.get("pid", sh.arg.get("pid", sh.arg.get("to", -1)) if sh.arg is Dictionary else sh.arg)
	return v if v is String and sh.s.v66.get("free", {}).has(v) else ""


static func _draft(sh) -> Dictionary:
	if not sh.ui.has("draft"):
		var a: Dictionary = sh.arg if sh.arg is Dictionary else {}
		sh.ui["draft"] = {"give": a.get("give", []).duplicate(true), "get": a.get("get", []).duplicate(true)}
	return sh.ui["draft"]


static func offer_of(sh, other: int) -> Dictionary:
	var d := _draft(sh)
	return {"to": other, "give": d["give"].duplicate(true), "get": d["get"].duplicate(true)}


## A term in plain words, said of whoever gives it.
static func said(sh, t: Dictionary) -> String:
	var rounds := int(t.get("rounds", 0))
	var span := " for %d rounds" % rounds if rounds > 0 else ""
	match String(t.get("t", "")):
		"goods":
			return "%d %s, once" % [int(t.get("n", 0)), C.good(t.get("good", ""))]
		"contract":
			return "sells %d %s a round at %d Gold each%s" % [int(t.get("n", 0)), C.good(t.get("good", "")), int(t.get("price", 0)), span]
		"transit":
			return "lets goods and armies cross%s" % span
		"nap":
			return "no attacks%s" % span
		"guarantee":
			return "guarantees you against attack"
		"region":
			return "hands over %s" % C.region_name(sh, t.get("rn", ""))
		"claim":
			return "drops the claim on %s" % C.region_name(sh, t.get("rn", ""))
		"peace":
			return "makes peace"
		"map":
			return "shares its map%s" % span
	return str(t.get("t", ""))


## Offers to the viewer that wait for a yes or no.
static func received(sh) -> Array:
	return sh.s.offers.filter(func(o): return not o.get("to") is String and int(o.get("to", -1)) == sh.me and o.get("state", "open") == "open")


## A term as icons and numbers; the sentence is on hover.
static func term_bits(sh, t: Dictionary) -> Control:
	var kind := String(t.get("t", ""))
	var n := int(t.get("n", 0))
	var rounds := int(t.get("rounds", 0))
	var row := FM.row([], 3)
	match kind:
		"goods", "contract":
			row.add_child(C.good_icon(t.get("good", "")))
			row.add_child(C.text(str(n), 14, FM.INK, 0, "strong"))
		_:
			row.add_child(FM.icon_rect(KINDS[kind][1] if KINDS.has(kind) else "offer", 20))
			if t.has("rn"):
				row.add_child(C.text(C.region_name(sh, t["rn"]), 14))
	if rounds > 0:
		row.add_child(FM.icon_rect("timer", 16))
		row.add_child(C.text(str(rounds), 13, FM.INK_SOFT))
	var word: String = KINDS[kind][0] if KINDS.has(kind) else kind
	return Bits.still(row, "%s\n%s" % [word, said(sh, t)])


## A contract's Gold, to stand on the side of the nation that pays it: not the one giving the goods.
static func gold_bits(t: Dictionary) -> Control:
	var gold := int(t.get("n", 0)) * int(t.get("price", 0))
	var row := FM.row([FM.icon_rect("gold", 18), C.text(str(gold), 14, FM.INK, 0, "strong")], 3)
	row.name = "Gold"
	return Bits.still(row, "Contract\n%d Gold a round for the %s" % [gold, C.good(t.get("good", ""))])


static func _paid(terms: Array) -> Array:
	return terms.filter(func(t): return t.get("t", "") == "contract" and int(t.get("price", 0)) > 0)


static func offers_block(sh, into: Control, only := -1) -> void:
	for o: Dictionary in received(sh):
		var from := int(o.get("from", -1))
		if only >= 0 and from != only:
			continue
		var v := C.column(3)
		v.add_child(C.row([C.crest(C.civ(sh, from), 26), C.text("%s offers" % C.civ(sh, from), 16, FM.INK, 0, "strong")]))
		for side in [["You get", o.get("give", []), o.get("get", []), "Get"], ["You give", o.get("get", []), o.get("give", []), "Give"]]:
			var list: Array = side[1]
			var pays := _paid(side[2])
			if list.is_empty() and pays.is_empty():
				continue
			var row := C.wrapped_row(14)
			row.name = side[3]
			var label := C.text(side[0], 13, FM.INK_SOFT, 0, "strong")
			label.custom_minimum_size.x = 60
			row.add_child(label)
			for t: Dictionary in list:
				row.add_child(term_bits(sh, t))
			for t: Dictionary in pays:
				row.add_child(gold_bits(t))
			v.add_child(row)
		var id := int(o["id"])
		var yes: Button = sh.order_button("Accept", func(): sh.send({"type": "answer", "id": id, "yes": true}), "", "btn_slate", 15)
		yes.name = "Accept%d" % id
		var no: Button = sh.order_button("Refuse", func(): sh.send({"type": "answer", "id": id, "yes": false}), "", "btn", 15)
		no.name = "Refuse%d" % id
		var change: Button = sh.order_button("Change", func():
			sh.open("deal", {"pid": from, "give": o.get("get", []), "get": o.get("give", []), "reply_to": id}), "", "btn", 15)
		change.name = "Change%d" % id
		var tile := Bits.tile(C.row([v, yes, change, no]), true)
		tile.name = "Offer%d" % id
		into.add_child(tile)


static func build(sh) -> void:
	if _free_name(sh) != "":
		_build_free(sh, _free_name(sh))
		return
	var other := _other(sh)
	offers_block(sh, sh.body, other)
	if other < 0:
		sh.body.add_child(C.line("Who do you want to deal with?", 17))
		var row := C.wrapped_row(10)
		row.name = "Partners"
		for q: PlayerState in sh.s.players:
			if q.pid != sh.me:
				var pid := q.pid
				var b := FM.button(q.civ, func():
					sh.ui["pid"] = pid
					sh.refresh())
				b.icon = ArtMap.crest(q.civ)
				b.expand_icon = true
				b.custom_minimum_size = Vector2(200, 52)
				row.add_child(b)
		sh.body.add_child(row)
		var free: Dictionary = sh.s.v66.get("free", {})
		if not free.is_empty():
			C.section(sh.body, "Independent peoples")
			var peoples := C.wrapped_row(10)
			peoples.name = "Peoples"
			for who: String in free:
				var key := who
				var b := FM.button(Names.kingdom(who), func():
					sh.ui["pid"] = key
					sh.refresh())
				b.name = "Free_" + who
				b.custom_minimum_size = Vector2(200, 44)
				peoples.add_child(b)
			sh.body.add_child(peoples)
		return
	var trays := HBoxContainer.new()
	trays.add_theme_constant_override("separation", 14)
	trays.add_child(_tray(sh, other, "give"))
	trays.add_child(_tray(sh, other, "get"))
	sh.body.add_child(trays)
	_summary(sh, other)


static func _tray(sh, other: int, side: String) -> Control:
	var giver: int = sh.me if side == "give" else other
	var taker: int = other if side == "give" else sh.me
	var terms: Array = _draft(sh)[side]
	var v := C.column(6)
	v.add_child(C.row([C.crest(C.civ(sh, giver), 28), C.text("You give" if side == "give" else "You get", 18, FM.INK, 0, "strong")]))
	for i in terms.size():
		v.add_child(_term(sh, terms, i, taker))
	# what this side pays for the goods the other side sends
	var owed: Array = _draft(sh)["get" if side == "give" else "give"].filter(func(t): return t["t"] == "contract")
	for i in owed.size():
		v.add_child(_payment(sh, owed[i], i))
	var picking: Array = sh.ui.get("picking", [])
	if terms.size() < MOST:
		v.add_child(FM.rule())
		var kinds := C.wrapped_row(6)
		kinds.name = "Add_" + side
		for k: String in KINDS:
			var kind := k
			var why := _shut(sh, kind, giver, other, side)
			var b := FM.button(KINDS[k][0], func():
				if kind in ["region", "claim"]:
					sh.ui["picking"] = [side, kind]
				else:
					terms.append(_fresh(sh, kind, taker))
					sh.ui.erase("picking")
				sh.refresh(), "btn", 13)
			b.name = k
			b.set_meta("icon", KINDS[k][1])
			b.icon = FM.icon(KINDS[k][1])
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 20)
			b.custom_minimum_size = Vector2(148, 32)
			b.disabled = why != "" or not sh.can_act()
			b.tooltip_text = why
			if why != "":
				b.icon = FM.icon("locked")
				b.set_meta("icon", "locked")
			kinds.add_child(b)
		v.add_child(kinds)
		if picking.size() == 2 and picking[0] == side:
			var lands := C.wrapped_row(6)
			lands.name = "Regions"
			for rn: String in _lands(sh, picking[1], giver):
				var name_ := rn
				var b := FM.button(C.region_name(sh, rn), func():
					terms.append({"t": picking[1], "rn": name_})
					sh.ui.erase("picking")
					sh.refresh(), "btn_slate", 13)
				lands.add_child(b)
			v.add_child(C.text("Which region?", 14))
			v.add_child(lands)
	var tile := Bits.tile(v)
	tile.name = "Tray_" + side
	tile.size_flags_stretch_ratio = 1.0
	return tile


## Regions a term can name: the giver's own, or those the giver claims; only ones the viewer has heard of.
static func _lands(sh, kind: String, giver: int) -> Array:
	var out: Array = []
	for rn: String in sh.s.v66["regions"]:
		if sh.e.look != null and sh.e.look.know(sh.me, rn) == 0:
			continue
		var owner := int(sh.s.regions.get(rn, {}).get("owner", -1))
		if kind == "region" and owner == giver:
			out.append(rn)
		elif kind == "claim" and sh.e.look != null and giver in sh.e.look.region(sh.me, rn).get("claims", []):
			out.append(rn)
	return out


static func _shut(sh, kind: String, giver: int, other: int, side: String) -> String:
	var war := C.at_war(sh, other)
	var all: Array = _draft(sh)["give"] + _draft(sh)["get"]
	if kind == "peace" and not war:
		return "You are at peace."
	if war and kind in ["contract", "transit", "guarantee", "map"] and not all.any(func(t): return t["t"] == "peace"):
		return "You are at war. Offer peace first."
	if kind in ["region", "claim"] and _lands(sh, kind, giver).is_empty():
		return "No region to name."
	if kind in ["peace", "nap", "transit", "map", "guarantee"] and _draft(sh)[side].any(func(t): return t["t"] == kind):
		return "Already there."
	return ""


static func _fresh(sh, kind: String, buyer: int) -> Dictionary:
	match kind:
		"goods":
			return {"t": "goods", "good": "gold", "n": 2}
		"contract":
			return {"t": "contract", "good": "Fuel", "n": 1, "price": price_of(sh, "Fuel", buyer), "rounds": 3}
		"transit", "nap", "map":
			return {"t": kind, "rounds": 3}
	return {"t": kind}


static func price_of(sh, good: String, buyer: int) -> int:
	return int(sh.e.pol.price(good, buyer)) if sh.e.pol != null else 1


static func _term(sh, terms: Array, i: int, buyer: int) -> Control:
	var term: Dictionary = terms[i]
	var kind: String = term["t"]
	var v := C.column(4)
	var named := FM.row([FM.icon_rect(KINDS[kind][1], 22), C.text(KINDS[kind][0], 15, FM.INK, 0, "strong")], 6)
	if term.has("rn"):
		named.add_child(C.text(C.region_name(sh, term["rn"]), 15))
	Bits.still(named, "%s\n%s" % [KINDS[kind][0], said(sh, term)])
	var head := C.row([named], 6)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var drop := FM.button("Remove", func():
		terms.remove_at(i)
		sh.refresh(), "btn", 13)
	drop.name = "Remove"
	head.add_child(drop)
	v.add_child(head)
	if kind in ["goods", "contract"]:
		var goods := C.wrapped_row(4)
		goods.name = "Good"
		for g: String in (["gold"] if kind == "goods" else []) + C.GOODS:
			var key := g
			var b := Bits.act(C.icon_of(g), "", func():
				term["good"] = key
				if kind == "contract":
					term["price"] = price_of(sh, key, buyer)
				sh.refresh(), {"px": 24, "width": 38.0, "chosen": term.get("good", "") == g, "tip": C.good(g)})
			b.name = g
			goods.add_child(C.tag(b, g))
		v.add_child(goods)
	var steps := C.wrapped_row(18)
	if kind == "goods":
		steps.add_child(stepper(sh, term, "n", "Amount", 1, 12, "goods"))
	elif kind == "contract":
		steps.add_child(stepper(sh, term, "n", "Each round", 1, 4, "goods"))
		steps.add_child(stepper(sh, term, "rounds", "Rounds", 2, 4, "timer"))
	elif term.has("rounds"):
		steps.add_child(stepper(sh, term, "rounds", "Rounds", 1, 8, "timer"))
	if steps.get_child_count() > 0:
		v.add_child(steps)
	var tile := Bits.tile(v, true)
	tile.name = "Term%d" % i
	return tile


static func _payment(sh, term: Dictionary, i: int) -> Control:
	var named := FM.row([FM.icon_rect("gold", 22), C.text("Gold for %s" % C.good(term.get("good", "")), 15, FM.INK, 0, "strong")], 6)
	Bits.still(named, "Gold\nPaid each round for the contract.")
	var steps := C.wrapped_row(18)
	steps.add_child(stepper(sh, term, "price", "Gold each", 0, 12, "gold"))
	var total := gold_bits(term)
	total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	steps.add_child(total)
	var v := C.column(4)
	v.add_child(named)
	v.add_child(steps)
	var tile := Bits.tile(v, true)
	tile.name = "Pay%d" % i
	return tile


static func stepper(sh, d: Dictionary, key: String, word: String, low: int, high: int, icon := "goods") -> Control:
	var now := int(d.get(key, low))
	var less := FM.button("−", func():
		d[key] = maxi(low, now - 1)
		sh.refresh(), "btn", 15)
	less.name = key + "Less"
	less.disabled = now <= low
	var more := FM.button("+", func():
		d[key] = mini(high, now + 1)
		sh.refresh(), "btn", 15)
	more.name = key + "More"
	more.disabled = now >= high
	var n := C.text(str(now), 16, FM.INK, 0, "strong")
	n.custom_minimum_size.x = 20
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return C.row([C.mark(icon, word), less, n, more], 4)


## What the draft would move at the next Upkeep, for the viewer: {good or "gold": change}.
static func moves(sh) -> Dictionary:
	var out := {}
	var d := _draft(sh)
	for side in ["give", "get"]:
		var sign := -1 if side == "give" else 1
		for t: Dictionary in d[side]:
			if not t["t"] in ["goods", "contract"]:
				continue
			out[t["good"]] = int(out.get(t["good"], 0)) + sign * int(t["n"])
			if t["t"] == "contract":
				out["gold"] = int(out.get("gold", 0)) - sign * int(t["n"]) * int(t["price"])
	return out


static func _changes(sh) -> Control:
	var flow := C.wrapped_row(16)
	flow.add_child(Bits.still(FM.row([C.text("Next Upkeep", 14, FM.INK_SOFT, 0, "strong")], 0), "For you next Upkeep"))
	var moved := moves(sh)
	var store: Dictionary = sh.e.look.store(sh.me).get("goods", {}) if sh.e.look != null else {}
	for g: String in moved:
		var by: int = moved[g]
		if by == 0:
			continue
		var left := float(sh.player.gold) if g == "gold" else float(store.get(g, {}).get("after", sh.player.stock.get(g, 0)))
		flow.add_child(C.tag(Bits.count(C.icon_of(g), "%d→%d" % [int(left), int(left) + by],
			("+%d %s" if by > 0 else "−%d %s") % [absi(by), C.good(g)], FM.RED if by < 0 else FM.INK, 20), g))
	var seen: Array = []
	for t: Dictionary in _draft(sh)["give"] + _draft(sh)["get"]:
		if not t["t"] in ["goods", "contract"] and not t["t"] in seen:
			seen.append(t["t"])
			flow.add_child(C.mark(KINDS[t["t"]][1], "In force: %s" % KINDS[t["t"]][0]))
	flow.visible = flow.get_child_count() > 1
	return flow


static func _summary(sh, other: int) -> void:
	var d := _draft(sh)
	var lines := C.column(3)
	lines.name = "Summary"
	var sides: Array = []
	for side in [["You give", d["give"]], ["%s gives" % C.civ(sh, other), d["get"]]]:
		var list: Array = side[1]
		sides.append("%s: %s" % [side[0], "; ".join(list.map(func(t): return said(sh, t))) if not list.is_empty() else "nothing"])
	lines.tooltip_text = ".\n".join(sides) + "."
	lines.mouse_filter = Control.MOUSE_FILTER_PASS
	lines.add_child(_changes(sh))
	# a line only for what binds the two sides or is gone for good
	var breaks: Array = []
	for t: Dictionary in d["give"] + d["get"]:
		if t["t"] != "goods" and not KINDS[t["t"]][2] in breaks:
			breaks.append(KINDS[t["t"]][2])
	var foot := C.row([], 14)
	if not breaks.is_empty():
		var risk := FM.row([FM.icon_rect("broken", 20), C.text("What breaks it", 13, FM.INK_SOFT, 0, "italic")], 4)
		foot.add_child(Bits.still(risk, "What breaks it: %s" % " ".join(breaks)))
	if d["give"].any(func(t): return t["t"] in ["region", "claim"]):
		foot.add_child(C.text("Given for good", 14, FM.RED, 0, "strong"))
	if foot.get_child_count() > 0:
		lines.add_child(foot)
	sh.foot.add_child(lines)

	var nothing: bool = d["give"].is_empty() and d["get"].is_empty()
	var why := "Add a term first." if nothing else ""
	if not nothing and sh.e.pol != null:
		var o := offer_of(sh, other)
		o["from"] = sh.me
		why = sh.e.pol.check_offer(o)
	var row := C.row([], 10)
	var draft: Button = sh.order_button("Diplomat's draft", func():
		var x: Dictionary = sh.e.pol.suggest(sh.me, other)
		if x.is_empty():
			sh.ui["note"] = "No deal to draft"
		else:
			var mine: bool = int(x.get("from", sh.me)) == sh.me
			sh.ui["draft"] = {"give": x.get("give" if mine else "get", []).duplicate(true), "get": x.get("get" if mine else "give", []).duplicate(true)}
			sh.ui.erase("note")
		sh.refresh(), "" if sh.e.pol != null else "No diplomat.", "btn", 15)
	draft.name = "Draft"
	row.add_child(draft)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	if not nothing and why != "":
		row.add_child(C.mark("locked", why, 22))
	elif sh.ui.has("note"):
		row.add_child(C.text(sh.ui["note"], 14, FM.INK_SOFT))
	var send: Button = sh.order_button("Send offer", func():
		var offer := offer_of(sh, other)
		if sh.arg is Dictionary and sh.arg.has("reply_to"):
			sh.send({"type": "answer", "id": int(sh.arg["reply_to"]), "yes": false})
		sh.send({"type": "offer", "offer": offer})
		sh.close(), why, "btn_slate")
	send.name = "Confirm"
	row.add_child(send)
	sh.foot.add_child(row)


## An independent people answers on the spot: one thing each way (politics.gd, _check_free).
static func _build_free(sh, who: String) -> void:
	var f: Dictionary = sh.s.v66["free"][who]
	var q: Dictionary = Data66.table("politics")
	var want: String = f.get("want", "")
	var offered: String = f.get("offer", "")
	var facts := FM.row([C.text("Wants", 13, FM.INK_SOFT, 0, "strong"), C.good_icon(want, 22),
		C.text("Offers", 13, FM.INK_SOFT, 0, "strong"), C.good_icon(offered, 22) if offered != "" else FM.icon_rect("locked", 22),
		FM.icon_rect("gold", 20), C.text(str(int(f.get("gold", 0))), 15, FM.INK, 0, "strong")], 6)
	sh.body.add_child(Bits.still(facts, "They answer at once\nThey want %s and can sell %s. They have %d Gold." % [
		C.good(want), C.good(offered) if offered != "" else "nothing", int(f.get("gold", 0))]))
	var guard: bool = sh.ui.get("guard", false)
	var trays := HBoxContainer.new()
	trays.add_theme_constant_override("separation", 14)
	var give := C.column(6)
	give.add_child(C.text("You give", 18, FM.INK, 0, "strong"))
	var sell: int = 0 if guard else int(sh.ui.get("sell", 0))
	var sells := _count(sh, "sell", want, sell, int(q["free"]["want_n"]), guard)
	if sell > 0:
		var paid := sell * int(q["price"][want])
		sells.add_child(Bits.count("gold", "+%d" % paid, "They pay %d Gold. %d at once also earns 1 Influence." % [paid, int(q["free"]["want_n"])], FM.INK, 20))
	give.add_child(sells)
	var protect := FM.button("Promise protection", func():
		sh.ui["guard"] = not guard
		sh.ui.erase("sell")
		sh.refresh(), "btn", 14)
	protect.name = "Protect"
	protect.toggle_mode = true
	protect.button_pressed = guard
	protect.disabled = not sh.can_act()
	protect.tooltip_text = "Promise protection\n1 Influence. You owe them help if they are attacked."
	give.add_child(protect)
	if guard:
		give.add_child(C.line("You must defend them", 14, FM.RED))
	var left := Bits.tile(give)
	left.name = "Tray_give"
	trays.add_child(left)
	var take := C.column(6)
	take.add_child(C.text("You get", 18, FM.INK, 0, "strong"))
	var buy := int(sh.ui.get("buy", 0))
	if offered != "":
		var buys := _count(sh, "buy", offered, buy, int(q["free"]["offer_n"]), false)
		if buy > 0:
			var cost := buy * int(q["price"][offered])
			buys.add_child(Bits.count("gold", "−%d" % cost, "You pay %d Gold." % cost, FM.RED, 20))
		take.add_child(buys)
	else:
		take.add_child(C.line("Nothing to sell", 14, FM.INK_SOFT, "italic"))
	var right := Bits.tile(take)
	right.name = "Tray_get"
	trays.add_child(right)
	sh.body.add_child(trays)

	var offer := {"to": who, "give": [], "get": []}
	if guard:
		offer["give"].append({"t": "guarantee"})
	elif sell > 0:
		offer["give"].append({"t": "goods", "good": want, "n": sell})
	if buy > 0:
		offer["get"].append({"t": "goods", "good": offered, "n": buy})
	var why := ""
	if offer["give"].is_empty() and offer["get"].is_empty():
		why = "Add something first."
	elif sh.e.pol != null:
		var o := offer.duplicate(true)
		o["from"] = sh.me
		why = sh.e.pol.check_offer(o)
	var row := C.row([], 10)
	row.alignment = BoxContainer.ALIGNMENT_END
	if why != "":
		row.add_child(C.mark("locked", why, 22))
	var send: Button = sh.order_button("Make the deal", func():
		sh.ui.erase("sell")
		sh.ui.erase("buy")
		sh.ui.erase("guard")
		sh.send({"type": "offer", "offer": offer}), why, "btn_slate")
	send.name = "Confirm"
	row.add_child(send)
	sh.foot.add_child(row)


static func _count(sh, key: String, good: String, now: int, high: int, shut: bool) -> Control:
	var less := FM.button("−", func():
		sh.ui[key] = maxi(0, now - 1)
		sh.refresh(), "btn", 15)
	less.name = key + "Less"
	less.disabled = shut or now <= 0
	var more := FM.button("+", func():
		sh.ui[key] = mini(high, now + 1)
		sh.ui.erase("guard")
		sh.refresh(), "btn", 15)
	more.name = key + "More"
	more.disabled = shut or now >= high
	var n := C.text(str(now), 16, FM.INK, 0, "strong")
	n.custom_minimum_size.x = 20
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return C.row([C.tag(C.mark(C.icon_of(good), C.good(good), 22), good), less, n, more], 6)
