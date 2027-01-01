## The region in the side panel, on one screen: a header, the region drawn in its own shape and one small card for each
## territory (linked to its patch by numeral, tone and an ink line). The rest of a territory is in its popup
## (ui/panels/territory_pop.gd). Everything a word was taken from is in a tooltip.
extends RefCounted

const RegionMap := preload("res://ui/region_map.gd")
const Bits := preload("res://ui/bits.gd")
const Box := preload("res://ui/choice_box.gd")
const PeopleView := preload("res://ui/people_view.gd")
const Words := preload("res://ui/panels/words.gd")
const Names := preload("res://ui/names.gd")
const ModelPic := preload("res://ui/model_pic.gd")
const RegionParts := preload("res://ui/region_parts.gd")
const WonderPanel := preload("res://ui/panels/wonders.gd")
const LandMarks := preload("res://ui/land_marks.gd")
const CLASSIC_BUILDING_EFFECTS := ["draw", "levy_draw", "levy_twice", "cheaper", "two_actions", "retain"]
const BUILD_ICONS := {"Fort": "walls", "Rail": "railway"}
## a region's tie -> [icon, what its people care about]
const TIES := {"trade": ["trade", "Its people hate war with them: -1 morale when we strike without cause."],
	"kin": ["people", "Its people hate an attack on their kin: -1 morale when we strike without cause."],
	"frontier": ["front", "It likes Claims and victories nearby: +1 morale."],
	"heartland": ["house", "It hates losing territory: -1 morale."],
	"faith": ["rite", "It hates rites: -1 morale."]}
const MAP_LOW := 52.0       # the region's map is never lower than this


## `headed` false: under a picked region card, which has its own heading.
static func view(g, box: Control, rn: String, headed := true) -> void:
	var s: GameState = g.m.state
	var p: PlayerState = s.players[g.me]
	var r: Dictionary = s.regions[rn]
	var tids: Array = r.get("terr", {}).keys()
	tids.sort()
	var others: Array = RegionParts.parts_of(g.m.rules, g.me, rn, g.fog_on)["others"]
	if headed and not tids.has(g.sel_territory) and not others.any(func(e): return e["known"] and e["tid"] == g.sel_territory):
		g.sel_territory = ""        # the region as a whole
	var header := _header(g, box, p, rn, headed, tids.size(), others.size())
	if s.mhex != null:
		_linked(g, box, p, rn, tids, others, g.m.rules.ppl.forecast(p), header)


static func campaign_view(g, box: Control, rn: String) -> void:
	var rules = g.m.rules
	var s: GameState = g.m.state
	var p: PlayerState = s.players[g.me]
	var r: Dictionary = s.regions[rn]
	var tids: Array = r["terr"].keys()
	tids.sort()
	var others: Array = RegionParts.parts_of(rules, g.me, rn, g.fog_on)["others"]
	var known := tids.filter(func(t): return PeopleView.in_sight(g, t))
	for entry in others:
		if entry["known"]:
			known.append(entry["tid"])
	if not known.has(g.sel_territory) and not tids.has(g.sel_territory):
		g.sel_territory = ""
	_header(g, box, p, rn, true, tids.size(), others.size())
	if s.mhex != null:
		var map := RegionMap.new()
		map.name = "RegionMap"
		var flow = g.map3d.flow if g.map3d != null and g.map3d.ink else null
		var owner: int = r["owner"]
		map.setup(s, rn, s.players[owner].color.lightened(0.32) if owner >= 0 else FM.PAPER, flow, others)
		map.custom_minimum_size.y = 112 if g.sel_territory == "" else 94
		map.chosen = g.sel_territory
		map.chosen_patch.connect(func(tid):
			if known.has(tid) or _remembered(g, tid):
				_choose(g, tid))
		box.add_child(map)

	var tabs := Bits.flow([], 4)
	var overview := FM.button("Holding", func(): _choose(g, ""), "btn", 14)
	overview.disabled = g.sel_territory == ""
	tabs.add_child(overview)
	for tid: String in tids:
		if not known.has(tid) and not _remembered(g, tid):
			continue
		var type := LandMarks.place_of(s, tid)
		var title := type if type != "" else String(s.TT.get(tid, "plains")).capitalize()
		var button := FM.button(title, _choose.bind(g, tid), "btn", 14)
		button.icon = FM.icon(LandMarks.main_icon(s, tid))
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 18)
		button.tooltip_text = g._tname(tid)
		button.disabled = tid == g.sel_territory
		tabs.add_child(button)
	box.add_child(tabs)
	box.add_child(FM.rule())

	if g.sel_territory == "":
		for tid: String in tids:
			if not known.has(tid) and not _remembered(g, tid):
				continue
			var seen := known.has(tid)
			var goods: Dictionary = rules.dev.territory_output(tid) if seen else {}
			var line := LandMarks.output_line(goods, seen)
			var btn := FM.button(g._tname(tid) + "\n" + line, _choose.bind(g, tid), "btn", 14)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(btn)
		if r["owner"] == p.pid and g._my_turn() and g._held_cards(p).has("C:Railway Contract"):
			var args := {"region": rn, "what": "rail"}
			g._option_row(box, g._entry(p, "C:Railway Contract", "Railway Contract", "card", args, "railway",
				"", func(): g._play_card("C:Railway Contract", "card", args, true)))
		return

	var tid: String = g.sel_territory
	var seen := PeopleView.in_sight(g, tid)
	if not seen and not _remembered(g, tid):
		return
	var output: Dictionary = rules.dev.territory_output(tid) if seen else {}
	g._h(box, g._tname(tid), 20)
	g._line(box, "%s · %s" % [String(s.TT.get(tid, "plains")).capitalize(),
		rules.holder_name(tid) if seen else "Out of sight"], 14, FM.INK_SOFT)
	g._line(box, LandMarks.output_line(output, seen), 14)
	if seen:
		g._line(box, "%d residents · room for %d" % [rules.ppl.count(tid), rules.ppl.capacity(tid)], 14)
		var forecast: Dictionary = rules.ppl.forecast(p)
		for state in _states(g, p, tid, true, forecast):
			if state[0] != "building":
				g._line(box, state[1], 14, FM.RED)
	if p.surveys.has(tid):
		var report: Dictionary = p.surveys[tid]
		var said := "Survey expedition ordered" if not report.has("round") else "Surveyed in round %d" % report["round"]
		g._line(box, said, 14, FM.INK_SOFT)
	if not seen:
		return
	if rules.owner_of(tid) == p.pid:
		var jobs: Array = PeopleView.labour(rules, p)["rows"].filter(func(row): return row["pr"]["tid"] == tid)
		if g._my_turn() or not jobs.is_empty():
			var slots := _slots(g, tid)
			var head := FM.heading("Construction", 17)
			head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.add_child(FM.row([head, FM.label("%d/%d sites" % [slots[0], slots[1]], 13, FM.INK_SOFT)], 8))
			for job in jobs:
				box.add_child(_project(g, job))
			if g._my_turn():
				site_orders(g, box, p, tid)
	var assets := VBoxContainer.new()
	_infrastructure(g, assets, tid)
	detail(g, assets, p, tid, false)
	if assets.get_child_count() > 0:
		g._h(box, "Buildings and infrastructure", 17)
		box.add_child(assets)
	else:
		assets.free()


