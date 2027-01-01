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
		var one := FM.row([FM.icon_rect(ICON[g], px), FM.label(signed(n) if with_sign else str(n), size,
			FM.RED if n < 0 else FM.INK, "strong")], 2)
		Bits.still(one, "%s %s" % [signed(n) if with_sign else str(n), word(g)])
		f.add_child(one)
	return f


## A button with an optional icon and always a tooltip.
static func button(text: String, icon: String, tip: String, cb: Callable, size := 14) -> Button:
	var b := FM.button(text, cb, "btn", size)
	if icon != "":
		b.icon = FM.icon(icon)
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
