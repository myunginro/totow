## Small shared pieces for the panels, so that every screen says things the same way: an icon and a number instead of a
## sentence, and the words in the tooltip.
##   Bits.count("men", "9/11", "9 people, room for 11")      icon + number
##   Bits.goods({"gold": 4, "Grain": 2})                      a price or a yield; signs with `signed`
##   Bits.act("steal", "Steal", run, {"why": "...", "cost": 1, "price": {...}, "tip": "..."})      an order: icon over one word
##   Bits.act("raze", "Raze", run, {"sure": true})             asks "Sure?" and runs on a second click
##   if not Bits.asked(button): return                        the same for any other button, first line of its callback
##   Bits.pick([["gold", "gold", "Gold"], ...], chosen, func(k): ...)      choose one of a few, by icon
##   Bits.odds(0.26, 0.37, 0.37)                              success, nothing, exposed as one bar
##   Bits.pips("agent", 1, 3)                                 1 of 3
##   Bits.marked(control, "besieged", "Besieged: ...")        a state, as a small mark on the corner of a picture
##   Bits.tile(content)                                       a small card within a panel
##   Bits.morale(3, "Content: output ×1.1")                   a region's mood as a face, 0 to 4
##   Bits.reputation(5)                                       the 0 to 10 gauge
##   Bits.medal("vp", true)                                   a title; with a progress ring until it is held
##   Bits.supply(3, 1)                                        a chain of dots from home to the army, and its Gold
## Icon names: art/fm/icons and context/docs/icon_audit.md. Colour: red = bad, green = good, soft ink = not now.
extends RefCounted

const Box := preload("res://ui/choice_box.gd")
const GOODS_ORDER := ["energy", "gold", "works", "Grain", "Materiel", "Luxuries", "Fuel", "reputation"]
const WORDS := {"gold": "Gold", "works": "Works", "energy": "Energy", "reputation": "Reputation"}


## The mouse goes through everything under `c`, so that one tooltip covers it all.
static func still(c: Control, tip := "") -> Control:
	for x in c.find_children("*", "Control", true, false):
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.tooltip_text = tip
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE if tip == "" else Control.MOUSE_FILTER_PASS
	return c


static func count(icon: String, text: String, tip := "", tint := FM.INK, px := 22) -> Control:
	return still(FM.row([FM.icon_rect(icon, px), FM.label(text, roundi(px * 0.72), tint, "strong")], 3), tip)


static func word_of(key: String) -> String:
	return WORDS.get(key, key)


## Goods as icons with numbers. `signed` writes +2 and −1 (a minus in red). `have`: what the player owns, to redden what
## can't be paid: {"gold": 3, ...}.
static func goods(what: Dictionary, signed := false, px := 22, have := {}) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 9)
	flow.add_theme_constant_override("v_separation", 1)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var said: Array = []
	for k in GOODS_ORDER:
		var n := int(what.get(k, 0))
		if n == 0:
			continue
		var text := ("+%d" % n if n > 0 else "−%d" % -n) if signed else str(n)
		var bad: bool = n < 0 or (have.has(k) and int(have[k]) < n)
		flow.add_child(count(Box.GOODS.get(k, k), text, "", FM.RED if bad else FM.INK, px))
		said.append("%s %s" % [text, word_of(k)])
	return still(flow, ", ".join(said))


