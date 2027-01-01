## Dispatch: one of three cards (four with the Academy behind you), an improvement, a removal or nothing; then what
## next round's offer should lean to. Choosing and confirming are two steps.
extends RefCounted

const C := preload("res://ui/v66/sheets/common.gd")
const Bits := preload("res://ui/bits.gd")
const WIDE := 1060.0
const LEAST := 8                 # the deck never goes below this (§8)
const SLOT_WORD := {"direction": "Direction", "situation": "Situation", "wildcard": "Wildcard"}


static func title(_sh) -> String:
	return "Dispatch"


## The first Dispatch or ruin find waiting: a "choice" order answers the first of them.
static func offer_of(p: PlayerState) -> Dictionary:
	for x: Dictionary in p.pending:
		if x.get("kind", "") in ["dispatch66", "find66"]:
			return x
	return {}


static func build(sh) -> void:
	var offer := offer_of(sh.player)
	if offer.is_empty():
		_direction(sh)
		return
	if offer["kind"] == "find66":
		_find(sh, offer)
		return
	# a petition's reward is one kind of change and nothing else (deck.choose)
	var only: String = offer.get("only", "")
	var mode: String = sh.ui.get("mode", "take" if only == "" else only)
	var tabs := C.wrapped_row(8)
	var choices := [["take", "Take a card"], ["improve", "Improve one"], ["remove", "Remove one"], ["decline", "Decline"]]
	if only != "":
		sh.body.add_child(C.line("%s: %s of your cards, without a fee." % [str(offer.get("why", "A petition is met")),
			"improve one" if only == "improve" else "remove one"], 17))
		choices = choices.filter(func(x): return x[0] == only or x[0] == "decline")
	for m in choices:
		var b := FM.button(m[1], func():
			sh.ui = {"mode": m[0]}
			sh.refresh(), "btn", 15)
		b.name = m[0]
		b.toggle_mode = true
		b.button_pressed = mode == m[0]
		tabs.add_child(b)
	sh.body.add_child(tabs)
	match mode:
		"take":
			_take(sh, offer)
		"improve":
			_improve(sh, only != "")
		"remove":
			_remove(sh)
		"decline":
			sh.body.add_child(C.line("Your deck stays as it is. Nothing is added, improved or removed.", 16))
			_confirm(sh, "Decline Dispatch", {"type": "choice", "index": -1, "picks": []}, "")


static func _take(sh, offer: Dictionary) -> void:
	var options: Array = offer.get("options", [])
	if options.is_empty():
		C.empty(sh.body, "No card is on offer. You can still improve or remove one.")
		return
	var pick: int = sh.ui.get("pick", -1)
	var row := HBoxContainer.new()
	row.name = "Offer"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	var k := 0.66 if options.size() < 4 or sh.size.x >= 1100.0 else 0.62
	for i in options.size():
		var o: Dictionary = options[i]
		var v := C.column(4)
		v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var at := i
		var face := C.face(sh, C.card_data(sh, o["card"]), k, pick == i, func():
			sh.ui["pick"] = at
			sh.refresh())
		face.name = "Option%d" % i
		var slot := C.text(SLOT_WORD.get(o.get("slot", ""), ""), 13, FM.INK_SOFT, 320.0 * k, "strong")
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(slot)
		v.add_child(face)
		var why := C.text(String(o.get("why", "")), 14, FM.INK, 320.0 * k, "italic")
		why.name = "Why"
		why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(why)
		row.add_child(v)
	sh.body.add_child(row)
	var chosen: String = "" if pick < 0 or pick >= options.size() else C.plain(options[pick]["card"])
	_confirm(sh, "Take: %s" % chosen if chosen != "" else "Take a card", {"type": "choice", "index": pick, "picks": []},
		"Click a card first." if chosen == "" else "", "It goes on top of your draw pile.")


static func _improve(sh, free := false) -> void:
	var p: PlayerState = sh.player
	var card: String = sh.ui.get("card", "")
	var cards := C.counted(p.all_cards()).keys().filter(func(c): return C.can_improve(sh, c))
	if cards.is_empty():
		C.empty(sh.body, "No card of yours can be improved.")
		return
	if card != "":
		var both := HBoxContainer.new()
		both.name = "BeforeAfter"
		both.alignment = BoxContainer.ALIGNMENT_CENTER
		both.add_theme_constant_override("separation", 18)
		var before := C.column(4)
		before.add_child(_centred(C.text("Now", 15, FM.INK_SOFT, 0, "strong")))
		before.add_child(C.face(sh, C.card_data(sh, card), 0.66))
		both.add_child(before)
		before.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var arrow := FM.icon_rect("tri_right", 36)
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		both.add_child(arrow)
		var after := C.column(4)
		after.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		after.add_child(_centred(C.text("Improved", 15, FM.SLATE, 0, "strong")))
		after.add_child(C.face(sh, C.improved(sh, card), 0.66))
		var change := C.text(str(C.card_data(sh, card).get("improved", "")), 15, FM.SLATE, 211, "strong")
		change.name = "Change"
		change.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		after.add_child(change)
		both.add_child(after)
		sh.body.add_child(both)
		sh.body.add_child(FM.rule())
	else:
		sh.body.add_child(C.line("Click a card to see it before and after.", 15, FM.INK_SOFT, "italic"))
	_picker(sh, cards, card)
	var why := "Click a card first." if card == "" else ""
	var note := ""
	if not free and sh.e.est != null and sh.e.est.opposed(sh.me, "Academy"):
		note = "Costs 1 Gold: the Academy is opposed."
		if why == "" and p.gold < 1.0:
			why = "Needs 1 Gold: the Academy is opposed."
	_confirm(sh, "Improve: %s" % C.plain(card) if card != "" else "Improve a card",
		{"type": "choice", "index": -2, "picks": ["improve", card]}, why, note)


