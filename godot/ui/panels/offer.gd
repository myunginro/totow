## The one offer screen: two trays (what you give, what you get), a treaty and its bond, with the offers already on the
## table. Goods are tiles: click adds one, right click or the round minus on the corner takes one away, the wheel does both.
extends RefCounted

const Words := preload("res://ui/panels/words.gd")
const Bits := preload("res://ui/bits.gd")
const Names := preload("res://ui/names.gd")

const TREATY_ACTS := {"": ["cross", "None"], "Trade Pact": ["trade", "Trade"], "Defensive Alliance": ["alliance", "Alliance"],
	"Non-Aggression Pact": ["pact", "Pact"], "Embargo": ["embargo", "Embargo"], "Peace": ["peace", "Peace"]}
const STATES := {"open": ["timer", "waiting for an answer"], "accepted": ["tick_on", "accepted"],
	"countered": ["offer", "answered with a counter-offer"], "refused": ["cross", "refused"]}

static var drafts := {}       # "me>other" -> the half-written offer
static var _sent_drafts := {} # "me>other" -> what was last sent, to give back if the host turns it down
static var writing := {}      # "me>other" -> a new offer was asked for while theirs waits
static var keep := false      # coming back from the map: stay on the section that was open
static var to_bottom := false # a counter or a new offer was begun: show the trays it fills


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
	_sent(g, box, p, q)
	if _composing(g, p, q):
		_compose(g, box, p, q)


## The trays for writing are up, unless an offer of theirs waits and nothing of yours has been begun.
static func _composing(g, p: PlayerState, q: PlayerState) -> bool:
	if not g.m.state.offers.any(func(o): return o["from"] == q.pid and o["to"] == p.pid and o["state"] == "open"):
		return true
	var d := _draft(p.pid, q.pid)
	return writing.has("%d>%d" % [p.pid, q.pid]) or d["counter"] > 0 or d["treaty"] != "" \
		or ["give", "get", "bond_from", "bond_to"].any(func(k): return not _clean(d[k]).is_empty())