## An order as a button: its icon over one word, with what it costs. d: {why (shut, with the reason in the tooltip and a
## padlock), tip, cost (Energy), price (goods), px, width, chosen, danger, armed (asks "Sure?"), pic (a texture instead of the icon), badge (a texture on its corner), sure (a second click runs it)}.
static func act(icon: String, word: String, cb: Callable, d := {}) -> Button:
	var why: String = d.get("why", "")
	var px: int = d.get("px", 40)
	var b := FM.button("", func(): pass, "btn", 13)
	b.pressed.connect(func():
		if not d.get("sure", false) or asked(b):
			cb.call())
	b.name = word if word != "" else icon
	b.disabled = why != ""
	b.tooltip_text = Box.wrapped("\n".join([d.get("tip", word), why].filter(func(x): return x != "")))
	if d.get("chosen", false):
		b.add_theme_stylebox_override("normal", FM.box("btn", 16, 8, FM.SKY))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	var pic: Control = d["pic"] if d.has("pic") else FM.icon_rect(icon, px)     # "pic": a picture in the icon's place
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	if word != "":
		var l := FM.label("Sure?" if d.get("armed", false) else word, 13, FM.RED if d.get("danger", false) or d.get("armed", false) else FM.INK, "strong")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		b.set_meta("word", l)
	var cost: Dictionary = d.get("price", {}).duplicate()
	if int(d.get("cost", -1)) > 0:
		cost["energy"] = int(d["cost"])
	if not cost.is_empty():
		var g := goods(cost, false, 16, d.get("have", {}))
		g.alignment = FlowContainer.ALIGNMENT_CENTER
		g.tooltip_text = ""
		v.add_child(g)
	b.add_child(v)
	still(v)
	if d.get("badge") != null:
		var on := FM.figure(d["badge"], Vector2(px * 0.55, px * 0.6))
		on.size = on.custom_minimum_size
		on.position = Vector2(5, 3)
		on.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(on)
	if why != "":
		v.modulate.a = 0.45
		var lock := FM.icon_rect("locked", 18)
		lock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 3)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock)
	var fit := func(): b.custom_minimum_size = Vector2(maxf(d.get("width", 74.0), v.get_combined_minimum_size().x + 14.0), v.get_combined_minimum_size().y + 10.0)
	v.minimum_size_changed.connect(fit)
	fit.call()
	return b


const ASK_MS := 4000             # how long a button stays on "Sure?"
const TWICE_MS := 350            # a double click is one slip, not a yes


## For what costs something and can't be taken back. False on the first click, which turns the button to "Sure?" for a few
## seconds; true on the second. Always true when the player has turned these questions off.
static func asked(b: Button, ask := "Sure?") -> bool:
	if not App.settings.get("confirm_choices", true):
		return true
	var now := Time.get_ticks_msec()
	if asking(b):
		if now - int(b.get_meta("asked_at")) < TWICE_MS:
			return false
		_unask(b)
		return true
	b.set_meta("asked_at", now)
	var word: Label = b.get_meta("word") if b.has_meta("word") else null
	var was: String = word.text if word != null else b.text
	var ink: Color = word.get_theme_color("font_color") if word != null else FM.INK
	b.set_meta("unask", func():
		if word != null:
			word.text = was
			word.add_theme_color_override("font_color", ink)
		elif b.text == ask:
			b.text = was)
	if word != null:
		word.text = ask
		word.add_theme_color_override("font_color", FM.RED)
	elif b.text != "":
		b.text = ask
	var ring := func():
		if asking(b) and word != null:       # a plate with its own shape needs no ring
			b.draw_rect(Rect2(Vector2(2, 2), b.size - Vector2(4, 4)), FM.RED, false, 2.4)
	if not b.has_meta("ring"):
		b.set_meta("ring", true)
		b.draw.connect(ring)
	b.queue_redraw()
	if b.is_inside_tree():
		var id := b.get_instance_id()      # not `b` itself: a refresh may free it first
		b.get_tree().create_timer(ASK_MS / 1000.0).timeout.connect(func():
			var x: Button = instance_from_id(id) if is_instance_id_valid(id) else null
			if x != null and asking(x) and int(x.get_meta("asked_at")) == now:
				_unask(x))
	return false


static func asking(b: Button) -> bool:
	return b.has_meta("asked_at")


static func _unask(b: Button) -> void:
	b.remove_meta("asked_at")
	(b.get_meta("unask") as Callable).call()
	b.queue_redraw()


## A row that wraps, for acts and counts.
static func flow(items: Array, gap := 6) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", gap)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for x in items:
		f.add_child(x)
	return f


## options: [[key, icon, word], ...]; the words are tooltips.
static func pick(options: Array, chosen: Variant, picked: Callable, px := 28) -> Control:
	var out: Array = []
	for o in options:
		var key: Variant = o[0]
		out.append(act(o[1], "", func(): picked.call(key), {"tip": o[2], "px": px, "width": px + 14.0, "chosen": key == chosen}))
		out[-1].name = str(o[2])
	return flow(out, 4)