static func _centred(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func _remove(sh) -> void:
	var p: PlayerState = sh.player
	var n := p.all_cards().size()
	var card: String = sh.ui.get("card", "")
	var why := ""
	if n <= LEAST:
		why = "You have %d cards. A deck never goes below %d." % [n, LEAST]
		sh.body.add_child(C.line(why, 16, FM.RED))
	else:
		sh.body.add_child(C.line("You have %d cards. Removing one leaves %d. The deck never goes below %d." % [n, n - 1, LEAST], 16))
	var counts := C.counted(p.all_cards())
	_picker(sh, counts.keys(), card, why, counts)
	if why == "" and card == "":
		why = "Click a card first."
	_confirm(sh, "Remove: %s" % C.plain(card) if card != "" else "Remove a card",
		{"type": "choice", "index": -2, "picks": ["remove", card]}, why)


static func _picker(sh, cards: Array, chosen: String, why := "", counts := {}) -> void:
	var grid := C.wrapped_row(8)
	grid.name = "Picker"
	for c in cards:
		var key: String = c
		grid.add_child(C.mini(sh, key, chosen == key, func():
			sh.ui["card"] = key
			sh.refresh(), why, int(counts.get(key, 1))))
	sh.body.add_child(grid)


static func _confirm(sh, word: String, cmd: Dictionary, why: String, note := "") -> void:
	var row := C.row([], 12)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(C.line(why if why != "" else note, 14, FM.INK_SOFT, "italic"))
	var b: Button = sh.order_button(word, func():
		sh.ui = {}
		sh.send(cmd), why, "btn_slate")
	b.name = "Confirm"
	row.add_child(b)
	sh.foot.add_child(row)


## Two things found in a ruin: keep one.
static func _find(sh, offer: Dictionary) -> void:
	sh.body.add_child(C.line("Found in the ruins of %s. Keep one." % C.region_name(sh, str(offer.get("rn", ""))), 17))
	var pick: int = sh.ui.get("pick", -1)
	var row := C.wrapped_row(10)
	row.name = "Finds"
	var options: Array = offer.get("options", [])
	for i in options.size():
		var x: Dictionary = options[i]
		var parts: Array = []
		for k: String in x.get("give", {}):
			parts.append("%d %s" % [int(x["give"][k]), C.good(k)])
		if x.has("lead"):
			parts.append("a lead: %s" % C.plain(x["lead"]))
		var at := i
		var b := FM.button(", ".join(parts), func():
			sh.ui["pick"] = at
			sh.refresh(), "btn", 17)
		b.name = "Find%d" % i
		b.toggle_mode = true
		b.button_pressed = pick == i
		row.add_child(b)
	sh.body.add_child(row)
	_confirm(sh, "Keep it", {"type": "choice", "index": pick, "picks": []}, "Pick one first." if pick < 0 else "")


## The second step: what next round's Dispatch leans to.
static func _direction(sh) -> void:
	var now: String = sh.s.v66["nations"][sh.me].get("field", "")
	var pick: String = sh.ui.get("field", now)
	sh.body.add_child(C.line("Which field should next round's first card come from?", 17))
	var row := C.wrapped_row(10)
	row.name = "Fields"
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	for f in C.FIELDS:
		var key: String = f[0]
		var b := Bits.act(f[1], key, func():
			sh.ui["field"] = key
			sh.refresh(), {"px": 48, "width": 150.0, "chosen": pick == key, "tip": f[2]})
		row.add_child(b)
	sh.body.add_child(row)
	for f in C.FIELDS:
		if f[0] == pick:
			var said := C.line("%s: %s." % [pick, f[2]], 15, FM.INK_SOFT, "italic")
			said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sh.body.add_child(said)
	var foot := C.row([], 12)
	foot.add_child(C.line("Set for next round: %s" % now, 14, FM.INK_SOFT, "italic"))
	var done: Button
	if pick == now:
		done = FM.button("Keep %s" % now, sh.close, "btn_slate")
	else:
		done = sh.order_button("Choose %s" % pick, func():
			sh.send({"type": "field", "field": pick})
			sh.close(), "", "btn_slate")
	done.name = "Confirm"
	foot.add_child(done)
	sh.foot.add_child(foot)
