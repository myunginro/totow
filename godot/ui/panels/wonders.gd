## The Wonders popup: the Veil and Rifts, wonders, circles, relics and the old kingdoms, as picture tiles.
extends RefCounted

const Names := preload("res://ui/names.gd")
const Bits := preload("res://ui/bits.gd")

## name -> [art set, picture]
const PICTURES := {
	"The Ancient Wall": ["landmarks", "The Ancient Wall"], "The Geometric Sealed Door": ["landmarks", "The Door"],
	"The Hole into the Dark": ["landmarks", "The Hole"], "The Forgotten City": ["landmarks", "Ruins of Aio"],
	"The Kaleidoscopic Refractions": ["landmarks", "Crystal Spires"], "The Drowned Observatory": ["works", "observatory"],
	"The Imperial Mint": ["works", "foundry"], "The Bridge of Olt": ["works", "bridge"],
	"The Veil Gate": ["wonders", "Mirror of the Fey Court"], "The Granaries of Aio": ["works", "mill"],
}
## what a wonder, relic or rite does -> [icons, how its number is written: "+" signed, "n" plain, "" not at all]
const EFFECTS := {
	"no_column_entry": [["locked", "move"], ""], "walls": [["walls"], "+"], "works": [["works"], "+"], "gold": [["gold"], "+"],
	"Grain": [["grain"], "+"], "relic_on_restore": [["honours"], "+"], "draw": [["card"], "+"], "strain": [["veil", "up"], ""],
	"sight": [["sight"], "n"], "voyage_choice": [["voyage"], ""], "levy_gold": [["levy", "gold"], "+"], "bridge": [["route"], ""],
	"random_good": [["goods"], "+"], "reputation_every": [["reputation", "timer"], "n"], "strain_less": [["veil", "down"], ""],
	"rift_edge": [["veil", "edge"], "+"], "no_hunger": [["hungry", "cross"], ""], "army_edge": [["men", "edge"], "+"],
	"blight": [["restless"], ""], "fleet_move": [["ship", "move"], "+"], "storm": [["ship", "locked"], ""],
	"resolve_issue": [["resolve"], ""], "close_rift": [["veil", "cross"], ""], "calm": [["restless", "cross"], "n"],
	"heal": [["veil", "down"], "n"], "raise": [["militia"], "n"], "wreck": [["raze"], ""], "see": [["sight"], ""],
	"reveal_wonder": [["wonders"], ""], "energy": [["energy"], "+"], "favour_fast": [["favour", "down"], ""],
	"energy_keep": [["energy", "carry"], ""], "energy_every": [["energy", "timer"], "n"], "retain_hand": [["card", "carry"], ""],
	"card_limit": [["card", "locked"], "n"]}
const CAMPAIGN_WONDER_TEXT := {
	"The Hole into the Dark": ["No local benefit while unrestored.", "Adds 1 strain to the site at each Upkeep."],
	"The Imperial Mint": ["No local benefit while unrestored.", "+1 Gold each Upkeep."],
	"The Drowned Observatory": ["Sight 4 around it.", "Sight 4 around it."],
}
## what a circle asks that is not a good -> icon
const DEMAND_ICON := {"disorder": "restless", "unit": "infantry"}


static func art(name: String) -> Texture2D:
	return ArtMap.tex(PICTURES[name][0], PICTURES[name][1]) if PICTURES.has(name) else null


static func wonder_text(g, name: String, restored: bool) -> String:
	if g.m.rules.has_v65_rules() and CAMPAIGN_WONDER_TEXT.has(name):
		return CAMPAIGN_WONDER_TEXT[name][int(restored)]
	return Content.table("WONDERS4")[name]["restored_text" if restored else "held_text"]


