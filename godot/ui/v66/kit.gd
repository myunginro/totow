## What hud.gd, panel.gd and tip.gd share: the names and icons of the goods, and a few small builders.
extends RefCounted

const Bits := preload("res://ui/bits.gd")

const GOODS := ["gold", "works", "Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms"]
## Materiel is shown as Ore. No icon was painted for Machines or Arms: the same stand-ins as core/v66/look.gd uses.
const ICON := {"gold": "gold", "works": "works", "Grain": "grain", "Materiel": "steel", "Fuel": "fuel",
	"Luxuries": "lux", "Machines": "engineer", "Arms": "guns"}
const WORD := {"gold": "Gold", "works": "Works", "Grain": "Grain", "Materiel": "Ore", "Fuel": "Fuel",
	"Luxuries": "Luxuries", "Machines": "Machines", "Arms": "Arms"}
## meta of a control whose tip ui/v66/tip.gd makes: [kind, id]
const TIP := "tip66"


## Machines and Arms borrow the art of Engineers and Guns: under their own names ui/tips.gd explains them as goods.
const ART := {"good_machines": "engineer", "good_arms": "guns"}


static func icon(name: String, px: int) -> TextureRect:
	var r := FM.icon_rect(ART.get(name, name), px)
	if ART.has(name):
		r.set_meta("icon", name)
	return r


## The icon name of a good.
static func good_name(good: String) -> String:
	return {"Machines": "good_machines", "Arms": "good_arms"}.get(good, ICON.get(good, good))


static func word(good: String) -> String:
	return WORD.get(good, good)


static func signed(n: int) -> String:
	return "+%d" % n if n >= 0 else "−%d" % -n


static func name_of_card(card: String) -> String:
	return card.trim_prefix("C:")


static func amounts_said(what: Dictionary) -> String:
	var out: Array = []
	for g in GOODS:
		if int(what.get(g, 0)) != 0:
			out.append("%d %s" % [int(what[g]), word(g)])
	return ", ".join(out)


## Goods as icons with numbers, in a fixed order. `with_sign` writes +2 and −1.
static func amounts(what: Dictionary, with_sign := false, px := 18, size := 14) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 0)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for g in GOODS:
		var n := int(what.get(g, 0))
		if n == 0:
			continue
		var one := FM.row([icon(good_name(g), px), FM.label(signed(n) if with_sign else str(n), size,
			FM.RED if n < 0 else FM.INK, "strong")], 2)
		Bits.still(one, "%s %s" % [signed(n) if with_sign else str(n), word(g)])
		f.add_child(one)
	return f


## A button with an optional icon and always a tooltip.
static func button(text: String, icon: String, tip: String, cb: Callable, size := 14) -> Button:
	var b := FM.button(text, cb, "btn", size)
	if icon != "":
		b.icon = FM.icon(icon)
		b.set_meta("icon", FM.ICON_NOW.get(icon, icon))      # ui/tips.gd adds what it means under the button's tip
		b.add_theme_constant_override("icon_max_width", 20)
		b.add_theme_constant_override("h_separation", 5)
	b.tooltip_text = tip
	return b


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


## A label that wraps inside a container.
static func said(text: String, size := 14, color: Color = FM.INK, kind := "body") -> Label:
	var l := FM.label(text, size, color, kind)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Narrow margins for the small buttons round the map, with the theme's states: hover washed, pressed darker.
static func compact(b: Button, side := 7, top := 3, chosen := false) -> Button:
	var looks := {"normal": [Color(FM.SKY, 0.9) if chosen else Color(0, 0, 0, 0), 1.2, FM.INK],
		"hover": [Color(FM.SKY, 0.55), 1.8, FM.INK], "pressed": [Color(FM.SLATE, 0.38), 2.2, FM.INK],
		"hover_pressed": [Color(FM.SLATE, 0.38), 2.2, FM.INK], "disabled": [Color(0, 0, 0, 0), 1.0, Color("#9a9a98")]}
	for st in looks:
		var sb = FM.box("btn", 16, top)
		sb.content_margin_left = side
		sb.content_margin_right = side
		sb.tint = looks[st][0]
		sb.width = looks[st][1]
		sb.ink = looks[st][2]
		b.add_theme_stylebox_override(st, sb)
	return b


