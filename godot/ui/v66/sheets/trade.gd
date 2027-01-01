## Trade: what runs, who asks for what, what each nation has spare and lacks, and what buying it would allow. Every
## row leads to the deal it needs in one click.
extends RefCounted

const C := preload("res://ui/v66/sheets/common.gd")
const Deal := preload("res://ui/v66/sheets/deal.gd")
const Bits := preload("res://ui/bits.gd")
const WIDE := 1180.0


static func title(_sh) -> String:
	return "Trade"


static func build(sh) -> void:
	Deal.offers_block(sh, sh.body)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	var left := C.column(8)
	var right := C.column(8)
	cols.add_child(left)
	cols.add_child(right)
	sh.body.add_child(cols)
	_contracts(sh, left)
	_orders(sh, left)
	_partners(sh, right)


static func _contracts(sh, into: Control) -> void:
	var mine: Array = sh.s.v66.get("contracts", []).filter(func(c): return int(c["from"]) == sh.me or int(c["to"]) == sh.me)
	var title := C.row([], 10)
	C.section(title, "Contracts")
	if sh.e.pol != null:
		var room := maxi(0, int(sh.e.pol.contract_room(sh.me)))
		title.add_child(Bits.count("caravan", str(room), "Free contract slots: %d" % room, FM.INK_SOFT, 18))
	into.add_child(title)
	if mine.is_empty():
		C.empty(into, "None", "Buy what you lack, or sell what you have to spare.")
	for c: Dictionary in mine:
		var buying: bool = int(c["to"]) == sh.me
		var other: int = int(c["from"]) if buying else int(c["to"])
		var v := C.column(3)
		var way := FM.icon_rect("tri_right", 14)
		way.flip_h = buying
		var head := FM.row([C.crest(C.civ(sh, other), 26), Bits.still(FM.row([way], 0), "You buy from them" if buying else "You sell to them"),
			C.line(C.civ(sh, other), 15, FM.INK, "strong")], 6)
		var rounds: int = maxi(0, int(c.get("until", sh.s.turn)) - sh.s.turn + 1)
		head.add_child(Bits.count("timer", str(rounds), "%d round%s left" % [rounds, "" if rounds == 1 else "s"], FM.INK_SOFT, 18))
		v.add_child(head)
		var n := int(c["n"]) + int(c.get("extra", 0))
		var deal := FM.row([], 10)
		var goods := C.goods_bit(c["good"], n, FM.INK, 20, "%s %d %s a round" % ["You get" if buying else "You give", n, C.good(c["good"])])
		var gold := n * int(c.get("price", 0))
		var coin := Bits.count("gold", str(gold), "%s %d Gold a round" % ["You give" if buying else "You get", gold], FM.INK, 20)
		for side in [["You get", goods if buying else coin, "Get"], ["You give", coin if buying else goods, "Give"]]:
			var word := C.text(side[0], 13, FM.INK_SOFT, 0, "strong")
			var part := FM.row([word, side[1]], 5)
			part.name = side[2]
			deal.add_child(part)
		var used := int(c.get("used", 0))
		var sent := int(c.get("sent", 0))
		deal.add_child(Bits.count("goods", "%d/%d" % [used, sent], "Last round: %d sent, %d used" % [sent, used], FM.RED if sent > used else FM.INK_SOFT, 18))
		var key := "%d|%d|%s" % [int(c["to"]), int(c["from"]), c["good"]]
		if int(sh.s.v66.get("depend", {}).get(key, 0)) > 0:
			deal.add_child(C.mark("short", "%s on %s for %s." % ["You depend" if buying else "They depend", "them" if buying else "you", C.good(c["good"])], 18))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		deal.add_child(gap)
		var id: Variant = c["id"]
		if c.get("notice", false):
			deal.add_child(C.text("Ends next round", 13, FM.RED))
		else:
			var stop: Button = sh.order_button("Notice", func(): sh.send({"type": "end_contract", "id": id, "now": false}), "", "btn", 13)
			stop.name = "Notice%s" % id
			if not stop.disabled:
				stop.tooltip_text = "Give notice\nIt ends after one more round."
			var cut: Button = sh.order_button("Break", func(): pass, "", "btn", 13)
			cut.name = "Break%s" % id
			if not cut.disabled:
				cut.tooltip_text = "Break now\nStops at once and costs trust."
			cut.pressed.connect(func():
				if Bits.asked(cut):
					sh.send({"type": "end_contract", "id": id, "now": true}))
			deal.add_child(stop)
			deal.add_child(cut)
		v.add_child(deal)
		into.add_child(Bits.tile(v))


