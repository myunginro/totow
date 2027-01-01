## A V6.6 card in the hand. The same sheet and motion as FMCard, but written from the top: price, name and the one-line
## effect come first, so that they are read while the card rests; the picture hangs below the edge until it is raised.
extends FMCard

signal basic_asked               # turn it face down: a Basic Order
signal keep_asked                # hold it for next round

const REST := 214.0              # card units of a resting card that carry words: what the hand must show
const HUES := {"Industry": "8e502b", "People": "5c6a35", "Links": "2b5b56", "War": "8c2f27", "State": "6f344a", "Discovery": "534274"}
const ICONS := {"works": "works", "gold": "gold", "Grain": "grain", "Materiel": "steel", "Fuel": "fuel", "Luxuries": "lux",
	"Machines": "engineer", "Arms": "guns", "veil": "veil"}

var kind_word := ""
var kept := false
var price := {}
var _tools: Control              # the two small buttons of a raised card
var _basic_btn: Button
var _keep_btn: Button


## d: e.cards.data_for(p, card).
func fill(card: String, d: Dictionary, k: float) -> void:
	key = card
	title_text = str(d.get("name", card.substr(2)))
	family = str(d.get("family", ""))
	kind_word = str(d.get("kind", ""))
	body_text = str(d.get("effect", d.get("text", "")))
	price = d.get("price", {})
	var art: PackedStringArray = str(d.get("art", "")).split("/")
	if art.size() == 2:
		pic = ArtMap.tex(art[0], art[1])
	frame = "card_court"
	cost = -1
	scale_k = k
	build()


func build() -> void:
	for ch in get_children():
		ch.queue_free()
	var k := scale_k
	custom_minimum_size = BASE * k
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	face = Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size = size
	add_child(face)
	var sheet := Control.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sheet.size = size
	sheet.draw.connect(_draw_sheet.bind(sheet))
	face.add_child(sheet)
	var px := maxi(11, roundi(31.0 * k))
	while px > 10 and FM.font("strong").get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 292.0 * k:
		px -= 1
	var name_l := FM.label(title_text, px, FM.INK, "strong")
	name_l.name = "Name"
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.position = Vector2(14, 58) * k
	name_l.size = Vector2(292, 44) * k
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(name_l)
	# the effect in the largest size that keeps it inside the part that shows
	var epx := maxi(10, roundi(27.0 * k))
	var font := FM.font("body")
	var wide := 292.0 * k
	var high := 106.0 * k
	while epx > 10 and font.get_multiline_string_size(body_text, HORIZONTAL_ALIGNMENT_CENTER, wide, epx).y > high:
		epx -= 1
	var eff := FM.label(body_text, epx, FM.INK)
	eff.name = "Effect"
	eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eff.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eff.add_theme_constant_override("line_spacing", -2)
	eff.clip_text = true
	eff.position = Vector2(14, 104) * k
	eff.size = Vector2(292.0, 110.0) * k
	eff.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(eff)
	_tools = Control.new()
	_tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tools.position = Vector2(14, 390) * k
	_tools.size = Vector2(292, 54) * k
	_tools.visible = false
	face.add_child(_tools)
	_basic_btn = _tool("Basic Order", 0.0, 176.0, func(): basic_asked.emit())
	_basic_btn.name = "Basic"
	_keep_btn = _tool("Keep", 182.0, 110.0, func(): keep_asked.emit())
	_keep_btn.name = "Keep"
	_price_spots()
	back = null
	_restyle()


func _tool(text: String, x: float, w: float, run: Callable) -> Button:
	var b := FM.button(text, run, "btn", maxi(11, roundi(24.0 * scale_k)))
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(x, 0) * scale_k
	b.size = Vector2(w, 54) * scale_k
	for st in ["normal", "hover", "pressed", "disabled"]:
		var box: StyleBox = b.get_theme_stylebox(st)
		if box != null:
			box = box.duplicate()
			box.content_margin_top = 1.0
			box.content_margin_bottom = 1.0
			box.content_margin_left = 3.0
			box.content_margin_right = 3.0
			b.add_theme_stylebox_override(st, box)
	_tools.add_child(b)
	return b