static func pips(icon: String, n: int, most: int, tip := "", px := 20) -> Control:
	var h := FM.row([], 1)
	for i in most:
		var r := FM.icon_rect(icon, px)
		if i >= n:
			r.modulate = Color(1, 1, 1, 0.22)
		h.add_child(r)
	return still(h, tip if tip != "" else "%d of %d" % [n, most])


## `bad` may be 0: then only success and failure are drawn.
static func odds(good: float, nothing: float, bad: float, size := Vector2(170, 18)) -> Control:
	var o := Odds.new()
	o.parts = [good, nothing, bad]
	o.custom_minimum_size = size
	o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	o.mouse_filter = Control.MOUSE_FILTER_PASS
	o.tooltip_text = "%d%% success\n%d%% nothing happens" % [roundi(good * 100), roundi(nothing * 100)] + ("\n%d%% found out" % roundi(bad * 100) if bad > 0.0 else "")
	return o


class Odds extends Control:
	var parts: Array = []

	func _draw() -> void:
		var x := 0.0
		var cols := [FM.GREEN, FM.SHADE, FM.RED]
		for i in 3:
			var w: float = size.x * float(parts[i])
			if w <= 0.5:
				continue
			draw_rect(Rect2(x, 1, w, size.y - 2), Color(cols[i], 0.75 if i != 1 else 1.0))
			var said := "%d%%" % roundi(float(parts[i]) * 100)
			var f := FM.font("strong")
			var wide := f.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			if wide + 4 < w:
				draw_string(f, Vector2(x + (w - wide) * 0.5, size.y * 0.5 + 4.5), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, FM.INK if i == 1 else FM.LIGHT)
			x += w
			if x < size.x - 1.0:
				draw_line(Vector2(x, 1), Vector2(x, size.y - 1), FM.INK, 1.0)
		FM.Ink.poly(get_canvas_item(), PackedVector2Array([Vector2(0, 1), Vector2(size.x, 0.4), Vector2(size.x - 0.4, size.y - 1), Vector2(0.5, size.y - 0.4), Vector2(0, 1)]), FM.INK, 1.3)


## A state as a small mark on the lower right corner of a picture; several stand side by side.
static func marked(pic: Control, mark: String, tip := "", px := 20) -> Control:
	var n: int = pic.get_meta("marks", 0)
	pic.set_meta("marks", n + 1)
	var m := FM.icon_rect(mark, px)
	m.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 0)
	m.position.x -= n * (px - 3)
	m.offset_left -= n * (px - 3)
	m.offset_right -= n * (px - 3)
	m.tooltip_text = tip
	m.draw.connect(func():           # on a disc of paper, behind the mark
		m.draw_circle(m.size * 0.5, px * 0.62, FM.PAPER)
		m.draw_arc(m.size * 0.5, px * 0.62, 0, TAU, 24, FM.INK, 1.1, true)
		m.draw_texture_rect(m.texture, Rect2(Vector2.ZERO, m.size), false))
	pic.add_child(m)
	return pic


## A small card inside a panel: thin frame, paper, a little air.
static func tile(content: Control, chosen := false) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel_single", 10, 8, FM.SKY.lightened(0.45) if chosen else Color.WHITE))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_child(content)
	return pc


## A small framed box for one effect or reward: pictures and a number, the words in the tooltip.
static func chip(items: Array, tip := "", tint := Color.WHITE) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel_single", 6, 3, tint))
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := FM.row(items, 2)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	pc.add_child(h)
	still(h)
	pc.tooltip_text = Box.wrapped(tip)
	pc.mouse_filter = Control.MOUSE_FILTER_PASS
	return pc


## A short bold figure to stand in a row or chip.
static func figure_text(text: String, px := 15, tint := FM.INK) -> Label:
	var l := FM.label(text, px, tint, "strong")
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


