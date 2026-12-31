## Field-manual look: paper, ink, watercolour. Fonts (IM Fell English, OFL), inked frames and emblems drawn by
## tools/gen_fm_ui.py into ui/fm/. Theme plus small builders used by the game screen.
class_name FM
extends RefCounted

const InkBox := preload("res://ui/ink_box.gd")
const PaintBox := preload("res://ui/paint_box.gd")
const Ink := preload("res://ui/ink.gd")
const Icons := preload("res://ui/icons.gd")
const Feel := preload("res://ui/feel.gd")
const INK := Color("#1c1a19")
const INK_SOFT := Color("#55504b")
const PAPER := Color("#f7f6f2")
const SLATE := Color("#3f5f86")
const RED := Color("#b4453a")
const GOLD := Color("#c8972f")
const GREEN := Color("#6e7d45")
const LIGHT := Color("#fbfaf6")
const SKY := Color("#b7c7d8")
const SHADE := Color("#ecebe6")
const STRAW := Color("#e2c272")
const VIOLET := Color("#72589a")
const SEPIA := Color("#8a6648")
const DIM := Color(0.11, 0.16, 0.25, 0.42)      # ink-blue shade behind overlays
## frames drawn as ink lines: fill, double rule, line width
const FRAMES := {"panel": [PAPER, true, 1.6], "panel_single": [PAPER, false, 1.2], "bar": [PAPER, true, 1.4],
	"btn": [PAPER, false, 1.2], "btn_red": [RED, false, 1.6], "btn_slate": [SLATE, false, 1.6]}

## Painted frames: name -> [picture, ends left and right, ends top and bottom (none: one row, whose ends grow with it)]
const PAINTED := {"panel": ["frame_main", Vector2(135, 135), Vector2(120, 120)], "btn_red": ["plate_red", Vector2(84, 84), Vector2.ZERO],
	"btn_slate": ["plate_blue", Vector2(84, 84), Vector2.ZERO], "plate": ["plate_plain", Vector2(84, 84), Vector2.ZERO],
	"plate_over": ["plate_over", Vector2(84, 84), Vector2.ZERO], "plate_down": ["plate_down", Vector2(84, 84), Vector2.ZERO],
	"plate_shut": ["plate_shut", Vector2(84, 84), Vector2.ZERO], "light": ["frame_light", Vector2(24, 24), Vector2(24, 24)]}

static var _tex := {}
static var _fonts := {}


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var path := "res://ui/fm/%s.png" % name
		_tex[name] = load(path) if ResourceLoader.exists(path) else null
	return _tex[name]


## An icon by name: the painted one (art/fm/icons, art/fm/ui, cut from the sheets by tools/cut_sheets.gd), else the one drawn
## in ui/icons.gd, else the old i_*.png. One icon, one meaning: context/docs/icon_audit.md lists what each stands for.
static func icon(name: String) -> Texture2D:
	var painted := painted_icon(name)
	if painted != null:
		return painted
	return Icons.tex(name) if Icons.has(name) else tex("i_" + name)


## Names used before the painted set, and what they are now.
const ICON_NOW := {"str": "strength", "spies": "agent", "mages": "mage", "landship": "engine", "artillery": "guns",
	"m_goods": "goods", "m_nations": "nations", "m_estates": "estates", "m_veil": "veil", "m_score": "score", "m_log": "log",
	"m_fog": "fog", "m_yield": "land", "m_relief": "develop", "m_war": "war", "m_ally": "alliance", "m_spy": "agent",
	"m_road": "railway", "s_men": "men", "s_power": "strength", "s_move": "move", "s_sight": "sight", "s_siege": "siege",
	"s_width": "front", "s_dug": "dig", "s_guns": "guns", "s_hull": "hull", "s_carry": "carry", "s_unrest": "restless",
	"s_cards": "card", "s_eat": "grain", "c_on": "tick_on", "c_off": "tick_off", "m_menu": "options"}


static func painted_icon(name: String) -> Texture2D:
	if ICON_NOW.has(name):
		name = ICON_NOW[name]
	var t := ArtMap.tex("icons", name)
	return t if t != null else ArtMap.tex("ui", name)


## A painted control at the size a theme shows it (theme icons are drawn as large as they are); sharp on fine screens too.
static func small(name: String, px: int) -> Texture2D:
	var key := "%s@%d" % [name, px]
	if not _tex.has(key):
		var img := ArtMap.tex("ui", name).get_image()
		img.decompress()
		img.clear_mipmaps()
		img.resize(px * 3, px * 3, Image.INTERPOLATE_LANCZOS)
		img.generate_mipmaps()
		var t := ImageTexture.create_from_image(img)
		t.set_size_override(Vector2i(px, px))
		_tex[key] = t
	return _tex[key]


