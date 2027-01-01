## V6.6 hover tips: the words come from e.look.tip(), at most four lines, after 0.3 seconds; holding Alt keeps one up.
## It answers for the signs and places of the map, and for any control that carries the meta "tip66" = [kind, id]
## (the goods, measures and estates of ui/v66/hud.gd). The rest of the interface keeps ui/tips.gd.
extends Control

const Kit := preload("res://ui/v66/kit.gd")
const Tips := preload("res://ui/tips.gd")
const WAIT := 0.3
const MOST := 4
const WIDE := 300.0
const MEASURE_ICON := {"Industry": "works", "Prosperity": "people", "Commerce": "trade", "Dominion": "land"}

var t                             # ui/v66/table.gd
var card: Control
var pinned := false
var _spot: Array = []             # [kind, id] the pointer rests on
var _wait := 0.0


func _init(table = null) -> void:
	t = table


func _ready() -> void:
	name = "Tip66"
	theme = FM.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 60


## The tip for what lies under a point of the screen, or null. The caller owns what it gets.
func ask(point: Vector2) -> Control:
	var spot := spot_at(point, get_viewport().gui_get_hovered_control() if is_inside_tree() else null)
	return make(spot[0], spot[1]) if not spot.is_empty() else null


## [kind, id] under a point, given the control the pointer is on (null: nothing of the interface).
func spot_at(point: Vector2, on: Control) -> Array:
	var map = t.get("map3d") if t != null else null
	if map != null and map.traffic != null:
		map.traffic.cool()
	var x: Node = on
	while x is Control:
		if x.has_meta(Kit.TIP):
			return x.get_meta(Kit.TIP)
		x = x.get_parent()
	if map == null or (on != null and on != map and not map.is_ancestor_of(on)):
		return []
	if map.realm != null:
		var sign: Array = map.realm.under(point)
		if not sign.is_empty():
			return sign
	if map.mh == null:
		return []
	# what runs along a road, a rail or a sea lane
	var way: String = map.traffic.under(point) if map.traffic != null else ""
	if way != "":
		return ["link", way]
	var hex: Vector2i = map.peek_hex(point, false)
	if not map.mh.index.has(hex):
		return []
	var seen: int = map.sight(hex) if map.viewer >= 0 else 2
	if seen >= 2:
		for a in t.e.s.armies:
			if map.mh.footprint(a).has(hex):
				return ["army", a["id"]]
	var tid: String = map.mh.tid[map.mh.index[hex]]
	return ["site", tid] if seen > 0 and t.e.s.T.has(tid) else []


## The paper card of one thing: its name and up to three lines more. null when look has nothing to say.
func make(kind: String, id: Variant) -> Control:
	if t == null or t.look == null:
		return null
	var lines: Array = t.look.tip(t.me, kind, id)
	if lines.is_empty():
		return null
	lines = lines.slice(0, MOST)
	if kind == "good" and lines.size() < MOST:      # what it is for, as its icon would say
		var means: Array = Tips.means({"Machines": "good_machines", "Arms": "good_arms"}.get(id, Kit.ICON.get(id, "")))
		if means.size() > 1:
			lines.append(means[1])
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel_single", 14, 10))
	var marks: Dictionary = t.look.tip_marks(t.me, kind, id) if t.look.has_method("tip_marks") else {}
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	pc.add_child(v)
	var head := FM.row([], 6)
	var pic: Control = null
	if kind == "good" and Kit.ICON.has(id):
		pic = FM.icon_rect(Kit.ICON[id], 22)
	elif kind == "measure" and MEASURE_ICON.has(id):
		pic = FM.icon_rect(MEASURE_ICON[id], 22)
	elif kind == "estate":
		pic = FM.figure(ArtMap.estate(String(id)), Vector2(28, 28))
	if pic != null:
		head.add_child(pic)
	head.add_child(_line(String(lines[0]), 15, "strong"))
	v.add_child(head)
	for i in range(1, lines.size()):
		if marks.has(lines[i]):
			v.add_child(_icons(marks[lines[i]], String(lines[i])))
		elif String(lines[i]) != "":
			v.add_child(_line(String(lines[i]), 14, "body"))
	for c in pc.find_children("*", "Control", true, false):
		c.mouse_filter = MOUSE_FILTER_IGNORE
	return pc


## A line as icons and numbers: [[icon, text], ...].
func _icons(bits: Array, said: String) -> Control:
	var row := FM.row([], 3)
	for x in bits:
		if row.get_child_count() > 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 5
			row.add_child(gap)
		if String(x[0]) != "":
			row.add_child(FM.icon_rect(x[0], 18))
		row.add_child(FM.label(str(x[1]), 14, FM.INK, "strong"))
	row.tooltip_text = said      # the tip is not hoverable: kept for reading it in code
	return row


func _line(text: String, size: int, kind: String) -> Label:
	var l := FM.label(text, size, FM.INK, kind)
	if FM.font(kind).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > WIDE:
		FM.wrap(l, WIDE)
	return l


func _process(delta: float) -> void:
	# this node shows the map's tips itself: ui/tips.gd must not ask ask() for them as well
	var map = t.get("map3d") if t != null else null
	if map != null and map.has_meta("tip_card"):
		map.remove_meta("tip_card")
	step(delta, get_viewport().get_mouse_position(), get_viewport().gui_get_hovered_control(),
		Input.is_key_pressed(KEY_ALT),
		get_viewport().gui_is_dragging() or Input.get_mouse_button_mask() != 0 \
			or (t != null and t.get("drag_layer") != null))


## One tick, with the pointer's doings handed in.
func step(delta: float, at: Vector2, on: Control, alt: bool, busy: bool) -> void:
	if card != null and alt:
		pinned = true
		return
	pinned = false
	var spot: Array = [] if busy else spot_at(at, on)
	if spot != _spot:
		drop()
		_spot = spot
		_wait = WAIT
	if spot.is_empty():
		return
	if card == null:
		_wait -= delta
		if _wait > 0.0:
			return
		card = make(spot[0], spot[1])
		if card == null:
			return
		add_child(card)
		card.reset_size()
	_place(at)


func drop() -> void:
	_spot = []
	pinned = false
	if card != null:
		card.queue_free()
		card = null


func _place(at: Vector2) -> void:
	var room := get_viewport_rect().size
	var s := card.get_combined_minimum_size()
	card.size = s
	var p := at + Vector2(16, 20)
	if p.x + s.x > room.x - 6.0:
		p.x = at.x - s.x - 10.0
	if p.y + s.y > room.y - 6.0:
		p.y = at.y - s.y - 10.0
	card.position = p.clamp(Vector2(6, 6), (room - s - Vector2(6, 6)).max(Vector2(6, 6))).round()
