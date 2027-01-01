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
		var reward := C.line("Petition reward: free %s" % ("improvement" if only == "improve" else "removal"), 16)
		reward.tooltip_text = "%s: %s of your cards, without a fee." % [str(offer.get("why", "A petition is met")),
			"improve one" if only == "improve" else "remove one"]
		reward.mouse_filter = Control.MOUSE_FILTER_PASS
		sh.body.add_child(reward)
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
			_confirm(sh, "Decline Dispatch", {"type": "choice", "index": -1, "picks": []}, "",
				"Your deck stays as it is. Nothing is added, improved or removed.")


static func _take(sh, offer: Dictionary) -> void:
	var options: Array = offer.get("options", [])
	if options.is_empty():
		C.empty(sh.body, "None", "No card is on offer. You can still improve or remove one.")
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
		# which of the three it is; why it was offered is on hover
		var slot := C.text(SLOT_WORD.get(o.get("slot", ""), "Offered"), 13, FM.INK_SOFT, 320.0 * k, "strong")
		slot.name = "Why"
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.tooltip_text = String(o.get("why", ""))
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_child(slot)
		v.add_child(face)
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
		C.empty(sh.body, "None", "No card of yours can be improved.")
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
	_picker(sh, cards, card)
	var why := "Click a card first." if card == "" else ""
	var note := ""
	var fee: Control = null
	if not free and sh.e.est != null and sh.e.est.opposed(sh.me, "Academy"):
		fee = Bits.count("gold", "−1", "Costs 1 Gold: the Academy is opposed.", FM.RED, 22)
		if why == "" and p.gold < 1.0:
			why = "Needs 1 Gold: the Academy is opposed."
	_confirm(sh, "Improve: %s" % C.plain(card) if card != "" else "Improve a card",
		{"type": "choice", "index": -2, "picks": ["improve", card]}, why, note, fee)


static func _centred(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func _remove(sh) -> void:
	var p: PlayerState = sh.player
	var n := p.all_cards().size()
	var card: String = sh.ui.get("card", "")
	var why := ""
	var said := "You have %d cards. Removing one leaves %d. The deck never goes below %d." % [n, n - 1, LEAST]
	if n <= LEAST:
		why = "You have %d cards. A deck never goes below %d." % [n, LEAST]
		said = why
	var size := Bits.count("card", str(n) if n <= LEAST else "%d→%d" % [n, n - 1], said, FM.RED if why != "" else FM.INK, 22)
	size.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sh.body.add_child(size)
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


static func _confirm(sh, word: String, cmd: Dictionary, why: String, note := "", extra: Control = null) -> void:
	var row := C.row([], 12)
	row.alignment = BoxContainer.ALIGNMENT_END
	if extra != null:
		row.add_child(extra)
	if why != "":
		row.add_child(C.mark("locked", why, 22))
	var b: Button = sh.order_button(word, func():
		sh.ui = {}
		sh.send(cmd), why, "btn_slate")
	b.name = "Confirm"
	if not b.disabled:
		b.tooltip_text = note
	row.add_child(b)
	sh.foot.add_child(row)


## Two things found in a ruin: keep one.
static func _find(sh, offer: Dictionary) -> void:
	sh.body.add_child(C.line("Ruins of %s: keep one" % C.region_name(sh, str(offer.get("rn", ""))), 17))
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
			parts.append("lead: %s" % C.plain(x["lead"]))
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
	var ask := C.line("Next round's field", 17)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask.tooltip_text = "Which field should next round's first card come from?"
	ask.mouse_filter = Control.MOUSE_FILTER_PASS
	sh.body.add_child(ask)
	var row := C.wrapped_row(10)
	row.name = "Fields"
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	for f in C.FIELDS:
		var key: String = f[0]
		var b := Bits.act(f[1], key, func():
			sh.ui["field"] = key
			sh.refresh(), {"px": 48, "width": 150.0, "chosen": pick == key, "tip": "%s\n%s" % [key, f[2]]})
		row.add_child(b)
	sh.body.add_child(row)
	var foot := C.row([], 12)
	foot.alignment = BoxContainer.ALIGNMENT_END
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