# ------------------------------------------------------------------ on the table
## Their open offers to you, as two trays to read, with the answers.
static func incoming(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	for o in s.offers:
		if o["from"] != q.pid or o["to"] != p.pid or o["state"] != "open":
			continue
		var spec: Dictionary = o["treaty"]
		if not spec.is_empty():
			var open: bool = spec.get("public", true)
			var icon := FM.icon_rect(TREATY_ACTS.get(spec["kind"], ["offer"])[0], 38)
			if not open:
				Bits.marked(icon, "secret", "", 17)
			var line := FM.row([icon, FM.label(spec["kind"], 15, FM.INK, "strong")], 8)
			var said := "%s\nThe treaty they offer, %s" % [spec["kind"], "public" if open else "secret"]
			if spec["kind"] == "Embargo":
				var on: PlayerState = s.players[int(spec["against"])]
				line.add_child(FM.figure(g._emblem(on.civ), Vector2(30, 34)))
				said += " against " + on.civ
			var rounds := int(spec.get("rounds", 0))
			if rounds <= 0:
				rounds = int(Content.table("DIPLOMACY")["treaties"].get(spec["kind"], {}).get("rounds", 0))
			if rounds > 0:
				line.add_child(Bits.count("timer", str(rounds), "", FM.INK, 24))
				said += ", for %d rounds" % rounds
			line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			box.add_child(Bits.still(line, said))
		var trays := FM.row([], 10)
		for side in [["give", "They give", q, p, "from", "Their bond"], ["get", "You give", p, q, "to", "Your bond"]]:
			var v := _tray(g, side[1], side[2], side[3])
			v.add_child(_read(g, o[side[0]]))
			var bond: Dictionary = o["surety"].get(side[4], {})
			if not bond.is_empty():
				var row := FM.row([FM.icon_rect("broken", 22), FM.label("Bond", 13, FM.INK, "strong"), Bits.goods(bond, false, 20)], 5)
				v.add_child(Bits.still(row, "%s\nPaid if the treaty is broken: %s" % [side[5], Words.terms(s, bond)]))
			trays.add_child(Bits.tile(v))
		box.add_child(trays)
		var id: int = o["id"]
		var turn: String = g.host_busy(["answer"]) if g._my_turn() else "Not your turn"
		var why: String = g.m.rules.dip.check(o, true)
		var yes := {"type": "answer", "id": id, "yes": true}
		var accept := Bits.act("tick_on", "Accept", func(): g.send(yes), {"why": turn if turn != "" else why, "tip": "Accept\nTake their offer as it stands", "px": 30, "sure": true})
		g.foresee_cmd(accept, yes)
		var row := FM.row([accept, Bits.act("cross", "Refuse", func(): g.send({"type": "answer", "id": id, "yes": false}),
			{"why": turn, "tip": "Refuse\nTurn their offer down", "danger": true, "px": 30, "sure": true})], 10)
		if not o.get("counter", false):
			row.add_child(Bits.act("offer", "Counter", func(): _start_counter(g, p.pid, q.pid, o),
				{"why": turn, "tip": "Counter\nAnswer with an offer of your own", "px": 30}))
		if not _composing(g, p, q):
			row.add_child(Bits.act("plus", "New", func():
				writing["%d>%d" % [p.pid, q.pid]] = true
				to_bottom = true
				g.refresh(), {"tip": "New offer\nWrite one of your own, apart from this one", "px": 30}))
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(row)
		if _composing(g, p, q):
			box.add_child(FM.rule())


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
	to_bottom = true
	g.refresh()


## The head of a tray: who hands over to whom.
static func _tray(g, word: String, from: PlayerState, to: PlayerState) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	var head := FM.row([FM.figure(g._emblem(from.civ), Vector2(28, 32)), FM.icon_rect("tri_right", 16),
		FM.figure(g._emblem(to.civ), Vector2(28, 32)), FM.title(word, 19)], 4)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Bits.still(head, "%s\nFrom %s to %s" % [word, from.civ, to.civ]))
	return v


## One side of an offer to read: goods with their numbers, then everything else as small marked chips.
static func _read(g, t: Dictionary) -> Control:
	var s: GameState = g.m.state
	var items: Array = []
	for k in Words.GOODS:
		if int(t.get(k, 0)) != 0:
			items.append(_chip([FM.icon_rect(Bits.Box.GOODS.get(k, k), 30), FM.label(str(int(t[k])), 20, FM.INK, "strong")],
				"%s\n%d in the offer" % [Words.goods_name(k), t[k]]))
	if int(t.get("rounds", 0)) > 0:
		items.append(_chip([FM.icon_rect("timer", 26), FM.label("×%d" % t["rounds"], 17, FM.INK, "strong")],
			"Over rounds\nThe goods are paid each round, for %d rounds" % t["rounds"]))
	for tid in t.get("cede", []):
		items.append(_place(g, tid, "land", "Ceded land\n" + Words.land(s, tid)))
	if t.has("settle"):
		items.append(_place(g, t["settle"], "route", "Border\nThe border at " + Words.land(s, t["settle"])))
	if t.has("merchant"):
		items.append(_chip([FM.icon_rect("caravan", 30)], "Merchant\nA captured merchant"))
	if t.has("dossier"):
		var on: String = s.players[int(t["dossier"])].civ
		items.append(_chip([FM.icon_rect("dossier", 30), FM.figure(g._emblem(on), Vector2(26, 30))], "Dossier\nOn " + on))
	for k in ["honours", "reparations", "embargo", "spare"]:
		if not t.has(k) or (k == "spare" and not t[k]):
			continue
		var said: String = Words.terms(s, {k: t[k]})
		var parts: Array = [FM.icon_rect({"honours": "honours", "reparations": "debt", "embargo": "embargo", "spare": "raze"}[k], 30)]
		if k == "embargo":
			parts.append(FM.figure(g._emblem(s.players[int(t[k])].civ), Vector2(26, 30)))
		items.append(_chip(parts, {"honours": "Honours", "reparations": "Reparations", "embargo": "Embargo", "spare": "No razing"}[k] + "\n" + said))
	if items.is_empty():
		var none := FM.label("—", 20, FM.INK_SOFT)
		none.tooltip_text = "Nothing\nNothing is asked on this side"
		items.append(none)
	var flow := Bits.flow(items, 5)
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	return flow