static func _infrastructure(g, box: Control, tid: String) -> void:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var hexes: Array = s.mhex.hexes_of.get(tid, []) if s.mhex != null else []
	var rail := hexes.any(func(i): return s.rail.has(i))
	var road := hexes.any(func(i): return s.road.has(i))
	var walls: int = rules.war.walls(tid)
	var marks := Bits.flow([], 8)
	if rail:
		var owner: int = rules.owner_of(tid)
		var idle: bool = owner == g.me and s.players[owner].rail_cold
		marks.add_child(Bits.chip([FM.icon_rect("railway", 19), FM.label("Rail idle" if idle else "Rail", 14)],
			"Rail needs Fuel at Upkeep and carries more freight when supplied." if owner == g.me else "Rail corridor."))
	if road:
		marks.add_child(Bits.chip([FM.icon_rect("move", 19), FM.label("Road", 14)], "Improves movement and freight capacity."))
	if walls > 0:
		marks.add_child(Bits.chip([FM.icon_rect("walls", 19), FM.label("Walls %d" % walls, 14)], "Protection against occupation."))
	if marks.get_child_count() > 0:
		box.add_child(marks)
	else:
		marks.free()


static func _remembered(g, tid: String) -> bool:
	if not g.fog_on or g.m.state.over or g.m.state.mhex == null:
		return true
	var s: GameState = g.m.state
	var memory: Dictionary = s.explored.get(g.me, {})
	return s.mhex.hexes_of.get(tid, []).any(func(i): return memory.has(s.mhex.keys[i]))


static func site_orders(g, box: Control, p: PlayerState, tid: String) -> void:
	var rules = g.m.rules
	var has_order := false
	for card: String in g._held_cards(p):
		if not card.begins_with("C:"):
			continue
		var effect: Dictionary = rules.card_effect(p, card.substr(2))
		if not effect.has("commission") or Rules.Industry.site_problem(rules, p, effect["commission"], tid) != "":
			continue
		has_order = true
		var args := {"tid": tid}
		var confirm := func(): g._play_card(card, "card", args, true)
		var name := "%s · %s" % [card.substr(2), effect["commission"]]
		g._option_row(box, g._entry(p, card, name, "card", args, "develop", "", confirm))
	if not has_order:
		g._line(box, "No construction order in your hand fits this site.", 14, FM.INK_SOFT)


static func _header(g, box: Control, p: PlayerState, rn: String, headed: bool, held := 0, shut := 0) -> Control:
	var s: GameState = g.m.state
	var r: Dictionary = s.regions[rn]
	var o: int = r["owner"]
	var row := FM.row([], 8)
	if o >= 0:
		var crest := FM.figure(g._emblem(s.players[o].civ), Vector2(34, 36))
		crest.tooltip_text = "Held by %s" % s.players[o].civ
		row.add_child(crest)
	elif r.get("kind", "") == "city":
		var crest := LandMarks.city_mark(34)
		crest.mouse_filter = Control.MOUSE_FILTER_PASS
		crest.tooltip_text = "Held by %s" % g.m.rules.holder_name(r["terr"].keys()[0])
		row.add_child(crest)
	elif r["npc"] != "":
		var crest := FM.icon_rect("kingdom", 34)
		crest.tooltip_text = "Held by %s" % Names.kingdom(r["npc"])
		row.add_child(crest)
	var name: Label = FM.title(g.nice(rn), 22) if headed else FM.label("", 14)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if o < 0 and r["npc"] == "" and headed:
		name.tooltip_text = "Held by nobody"
		name.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(name)
	if shut > 0:
		var tip := "%s %d of the region's %d territories." % ["You hold" if o == g.me else "This holding has", held, held + shut]
		var count := Bits.count("land", "%d/%d" % [held, held + shut], tip, FM.INK, 22)
		count.name = "Held"
		row.add_child(count)
	if r.has("morale"):
		for x in _mood(g, rn):
			row.add_child(x)
	if o < 0 and r["npc"] != "":
		var rel: int = s.get_rel(g.me, r["npc"])
		row.add_child(Bits.count("nations", str(rel), "%s: relations with you %d" % [Names.kingdom(r["npc"]), rel], FM.INK, 24))
	if o == g.me:
		row.add_child(_priority(g, p, rn))
	if headed:
		row.add_child(g._close_btn())
	if row.get_child_count() > 1 or headed:
		box.add_child(row)
	return row


## The region's mood as a flag, and beside it what its people care about.
static func _mood(g, rn: String) -> Array:
	var s: GameState = g.m.state
	var morale = g.m.rules.morale
	var step: int = morale.of(rn)
	var flag := Bits.morale(step, "%s\nMorale %d of 4. It multiplies what the region gives at Upkeep." % [Bits.mood_said(g.m.rules, step), step], 26)
	flag.name = "Morale"
	var out: Array = [flag]
	var said: Array = morale.ties_text(rn)
	var ties: Array = s.regions[rn].get("ties", [])
	for i in ties.size():
		out.append(tie_mark(g, ties[i], said[i]))
	return out


