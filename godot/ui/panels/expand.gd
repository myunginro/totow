## Settling from a region card: one small box for each free territory beside it, picked here or on the map, the price
## against the Works at hand, and one button. game.gd keeps the picks (`settle_picks`) while card_group is "expand".
extends RefCounted

const Bits := preload("res://ui/bits.gd")
const LandMarks := preload("res://ui/land_marks.gd")
const PeopleView := preload("res://ui/people_view.gd")


## Settling is being chosen: from a region card's Expand, or from a card that takes land beside any of them.
static func active(g) -> bool:
	if not g._my_turn():
		return false
	if _carded(g):
		return g.m.active().pid == g.me and g.m.rules.card_effect(_me(g), g.picked.substr(2)).get("act", "") == "expand"
	return g.card_group == "expand" and g.picked.begins_with("R:") and g.m.state.regions.has(g.picked.substr(2))


static func _carded(g) -> bool:
	return g.picked.begins_with("C:") and not g.picked.begins_with("C:" + Rules.RITE)


## The holding a territory would be settled from: the picked region card's, or the first of ours beside it.
static func _region(g, tid := "") -> Dictionary:
	if not _carded(g):
		return g.m.state.regions[g.picked.substr(2)]
	var mine: Array = g.m.state.owned(g.me)
	for r in mine:
		if tid == "" or g.m.rules.settle.targets(_me(g), r).has(tid):
			return r
	return mine[0] if not mine.is_empty() else {}


static func _me(g) -> PlayerState:
	return g.m.state.players[g.me]


static func aims(g) -> Array:
	if not _carded(g):
		return g.m.rules.settle.targets(_me(g), _region(g))
	var found := {}
	for r in g.m.state.owned(g.me):
		for t in g.m.rules.settle.targets(_me(g), r):
			found[t] = true
	var out: Array = found.keys()
	out.sort()
	return out


static func _bonus(g, tid := "") -> Dictionary:
	var rules = g.m.rules
	if not _carded(g):
		return rules.expand_bonus(_me(g), _region(g))
	return rules._expand_with(_me(g), _region(g, tid), rules.card_effect(_me(g), g.picked.substr(2)))


## Pick or unpick; one more than can be taken pushes out the oldest.
static func toggle(g, tid: String) -> void:
	if g.settle_picks.has(tid):
		g.settle_picks.erase(tid)
		return
	if not aims(g).has(tid):
		return
	var most: int = g.m.rules.settle.most(_bonus(g, tid))
	while g.settle_picks.size() >= most:
		g.settle_picks.pop_front()
	g.settle_picks.append(tid)


## Works this territory adds to the order, picked or not.
static func price(g, tid: String) -> int:
	var rules = g.m.rules
	var bonus := _bonus(g, tid)
	var list: Array = g.settle_picks.duplicate()
	if not list.has(tid):
		if list.size() >= rules.settle.most(bonus):
			list.pop_front()
		list.append(tid)
	return rules.settle.costs(list, bonus)[list.find(tid)]


static func total(g) -> int:
	var n := 0
	if g.settle_picks.is_empty():
		return n
	for x in g.m.rules.settle.costs(g.settle_picks, _bonus(g, g.settle_picks[0])):
		n += int(x)
	return n


## Would taking it bring a region card of its own (no holding of ours in that region yet)?
static func new_card(g, tid: String) -> bool:
	if g.m.rules.has_v65_rules():
		return false
	var s: GameState = g.m.state
	var geo: String = s.T[tid]["geo"]
	return not s.owned(g.me).any(func(r): return r.get("geo", "") == geo)


## The nations whose land, as far as we know it, also borders this one: they may race us for it.
static func rivals(g, tid: String) -> Array:
	var rules = g.m.rules
	var out: Array = []
	for u in rules.settle._beside(tid):
		var o: int = rules.owner_of(u)
		if o >= 0 and o != g.me and not out.has(o) and _known(g, u):
			out.append(o)
	out.sort()
	return out


static func _known(g, tid: String) -> bool:
	if not g.fog_on or g.map3d == null:
		return true
	var seen: Dictionary = g.m.state.explored.get(g.me, {})
	return g.m.state.mhex.hexes_of.get(tid, []).any(func(i): return seen.has(g.m.state.mhex.keys[i]))