static func _chip(items: Array, tip: String) -> Control:
	var tile := Bits.tile(FM.row(items, 3))
	tile.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return Bits.still(tile, tip)


static func _place(g, tid: String, mark: String, tip: String) -> Control:
	var s: GameState = g.m.state
	var pic := FM.figure(FM.place(s.TTYPE.get(tid, "")), Vector2(34, 34))
	return _chip([Bits.marked(pic, mark, "", 15), FM.label(Names.place(s.T[tid]["h"]), 13, FM.INK, "strong")], tip)


static func _sent(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var s: GameState = g.m.state
	if g.online != null and g.online.c.waiting.any(func(o): return (o["kind"] == "offer" and o["args"]["offer"].get("to") == q.pid) \
			or (o["kind"] == "answer" and o["args"].get("counter", {}).get("to") == q.pid)):
		var line := FM.row([FM.icon_rect("timer", 20), FM.italic("Sending…", 13)], 5)
		box.add_child(Bits.still(line, "Sending\nYour offer is on its way"))
	var sent: Array = []
	for o in s.offers:
		if o["from"] != p.pid or o["to"] != q.pid:
			continue
		var state: Array = STATES[o["state"]]
		var words: String = state[1]
		if o.has("why"):
			words += ": " + String(o["why"])
		# the offer, with how it went as a mark on it; then what you give and what you get
		var mark := Bits.marked(FM.icon_rect("offer", 30), state[0], "", 17)
		var row := FM.row([mark, _amounts(o["give"]), FM.icon_rect("tri_right", 14), _amounts(o["get"])], 7)
		var tile := Bits.tile(row)
		tile.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		sent.append(Bits.still(tile, "Your offer\nYou give %s; you get %s: %s" % [Words.terms(s, o["give"]), Words.terms(s, o["get"]), words]))
	if not sent.is_empty():
		box.add_child(Bits.flow(sent, 6))


## The goods of one side on a line, or a dash.
static func _amounts(t: Dictionary) -> Control:
	var n: int = Words.GOODS.filter(func(k): return int(t.get(k, 0)) != 0).size()
	if n == 0:
		var none := FM.label("—", 16, FM.INK_SOFT)
		none.mouse_filter = Control.MOUSE_FILTER_PASS
		return none
	var line := Bits.goods(t, false, 18)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	line.custom_minimum_size.x = 34 * n
	return line


# ------------------------------------------------------------------ writing one
static func _compose(g, box: Control, p: PlayerState, q: PlayerState) -> void:
	var dip = g.m.rules.dip
	var d := _draft(p.pid, q.pid)
	if d["counter"] > 0:
		var head := FM.row([FM.icon_rect("offer", 24), FM.title("Counter-offer", 19)], 6)
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(Bits.still(head, "Counter-offer\nYou are answering their offer with one of your own"))
	_treaties(g, box, p, q, d)
	var bonded: bool = d["treaty"] != "" and d["treaty"] != "Peace"
	var trays := FM.row([], 10)
	for give in [true, false]:
		var v := _side(g, p, q, d, give)
		if bonded:
			_bond(g, v, d, "bond_from" if give else "bond_to",
				"Your bond, paid if you break it" if give else "Their bond, paid if they break it")
		trays.add_child(Bits.tile(v))
	box.add_child(trays)
	var offer := build(p.pid, q.pid)
	var why: String = dip.check(offer)
	if not g._my_turn():
		why = "Not your turn"
	elif g.host_busy(["offer", "answer"]) != "":
		why = g.host_busy(["offer", "answer"])
	var id: int = d["counter"]
	var cmd: Dictionary = {"type": "answer", "id": id, "yes": false, "counter": offer} if id > 0 else {"type": "offer", "offer": offer}
	var send := Bits.act("offer", "Send", func():
		var key := "%d>%d" % [p.pid, q.pid]
		_sent_drafts[key] = d.duplicate(true)
		drafts.erase(key)
		g.send(cmd), {"why": why, "tip": "%s\nAn offer can't be taken back." % ("Send counter-offer" if id > 0 else "Send offer"),
			"px": 34, "width": 96.0, "sure": true})   # no withdrawing or replacing it, so it asks
	send.name = "Send counter-offer" if id > 0 else "Send offer"
	g.foresee_cmd(send, cmd)
	var again := Bits.act("cross", "Clear", func():
		drafts.erase("%d>%d" % [p.pid, q.pid])
		g.refresh(), {"tip": "Start over\nClear what you have written", "px": 34})
	again.name = "Start over"
	var row := FM.row([send, again], 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)


## The treaties that could be signed with them now, and the chosen one's terms.
static func _treaties(g, box: Control, p: PlayerState, q: PlayerState, d: Dictionary) -> void:
	var s: GameState = g.m.state
	var dip = g.m.rules.dip
	var thirds: Array = s.players.filter(func(x): return x.pid != p.pid and x.pid != q.pid)
	var options: Array = [""]
	for kind in Content.table("DIPLOMACY")["treaties"]:
		var probe := {"from": p.pid, "to": q.pid, "treaty": {"kind": kind, "against": thirds[0].pid if not thirds.is_empty() else -1}}
		if dip.check(probe) == "":
			options.append(kind)
	if not options.has(d["treaty"]):
		d["treaty"] = ""
	var acts: Array = []
	for kind in options:
		var look: Array = TREATY_ACTS.get(kind, ["offer", kind])
		var b := Bits.act(look[0], look[1], func():
			d["treaty"] = kind
			d["rounds"] = int(Content.table("DIPLOMACY")["treaties"].get(kind, {}).get("rounds", 0))
			if kind == "Embargo" and d["against"] < 0:
				d["against"] = thirds[0].pid
			g.refresh(), {"tip": "No treaty\nOnly goods and terms" if kind == "" else "%s\nPut this treaty in the offer" % kind, "chosen": d["treaty"] == kind, "px": 30, "width": 66.0})
		b.name = "No treaty" if kind == "" else kind
		acts.append(b)
	var kinds := FM.row(acts, 4)
	var row := FM.row([kinds], 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	if d["treaty"] == "" or d["treaty"] == "Peace":
		return
	var seen := FM.row([], 4)
	row.add_child(seen)
	for open in [true, false]:
		var b := Bits.act("sight" if open else "secret", "Public" if open else "Secret", func():
			d["public"] = open
			g.refresh(), {"tip": "Public\nEveryone sees the treaty" if open else "Secret\nOnly the two of you know of it", "chosen": d["public"] == open,
				"px": 30, "width": 62.0})
		seen.add_child(b)
	var terms := FM.row([], 18)
	terms.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(terms)
	if d["treaty"] == "Embargo":
		var whom: Array = [FM.icon_rect("embargo", 26)]
		for x in thirds:
			var pid: int = x.pid
			var b := Bits.act("nations", "", func():
				d["against"] = pid
				g.refresh(), {"tip": "%s\nThe embargo is against them" % x.civ, "pic": FM.figure(g._emblem(x.civ), Vector2(34, 34)), "px": 34, "width": 46.0, "chosen": d["against"] == pid})
			b.name = x.civ
			whom.append(b)
		terms.add_child(FM.row(whom, 4))
	terms.add_child(_hours("rounds", "Treaty length", d["rounds"], 12, false, func(n):
		d["rounds"] = n
		g.refresh()))


## Rounds as a row of hourglasses, filled up to the number chosen; click one to set it. `none`: a second click on the last
## filled one empties the row.
static func _hours(name: String, tip: String, n: int, most: int, none: bool, changed: Callable) -> Control:
	var h := FM.row([], 0)
	for i in range(1, most + 1):
		var b := Button.new()
		b.name = "%s %d" % [name, i]
		b.flat = true
		b.custom_minimum_size = Vector2(22, 26)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var pic := FM.icon_rect("timer", 18)
		pic.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i > n:
			pic.modulate = Color(1, 1, 1, 0.22)
		b.add_child(pic)
		b.tooltip_text = "%s\n%d round%s" % [tip, i, "" if i == 1 else "s"]
		var value: int = 0 if none and i == n else i
		b.pressed.connect(func(): changed.call(value))
		h.add_child(b)
	var said := FM.label(str(n), 18, FM.INK if n > 0 else FM.INK_SOFT, "strong")
	said.custom_minimum_size.x = 26
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	said.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(said)
	h.tooltip_text = "%s\n%d round%s" % [tip, n, "" if n == 1 else "s"]
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	return h


## A good in a tray: click adds one, right click takes one, the wheel does both; the minus below takes one too.
static func _good(g, t: Dictionary, k: String, high: int, px: int, tip: String) -> Control:
	var n := int(t.get(k, 0))
	var step := func(by: int):
		var to := clampi(n + by, 0, maxi(n if by < 0 else high, 0))
		if to != n:
			t[k] = to
			g.refresh()
	var b := FM.button("", func(): step.call(1), "btn", 13)
	b.name = "more " + Words.goods_name(k)
	b.custom_minimum_size = Vector2(px + 26, px + 20)
	if n > 0:
		b.add_theme_stylebox_override("normal", FM.box("btn", 16, 8, FM.SKY))
	b.tooltip_text = tip
	b.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			b.accept_event()      # the wheel is for the number here, not for the list
			if ev.pressed:
				step.call(1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else -1))
	var pic := FM.icon_rect(Bits.Box.GOODS.get(k, k), px)
	pic.position = Vector2(6, 5)
	pic.size = Vector2(px, px)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if high <= 0 and n == 0:
		pic.modulate = Color(1, 1, 1, 0.35)
	b.add_child(pic)
	var num := FM.label(str(n), roundi(px * 0.62), FM.INK if n > 0 else Color(FM.INK_SOFT, 0.7), "strong")
	num.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 3)
	num.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	num.grow_vertical = Control.GROW_DIRECTION_BEGIN
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(num)
	if n > 0:
		b.add_child(_minus(Words.goods_name(k), b.custom_minimum_size.y, func(): step.call(-1)))
	return b


