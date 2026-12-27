## The popup that raises units, for a region card's Muster (and for a card that raises up to X units in a region).
## From the top: the places to fill, the units as picture boxes (the locked ones greyed beside the building they need),
## where they go, and the bill. A unit's full card stands beside the popup while the pointer is on it.
## The choice itself is `g.muster_picks` and `g.muster_into`; every check is rules.check_play.
extends RefCounted

const UnitCard := preload("res://ui/unit_card.gd")
const Bits := preload("res://ui/bits.gd")
const War := preload("res://core/v4/war.gd")
const ArmyTabs := preload("res://ui/army_tabs.gd")
const SIDE := 8.0              # between the popup, the hovered unit's card and the screen's edge

var g
var card := ""                 # the card being played; "": shut
var region := ""
var x := 0                     # an X card's number of places; 0 for a region card
var sheet: Control
var _panel: Control
var _hover: Control            # the full card of the unit under the pointer
var _shown := ""
var _chose := false            # the player has said where they go
var _seat := -1
var _sig := ""


func _init(game) -> void:
	g = game


func open(card_: String, region_ := "", x_ := 0) -> void:
	close()
	card = card_
	region = region_ if x_ > 0 else card_.substr(2)
	x = x_
	_seat = g.me


func close() -> void:
	card = ""
	_shown = ""
	_chose = false
	g.muster_picks = []
	g.muster_into = 0
	_drop()


func _drop() -> void:
	_sig = ""
	_hover = null
	if sheet != null:
		sheet.queue_free()
		sheet = null


## Called with the side panel: draws, redraws or puts away the popup.
func refresh(p: PlayerState) -> void:
	if card == "":
		return
	var s: GameState = g.m.state
	var r: Dictionary = s.regions.get(region, {})
	if g.me != _seat or r.is_empty() or r.get("owner", -1) != g.me or g.picked != card or not g._held_cards(p).has(card) or not g._my_turn() \
			or g.m.active().pid != g.me or not g.picking.is_empty() or g.overlay != null or g.drag_layer != null or g._held or s.over:
		close()
		return
	var rules = g.m.rules
	var hosts: Array = rules.war.armies_in(p, region)
	var sig := str([card, region, x, s.turn, p.works, p.gold, p.stock, p.hand, p.energy, p.energy_spent, g.muster_picks, g.muster_into, _chose,
		s.devs, s.occ, rules.ppl.muster_cap(p, r), hosts.map(func(a): return [a["id"], a["units"].size()])])
	if sheet != null and sig == _sig:
		return
	_drop()
	_sig = sig
	rules.war.terms = _terms()
	_draw(p, r, hosts)
	rules.war.terms = {}


## What the card being played changes about raising.
func _terms() -> Dictionary:
	if not card.begins_with("C:"):
		return {}
	var e: Dictionary = g.m.rules.card_effect(g.m.state.players[g.me], card.substr(2))
	return g.m.rules._muster_bonus(e) if e.get("act", "") == "muster" else {}


func _places(p: PlayerState, r: Dictionary) -> int:
	return x if x > 0 else g.m.rules.ppl.muster_cap(p, r)


func _action() -> String:
	return "card" if x > 0 else "muster"


func _sea(t: String) -> bool:
	return UnitCard.data(t).get("sea", false)


func _arg(units: Array, into: int) -> Dictionary:
	var arg := {"units": units.duplicate()}
	if into != 0 and units.any(func(t): return not _sea(t)):
		arg["army"] = into
	if x > 0:
		arg.merge({"x": x, "region": region})
	return arg


func _check(p: PlayerState, units: Array, into: int) -> Dictionary:
	return g.m.rules.check_play(p, card, _action(), _arg(units, into))


## Where `units` would go if the player has not said: the only army here with room for them, else a new one.
func _default_into(hosts: Array, units: Array) -> int:
	var land: int = units.filter(func(t): return not _sea(t)).size()
	var room: Array = hosts.filter(func(a): return g.m.rules.war.army_cap(a) - a["units"].size() >= maxi(land, 1))
	return room[0]["id"] if room.size() == 1 else War.NEW_ARMY