# ------------------------------------------------------------------ morale, reputation, titles, supply
## A region's (or a nation's) mood: `step` 0 to 4 as an inked flag, high on its pole or fallen.
static func morale(step: int, tip := "", px := 22) -> Control:
	var f := MoodFlag.new()
	f.step = clampi(step, 0, 4)
	f.custom_minimum_size = Vector2(px, px)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.tooltip_text = Box.wrapped(tip)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE if tip == "" else Control.MOUSE_FILTER_PASS
	return f


## What a region's morale means, for a tooltip: "Sullen: output ×0.75".
static func mood_said(rules, step: int) -> String:
	return "%s: output ×%s" % [rules.morale.num("names")[step], String.num(float(rules.morale.num("factor")[step]))]


class MoodFlag extends Control:
	var step := 2

	func _draw() -> void:
		load("res://ui/bits.gd").draw_mood(self, Rect2(Vector2.ZERO, size), step)


## The one drawing of a mood, on any canvas (painted art can take its place here).
static func draw_mood(on: CanvasItem, box: Rect2, step: int, a := 1.0) -> void:
	var k := minf(box.size.x, box.size.y)
	var at := box.position + (box.size - Vector2(k, k)) * 0.5
	var p := func(x: float, y: float) -> Vector2: return at + Vector2(x, y) * k
	var ink := Color(FM.INK, a)
	var pen := maxf(1.0, k * 0.06)
	var cloth: Color = [FM.RED, FM.GOLD, FM.STRAW.lerp(FM.PAPER, 0.55), FM.GREEN.lerp(FM.PAPER, 0.45), FM.GREEN][step]
	var shape: Array = [
		# fallen in a torn heap at the foot
		[p.call(0.18, 0.93), p.call(0.3, 0.72), p.call(0.48, 0.8), p.call(0.55, 0.68), p.call(0.66, 0.82), p.call(0.95, 0.76), p.call(0.82, 0.87), p.call(0.97, 0.95)],
		# low and drooping
		[p.call(0.2, 0.48), p.call(0.56, 0.6), p.call(0.82, 0.84), p.call(0.6, 0.8), p.call(0.5, 0.88), p.call(0.2, 0.76)],
		# half way up
		[p.call(0.2, 0.34), p.call(0.55, 0.39), p.call(0.92, 0.36), p.call(0.88, 0.66), p.call(0.52, 0.69), p.call(0.2, 0.64)],
		[p.call(0.2, 0.19), p.call(0.54, 0.14), p.call(0.93, 0.21), p.call(0.91, 0.51), p.call(0.56, 0.46), p.call(0.2, 0.51)],
		# at the top, flying
		[p.call(0.2, 0.09), p.call(0.52, 0.02), p.call(0.75, 0.12), p.call(0.98, 0.07), p.call(0.82, 0.24), p.call(0.96, 0.42), p.call(0.68, 0.45), p.call(0.48, 0.36), p.call(0.2, 0.43)],
	][step]
	on.draw_line(p.call(0.18, 0.06), p.call(0.18, 0.96), ink, pen * 1.4, true)
	on.draw_circle(p.call(0.18, 0.07), pen * 1.3, ink)
	on.draw_line(p.call(0.04, 0.96), p.call(0.34, 0.96), ink, pen, true)
	var pts := PackedVector2Array(shape)
	on.draw_colored_polygon(pts, Color(cloth, a))
	pts.append(pts[0])
	on.draw_polyline(pts, ink, pen, true)


## The reputation gauge, 0 to 10: red when hated, gold when it scores.
static func reputation(rep: int, tip := "", size := Vector2(52, 9), scoring := true) -> Control:
	var g := Gauge.new()
	g.value = rep
	g.scoring = scoring
	g.custom_minimum_size = size
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.tooltip_text = Box.wrapped(tip)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE if tip == "" else Control.MOUSE_FILTER_PASS
	return g


static func rep_tint(rep: int, scoring := true) -> Color:
	var scores := 99
	for step in Content.table("V4")["score"]["reputation"]:
		scores = mini(scores, int(step[0]))
	if rep <= int(Content.table("DIPLOMACY")["hated"]):
		return FM.RED
	return FM.GOLD if scoring and rep >= scores else FM.SLATE