static func _orders(sh, into: Control) -> void:
	var buys: Dictionary = sh.s.v66.get("buy", {})
	var mine: Dictionary = buys.get(sh.me, buys.get(str(sh.me), {}))
	C.section(into, "Buy orders", "What a nation has posted that it will buy.")
	for key in buys:
		var pid := int(key)
		var o: Dictionary = buys[key]
		if pid == sh.me or int(o.get("n", 0)) <= 0:
			continue
		var why := ""
		var rounds := int(Data66.table("politics").get("contract", {}).get("sell_rounds", 2))      # as selling makes it
		if sh.e.pol != null:
			why = sh.e.pol.check_offer({"from": sh.me, "to": pid, "get": [],
				"give": [{"t": "contract", "good": o["good"], "n": int(o["n"]), "price": int(o["price"]), "rounds": rounds}]})
		var wants := "%s wants %d %s at %d Gold each" % [C.civ(sh, pid), int(o["n"]), C.good(o["good"]), int(o["price"])]
		var row := C.row([C.crest(C.civ(sh, pid), 26), C.goods_bit(o["good"], int(o["n"]), FM.INK, 20, wants),
			Bits.count("gold", str(int(o["price"])), "Gold for each unit", FM.INK, 18)], 10)
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		if why != "":
			row.add_child(C.mark("locked", why, 18))
		var sell: Button = sh.order_button("Sell", func(): sh.send({"type": "sell", "to": pid}), why, "btn_slate", 13)
		sell.name = "Sell%d" % pid
		row.add_child(sell)
		into.add_child(Bits.tile(row))

	var draft: Dictionary = sh.ui.get("buy", {"good": mine.get("good", "Fuel"), "n": int(mine.get("n", 1)), "price": 0})
	if int(draft["price"]) == 0:
		draft["price"] = int(mine.get("price", Deal.price_of(sh, draft["good"], sh.me)))
	sh.ui["buy"] = draft
	var v := C.column(4)
	var head := C.row([C.text("Your order", 14, FM.INK, 0, "strong")], 10)
	if int(mine.get("n", 0)) > 0:
		var said := "Posted: %d %s at %d Gold each." % [int(mine["n"]), C.good(mine["good"]), int(mine["price"])]
		head.add_child(C.goods_bit(mine["good"], int(mine["n"]), FM.INK, 20, said))
		head.add_child(Bits.count("gold", str(int(mine["price"])), said, FM.INK, 18))
	v.add_child(head)
	var goods := C.wrapped_row(4)
	for g: String in C.GOODS:
		var key := g
		var b := Bits.act(C.icon_of(g), "", func():
			draft["good"] = key
			draft["price"] = Deal.price_of(sh, key, sh.me)
			sh.refresh(), {"px": 24, "width": 38.0, "chosen": draft["good"] == g, "tip": C.good(g)})
		b.name = "Buy" + g
		goods.add_child(C.tag(b, g))
	v.add_child(goods)
	var steps := C.wrapped_row(18)
	steps.add_child(Deal.stepper(sh, draft, "n", "Amount", 1, 4, "goods"))
	steps.add_child(Deal.stepper(sh, draft, "price", "Gold each", 1, 12, "gold"))
	v.add_child(steps)
	var post: Button = sh.order_button("Post", func(): sh.send({"type": "buy", "good": draft["good"], "n": int(draft["n"]), "price": int(draft["price"])}), "", "btn_slate", 14)
	post.name = "Post"
	if not post.disabled:
		post.tooltip_text = "Post a buy order\n%d %s for %d Gold" % [draft["n"], C.good(draft["good"]), int(draft["n"]) * int(draft["price"])]
	var acts := C.row([post], 8)
	if int(mine.get("n", 0)) > 0:
		var no: Button = sh.order_button("Withdraw", func(): sh.send({"type": "buy", "good": mine["good"], "n": 0, "price": 0}), "", "btn", 14)
		no.name = "Withdraw"
		acts.add_child(no)
	acts.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(acts)
	into.add_child(Bits.tile(v))


## What more of a good would do for the viewer, said from the view models alone.
static func allows(sh, good: String) -> String:
	if sh.e.look == null:
		return ""
	for rn: String in sh.s.v66["regions"]:
		if int(sh.s.regions.get(rn, {}).get("owner", -1)) != sh.me:
			continue
		for site: Dictionary in sh.e.look.region(sh.me, rn).get("sites", []):
			for b: Dictionary in site.get("builds", []):
				if b.get("state", "") == "idle" and b.get("takes", {}).has(good):
					return "runs your idle %s in %s" % [b.get("name", b.get("id", "plant")), C.region_name(sh, rn)]
	var store: Dictionary = sh.e.look.store(sh.me)
	var f: Dictionary = store.get("goods", {}).get(good, {})
	if int(f.get("rounds", -1)) == 0:
		return "your %s runs out next round" % C.good(good)
	if int(f.get("rounds", -1)) > 0:
		return "your %s runs out in %d round%s" % [C.good(good), int(f["rounds"]), "" if int(f["rounds"]) == 1 else "s"]
	for stop: Array in store.get("stops", []):
		if C.good(good) in String(stop[0]) or good in String(stop[0]):
			return "ends: %s" % stop[0]
	if int(f.get("use", 0)) > int(f.get("make", 0)):
		return "covers what you use beyond what you make"
	return ""


