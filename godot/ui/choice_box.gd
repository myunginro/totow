## One option of a choice: a picture, its name, what it does as icon chips and at most one short line. The whole box is
## the button. `row()` lays boxes out, `chips_of()` turns a development's numbers into chips.
extends Button

const Feel := preload("res://ui/feel.gd")
const IconText := preload("res://ui/icon_text.gd")
const W := 200.0
const H := 240.0
const PIC_H := 150.0
const PAD := 12
const PER_ROW := 4
## goods and counts that have a plain icon: key in the data -> icon
const GOODS := {"gold": "gold", "works": "works", "Grain": "grain", "Materiel": "steel", "Luxuries": "lux", "Fuel": "fuel",
	"reputation": "reputation", "energy": "energy"}
const MUSTER_TAGS := {"": "infantry", "cavalry": "cavalry", "guns": "guns"}
## roles a building lets a region raise -> the arm's icon
const ARMS := {"Scout": "cavalry", "Horse": "cavalry", "Gun": "guns", "Guard": "infantry", "Marine": "marine",
	"Engineer": "engineer", "Engine": "engine"}
## a sentence of an effect text that only repeats what the chips already say
const SAID := "^(([+−-]\\d+ (Grain|Works|Gold|Materiel|Luxuries|Fuel|Reputation|room|route slot)s?(: capacity \\+\\d+ in all)?(, )?)+|Burns \\d+ Fuel|Walls \\d+)[.;]?$"

var chosen := false                   # picked, waiting for the confirm button
var _body: Control
var _pad: Control


## d: {title, pic: Control, chips: [], text (a card's own words, drawn with icons), note, why, badge: Control, tip, width, height, pic_h, bare (no paper under pic)}. `why` shuts the box and is shown.
static func make(d: Dictionary) -> Button:
	Feel.install()
	var b: Button = load("res://ui/choice_box.gd").new()
	b._build(d)
	return b


func _build(d: Dictionary) -> void:
	var w: float = d.get("width", W)
	var why: String = d.get("why", "")
	var h: float = d.get("height", H)
	custom_minimum_size = Vector2(w, h)
	disabled = why != ""
	var tip: String = d.get("tip", "")
	tooltip_text = wrapped(tip if why == "" else why + ("\n" + tip if tip != "" else ""))
	var ring: StyleBox = FM.box("btn", 16, 8)
	ring.fill = Color(0, 0, 0, 0)
	ring.ink = FM.SLATE
	ring.width = 2.6
	add_theme_stylebox_override("focus", ring)
	set_meta("pick", true)

	var pad := MarginContainer.new()
	_pad = pad
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, PAD)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pad)
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 4)
	pad.add_child(all)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 4)
	all.add_child(_body)
	var inner := w - 2 * PAD

	if d.get("pic") != null and d.get("bare", false):
		var alone := CenterContainer.new()
		alone.add_child(d["pic"])
		var over := MarginContainer.new()      # the badge sits in the top right corner of the picture
		over.add_child(alone)
		if d.get("badge") != null:
			var badge: Control = d["badge"]
			badge.size_flags_horizontal = Control.SIZE_SHRINK_END
			badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			over.add_child(badge)
		_body.add_child(over)
	elif d.get("pic") != null:
		var tall: float = d.get("pic_h", PIC_H)
		var field := Field.new()
		field.custom_minimum_size = Vector2(inner, tall)
		var mid := CenterContainer.new()
		field.add_child(mid)
		mid.set_anchors_preset(Control.PRESET_FULL_RECT)
		mid.add_child(d["pic"])
		if "model" in d["pic"]:      # a building is on paper of its own: the ruled edge is the edge of that picture
			var side: float = minf(inner, d["pic"].custom_minimum_size.x + 2.0)
			field.custom_minimum_size = Vector2(side, side)
			var holder := CenterContainer.new()
			holder.custom_minimum_size = Vector2(inner, tall)
			holder.add_child(field)
			_body.add_child(holder)
		else:
			_body.add_child(field)
		if d.get("badge") != null:
			var badge: Control = d["badge"]
			field.add_child(badge)
			badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 3)
			badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	if d.get("title", "") != "":
		_body.add_child(_text(FM.title(d["title"], 20), inner))
	var list: Array = d.get("chips", [])
	if not list.is_empty():
		_body.add_child(chip_row(list, inner))
	if d.get("text", "") != "":
		_body.add_child(IconText.make(d["text"], 14, inner))
	if d.get("note", "") != "":
		_body.add_child(_text(FM.italic(d["note"], 14, FM.INK_SOFT), inner))
	if why != "":
		all.add_child(_text(FM.label(why, 13, FM.RED), inner))
	_ignore(pad)
	pad.minimum_size_changed.connect(func(): custom_minimum_size.y = maxf(h, pad.get_combined_minimum_size().y))