static func _minus(good: String, tall: float, cb: Callable) -> Button:
	var less := Button.new()
	less.name = "less " + good
	less.position = Vector2(-3, tall - 17)
	less.size = Vector2(20, 20)
	less.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	less.tooltip_text = "One less\nTake one %s away" % good
	for st in ["normal", "hover", "pressed", "focus"]:
		var disc := StyleBoxFlat.new()
		disc.bg_color = FM.SKY if st == "hover" or st == "pressed" else FM.PAPER
		disc.border_color = FM.INK
		disc.set_border_width_all(1)
		disc.set_corner_radius_all(10)
		less.add_theme_stylebox_override(st, disc)
	less.draw.connect(func(): less.draw_line(Vector2(5, 10), Vector2(15, 10), FM.INK, 2.0))
	less.pressed.connect(cb)
	return less


## Would the rules let this one term stand on its own side?
static func _valid(g, p: PlayerState, q: PlayerState, d: Dictionary, give: bool, term: Dictionary) -> bool:
	var probe := {"from": p.pid, "to": q.pid, "give" if give else "get": term}
	if d["treaty"] == "Peace":
		probe["treaty"] = {"kind": "Peace"}
	return g.m.rules.dip.check(probe) == ""


static func _side(g, p: PlayerState, q: PlayerState, d: Dictionary, give: bool) -> VBoxContainer:
	var t: Dictionary = d["give" if give else "get"]
	var giver: PlayerState = p if give else q
	var taker: PlayerState = q if give else p
	var box := _tray(g, "You give" if give else "You get", giver, taker)
	var goods := FM.row([], 4)
	goods.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in Words.GOODS:
		# their stores are hidden, so what you ask has no ceiling to read them by
		var high: int = int(p.gold if k == "gold" else p.stock.get(k, 0.0)) if give and int(t.get("rounds", 0)) == 0 else 99
		var tip: String = "%s\nClick adds one, right click takes one away" % Words.goods_name(k)
		if give and high < 99:
			tip += "\nYou have %d" % high
		goods.add_child(_good(g, t, k, high, 30, tip))
	box.add_child(goods)
	if Words.GOODS.any(func(k): return int(t.get(k, 0)) > 0):
		var line := _hours("Over rounds" if give else "Over rounds get",
			"Paid each round", int(t.get("rounds", 0)), 8, true, func(n):
				t["rounds"] = n
				g.refresh())
		box.add_child(line)
	var other: Array = []
	_land(g, other, p, q, d, t, giver)
	_disputes(g, other, p, q, d, give, t)
	_one_off(g, other, p, q, d, give, t, giver, taker)
	if not other.is_empty():
		var flow := Bits.flow(other, 4)
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
		box.add_child(flow)
	# what a peace of these terms costs in war score
	if d["treaty"] == "Peace":
		var need: int = g.m.rules.dip.price(t)
		if need > 0:
			var have: int = g.m.rules.dip.war_score(taker.pid, giver.pid)
			var line := Bits.count("war", "%d/%d" % [have, need], "War score\n%s %d; these terms need %d and the upper hand" \
				% ["Theirs is" if give else "Yours is", have, need], FM.RED if have < need else FM.INK)
			line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			box.add_child(line)
	return box