## One tie: the other nation's crest with the kind on its corner, or the kind alone.
static func tie_mark(g, tie: Dictionary, said: String, px := 26) -> Control:
	var look: Array = TIES[tie["kind"]]
	var with: int = tie["with"]
	var pic: Control = FM.figure(g._emblem(g.m.state.players[with].civ), Vector2(px, px)) if with >= 0 else FM.icon_rect(look[0], px)
	if with >= 0:
		Bits.marked(pic, look[0], "", roundi(px * 0.55))
	pic.name = "Tie " + String(tie["kind"])
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Bits.still(pic, Box.wrapped("%s\n%s" % [said, look[1]]))
	return pic


## Where the first new person of each round goes.
static func _priority(g, p: PlayerState, rn: String) -> Button:
	var on: bool = p.priority == rn
	var pic := Bits.marked(FM.icon_rect("people", 28), "pin", "", 15)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := Bits.act("people", "", func():
		g.send({"type": "priority", "region": "" if on else rn})
		g.refresh(), {"pic": pic, "px": 28, "width": 44.0, "chosen": on,
		"tip": ("%s%s. The first new resident each round goes here if there is room." % [
			"Direct migration here" if g.m.rules.has_v65_rules() else "Settle here first", " (chosen)" if on else ""]),
		"why": "" if g._my_turn() else "Not your turn."})
	b.name = "Settle here first"
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


# ------------------------------------------------------------------ the map and its cards
static func _linked(g, box: Control, p: PlayerState, rn: String, tids: Array, others: Array, forecast: Dictionary, header: Control) -> void:
	var s: GameState = g.m.state
	var o: int = s.regions[rn]["owner"]
	var linked := Linked.new()
	linked.g = g
	linked.header = header
	# how tall the panel is inside; cards are packed tighter when the usual ones would not fit
	var style: StyleBox = g.ctx_panel.get_theme_stylebox("panel")
	linked.room = g.ctx_panel.size.y - style.get_margin(SIDE_TOP) - style.get_margin(SIDE_BOTTOM)
	var dense := int(160.0 + ceili(tids.size() / 2.0) * 112.0 + ceili(others.size() / 2.0) * 56.0 > linked.room)
	if dense == 1 and tids.size() > 4 and linked.room < 420.0:
		dense = 2        # three rows on a low screen
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	linked.add_child(v)
	var map := RegionMap.new()
	map.name = "RegionMap"
	v.add_child(map)
	var flow = null
	if g.map3d != null and g.map3d.ink:
		flow = g.map3d.flow
	map.setup(s, rn, s.players[o].color.lightened(0.35) if o >= 0 else Color("#d9cfae"), flow, others)
	map.custom_minimum_size.y = MAP_LOW if dense > 0 else 160.0
	linked.map = map

	# the cards stand under their patches: west to the left, north to the top, so that the lines don't cross
	# (some territories have no ground of their own on the map: no patch, no numeral, their cards last)
	var order: Array = tids.filter(func(t): return map.geo.get("spot", {}).has(t))
	var groundless: Array = tids.filter(func(t): return not order.has(t))
	order.sort_custom(func(a, b): return map.place_of(a).x < map.place_of(b).x)
	var half := ceili(order.size() / 2.0)
	var sides: Array = [order.slice(0, half), order.slice(half)]
	for side in sides:
		side.sort_custom(func(a, b): return map.place_of(a).y < map.place_of(b).y)
	var reading: Array = []
	for i in half:
		for side in sides:
			if i < side.size():
				reading.append(side[i])
	for i in reading.size():
		map.numerals[reading[i]] = FM.roman(i + 1)
	reading.append_array(groundless)

	var grid := GridContainer.new()
	grid.columns = 2 if reading.size() + others.size() > 1 else 1
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4 if dense == 2 else 8)
	v.add_child(grid)
	linked.grid = grid
	for i in reading.size():
		var tid: String = reading[i]
		var card := _card(g, p, tid, forecast, map.numerals.get(tid, ""), map.tone(tid), dense)
		grid.add_child(card)
		linked.cards[tid] = card
		linked.column[tid] = i % grid.columns
		card.mouse_entered.connect(linked.point.bind(tid))
		card.mouse_exited.connect(linked.unpoint.bind(tid))
		_clicks(g, card, tid, "land")
	for e in others:        # the rest of the region, after the holding's own
		var tid: String = e["tid"]
		var card := _shut_card(g, e, dense)
		grid.add_child(card)
		linked.column[tid] = (grid.get_child_count() - 1) % grid.columns
		if not e["known"]:
			continue          # nothing to point at: the fog hides its shape
		linked.cards[tid] = card
		card.mouse_entered.connect(linked.point.bind(tid))
		card.mouse_exited.connect(linked.unpoint.bind(tid))
		card.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
				_choose(g, tid))
	map.chosen = g.sel_territory
	map.pointed.connect(func(tid): linked.point(tid) if tid != "" else linked.unpoint(linked.lit))
	map.chosen_patch.connect(func(tid): _choose(g, tid))
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(linked.draw_line_on.bind(over))
	linked.add_child(over)
	linked.over = over
	linked.sort_children.connect(func(): over.queue_redraw.call_deferred())
	grid.sort_children.connect(func(): over.queue_redraw.call_deferred())
	grid.minimum_size_changed.connect(func(): linked.fit.call_deferred())
	linked.ready.connect(func(): linked.fit.call_deferred())
	linked.tree_exiting.connect(linked.let_go)
	box.add_child(linked)


static func _choose(g, tid: String) -> void:
	if g.sel_territory == tid:
		return
	g.sel_territory = tid
	g.refresh.call_deferred()


static func _open(g, tid: String, kind: String) -> void:
	g.sel_territory = tid
	g.terr_pop.open(kind, tid)
	g.refresh.call_deferred()


