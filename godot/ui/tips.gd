## Every tooltip in the game: a small paper card that comes at once and follows what the pointer is on. App adds one;
## Godot's own tooltips are off (gui/timers/tooltip_delay_sec in project.godot).
## It shows the control's tooltip_text (or its parents', as Godot would): a short first line becomes the title. If the
## pointer is on an icon, what that icon means follows below, from data/v4/icon_tips.json, so every icon explains itself.
## A control may still build its own card with _make_custom_tooltip(), and `under` (a Callable) says how high it may start.
extends CanvasLayer

const WAIT := 0.14               # seconds before the first card
const NEXT := 0.5                # for this long after one card, the next comes without waiting
const WIDE := 340.0
const TITLE_MOST := 44           # a longer first line is a sentence, not a title

static var _means := {}          # icon -> [name, text]

var card: PanelContainer
var _on := ""                    # what the card is about
var _wait := 0.0
var _since := 99.0               # since a card was last up
var _at := Vector2(-1, -1)        # the pointer
var _hushed: Control = null      # clicked: quiet until the pointer goes elsewhere


func _ready() -> void:
	name = "Tips"
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS


static func means(icon: String) -> Array:
	if _means.is_empty():
		_means = JSON.parse_string(FileAccess.get_file_as_string("res://data/v4/icon_tips.json"))["ICON_TIPS"]
	return _means.get(icon, [])


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		_at = ev.position
	if ev is InputEventMouseButton and ev.pressed:
		_hushed = get_viewport().gui_get_hovered_control()
		_drop()


func _process(delta: float) -> void:
	_since = 0.0 if card != null else _since + delta
	var c := get_viewport().gui_get_hovered_control()
	if c != _hushed:
		_hushed = null
	if c == null or _hushed != null or get_viewport().gui_is_dragging() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_drop()
		return
	var at := _at
	var said := said_at(c, at)
	var icon := icon_at(c, at)
	if said[0] == "" and means(icon).is_empty():
		_drop()
		return
	var key := "%d|%s|%s" % [said[1].get_instance_id() if said[1] != null else 0, said[0], icon]
	if key != _on:
		_drop()
		_on = key
		_wait = 0.0 if _since < NEXT else WAIT
	if card == null:
		_wait -= delta
		if _wait <= 0.0:
			_show(said[0], said[1], icon)
	if card != null:
		_place(at, said[1])


func _drop() -> void:
	_on = ""
	if card != null:
		card.queue_free()
		card = null


## [text, the control it belongs to]: the first with something to say, from c upwards.
static func said_at(c: Control, at: Vector2) -> Array:
	var x: Node = c
	while x is Control:
		var text: String = x.get_tooltip(x.get_global_transform_with_canvas().affine_inverse() * at)
		if text.strip_edges() != "":
			return [text.strip_edges(), x]
		if x.mouse_filter == Control.MOUSE_FILTER_STOP:
			break
		x = x.get_parent()
	return ["", null]


## The name of the icon drawn under the pointer, in c or anything it covers.
static func icon_at(c: Control, at: Vector2) -> String:
	var best := ""
	var small := INF
	var stack: Array = [c]
	while not stack.is_empty():
		var x: Control = stack.pop_back()
		if not x.visible or not Rect2(Vector2.ZERO, x.size).has_point(x.get_global_transform_with_canvas().affine_inverse() * at):
			continue
		if x.has_meta("icon") and x.size.x * x.size.y <= small:
			small = x.size.x * x.size.y
			best = x.get_meta("icon")
		for k in x.get_children():
			if k is Control:
				stack.append(k)
	return best


func _show(text: String, from: Control, icon: String) -> void:
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", FM.box("panel_single", 14, 10))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var own: Object = from._make_custom_tooltip(text) if from != null and from.has_method("_make_custom_tooltip") else null
	if own is Control:
		card.add_child(own)
	else:
		card.add_child(_page(text, icon))
	for x in card.find_children("*", "Control", true, false):
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	card.reset_size()


static func _page(text: String, icon: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var lines := text.split("\n", false)
	var m := means(icon)
	var title := ""
	if lines.size() > 1 and lines[0].length() <= TITLE_MOST:
		title = lines[0]
		lines.remove_at(0)
	if title != "":
		v.add_child(FM.label(title.trim_suffix("."), 16, FM.INK, "strong"))
	for l in lines:
		v.add_child(_line(l, FM.INK))
	if m.size() < 2:
		return v
	# the same word twice helps nobody
	var known: bool = text.strip_edges().trim_suffix(".").to_lower() == String(m[0]).to_lower()
	if known:
		for x in v.get_children():
			v.remove_child(x)
			x.free()
	elif text != "":
		v.add_child(FM.rule())
	v.add_child(FM.row([FM.icon_rect(icon, 26), FM.label(m[0], 15, FM.INK, "strong")], 6))
	if m[1] != "":
		v.add_child(_line(m[1], FM.INK_SOFT))
	return v


static func _line(text: String, tint: Color) -> Label:
	var l := FM.label(text, 15, tint)
	var w := l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	return FM.wrap(l, WIDE) if w > WIDE else l


## Beside the pointer, always whole on the screen.
func _place(at: Vector2, from: Control) -> void:
	var room := get_viewport().get_visible_rect().size
	var s := card.get_combined_minimum_size()
	card.size = s
	var p := at + Vector2(16, 20)
	if from != null and "under" in from and from.under is Callable and from.under.is_valid():
		p.y = maxf(p.y, float(from.under.call()))
	if p.x + s.x > room.x - 6.0:
		p.x = at.x - s.x - 10.0
	if p.y + s.y > room.y - 6.0:
		p.y = at.y - s.y - 10.0
	card.position = p.clamp(Vector2(6, 6), (room - s - Vector2(6, 6)).max(Vector2(6, 6))).round()
