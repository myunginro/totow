## V6.6: what stands round the edge of the map. Standing and round top left, the three estates and their petition top
## centre, the store top right, attention slips and lenses down the left, the order seals and the forecast over the hand,
## the large screens bottom left. It shows what e.look says and decides nothing. context/V66_DESIGN.md, section 18.
extends Control

const Kit := preload("res://ui/v66/kit.gd")
const Bits := preload("res://ui/bits.gd")
const Feel := preload("res://ui/feel.gd")
const SheetParts := preload("res://ui/v66/sheets/common.gd")
const MEASURES := ["Industry", "Prosperity", "Commerce", "Dominion"]
const MEASURE_ICON := {"Industry": "works", "Prosperity": "people", "Commerce": "trade", "Dominion": "land"}
const FULL := 25.0             # the most a measure can give; 20 is the goal
const LEGACY_MOST := 4
const LENSES := [["realm", "land", "Realm", "Owner, stage and what each region sends out."],
	["supply", "supply", "Supply", "Who is fed and supplied, and the load on each link."],
	["trade", "trade", "Trade", "Partners, contracts and blocked routes."],
	["people", "people", "People", "Mood, people against room, and who is moving."],
	["war", "war", "War", "Control, threats, forts and aims."],
	["future", "plans", "Future", "Stages to come, free slots and projects."]]
const SHEETS := [["trade", "trade", "Trade and deals"], ["nations", "nations", "Nations"],
	["armies", "infantry", "Armies"], ["deck", "card", "Deck and policies"]]
const SUPPLY_ICON := {"armies": "infantry", "rail": "railway", "plants": "develop"}
const STANCE := {-1: ["down", "Opposed", "▼"], 0: ["", "Watching", "●"], 1: ["up", "Backing", "▲"]}

var t                             # ui/v66/table.gd
var standing_box: PanelContainer
var estate_box: PanelContainer
var store_box: PanelContainer
var left_col: VBoxContainer
var bottom_col: VBoxContainer
var sheet_row: HBoxContainer


func _init(table = null) -> void:
	t = table


func _ready() -> void:
	name = "Hud"
	theme = FM.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	standing_box = _plate("Standing")
	estate_box = _plate("Estates")
	store_box = _plate("Store")
	left_col = _column("Left")
	bottom_col = _column("Bottom")
	sheet_row = FM.row([], 3)
	sheet_row.name = "Sheets"
	add_child(sheet_row)
	resized.connect(_place)
	refresh()


func _plate(node_name: String) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.name = node_name
	pc.add_theme_stylebox_override("panel", FM.box("panel_single", 8, 8))
	add_child(pc)
	return pc


func _column(node_name: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.name = node_name
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 5)
	add_child(v)
	return v


func refresh() -> void:
	if standing_box == null or t == null or t.m == null or t.e == null or t.look == null:
		return
	for box in [standing_box, estate_box, store_box, left_col, bottom_col, sheet_row]:
		Kit.clear(box)
	_standing()
	_estates()
	_store()
	_slips()
	_lenses()
	_seals()
	_sheets()
	_place.call_deferred()


