## A card face: watercolour picture, title plaque, text and cost seal on a sheet with a double rule. What kind it is shows
## in the shape of the picture window (ui/card_shape.gd) and the colour of the border.
class_name FMCard
extends Control

signal pressed
signal drag_started

const Feel := preload("res://ui/feel.gd")
const BASE := Vector2(320, 460)      # card size; it draws at `scale_k`
const Ink := preload("res://ui/ink.gd")
const Shape := preload("res://ui/card_shape.gd")
## frame name -> [kind shown on the card, wash colour]
const KINDS := {"card_land": ["Land", "6e7d45"], "card_court": ["Court", "3f5f86"], "card_sig": ["Treaty", "c8972f"],
	"card_intrigue": ["Intrigue", "72589a"], "card_issue": ["Issue", "b4453a"], "card_law": ["Law", "8a6a3c"],
	"card_war": ["War", "8c4a2f"], "card_rite": ["Rite", "4b7f86"]}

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
var draggable := false
var key := ""                     # the card's id, so that the hand knows it again after a rebuild
var why := ""                     # why it can't be paid for: shown dimmed, the cost in red
var _down_at = null
var grab := Vector2.ZERO         # where on the card the pointer last pressed
var _lines: Control
var _cost_label: Label
# motion, driven by FMHand: the drawn transform chases the slot on springs
var s_pos := Vector2.ZERO
var v_pos := Vector2.ZERO
var s_rot := 0.0
var v_rot := 0.0
var s_scale := 1.0
var v_scale := 0.0
var wob := 0.0                    # the little shudder of a touch
var v_wob := 0.0
var lift := 0.0                   # how far off the table: the shadow drops and spreads
var wait := 0.0                   # seconds before it leaves the draw pile
var flip := -1.0                  # turning over: seconds gone, -1 when done
var shake := -1.0                 # refused: seconds gone, -1 when still
var back: Control


## Carry the motion over from the node this one replaces.
func take_motion(o: FMCard) -> void:
	for p in ["s_pos", "v_pos", "s_rot", "v_rot", "s_scale", "v_scale", "wob", "v_wob", "lift", "wait", "flip", "shake"]:
		set(p, o.get(p))


## The back of a card, as on the draw pile.
static func card_back(sz: Vector2) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = sz
	c.draw.connect(func():
		var ci := c.get_canvas_item()
		var r := Rect2(Vector2.ZERO, sz)
		c.draw_rect(r, FM.LIGHT)
		Ink.wash(ci, r.grow(-6.0), Color(FM.SLATE, 0.4), 11)
		var pts := [r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)]
		for i in 4:
			Ink.line(ci, pts[i], pts[(i + 1) % 4], FM.INK, 1.5, i)
		Ink.corners(ci, r.grow(-3.0), sz.x * 0.12)
		c.draw_circle(sz * 0.5, sz.x * 0.2, FM.LIGHT)
		c.draw_arc(sz * 0.5, sz.x * 0.2, 0.0, TAU, 32, FM.INK, 1.4, true)
		Ink.diamond(ci, sz * 0.5, sz.x * 0.09))
	return c