## A click on `c` selects the territory, a double click opens its popup `kind`. `once`: one click opens it.
static func _clicks(g, c: Control, tid: String, kind: String, once := false) -> void:
	c.gui_input.connect(func(ev):
		if not ev is InputEventMouseButton or ev.button_index != MOUSE_BUTTON_LEFT:
			return
		if ev.pressed:
			c.set_meta("twice", ev.double_click)
			return
		if once or c.get_meta("twice", false):
			c.set_meta("twice", false)
			_open(g, tid, kind)
		else:
			_choose(g, tid))


## A picture on a card that takes its own clicks.
static func _live(g, c: Control, tid: String, kind: String, once := false) -> void:
	for x in c.find_children("*", "Control", true, false):
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_clicks(g, c, tid, kind, once)


class Linked extends MarginContainer:
	var g
	var map: Control
	var grid: GridContainer
	var over: Control
	var cards := {}          # tid -> card
	var column := {}         # tid -> 0 or 1
	var lit := ""
	var header: Control
	var room := 0.0         # the panel's inside height

	## The map gets what the header and the cards leave.
	func fit() -> void:
		if not is_inside_tree() or not is_instance_valid(map):
			return
		var left: float = room - header.get_combined_minimum_size().y - grid.get_combined_minimum_size().y - 16.0
		var tall := clampf(floorf(left), MAP_LOW, 190.0)
		if map.custom_minimum_size.y != tall:
			map.custom_minimum_size.y = tall

	func let_go() -> void:
		if lit != "":
			_on_map("")

	func _on_map(tid: String) -> void:
		if g.map3d != null and g.picking.is_empty() and g.map3d.has_method("show_territory"):
			g.map3d.show_territory(tid)

	func point(tid: String) -> void:
		var was := lit
		lit = tid
		_show(was)
		_show(tid)
		map.light(tid)
		over.queue_redraw()
		_on_map(tid)

	func unpoint(tid: String) -> void:
		if lit != tid or tid == "":
			return
		lit = ""
		_show(tid)
		map.light("")
		over.queue_redraw()
		_on_map("")

	func _show(tid: String) -> void:
		if cards.has(tid):
			var card: PanelContainer = cards[tid]
			card.add_theme_stylebox_override("panel", card.get_meta("lit" if tid == lit else "plain"))

	## From the dot under the patch's picture, down the gutter, into the card's edge.
	func draw_line_on(c: Control) -> void:
		var tid: String = lit if cards.has(lit) else g.sel_territory
		if not cards.has(tid) or not is_instance_valid(map) or not map.geo.get("spot", {}).has(tid):
			return
		var back := c.get_global_transform().affine_inverse()
		var from: Vector2 = back * (map.get_global_transform() * map.spot(tid)) + Vector2(0, 17)
		var card: Control = cards[tid]
		var rect: Rect2 = back * card.get_global_rect()
		var top: float = (back * grid.get_global_rect()).position.y
		var pts := PackedVector2Array()
		if grid.columns == 1:
			var to := Vector2(clampf(from.x, rect.position.x + 20, rect.end.x - 20), rect.position.y)
			_bezier(pts, from, Vector2(from.x, lerpf(from.y, to.y, 0.6)), Vector2(to.x, lerpf(from.y, to.y, 0.4)), to)
		else:
			var left: bool = column[tid] == 0
			var gutter: float = (back * grid.get_global_rect()).get_center().x
			var to := Vector2(rect.end.x if left else rect.position.x, rect.position.y + 20)
			var mouth := Vector2(gutter, top - 4)
			_bezier(pts, from, Vector2(from.x, lerpf(from.y, top, 0.75)), Vector2(gutter, top - 30), mouth)
			pts.append(Vector2(gutter, to.y - 9))
			_bezier(pts, Vector2(gutter, to.y - 9), Vector2(gutter, to.y - 2), Vector2(gutter, to.y), to)
		c.draw_polyline(pts, Color(FM.PAPER, 0.85), 4.0, true)
		c.draw_polyline(pts, FM.INK, 1.5, true)
		c.draw_circle(from, 3.0, FM.INK)
		c.draw_circle(pts[-1], 2.6, FM.INK)

	static func _bezier(into: PackedVector2Array, a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
		for i in 21:
			into.append(a.bezier_interpolate(b, c, d, i / 20.0))


## The swatch in the corner of a card: the patch's tone and numeral.
class Key extends Control:
	var text := ""
	var tone := Color.WHITE

	func _draw() -> void:
		var at := size * 0.5
		RegionMap.numeral(self, at, text, tone)


static func _key(text: String, tone: Color) -> Control:
	var k := Key.new()
	k.text = text
	k.tone = tone
	k.custom_minimum_size = Vector2(20, 20)
	k.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return k


static func _pic(t: Texture2D, px: int) -> TextureRect:
	var r := FM.figure(t, Vector2(px, px))
	r.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return r


## A building's painting, else its model from the map.
static func _building(g, id: String, px: int) -> Control:
	var t := ArtMap.tex("buildings", id)
	if t != null:
		return _pic(t, px)
	var model: String = g.m.rules.dev.data(id).get("model", "")
	if model == "":
		return _pic(FM.icon("develop"), px)
	var c: Control = ModelPic.of(model, px)
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return c


static func _wonder_pic(name: String, px: int) -> Control:
	var model: String = Content.table("WONDERS4").get(name, {}).get("model", "")
	if model == "":
		return _pic(FM.icon("wonders"), px)
	var c: Control = ModelPic.of(model, px)
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return c


## [mark, sentence] for why a development isn't working, or [].
static func _idle_mark(g, tid: String, d: Dictionary) -> Array:
	var st: Dictionary = PeopleView.state_of(g.m.rules, tid, d)
	if d.get("ruin", false):
		return ["raze", "In ruins."]
	if d.get("cold", false):
		return ["short", st["text"].capitalize()]
	if d.get("commissioning", false):
		return ["building", "Commissions at the next Upkeep."]
	if int(d.get("from", 0)) > g.m.state.turn:
		return ["building", "Starts next round."]
	if st["text"] == "idle in foreign hands":
		return ["idle", "Idle in foreign hands."]
	return []


## Developments that take a slot, projects included, and how many there are room for.
static func _slots(g, tid: String) -> Array:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var owner: int = rules.owner_of(tid)
	var pre: String = s.prebuilt.get(tid, "")
	var used: int = rules.dev.built(tid).filter(func(d): return d["id"] != pre).size()
	used += s.projects.filter(func(x): return x["tid"] == tid and x["pid"] == owner and x["kind"] == "develop").size()
	if rules.dev.forted(tid):
		used += 1
	var slots: int = rules.dev.slots(tid)
	return [mini(used, slots), slots]


static func _states(g, p: PlayerState, tid: String, seen: bool, forecast: Dictionary) -> Array:
	var s: GameState = g.m.state
	var ppl = g.m.rules.ppl
	var out: Array = []
	if seen and ppl.besieged(tid):
		out.append(["besieged", "Besieged: it lives only on what it makes itself."])
	if s.restless.has(tid):
		out.append(["restless", "Restless: it gives nothing."])
	if s.occ.has(tid):
		out.append(["occupied", "Occupied: it gives nothing."])
	if s.projects.any(func(x): return x["tid"] == tid and x["pid"] == g.me):
		out.append(["building", "A project is being built here."])
	if g.m.rules.owner_of(tid) == g.me and forecast.get("leave", []).has(tid) and ppl.count(tid) <= ppl.capacity(tid) \
			and int(ppl.food(p)["short"]) > 0:
		out.append(["hungry", "Hungry: someone is expected to leave for want of Grain."])
	var campaign: bool = g.m.rules.has_v65_rules()
	var claimed: Dictionary = s.T[tid].get("claimed", {})
	if campaign:
		if not seen:
			return [["fog", "Out of sight: only what is known of the land."]]
		return out
	if not claimed.is_empty():
		var after: int = int(claimed["round"]) + int(g.m.rules.q["score"]["conquest_after"])
		out.append(["vp", "Claimed by %s: %s." % [s.players[claimed["by"]].civ,
			"counts as Conquest" if s.turn >= after else "counts as Conquest from round %d" % after]])
	if not seen:
		out.append(["fog", "Out of sight: only what is known of the land."])
	return out


static func _card(g, p: PlayerState, tid: String, forecast: Dictionary, numeral: String, tone: Color, dense := 0) -> PanelContainer:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var seen := PeopleView.in_sight(g, tid)
	var place := LandMarks.place_of(s, tid)
	var chosen: bool = tid == g.sel_territory
	var ground: String = s.TT.get(tid, "plains")
	var tip: Array = [("%s. " % numeral if numeral != "" else "") + g._tname(tid)]
	tip.append("%s on %s." % [place, ground] if place != "" else ground.capitalize() + ".")
	if numeral == "":
		tip.append("It has no ground of its own on the map.")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1 if dense == 2 else 3)

	var px: int = [28, 22, 18][dense]
	# what it gives heads the card; land that gives nothing now shows what it would, greyed
	var out: Dictionary = rules.dev.territory_output(tid) if seen else {}
	var idle: bool = seen and out.is_empty()
	var head := LandMarks.row(s, tid, out if not out.is_empty() else LandMarks.goods_of(s, tid), [22, 19, 16][dense])
	if idle:
		head.modulate = Color(1, 1, 1, 0.4)
	head.name = "Gives"
	tip.append("Gives nothing now" if idle else "Gives " + LandMarks.words(out if seen else LandMarks.goods_of(s, tid)))
	var under: Control = v        # where the people go: in a packed card, under the goods
	var top := FM.row([], 4)
	if dense == 1:
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(head)
		top.add_child(words)
		under = words
	else:
		top.add_child(head)
	for state in _states(g, p, tid, seen, forecast):
		var mark := FM.icon_rect(state[0], [18, 16, 14][dense])
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(mark)
		tip.append(state[1])
	if numeral != "":
		top.add_child(_key(numeral, tone))
	v.add_child(top)

	var made: Array = []        # what stands here, as small pictures
	var live: Array = []        # [picture, popup, opens at once]
	if seen:
		var ppl = rules.ppl
		var people := People.make(ppl.count(tid), ppl.capacity(tid), forecast.get("arrive", []).count(tid), forecast.get("leave", []).count(tid))
		var said := "%d/%d" % [people.people, people.room]
		var full := FM.RED if people.people > people.room else FM.INK
		tip.append(people.said())
		if dense == 2:        # a number in place of the figures, in one flow with the rest
			made.append(Bits.count("people", said, "", full, 17))
			people.free()
		else:
			people.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			under.add_child(FM.row([people, FM.label(said, 13, full, "strong")], 4))
		for d in PeopleView.standing(s, tid):
			var one := _building(g, d["id"], px)
			var mark := _idle_mark(g, tid, d)
			if not mark.is_empty():
				one.self_modulate = Color(1, 1, 1, 0.45)
				Bits.marked(one, mark[0], "", 12)
			made.append(one)
			live.append([one, "land", true])
			tip.append("%s: %s" % [d["id"], PeopleView.state_of(rules, tid, d)["text"]])
		if rules.owner_of(tid) == g.me:
			for pr in s.projects:
				if pr["tid"] == tid and pr["pid"] == g.me:
					var rising := VBoxContainer.new()
					rising.add_theme_constant_override("separation", 1)
					rising.add_child(Bits.marked(_project_pic(g, pr, px), "building", "", 12))
					var bar := Progress.new()
					var total := maxi(1, int(pr["cost"]["works"]))
					bar.share = 1.0 - float(pr["left"]) / total
					bar.custom_minimum_size = Vector2(px, 5)
					rising.add_child(bar)
					made.append(rising)
					live.append([rising, "land", true])
					tip.append("Building: %s" % PeopleView.project_name(s, pr))
		var slots := _slots(g, tid)
		for i in slots[1] - slots[0]:
			var frame := Slot.new()
			frame.name = "Slot %d" % i
			frame.custom_minimum_size = Vector2(px, px)
			made.append(frame)
			var own: bool = rules.owner_of(tid) == g.me
			live.append([frame, "build" if own and g._my_turn() else "land", false])
		tip.append("%d of %d building slot%s used" % [slots[0], slots[1], "" if slots[1] == 1 else "s"])
	var circle: Dictionary = s.T[tid].get("circle", {})
	if circle.get("found", false):
		made.append(_pic(FM.place("Circle"), px))
		live.append([made.back(), "land", true])
		tip.append(String(circle["name"]))
	if s.wonders.has(tid) and s.wonders[tid]["found"]:
		made.append(_wonder_pic(s.wonders[tid]["name"], px))
		live.append([made.back(), "land", true])
		tip.append(String(s.wonders[tid]["name"]))
	if not made.is_empty():
		v.add_child(Bits.flow(made, 3))

	var card := Bits.tile(v, chosen)
	var paper: StyleBox = card.get_theme_stylebox("panel")
	paper.set_content_margin_all([7, 5, 3][dense])
	card.name = "Card " + tid.replace(" ", "_")
	card.set_meta("tid", tid)
	card.size_flags_vertical = Control.SIZE_FILL
	card.set_meta("plain", card.get_theme_stylebox("panel"))
	card.set_meta("lit", FM.box("panel_single", 10, [7, 5, 3][dense], FM.SKY.lightened(0.62)))
	Bits.still(v)
	for x in live:
		_live(g, x[0], tid, x[1], x[2])
		if x[0] is Slot:
			x[0].tooltip_text = "Empty slot\nDouble click to build here."
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = Box.wrapped("\n".join(tip))
	return card