class Gauge extends Control:
	var value := 5
	var scoring := true

	func _draw() -> void:
		var w := size.x / 10.0
		var tint: Color = load("res://ui/bits.gd").rep_tint(value, scoring)
		for i in 10:
			var cell := Rect2(i * w, 0, w - 1.0, size.y)
			draw_rect(cell, tint if i < value else FM.SHADE)
			draw_rect(cell, Color(FM.INK, 0.75), false, 1.0)


## A title as a medal on its ribbon. Held: gold. Else a ring shows how far along it is.
static func medal(icon: String, held: bool, share := 0.0, px := 44, bad := false) -> Control:
	var m := Medal.new()
	m.held = held
	m.share = clampf(share, 0.0, 1.0)
	m.bad = bad
	m.icon = FM.icon(icon)
	m.custom_minimum_size = Vector2(px, px * 1.2)
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


class Medal extends Control:
	var held := false
	var bad := false
	var share := 0.0
	var icon: Texture2D

	func _draw() -> void:
		var r := size.x * 0.5 - 2.0
		var at := Vector2(size.x * 0.5, r + 2.0)
		var ribbon := (FM.RED if bad else FM.SLATE) if held else FM.SHADE
		for x in [-1.0, 1.0]:
			var tail := PackedVector2Array([at + Vector2(x * r * 0.15, r * 0.5), at + Vector2(x * r * 0.8, r * 0.35),
				Vector2(at.x + x * r * 0.75, size.y - 1), Vector2(at.x + x * r * 0.5, size.y - r * 0.35), Vector2(at.x + x * r * 0.2, size.y - 2)])
			draw_colored_polygon(tail, ribbon)
			tail.append(tail[0])
			draw_polyline(tail, FM.INK, 1.0, true)
		draw_circle(at, r, (Color("#e3b4a8") if bad else Color("#e9cf85")) if held else FM.PAPER)
		draw_arc(at, r, 0.0, TAU, 32, FM.INK, 1.4, true)
		if not held:
			draw_arc(at, r - 3.0, -PI / 2, -PI / 2 + TAU * share, 32, FM.RED if bad else FM.GREEN, 3.5, true)
		var p := r * 1.2
		draw_texture_rect(icon, Rect2(at - Vector2(p, p) * 0.5, Vector2(p, p)), false, Color.WHITE if held else Color(1, 1, 1, 0.55))


## Supply: home, one link for each territory between, the army at the far end; what it costs a round after.
static func supply(distance: int, gold: int, tip := "", morale_cost := 0) -> Control:
	var c := Chain.new()
	c.links = distance
	c.far = int(Content.table("WAR")["supply_far"])
	c.tint = FM.RED if morale_cost != 0 else (FM.GOLD if gold > 0 else FM.GREEN)
	c.custom_minimum_size = Vector2(16 * c.far + 14, 20)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := FM.row([FM.icon_rect("house", 22), c, FM.icon_rect("infantry", 22)], 3)
	if gold > 0:
		row.add_child(FM.row([FM.icon_rect("gold", 20), figure_text("−%d" % gold, 15, FM.RED)], 2))
	if morale_cost != 0:
		row.add_child(FM.row([FM.icon_rect("morale", 20), figure_text("−%d" % absi(morale_cost), 15, FM.RED)], 2))
	return still(row, Box.wrapped(tip))


class Chain extends Control:
	var links := 0
	var far := 4
	var tint := Color.WHITE

	func _draw() -> void:
		var y := size.y * 0.5
		var step := (size.x - 14.0) / far
		var n := clampi(links, 0, far)
		for i in far + 1:
			var at := Vector2(7.0 + i * step, y)
			if i < far:
				draw_line(at, at + Vector2(step, 0), FM.INK if i < n else Color(FM.INK, 0.2), 1.6 if i < n else 1.0, true)
			draw_circle(at, 4.5 if i == n else 3.2, tint if i <= n else FM.SHADE)
			draw_arc(at, 4.5 if i == n else 3.2, 0.0, TAU, 14, FM.INK if i <= n else Color(FM.INK, 0.35), 1.0, true)
