## Placeholder look: a parchment-and-brass theme built in code, plus small widget helpers used by every screen.
class_name UIKit
extends RefCounted

const INK := Color("#2b2118")
const PARCH := Color("#efe3c8")
const PARCH_DARK := Color("#d9c7a0")
const BRASS := Color("#b08d3c")
const MAHOGANY := Color("#4a2a1c")
const NIGHT := Color("#1b2733")


static func theme() -> Theme:
	return FM.theme()


static func old_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 16
	var panel := StyleBoxFlat.new()
	panel.bg_color = PARCH
	panel.border_color = BRASS
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(6)
	panel.set_content_margin_all(10)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var b := StyleBoxFlat.new()
		b.bg_color = {"normal": MAHOGANY, "hover": MAHOGANY.lightened(0.15), "pressed": BRASS.darkened(0.2), "disabled": Color("#7a6a5a"), "focus": MAHOGANY}[state]
		b.border_color = BRASS
		b.set_border_width_all(2)
		b.set_corner_radius_all(4)
		b.set_content_margin_all(6)
		b.content_margin_left = 12
		b.content_margin_right = 12
		t.set_stylebox(state, "Button", b)
		t.set_stylebox(state, "OptionButton", b)
	t.set_color("font_color", "Button", PARCH)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_color", "OptionButton", PARCH)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "CheckBox", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_color", "SpinBox", INK)
	var le := StyleBoxFlat.new()
	le.bg_color = Color("#fbf5e6")
	le.border_color = BRASS
	le.set_border_width_all(1)
	le.set_content_margin_all(4)
	t.set_stylebox("normal", "LineEdit", le)
	var tab := StyleBoxFlat.new()
	tab.bg_color = PARCH_DARK
	tab.set_content_margin_all(6)
	t.set_stylebox("tab_unselected", "TabContainer", tab)
	var tabs := tab.duplicate()
	tabs.bg_color = PARCH
	t.set_stylebox("tab_selected", "TabContainer", tabs)
	t.set_stylebox("panel", "TabContainer", panel)
	t.set_color("font_selected_color", "TabContainer", INK)
	t.set_color("font_unselected_color", "TabContainer", INK.lightened(0.3))
	return t


static func label(text: String, size: int = 16, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, cb: Callable, min_w: int = 0) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	if min_w > 0:
		b.custom_minimum_size = Vector2(min_w, 0)
	return b


static func option(items: Array, selected: int, cb: Callable) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(str(it))
	o.select(selected)
	o.item_selected.connect(cb)
	return o


static func slider(min_v: float, max_v: float, step: float, value: float, cb: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(200, 0)
	s.value_changed.connect(cb)
	return s


static func row(children: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	for c in children:
		h.add_child(c)
	return h


static func backdrop(root: Control) -> void:
	FM.paper_bg(root)


static func old_backdrop(root: Control) -> void:
	var bg := ColorRect.new()
	bg.color = NIGHT
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var glow := ColorRect.new()
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment(){ vec2 uv = UV; vec3 dusk = mix(vec3(0.95,0.55,0.30), vec3(0.10,0.14,0.22), smoothstep(0.0, 0.75, uv.y)); vec3 violet = vec3(0.45,0.30,0.65) * smoothstep(0.35, 0.0, distance(uv, vec2(0.78, 0.22))) * 0.6; COLOR = vec4(dusk + violet, 1.0); }"
	mat.shader = sh
	glow.material = mat
	root.add_child(glow)