## Land is chosen on the map; only what could be ceded can be clicked.
static func _land(g, out: Array, p: PlayerState, q: PlayerState, d: Dictionary, t: Dictionary, giver: PlayerState) -> void:
	var s: GameState = g.m.state
	for tid in t.get("cede", []):
		var b := Bits.act("land", Names.place(s.T[tid]["h"]), func():
			t["cede"].erase(tid)
			g.refresh(), {"tip": "Ceded land\n%s is in the offer\nClick to take it out" % Words.land(s, tid), "pic": FM.figure(FM.place(s.TTYPE.get(tid, "")), Vector2(30, 30)),
				"px": 30, "chosen": true})
		b.name = "Remove " + Words.land(s, tid)
		var x := FM.icon_rect("cross", 14)
		x.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 3)
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(x)
		out.append(b)
	var side := giver == p
	var allowed := func(tid: String) -> bool: return g.m.rules.owner_of(tid) == giver.pid and not t.get("cede", []).has(tid) and _valid(g, p, q, d, side, {"cede": [tid]})
	if not g.m.rules.territories_of(giver.pid).any(allowed):
		return
	var word := "Add land you give" if giver == p else "Add land you want"
	var add := Bits.act("land", "Land", func():
		g.pick_place("Click the territory to be ceded", allowed, func(tid):
			keep = true
			if not t.has("cede"):
				t["cede"] = []
			t["cede"].append(tid)
			g._open_menu("Nations")), {"tip": word + "\nChoose it on the map", "px": 30, "width": 62.0})
	add.name = word
	var plus := FM.icon_rect("plus", 14)
	plus.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 3)
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add.add_child(plus)
	out.append(add)