## A kind of territory ("Mine", "Harbour", also "Circle" and "Rift").
static func place(type: String) -> Texture2D:
	var t := ArtMap.tex("places", type)
	return t if t != null else icon("land")


static func font(kind: String = "body") -> Font:
	# IM Fell is for headings and names only; everything read in quantity is Source Serif
	if not _fonts.has(kind):
		var f: String = {"title": "IMFeENsc28P.ttf", "heading": "IMFeENit28P.ttf", "italic": "SourceSerif4-Italic.ttf"}.get(kind, "SourceSerif4.ttf")
		var path := "res://ui/fm/fonts/" + f
		var face: Font = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
		if kind == "strong":
			var v := FontVariation.new()
			v.base_font = face
			v.variation_opentype = {"wght": 600}
			face = v
		_fonts[kind] = face
	return _fonts[kind]


static func box(name: String, margin: int, content: int = -1, modulate := Color.WHITE) -> StyleBox:
	if PAINTED.has(name):
		var pb: StyleBox = PaintBox.make(ArtMap.tex("ui", PAINTED[name][0]), PAINTED[name][1], PAINTED[name][2])
		pb.tint = modulate
		pb.fill = Color(0, 0, 0, 0) if pb.fit else PAPER * modulate
		pb.set_content_margin_all(content if content >= 0 else margin)
		return pb
	if FRAMES.has(name):
		var ink := InkBox.new()
		ink.fill = FRAMES[name][0] * modulate
		ink.double = FRAMES[name][1]
		ink.width = FRAMES[name][2]
		ink.ink = Color(INK, modulate.a)
		ink.corners = name == "panel"
		if name == "btn_red" or name == "btn_slate":
			ink.tint = Color(INK, 0.16 * modulate.a)
		ink.set_content_margin_all(content if content >= 0 else margin)
		return ink
	var sb := StyleBoxTexture.new()
	sb.texture = tex(name)
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.set_content_margin_all(content if content >= 0 else margin)
	sb.modulate_color = modulate
	return sb