# ------------------------------------------------------------------ standing
func _standing() -> void:
	var me: int = t.me
	var nat: Dictionary = t.look.nation(me, me)
	var now: Dictionary = nat.get("standing", {})
	var rising: Dictionary = nat.get("rising", {})
	var legacy: Array = []
	if t.e.stand != null:
		if now.is_empty():
			now = t.e.stand.score(me)
		if rising.is_empty():
			rising = t.e.stand.rising(me)
		legacy = t.e.stand.legacy_list(me)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	standing_box.add_child(v)

	var crest := FM.figure(ArtMap.crest(t.m.state.players[me].civ), Vector2(34, 38))
	crest.tooltip_text = String(t.m.state.players[me].civ)
	var total := 0
	for k in MEASURES + ["Legacy"]:
		total += int(now.get(k, 0))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -3)
	names.add_child(FM.label(String(t.m.state.players[me].civ), 15, FM.INK, "strong"))
	names.add_child(FM.row([
		Bits.count("timer", "%d/%d" % [t.m.state.turn, t.m.state.rounds], "Round %d of %d" % [t.m.state.turn, t.m.state.rounds], FM.INK_SOFT, 17),
		Bits.count("vp", str(total), "%d points" % total, FM.INK_SOFT, 17)], 12))
	v.add_child(FM.row([crest, names], 6))

	for k in MEASURES:
		var bar := Measure.new()
		bar.name = k
		bar.title = k
		bar.icon = FM.icon(MEASURE_ICON[k])
		bar.now = float(now.get(k, 0))
		bar.rising = float(rising.get(k, bar.now))
		bar.custom_minimum_size = Vector2(262, 19)
		bar.set_meta(Kit.TIP, ["measure", k])
		_lights(bar, func() -> Dictionary: return _measure_light(k))
		v.add_child(bar)

	var got: Array = legacy.filter(func(x): return x.get("done", false))
	var seals := FM.row([FM.label("Legacy", 13, FM.INK_SOFT)], 5)
	for i in LEGACY_MOST:
		var seal := Seal.new()
		seal.done = i < got.size()
		seal.custom_minimum_size = Vector2(16, 16)
		seals.add_child(seal)
	var lines: Array = ["Legacy: turning points, 5 points each, at most %d." % LEGACY_MOST]
	for x in legacy:
		lines.append("%s %s" % ["✓" if x.get("done", false) else "○", x.get("name", "")])
	Bits.still(seals, "\n".join(lines))
	v.add_child(seals)


func _measure_light(measure: String) -> Dictionary:
	var out := {}
	if t.e.stand != null:
		var shares: Dictionary = t.e.stand.shares(t.me, measure)
		for rn in shares:
			out[rn] = "+%s" % str(shares[rn])
	return out


## Pointing at `c` lights on the map what `ask` returns; leaving it puts the lights out.
func _lights(c: Control, ask: Callable) -> void:
	c.mouse_filter = MOUSE_FILTER_STOP
	c.mouse_entered.connect(func(): t.light(ask.call()))
	c.mouse_exited.connect(func(): t.light({}))