static func fill(g, box: Control, p: PlayerState) -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	box.add_child(page)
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
	var bar := VeilBar.new()
	bar.share = clampf(s.veil / maxf(full, 1.0), 0.0, 1.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := FM.row([FM.icon_rect("veil", 34), FM.icon_rect("broken", 20), bar, Bits.figure_text("%d/%d" % [int(maxf(s.veil, 0)), int(full)], 18)], 8)
	box.add_child(Bits.still(row, "The Veil Reserve: %d of %d. Shared by the whole world and never refilled. At 0 (the broken end) there are no more rites, magic units or Rifts, and open Rifts fall shut.%s%s" % [
		int(maxf(s.veil, 0)), int(full), " The Veil has failed." if s.veil <= 0.0 else "", "\nNo Rift is open." if g.m.rules.veil.rifts().is_empty() else ""]))


static func _rifts(g, box: Control) -> void:
	var s: GameState = g.m.state
	var rifts: Array = g.m.rules.veil.rifts()
	if rifts.is_empty():
		return
	g._h(box, "Rifts", 18)
	var every := int(Content.table("MAGIC")["strike_every"])
	var flow := _flow(box)
	for tid in rifts:
		var rift: Dictionary = s.T[tid]["rift"]
		var v := _tile(flow, _place(s, tid), 250)
		_picture(v, ArtMap.tex("events", "rift"), 84)
		var target: String = rift["target"]
		var left: int = every - int(rift["age"]) % every
		var nums := _centre_row([_num("strength", int(rift["strength"])), _num("timer", left)])
		v.add_child(Bits.still(nums, "Horror of strength %d. It grows each Upkeep; any army may march in against it.\n%s" % [rift["strength"],
			"It strikes %s in %d round%s, counting this round's Upkeep." % [_place(s, target), left, "" if left == 1 else "s"] if target != "" else "Target not shown yet."]))
		var foot := _centre_row([_pin(g, tid)])
		if target != "":
			var to := _pin(g, target)
			foot.add_child(FM.icon_rect("tri_right", 16))
			foot.add_child(to)
			to.tooltip_text = "Show its target, %s, on the map" % _place(s, target)
		v.add_child(foot)


# ------------------------------------------------------------------ wonders
static func _wonders(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var table: Dictionary = Content.table("WONDERS4")
	var cost: Dictionary = Content.table("WONDER_RULES")["cost"]
	g._h(box, "Wonders", 18)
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
		var v := _tile(flow, w["name"], 232)
		var pic := _picture(v, art(w["name"]), 86)
		if s.occ.has(tid) and pic != null:
			Bits.marked(pic, "occupied", "Occupied: it gives nothing to anyone.", 26)
		_holder_row(g, v, tid)
		for key in ["held", "restored"]:
			var effect: Dictionary = def[key].duplicate()
			if rules.has_v65_rules():
				for old in ["draw", "levy_gold", "voyage_choice"]:
					effect.erase(old)
				if key == "held" and effect.is_empty():
					continue
			var text: String = key.capitalize() + " · " + wonder_text(g, w["name"], key == "restored")
			v.add_child(_power("hold" if key == "held" else "upgrade", effect, text,
				restored == (key == "restored"), def[key + "_short"]))
		_gap(v)
		var foot := _centre_row([_pin(g, tid)])
		if not restored:
			if rules.won.holder(tid) == p.pid:
				var check: Dictionary = rules.won.check_restore(p, tid)
				var word := "Project" if check["project"] else "Restore"
				foot.add_child(_act(g, "develop", word, check["why"], {"type": "restore", "tid": tid},
					{"price": cost, "tip": "Start the project" if check["project"] else "Restore it"}))
			else:
				var price := Bits.goods(cost, false, 18)
				price.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				price.custom_minimum_size.x = 120
				price.tooltip_text = "What restoring costs."
				foot.add_child(price)
		v.add_child(foot)
	_hidden(flow, hidden, "wonder")


## One state of a wonder: a shield (held) or an upgrade (restored), then what it gives; faint while it doesn't apply.
static func _power(mark: String, effect: Dictionary, tip: String, live: bool, short: String) -> Control:
	var row := _centre_row([FM.icon_rect(mark, 20)])
	_effects(row, effect, short)
	var c := Bits.chip([row], tip, FM.SKY.lightened(0.55) if live else Color.WHITE)
	if not live:
		row.modulate.a = 0.55
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


static func _effects(row: Control, effect: Dictionary, short: String) -> void:
	for k in effect:
		var v: Variant = effect[k]
		if k == "gain":
			for good in v:
				row.add_child(FM.icon_rect(Bits.Box.GOODS.get(good, good), 22))
				row.add_child(Bits.figure_text("+%d" % int(v[good]), 14))
			continue
		if not EFFECTS.has(k):
			row.add_child(Bits.figure_text(short, 12))
			return
		var how: Array = EFFECTS[k]
		for i in how[0]:
			row.add_child(FM.icon_rect(i, 22))
		if how[1] != "":
			var n := int(v)
			var said := "all" if n >= 99 else str(n) if how[1] == "n" else "+%d" % n
			row.add_child(Bits.figure_text(said, 14))


# ------------------------------------------------------------------ circles
static func _circles(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var veil = g.m.rules.veil
	var q: Dictionary = Content.table("MAGIC")
	g._h(box, "Magic circles", 18)
	var may: bool = q["may_cast"].has(veil.stance(p))
	if not may:
		box.add_child(Bits.still(FM.row([FM.icon_rect("locked", 22), FM.italic("Our nation does not court circles.", 14)], 6), ""))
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
		var v := _tile(flow, c["name"], 306)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		var pic := FM.figure(FM.place("Circle"), Vector2(62, 62))
		if allied:
			Bits.marked(pic, "alliance", "Allied: its Rite card is ours.", 24)
		head.add_child(pic)
		var side := VBoxContainer.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_holder_row(g, side, tid)
		var favour := FM.row([Bits.pips("favour", int(c["favour"].get(p.pid, 0)), int(q["allied_at"]), "", 22)], 4)
		side.add_child(Bits.still(favour, "Favour %d of %d%s. Court it %d times and its Rite card is ours." % [int(c["favour"].get(p.pid, 0)),
			q["allied_at"], " · Allied" if allied else "", q["allied_at"]]))
		var strain := int(s.T[tid].get("strain", 0))
		var load_ := FM.row([FM.icon_rect("veil", 20), FM.meter(strain, q["rift_at"], FM.RED, Vector2(80, 11)), Bits.figure_text("%d/%d" % [strain, q["rift_at"]], 14)], 4)
		side.add_child(Bits.still(load_, "Strain %d. At %d the land tears into a Rift." % [strain, q["rift_at"]]))
		head.add_child(side)
		v.add_child(head)
		var rites := HBoxContainer.new()
		rites.add_theme_constant_override("separation", 6)
		var rite_cost := "%d Veil" % veil.rite_veil(false)
		if not g.m.rules.has_v65_rules():
			rite_cost = "%d Energy, " % q["court_energy"] + rite_cost
		rites.add_child(_rite(veil.rite_veil(false), false, def["rite"], def["rite_short"], "Rite (%s): %s" % [rite_cost, def["text"]]))
		rites.add_child(_rite(veil.rite_veil(true), true, def["over"], def["over_short"], "Overcast (%d Veil): %s" % [veil.rite_veil(true), def["over_text"]]))
		v.add_child(rites)
		_gap(v)
		var foot := _centre_row([_pin(g, tid)])
		if not allied:
			var price: Dictionary = {}
			var other := FM.row([], 3)
			for k in def["demand"]:
				if Bits.Box.GOODS.has(k):
					price[k] = def["demand"][k]
				else:
					other.add_child(FM.icon_rect(DEMAND_ICON.get(k, "short"), 24))
					other.add_child(Bits.figure_text(str(int(def["demand"][k])), 15))
			if other.get_child_count() > 0:
				foot.add_child(Bits.still(other, "The circle asks: " + def["demand_text"]))
			else:
				other.free()
			var court_tip := "Courting costs %d Energy and %s." % [q["court_energy"], def["demand_text"]]
			var energy := int(q["court_energy"])
			if g.m.rules.has_v65_rules():
				energy = -1
				price = veil.court_cost(c["name"])
				court_tip = "Courting requires 1 Works and %s." % def["demand_text"]
			foot.add_child(_act(g, "favour", "Court", veil.why_court(p, tid), {"type": "court", "tid": tid},
				{"price": price, "cost": energy, "tip": court_tip}))
		v.add_child(foot)
	_hidden(flow, hidden, "circle")


static func _rite(spent: int, over: bool, effect: Dictionary, short: String, tip: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	var head := _centre_row([FM.icon_rect("rite", 30)])
	if over:
		head.add_child(FM.icon_rect("up", 16))
	head.add_child(FM.icon_rect("veil", 18))
	head.add_child(Bits.figure_text("−%d" % spent, 14, FM.VIOLET))
	v.add_child(head)
	var row := Bits.flow([], 3)
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	for k in effect:
		var one := FM.row([], 1)
		_effects(one, {k: effect[k]}, short)
		row.add_child(one)
	v.add_child(row)
	var t := Bits.tile(v)
	Bits.still(t, Bits.Box.wrapped(tip))
	return t


# ------------------------------------------------------------------ relics
static func _relics(g, box: Control, p: PlayerState) -> void:
	if p.relics.is_empty():
		return
	g._h(box, "Our relics", 18)
	var flow := _flow(box)
	for name in p.relics:
		var def: Dictionary = Content.table("RELICS4")[name]
		var v := _tile(flow, name, 232)
		var row := _centre_row([FM.icon_rect("honours", 30)])
		_effects(row, def["effect"], def["short"])
		var description: String = def["text"]
		if not g.m.rules.has_v65_rules():
			row.add_child(FM.icon_rect("vp", 22))
			row.add_child(Bits.figure_text("1", 14))
			description += "\nEach relic held is worth 1 point."
		v.add_child(Bits.still(row, description))


# ------------------------------------------------------------------ old kingdoms
static func _kingdoms(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var king = g.m.rules.king
	var q: Dictionary = Content.table("KINGDOMS")
	if s.minors.is_empty():
		return
	g._h(box, "Old kingdoms and free cities", 18)
	var grid := GridContainer.new()
	grid.name = "Kingdoms"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	var names: Array = s.minors.duplicate()
	# the ones we deal with first, then the ones we have seen
	names.sort_custom(func(a, b):
		return [-s.get_rel(p.pid, a), 0 if _seen(s, p, a) else 1, Names.kingdom(a)] < [-s.get_rel(p.pid, b), 0 if _seen(s, p, b) else 1, Names.kingdom(b)])
	for k in names:
		var seen := _seen(s, p, k)
		var lands: Array = king.territories(k) if seen else []
		var name := FM.label(Names.kingdom(k).trim_prefix("the "), 13, FM.INK, "strong")
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.clip_text = true
		name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name.tooltip_text = Names.kingdom(k)
		name.mouse_filter = Control.MOUSE_FILTER_PASS
		var row := FM.row([_crest(k), name], 3)
		var patron: int = king.patron(k)
		if patron >= 0:
			var c := _crest(s.players[patron].civ)
			c.tooltip_text = "Its patron: %s (standing %d or more)" % ["us" if patron == p.pid else s.players[patron].civ, q["patron_at"]]
			row.add_child(c)
		var standing := FM.row([FM.icon_rect("favour", 18), FM.meter(s.get_rel(p.pid, k), 10, FM.SLATE, Vector2(24, 10)), Bits.figure_text(str(s.get_rel(p.pid, k)), 13)], 2)
		row.add_child(Bits.still(standing, "Standing %d of 10. The highest standing of %d or more is its Patron." % [s.get_rel(p.pid, k), q["patron_at"]]))
		var land := FM.row([FM.icon_rect("land", 18), Bits.figure_text(str(lands.size()) if seen else "?", 13)], 2)
		land.custom_minimum_size.x = 36
		row.add_child(Bits.still(land, "Territories it holds." if seen else "Lands not found yet."))
		if not lands.is_empty():
			var to := _pin(g, lands[0])
			to.custom_minimum_size = Vector2(30, 30)
			row.add_child(to)
		else:
			var gap := Control.new()
			gap.custom_minimum_size.x = 30
			row.add_child(gap)
		row.add_child(_small(g, "gold", "Pay", "Pay %d" % q["arrears_gold"], king.why_arrears(p, k), {"type": "arrears", "kingdom": k},
			"%d Gold of arrears buys +%d standing and +%d Reputation." % [q["arrears_gold"], q["arrears_relation"], q["arrears_reputation"]]))
		row.add_child(_small(g, "kingdom", "Annex", "Annex %d" % king.annex_cost(k) if seen else "Annex", king.why_annex(p, k), {"type": "annex", "kingdom": k},
			"A Patron at %d for %d rounds may annex a %s of %d territories or fewer.%s" % [q["annex_at"], q["annex_rounds"],
			"free city" if king.is_city(k) else "kingdom", q["annex_max"], " It costs %d Gold." % king.annex_cost(k) if seen else ""]))
		var tile := Bits.tile(row)
		tile.add_theme_stylebox_override("panel", FM.box("panel_single", 8, 3))
		grid.add_child(tile)


## A small order in one line: icon, word and price; a padlock and the reason in the tooltip when it can't be done.
static func _small(g, icon: String, key: String, text: String, why: String, cmd: Dictionary, tip: String) -> Button:
	if not g._my_turn():
		why = "Wait for your turn to plan."
	elif why == "" and g.host_busy([cmd["type"]]) != "":
		why = g.host_busy([cmd["type"]])
	var b := FM.button(text, func(): pass, "btn", 12)
	b.pressed.connect(func():
		if Bits.asked(b):
			g.send(cmd))
	b.name = key + " " + String(cmd["kingdom"]).validate_node_name()
	b.icon = FM.icon("locked" if why != "" else icon)
	b.add_theme_constant_override("icon_max_width", 18)
	b.add_theme_constant_override("h_separation", 3)
	b.custom_minimum_size = Vector2(56 if key == "Pay" else 78, 30)
	b.disabled = why != ""
	b.tooltip_text = Bits.Box.wrapped(tip + ("\n" + why if why != "" else ""))
	g.foresee_cmd(b, cmd)
	return b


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
	return Names.territory(s, tid)


static func _flow(box: Control) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.alignment = FlowContainer.ALIGNMENT_CENTER
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	box.add_child(f)
	return f


## A tile with a name over it, as tall as its neighbours in the row.
static func _tile(flow: Control, title: String, width: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var pc := Bits.tile(v)
	pc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pc.size_flags_vertical = Control.SIZE_FILL
	pc.custom_minimum_size.x = width
	if title != "":
		var l := FM.title(title, 16)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	flow.add_child(pc)
	return v


static func _centre_row(items: Array) -> HBoxContainer:
	var r := FM.row(items, 4)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	return r


static func _num(icon: String, n: int) -> Control:
	return FM.row([FM.icon_rect(icon, 24), Bits.figure_text(str(n), 17)], 3)


static func _gap(v: Control) -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)


static func _picture(v: Control, t: Texture2D, h: float) -> Control:
	if t == null:
		return null
	var r := FM.figure(t, Vector2(h, h))
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(r)
	return r


## A crest, or the kingdom mark for a realm without one.
static func _crest(civ: String) -> Control:
	var t := ArtMap.crest(civ)
	var c: Control = FM.figure(t, Vector2(30, 32)) if t != null else FM.icon_rect("kingdom", 28)
	c.tooltip_text = Names.kingdom(civ)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	return c


## Who holds the land: crest and where it is.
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
	var row := _centre_row([] if crest == null else [crest])
	var place := FM.italic(_place(s, tid), 13)
	row.add_child(place)
	v.add_child(Bits.still(row, "%s, in %s" % [who, _place(s, tid)]))


static func _pips(filled: int, count: int, d := 14.0) -> Control:
	var c := Pips.new()
	c.filled = filled
	c.count = count
	c.d = d
	c.custom_minimum_size = Vector2(count * (d + 2.0), d + 2.0)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Those not found yet, as one faint tile with a number.
static func _hidden(flow: Control, n: int, what: String) -> void:
	if n <= 0:
		return
	var row := FM.row([FM.icon_rect("fog", 40), Bits.figure_text("×%d" % n, 18)], 4)
	var c := Bits.chip([row], "%d %s%s not found yet." % [n, what, "" if n == 1 else "s"])
	c.custom_minimum_size = Vector2(96, 0)
	c.size_flags_vertical = Control.SIZE_FILL
	flow.add_child(c)


static func _pin(g, tid: String) -> Button:
	var b := Bits.act("pin", "", func(): g.show_place(tid), {"tip": "Show on the map", "px": 26, "width": 38.0})
	b.name = "Map " + tid.validate_node_name()
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## An order that sends cmd, shut with a padlock when it can't be done; the reason is in the tooltip.
static func _act(g, icon: String, word: String, why: String, cmd: Dictionary, d: Dictionary) -> Button:
	if not g._my_turn():
		why = "Wait for your turn to plan."
	elif why == "" and g.host_busy([cmd["type"]]) != "":
		why = g.host_busy([cmd["type"]])
	d["why"] = why
	d["sure"] = true
	d["px"] = d.get("px", 30)
	var b := Bits.act(icon, word, func(): g.send(cmd), d)
	g.foresee_cmd(b, cmd)
	return b


class VeilBar extends Control:
	var share := 1.0

	func _init() -> void:
		custom_minimum_size = Vector2(200, 22)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var r := Rect2(Vector2(1, 3), size - Vector2(2, 6))
		draw_rect(r, FM.SHADE)
		draw_rect(Rect2(r.position, Vector2(r.size.x * share, r.size.y)), FM.VIOLET)
		for i in range(1, 4):
			var x := r.position.x + r.size.x * i / 4.0
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(FM.INK, 0.35), 1.0)
		draw_line(Vector2(1.5, 0), Vector2(1.5, size.y), FM.RED, 3.0)       # where it fails
		var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
		FM.Ink.poly(get_canvas_item(), pts, FM.INK, 1.3)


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
