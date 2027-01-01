## The deal sheet: up to two terms a side, and always what each gives, what changes next Upkeep and what breaks it.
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


static func offers_block(sh, into: Control, only := -1) -> void:
	for o: Dictionary in received(sh):
		var from := int(o.get("from", -1))
		if only >= 0 and from != only:
			continue
		var v := C.column(1)
		v.add_child(C.row([C.crest(C.civ(sh, from), 26), C.text("%s offers" % C.civ(sh, from), 16, FM.INK, 0, "strong")]))
		for side in [["They give", o.get("give", [])], ["You give", o.get("get", [])]]:
			var list: Array = side[1]
			v.add_child(C.line("%s: %s" % [side[0], "; ".join(list.map(func(t): return said(sh, t))) if not list.is_empty() else "nothing"], 14))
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
	if terms.is_empty():
		v.add_child(C.text("Nothing yet.", 14, FM.INK_SOFT, 0, "italic"))
	for i in terms.size():
		v.add_child(_term(sh, terms, i, taker))
	var picking: Array = sh.ui.get("picking", [])
	if terms.size() < MOST:
		v.add_child(FM.rule())
		v.add_child(C.text("Add", 13, FM.INK_SOFT, 0, "strong"))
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
			b.icon = FM.icon(KINDS[k][1])
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 20)
			b.custom_minimum_size = Vector2(148, 32)
			b.disabled = why != "" or not sh.can_act()
			b.tooltip_text = why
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
	var head := C.row([FM.icon_rect(KINDS[kind][1], 22), C.line(KINDS[kind][0], 15, FM.INK, "strong")], 6)
	var drop := FM.button("Remove", func():
		terms.remove_at(i)
		sh.refresh(), "btn", 13)
	drop.name = "Remove"
	head.add_child(drop)
	v.add_child(head)
	v.add_child(C.line(said(sh, term).capitalize() if kind in ["peace", "guarantee"] else said(sh, term), 14))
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
			goods.add_child(b)
		v.add_child(goods)
	var steps := C.wrapped_row(12)
	if kind == "goods":
		steps.add_child(stepper(sh, term, "n", "Amount", 1, 12))
	elif kind == "contract":
		steps.add_child(stepper(sh, term, "n", "Each round", 1, 4))
		steps.add_child(stepper(sh, term, "price", "Gold each", 0, 12))
		steps.add_child(stepper(sh, term, "rounds", "Rounds", 2, 4))
	elif term.has("rounds"):
		steps.add_child(stepper(sh, term, "rounds", "Rounds", 1, 8))
	if steps.get_child_count() > 0:
		v.add_child(steps)
	var tile := Bits.tile(v, true)
	tile.name = "Term%d" % i
	return tile


static func stepper(sh, d: Dictionary, key: String, word: String, low: int, high: int) -> Control:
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
	return C.row([C.text(word, 13, FM.INK_SOFT), less, n, more], 4)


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
	flow.add_child(C.text("For you next Upkeep", 14, FM.INK_SOFT, 0, "strong"))
	var moved := moves(sh)
	var store: Dictionary = sh.e.look.store(sh.me).get("goods", {}) if sh.e.look != null else {}
	for g: String in moved:
		var by: int = moved[g]
		if by == 0:
			continue
		var words := ("+%d %s" if by > 0 else "−%d %s") % [absi(by), C.good(g)]
		var left := float(sh.player.gold) if g == "gold" else float(store.get(g, {}).get("after", sh.player.stock.get(g, 0)))
		words += " (%d → %d)" % [int(left), int(left) + by]
		flow.add_child(Bits.count(C.icon_of(g), words, "", FM.RED if by < 0 else FM.INK, 20))
	var other: Array = []
	for t: Dictionary in _draft(sh)["give"] + _draft(sh)["get"]:
		if not t["t"] in ["goods", "contract"]:
			other.append(KINDS[t["t"]][0])
	if not other.is_empty():
		flow.add_child(C.text("in force: " + ", ".join(other), 14))
	if flow.get_child_count() == 1:
		flow.add_child(C.text("nothing changes", 14))
	return flow