# ------------------------------------------------------------------ estates
func _estates() -> void:
	var view: Dictionary = t.look.estates(t.me)
	var petition: Dictionary = view.get("petition", {})
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	estate_box.add_child(v)
	var row := FM.row([], 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for x in view.get("estates", []):
		var estate := String(x["name"])
		var stance := int(x["stance"])
		var said: Array = STANCE[stance]      # the shape here, the word in the tip
		var names := VBoxContainer.new()
		names.add_theme_constant_override("separation", -4)
		names.alignment = BoxContainer.ALIGNMENT_CENTER
		names.add_child(FM.label(estate, 13, FM.INK, "strong"))
		names.add_child(FM.label(said[2], 13, FM.GREEN if stance > 0 else (FM.RED if stance < 0 else FM.INK_SOFT), "strong"))
		var one := FM.row([FM.figure(ArtMap.estate(estate), Vector2(40, 40)), names], 4)
		one.name = estate
		Bits.still(one)
		one.set_meta(Kit.TIP, ["estate", estate])
		var needs: Dictionary = x.get("needs", {})
		_lights(one, func() -> Dictionary: return needs)
		row.add_child(one)
	_petition(v, petition)
	estate_box.visible = not view.get("estates", []).is_empty()


func _petition(v: VBoxContainer, p: Dictionary) -> void:
	var words := String(p.get("words", ""))
	if words == "":
		return
	var reward := String(p.get("reward", ""))
	var kind := String(p.get("reward_kind", ""))
	if kind == "":
		kind = "remove" if reward.ends_with("removed") else ("improve" if reward.ends_with("improved") else "card")
	var taken := String(p.get("state", "")) == "accepted"
	var line := FM.row([], 5)
	line.name = "Petition"
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var estate := String(p.get("estate", "Petition"))
	var until := int(p.get("until", 0))
	var progress := String(p.get("progress", ""))
	var about := "%s petition\n%s%s%s%s" % [estate, words, "" if reward == "" else " → " + reward,
		"" if progress == "" else "\nDone: " + progress, "" if until == 0 else "\nOpen until round %d." % until]
	if p.has("estate"):
		line.add_child(Bits.still(FM.row([FM.figure(ArtMap.estate(estate), Vector2(22, 22))], 0), about))
	var l := FM.label(words, 13, FM.INK)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = mini(300, ceili(FM.font("body").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 4)
	l.tooltip_text = about
	var needs: Dictionary = p.get("needs", {})
	_lights(l, func() -> Dictionary: return needs)
	l.mouse_filter = MOUSE_FILTER_PASS
	line.add_child(l)
	if reward != "":
		var prize: Control
		match kind:
			"remove": prize = Bits.count("card", "−1", "Reward: " + reward, FM.INK, 18)
			"improve": prize = Bits.count("upgrade", "+1", "Reward: " + reward, FM.INK, 18)
			_: prize = Bits.count("card", reward, "Reward: the card " + reward, FM.INK, 18)
		line.add_child(prize)
	if taken:
		var tick := FM.label("✓", 14, FM.GREEN, "strong")
		tick.tooltip_text = "Accepted"
		tick.mouse_filter = MOUSE_FILTER_PASS
		line.add_child(tick)
	else:
		var yes := Kit.button("✓", "", "Accept the petition.", func(): t.send({"type": "petition", "yes": true}))
		yes.name = "Accept"
		var no := Kit.button("✗", "", "Refuse the petition. Refusing is allowed.", func(): t.send({"type": "petition", "yes": false}))
		no.name = "Refuse"
		for b in [yes, no]:
			b.disabled = not t.my_turn()
			b.custom_minimum_size = Vector2(34, 26)
			Kit.compact(b, 6, 1)
			line.add_child(b)
	v.add_child(line)


# ------------------------------------------------------------------ store
func _store() -> void:
	var store: Dictionary = t.look.store(t.me)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 2)
	store_box.add_child(all)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 2)
	all.add_child(grid)
	for good in Kit.GOODS:
		var f := _good(store, good)
		var chip := VBoxContainer.new()
		chip.name = good
		chip.custom_minimum_size = Vector2(84, 34)
		chip.add_theme_constant_override("separation", -5)
		var grows := int(f["grows"])
		var change := int(f["change"]) + grows        # what growth takes is said on its own line
		var out_in := int(f["rounds"])
		var red: bool = f["red"]
		var row := FM.row([FM.icon_rect(Kit.ICON[good], 21), FM.label(str(f["now"]), 15, FM.RED if red else FM.INK, "strong")], 3)
		if change != 0:
			row.add_child(FM.label(Kit.signed(change), 13, FM.RED if red else (FM.INK_SOFT if change < 0 else FM.GREEN), "strong"))
		for c in row.get_children():
			c.remove_meta("icon")      # tip.gd says what it is, not ui/tips.gd
		chip.add_child(row)
		# a second line only for what is about to go wrong or what growth takes; the words are in the tip
		var under := FM.row([], 2)
		if red:
			under.add_child(FM.icon_rect("short", 13))
			if out_in >= 0:
				under.add_child(FM.icon_rect("timer", 13))
				under.add_child(FM.label(str(out_in), 13, FM.RED, "strong"))
		elif grows > 0:
			under.add_child(FM.icon_rect("people", 13))
			under.add_child(FM.label(Kit.signed(-grows), 13, FM.INK_SOFT))
		elif out_in >= 0 and out_in <= 3:
			under.add_child(FM.icon_rect("timer", 13))
			under.add_child(FM.label(str(out_in), 13, FM.INK_SOFT))
		for c in under.get_children():
			c.remove_meta("icon")
		if under.get_child_count() > 0:
			chip.add_child(under)
		Bits.still(chip)
		chip.set_meta(Kit.TIP, ["good", good])
		_lights(chip, func() -> Dictionary:
			var out := {}
			var users: Dictionary = t.look.good_users(t.me, good)
			for tid in users:
				out[tid] = Kit.signed(int(users[tid]))
			return out)
		grid.add_child(chip)
	_supply(all, store.get("supply", []))
	_exchange(all, store.get("exchange", {}))