## The chosen look: a heavy blue frame over a blue wash, its contents lifted off the page.
func set_chosen(on: bool) -> void:
	chosen = on
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		if on:
			var plate := FM.InkBox.new()
			plate.fill = FM.PAPER
			plate.tint = Color(FM.SKY, 0.6)
			plate.ink = FM.SLATE
			plate.width = 4.0
			add_theme_stylebox_override(state, plate)
		else:
			remove_theme_stylebox_override(state)
	_pad.offset_transform_enabled = on
	_pad.offset_transform_visual_only = true
	_pad.offset_transform_position = Vector2(0, -4)
	queue_redraw()


func _draw() -> void:      # shut from outside too (waiting for the host)
	if chosen:       # the shadow of a box held up
		draw_rect(Rect2(6, size.y, size.x - 4, 5), Color(FM.INK, 0.22))
		draw_rect(Rect2(size.x, 6, 5, size.y - 6), Color(FM.INK, 0.22))
	if _body != null:
		_body.modulate.a = 0.5 if disabled else 1.0
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND


static func _text(l: Label, width: float) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


static func _ignore(n: Node) -> void:
	if n is Control:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore(c)


## A tooltip does not wrap by itself.
static func wrapped(text: String, _at := 62) -> String:
	return text                       # ui/tips.gd wraps its cards by itself


# ------------------------------------------------------------------ pieces
## A chip: {icons: [name], text, bad}.
static func chip(icons: Array, text := "", bad := false) -> Dictionary:
	return {"icons": icons, "text": text, "bad": bad}


static func chip_row(list: Array, width: float) -> Control:
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 2)
	flow.custom_minimum_size.x = width
	for c in list:
		var one := HBoxContainer.new()
		one.add_theme_constant_override("separation", 2)
		var only: bool = c["text"] == ""
		for name in c["icons"]:
			one.add_child(FM.icon_rect(name, 34 if only else 24))
		if not only:
			one.add_child(FM.label(c["text"], 17, FM.RED if c["bad"] else FM.INK, "strong"))
		flow.add_child(one)
	_ignore(flow)
	return flow


static func _signed(n: int) -> String:
	return ("+%d" % n) if n >= 0 else "−%d" % -n


## What a development (or anything shaped like one: effect, upkeep, housing, text) does: {chips, note}. Numbers with a
## plain icon become chips; anything else is left to the data's own words, without the parts the chips already say.
static func chips_of(d: Dictionary) -> Dictionary:
	var list: Array = []
	var words := false
	var effect: Dictionary = d.get("effect", {})
	for k in effect:
		var v: Variant = effect[k]
		match k:
			"out":
				for g in v:
					if GOODS.has(g):
						list.append(chip([GOODS[g]], _signed(int(v[g])), int(v[g]) < 0))
					else:
						words = true
			"gold":
				list.append(chip(["gold"], _signed(int(v)) + " on play", int(v) < 0))
			"trains":
				var icons: Array = ["muster"]
				for role in v:
					if ARMS.has(role) and not icons.has(ARMS[role]):
						icons.append(ARMS[role])
				list.append(chip(icons))
			"draw":
				list.append(chip(["card"], _signed(int(v)) + " on play"))
			"sight":
				list.append(chip(["sight"], str(int(v))))
			"walls":
				list.append(chip(["walls"], _signed(int(v))))
			"battery":
				list.append(chip(["guns"], str(int(v))))
			"slots":
				list.append(chip(["route"], _signed(int(v))))
			"muster_off", "ship_off":
				var tag: String = v.get("tag", "")
				if (k == "muster_off" and not MUSTER_TAGS.has(tag)) or v.keys().any(func(x): return x != "tag" and not GOODS.has(x)):
					words = true
					continue
				for g in v:
					if g != "tag":
						list.append(chip(["ship" if k == "ship_off" else MUSTER_TAGS[tag], GOODS[g]], "−%d" % int(v[g])))
			_:
				words = true
	for k in d.get("upkeep", {}):
		if GOODS.has(k):
			list.append(chip([GOODS[k]], "−%d" % int(d["upkeep"][k]), true))
		else:
			words = true
	if int(d.get("housing", 0)) != 0:
		list.append(chip(["house"], _signed(int(d["housing"]))))
	var note := ""
	if words or effect.is_empty():
		var said := RegEx.create_from_string(SAID)
		var parts: Array = []
		for s in RegEx.create_from_string("[^.;]+[.;]?").search_all(d.get("text", "")):
			var t := s.get_string().strip_edges()
			if t != "" and said.search(t) == null:
				parts.append(t)
		note = " ".join(parts)
		if note != "":
			note = note[0].to_upper() + note.substr(1)
		# whatever the words still name is not said twice
		var lower := note.to_lower()
		list = list.filter(func(c): return not c["icons"].any(func(i): return GOODS.values().has(i) and lower.contains(_word(i).to_lower())))
	return {"chips": list, "note": note}