static func theme() -> Theme:
	Feel.install()
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 16
	var panel := box("panel", 26, 18)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PopupPanel", panel)
	t.set_stylebox("panel", "AcceptDialog", panel)
	t.set_stylebox("panel", "TooltipPanel", box("panel_single", 14, 10))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font("font", "TooltipLabel", font("body"))
	t.set_font_size("font_size", "TooltipLabel", 15)
	for cls in ["Button", "OptionButton"]:
		var b := box("btn", 16, 8)
		b.content_margin_left = 16
		b.content_margin_right = 16
		t.set_stylebox("normal", cls, b)
		for st in [["hover", Color(SKY, 0.55), 1.2, INK], ["pressed", Color(SLATE, 0.38), 2.2, INK], ["hover_pressed", Color(SLATE, 0.38), 2.2, INK],
				["disabled", Color(0, 0, 0, 0), 1.0, Color("#9a9a98")]]:
			var sb: InkBox = box("btn", 16, 8)
			sb.content_margin_left = 16
			sb.content_margin_right = 16
			sb.tint = st[1]
			sb.width = st[2]
			sb.ink = st[3]
			t.set_stylebox(st[0], cls, sb)
		t.set_stylebox("focus", cls, StyleBoxEmpty.new())
		t.set_color("font_color", cls, INK)
		t.set_color("font_hover_color", cls, Color.BLACK)
		t.set_color("font_pressed_color", cls, INK)
		t.set_color("font_disabled_color", cls, INK_SOFT.lerp(PAPER, 0.4))
		t.set_font("font", cls, font("strong"))
		t.set_font_size("font_size", cls, 15)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "CheckBox", INK)
	t.set_color("font_hover_color", "CheckBox", Color.BLACK)
	t.set_color("font_pressed_color", "CheckBox", INK)
	t.set_color("font_hover_pressed_color", "CheckBox", INK)
	t.set_font("font", "CheckBox", font("body"))
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(st, "CheckBox", StyleBoxEmpty.new())
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font("normal_font", "RichTextLabel", font("body"))
	t.set_font("italics_font", "RichTextLabel", font("italic"))
	t.set_color("font_color", "LineEdit", INK)
	# fields: a ruled line to write on, no frame
	var field := StyleBoxFlat.new()
	field.bg_color = Color(SHADE, 0.6)
	field.border_color = INK
	field.border_width_bottom = 1
	field.set_content_margin_all(5)
	field.content_margin_left = 8
	field.content_margin_right = 8
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("read_only", "LineEdit", field)
	var focus: StyleBoxFlat = field.duplicate()
	focus.border_width_bottom = 2
	focus.border_color = SLATE
	focus.bg_color = Color(SKY, 0.25)
	t.set_stylebox("focus", "LineEdit", focus)
	t.set_color("font_placeholder_color", "LineEdit", Color("#9a9a98"))
	t.set_color("caret_color", "LineEdit", INK)
	for k in ["checked", "checked_disabled"]:
		t.set_icon(k, "CheckBox", small("tick_on", 20))
		t.set_icon("radio_" + k, "PopupMenu", small("tick_on", 16))
	for k in ["unchecked", "unchecked_disabled"]:
		t.set_icon(k, "CheckBox", small("tick_off", 20))
		t.set_icon("radio_" + k, "PopupMenu", small("tick_off", 16))
	t.set_constant("h_separation", "CheckBox", 8)
	t.set_color("font_disabled_color", "CheckBox", INK_SOFT)
	t.set_icon("arrow", "OptionButton", small("tri_down", 14))
	t.set_constant("arrow_margin", "OptionButton", 8)
	t.set_icon("updown", "SpinBox", Icons.tex("c_updown", 20))
	for k in ["up", "down"]:
		for st in ["", "_hover", "_pressed", "_disabled"]:
			t.set_icon(k + st, "SpinBox", ImageTexture.new())
	var groove := StyleBoxLine.new()
	groove.color = INK
	groove.thickness = 1
	groove.content_margin_top = 4
	groove.content_margin_bottom = 4
	var filled := StyleBoxFlat.new()
	filled.bg_color = Color(SLATE, 0.45)
	filled.set_content_margin_all(3)
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	t.set_icon("grabber", "HSlider", small("knob", 22))
	t.set_icon("grabber_highlight", "HSlider", small("knob", 25))
	t.set_icon("grabber_disabled", "HSlider", small("knob", 22))
	var trough := StyleBoxFlat.new()
	trough.bg_color = PAPER
	trough.border_color = INK
	trough.set_border_width_all(1)
	var wet := StyleBoxFlat.new()
	wet.bg_color = Color(SLATE, 0.55)
	wet.set_border_width_all(1)
	wet.border_color = INK
	t.set_stylebox("background", "ProgressBar", trough)
	t.set_stylebox("fill", "ProgressBar", wet)
	# tabs: paper tabs on an inked panel
	t.set_stylebox("panel", "TabContainer", panel)
	var tab_sel := box("btn", 12, 5)
	var tab_un := box("btn", 12, 5, Color(0.93, 0.93, 0.91))
	tab_sel.content_margin_left = 9
	tab_sel.content_margin_right = 9
	tab_un.content_margin_left = 9
	tab_un.content_margin_right = 9
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_un)
	var tab_h := box("btn", 12, 5, Color(0.9, 0.93, 0.97))
	tab_h.content_margin_left = 9
	tab_h.content_margin_right = 9
	t.set_stylebox("tab_hovered", "TabContainer", tab_h)
	t.set_stylebox("tabbar_background", "TabContainer", StyleBoxEmpty.new())
	t.set_font("font", "TabContainer", font("strong"))
	t.set_font_size("font_size", "TabContainer", 14)
	t.set_color("font_selected_color", "TabContainer", INK)
	t.set_color("font_unselected_color", "TabContainer", INK_SOFT)
	t.set_color("font_hovered_color", "TabContainer", INK)
	t.set_constant("side_margin", "TabContainer", 6)
	# popups and menus
	t.set_stylebox("panel", "PopupMenu", box("panel_single", 14, 8))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", Color.BLACK)
	t.set_stylebox("hover", "PopupMenu", box("btn", 16, 4, Color(0.86, 0.9, 0.96)))
	# scroll bars: a thin inked rule
	var grab := StyleBoxFlat.new()
	grab.bg_color = INK_SOFT
	grab.set_corner_radius_all(3)
	grab.set_content_margin_all(3)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(INK, 0.08)
	track.set_content_margin_all(3)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	t.set_stylebox("scroll", "VScrollBar", track)
	for st in [["grabber", grab], ["grabber_highlight", grab], ["grabber_pressed", grab], ["scroll", track]]:
		t.set_stylebox(st[0], "HScrollBar", st[1])
	var hs := StyleBoxLine.new()
	hs.color = Color(INK, 0.45)
	hs.thickness = 1
	t.set_stylebox("separator", "HSeparator", hs)
	return t