static func _disputes(g, out: Array, p: PlayerState, q: PlayerState, d: Dictionary, give: bool, t: Dictionary) -> void:
	var s: GameState = g.m.state
	if g.m.rules.settle == null:
		return
	for x in g.m.rules.settle.disputes():
		var tid: String = x["tid"]
		if not _valid(g, p, q, d, give, {"settle": tid}):
			continue
		var word := "Yield" if give else "Claim"
		out.append(_toggle(g, t, "settle", tid, "route", word, "%s border\nAt %s" % [word, Words.land(s, tid)],
			{"pic": FM.figure(FM.place(s.TTYPE.get(tid, "")), Vector2(30, 30))}))


## A term as an icon that is in the offer or not.
static func _toggle(g, t: Dictionary, key: String, value: Variant, icon: String, word: String, tip: String, extra := {}) -> Button:
	var on: bool = t.has(key) and t[key] == value
	var d := {"tip": tip, "px": 30, "chosen": on, "width": 62.0}
	d.merge(extra)
	var b := Bits.act(icon, word, func():
		if on:
			t.erase(key)
		else:
			t[key] = value
		g.refresh(), d)
	b.name = tip.replace("\n", " ")
	b.toggle_mode = true
	b.button_pressed = on
	if on:
		var tick := FM.icon_rect("tick_on", 16)
		tick.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 3)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tick)
	return b