static func _summary(sh, other: int) -> void:
	var d := _draft(sh)
	var lines := C.column(3)
	lines.name = "Summary"
	var sides: Array = []
	for side in [["You give", d["give"]], ["%s gives" % C.civ(sh, other), d["get"]]]:
		var list: Array = side[1]
		sides.append("%s: %s" % [side[0], "; ".join(list.map(func(t): return said(sh, t))) if not list.is_empty() else "nothing"])
	lines.add_child(C.line(".  ".join(sides) + ".", 15))
	lines.add_child(_changes(sh))
	var breaks: Array = []
	for t: Dictionary in d["give"] + d["get"]:
		if not KINDS[t["t"]][2] in breaks:
			breaks.append(KINDS[t["t"]][2])
	lines.add_child(C.line("What breaks it: %s" % (" ".join(breaks) if not breaks.is_empty() else "there is nothing to break yet."), 14, FM.INK_SOFT))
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
			sh.ui["note"] = "Your diplomat sees no deal worth drafting."
		else:
			var mine: bool = int(x.get("from", sh.me)) == sh.me
			sh.ui["draft"] = {"give": x.get("give" if mine else "get", []).duplicate(true), "get": x.get("get" if mine else "give", []).duplicate(true)}
			sh.ui.erase("note")
		sh.refresh(), "" if sh.e.pol != null else "No diplomat.", "btn", 15)
	draft.name = "Draft"
	row.add_child(draft)
	row.add_child(C.line(why if why != "" else sh.ui.get("note", ""), 14, FM.RED if not nothing else FM.INK_SOFT))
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
	sh.body.add_child(C.line("They answer at once. They want %s and can sell %s. They have %d Gold." % [
		C.good(want), C.good(offered) if offered != "" else "nothing", int(f.get("gold", 0))], 16))
	var guard: bool = sh.ui.get("guard", false)
	var trays := HBoxContainer.new()
	trays.add_theme_constant_override("separation", 14)
	var give := C.column(6)
	give.add_child(C.text("You give", 18, FM.INK, 0, "strong"))
	var sell: int = 0 if guard else int(sh.ui.get("sell", 0))
	give.add_child(_count(sh, "sell", C.good(want), sell, int(q["free"]["want_n"]), guard))
	if sell > 0:
		give.add_child(C.line("They pay %d Gold. %d at once also earns 1 Influence." % [sell * int(q["price"][want]), int(q["free"]["want_n"])], 14))
	var protect := FM.button("Promise protection", func():
		sh.ui["guard"] = not guard
		sh.ui.erase("sell")
		sh.refresh(), "btn", 14)
	protect.name = "Protect"
	protect.toggle_mode = true
	protect.button_pressed = guard
	protect.disabled = not sh.can_act()
	give.add_child(protect)
	if guard:
		give.add_child(C.line("1 Influence. You owe them help if they are attacked.", 14))
	var left := Bits.tile(give)
	left.name = "Tray_give"
	trays.add_child(left)
	var take := C.column(6)
	take.add_child(C.text("You get", 18, FM.INK, 0, "strong"))
	var buy := int(sh.ui.get("buy", 0))
	if offered != "":
		take.add_child(_count(sh, "buy", C.good(offered), buy, int(q["free"]["offer_n"]), false))
		if buy > 0:
			take.add_child(C.line("You pay %d Gold." % (buy * int(q["price"][offered])), 14))
	else:
		take.add_child(C.line("They have nothing to sell.", 14))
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
	row.add_child(C.line(why, 14, FM.INK_SOFT))
	var send: Button = sh.order_button("Make the deal", func():
		sh.ui.erase("sell")
		sh.ui.erase("buy")
		sh.ui.erase("guard")
		sh.send({"type": "offer", "offer": offer}), why, "btn_slate")
	send.name = "Confirm"
	row.add_child(send)
	sh.foot.add_child(row)


static func _count(sh, key: String, word: String, now: int, high: int, shut: bool) -> Control:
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
	return C.row([C.text(word, 14), less, n, more], 6)