static func _partners(sh, into: Control) -> void:
	C.section(into, "Nations")
	var mine: Dictionary = sh.e.look.store(sh.me).get("goods", {}) if sh.e.look != null else {}
	for q: PlayerState in sh.s.players:
		if q.pid == sh.me:
			continue
		var pid := q.pid
		var v := C.column(4)
		var view := C.nation(sh, pid)
		var spare := C.goods_of(view.get("spare", {}))
		var wants := C.goods_of(view.get("wants", {}))
		var trust := C.trust_of(sh, pid)
		var word := C.text(trust, 13, FM.INK_SOFT)
		word.tooltip_text = "Trust: %s\nKept promises raise it; broken ones lower it." % trust
		word.mouse_filter = Control.MOUSE_FILTER_PASS
		var head := C.row([C.crest(q.civ, 30), C.line(q.civ, 16, FM.INK, "strong"), word], 8)
		var deal := FM.button("Deal", func(): sh.open("deal", pid), "btn", 14)
		deal.name = "Deal%d" % pid
		head.add_child(deal)
		v.add_child(head)
		var war := C.at_war(sh, pid)
		var facts := C.wrapped_row(10)
		if war:
			var no := FM.row([FM.icon_rect("war", 20), C.text("No trade", 14, FM.RED, 0, "strong")], 4)
			facts.add_child(Bits.still(no, "At war: no trade between you."))
		for side in [["Spare", spare], ["Wants", wants]]:
			if side[1].is_empty() and side[0] == "Wants":
				continue
			var label := C.text(side[0], 13, FM.INK_SOFT, 0, "strong")
			facts.add_child(label)
			for g: String in side[1]:
				facts.add_child(C.goods_bit(g, side[1][g] if side[1][g] > 0 else null))
			if side[1].is_empty():
				facts.add_child(C.mark("sight", "Unknown without Agents.", 20, Color(1, 1, 1, 0.45)))
		v.add_child(facts)
		var leads := C.wrapped_row(8)
		if not war:
			for g: String in spare:
				if int(mine.get(g, {}).get("use", 0)) > int(mine.get(g, {}).get("make", 0)) or allows(sh, g) != "":
					leads.add_child(_lead(sh, pid, g, maxi(1, mini(spare[g], 4)), true))
			for g: String in wants:
				if int(mine.get(g, {}).get("make", 0)) > int(mine.get(g, {}).get("use", 0)):
					var over := int(mine[g]["make"]) - int(mine[g]["use"])
					leads.add_child(_lead(sh, pid, g, clampi(over if wants[g] == 0 else mini(over, wants[g]), 1, 4), false))
		if leads.get_child_count() > 0:
			v.add_child(leads)
		var tile := Bits.tile(v)
		tile.name = "Nation%d" % pid
		into.add_child(tile)


## One offer worth making, as a button: what and for how much; what it brings, or why not, on hover.
static func _lead(sh, pid: int, good: String, n: int, buying: bool) -> Control:
	var cost := Deal.price_of(sh, good, sh.me if buying else pid)
	var term := {"t": "contract", "good": good, "n": n, "price": cost, "rounds": 3}
	var offer := {"from": sh.me, "to": pid, "give": [] if buying else [term], "get": [term] if buying else []}
	var why: String = sh.e.pol.check_offer(offer) if sh.e.pol != null else ""
	var word := "Buy" if buying else "Sell"
	var b := FM.button("", func(): sh.open("deal", {"pid": pid, "give": offer["give"], "get": offer["get"]}), "btn_slate", 13)
	b.name = "%s_%d_%s" % [word, pid, good]
	b.disabled = why != ""
	var gain := "%s%d Gold a round" % ["−" if buying else "+", n * cost]
	var does := why
	if why == "" and buying:
		does = allows(sh, good)
	elif why == "":
		does = "they ask for it"
	var ink := FM.INK if why != "" else FM.LIGHT
	var row := FM.row([C.text(word, 13, ink, 0, "strong"), C.good_icon(good), C.text(str(n), 14, ink, 0, "strong"),
		FM.icon_rect("gold", 18), C.text("%s%d" % ["−" if buying else "+", n * cost], 14, ink, 0, "strong")], 4)
	if why != "":
		row.add_child(FM.icon_rect("locked", 16))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	b.add_child(row)
	Bits.still(row)
	b.tooltip_text = "%s %d %s\n%s%s" % [word, n, C.good(good), gain, ": " + does if does != "" else ""]
	var fit := func(): b.custom_minimum_size = Vector2(row.get_combined_minimum_size().x + 22.0, 34)
	row.minimum_size_changed.connect(fit)
	row.ready.connect(fit)
	return b