func show_back(on: bool) -> void:
	if on and back == null:
		back = card_back(size)
		add_child(back)
	if back != null:
		back.visible = on
	face.visible = not on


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
	var lay := Shape.layout(frame)
	var paper := Control.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.size = BASE * k
	paper.draw.connect(_draw_paper.bind(paper))
	face.add_child(paper)
	var p := Control.new()
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = BASE * k
	p.draw.connect(_draw_picture.bind(p))
	face.add_child(p)
	var lines := Control.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.size = BASE * k
	lines.draw.connect(_draw_lines.bind(lines))
	face.add_child(lines)
	_lines = lines
	var name_w: float = lay["name_w"]
	var px := int(27 * k)
	while px > 9 and FM.font("title" if px >= 15 else "strong").get_string_size(title_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > name_w * k:
		px -= 1
	var tl := FM.label(title_text.to_upper(), px, FM.INK, "title" if px >= 15 else "strong")
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tl.clip_text = true      # before the size, or a long name stretches the label past the card
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tl.position = Vector2(160.0 - name_w * 0.5 - 4.0, float(lay["title"])) * k
	tl.size = Vector2(name_w + 8.0, 44) * k
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(tl)
	var box: Rect2 = lay["body"]
	var body_px := maxi(int(25 * k), 9)
	while body_px > maxi(int(20 * k), 9) and not _body_fits(body_px, box.size * k):
		body_px -= 1
	var bl := FM.label(body_text, body_px, FM.INK)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_constant_override("line_spacing", -3)
	bl.position = box.position * k
	bl.size = box.size * k
	bl.clip_text = true
	bl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bl.max_lines_visible = 5
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(bl)
	if cost >= 0:
		var cl := FM.title(str(cost), int(32 * k), FM.LIGHT)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cl.size = Vector2(60, 60) * k
		cl.position = Vector2(12, 12) * k
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(cl)
		_cost_label = cl
	back = null
	_restyle()


## Whether the body text, wrapped at this size, stays within five lines and its box.
func _body_fits(px: int, box: Vector2) -> bool:
	var f := FM.font("body")
	var h := f.get_multiline_string_size(body_text, HORIZONTAL_ALIGNMENT_CENTER, box.x, px).y
	var lines := roundi(h / f.get_height(px))
	return lines <= 5 and h - 3.0 * (lines - 1) <= box.y


func _colour() -> Color:
	var kind: Array = KINDS.get(frame, KINDS["card_court"])
	return Color(String(kind[1]))


## The sheet, the coloured border between its two rules, the mat round the window and the wash under the name.
func _draw_paper(c: Control) -> void:
	var k := scale_k
	var ci := c.get_canvas_item()
	var g := Shape.of(frame, k)
	var col := _colour()
	Ink.fill(ci, g["outer"], col.lerp(FM.LIGHT, 0.0 if frame == "card_issue" else 0.42))
	Ink.fill(ci, g["inner"], FM.LIGHT.lerp(col, 0.07) if frame == "card_issue" else FM.LIGHT)
	if frame != "card_land":
		c.draw_rect(Rect2(Shape.MAT.position * k, Shape.MAT.size * k), FM.LIGHT.lerp(col, 0.36))
	Ink.wash(ci, Rect2(Vector2(22, 220) * k, Vector2(276, 48) * k), Color(col, 0.36), title_text.hash())


## The painting, cropped to cover and cut to the shape of the window.
func _draw_picture(c: Control) -> void:
	if pic == null:
		return
	var g := Shape.of(frame, scale_k)
	var pts: PackedVector2Array = g["window"]
	var r: Rect2 = g["window_uv"]
	var ts := pic.get_size()
	var zoom := maxf(r.size.x / ts.x, r.size.y / ts.y)
	var from := r.get_center() - ts * zoom * 0.5
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append((p - from) / (ts * zoom))
	c.draw_colored_polygon(pts, Color.WHITE, uvs, pic)


func _draw_lines(c: Control) -> void:
	var k := scale_k
	var ci := c.get_canvas_item()
	var g := Shape.of(frame, k)
	var kind: Array = KINDS.get(frame, KINDS["card_court"])
	var col := _colour()
	Ink.poly(ci, g["outer_pen"], FM.INK, 1.6)
	Ink.poly(ci, g["inner_pen"], Color(FM.INK, 0.8), 0.9)
	if frame != "card_land":
		c.draw_rect(Rect2(Shape.MAT.position * k, Shape.MAT.size * k), Color(FM.INK, 0.55), false, 0.8, true)
	Ink.poly(ci, g["window_pen"], FM.INK, 1.2)
	Ink.corners(ci, Rect2(Vector2(2, 2) * k, Vector2(316, 456) * k), 22.0 * k)
	var lay := Shape.layout(frame)
	var rule: float = lay["rule"]
	var tag_y: float = lay["tag"]
	Ink.line(ci, Vector2(52, rule) * k, Vector2(268, rule) * k, Color(FM.INK, 0.6), 1.0, int(rule))
	Ink.diamond(ci, Vector2(46, rule) * k, 5.0 * k)
	Ink.diamond(ci, Vector2(274, rule) * k, 5.0 * k)
	var f := FM.font("italic")
	var tag := int(maxf(8.0, 20.0 * k))
	var w := f.get_string_size(String(kind[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, tag).x
	for side in [-1.0, 1.0]:
		var near: float = c.size.x * 0.5 + side * (w * 0.5 + 6.0)
		var far: float = near + side * 34.0 * k
		Ink.line(ci, Vector2(near, tag_y * k), Vector2(far, tag_y * k), Color(FM.INK, 0.55), 1.0, int(side) + 7)
		Ink.diamond(ci, Vector2(far + side * 5.0 * k, tag_y * k), 4.0 * k, col)
	c.draw_string(f, Vector2((c.size.x - w) * 0.5, tag_y * k + tag * 0.34), String(kind[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, tag, FM.INK_SOFT)
	if cost >= 0:      # the wax cost seal
		var at := Vector2(42, 42) * k
		var poor := why != "" and not disabled
		var wax := 40.0 * k
		c.draw_texture_rect(ArtMap.tex("ui", "seal_dear" if poor else "seal"), Rect2(at - Vector2(wax, wax), Vector2(wax, wax) * 2.0), false)


func _restyle() -> void:
	if face == null:
		return
	face.position.y = 0.0 if in_fan else -26.0 * scale_k if selected else (-10.0 * scale_k if _hover and not disabled else 0.0)
	queue_redraw()
	var poor := why != "" and not disabled
	modulate = Color(0.8, 0.8, 0.83) if disabled else Color(0.76, 0.75, 0.76) if poor else Color.WHITE
	if _cost_label != null:
		_cost_label.add_theme_color_override("font_color", FM.RED if poor else FM.LIGHT)
		_lines.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_hover = true
		_restyle()
		_lift_loose(true)
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hover = false
		_restyle()
		_lift_loose(false)


## A card outside the hand (a pile spread out, an offer) grows a little under the pointer.
func _lift_loose(on: bool) -> void:
	if in_fan or mouse_filter == Control.MOUSE_FILTER_IGNORE or (on and disabled):
		return
	var still := Feel.reduced()
	var st := {"s": offset_transform_scale.x if offset_transform_enabled else 1.0, "v": 0.0}
	var goal := 1.04 if on and not still else 1.0
	if on:
		Feel.Sfx.play("card_hover")
	Feel.runner().add("c%d" % get_instance_id(), self, func(dt: float) -> bool:
		var r := Feel.spring(st["s"], st["v"], goal, 28.0, 0.5, dt)
		st["s"] = r[0]
		st["v"] = r[1]
		var done: bool = still or (absf(st["s"] - goal) < 0.001 and absf(st["v"]) < 0.02)
		var s: float = goal if done else st["s"]
		offset_transform_enabled = absf(s - 1.0) > 0.0005
		offset_transform_visual_only = true
		offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		offset_transform_scale = Vector2(s, s)
		return done)


## In the hand, a try that can't work gets a shake and the reason.
func _refused(reason: String) -> void:
	if in_fan and get_parent() != null and get_parent().has_method("refuse"):
		get_parent().refuse(self, reason)


func _gui_input(ev: InputEvent) -> void:
	if disabled:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
			_refused("You have ended your turn.")
		return
	# a press released in place is a click; FMHand turns a press that moves away into a drag
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_down_at = ev.global_position
			grab = ev.position
		elif _down_at != null:
			_down_at = null
			if why != "":
				_refused(why)
			elif in_fan:
				Feel.Sfx.play("card_pick")
			pressed.emit()
		accept_event()


## The shadow under a lifted card; the chosen card gets a blue wash and a heavier line around it. Both follow the
## card's outline, stretched about its middle so that nothing is built anew while the card moves.
func _draw() -> void:
	if face == null:
		return
	var g := Shape.of(frame, scale_k)
	var sheet := BASE * scale_k
	var ci := get_canvas_item()
	if lift > 0.01:
		var drop := Vector2(4.0 + 6.0 * lift, 6.0 + 30.0 * lift) * scale_k * 1.4
		for i in 4:
			var spread := (float(i) - 1.0) * (2.0 + 9.0 * lift) * scale_k
			_stretch(spread, drop, sheet)
			Ink.fill(ci, g["outer"], Color(FM.INK, 0.11 * minf(1.0, lift * 2.0) * (1.0 - lift * 0.35)))
	if selected and face.visible:
		_stretch(5.0, face.position, sheet)
		Ink.fill(ci, g["outer"], Color(FM.SKY, 0.85))
		Ink.poly(ci, g["outer_pen"], FM.SLATE, 2.5)
	draw_set_transform(Vector2.ZERO)


func _stretch(by: float, moved: Vector2, sheet: Vector2) -> void:
	var s := Vector2.ONE + Vector2.ONE * (by * 2.0) / sheet
	draw_set_transform(moved + sheet * 0.5 * (Vector2.ONE - s), 0.0, s)
