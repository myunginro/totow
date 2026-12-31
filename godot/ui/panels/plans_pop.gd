## The plans that were paid for, turned over one after another; pick one, then its land, then Build. It can't be declined
## or shut, only folded to a tab so that the map can be looked at. It is drawn in the choice overlay (ui/choices.gd), so
## Market plans, free ones and a card's all look alike.
extends RefCounted

const Box := preload("res://ui/choice_box.gd")
const PickBox := preload("res://ui/pick_box.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const IconText := preload("res://ui/icon_text.gd")
const Feel := preload("res://ui/feel.gd")
const CARD_H := 300.0
const FIRST_FLIP := 0.25
const NEXT_FLIP := 0.32
const RARITY := {"common": Color("#9a9a98"), "uncommon": Color("#3f5f86"), "rare": Color("#c8972f")}
const FAMILY := {"yield": ["goods", "Yield: changes what the land gives."], "rider": ["card", "Rider: changes what the region card does."],
	"military": ["muster", "Military: lets the region raise these."]}

var g
var folded := false
var index := -1                # the plan picked
var land: Variant = null       # the territory picked; "" is the region card's own slot
var _of := ""                  # the choice the three above belong to
var _shown := ""               # the choice whose plans have been turned over
var _ch: Dictionary = {}
var _boxes: Array = []
var _lands: Control
var _build: Button
var _panel: Control
var _layer: Control
var _tab: Button


func _init(game) -> void:
	g = game


## Folded away, with the map free to look at.
func peeking() -> bool:
	return folded and g.overlay != null and g.overlay == _layer


## Where option i may still be built.
func _open(i: int) -> Array:
	var s: GameState = g.m.state
	var o: Dictionary = _ch["options"][i]
	var p: PlayerState = s.players[g.me]
	var r: Dictionary = s.regions.get(_ch["ctx"]["region"], {})
	return o["tids"].filter(func(t): return g.m.rules.dev.can_stand(p, r, o["id"], t))


## The places offered for option i; if none is left any pick ends it and the price comes back.
func _places(i: int) -> Array:
	var open := _open(i)
	if open.is_empty() and range(_ch["options"].size()).all(func(j): return _open(j).is_empty()):
		return _ch["options"][i]["tids"]
	return open


func build(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	_ch = ch
	if str(ch) != _of:
		_of = str(ch)
		index = -1
		land = null
		folded = false
	_boxes = []
	_layer = g.overlay
	_panel = v.get_parent()
	v.add_theme_constant_override("separation", 8)
	var title := FM.title("Choose a plan · %s" % g.nice(ch["ctx"]["region"]), 28)
	title.name = "Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := FM.row([title], 14)
	var peek := FM.button("Look at the map", _fold.bind(true), "btn_slate", 15)
	peek.name = "Peek"
	peek.icon = FM.icon("sight")
	peek.expand_icon = true
	peek.custom_minimum_size = Vector2(190, 34)
	peek.tooltip_text = "Fold the plans away for a moment. Nothing is declined."
	head.add_child(peek)
	v.add_child(head)
	v.add_child(FM.rule())

	var n: int = ch["options"].size()
	var wide: float = clampf((g.get_viewport_rect().size.x - 100.0 - 12.0 * (n - 1)) / maxi(n, 1), 150.0, 216.0)
	var row := FM.row([], 12)
	row.name = "Plans"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in n:
		var b := _plan(p, i, wide)
		_boxes.append(b)
		row.add_child(b)
	v.add_child(row)
	v.add_child(FM.rule())
	_lands = CenterContainer.new()
	_lands.name = "Lands"
	_lands.custom_minimum_size.y = 66
	v.add_child(_lands)
	var foot := FM.row([], 16)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_build = FM.button("Build", _take, "btn_red", 18)
	_build.name = "Build"
	_build.custom_minimum_size.x = 180
	g.foresee(_build, func(): return g._cmd_deeds(_cmd()) if land != null else [])
	foot.add_child(_build)
	v.add_child(foot)
	if n == 1:
		index = 0
	_choose(index)
	if _shown != _of:
		_shown = _of
		if not Feel.reduced():
			for i in n:
				_turn_over(_boxes[i], FIRST_FLIP + NEXT_FLIP * i)
	if folded:
		_fold.call_deferred(true)


func _plan(p: PlayerState, i: int, wide: float) -> Button:
	var id: String = _ch["options"][i]["id"]
	var d: Dictionary = Content.table("DEVELOPMENTS").get(id, {})
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 3)
	inner.custom_minimum_size = Vector2(wide - 24.0, CARD_H - 24.0)
	var pic: Control = g.choices._building(id, 112)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inner.add_child(pic)
	var name_: Label = g._centred(inner, FM.title(id, 18 if id.length() < 17 else 15))
	name_.clip_text = true
	var trains: Array = d.get("effect", {}).get("trains", [])
	var room := Vector2(wide - 24.0, 100.0)
	if trains.is_empty():
		var said: String = d.get("text", "")
		if not d.get("upkeep", {}).is_empty():       # the running cost has its own icon below
			said = RegEx.create_from_string("[,.;]? *[Bb]urns \\d+ Fuel").sub(said, "", true)
		var words := IconText.fitted(said, room, 17)
		words.custom_minimum_size = room
		inner.add_child(words)
	var tip: Array = [id, d.get("text", ""), "%s. %s" % [String(d.get("rarity", "common")).capitalize(), FAMILY.get(d.get("family", ""), ["", ""])[1]]]
	if not trains.is_empty():       # the units it opens, large: they are its whole effect
		var war = g.m.rules.war
		var units: Array = war.roster(p, false).filter(func(t): return trains.has(war.unit(t)["role"]))
		var row := FM.row([], 2)
		row.name = "Units"
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(FM.icon_rect("muster", 30))
		var each: float = minf(56.0, (wide - 60.0) / maxi(1, mini(units.size(), 3)))
		for t in units.slice(0, 3):
			row.add_child(FM.figure(UnitCard.picture(t), Vector2(each, 76)))
		row.custom_minimum_size.y = room.y
		inner.add_child(row)
		if not units.is_empty():
			tip.append("Raises " + ", ".join(units.map(func(t): return UnitCard.data(t).get("title", t))))
	var foot := FM.row([], 10)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	var housing := int(d.get("housing", 0))
	if housing != 0:
		var homes := FM.row([], 1)
		for k in absi(housing):
			homes.add_child(FM.icon_rect("house", 20))
		foot.add_child(homes)
		tip.append("Houses %d" % housing)
	var upkeep: Dictionary = d.get("upkeep", {})
	for k in upkeep:
		var cost := FM.row([FM.icon_rect(Box.GOODS.get(k, "works"), 20), FM.label("−%d" % int(upkeep[k]), 15, FM.RED, "strong")], 2)
		foot.add_child(cost)
		tip.append("Burns %d %s a round" % [int(upkeep[k]), k])
	inner.add_child(foot)
	var b := Box.make({"pic": inner, "bare": true, "width": wide, "height": CARD_H, "tip": "\n".join(tip)})
	b.name = "Plan%d" % i
	b.disabled = _places(i).is_empty()
	var corner := Corner.new()
	corner.tint = RARITY.get(d.get("rarity", "common"), RARITY["common"])
	corner.position = Vector2(wide - 36.0, 0)
	corner.size = Vector2(36, 36)
	b.add_child(corner)
	var family: Array = FAMILY.get(d.get("family", ""), ["develop", ""])
	var mark := FM.icon_rect(family[0], 26)
	mark.name = "Family"
	mark.position = Vector2(7, 7)
	mark.size = Vector2(26, 26)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(mark)
	b.pressed.connect(func(): _choose(i))
	g.foresee_cmd(b, {"type": "choice", "index": i, "picks": [_ch["options"][i]["tids"][0]]})
	return b


## Plan i: its card held up, and the places it may go below; the only one is taken for granted.
func _choose(i: int) -> void:
	if i != index:
		land = null
	index = i
	for j in _boxes.size():
		_boxes[j].set_chosen(j == i)
	for c in _lands.get_children():
		c.queue_free()
	if i < 0:
		_lands.add_child(FM.italic("Pick a plan, then its land.", 16, FM.INK_SOFT))
	else:
		var places := _places(i)
		if places.size() == 1:
			land = places[0]
		elif not places.has(land):
			land = null
		var grid := PickBox.grid(mini(maxi(places.size(), 1), 6))
		for t in places:
			var tid: String = t
			var d := {"chosen": land != null and tid == land, "run": func():
				land = tid
				_choose(index)}
			if tid == "":
				var own := PickBox._box(d, "Land card")
				var box: VBoxContainer = own.get_child(0)
				var icon := FM.icon_rect("card", 30)
				icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				box.add_child(icon)
				PickBox._finish(g, own, box, ["On the region card itself"], d, [])
				grid.add_child(own)
			else:
				grid.add_child(PickBox.land(g, tid, d))
		_lands.add_child(grid)
	_build.disabled = index < 0 or land == null
	_build.tooltip_text = "Pick a plan first." if index < 0 else ("Pick its land." if land == null else "Build the %s" % _ch["options"][index]["id"])
	_light()


func _light() -> void:
	if g.map3d and folded and index >= 0:
		g.map3d.show_sites(_places(index).filter(func(t): return t != ""), "", "", [land] if land is String and land != "" else [])


func _cmd() -> Dictionary:
	return {"type": "choice", "index": index, "picks": [land]}


func _take() -> void:
	if index < 0 or land == null or _build.disabled:
		return
	_build.disabled = true
	g.send(_cmd())
	g.refresh()


## The card shows its back until its turn, then turns over.
func _turn_over(b: Button, after: float) -> void:
	var back := FMCard.card_back(b.custom_minimum_size)
	back.name = "Back"
	b.add_child(back)
	var hidden: Array = b.get_children().filter(func(c): return c != back)
	for c in hidden:
		c.modulate.a = 0.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := {"t": 0.0, "up": false}
	Feel.runner().add("plan%d" % b.get_instance_id(), b, func(dt: float) -> bool:
		st["t"] += dt
		var t: float = st["t"] - after
		if t < 0.0:
			return false
		if not st["up"] and t >= 0.11:
			st["up"] = true
			back.visible = false
			for c in hidden:
				c.modulate.a = 1.0
			b.mouse_filter = Control.MOUSE_FILTER_STOP
			Feel.Sfx.play("card_draw")
		var done := t >= 0.26
		b.offset_transform_enabled = not done
		b.offset_transform_visual_only = true
		b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		b.offset_transform_scale = Vector2(absf(1.0 - t / 0.11) if t < 0.11 else clampf((t - 0.11) / 0.15, 0.0, 1.0), 1.0)
		if done:
			back.queue_free()
		return done)


func _fold(on: bool) -> void:
	if g.overlay == null or g.overlay != _layer or not is_instance_valid(_layer):
		return
	folded = on
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	_layer.get_child(0).visible = not on       # the shade
	_panel.visible = not on
	if _tab != null and is_instance_valid(_tab):
		_tab.queue_free()
		_tab = null
	if on:
		_tab = FM.button("Back to the plans", _fold.bind(false), "btn_red", 18)
		_tab.name = "Unfold"
		_tab.icon = FM.icon("develop")
		_tab.expand_icon = true
		_tab.custom_minimum_size = Vector2(260, 46)
		_layer.add_child(_tab)
		var vp: Vector2 = g.get_viewport_rect().size
		_tab.position = Vector2((vp.x - 260.0) / 2.0, g.TOP_H + 16)
		_tab.size = _tab.custom_minimum_size
		if g.map3d:
			g.map3d.focus(_ch["ctx"]["region"])
		_light()
	elif g.map3d:
		g._show_sites()


## A click on the map while folded: an offered territory is taken, and the plans come back.
func map_pick(tid: String) -> void:
	if index >= 0 and tid != "" and _places(index).has(tid):
		land = tid
		_choose(index)
		_fold(false)


## The rarity as a coloured corner.
class Corner extends Control:
	var tint := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(3, 3), Vector2(size.x - 3, 3), Vector2(size.x - 3, size.y - 3)])
		draw_colored_polygon(pts, tint)
		pts.append(pts[0])
		draw_polyline(pts, FM.INK, 1.2, true)
