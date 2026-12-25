## A shortage: the stores can't run everything, so the player picks what gets its goods, territory by territory.
## Shown as boxes over a map of our land (supply_map.gd). Opens in the choice overlay for a pending choice of kind "supply": options are the sinks
## {"key", "kind": dev|army|fleet|rail, "tid", "name", "need": {good: n}, "on"}, ctx.short the scarce goods.
extends RefCounted

const Names := preload("res://ui/names.gd")
const Words := preload("res://ui/panels/words.gd")
const PeopleView := preload("res://ui/people_view.gd")
const Alerts := preload("res://ui/alerts.gd")
const Bits := preload("res://ui/bits.gd")
const ModelPic := preload("res://ui/model_pic.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const SupplyMap := preload("res://ui/panels/supply_map.gd")
const WIDTH := 700.0
const TILE := Vector2(74, 92)        # one toggle
const SMALL := Vector2(56, 60)       # and on a crowded map, where what it gives waits in the tooltip

static var _ticked := {}     # "match|seat|round" -> keys, in the order ticked
static var _last := {}       # "match|seat" -> the keys run last time


static func _seat(g) -> String:
	return "%d|%d" % [g.m.get_instance_id(), g.me]


static func build(g, v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	var short: Array = Words.GOODS.filter(func(k): return ch["ctx"].get("short", {}).has(k))
	var title := FM.title("Not enough %s" % " and ".join(short.map(func(k): return Words.goods_name(k))), 28)
	g._centred(v, title, int(WIDTH))
	var box := VBoxContainer.new()
	box.name = "SupplyBox"
	box.add_theme_constant_override("separation", 8)
	v.add_child(box)
	var id := "%s|%d" % [_seat(g), g.m.state.turn]
	var keys: Array = ch["options"].map(func(o): return o["key"])
	_ticked[id] = _ticked.get(id, []).filter(func(k): return keys.has(k))
	_fill(g, box, p, ch, id)


static func _have(p: PlayerState, good: String) -> int:
	return int(p.gold) if good == "gold" else int(p.stock.get(good, 0.0))


## What is left of each good once the ticked ones are paid.
static func _free(p: PlayerState, ch: Dictionary, ticked: Array) -> Dictionary:
	var free := {}
	for good in Words.GOODS:
		free[good] = _have(p, good)
	for o in ch["options"]:
		if ticked.has(o["key"]):
			for good in o["need"]:
				free[good] -= int(o["need"][good])
	return free


static func _fits(o: Dictionary, free: Dictionary) -> Array:
	return o["need"].keys().filter(func(k): return int(o["need"][k]) > int(free.get(k, 0)))


static func _fill(g, box: VBoxContainer, p: PlayerState, ch: Dictionary, id: String) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var ticked: Array = _ticked[id]
	var free := _free(p, ch, ticked)
	# the scarce goods as pips: what is still free of what is held
	var stores := HBoxContainer.new()
	stores.name = "Stores"
	stores.alignment = BoxContainer.ALIGNMENT_CENTER
	stores.add_theme_constant_override("separation", 34)
	for good in Words.GOODS:
		if ch["ctx"].get("short", {}).has(good):
			var have := _have(p, good)
			var icon: String = Alerts.ICON_OF[good]
			var items: Array = []
			if have >= 1 and have <= 14:
				items.append(Bits.pips(icon, free[good], have, "", 28))
			else:
				items.append(FM.icon_rect(icon, 30))
				items.append(FM.meter(free[good], maxi(1, have), FM.GOLD, Vector2(140, 14)))
			items.append(Bits.figure_text("%d/%d" % [free[good], have], 20, FM.INK if free[good] > 0 else FM.RED))
			var one := FM.row(items, 8)
			one.name = good
			stores.add_child(Bits.still(one, "%s: %d in store · %d still free" % [Words.goods_name(good), have, free[good]]))
	stores.tooltip_text = "Tick what gets its goods. The rest stands idle this round."
	stores.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(stores)
	var vp: Vector2 = g.get_viewport_rect().size
	var extent := Vector2(clampf(vp.x - 220.0, 600.0, 900.0), clampf(vp.y - 280.0, 300.0, 520.0))
	var land := SupplyMap.new()
	land.name = "Map"
	land.setup(g, _groups(g, p, ch, id, free, func():
		_fill(g, box, p, ch, id), land.light), extent)
	box.add_child(land)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 14)
	var last: Array = _last.get(_seat(g), [])
	if not last.is_empty():
		var again := FM.button("As last time", func():
			_ticked[id] = []
			for k in last:
				for o in ch["options"]:
					if o["key"] == k and _fits(o, _free(p, ch, _ticked[id])).is_empty():
						_ticked[id].append(k)
			_fill(g, box, p, ch, id), "btn", 16)
		again.name = "Again"
		bar.add_child(again)
	var clear := FM.button("Clear", func():
		_ticked[id] = []
		_fill(g, box, p, ch, id), "btn", 16)
	clear.name = "Clear"
	clear.disabled = ticked.is_empty()
	bar.add_child(clear)
	var run := FM.button("Run nothing" if ticked.is_empty() else "Run these", func():
		var picks: Array = _ticked[id].duplicate()
		_ticked.erase(id)
		if g.map3d != null:
			g.map3d.highlight({}, {}, {}, "")
		if picks.is_empty():
			g.send({"type": "choice", "index": -1})
		else:
			_last[_seat(g)] = picks
			g.send({"type": "choice", "index": 0, "picks": picks})
		g.refresh(), "btn_red", 18)
	run.name = "Run"
	bar.add_child(run)
	box.add_child(bar)


## The toggles gathered into boxes: one for each territory with buildings (and the armies standing there), one for an
## army elsewhere, and one each for fleets and rail, which have no place on land.
static func _groups(g, p: PlayerState, ch: Dictionary, id: String, free: Dictionary, changed: Callable, light: Callable) -> Array:
	var s: GameState = g.m.state
	var mh = g.map3d.mh if g.map3d != null else null
	var flow = g.map3d.flow if g.map3d != null and g.map3d.ink else null
	var by := {}                     # group name -> {tid, at, list}
	var order: Array = []
	var small: bool = ch["options"].size() > 12 or (ch["options"].size() > 8 and g.get_viewport_rect().size.y < 800.0)
	var tile := SMALL if small else TILE
	var rows: Array = ch["options"].filter(func(o): return o["kind"] == "dev") + ch["options"].filter(func(o): return o["kind"] != "dev")
	for o in rows:
		var key := String(o["key"])
		var tid: String = o["tid"] if o["kind"] == "dev" else ""
		var at = null
		if o["kind"] == "army":
			var a: Dictionary = g.m.rules.war.army(int(key.split("|")[-1]))
			tid = a.get("ter", "")
			if mh != null and mh.index.has(mh.army_key(a)):
				at = mh.centre[mh.index[mh.army_key(a)]]
		var name: String = tid if tid != "" else key
		if not by.has(name):
			if tid != "" and s.T.has(tid):
				var geo: Dictionary = SupplyMap.RegionMap.outlines(s, s.T[tid]["h"], flow)
				if o["kind"] == "dev" or at == null:
					at = geo.get("spot", {}).get(tid)
			by[name] = {"tid": tid, "at": at, "list": []}
			order.append(name)
		by[name]["list"].append(o)
	var out: Array = []
	for name in order:
		var group: Dictionary = by[name]
		var tid: String = group["tid"]
		var line := FM.row([], 4)
		for o in group["list"]:
			line.add_child(_row(g, p, ch, o, id, free, changed, small))
		var n: int = group["list"].size()
		var want := Vector2(n * tile.x + (n - 1) * 4.0 + 10.0, tile.y + 8.0)
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", FM.box("panel_single", 5, 4))
		pc.add_child(line)
		pc.name = "Box " + String(name).validate_node_name()
		# pointing anywhere on a box lights its territory
		if tid != "":
			for c in [pc] + line.get_children():
				c.mouse_entered.connect(light.bind(tid))
				c.mouse_exited.connect(light.bind(""))
		out.append({"tid": tid, "node": pc, "size": want, "at": group["at"]})
	return out


## One sink as a picture to toggle: what it is, what it needs, what it gives when it runs. A tick on the corner while
## it is chosen, faint while the stores can't run it.
static func _row(g, p: PlayerState, ch: Dictionary, o: Dictionary, id: String, free: Dictionary, changed: Callable, small: bool) -> Button:
	var on: bool = _ticked[id].has(o["key"])
	var lacking: Array = [] if on else _fits(o, free)
	var parts: Array = [_name(g, o), "needs %s" % Words.goods(o["need"])]
	var gives := _gives(g, p, o)
	if gives != "":
		parts.append("gives " + gives)
	if not lacking.is_empty():
		parts.append("not enough %s left" % " or ".join(lacking.map(func(k): return Words.goods_name(k))))
	var b := FM.button("", func():
		if on:
			_ticked[id].erase(o["key"])
		else:
			_ticked[id].append(o["key"])
		changed.call(), "btn", 15)
	b.name = String(o["key"]).validate_node_name()
	b.set_meta("key", o["key"])
	b.icon = FM.icon("c_on" if on else "c_off")
	b.expand_icon = true      # or the tick's own size would set the button's
	b.add_theme_constant_override("icon_max_width", 18)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not lacking.is_empty()
	b.tooltip_text = Bits.Box.wrapped("\n".join(parts))
	if on:
		b.add_theme_stylebox_override("normal", FM.box("btn", 16, 8, FM.SKY))
	b.custom_minimum_size = SMALL if small else TILE
	b.add_theme_stylebox_override("disabled", FM.box("btn", 16, 8, Color(1, 1, 1, 0.55)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	var pic := _picture(g, o)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not on:       # greyed while it stands idle
		pic.modulate = Color(0.55, 0.55, 0.58, 0.75)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(36, 36) if small else Vector2(46, 46)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.custom_minimum_size = Vector2.ZERO
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(pic)
	if not on:
		Bits.marked(holder, "idle" if lacking.is_empty() else "short", "", 13 if small else 17)
	v.add_child(holder)
	var need := FM.row([FM.icon_rect("down", 11)], 1)
	need.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in o["need"]:
		need.add_child(FM.icon_rect(Bits.Box.GOODS.get(k, k), 17))
		need.add_child(Bits.figure_text(str(int(o["need"][k])), 13, FM.RED if lacking.has(k) else FM.INK))
	v.add_child(need)
	var got: Array = [] if small else _gains(g, o)
	if not got.is_empty():
		var row := FM.row([FM.icon_rect("up", 11)], 0)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for x in got:
			if x is TextureRect:
				x.custom_minimum_size = Vector2(15, 15)
			else:
				x.add_theme_font_size_override("font_size", 12)
			row.add_child(x)
		v.add_child(row)
	b.add_child(v)
	Bits.still(v)
	return b


static func _units(g, o: Dictionary) -> Array:
	var bits: PackedStringArray = String(o["key"]).split("|")
	if o["kind"] == "army":
		return g.m.rules.war.army(int(bits[-1])).get("units", [])
	for f in g.m.state.fleets:
		if f["id"] == int(bits[-1]):
			return f["ships"]
	return []


static func _eats(u: Dictionary) -> bool:
	return not Content.table("UNITS4").get(u["t"], {}).get("upkeep", {}).is_empty()


static func _picture(g, o: Dictionary) -> Control:
	var bits: PackedStringArray = String(o["key"]).split("|")
	match o["kind"]:
		"dev":
			var id: String = bits[2] if bits.size() > 2 else String(o["name"])
			var t := ArtMap.tex("buildings", id)
			if t != null:
				return FM.figure(t, Vector2(46, 46))
			var model: String = g.m.rules.dev.data(id).get("model", "")
			return ModelPic.of(model, 46) if model != "" else FM.icon_rect("building", 40)
		"army", "fleet":
			var units: Array = _units(g, o)
			var hungry: Array = units.filter(func(u): return _eats(u))
			if hungry.is_empty():
				hungry = units
			if hungry.is_empty():
				return FM.icon_rect("ship" if o["kind"] == "fleet" else "infantry", 40)
			return FM.figure(UnitCard.picture(hungry[0]["t"]), Vector2(46, 46))
	return FM.icon_rect("railway", 40)


## What running it brings, as icons and numbers.
static func _gains(g, o: Dictionary) -> Array:
	var out: Array = []
	var bits: PackedStringArray = String(o["key"]).split("|")
	match o["kind"]:
		"dev":
			if bits.size() < 3 or not g.m.state.T.has(o["tid"]):
				return out
			var effect: Dictionary = g.m.rules.dev.data(bits[2]).get("effect", {})
			for x in g.m.rules.ppl.staffing(o["tid"]):
				if x["id"] != bits[2]:
					continue
				for per in ["out", "per_route"]:
					for k in effect.get(per, {}):
						var full := int(effect[per][k])
						var now: int = g.m.rules.ppl.share(o["tid"], full, x["housing"], x["staff"])
						out.append(FM.icon_rect(Bits.Box.GOODS.get(k, "works"), 20))
						out.append(Bits.figure_text("%+d" % now if now == full else "%d/%d" % [now, full], 15))
						if per == "per_route":
							out.append(FM.icon_rect("route", 20))
		"army", "fleet":
			var n: int = _units(g, o).filter(func(u): return _eats(u)).size()
			out = [FM.icon_rect("strength", 20), FM.icon_rect("move", 20), Bits.figure_text("×%d" % n if n > 0 else "", 15)]
		_:
			out = [FM.icon_rect("railway", 20), Bits.figure_text(str(g.m.rules.rail_count(g.me)), 15)]
	return out


static func _name(g, o: Dictionary) -> String:
	var bits: PackedStringArray = String(o["key"]).split("|")
	match o["kind"]:
		"dev":
			return bits[2] if bits.size() > 2 else String(o["name"])
		"army":
			var a: Dictionary = g.m.rules.war.army(int(bits[-1]))
			return "An army" if a.is_empty() else "%s, %s" % [g._army_name(a), Names.place(a["reg"])]
		"fleet":
			for f in g.m.state.fleets:
				if f["id"] == int(bits[-1]):
					return "Fleet in %s" % Names.place(f["sea"])
			return "A fleet"
	return "Railways"


static func _gives(g, p: PlayerState, o: Dictionary) -> String:
	var bits: PackedStringArray = String(o["key"]).split("|")
	match o["kind"]:
		"dev":
			return PeopleView.gives(g.m.rules, o["tid"], bits[2]) if bits.size() > 2 and g.m.state.T.has(o["tid"]) else ""
		"army", "fleet":
			var units: Array = []
			if o["kind"] == "army":
				units = g.m.rules.war.army(int(bits[-1])).get("units", [])
			else:
				for f in g.m.state.fleets:
					if f["id"] == int(bits[-1]):
						units = f["ships"]
			var fed: int = units.filter(func(u): return not Content.table("UNITS4").get(u["t"], {}).get("upkeep", {}).is_empty()).size()
			return "%d unit%s at full power and move" % [fed, "" if fed == 1 else "s"] if fed > 0 else "full power and move"
	var rails: int = g.m.rules.rail_count(p.pid)
	return "%d rail %s trains" % [rails, "hex carries" if rails == 1 else "hexes carry"]
