## The Wonders popup: the Veil, wonders, circles, relics and Rifts as stat cards, and the old kingdoms as a table.
extends RefCounted

const Names := preload("res://ui/names.gd")
const Cards := preload("res://ui/unit_card.gd")

const CARD_W := 270.0
## name -> [art set, picture]
const PICTURES := {
	"The Ancient Wall": ["landmarks", "The Ancient Wall"], "The Geometric Sealed Door": ["landmarks", "The Door"],
	"The Hole into the Dark": ["landmarks", "The Hole"], "The Forgotten City": ["landmarks", "Ruins of Aio"],
	"The Kaleidoscopic Refractions": ["landmarks", "Crystal Spires"], "The Drowned Observatory": ["works", "observatory"],
	"The Imperial Mint": ["works", "foundry"], "The Bridge of Olt": ["works", "bridge"],
	"The Veil Gate": ["wonders", "Mirror of the Fey Court"], "The Granaries of Aio": ["works", "mill"],
	"Sorcerer's Tower": ["wonders", "Lightning Tower"], "Druid Circle": ["events", "stone circle"],
	"Storm-Callers' Conclave": ["events", "veil storm"], "Clerics' Order": ["events", "ritual"],
	"Wizard University": ["works", "university"], "Alchemists' Guild": ["works", "foundry"],
	"Hedge-Wizards' Lodge": ["events", "ritual"], "Fey-Touched Grove": ["events", "veil mist"],
	"Necromancers' Crypt": ["events", "ritual"], "Crow Witches' Coven": ["events", "veil mist"],
	"Astrologers' Observatory": ["works", "observatory"], "Runecarvers' Hall": ["events", "stone circle"],
}
## what a price is paid in -> icon
const PAY_ICON := {"energy": "energy", "gold": "gold", "Grain": "grain", "Materiel": "steel", "Luxuries": "lux", "Fuel": "fuel",
	"renown": "renown", "disorder": "morale", "unit": "infantry"}


static func fill(g, box: Control, p: PlayerState) -> void:
	var page := _margin(box)
	_veil(g, page)
	_rifts(g, page)
	_wonders(g, page, p)
	_circles(g, page, p)
	_relics(g, page, p)
	_kingdoms(g, page, p)


# ------------------------------------------------------------------ the Veil and Rifts
static func _veil(g, box: Control) -> void:
	var s: GameState = g.m.state
	var q: Dictionary = Content.table("MAGIC")
	var full := float(q["reserve"]) + float(q["reserve_per_player"]) * s.seats
	g._h(box, "The Veil Reserve", 20)
	var tip := "Shared by the whole world and never refilled. At 0 there are no more rites, magic units or Rifts, and open Rifts fall shut."
	var meter := FM.meter(s.veil, full, FM.VIOLET, Vector2(0, 18))
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := FM.row([FM.icon_rect("m_veil", 26), meter, FM.label("%d of %d" % [int(s.veil), int(full)], 17, FM.INK, "strong")], 8)
	_tip(row, tip)
	box.add_child(row)
	if s.veil <= 0.0:
		g._line(box, "The Veil has failed.", 15, FM.RED)


static func _rifts(g, box: Control) -> void:
	var s: GameState = g.m.state
	var rifts: Array = g.m.rules.veil.rifts()
	g._h(box, "Rifts", 20)
	if rifts.is_empty():
		g._line(box, "No Rift is open.", 14, FM.INK_SOFT, "italic")
		return
	var every := int(Content.table("MAGIC")["strike_every"])
	var flow := _flow(box)
	for tid in rifts:
		var rift: Dictionary = s.T[tid]["rift"]
		var v := _card(flow, _place(s, tid))
		_picture(v, ArtMap.tex("events", "rift"))
		Cards._stat(v, "s_power", "Horror", rift["strength"], Cards.FULL["strength"] * 0.5, "Its strength. It grows each Upkeep; any army may march in against it.", true)
		var target: String = rift["target"]
		if target == "":
			v.add_child(Cards._note("Target not shown yet"))
		else:
			var left: int = every - int(rift["age"]) % every
			_mark(v, Cards.Mark.new(), false, "Strikes %s" % _place(s, target), "The land it strikes.", true)
			_fact(v, "timer", "It strikes in %d round%s" % [left, "" if left == 1 else "s"], "Counting this round's Upkeep.")
		var foot := _foot(v)
		foot.add_child(_show(g, tid))
		if target != "":
			var to := _show(g, target)
			to.text = "Target"
			foot.add_child(to)