# ------------------------------------------------------------------ text
static func label(text: String, size: int = 17, color: Color = INK, kind: String = "body") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func title(text: String, size: int = 22, color: Color = INK) -> Label:
	# small text is never set in the flowery face
	return label(text, size, color, "title" if size >= 18 else "strong")


static func italic(text: String, size: int = 16, color: Color = INK_SOFT) -> Label:
	return label(text, size, color, "italic")


static func wrap(l: Label, w: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w, 0)
	return l


static func button(text: String, cb: Callable, style: String = "btn", size: int = 16) -> Button:
	Feel.install()
	var b := Button.new()
	Feel.wire_button(b)
	b.text = text
	b.pressed.connect(cb)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", size)
	if style != "btn":
		for st in ["normal", "hover", "pressed", "disabled"]:
			var m: Color = {"normal": Color.WHITE, "hover": Color(1.12, 1.08, 1.04), "pressed": Color(0.85, 0.85, 0.85), "disabled": Color(1, 1, 1, 0.5)}[st]
			var sb := box(style, 16, 8, m)
			sb.content_margin_left = 24
			sb.content_margin_right = 24
			b.add_theme_stylebox_override(st, sb)
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(k, LIGHT)
	return b


static func icon_rect(name: String, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Icons.tex(name, px * 2) if px > 64 and Icons.has(name) and painted_icon(name) == null else icon(name)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.set_meta("icon", ICON_NOW.get(name, name))      # ui/tips.gd says what it means
	return r


static func row(children: Array, sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	for c in children:
		h.add_child(c)
	return h


## A thin double ink rule with a tick and diamond at each end.
static func rule() -> Control:
	var r := InkRule.new()
	r.custom_minimum_size = Vector2(0, 9)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


static func divider(h: int = 34) -> Control:
	var r := InkRule.new()
	r.upright = true
	r.custom_minimum_size = Vector2(3, h)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


## The ornamented divider between two plates: a double rule with a spear-head finial at each end.
static func pillar() -> Control:
	var r := Pillar.new()
	r.custom_minimum_size = Vector2(18, 0)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return r


## A section heading: italic capitals on a wash, centred between double ink rules.
static func heading(text: String, size: int = 20, tint: Color = SKY) -> Control:
	var h := Heading.new()
	h.text = text.to_upper()
	h.size_px = maxi(size, 18)
	h.tint = tint
	h.custom_minimum_size = Vector2(0, h.size_px + 16)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h


## The running head of a plate: title of the volume on the left, plate number on the right, a rule beneath.
static func plate_head(left: String, right: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	var h := HBoxContainer.new()
	var l := label(left, 14, INK_SOFT, "italic")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	h.add_child(l)
	h.add_child(label(right, 14, INK_SOFT, "italic"))
	v.add_child(h)
	v.add_child(rule())
	return v


## An italic figure caption.
static func caption(text: String, size: int = 14) -> Label:
	var l := label(text, size, INK_SOFT, "italic")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## A ruled table: hairlines between the rows, a heavier rule under the headings, no cell boxes.
static func table(columns: int, heads: Array = [], h_sep: int = 10) -> GridContainer:
	var g := RuledTable.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", h_sep)
	g.add_theme_constant_override("v_separation", 7)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.headed = not heads.is_empty()
	for t in heads:
		g.add_child(label(String(t).to_upper(), 13, INK_SOFT, "strong"))
	return g


## A measure: an ink outline filled with watercolour.
static func meter(value: float, full: float, tint: Color, size: Vector2 = Vector2(120, 14)) -> Control:
	var c := Meter.new()
	c.share = clampf(value / maxf(full, 0.001), 0.0, 1.0)
	c.tint = tint
	c.custom_minimum_size = size
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


## Prose with a drop capital.
static func dropcap(text: String, size: int = 15) -> Control:
	var c := DropCap.new()
	c.text = text
	c.size_px = size
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## A crest in a laurel wreath with a ribbon below it, as at the head of a nation's plate.
static func crested(t: Texture2D, sz: Vector2, ribbon: Color = RED) -> Control:
	var c := Crested.new()
	c.tint = ribbon
	c.custom_minimum_size = sz
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	var f := figure(t, sz * 0.64)
	f.size = sz * 0.64
	f.position = Vector2(sz.x * 0.18, sz.y * 0.08)
	c.add_child(f)
	return c


class Crested extends Control:
	var tint := Color.WHITE

	func _draw() -> void:
		var ci := get_canvas_item()
		var r := minf(size.x, size.y) * 0.43
		FM.Ink.laurel(ci, Vector2(size.x * 0.5, size.y * 0.44), r)
		FM.Ink.ribbon(ci, Rect2(size.x * 0.22, size.y * 0.8, size.x * 0.56, size.y * 0.11), tint)


class InkRule extends Control:
	var upright := false

	func _draw() -> void:
		var ci := get_canvas_item()
		if upright:
			FM.Ink.line(ci, Vector2(1.5, 3), Vector2(1.5, size.y - 3), Color(FM.INK, 0.6), 1.0, int(position.x))
			FM.Ink.diamond(ci, Vector2(1.5, 2), 2.5)
			FM.Ink.diamond(ci, Vector2(1.5, size.y - 2), 2.5)
			return
		var y := roundf(size.y * 0.5) - 1.0
		FM.Ink.scratch(ci, Vector2(7, y), Vector2(size.x - 7, y), Color(FM.INK, 0.9), 1.2, int(size.x))
		FM.Ink.line(ci, Vector2(10, y + 3), Vector2(size.x - 10, y + 3), Color(FM.INK, 0.45), 0.8, int(size.x) + 3)
		for x in [3.0, size.x - 3.0]:
			FM.Ink.diamond(ci, Vector2(x, y + 1), 3.0)


class Pillar extends Control:
	func _draw() -> void:
		var ci := get_canvas_item()
		var x := size.x * 0.5
		var s := 17.0
		for dx in [-2.5, 2.5]:
			FM.Ink.scratch(ci, Vector2(x + dx, s), Vector2(x + dx, size.y - s), FM.INK, 1.2 if dx < 0 else 0.8, int(dx * 3))
		FM.Ink.finial(ci, Vector2(x, s - 3), Vector2.UP, 14.0)
		FM.Ink.finial(ci, Vector2(x, size.y - s + 3), Vector2.DOWN, 14.0)
		FM.Ink.diamond(ci, Vector2(x, size.y * 0.5), 5.0)


class Heading extends Control:
	var text := ""
	var size_px := 20
	var tint := Color.WHITE

	func _draw() -> void:
		var ci := get_canvas_item()
		var f := FM.font("heading")
		var px := size_px
		while px > 14 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x - 48.0:
			px -= 1
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var mid := roundf(size.y * 0.5)
		var x := (size.x - w) * 0.5
		draw_texture_rect(ArtMap.tex("ui", "wash_%d" % (1 + absi(text.hash()) % 6)), Rect2(x - 26, -3, w + 52, size.y + 6), false, Color(tint, 0.85))
		draw_string(f, Vector2(x, mid + px * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, FM.INK)
		for side in [[13.0, x - 14.0, x - 10.0], [x + w + 14.0, size.x - 13.0, x + w + 10.0]]:
			if side[1] - side[0] < 6.0:
				continue
			FM.Ink.scratch(ci, Vector2(side[0], mid - 2), Vector2(side[1], mid - 2), FM.INK, 1.3, int(side[0]))
			FM.Ink.line(ci, Vector2(side[0], mid + 2), Vector2(side[1], mid + 2), Color(FM.INK, 0.6), 0.8, int(side[0]) + 1)
			FM.Ink.diamond(ci, Vector2(side[2], mid), 3.0)
		FM.Ink.finial(ci, Vector2(8, mid), Vector2.LEFT, 8.0)
		FM.Ink.finial(ci, Vector2(size.x - 8, mid), Vector2.RIGHT, 8.0)


class RuledTable extends GridContainer:
	var headed := false

	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN:
			queue_redraw.call_deferred()

	func _draw() -> void:
		var bottoms: Array = []
		var i := 0
		for c in get_children():
			if not c is Control or not c.visible or c.is_queued_for_deletion():
				continue
			var row := i / columns
			if row >= bottoms.size():
				bottoms.append(0.0)
			bottoms[row] = maxf(bottoms[row], c.position.y + c.size.y)
			i += 1
		var gap := get_theme_constant("v_separation") * 0.5
		for r in bottoms.size():
			var y: float = roundf(bottoms[r] + gap) + 0.5
			var head := headed and r == 0
			FM.Ink.line(get_canvas_item(), Vector2(0, y), Vector2(size.x, y), Color(FM.INK, 0.85 if head else 0.35), 1.2 if head else 0.8, r)


class Meter extends Control:
	var share := 0.0
	var tint := Color.WHITE

	func _draw() -> void:
		var ci := get_canvas_item()
		var r := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		if share > 0.0:
			var f := Rect2(r.position, Vector2(maxf(5.0, r.size.x * share), r.size.y))
			draw_rect(f, Color(tint, 0.45))
			FM.Ink.wash(ci, f, Color(tint, 0.9), int(size.x))
		for l in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.position.x, r.end.y), r.end], [r.position, Vector2(r.position.x, r.end.y)], [Vector2(r.end.x, r.position.y), r.end]]:
			FM.Ink.line(ci, l[0], l[1], FM.INK, 1.0, 3, 0.8)


class DropCap extends Control:
	var text := ""
	var size_px := 15
	var _para: TextParagraph

	func _shape() -> void:
		_para = TextParagraph.new()
		_para.width = maxf(60.0, size.x)
		_para.set_dropcap(text.substr(0, 1), FM.font("title"), size_px * 3, Rect2(0, -3, 6, 0))
		_para.add_string(text.substr(1), FM.font("body"), size_px)
		custom_minimum_size.y = _para.get_size().y + 4

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_ENTER_TREE:
			_shape()
			queue_redraw()

	func _draw() -> void:
		if _para == null or text == "":
			return
		_para.draw_dropcap(get_canvas_item(), Vector2.ZERO, FM.INK)
		_para.draw(get_canvas_item(), Vector2.ZERO, FM.INK)


## A panel that floats over the map.
static func floating(parent: Control, pos: Vector2, sz: Vector2, style: String = "panel", margin: int = 26, content: int = 16) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(style, margin, content))
	pc.position = pos
	pc.size = sz
	parent.add_child(pc)
	return pc