## Who is fed first when goods are short: food always, then the three the player orders. A press moves one up.
func _supply(v: VBoxContainer, order: Array) -> void:
	if order.is_empty():
		return
	var food := FM.icon_rect("grain", 20)
	food.tooltip_text = "Supply order\nFood is always served first, then these when goods are short."
	food.mouse_filter = MOUSE_FILTER_PASS
	var row := FM.row([food], 3)
	row.name = "Supply"
	row.add_child(FM.icon_rect("tri_right", 12))
	for i in order.size():
		var word := String(order[i])
		var to := order.duplicate()
		if i > 0:
			to[i] = to[i - 1]
			to[i - 1] = word
		var b := Kit.button("", SUPPLY_ICON.get(word, "goods"), "%s\nServed %s when goods are short.\n%s" % [
			word.capitalize(), ["first", "second", "last"][i], "Click to serve them sooner." if i > 0 else "Served first after food."],
			func(): t.send({"type": "supply", "order": to}), 13)
		b.name = "Supply " + word
		b.disabled = i == 0 or not t.my_turn()
		b.custom_minimum_size = Vector2(34, 26)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = true
		row.add_child(Kit.compact(b, 4, 2))
	v.add_child(row)


## The Commodity Exchange, once built: trade goods once a round.
func _exchange(v: VBoxContainer, x: Dictionary) -> void:
	if x.is_empty():
		return
	var sign := FM.icon_rect("exchange", 20)
	sign.tooltip_text = "Commodity Exchange\nOnce a round, %d of one good for %d of another." % [x["give"], x["get"]]
	sign.mouse_filter = MOUSE_FILTER_PASS
	var row := FM.row([sign], 3)
	row.name = "Exchange"
	var stock: Dictionary = t.e.s.players[t.me].stock
	var pick := func(node_name: String, goods: Array) -> OptionButton:
		var o := OptionButton.new()
		o.name = node_name
		o.add_theme_font_size_override("font_size", 13)
		o.add_theme_constant_override("icon_max_width", 20)
		for good in goods:
			o.add_icon_item(FM.icon(Kit.ICON[good]), "")
			o.set_item_metadata(o.item_count - 1, good)
			o.get_popup().set_item_tooltip(o.item_count - 1, Kit.word(good))
		o.tooltip_text = "Give" if node_name == "Give" else "Get"
		row.add_child(o)
		return o
	var goods: Array = Kit.GOODS.slice(2)
	var give: OptionButton = pick.call("Give", goods.filter(func(g): return int(stock.get(g, 0)) >= int(x["give"])))
	row.add_child(FM.label("%d → %d" % [x["give"], x["get"]], 13))
	var take: OptionButton = pick.call("Get", goods)
	if give.item_count > 0 and take.get_item_metadata(0) == give.get_item_metadata(0):
		take.select(1)
	var go := Kit.button("Trade", "", "Commodity Exchange\nOnce a round, %d of one good for %d of another." % [x["give"], x["get"]],
		func(): t.send({"type": "exchange", "give": give.get_selected_metadata(), "get": take.get_selected_metadata()}), 13)
	go.name = "Trade goods"
	go.disabled = bool(x["used"]) or give.item_count == 0 or not t.my_turn()
	row.add_child(Kit.compact(go, 6, 1))
	v.add_child(row)


