## A card face as on the design sheet: crowned frame, watercolour picture, title plaque, italic text, cost seal.
class_name FMCard
extends Control

signal pressed

const BASE := Vector2(320, 460)      # frame art size; the card draws at `scale_k`
const WIN := Rect2(22, 52, 276, 200)

var title_text := ""
var body_text := ""
var pic: Texture2D
var frame := "card_court"
var cost := -1
var selected := false
var disabled := false
var scale_k := 0.5
var _hover := false
var face: Control
var in_fan := false


static func make(t: String, body: String, picture: Texture2D, frame_name: String, cost_v: int, k: float = 0.5) -> FMCard:
	var c := FMCard.new()
	c.title_text = t
	c.body_text = body
	c.pic = picture
	c.frame = frame_name
	c.cost = cost_v
	c.scale_k = k
	c.build()
	return c


func build() -> void:
	for ch in get_children():
		ch.queue_free()
	custom_minimum_size = BASE * scale_k
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	face = Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size = custom_minimum_size
	add_child(face)
	var k := scale_k
	var p := TextureRect.new()
	p.texture = pic
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p.position = WIN.position * k
	p.size = WIN.size * k
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(p)
	var f := TextureRect.new()
	f.texture = FM.tex(frame)
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_SCALE
	f.size = BASE * k
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(f)
	var tl := FM.title(title_text.to_upper(), int(26 * k * 1.0), FM.INK)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tl.position = Vector2(30, 262) * k
	tl.size = Vector2(260, 42) * k
	tl.clip_text = true
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if title_text.length() > 16:
		tl.add_theme_font_size_override("font_size", int(21 * k))
	face.add_child(tl)
	var bl := FM.italic(body_text, int(25 * k), FM.INK)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.position = Vector2(26, 312) * k
	bl.size = Vector2(268, 128) * k
	bl.clip_text = true
	bl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bl.max_lines_visible = 4
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(bl)
	if cost >= 0:
		var seal := TextureRect.new()
		seal.texture = FM.icon("energy")
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.size = Vector2(64, 64) * k
		seal.position = Vector2(12, 34) * k
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(seal)
		var cl := FM.title(str(cost), int(30 * k), FM.LIGHT)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cl.size = seal.size
		cl.position = seal.position + Vector2(0, -1)
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(cl)
	_restyle()


func _restyle() -> void:
	if face == null:
		return
	face.position.y = 0.0 if in_fan else -26.0 * scale_k if selected else (-10.0 * scale_k if _hover and not disabled else 0.0)
	queue_redraw()
	modulate = Color(1, 1, 1, 0.55) if disabled else (Color(1.06, 1.03, 0.96) if selected else Color.WHITE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_hover = true
		_restyle()
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hover = false
		_restyle()


func _gui_input(ev: InputEvent) -> void:
	if disabled:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()


func _draw() -> void:
	if selected:
		var r := Rect2(Vector2(4, 28 - 26) * scale_k, (BASE - Vector2(8, 32)) * scale_k)
		draw_rect(r.grow(4), Color(FM.GOLD, 0.35), true)