func set_kept(on: bool) -> void:
	kept = on
	_keep_btn.text = "Kept ✓" if on else "Keep"
	_keep_btn.tooltip_text = "Keep\nThis card stays for next round. Only one." if not on else "Kept\nClick to let it go."
	face.get_child(0).queue_redraw()


func _draw_sheet(c: Control) -> void:
	var k := scale_k
	var col := Color(HUES.get(family, "3f5f86"))
	var all := Rect2(Vector2.ZERO, c.size)
	c.draw_rect(all, FM.LIGHT)
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(c.size.x, 54.0 * k)), col.lerp(FM.LIGHT, 0.7))
	if pic != null:
		var into := Rect2(Vector2(14, 220) * k, Vector2(292, 134) * k)
		var ts := pic.get_size()
		var zoom := maxf(into.size.x / ts.x, into.size.y / ts.y)
		var cut := into.size / zoom
		c.draw_texture_rect_region(pic, into, Rect2((ts - cut) * 0.5, cut))
		c.draw_rect(into, Color(FM.INK, 0.6), false, 1.0, true)
	c.draw_rect(all.grow(-1.0), FM.INK, false, maxf(1.5, 3.0 * k), true)
	c.draw_rect(all.grow(-7.0 * k), col, false, maxf(1.0, 2.0 * k), true)
	_draw_cost(c)
	var f := FM.font("italic")
	var tag := maxi(10, roundi(23.0 * k))
	var said := "%s · %s" % [family, kind_word] if family != "" else kind_word
	c.draw_string(f, Vector2(0, 380.0 * k), said, HORIZONTAL_ALIGNMENT_CENTER, c.size.x, tag, FM.INK_SOFT)
	if kept:
		var at := Vector2(290, 27) * k
		c.draw_circle(at, 24.0 * k, FM.RED)
		c.draw_texture_rect(FM.icon("keep"), Rect2(at - Vector2.ONE * 18.0 * k, Vector2.ONE * 36.0 * k), false)


## Over each painted price icon, an empty control that says which it is: ui/tips.gd explains it on hover. The mouse
## passes through to the card, and the hand finds its card by where the pointer is, so raising and dragging are as before.
func _price_spots() -> void:
	var k := scale_k
	var font := FM.font("strong")
	var px := maxi(11, roundi(29.0 * k))
	var x := 16.0 * k
	for good in price:
		if ICONS.has(good):
			var spot := Control.new()
			spot.name = "Price " + String(good)
			spot.position = Vector2(x, 10.0 * k)
			spot.size = Vector2.ONE * 34.0 * k
			spot.mouse_filter = Control.MOUSE_FILTER_PASS
			spot.set_meta("icon", {"Machines": "good_machines", "Arms": "good_arms"}.get(good, ICONS[good]))
			face.add_child(spot)
			x += 36.0 * k
		x += font.get_string_size(str(int(price[good])), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 12.0 * k


## Price across the top: an icon and a number for each good, in that order, as everywhere else.
func _draw_cost(c: Control) -> void:
	var k := scale_k
	var font := FM.font("strong")
	var px := maxi(11, roundi(29.0 * k))
	var x := 16.0 * k
	var y := 10.0 * k
	var side := 34.0 * k
	if price.is_empty():
		c.draw_string(FM.font("italic"), Vector2(x, y + side * 0.78), "Free", HORIZONTAL_ALIGNMENT_LEFT, -1, px, FM.INK)
		return
	for good in price:
		if ICONS.has(good):
			c.draw_texture_rect(FM.icon(ICONS[good]), Rect2(x, y, side, side), false)
			x += side + 2.0 * k
		var n := str(int(price[good]))
		c.draw_string(font, Vector2(x, y + side * 0.8), n, HORIZONTAL_ALIGNMENT_LEFT, -1, px, FM.RED if why != "" else FM.INK)
		x += font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 12.0 * k


func _process(_delta: float) -> void:
	if _tools == null:
		return
	var p := get_parent()
	var up: bool = not disabled and in_fan and p is FMHand and (p as FMHand).hovered == self and not get_meta("flying", false)
	if _tools.visible != up:
		_tools.visible = up


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT:
		if ev.pressed and not disabled:
			basic_asked.emit()
		accept_event()
		return
	super(ev)