## A territory of the region that is not the holding's: greyed, locked, with its holder and what the land would give.
static func _shut_card(g, e: Dictionary, dense: int) -> PanelContainer:
	var tid: String = e["tid"]
	var known: bool = e["known"]
	var s: GameState = g.m.state
	var px: int = [28, 24, 20][dense]
	var row := FM.row([], 5)
	var lock := _pic(FM.icon("locked" if known else "fog"), px - 4 if known else px)
	lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(lock)
	var tip: Array = [g._tname(tid) if known else "Unexplored", e["said"]]
	var out: Dictionary = g.m.rules.dev.base_out(tid) if known else {}
	if known:
		var gives := LandMarks.row(s, tid, out, [19, 17, 15][dense])
		row.add_child(gives)
		tip.append("Would give " + LandMarks.words(out))
		var holder: Control = LandMarks.city_mark(22) if e["city"] else (_pic(e["emblem"], 22) if e["emblem"] != null else NoOne.new())
		holder.custom_minimum_size = Vector2(22, 22)
		holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(holder)
	else:
		row.add_child(Bits.still(Control.new()))
		row.get_child(-1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card := Bits.tile(row, known and tid == g.sel_territory)
	var margin: int = [6, 4, 3][dense]
	card.get_theme_stylebox("panel").set_content_margin_all(margin)
	card.name = "Locked " + tid.replace(" ", "_")
	card.set_meta("tid", tid)
	card.set_meta("plain", card.get_theme_stylebox("panel"))
	card.set_meta("lit", FM.box("panel_single", 10, margin, FM.SKY.lightened(0.62)))
	card.modulate = Color(0.9, 0.9, 0.92, 0.82)
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN     # beside a tall card it stays small
	Bits.still(row)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	if known:
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = Box.wrapped("\n".join(tip))
	return card


## Nobody's crest.
class NoOne extends Control:
	func _draw() -> void:
		RegionParts.ring(self, size * 0.5, minf(size.x, size.y) * 0.36)


## How far a project has come, under its picture.
class Progress extends Control:
	var share := 0.0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), FM.PAPER)
		draw_rect(Rect2(0, 0, size.x * clampf(share, 0.0, 1.0), size.y), FM.GOLD)
		draw_rect(Rect2(Vector2.ZERO, size), Color(FM.INK, 0.8), false, 1.0)


