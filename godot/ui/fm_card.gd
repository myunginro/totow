## A card face as on the design sheet: crowned frame, watercolour picture, title plaque, italic text, cost seal.
class_name FMCard
extends Control

signal pressed
signal drag_started

const Feel := preload("res://ui/feel.gd")
const BASE := Vector2(320, 460)      # card size; it draws at `scale_k`
const WIN := Rect2(22, 22, 276, 194)
const Ink := preload("res://ui/ink.gd")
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
	var paper := Control.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.size = BASE * k
	paper.draw.connect(_draw_paper.bind(paper))
	face.add_child(paper)
	var p := TextureRect.new()
	p.texture = pic
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p.clip_contents = true
	p.position = WIN.position * k
	p.size = WIN.size * k
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(p)
	var lines := Control.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.size = BASE * k
	lines.draw.connect(_draw_lines.bind(lines))
	face.add_child(lines)
	_lines = lines
	var px := int(27 * k)
	while px > 9 and FM.font("title" if px >= 15 else "strong").get_string_size(title_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 270.0 * k:
		px -= 1
	var tl := FM.label(title_text.to_upper(), px, FM.INK, "title" if px >= 15 else "strong")
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tl.clip_text = true      # before the size, or a long name stretches the label past the card
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tl.position = Vector2(18, 222) * k
	tl.size = Vector2(284, 44) * k
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(tl)
	var bl := FM.label(body_text, maxi(int(25 * k), 9), FM.INK)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_constant_override("line_spacing", -3)
	bl.position = Vector2(20, 275) * k
	bl.size = Vector2(280, 156) * k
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


func _draw_paper(c: Control) -> void:
	var k := scale_k
	var kind: Array = KINDS.get(frame, KINDS["card_court"])
	c.draw_rect(Rect2(Vector2.ZERO, c.size), FM.LIGHT)
	Ink.wash(c.get_canvas_item(), Rect2(Vector2(22, 220) * k, Vector2(276, 48) * k), Color(Color(String(kind[1])), 0.34), title_text.hash())


func _draw_lines(c: Control) -> void:
	var k := scale_k
	var ci := c.get_canvas_item()
	var kind: Array = KINDS.get(frame, KINDS["card_court"])
	var outer := Rect2(Vector2.ONE * 1.5, c.size - Vector2(3, 3))
	for set_ in [[outer, 1.5, 0], [outer.grow(-9.0 * k), 0.8, 8], [Rect2(WIN.position * k, WIN.size * k), 1.0, 20]]:
		var r: Rect2 = set_[0]
		var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			Ink.line(ci, pts[i], pts[(i + 1) % 4], FM.INK, set_[1], int(set_[2]) + i)
	Ink.corners(ci, outer, 22.0 * k)
	if frame == "card_issue":      # an Issue is edged in red
		c.draw_rect(outer.grow(-5.0 * k), Color(FM.RED, 0.85), false, maxf(2.0, 7.0 * k))
	for y in [270.0, 434.0]:
		Ink.line(ci, Vector2(52, y) * k, Vector2(268, y) * k, Color(FM.INK, 0.6), 1.0, int(y))
		Ink.diamond(ci, Vector2(46, y) * k, 5.0 * k)
		Ink.diamond(ci, Vector2(274, y) * k, 5.0 * k)
	var f := FM.font("italic")
	var tag := int(maxf(8.0, 20.0 * k))
	var w := f.get_string_size(String(kind[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, tag).x
	c.draw_rect(Rect2((c.size.x - w) * 0.5 - 4.0, 434.0 * k - 4.0, w + 8.0, 8.0), FM.LIGHT)
	c.draw_string(f, Vector2((c.size.x - w) * 0.5, 434.0 * k + tag * 0.34), String(kind[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, tag, FM.INK_SOFT)
	if cost >= 0:      # the wax cost seal
		var at := Vector2(42, 42) * k
		var blob := PackedVector2Array()
		for i in 18:
			blob.append(at + Vector2.from_angle(TAU * i / 18.0) * (31.0 + Ink.jit(i, cost) * 7.0) * k)
		var poor := why != "" and not disabled
		c.draw_colored_polygon(blob, FM.LIGHT if poor else FM.RED)
		blob.append(blob[0])
		c.draw_polyline(blob, FM.RED if poor else FM.INK, 2.0 if poor else 1.0, true)
		c.draw_arc(at, 22.0 * k, 0.0, TAU, 20, Color(FM.RED if poor else FM.LIGHT, 0.55), 1.0, true)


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
			_refused("Your orders are sealed.")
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


## The shadow under a lifted card; the chosen card gets a blue wash and a heavier line around it.
func _draw() -> void:
	if face == null:
		return
	if lift > 0.01:
		var drop := Vector2(4.0 + 6.0 * lift, 6.0 + 30.0 * lift) * scale_k * 1.4
		for i in 4:
			var spread := (float(i) - 1.0) * (2.0 + 9.0 * lift) * scale_k
			draw_rect(Rect2(drop, BASE * scale_k).grow(spread), Color(FM.INK, 0.11 * minf(1.0, lift * 2.0) * (1.0 - lift * 0.35)))
	if not selected or not face.visible:
		return
	var r := Rect2(face.position, BASE * scale_k).grow(5.0)
	draw_rect(r, Color(FM.SKY, 0.85))
	draw_rect(r, FM.SLATE, false, 2.5)