## {"now", "change", "rounds", "grows", "red"} of one good out of the store. In the forecast Gold stands beside the goods as its
## change; Works are what is in hand now, since unspent Works are lost and there is nothing to add them to.
func _good(store: Dictionary, good: String) -> Dictionary:
	var g: Variant = store.get("goods", {}).get(good)
	if g is Dictionary:
		return {"now": int(g.get("now", 0)), "change": int(g.get("after", g.get("now", 0))) - int(g.get("now", 0)),
			"rounds": int(g.get("rounds", -1)), "grows": int(g.get("grows", 0)), "red": bool(g.get("red", false))}
	var p: PlayerState = t.e.s.players[t.me]
	var now: int = p.gold if good == "gold" else (p.works if good == "works" else int(p.stock.get(good, 0)))
	var change := int(store.get("gold", 0)) if good == "gold" else 0
	return {"now": now, "change": change, "rounds": -1, "grows": 0, "red": false}


# ------------------------------------------------------------------ slips and lenses
func _slips() -> void:
	var list: Array = t.look.slips(t.me)
	for i in mini(4, list.size()):
		var s: Dictionary = list[i]
		var b := Button.new()
		b.name = "Slip%d" % i
		Feel.wire_button(b)
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.tooltip_text = "%s\nClick to go there." % s.get("words", "")
		b.pressed.connect(_go.bind(s))
		var row := _slip_row(s)
		row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -6
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		Bits.still(row)
		b.add_child(row)
		b.custom_minimum_size = Vector2(244, 42)
		Kit.compact(b)
		left_col.add_child(b)


## An alert as icon, place and two or three words; the sentence and the advice are in the slip's tooltip.
func _slip_row(s: Dictionary) -> HBoxContainer:
	var row := FM.row([FM.icon_rect(String(s.get("icon", "alerts")), 24)], 6)
	if s.has("rounds"):       # a good running out: its icon is the alert's
		for good in ["Machines", "Arms"]:
			if String(s.get("words", "")).begins_with(good):
				SheetParts.tag(row, good)
	if s.has("who"):
		var flag := FM.figure(ArtMap.crest(t.m.state.players[int(s["who"])].civ), Vector2(20, 22))
		flag.tooltip_text = t.m.state.players[int(s["who"])].civ
		row.add_child(flag)
	var words := String(s.get("words", ""))
	if s.has("short"):
		var place := String(s.get("place", ""))
		if place != "":
			row.add_child(FM.label(place, 13, FM.INK, "strong"))
		if s.has("good") and int(s.get("n", 0)) > 0:
			row.add_child(SheetParts.good_icon(s["good"], 18))
			row.add_child(FM.label(str(s["n"]), 13, FM.RED, "strong"))
		words = String(s["short"])
		if s.has("rounds"):
			row.add_child(FM.label(words, 13))
			row.add_child(FM.icon_rect("timer", 16))
			words = str(s["rounds"])
		elif not s.has("good") and int(s.get("n", 0)) > 0:
			words = "%d %s" % [s["n"], words]
	var l := FM.label(words, 13)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(l)
	return row


func _go(s: Dictionary) -> void:
	var tid := String(s.get("tid", ""))
	var rn := String(s.get("rn", ""))
	if tid != "":
		t.select("site", tid)
		t.focus(tid)
	elif rn != "":
		t.select("region", rn)
		t.focus(rn)
	var fix = s.get("fix", [])
	for f in (fix if fix is Array else [fix]):
		if f is Dictionary and f.has("lens"):
			t.set_lens(String(f["lens"]))
			break