## White paper with a fine fibre, made once.
static func paper() -> Texture2D:
	if not _tex.has("_paper"):
		var noise := FastNoiseLite.new()
		noise.frequency = 0.35
		var broad := FastNoiseLite.new()
		broad.frequency = 0.02
		var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				var k := 1.0 + noise.get_noise_2d(x, y) * 0.035 + broad.get_noise_2d(x, y) * 0.015
				img.set_pixel(x, y, Color(PAPER.r * k, PAPER.g * k, PAPER.b * k))
		_tex["_paper"] = ImageTexture.create_from_image(img)
	return _tex["_paper"]


static func paper_bg(root: Control) -> void:
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS      # art is drawn far below its size
	var bg := TextureRect.new()
	bg.texture = paper()
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)


## A nation's hanging banner: tinted cloth under the gold trim and emblem.
static func banner(col: Color, w: float = 92, crest: Texture2D = null) -> Control:
	var c := Control.new()
	var h := w * 260.0 / 120.0
	c.custom_minimum_size = Vector2(w, h)
	for nm in ["banner_cloth", "banner_trim" if crest == null else "banner_trim_plain"]:
		var r := TextureRect.new()
		r.texture = tex(nm)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.size = Vector2(w, h)
		if nm == "banner_cloth":
			r.modulate = col.darkened(0.35).lerp(Color("#24324a"), 0.2)
		c.add_child(r)
	if crest != null:
		var k := w / 120.0
		var cr := TextureRect.new()
		cr.texture = crest
		cr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cr.position = Vector2(16, 64) * k
		cr.size = Vector2(88, 112) * k
		c.add_child(cr)
	return c


## A painting as a fixed-size picture (cover-cropped), optionally framed in ink.
static func picture(t: Texture2D, sz: Vector2, framed: bool = true) -> Control:
	var holder := PanelContainer.new()
	holder.custom_minimum_size = sz
	holder.add_theme_stylebox_override("panel", box("panel_single", 10, 4) if framed else StyleBoxEmpty.new())
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.clip_contents = true
	r.custom_minimum_size = sz - Vector2(8, 8)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(r)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	return holder


## A cut-out figure (portrait, crest, unit) at a given size, kept in proportion.
static func figure(t: Texture2D, sz: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = sz
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	return r


static func roman(n: int) -> String:
	var vals := [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
	var out := ""
	for v in vals:
		while n >= v[0]:
			out += v[1]
			n -= v[0]
	return out


static func thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