# ------------------------------------------------------------------ drawing
func _draw(p: PlayerState, r: Dictionary, hosts: Array) -> void:
	var war = g.m.rules.war
	var places := _places(p, r)
	var open: Array = []
	var ships: Array = []
	var locked := {}           # building -> [units]
	for t in war.roster(p, false):
		if war.why_not_raise(p, r, t) == "":
			open.append(t)
		else:
			var need: String = war.trainer(t)
			locked[need] = locked.get(need, []) + [t]
	for t in war.roster(p, true):
		if war.muster_site(p, r, t) != "":
			ships.append(t)
	g.muster_picks = g.muster_picks.filter(func(t): return open.has(t) or ships.has(t)).slice(0, places)
	var picks: Array = g.muster_picks
	if not _chose or (g.muster_into > 0 and not hosts.any(func(a): return a["id"] == g.muster_into)):
		_chose = false
		g.muster_into = _default_into(hosts, picks)

	var made: Array = g._sheet("muster")
	sheet = made[0]
	sheet.name = "MusterPop"
	var v: VBoxContainer = made[1]
	v.add_theme_constant_override("separation", 8)
	_panel = v.get_parent()
	sheet.get_child(0).gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_back())
	var keys := Keys.new()
	keys.pop = self
	sheet.add_child(keys)
	# the popup stands left of the middle when the unit's card would not fit beside it
	var panel := _panel
	panel.resized.connect(func():
		var vp: Vector2 = g.get_viewport_rect().size
		panel.position.x = maxf(SIDE, minf((vp.x - panel.size.x) / 2.0, vp.x - panel.size.x - UnitCard.W - 2.0 * SIDE))
		_place_hover())

	var vp: Vector2 = g.get_viewport_rect().size
	var low := vp.y < 800
	var size := Vector2(112, 124) if low else Vector2(124, 140)
	var wide: float = minf(vp.x - UnitCard.W - 3.0 * SIDE - 64.0, 7.0 * size.x + 6.0 * 6.0 + 12.0)

	# heading
	var title := FM.title("Raise units · %s" % g.nice(region), 28)
	title.name = "Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	var head := FM.row([title], 14)
	var cost: int = _check(p, picks, g.muster_into)["cost"]
	if cost > 0:
		head.add_child(Bits.count("energy", str(cost), "Energy this card costs", FM.INK, 28))
	var shut := FM.button("Close", _back, "btn_slate", 15)
	shut.name = "Close"
	head.add_child(shut)
	v.add_child(head)

	# places
	var slots: Array = []
	for i in places:
		slots.append(_slot(i, picks))
	var line := Bits.flow(slots, 6)
	line.alignment = FlowContainer.ALIGNMENT_CENTER
	line.custom_minimum_size.x = wide
	v.add_child(line)
	v.add_child(FM.rule())

	# units, ships, then the locked ones
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	body.custom_minimum_size.x = wide
	for list in [open, ships]:
		if list.is_empty():
			continue
		var boxes: Array = list.map(func(t): return _unit_box(p, r, t, size, places, hosts))
		if list == ships and not open.is_empty():
			var mark := FM.icon_rect("ship", 26)
			mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			boxes.push_front(mark)
		body.add_child(_centred_flow(boxes))
	if not locked.is_empty():
		body.add_child(_centred_flow(locked.keys().map(func(need): return _locked(p, r, need, locked[need]))))
	if open.is_empty() and ships.is_empty() and locked.is_empty():
		g._centred(body, FM.italic("Your nation can raise nothing yet.", 16, FM.INK_SOFT))
	var scroll := ScrollContainer.new()
	scroll.name = "Units"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(body)
	v.add_child(scroll)
	var rest: Array = [0.0]       # the height of everything but the units, filled once it is laid out
	var fit := func():
		var other: float = rest[0]
		scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, g.get_viewport_rect().size.y - other - 2.0 * SIDE)

	# where they go
	var land := picks.is_empty() or picks.any(func(t): return not _sea(t))
	if land and not open.is_empty():
		v.add_child(FM.rule())
		v.add_child(_where(p, hosts))

	v.add_child(FM.rule())
	v.add_child(_bill(p, picks))
	# what the frame and every other row take
	var frame: StyleBox = _panel.get_theme_stylebox("panel")
	rest[0] = frame.get_margin(SIDE_TOP) + frame.get_margin(SIDE_BOTTOM)
	for c in v.get_children():
		if c != scroll:
			rest[0] += c.get_combined_minimum_size().y + 8.0
	rest[0] += 8.0
	body.minimum_size_changed.connect(fit)
	fit.call()
	fit.call_deferred()
	if _shown != "":
		_show_unit(_shown)