## An empty building slot.
class Slot extends Control:
	func _draw() -> void:
		var c := [Vector2(2, 2), Vector2(size.x - 2, 2), size - Vector2(2, 2), Vector2(2, size.y - 2)]
		for i in 4:
			draw_dashed_line(c[i], c[(i + 1) % 4], Color(FM.INK, 0.45), 1.1, 4.0)


## People as small figures: living here, leaving, arriving, empty room.
class People extends Control:
	const STEP := 11.0
	const PX := 15.0
	var people := 0
	var room := 0
	var arriving := 0
	var leaving := 0

	static func make(people_: int, room_: int, arriving_ := 0, leaving_ := 0) -> People:
		var c := People.new()
		c.people = people_
		c.room = room_
		c.arriving = arriving_
		c.leaving = leaving_
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.resized.connect(c.update_minimum_size)
		return c

	func said() -> String:
		var out := "%d people, room for %d." % [people, room]
		if arriving > 0:
			out += " %d more expected at the next Upkeep." % arriving
		if leaving > 0:
			out += " %d expected to leave." % leaving
		return out

	func _count() -> int:
		return maxi(room, people + arriving)

	func _per_line() -> int:
		return maxi(1, int((maxf(size.x, 6.0 * STEP) - (PX - STEP)) / STEP))

	func _get_minimum_size() -> Vector2:
		return Vector2(minf(_count(), 6) * STEP + PX - STEP, ceili(_count() / float(_per_line())) * PX)

	func _draw() -> void:
		var per := _per_line()
		for i in _count():
			var at := Rect2((i % per) * STEP, (i / per) * PX, PX, PX)
			var kind := "person_none"
			if i < people:
				kind = "person_gone" if i >= people - leaving else "person"
			elif i < people + arriving:
				kind = "person_new"
			draw_texture_rect(FM.icon(kind), at, false, FM.RED if i < people and i >= room else Color.WHITE)