# ------------------------------------------------------------------ wonders
static func _wonders(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var table: Dictionary = Content.table("WONDERS4")
	var cost: Dictionary = Content.table("WONDER_RULES")["cost"]
	g._h(box, "Wonders", 20)
	var hidden := 0
	var flow := _flow(box)
	var tids: Array = s.wonders.keys()
	tids.sort()
	for tid in tids:
		var w: Dictionary = s.wonders[tid]
		if not w["found"]:
			hidden += 1
			continue
		var def: Dictionary = table[w["name"]]
		var restored: bool = w["restored"]
		var v := _card(flow, w["name"])
		_art(v, w["name"])
		_holder_row(g, v, tid)
		if s.occ.has(tid):
			_mark(v, Cards.Mark.new(), false, "Occupied: no power", "It gives nothing to anyone while occupied.", true)
		Cards._rule(v)
		_mark(v, Cards.Mark.new(), true, def["held_short"], "Held: " + def["held_text"], not restored)
		_mark(v, Gold.new(), true, def["restored_short"], "Restored: " + def["restored_text"], restored)
		if not restored:
			Cards._price(v, cost)
			v.get_child(v.get_child_count() - 1).tooltip_text = "What restoring costs."
		var foot := _foot(v)
		foot.add_child(_show(g, tid))
		if not restored and rules.won.holder(tid) == p.pid:
			var check: Dictionary = rules.won.check_restore(p, tid)
			_action(g, foot, v, "Start the project" if check["project"] else "Restore", check["why"], {"type": "restore", "tid": tid})
	_hidden(g, box, hidden, "wonder")


# ------------------------------------------------------------------ circles
static func _circles(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var veil = g.m.rules.veil
	var q: Dictionary = Content.table("MAGIC")
	g._h(box, "Magic circles", 20)
	if not q["may_cast"].has(veil.stance(p)):
		g._line(box, "Our nation does not court circles.", 14, FM.INK_SOFT, "italic")
	var hidden := 0
	var flow := _flow(box)
	var tids: Array = veil.circles()
	tids.sort()
	for tid in tids:
		var c: Dictionary = s.T[tid]["circle"]
		if not c["found"]:
			hidden += 1
			continue
		var def: Dictionary = Content.table("CIRCLES4")[c["name"]]
		var allied: bool = veil.allied_circles(p).has(tid)
		var v := _card(flow, c["name"])
		_art(v, c["name"])
		_holder_row(g, v, tid)
		var favour := FM.row([FM.label("Favour", 16), _pips(int(c["favour"].get(p.pid, 0)), int(q["allied_at"]))], 8)
		if allied:
			favour.add_child(FM.label("Allied", 16, FM.GREEN.darkened(0.25), "strong"))
		_tip(favour, "Court it %d times and its Rite card is ours." % q["allied_at"])
		v.add_child(favour)
		Cards._stat(v, "m_veil", "Strain", int(s.T[tid].get("strain", 0)), q["rift_at"], "At %d the land tears into a Rift." % q["rift_at"], true)
		Cards._rule(v)
		_rite(v, veil.rite_veil(false), def["rite_short"], "Rite (%d Energy): %s" % [q["court_energy"], def["text"]])
		_rite(v, veil.rite_veil(true), def["over_short"], "Overcast: %s" % def["over_text"])
		if not allied:
			var price := {"energy": int(q["court_energy"])}
			price.merge(def["demand"])
			_pay(v, price, "Courting costs %d Energy and %s." % [q["court_energy"], def["demand_text"]])
		var foot := _foot(v)
		foot.add_child(_show(g, tid))
		if not allied:
			_action(g, foot, v, "Court", veil.why_court(p, tid), {"type": "court", "tid": tid})
	_hidden(g, box, hidden, "circle")


static func _rite(v: Control, spent: int, label: String, tip: String) -> void:
	var num := FM.label(str(spent), 17, FM.VIOLET, "strong")
	num.custom_minimum_size.x = 14
	var row := FM.row([FM.icon_rect("m_veil", 22), num, FM.label(label, 15)], 6)
	_tip(row, tip)
	v.add_child(row)


static func _pay(v: Control, price: Dictionary, tip: String) -> void:
	Cards._rule(v)
	var row := FM.row([], 4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in price:
		row.add_child(FM.icon_rect(PAY_ICON[k], 22))
		row.add_child(FM.label("%d  " % int(price[k]), 16, FM.INK, "strong"))
	_tip(row, tip)
	v.add_child(row)


# ------------------------------------------------------------------ relics
static func _relics(g, box: Control, p: PlayerState) -> void:
	g._h(box, "Our relics", 20)
	if p.relics.is_empty():
		g._line(box, "None held.", 14, FM.INK_SOFT, "italic")
		return
	var flow := _flow(box)
	for name in p.relics:
		var def: Dictionary = Content.table("RELICS4")[name]
		var v := _card(flow, name)
		_mark(v, Gold.new(), true, def["short"], def["text"], true)
		_fact(v, "vp", "1 point", "Each relic held is worth 1 point.")


# ------------------------------------------------------------------ old kingdoms
static func _kingdoms(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var king = g.m.rules.king
	var q: Dictionary = Content.table("KINGDOMS")
	g._h(box, "The old kingdoms", 20)
	if s.minors.is_empty():
		g._line(box, "None are left.", 15, FM.INK_SOFT, "italic")
		return
	var list := FM.table(7, [], 8)
	box.add_child(list)
	var heads := [["", ""], ["Kingdom", ""],
		["Standing", "%d Gold of arrears buys +%d standing and +%d Renown." % [q["arrears_gold"], q["arrears_relation"], q["arrears_renown"]]],
		["Patron", "The highest standing of %d or more." % q["patron_at"]], ["Lands", "Territories it holds."], ["", ""],
		["", "A Patron at %d for %d rounds may annex a kingdom of %d territories or fewer." % [q["annex_at"], q["annex_rounds"], q["annex_max"]]]]
	for h in heads:
		var head := FM.label(h[0].to_upper(), 13, FM.INK_SOFT, "strong")
		head.tooltip_text = h[1]
		head.mouse_filter = Control.MOUSE_FILTER_PASS
		list.add_child(head)
	var names: Array = s.minors.duplicate()
	# the ones we deal with first, then the ones we have seen
	names.sort_custom(func(a, b):
		return [-s.get_rel(p.pid, a), 0 if _seen(s, p, a) else 1, Names.kingdom(a)] < [-s.get_rel(p.pid, b), 0 if _seen(s, p, b) else 1, Names.kingdom(b)])
	for k in names:
		var seen := _seen(s, p, k)
		var lands: Array = king.territories(k) if seen else []
		list.add_child(_crest(k))
		var name := FM.label(Names.kingdom(k), 15, FM.INK, "strong")
		name.custom_minimum_size.x = 180
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(name)
		var standing := FM.row([_pips(s.get_rel(p.pid, k), 10, 11.0)], 0)
		_tip(standing, "Standing %d of 10" % s.get_rel(p.pid, k))
		list.add_child(standing)
		var patron: int = king.patron(k)
		if patron < 0:
			list.add_child(FM.label("—", 15, FM.INK_SOFT))
		else:
			var c := _crest(s.players[patron].civ)
			c.tooltip_text = "Us" if patron == p.pid else s.players[patron].civ
			list.add_child(c)
		var land := FM.row([FM.label(str(lands.size()) if seen else "?", 15, FM.INK, "strong")], 6)
		if not lands.is_empty():
			var to := _show(g, lands[0])
			to.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			land.add_child(to)
		if not seen:
			_tip(land, "Lands not found yet.")
		list.add_child(land)
		var pay := VBoxContainer.new()
		pay.alignment = BoxContainer.ALIGNMENT_CENTER
		list.add_child(pay)
		_action(g, pay, null, "Pay %d Gold" % q["arrears_gold"], king.why_arrears(p, k), {"type": "arrears", "kingdom": k})
		var take := VBoxContainer.new()
		take.custom_minimum_size.x = 170
		list.add_child(take)
		# the reason is written out only for our own clients; elsewhere it waits in the tooltip
		_action(g, take, take if patron == p.pid else null, "Annex (%d Gold)" % king.annex_cost(k) if seen else "Annex",
			king.why_annex(p, k), {"type": "annex", "kingdom": k})


static func _seen(s: GameState, p: PlayerState, k: String) -> bool:
	var mem: Dictionary = s.explored.get(p.pid, {})
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["owner"] < 0 and r["npc"] == k:
			for tid in r["terr"]:
				if s.mhex.hexes_of.get(tid, []).any(func(i): return mem.has(s.mhex.keys[i])):
					return true
	return false


# ------------------------------------------------------------------ parts
static func _place(s: GameState, tid: String) -> String:
	return Names.place(s.T[tid]["h"])


static func _margin(box: Control) -> VBoxContainer:
	# keeps the right edge clear of the popup's scroll bar
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_right", 18)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)
	return v


static func _flow(box: Control) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.alignment = FlowContainer.ALIGNMENT_CENTER
	f.add_theme_constant_override("h_separation", 10)
	f.add_theme_constant_override("v_separation", 10)
	box.add_child(f)
	return f


## A plate in the unit cards' style, as tall as its neighbours in the row.
static func _card(flow: Control, title: String) -> VBoxContainer:
	var v: VBoxContainer = Cards._plate(title)
	var plate: Control = v.get_meta("plate")
	plate.custom_minimum_size.x = CARD_W
	plate.size_flags_vertical = Control.SIZE_FILL
	flow.add_child(plate)
	return v


## One line of icon and words.
static func _fact(v: Control, icon: String, text: String, tip: String) -> void:
	var row := FM.row([FM.icon_rect(icon, 22), FM.label(text, 16, FM.INK, "strong")], 6)
	_tip(row, tip)
	v.add_child(row)


static func _picture(v: Control, t: Texture2D) -> void:
	if t != null:
		v.add_child(Cards._art(t, 84))


static func _art(v: Control, name: String) -> void:
	if PICTURES.has(name):
		_picture(v, ArtMap.tex(PICTURES[name][0], PICTURES[name][1]))


## Buttons sit at the bottom of the card, however much is above them.
static func _foot(v: Control) -> HBoxContainer:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	Cards._rule(v)
	var h := FM.row([], 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	return h


## A crest, or the nations' medal for a realm without one.
static func _crest(civ: String) -> Control:
	var t := ArtMap.crest(civ)
	var c: Control = FM.figure(t, Vector2(28, 30)) if t != null else Cards._medal("m_nations")
	c.tooltip_text = Names.kingdom(civ)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	return c


## Who holds the land: crest and name, and where it is.
static func _holder_row(g, v: Control, tid: String) -> void:
	var s: GameState = g.m.state
	var o: int = g.m.rules.owner_of(tid)
	var k: String = g.m.rules.king.kingdom_of(tid)
	var who := "Unclaimed"
	var crest: Control = null
	if o >= 0:
		who = "Ours" if o == g.me else Names.short(s.players[o].civ)
		crest = _crest(s.players[o].civ)
	elif k != "":
		who = Names.kingdom(k)
		crest = _crest(k)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for l in [FM.label(who, 15, FM.INK, "strong"), FM.italic(_place(s, tid), 14)]:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(l)
	var row := FM.row([words], 8)
	if crest != null:
		row.add_child(crest)
		row.move_child(crest, 0)
	row.tooltip_text = "%s, in %s" % [who, _place(s, tid)]
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(row)


## A mark and a short label; dimmed while it doesn't apply.
static func _mark(v: Control, mark: Control, good: bool, text: String, tip: String, live: bool) -> void:
	mark.good = good
	mark.custom_minimum_size = Vector2(16, 18)
	var row := FM.row([mark, FM.label(text, 15, FM.INK, "strong" if live else "body")], 6)
	row.modulate.a = 1.0 if live else 0.6
	_tip(row, tip)
	v.add_child(row)


static func _tip(c: Control, text: String) -> void:
	Cards._tip(c, text)


static func _pips(filled: int, count: int, d := 14.0) -> Control:
	var c := Pips.new()
	c.filled = filled
	c.count = count
	c.d = d
	c.custom_minimum_size = Vector2(count * (d + 2.0), d + 2.0)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func _hidden(g, box: Control, n: int, what: String) -> void:
	if n > 0:
		g._line(box, "%d %s%s not found yet." % [n, what, "" if n == 1 else "s"], 15, FM.INK_SOFT, "italic")


static func _show(g, tid: String) -> Button:
	var b := FM.button("Map", func(): g.show_place(tid), "btn", 14)
	b.tooltip_text = "Show on the map"
	return b


## A button that sends cmd, greyed when it can't be done; the reason goes under `note`, if given, and in the tooltip.
static func _action(g, at: Control, note: Control, text: String, why: String, cmd: Dictionary) -> void:
	if not g._my_turn():
		why = "Wait for your turn to plan."
	elif why == "" and g.host_busy([cmd["type"]]) != "":
		why = g.host_busy([cmd["type"]])
	var b := FM.button(text, func(): g.send(cmd), "btn", 14)
	b.disabled = why != ""
	b.tooltip_text = why
	at.add_child(b)
	if why != "" and note != null:
		var l := FM.wrap(FM.italic(why, 13), 0 if note != at else 100)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_child(l)


## The restored power's mark: the same triangle in gold.
class Gold extends Cards.Mark:
	func _draw() -> void:
		var m := size * 0.5
		var pts := PackedVector2Array([m + Vector2(0, -5), m + Vector2(6, 4), m + Vector2(-6, 4)])
		draw_colored_polygon(pts, FM.GOLD)
		pts.append(pts[0])
		draw_polyline(pts, FM.INK, 1.2, true)


## Inked dots, filled up to `filled`.
class Pips extends Control:
	var filled := 0
	var count := 2
	var d := 14.0

	func _draw() -> void:
		for i in count:
			var at := Vector2(i * (d + 2.0) + d * 0.5 + 1.0, size.y * 0.5)
			draw_circle(at, d * 0.5 - 0.5, FM.VIOLET if i < filled else FM.SHADE)
			draw_arc(at, d * 0.5 - 0.5, 0, TAU, 20, FM.INK, 1.2, true)