static func _one_off(g, out: Array, p: PlayerState, q: PlayerState, d: Dictionary, give: bool, t: Dictionary,
		giver: PlayerState, taker: PlayerState) -> void:
	var s: GameState = g.m.state
	for r in s.trade:
		if r["state"] == "captured" and _valid(g, p, q, d, give, {"merchant": r["id"]}):
			out.append(_toggle(g, t, "merchant", r["id"], "caravan", "Merchant", "Merchant\n%s captured merchant (%s)" % [
				"Return the" if give else "Ask for your", Words.land(s, r["to"])]))
	# you can pass on what you know; what they know is not yours to see
	if give:
		for pid in p.dossiers:
			if _valid(g, p, q, d, true, {"dossier": pid}):
				out.append(_toggle(g, t, "dossier", pid, "dossier", "Dossier", "Dossier\nShare what you know of " + s.players[pid].civ,
					{"badge": g._emblem(s.players[pid].civ)}))
	if d["treaty"] == "Peace":
		for term in [["honours", "honours", "Honours", "Honours\n2 points (war score 4)"],
				["reparations", "debt", "Reparations", "Reparations\nWar score 3"]]:
			if _valid(g, p, q, d, give, {term[0]: 1}):
				out.append(_toggle(g, t, term[0], 1, term[1], term[2], term[3]))
		for x in s.players:
			if x != p and x != q and _valid(g, p, q, d, give, {"embargo": x.pid}):
				out.append(_toggle(g, t, "embargo", x.pid, "embargo", "Embargo", "Embargo\n%s embargo %s (war score 2)" % [
					"You" if give else "They", x.civ], {"badge": g._emblem(x.civ)}))
	elif g.m.rules.at_war(p.pid, q.pid):
		out.append(_toggle(g, t, "spare", true, "raze", "Spare", "No razing\n%s not to raze" % ("You promise" if give else "They promise")))


static func _bond(g, box: Control, d: Dictionary, key: String, title: String) -> void:
	var t: Dictionary = d[key]
	var head := FM.row([FM.icon_rect("broken", 20), FM.label("Bond", 13, FM.INK, "strong")], 4)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(Bits.still(head, "Bond\n" + title))
	var goods := FM.row([], 4)
	goods.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in Words.GOODS:
		goods.add_child(_good(g, t, k, 99, 22, "%s\n%s" % [title, Words.goods_name(k)]))
	box.add_child(goods)
