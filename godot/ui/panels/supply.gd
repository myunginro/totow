## A shortage: the stores can't run everything, so the player picks what gets its goods, territory by territory.
## Opens in the choice overlay for a pending choice of kind "supply": options are the sinks
## {"key", "kind": dev|army|fleet|rail, "tid", "name", "need": {good: n}, "on"}, ctx.short the scarce goods.
extends RefCounted

const Names := preload("res://ui/names.gd")
const Words := preload("res://ui/panels/words.gd")
const PeopleView := preload("res://ui/people_view.gd")
const Alerts := preload("res://ui/alerts.gd")
const WIDTH := 700.0

static var _ticked := {}     # "match|seat|round" -> keys, in the order ticked
static var _last := {}       # "match|seat" -> the keys run last time


static func _seat(g) -> String:
	return "%d|%d" % [g.m.get_instance_id(), g.me]


static func build(g, v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	var short: Array = Words.GOODS.filter(func(k): return ch["ctx"].get("short", {}).has(k))
	var title := FM.title("Not enough %s" % " and ".join(short.map(func(k): return Words.goods_name(k))), 28)
	g._centred(v, title, int(WIDTH))
	g._centred(v, FM.italic("Tick what gets its goods. The rest stands idle this round.", 15, FM.INK_SOFT))
	var box := VBoxContainer.new()
	box.name = "SupplyBox"
	box.add_theme_constant_override("separation", 8)
	v.add_child(box)
	var id := "%s|%d" % [_seat(g), g.m.state.turn]
	var keys: Array = ch["options"].map(func(o): return o["key"])
	_ticked[id] = _ticked.get(id, []).filter(func(k): return keys.has(k))
	_fill(g, box, p, ch, id, 0)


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


static func _fill(g, box: VBoxContainer, p: PlayerState, ch: Dictionary, id: String, scrolled: int) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var ticked: Array = _ticked[id]
	var free := _free(p, ch, ticked)
	# the scarce goods: what is held, and what is still free
	var stores := HBoxContainer.new()
	stores.name = "Stores"
	stores.alignment = BoxContainer.ALIGNMENT_CENTER
	stores.add_theme_constant_override("separation", 34)
	for good in Words.GOODS:
		if ch["ctx"].get("short", {}).has(good):
			stores.add_child(FM.row([FM.icon_rect(Alerts.ICON_OF[good], 30), FM.label(Words.goods_name(good), 18, FM.INK, "strong"),
				FM.label("%d in store · %d still free" % [_have(p, good), free[good]], 17, FM.INK if free[good] > 0 else FM.RED)], 8))
	box.add_child(stores)
	box.add_child(FM.rule())
	var sc := ScrollContainer.new()
	sc.name = "Scroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var list := VBoxContainer.new()
	list.name = "List"
	list.custom_minimum_size.x = WIDTH - 14
	list.add_theme_constant_override("separation", 4)
	sc.add_child(list)
	var tid := "?"
	# buildings territory by territory, then the armies, fleets and rail
	var rows: Array = ch["options"].filter(func(o): return o["kind"] == "dev") + ch["options"].filter(func(o): return o["kind"] != "dev")
	for o in rows:
		if o["kind"] == "dev" and o["tid"] != tid:
			tid = o["tid"]
			list.add_child(_land(g, tid))
		elif o["kind"] != "dev" and tid != "":
			tid = ""
			list.add_child(FM.heading("Armies, fleets and railways", 17))
		list.add_child(_row(g, p, ch, o, id, free, func():
			_fill(g, box, p, ch, id, sc.scroll_vertical)))
	# as tall as the list, but the whole sheet stays on the screen
	sc.custom_minimum_size.y = minf(list.get_combined_minimum_size().y, g.get_viewport_rect().size.y - 330.0)
	sc.set_deferred("scroll_vertical", scrolled)
	box.add_child(FM.rule())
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
			_fill(g, box, p, ch, id, sc.scroll_vertical), "btn", 16)
		again.name = "Again"
		bar.add_child(again)
	var clear := FM.button("Clear", func():
		_ticked[id] = []
		_fill(g, box, p, ch, id, sc.scroll_vertical), "btn", 16)
	clear.name = "Clear"
	clear.disabled = ticked.is_empty()
	bar.add_child(clear)
	var run := FM.button("Run nothing" if ticked.is_empty() else "Run these", func():
		var picks: Array = _ticked[id].duplicate()
		_ticked.erase(id)
		if picks.is_empty():
			g.send({"type": "choice", "index": -1})
		else:
			_last[_seat(g)] = picks
			g.send({"type": "choice", "index": 0, "picks": picks})
		g.refresh(), "btn_red", 18)
	run.name = "Run"
	bar.add_child(run)
	box.add_child(bar)


## A territory's heading; pointing at it lights its region on the map behind.
static func _land(g, tid: String) -> Control:
	var s: GameState = g.m.state
	var said: String = Words.land(s, tid) if s.T.has(tid) else "Elsewhere"
	if s.T.has(tid):      # two forests of one region are told apart by number
		var alike: Array = g.m.rules.territories_of(g.me).filter(func(t): return Words.land(s, t) == said)
		alike.sort()
		if alike.size() > 1:
			said += ", %s" % FM.roman(alike.find(tid) + 1)
	var head := FM.heading(said, 17)
	if s.T.has(tid) and g.map3d != null:
		head.mouse_filter = Control.MOUSE_FILTER_STOP
		head.tooltip_text = "Lit on the map while you point here."
		for c in head.find_children("*", "Control", true, false):
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.mouse_entered.connect(func(): g.map3d.highlight({}, {}, {}, s.T[tid]["h"]))
		head.mouse_exited.connect(func(): g.map3d.highlight({}, {}, {}, ""))
	return head


## One sink as a toggle: what it is, what it needs, what it gives when it runs.
static func _row(g, p: PlayerState, ch: Dictionary, o: Dictionary, id: String, free: Dictionary, changed: Callable) -> Button:
	var on: bool = _ticked[id].has(o["key"])
	var lacking: Array = [] if on else _fits(o, free)
	var parts: Array = [_name(g, o), "needs %s" % Words.goods(o["need"])]
	var gives := _gives(g, p, o)
	if gives != "":
		parts.append(gives)
	if not lacking.is_empty():
		parts.append("not enough %s left" % " or ".join(lacking.map(func(k): return Words.goods_name(k))))
	var b := FM.button(" · ".join(parts), func():
		if on:
			_ticked[id].erase(o["key"])
		else:
			_ticked[id].append(o["key"])
		changed.call(), "btn", 15)
	b.name = String(o["key"]).validate_node_name()
	b.set_meta("key", o["key"])
	b.icon = FM.icon("c_on" if on else "c_off")
	b.add_theme_constant_override("icon_max_width", 20)
	b.add_theme_constant_override("h_separation", 10)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = WIDTH - 14
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not lacking.is_empty()
	return b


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