# ------------------------------------------------------------------ all of one territory, for its popup
static func detail(g, box: Control, p: PlayerState, tid: String, projects := true) -> void:
	var s: GameState = g.m.state
	var rules = g.m.rules
	if PeopleView.in_sight(g, tid):
		_developments(g, box, tid)
		if projects and rules.owner_of(tid) == g.me:
			for row in PeopleView.labour(rules, s.players[g.me])["rows"]:
				if row["pr"]["tid"] == tid:
					box.add_child(_project(g, row))
	var mine: bool = rules.owner_of(tid) == g.me and g._my_turn()
	var circle: Dictionary = s.T[tid].get("circle", {})
	if circle.get("found", false):
		_circle(g, box, p, tid, circle, mine)
	if s.wonders.has(tid) and s.wonders[tid]["found"]:
		_wonder(g, box, p, tid, mine)


static func _developments(g, box: Control, tid: String) -> void:
	var s: GameState = g.m.state
	var list: Array = PeopleView.standing(s, tid)
	if list.is_empty():
		return
	var grid := GridContainer.new()
	grid.columns = 2 if list.size() > 1 else 1
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for d in list:
		grid.add_child(_development(g, tid, d))
	box.add_child(grid)


static func _development(g, tid: String, d: Dictionary) -> Control:
	var rules = g.m.rules
	var id: String = d["id"]
	var data: Dictionary = rules.dev.data(id)
	var st: Dictionary = PeopleView.state_of(rules, tid, d)
	var mark := _idle_mark(g, tid, d)
	var pic := _building(g, id, 40)
	if not mark.is_empty():
		pic.self_modulate = Color(1, 1, 1, 0.45)
		Bits.marked(pic, mark[0], "", 18)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name := FM.label(id, 13, FM.INK, "strong")
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.custom_minimum_size.x = 100
	v.add_child(name)

	var staff: Dictionary = {}
	for x in rules.ppl.staffing(tid):
		if x["id"] == id:
			staff = x
	var effect: Dictionary = data.get("effect", {}).duplicate(true)
	var description: String = data.get("text", "")
	if rules.has_v65_rules():
		for key in CLASSIC_BUILDING_EFFECTS:
			if effect.erase(key):
				description = ""
	var chips: Array = []
	var live: bool = mark.is_empty()
	var recipe: Dictionary = data.get("recipe", {})
	if not recipe.is_empty():
		var text := "%d Works per batch · uses %s" % [recipe["works"], Rules._spell(recipe["inputs"])]
		v.add_child(FM.wrap(FM.label(text, 13, FM.INK_SOFT), 0))
		if rules.owner_of(tid) == g.me:
			for report: Dictionary in g.m.state.players[g.me].industry:
				if report["tid"] == tid and report["name"] == id:
					var status := "Last Upkeep · %d Works" % report["works"]
					if report["reason"] != "":
						status += " · " + report["reason"]
					v.add_child(FM.wrap(FM.label(status, 13, FM.INK), 0))
					break
	for per in ["out", "per_route"]:
		var gives: Dictionary = effect.get(per, {})
		for k in gives.keys():
			if not Box.GOODS.has(k):
				continue
			var full := int(gives[k])
			var now: int = 0 if not live else (full if staff.is_empty() else rules.ppl.share(tid, full, staff["housing"], staff["staff"]))
			var icons: Array = [Box.GOODS[k]] + (["route"] if per == "per_route" else [])
			chips.append(Box.chip(icons, ("+%d" % now) if now >= 0 else "−%d" % -now, now < full))
			gives.erase(k)
		if gives.is_empty():
			effect.erase(per)
	var rest: Dictionary = Box.chips_of({"effect": effect, "text": description}) if not effect.is_empty() else {"chips": [], "note": ""}
	chips.append_array(rest["chips"])
	for k in data.get("upkeep", {}):
		if Box.GOODS.has(k):
			chips.append(Box.chip([Box.GOODS[k]], "−%d" % int(data["upkeep"][k]), d.get("cold", false)))
	if int(data.get("housing", 0)) > 0 and not d.get("ruin", false):
		# room it offers, filled by those who work in it
		var manned: int = staff.get("staff", 0) if not staff.is_empty() else 0
		if staff.is_empty():
			chips.append(Box.chip(["house"], "+%d" % int(data["housing"])))
		else:
			v.add_child(People.make(manned, int(staff["housing"])))
	if not chips.is_empty():
		var line := Box.chip_row(chips, 0)
		line.alignment = FlowContainer.ALIGNMENT_BEGIN
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(line)
	elif rest["note"] != "":
		var note := FM.italic(rest["note"], 12, FM.INK_SOFT)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(note)
	var tile := Bits.tile(FM.row([pic, v], 6))
	tile.name = "Development " + id.replace(" ", "_")
	var tip := "%s: %s\n%s" % [id, description, st["text"]] if description != "" else "%s\n%s" % [id, st["text"]]
	return Bits.still(tile, Box.wrapped(tip))


static func _project_pic(g, pr: Dictionary, px: int) -> Control:
	match pr["kind"]:
		"restore":
			return _wonder_pic(g.m.state.wonders.get(pr["tid"], {}).get("name", ""), px)
	if BUILD_ICONS.has(pr["what"]):
		return _pic(FM.icon(BUILD_ICONS[pr["what"]]), px)
	return _building(g, String(pr["what"]), px)