static func _word(icon: String) -> String:
	for k in GOODS:
		if GOODS[k] == icon:
			return k
	return icon


## A price as icons and numbers, for a badge or a header.
static func price(cost: Dictionary, px := 20, size := 16) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	for k in cost:
		if int(cost[k]) > 0:
			h.add_child(FM.icon_rect(GOODS.get(k, "works"), px))
			h.add_child(FM.label(str(int(cost[k])), size, FM.INK, "strong"))
	_ignore(h)
	return h


static func price_badge(cost: Dictionary) -> Control:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel_single", 8, 4))
	pc.add_child(price(cost))
	_ignore(pc)
	return pc


## One diamond for uncommon, two for rare; nothing for the common.
static func rarity_badge(rarity: String) -> Control:
	var n: int = {"uncommon": 1, "rare": 2}.get(rarity, 0)
	if n == 0:
		return null
	var c := Marks.new()
	c.n = n
	c.custom_minimum_size = Vector2(16 * n, 18)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Big icons with their numbers, as a picture. `goods`: {key: n}.
static func big_goods(goods: Dictionary, width := W - 2 * PAD) -> Control:
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.custom_minimum_size.x = width
	for k in goods:
		var px := 72 if goods.size() == 1 else 52
		var one := VBoxContainer.new()
		one.add_theme_constant_override("separation", -4)
		one.add_child(FM.icon_rect(GOODS.get(k, "works"), px))
		var n := FM.title(str(int(goods[k])), 30)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.add_child(n)
		flow.add_child(one)
	return flow


## `content` in a scroll as tall as it needs, but no taller than max_h.
static func scroll(content: Control, max_h: float) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 6)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(pad)
	pad.add_child(content)
	var fit := func(): sc.custom_minimum_size.y = minf(pad.get_combined_minimum_size().y, max_h)
	pad.minimum_size_changed.connect(fit)
	sc.ready.connect(fit)
	return sc


## Boxes in centred rows of at most PER_ROW, scrolling if the screen is too low. `items` may be any controls.
static func row(items: Array, max_h: float) -> ScrollContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	var per: int = items.size() if items.size() <= PER_ROW else mini(PER_ROW, ceili(items.size() / 2.0))
	var line: HBoxContainer
	for i in items.size():
		if i % maxi(per, 1) == 0:
			line = HBoxContainer.new()
			line.alignment = BoxContainer.ALIGNMENT_CENTER
			line.add_theme_constant_override("separation", 16)
			v.add_child(line)
		line.add_child(items[i])
	return scroll(v, max_h)


## The paper a picture sits on, ruled round, so that a painted or modelled square never shows its edge.
class Field extends Control:
	func _init() -> void:
		clip_contents = true

	func _draw() -> void:
		var r := Rect2(Vector2.ONE, size - Vector2(2, 2))
		draw_rect(r, FM.PAPER)
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			FM.Ink.line(get_canvas_item(), c[i], c[(i + 1) % 4], Color(FM.INK, 0.6), 1.0, i)


class Marks extends Control:
	var n := 1

	func _draw() -> void:
		for i in n:
			var at := Vector2(8 + 16 * i, size.y * 0.5)
			var pts := PackedVector2Array([at + Vector2(0, -8), at + Vector2(6, 0), at + Vector2(0, 8), at + Vector2(-6, 0)])
			draw_colored_polygon(pts, FM.GOLD if n > 1 else FM.SLATE)
			pts.append(pts[0])
			draw_polyline(pts, FM.INK, 1.3, true)