# ------------------------------------------------------------------ a quote (e.cards.check)
## The one way a quote is drawn: what it costs (cost) and what comes of it (result). The words are in the tooltips.
const PRICE := ["gold", "works", "Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms", "veil"]


static func _pair(name: String, text: String, tint: Color, px: int, kind := "strong") -> HBoxContainer:
	var h := FM.row([icon(name, px)], 2)
	if text != "":
		h.add_child(FM.label(text, 13, tint, kind))
	return h


## Price as icon and number, the people it takes up, and scaffolding when it is a project; "free" when nothing.
## `titled`: with a small "Cost" before it, where it stands near results and could be read as one.
static func cost(q: Dictionary, px := 18, titled := false) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.name = "Cost"
	h.add_theme_constant_override("separation", 7)
	if titled:
		h.add_child(FM.label("Cost", 13, FM.INK_SOFT))
	var price: Dictionary = q.get("price", {})
	var said: Array = []
	for g: String in PRICE:
		var n := int(price.get(g, 0))
		if n > 0:
			h.add_child(_pair(good_name(g), str(n), FM.INK, px))
			said.append("%d %s" % [n, "Veil" if g == "veil" else word(g)])
	var lines: Array = [", ".join(said) if not said.is_empty() else "Free"]
	var uses := int(q.get("uses", 0))
	if uses > 0:
		h.add_child(_pair("people", str(uses), FM.INK, px))
		lines.append("Uses %d %s" % [uses, "person" if uses == 1 else "people"])
	if q.get("project", false):
		h.add_child(FM.icon_rect("building", px))
		lines.append("Project: its Works are paid at Upkeep")
	if h.get_child_count() == (1 if titled else 0):
		h.add_child(FM.label("free", 13, FM.INK_SOFT))
	Bits.still(h, "Cost\n%s" % "\n".join(lines))
	return h


## Every line of a quote, for a tooltip.
static func result_said(q: Dictionary) -> String:
	var lines: Array = q.get("after", []).duplicate()
	var all := "\n".join(lines)
	for m: Dictionary in q.get("marks", []):
		for line: String in String(m.get("tip", "")).split("\n", false):
			if not all.contains(line):
				lines.append(line)
				all += "\n" + line
	return "\n".join(lines)


## What comes of it, as icons with numbers, green or red: at most `most`, then "+n". `wrap`: a row that may wrap.
static func result(q: Dictionary, px := 18, most := 4, wrap := false) -> Container:
	var h: Container
	if wrap:
		var f := HFlowContainer.new()
		f.add_theme_constant_override("h_separation", 8)
		f.add_theme_constant_override("v_separation", 1)
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h = f
	else:
		h = HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
	h.name = "Result"
	var marks: Array = q.get("marks", [])
	for m: Dictionary in marks.slice(0, most):
		var tone := int(m.get("tone", 0))
		var text := String(m.get("text", ""))
		h.add_child(_pair(m.get("icon", "card"), text, FM.GREEN if tone > 0 else (FM.RED if tone < 0 else FM.INK), px,
			"italic" if text.contains(" ") else "strong"))
	if marks.size() > most:
		h.add_child(FM.label("+%d" % (marks.size() - most), 13, FM.INK_SOFT, "strong"))
	var all := result_said(q)
	Bits.still(h, "Result\n%s" % all if all != "" else "")
	# each mark says its own part when pointed at
	for i in mini(most, marks.size()):
		var tip := String(marks[i].get("tip", ""))
		if tip != "":
			var one: Control = h.get_child(i)
			one.mouse_filter = Control.MOUSE_FILTER_PASS
			one.tooltip_text = "Result\n%s" % tip
	return h