static func _project(g, row: Dictionary) -> Control:
	var s: GameState = g.m.state
	var pr: Dictionary = row["pr"]
	var total := maxi(1, int(pr["cost"]["works"]))
	var done := total - int(pr["left"])
	var bar := FM.meter(done, total, FM.GOLD, Vector2(90, 14))
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var coming := Bits.count("works", "+%d" % row["in"], "", FM.RED if row["in"] == 0 else FM.GREEN, 20)
	var h := FM.row([_project_pic(g, pr, 32), bar, FM.label("%d/%d" % [done, total], 14, FM.INK, "strong"), coming], 8)
	if s.occ.has(pr["tid"]):
		Bits.marked(h.get_child(0), "occupied", "", 16)
	var said := "%s: %d of %d Works. +%d this Upkeep." % [PeopleView.project_name(s, pr), done, total, row["in"]]
	if g.m.rules.has_v65_rules() and g.m.rules.ppl.project_blocked(pr):
		var tid: String = pr["tid"]
		var reason := "occupation" if s.occ.has(tid) else ("unrest" if s.restless.has(tid) else "siege")
		said += " Paused by %s." % reason
	elif s.occ.has(pr["tid"]):
		said += " Stopped: the land is occupied."
	var line: Control = h
	if g.m.rules.has_v65_rules():
		var project := VBoxContainer.new()
		project.add_theme_constant_override("separation", 1)
		var status := "%s · %d Works left" % [PeopleView.project_name(s, pr), pr["left"]]
		project.add_child(FM.wrap(FM.label(status, 14, FM.INK, "strong"), 0))
		project.add_child(h)
		line = project
	var tile := Bits.tile(line)
	tile.name = "Project"
	return Bits.still(tile, Box.wrapped(said))


## A found circle: what it asks, your favour there, and courting it.
static func _circle(g, box: Control, p: PlayerState, tid: String, circle: Dictionary, mine: bool) -> void:
	var info: Dictionary = Content.table("CIRCLES4")[circle["name"]]
	var favour := int(circle["favour"].get(g.me, 0))
	var asks: Array = []
	var said: Array = []
	for k in info["demand"]:
		var n := int(info["demand"][k])
		var icon: String = {"unit": "men", "disorder": "restless"}.get(k, Box.GOODS.get(k, "works"))
		asks.append(Bits.count(icon, "" if k in ["unit", "disorder"] else str(n)))
		said.append({"unit": "a unit", "disorder": "Disorder here"}.get(k, "%d %s" % [n, Bits.word_of(k)]))
	var tip := "%s: your favour %d of 2. It asks %s." % [circle["name"], favour, " and ".join(said)]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name := FM.label(circle["name"], 13, FM.INK, "strong")
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name)
	v.add_child(FM.row([Bits.pips("favour", favour, 2)] + asks, 8))
	Bits.still(v)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	v.tooltip_text = Box.wrapped(tip)
	var row := FM.row([_pic(FM.place("Circle"), 40), v], 8)
	if mine and favour < 2:
		var why: String = g.m.rules.veil.why_court(p, tid)
		var price: Dictionary = g.m.rules.veil.court_cost(circle["name"]) if g.m.rules.has_v65_rules() else {}
		row.add_child(_command(g, "rite", "Court", {"type": "court", "tid": tid}, {"why": why, "price": price, "tip": "Court the %s. %s" % [circle["name"], tip], "px": 30, "sure": true}))
	box.add_child(Bits.tile(row))


static func _wonder(g, box: Control, p: PlayerState, tid: String, mine: bool) -> void:
	var w: Dictionary = g.m.state.wonders[tid]
	var info: Dictionary = Content.table("WONDERS4")[w["name"]]
	var key: String = "restored" if w["restored"] else "held"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name := FM.label(w["name"], 13, FM.INK, "strong")
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name)
	var description := WonderPanel.wonder_text(g, w["name"], w["restored"])
	var note := FM.italic(description if g.m.rules.has_v65_rules() else info.get(key + "_short", description), 12, FM.INK_SOFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	Bits.still(v)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	v.tooltip_text = Box.wrapped("%s%s: %s" % [w["name"], " (restored)" if w["restored"] else "", description])
	var row := FM.row([_wonder_pic(w["name"], 40), v], 8)
	if mine and not w["restored"]:
		var check: Dictionary = g.m.rules.won.check_restore(p, tid)
		row.add_child(_command(g, "wonders", "Restore", {"type": "restore", "tid": tid}, {"why": check["why"], "px": 30, "sure": true,
			"price": check["price"], "have": _have(p) if check["why"] != "" else {},
			"tip": "Restore it: %s. %s" % [", ".join(g._price_words(check["price"], check["project"])), WonderPanel.wonder_text(g, w["name"], true)]}))
	box.add_child(Bits.tile(row))


static func _have(p: PlayerState) -> Dictionary:
	var out := {"gold": int(p.gold), "works": int(p.works)}
	for k in ["Grain", "Materiel", "Luxuries", "Fuel"]:
		out[k] = int(p.stock.get(k, 0))
	return out


## A button for one command: shut while the host has not answered, and it foretells what the estates will say.
static func _command(g, icon: String, word: String, cmd: Dictionary, d: Dictionary) -> Button:
	if d.get("why", "") == "" and g.online != null:
		var args := cmd.duplicate(true)
		args.erase("type")
		if App.net.client.sent_already(cmd["type"], args):
			d["why"] = "Waiting for the host"
	var b := Bits.act(icon, word, func():
		g.send(cmd)
		g.refresh(), d)
	g.foresee_cmd(b, cmd)
	return b


# ------------------------------------------------------------------ armies
## What is told of an army: all of your own, a rival's only as far as scouts see. The first line is its name.
static func army_tip(g, a: Dictionary, own: bool) -> String:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var units: Array = a["units"]
	var spec: String = a.get("general", {}).get("spec", "")
	var tip: String = g._army_name(a) if own else "Army of " + Names.short(s.players[a["owner"]].civ)
	var frontage: int = s.mhex.footprint(a).size() if s.mhex != null else 0
	if own:
		var cap: int = rules.war.army_cap(a)
		var strength: float = rules.war.strength(units)
		var power: String = str(roundi(strength)) if is_equal_approx(strength, roundf(strength)) else "%.1f" % strength
		tip += "\n%d of %d units, strength %s%s.\nClick to select the army." % [units.size(), cap, power, ", general: " + spec if spec != "" else ""]
	else:
		tip += "\n%d unit%s, on %d hexes, dug in %d. What they are, your scouts can't tell." % [units.size(), "" if units.size() == 1 else "s", frontage, int(a.get("dug", 0))]
	if a.has("siege"):
		tip += "\nBesieging."
	if int(a.get("dug", 0)) > 0:
		tip += "\nDug in %d." % int(a["dug"])
	return tip