func _centred_flow(items: Array) -> HFlowContainer:
	var flow := Bits.flow(items, 6)
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	return flow


## One place: a dashed frame, or the unit that will fill it (a click takes it back).
func _slot(i: int, picks: Array) -> Control:
	var sz := Vector2(60, 60)
	if i >= picks.size():
		var empty := Dashed.new()
		empty.custom_minimum_size = sz
		empty.tooltip_text = "A place to fill"
		return empty
	var t: String = picks[i]
	var b := FM.button("", func(): take(i), "btn", 13)
	b.name = "Place%d" % i
	b.custom_minimum_size = sz
	var pic := FM.figure(UnitCard.picture(t), Vector2.ZERO)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	_hovers(b, t)
	return b


func _unit_box(p: PlayerState, r: Dictionary, t: String, size: Vector2, places: int, hosts: Array) -> Button:
	var d := UnitCard.data(t)
	var picks: Array = g.muster_picks
	var more: Array = picks + [t]
	var into: int = g.muster_into if _chose else _default_into(hosts, more)
	var why := "All places are taken." if picks.size() >= places else String(_check(p, more, into)["why"])
	var b := FM.button("", func(): add(t), "btn", 13)
	b.name = String(t).validate_node_name()
	b.disabled = why != ""
	b.tooltip_text = why
	b.custom_minimum_size = size
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)

	var pic := FM.figure(UnitCard.picture(t), Vector2(size.x - 40.0, size.y - 80.0))
	pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# what it eats and burns at each Upkeep
	var eats := VBoxContainer.new()
	eats.add_theme_constant_override("separation", 0)
	if not d.get("sea", false):
		var per := float(g.m.rules.q["units_per_grain"])
		eats.add_child(Bits.count("grain", "½" if per == 2.0 else "1/%d" % per, "", FM.INK_SOFT, 16))
	var upkeep: Dictionary = d.get("upkeep", {})
	for k in upkeep:
		eats.add_child(Bits.count(UnitCard.GOODS_ICON.get(k, "works"), str(int(upkeep[k])), "", FM.INK_SOFT, 16))
	v.add_child(FM.row([pic, eats], 0))

	var name_ := FM.label(d.get("title", t), 13 if String(d.get("title", t)).length() < 16 else 11, FM.INK, "strong")
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_.clip_text = true
	v.add_child(name_)
	var stats: Array = []
	if d.get("sea", false):
		stats = [["s_guns", d["guns"]], ["ship", d["speed"]]]
		if d.has("carry"):
			stats.append(["s_carry", d["carry"]])
	else:
		stats = [["s_power", d.get("power", 0)], ["s_move", d.get("move", 0)]]
	var numbers := FM.row(stats.map(func(s): return Bits.count(s[0], "%d" % s[1], "", FM.INK, 17)), 8)
	numbers.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(numbers)
	# the price, red where what is left after the others does not reach
	var price: Dictionary = _check(p, [t], War.NEW_ARMY)["price"]
	if price.is_empty():
		price = g.m.rules.war.muster_cost(r, t, g.m.rules.war.muster_site(p, r, t))
	var have := _have(p)
	var spent: Dictionary = _check(p, picks, g.muster_into)["price"] if not picks.is_empty() else {}
	for k in have:
		have[k] -= int(spent.get(k, 0))
	var goods := Bits.goods(price, false, 17, have)
	goods.alignment = FlowContainer.ALIGNMENT_CENTER
	goods.tooltip_text = ""
	v.add_child(goods)
	Bits.still(v)
	if why != "":
		v.modulate.a = 0.45
	_hovers(b, t)
	return b