static func fill(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var list := aims(g)
	g.settle_picks = g.settle_picks.filter(func(t): return list.has(t))
	var most: int = mini(rules.settle.most(_bonus(g, g.settle_picks[0] if not g.settle_picks.is_empty() else "")), list.size())
	var head := FM.row([FM.icon_rect("expand", 26), Bits.figure_text("%d/%d" % [g.settle_picks.size(), most], 18)], 5)
	box.add_child(Bits.still(head, "Expand\nPick the land on the map or here: up to %d." % most))
	var grid := GridContainer.new()
	grid.name = "Targets"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for tid in list:
		grid.add_child(_target(g, tid))
	var cost := total(g)
	var bar := FM.row([FM.icon_rect("works", 26), Bits.figure_text("%d / %d" % [cost, int(p.works)], 18, FM.RED if cost > int(p.works) else FM.INK),
		FM.meter(cost, maxi(1, int(p.works)), FM.RED if cost > int(p.works) else FM.GOLD, Vector2(150, 12))], 6)
	bar.name = "Price"
	box.add_child(Bits.still(bar, "Works\nThe price of the picks, against the Works you have."))
	var card: String = g.picked
	var action := "card" if _carded(g) else "expand"
	var arg := {"tids": g.settle_picks.duplicate()}
	if _carded(g) and not g.settle_picks.is_empty():
		arg["region"] = _region(g, g.settle_picks[0])["name"]
	var why := "Choose where the settlers go."
	if not g.settle_picks.is_empty():
		why = rules.check_play(p, card, action, arg)["why"]
	var go := Bits.act("expand", "Settle", func(): g._play_card(card, action, arg),
		{"why": why, "cost": rules.card_cost(p, card, action), "width": 130.0, "tip": "Send the settlers"})
	go.name = "Settle"
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(go)
	if list.size() > 9:       # a long list: the price and the button stay above it, not below the panel
		box.move_child(bar, grid.get_index())
		box.move_child(go, grid.get_index())


static func _target(g, tid: String) -> Button:
	var s: GameState = g.m.state
	var chosen: bool = g.settle_picks.has(tid)
	var b := FM.button("", func():
		toggle(g, tid)
		g.refresh(), "btn", 13)
	b.name = "Aim " + tid.replace(" ", "_")
	b.set_meta("tid", tid)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var gives := LandMarks.row(s, tid, LandMarks.goods_of(s, tid), 20, true)
	v.add_child(gives)
	v.add_child(FM.rule())        # above it what the land gives, below what it costs
	var tip: Array = [g._tname(tid), "Gives " + LandMarks.words(LandMarks.goods_of(s, tid))]
	if LandMarks.place_of(s, tid) != "":
		tip.append(LandMarks.place_of(s, tid))
	var cost := price(g, tid)
	var under := FM.row([FM.icon_rect("works", 16), Bits.figure_text("−%d" % cost, 14, FM.RED)], 3)
	under.alignment = BoxContainer.ALIGNMENT_CENTER
	tip.append("%d Works" % cost)
	if new_card(g, tid):
		under.add_child(FM.icon_rect("card", 20))
		tip.append("Brings a new region card")
	for o in rivals(g, tid):
		var crest: Texture2D = ArtMap.crest(s.players[o].civ)
		under.add_child(FM.figure(crest if crest != null else FM.icon("nations"), Vector2(20, 22)))
		tip.append("%s borders it too: they may race you" % s.players[o].civ)
	v.add_child(under)
	b.add_child(v)
	Bits.still(v)
	b.custom_minimum_size = Vector2(116, 64)
	v.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(60.0, v.get_combined_minimum_size().y + 14.0))
	if chosen:
		var tick := Tick.new()
		tick.text = str(g.settle_picks.find(tid) + 1)
		tick.size = Vector2(20, 20)
		tick.position = Vector2(-4, -4)
		b.add_child(tick)
	b.tooltip_text = Bits.Box.wrapped("\n".join(tip))
	_style(b, chosen, g.settle_lit == tid)
	b.mouse_entered.connect(func(): g._settle_point(tid))
	b.mouse_exited.connect(func(): g._settle_point(""))
	return b


static func _style(b: Button, chosen: bool, lit: bool) -> void:
	if chosen or lit:
		b.add_theme_stylebox_override("normal", FM.box("btn", 16, 8, FM.SKY if chosen else FM.SKY.lightened(0.55)))
	else:
		b.remove_theme_stylebox_override("normal")


## The pointer is on a territory on the map: its box answers.
static func light(g, box: Control) -> void:
	for b in box.find_children("Aim *", "Button", true, false):
		var tid: String = b.get_meta("tid")
		_style(b, g.settle_picks.has(tid), g.settle_lit == tid)


## A pick's place in the order, on a red disc.
class Tick extends Control:
	var text := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(size * 0.5, 10.0, FM.RED)
		draw_arc(size * 0.5, 10.0, 0, TAU, 24, FM.INK, 1.2, true)
		draw_string(FM.font("strong"), Vector2(0, size.y * 0.5 + 5.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, FM.LIGHT)
