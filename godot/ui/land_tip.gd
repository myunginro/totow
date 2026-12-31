## The map under the pointer (ui/game.gd): which territory it is, and the paper card that says what it gives, who
## lives there, who stands on it and what its ground does, with the rules' own numbers. ui/tips.gd shows the card.
extends RefCounted

const War := preload("res://core/v4/war.gd")
const March := preload("res://core/v4/march.gd")
const LandMarks := preload("res://ui/land_marks.gd")
const WIDE := 260.0
const STATES := {"besieged": ["Besieged", true], "restless": ["Restless", true], "occupied": ["Occupied", true],
	"develop": ["Plant reported", false], "hungry": ["Hungry", true], "building": ["Building", false], "wonders": ["Wonder", false], "vp": ["Claimed", false], "place:Circle": ["Magic circle", false]}


## Is the board free for the map to answer the pointer? Not while marching, picking, dragging or under a popup.
static func open_to(g) -> bool:
	return g.map3d != null and g.map3d.mh != null and g.picking.is_empty() and g.march_pin.is_empty() and g.march_field.get("range", {}).is_empty() \
		and g.drag_layer == null and g.menu == "" and g.overlay == null and g.develop_pop.sheet == null and g.pile_view == null and g.results == null \
		and g.confirm_box == null and (g.handover == null or not g.handover.visible) and not g.game_menu.is_open() \
		and (g.online == null or not g.online.blocks()) \
		and not [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE].any(Input.is_mouse_button_pressed)


## The explored territory under this screen point, or "".
static func under(g, at: Vector2) -> String:
	if not open_to(g):
		return ""
	var map: Map3D = g.map3d
	var k: Vector2i = map.peek_hex(at)
	var i: int = map.mh.index.get(k, -1)
	if i < 0 or (map.viewer >= 0 and map.sight(k) == 0):
		return ""
	var tid: String = map.mh.tid[i]
	return tid if g.m.state.T.has(tid) else ""


## For ui/tips.gd: {key, wait, make}, or {} for nothing to say.
static func ask(g, at: Vector2) -> Dictionary:
	var tid := under(g, at)
	if tid == "":
		return {}
	return {"key": "%d|%s" % [g.m.state.turn, tid], "wait": 0.35, "make": func() -> Control: return make(g, tid)}


static func make(g, tid: String) -> Control:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var land: Dictionary = g._land_gives(tid)
	var seen := _in_sight(g, tid)
	var campaign: bool = rules.has_v65_rules()
	var ground: String = s.TT.get(tid, "plains")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var place := LandMarks.place_of(s, tid)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.add_child(FM.label(g._tname(tid), 17, FM.INK, "strong"))
	names.add_child(FM.label(("%s · %s" % [place, ground]) if place != "" else ground, 13, FM.INK_SOFT, "italic"))
	v.add_child(names)
	# what it gives, large: the thing a territory is known by
	var goods: Dictionary = land.get("goods", {}) if seen or campaign else LandMarks.goods_of(s, tid)
	var gives := LandMarks.row(s, tid, goods, 26)
	gives.name = "Gives"
	if goods.is_empty() and not campaign:
		gives.add_child(FM.label("Gives nothing", 14, FM.INK_SOFT))
	v.add_child(gives)
	if campaign:
		v.add_child(FM.wrap(FM.label("Local output at Upkeep" if not goods.is_empty() else LandMarks.output_line(goods, seen),
			14, FM.INK_SOFT), WIDE))
		for line in LandMarks.operations(rules, g.me, tid, seen):
			v.add_child(FM.wrap(FM.label(line, 14, FM.INK), WIDE))
	if seen:
		var people := FM.row([FM.icon_rect("people", 20), FM.label("%d/%d" % [rules.ppl.count(tid), rules.ppl.capacity(tid)], 15, FM.INK, "strong")], 4)
		var who: String = rules.holder_name(tid)
		var holder := FM.label(who.left(1).to_upper() + who.substr(1), 14, FM.INK_SOFT)
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var head := FM.row([people, holder], 16)
		if LandMarks.is_city(s, tid) and rules.owner_of(tid) < 0:
			head.add_child(LandMarks.city_mark(22))
		var region: String = s.T[tid]["h"]
		if s.regions[region].has("morale"):
			var step: int = rules.morale.of(region)
			head.add_child(g.Bits.morale(step, "", 20))
			head.add_child(FM.label(rules.morale.mood(region), 13, FM.RED if step <= 1 else FM.INK_SOFT, "italic"))
		v.add_child(head)
	var states := _flow()
	for mark in land.get("marks", []):
		if STATES.has(mark):
			states.add_child(_chip(mark.trim_prefix("place:").to_lower() if mark.begins_with("place:") else mark, STATES[mark][0],
				FM.RED if STATES[mark][1] else FM.INK))
	if states.get_child_count() > 0:
		v.add_child(states)
	var armies := _armies(g, tid)
	if armies.get_child_count() > 0:
		v.add_child(armies)
	var effects := _effects(g, tid, seen)
	if effects.get_child_count() > 0:
		v.add_child(FM.rule())
		v.add_child(effects)
	if not seen and not campaign:
		v.add_child(FM.label("Out of sight", 13, FM.INK_SOFT, "italic"))
	return v