func _lenses() -> void:
	var grid := GridContainer.new()
	grid.name = "Lenses"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	for x in LENSES:
		var id: String = x[0]
		var on: bool = t.lens == id
		var b := Kit.button(x[2], x[1], "%s lens\n%s" % [x[2], x[3]], func(): t.set_lens(id), 13)
		b.name = id
		b.custom_minimum_size = Vector2(80, 30)
		Kit.compact(b, 6, 3, on)
		grid.add_child(b)
	left_col.add_child(grid)
	var legend: Array = t.look.lens(t.me, t.lens).get("legend", [])
	if legend.is_empty():
		return
	var pc := PanelContainer.new()
	pc.name = "Legend"
	pc.add_theme_stylebox_override("panel", FM.box("panel_single", 6, 6))
	pc.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	pc.add_child(v)
	for l in legend:
		var sw := Swatch.new()
		sw.col = l[0]
		sw.custom_minimum_size = Vector2(16, 12)
		sw.size_flags_vertical = SIZE_SHRINK_CENTER
		v.add_child(FM.row([sw, FM.label(String(l[1]), 13)], 6))
	Bits.still(pc)
	left_col.add_child(pc)


# ------------------------------------------------------------------ seals and forecast
func _seals() -> void:
	var view: Dictionary = t.look.orders(t.me)
	var orders: Array = view["filled"]
	var most := int(view["most"])
	_forecast()
	var row := FM.row([], 6)
	row.name = "Seals"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in most:
		var b: Button
		if i < orders.size():
			var o: Dictionary = orders[i]
			var what := String(o["title"])
			var where := String(o["where"])
			b = Kit.button(what, "tick_on", "%s\n%s%sClick to undo." % [what, "" if where == "" else where + ". ",
				"" if String(o.get("note", "")) == "" else String(o["note"]).trim_suffix(".") + ". "],
				func(): t.send({"type": "undo", "index": i}), 13)
			Kit.compact(b, 6, 4, true)
			b.disabled = not t.my_turn()
		else:
			b = Kit.button(str(i + 1), "", "A free order\nPlay a card, or turn one face down for a Basic Order.", func(): pass, 13)
			b.modulate.a = 0.72
			Kit.compact(b, 6, 4)
		b.name = "Seal%d" % i
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size = Vector2(138 if most < 4 else 112, 34)
		row.add_child(b)
	bottom_col.add_child(row)


## Over the seals: only what the next Upkeep does that stands nowhere else, as icons; the whole sentence on hover.
func _forecast() -> void:
	var said: String = t.look.forecast_line(t.me)
	var warn: Array = t.look.warnings(t.me)
	var whole := said + ("" if warn.is_empty() else "  ⚠ " + ", ".join(warn) + ".")
	var bits: Array = t.look.forecast_bits(t.me) if t.look.has_method("forecast_bits") \
		else warn.map(func(x): return {"icon": "alerts", "text": "", "tip": x, "red": true})
	var row := FM.row([], 12)
	row.name = "Forecast"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for x: Dictionary in bits:
		row.add_child(Bits.count(x["icon"], x["text"], x["tip"], FM.RED if x["red"] else FM.INK, 18))
	if bits.is_empty():
		var quiet := FM.icon_rect("timer", 18)
		quiet.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(quiet)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", FM.box("panel_single", 8, 4))
	plate.size_flags_horizontal = SIZE_SHRINK_CENTER
	plate.add_child(row)
	plate.tooltip_text = "The next Upkeep\n" + whole
	plate.mouse_filter = MOUSE_FILTER_PASS
	bottom_col.add_child(plate)


# ------------------------------------------------------------------ large screens
func _sheets() -> void:
	for x in SHEETS:
		var id: String = x[0]
		var b := Kit.button("", x[1], x[2], func(): t.open_sheet(id))
		b.name = "Sheet " + id
		b.custom_minimum_size = Vector2(36, 36)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 26)
		Kit.compact(b, 4, 3)
		sheet_row.add_child(b)
	_veil()


## The Veil Reserve, the whole table's: one quiet number at the end of the row.
func _veil() -> void:
	var line := FM.row([FM.icon_rect("veil", 18), FM.label(str(int(maxf(0.0, t.e.s.veil))), 13, FM.INK_SOFT, "strong")], 3)
	line.name = "Veil"
	line.size_flags_vertical = SIZE_SHRINK_CENTER
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel_single", 6, 4))
	pc.size_flags_vertical = SIZE_SHRINK_CENTER
	pc.add_child(line)
	Bits.still(pc, "The Veil\nWhat is left of it, for the whole table. Rites spend it; sealing a Circle gives some back.\nAt %d or less every Circle is shown." \
			% int(Data66.table("land").get("magic", {}).get("circles_shown", 8)))
	sheet_row.add_child(pc)


