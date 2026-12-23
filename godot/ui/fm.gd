## Field-manual look: paper, ink, watercolour. Fonts (IM Fell English, OFL), inked frames and emblems drawn by
## tools/gen_fm_ui.py into ui/fm/. Theme plus small builders used by the game screen.
class_name FM
extends RefCounted

const INK := Color("#2b2418")
const INK_SOFT := Color("#5a4c3a")
const PAPER := Color("#eee6d3")
const SLATE := Color("#3f4a57")
const RED := Color("#a8463c")
const GOLD := Color("#b8902f")
const GREEN := Color("#4f6b3a")
const LIGHT := Color("#f3ecdc")

static var _tex := {}
static var _fonts := {}


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var path := "res://ui/fm/%s.png" % name
		_tex[name] = load(path) if ResourceLoader.exists(path) else null
	return _tex[name]


static func icon(name: String) -> Texture2D:
	return tex("i_" + name)


static func font(kind: String = "body") -> Font:
	if not _fonts.has(kind):
		var f: String = {"title": "IMFeENsc28P", "italic": "IMFeENit28P"}.get(kind, "IMFeENrm28P")
		var path := "res://ui/fm/fonts/%s.ttf" % f
		_fonts[kind] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[kind]


static func box(name: String, margin: int, content: int = -1, modulate := Color.WHITE) -> StyleBoxTexture:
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
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 17
	var panel := box("panel", 26, 18)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PopupPanel", panel)
	t.set_stylebox("panel", "AcceptDialog", panel)
	t.set_stylebox("panel", "TooltipPanel", box("panel_single", 14, 10))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font("font", "TooltipLabel", font("italic"))
	t.set_font_size("font_size", "TooltipLabel", 16)
	for cls in ["Button", "OptionButton"]:
		var b := box("btn", 16, 8)
		b.content_margin_left = 16
		b.content_margin_right = 16
		t.set_stylebox("normal", cls, b)
		t.set_stylebox("hover", cls, box("btn", 16, 8, Color(1.04, 0.98, 0.86)))
		t.set_stylebox("pressed", cls, box("btn", 16, 8, Color(0.86, 0.8, 0.7)))
		t.set_stylebox("disabled", cls, box("btn", 16, 8, Color(1, 1, 1, 0.5)))
		t.set_stylebox("focus", cls, StyleBoxEmpty.new())
		t.set_color("font_color", cls, INK)
		t.set_color("font_hover_color", cls, Color.BLACK)
		t.set_color("font_pressed_color", cls, INK)
		t.set_color("font_disabled_color", cls, INK_SOFT.lerp(PAPER, 0.4))
		t.set_font("font", cls, font("title"))
		t.set_font_size("font_size", cls, 17)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "CheckBox", INK)
	t.set_color("font_hover_color", "CheckBox", Color.BLACK)
	t.set_color("font_pressed_color", "CheckBox", INK)
	t.set_color("font_hover_pressed_color", "CheckBox", INK)
	t.set_font("font", "CheckBox", font("italic"))
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(st, "CheckBox", StyleBoxEmpty.new())
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font("normal_font", "RichTextLabel", font("body"))
	t.set_font("italics_font", "RichTextLabel", font("italic"))
	t.set_color("font_color", "LineEdit", INK)
	t.set_stylebox("normal", "LineEdit", box("panel_single", 14, 6))
	# tabs: paper tabs on an inked panel
	t.set_stylebox("panel", "TabContainer", panel)
	var tab_sel := box("btn", 12, 5)
	var tab_un := box("btn", 12, 5, Color(0.84, 0.8, 0.72))
	tab_sel.content_margin_left = 9
	tab_sel.content_margin_right = 9
	tab_un.content_margin_left = 9
	tab_un.content_margin_right = 9
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_un)
	var tab_h := box("btn", 12, 5, Color(0.95, 0.92, 0.84))
	tab_h.content_margin_left = 9
	tab_h.content_margin_right = 9
	t.set_stylebox("tab_hovered", "TabContainer", tab_h)
	t.set_stylebox("tabbar_background", "TabContainer", StyleBoxEmpty.new())
	t.set_font("font", "TabContainer", font("title"))
	t.set_font_size("font_size", "TabContainer", 14)
	t.set_color("font_selected_color", "TabContainer", INK)
	t.set_color("font_unselected_color", "TabContainer", INK_SOFT)
	t.set_color("font_hovered_color", "TabContainer", INK)
	t.set_constant("side_margin", "TabContainer", 6)
	# popups and menus
	t.set_stylebox("panel", "PopupMenu", box("panel_single", 14, 8))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", Color.BLACK)
	t.set_stylebox("hover", "PopupMenu", box("btn", 16, 4, Color(0.95, 0.9, 0.8)))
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
	return label(text, size, color, "title")


static func italic(text: String, size: int = 16, color: Color = INK_SOFT) -> Label:
	return label(text, size, color, "italic")


static func wrap(l: Label, w: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w, 0)
	return l


static func button(text: String, cb: Callable, style: String = "btn", size: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	b.add_theme_font_size_override("font_size", size)
	if style != "btn":
		for st in ["normal", "hover", "pressed", "disabled"]:
			var m: Color = {"normal": Color.WHITE, "hover": Color(1.12, 1.08, 1.04), "pressed": Color(0.85, 0.85, 0.85), "disabled": Color(1, 1, 1, 0.5)}[st]
			var sb := box(style, 16, 8, m)
			sb.content_margin_left = 18
			sb.content_margin_right = 18
			b.add_theme_stylebox_override(st, sb)
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(k, LIGHT)
	return b


static func icon_rect(name: String, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	return r


static func row(children: Array, sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	for c in children:
		h.add_child(c)
	return h


static func rule() -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex("rule")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(0, 6)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


static func divider(h: int = 34) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex("divider")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(3, h)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


## A panel that floats over the map: the inked paper frame with a soft drop shadow under it.
static func floating(parent: Control, pos: Vector2, sz: Vector2, style: String = "panel", margin: int = 26, content: int = 16) -> PanelContainer:
	var sh := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.shadow_color = Color(0.12, 0.09, 0.05, 0.38)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(3, 6)
	sb.set_corner_radius_all(10)
	sh.add_theme_stylebox_override("panel", sb)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.position = pos + Vector2(6, 6)
	sh.size = sz - Vector2(12, 12)
	parent.add_child(sh)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(style, margin, content))
	pc.position = pos
	pc.size = sz
	pc.set_meta("shadow", sh)
	pc.visibility_changed.connect(func(): sh.visible = pc.visible)
	pc.item_rect_changed.connect(func():
		sh.position = pc.position + Vector2(6, 6)
		sh.size = pc.size - Vector2(12, 12))
	parent.add_child(pc)
	return pc


static func paper_bg(root: Control) -> void:
	var bg := TextureRect.new()
	bg.texture = tex("paper")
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