static func _in_sight(g, tid: String) -> bool:
	if g.map3d.viewer < 0:
		return true
	return g.map3d.mh.hexes_of.get(tid, []).any(func(i): return g.map3d.sight(g.map3d.mh.keys[i]) == 2)


static func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.custom_minimum_size.x = WIDE
	f.add_theme_constant_override("h_separation", 10)
	f.add_theme_constant_override("v_separation", 2)
	return f


static func _chip(icon: String, text: String, tint: Color) -> Control:
	var pic: Control = FM.figure(FM.place("Circle"), Vector2(20, 20)) if icon == "circle" else FM.icon_rect(icon, 20)
	return FM.row([pic, FM.label(text, 14, tint, "strong")], 3)


## A marker in the nation's colour with the number of units, for each army seen on the territory.
static func _armies(g, tid: String) -> Control:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var row := _flow()
	var sight: PackedByteArray = rules.war.sight(g.me) if g.map3d.viewer >= 0 else PackedByteArray()
	for a in s.armies:
		if a["units"].is_empty() or not s.mhex.footprint(a).any(func(k): return s.mhex.index.has(k) and s.mhex.tid[s.mhex.index[k]] == tid):
			continue
		if a["owner"] != g.me and not sight.is_empty() and not rules.ter.army_seen(g.me, sight, a):
			continue
		var flag := Flag.new()
		flag.tint = s.players[a["owner"]].color if a["owner"] >= 0 else FM.INK_SOFT
		flag.custom_minimum_size = Vector2(15, 20)
		row.add_child(FM.row([flag, FM.label(str(a["units"].size()), 15, FM.INK, "strong"), FM.icon_rect("men", 18)], 2))
	return row


## What the ground does, good in green and bad in red.
static func _effects(g, tid: String, seen: bool) -> Control:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var w: Dictionary = Content.table("WAR")
	var type: String = s.TTYPE.get(tid, "")
	var ground: String = s.TT.get(tid, "plains")
	var flow := _flow()
	var good := FM.GREEN.darkened(0.25)
	var add := func(icon: String, text: String, ok: bool) -> void:
		flow.add_child(_chip(icon, text, good if ok else FM.RED))
	if ground in March.COVER:
		add.call("strength", "+1 edge defending", true)
	var walls: int = rules.war.walls(tid, seen)
	if walls > 0:
		add.call("walls", "Walls %d" % walls, true)
	var cost := int(w["move_cost"].get(ground, 1))
	if cost > 1:
		add.call("move", "Move %d" % cost, false)
	if s.T[tid]["adj"].keys().any(func(u): return s.rivers.has(rules.ter.ekey(tid, u))):
		add.call("move", "River: +%d to cross" % int(w["river"]), false)
	var hexes: Array = s.mhex.hexes_of.get(tid, [])
	if hexes.any(func(i): return s.mhex.level[i] >= 2):       # high ground (MiniHex._look_from)
		add.call("sight", "Armies see +1", true)
	if (seen or not rules.has_v65_rules()) and hexes.any(func(i): return s.rail.has(i)):
		add.call("railway", "Own rail: move ×%s" % String.num(float(w["rail"])), true)
	elif (seen or not rules.has_v65_rules()) and hexes.any(func(i): return s.road.has(i)):
		add.call("railway", "Road: move ×%s" % String.num(float(w["road"])), true)
	var cheap: Dictionary = w["discount"].get(type, {})
	if not cheap.is_empty():
		add.call("works", "%s −%d Works" % [String(cheap["tag"]).capitalize(), int(cheap["works"])], true)
	if rules.settle != null and (seen or not rules.has_v65_rules()) and rules.settle._open(tid):
		add.call("expand", "Settle: %d Works" % rules.settle.costs([tid], {})[0], true)
	return flow


class Flag extends Control:
	var tint := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(3, 2), Vector2(size.x, 2), Vector2(size.x - 3, 7), Vector2(size.x, 12), Vector2(3, 12)])
		draw_colored_polygon(pts, tint)
		pts.append(pts[0])
		draw_polyline(pts, FM.INK, 1.1, true)
		draw_line(Vector2(2, 1), Vector2(2, size.y), FM.INK, 1.6, true)