func _have(p: PlayerState) -> Dictionary:
	var out := {"works": int(p.works), "gold": int(p.gold)}
	for k in ["Grain", "Materiel", "Luxuries", "Fuel"]:
		out[k] = int(p.stock.get(k, 0))
	return out


## The units shut for want of one building: its picture and a lock, the units greyed beside it.
func _locked(p: PlayerState, r: Dictionary, need: String, units: Array) -> Control:
	var why: String = g.m.rules.war.why_not_raise(p, r, units[0])
	var items: Array = [g.choices._building(need, 40), FM.icon_rect("locked", 18)]
	for t in units:
		var pic := FM.figure(UnitCard.picture(t), Vector2(38, 40))
		pic.modulate = Color(0.6, 0.6, 0.6, 0.6)
		items.append(pic)
	var row := FM.row(items, 3)
	var pc := Bits.tile(row)
	pc.name = "Locked" + need.validate_node_name()
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Bits.still(pc, "%s\n%s\n%s" % [", ".join(units.map(func(t): return UnitCard.data(t).get("title", t))), why,
		Content.table("DEVELOPMENTS")[need]["text"]])
	pc.mouse_filter = Control.MOUSE_FILTER_STOP
	return pc


## A new army, or one that stands in the region.
func _where(p: PlayerState, hosts: Array) -> Control:
	var tiles: Array = []
	for into in [War.NEW_ARMY] + hosts.map(func(a): return a["id"]):
		var a: Dictionary = g.m.rules.war.army(into) if into > 0 else {}
		var flag := ArmyTabs.Flag.new()
		flag.tint = p.color
		flag.crest = g._emblem(p.civ)
		flag.count = "+" if a.is_empty() else str(a["units"].size())
		flag.custom_minimum_size = ArmyTabs.SIZE
		flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var word := "New army" if a.is_empty() else "%s %d/%d" % [g._army_name(a), a["units"].size(), g.m.rules.war.army_cap(a)]
		var row := FM.row([flag, FM.label(word, 15, FM.INK, "strong")], 8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var why := "" if into == g.muster_into or g.muster_picks.is_empty() else String(_check(p, g.muster_picks, into)["why"])
		var b := FM.button("", func():
			g.muster_into = into
			_chose = true
			g.refresh(), "btn", 13)
		b.name = "Into%d" % into
		b.disabled = why != ""
		b.tooltip_text = why if why != "" else ("They form an army of their own, with a new general." if a.is_empty()
			else "%s: %d units, room for %d." % [g._army_name(a), a["units"].size(), g.m.rules.war.army_cap(a)])
		if into == g.muster_into:
			for state in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(state, FM.box("btn", 16, 8, FM.SKY))
		b.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		b.custom_minimum_size = row.get_combined_minimum_size() + Vector2(24, 14)
		Bits.still(row)
		if why != "":
			row.modulate.a = 0.45
		tiles.append(b)
	return _centred_flow(tiles)


## The total against what there is, a warning if it would leave people hungry, and the button.
func _bill(p: PlayerState, picks: Array) -> Control:
	var into: int = g.muster_into
	var label := "Raise" if picks.size() < 2 else "Raise %d units" % picks.size()
	var entry: Dictionary = g._entry(p, card, label, _action(), _arg(picks, into), "muster")
	var price: Dictionary = {} if picks.is_empty() else entry["price"]
	var have := _have(p)
	var row := FM.row([], 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in Bits.GOODS_ORDER:
		if k != "works" and int(price.get(k, 0)) == 0:
			continue
		var n := int(price.get(k, 0))
		row.add_child(Bits.count(Bits.Box.GOODS.get(k, k), "%d/%d" % [n, have.get(k, 0)], "%s: %d needed, you have %d." % [Bits.word_of(k), n, have.get(k, 0)],
			FM.RED if n > int(have.get(k, 0)) else FM.INK, 26))
	if not picks.is_empty() and g._would_starve(p, picks, price):
		row.add_child(Bits.count("hungry", "", "Not enough Grain: someone would go hungry.", FM.RED, 30))
	var b := FM.button(label, raise, "btn", 18)
	b.name = "Raise"
	b.custom_minimum_size.x = 200
	b.disabled = picks.is_empty() or not entry["act"].is_valid()
	b.tooltip_text = "Choose a unit first." if picks.is_empty() else String(entry["why"])
	if not b.disabled:
		g.foresee(b, func(): return g._play_deeds(entry))
	row.add_child(b)
	return row


# ------------------------------------------------------------------ the unit under the pointer
func _hovers(c: Control, t: String) -> void:
	c.mouse_entered.connect(_show_unit.bind(t))
	c.mouse_exited.connect(func():
		if _shown == t:
			_shown = ""
			_clear_hover())


func _clear_hover() -> void:
	if _hover != null:
		_hover.queue_free()
		_hover = null


func _show_unit(t: String) -> void:
	_clear_hover()
	_shown = t
	_hover = UnitCard.unit(t)
	_hover.name = "UnitCard"
	sheet.add_child(_hover)
	Bits.still(_hover)
	_hover.minimum_size_changed.connect(_place_hover)
	_place_hover()


func _place_hover() -> void:
	if _hover == null or _panel == null:
		return
	var vp: Vector2 = g.get_viewport_rect().size
	_hover.size = Vector2(UnitCard.W, _hover.get_combined_minimum_size().y)
	var right: float = _panel.position.x + _panel.size.x + SIDE
	var at := Vector2(right if right + _hover.size.x <= vp.x else maxf(0.0, _panel.position.x - _hover.size.x - SIDE), 0.0)
	at.y = clampf(_panel.position.y + (_panel.size.y - _hover.size.y) / 2.0, 0.0, maxf(0.0, vp.y - _hover.size.y))
	_hover.position = at


# ------------------------------------------------------------------ doing
func add(t: String) -> void:
	g.muster_picks = g.muster_picks + [t]
	g.refresh()


func take(i: int) -> void:
	var picks: Array = g.muster_picks.duplicate()
	picks.remove_at(i)
	g.muster_picks = picks
	_shown = ""
	g.refresh()


func raise() -> void:
	var p: PlayerState = g.m.state.players[g.me]
	var picks: Array = g.muster_picks
	if picks.is_empty():
		return
	var entry: Dictionary = g._entry(p, card, "Raise", _action(), _arg(picks, g.muster_into), "muster")
	if not entry["act"].is_valid():
		return
	close()
	entry["act"].call()


## Shut with nothing spent.
func _back() -> void:
	close()
	g.refresh()


## Escape and the right button close; Enter or Space raise. It comes before the game's own keys.
func input(ev: InputEvent) -> bool:
	if sheet == null or g.menu != "" or (g.game_menu != null and g.game_menu.is_open()) or (g.handover != null and g.handover.visible):
		return false
	var key: bool = ev is InputEventKey and ev.pressed and not ev.echo
	if (key and ev.keycode == KEY_ESCAPE) or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT):
		_back()
		return true
	if key and ev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		raise()
		return true
	return false


class Keys extends Node:
	var pop

	func _input(ev: InputEvent) -> void:
		if pop.input(ev):
			get_viewport().set_input_as_handled()


class Dashed extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0)
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			draw_dashed_line(c[i], c[(i + 1) % 4], Color(FM.INK, 0.5), 1.6, 6.0)