# ------------------------------------------------------------------ layout
## The height of the hand at rest, so that the seals stand clear of it.
func _hand_top() -> float:
	var k := 0.5
	var peek: float = FMHand.PEEK
	var hand = t.get("hand")
	if hand != null:
		peek = float(hand.get("peek")) if hand.get("peek") != null else peek
		if not hand.cards.is_empty():
			k = hand.cards[0].scale_k
	return size.y - peek * k - 24.0


func _place() -> void:
	if standing_box == null or not is_inside_tree():
		return
	for box in [standing_box, estate_box, store_box, left_col, bottom_col, sheet_row]:
		box.reset_size()
	standing_box.position = Vector2(8, 8)
	store_box.position = Vector2(size.x - store_box.size.x - 8, 8)
	var from := standing_box.position.x + standing_box.size.x + 8.0
	var to := store_box.position.x - 8.0 - estate_box.size.x
	estate_box.position = Vector2(clampf((size.x - estate_box.size.x) * 0.5, from, maxf(from, to)), 8)
	left_col.position = Vector2(8, standing_box.position.y + standing_box.size.y + 8)
	bottom_col.position = Vector2((size.x - bottom_col.size.x) * 0.5, _hand_top() - bottom_col.size.y).round()
	sheet_row.position = Vector2(8, size.y - sheet_row.size.y - 8)


class Measure extends Control:
	var title := ""
	var icon: Texture2D
	var now := 0.0
	var rising := 0.0

	func _draw() -> void:
		var f := FM.font("body")
		var strong := FM.font("strong")
		draw_texture_rect(icon, Rect2(0, 1, 17, 17), false)
		draw_string(f, Vector2(22, 14), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, FM.INK)
		var bar := Rect2(100, 4, 108, 11)
		if rising > now:       # what is on its way, in lighter ink and hatched
			var to := Rect2(bar.position, Vector2(bar.size.x * clampf(rising / FULL, 0, 1), bar.size.y))
			draw_rect(to, Color(FM.SLATE, 0.25))
			var x := bar.position.x + bar.size.x * clampf(now / FULL, 0, 1) + 3.0
			while x < to.end.x:
				draw_line(Vector2(x, to.end.y), Vector2(minf(x + 5.0, to.end.x), to.position.y), Color(FM.SLATE, 0.8), 1.0)
				x += 5.0
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(now / FULL, 0, 1), bar.size.y)), Color(FM.SLATE, 0.85))
		draw_rect(bar, Color(FM.INK, 0.8), false, 1.0)
		var goal := bar.position.x + bar.size.x * 20.0 / FULL
		draw_line(Vector2(goal, bar.position.y - 2), Vector2(goal, bar.end.y + 2), FM.INK, 1.2)
		var said := str(int(now)) if rising <= now else "%d → %d" % [int(now), int(rising)]
		draw_string(strong, Vector2(bar.end.x + 8, 14), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, FM.INK)


class Seal extends Control:
	var done := false

	func _draw() -> void:
		var at := size * 0.5
		var r := size.x * 0.5 - 1.0
		draw_circle(at, r, FM.GOLD if done else FM.SHADE)
		draw_arc(at, r, 0, TAU, 24, FM.INK, 1.2, true)
		if done:
			draw_polyline(PackedVector2Array([at + Vector2(-4, 0), at + Vector2(-1, 3), at + Vector2(4, -3)]), FM.INK, 1.8, true)


class Swatch extends Control:
	var col := Color.WHITE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), col)
		draw_rect(Rect2(Vector2.ZERO, size), FM.INK, false, 1.0)
