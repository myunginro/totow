## The alerts on screen: a column of paper slips under the nation plate, what the player has put away this round,
## and where a click leads. The alerts themselves come from ui/alerts.gd.
extends VBoxContainer

const Alerts := preload("res://ui/alerts.gd")
const MOST := 7
const SLIP_H := 36.0
const GAP := 4

static var _gone := {}      # "match|seat|key" -> {"turn", "w"}: dismissed
static var _step := {}      # "match|seat|key" -> where the next click goes, for grouped alerts

var g
var all: Array = []         # this seat's alerts, dismissed ones too
var shown: Array = []       # those not dismissed


func _init(game) -> void:
	g = game
	name = "Alerts"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", GAP)


func _id(key: String) -> String:
	return "%d|%d|%s" % [g.m.get_instance_id(), g.me, key]


func _dismissed(a: Dictionary) -> bool:
	var d: Dictionary = _gone.get(_id(a["key"]), {})
	if d.is_empty() or d["turn"] != g.m.state.turn:
		return false
	return not (a["level"] == "urgent" and a["w"] > d["w"])


## Gather this seat's alerts again and lay the slips. `room`: the height of the free column.
func fill(p: PlayerState, width: float, room: float) -> void:
	var real = g.m._real_rules if g.m.planning_pid >= 0 else g.m.rules
	all = Alerts.gather(g.m.rules, p, Array(real.s.log_lines)) if g._my_turn() else []
	# what was put away and has since been settled is forgotten: should it come back, it is news again
	var still: Array = all.map(func(a): return _id(a["key"]))
	for id in (_gone.keys() if g._my_turn() else []):
		if id.begins_with(_id("")) and not still.has(id):
			_gone.erase(id)
	shown = all.filter(func(a): return not _dismissed(a))
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var fits := mini(MOST, int((room + GAP) / (SLIP_H + GAP)))
	var cut := shown.size() > fits
	for i in (maxi(0, fits - 1) if cut else shown.size()):
		add_child(_slip(shown[i], width))
	if cut:
		var more := FM.button("%d more" % (shown.size() - get_child_count()), func(): g._open_menu("Alerts"), "btn", 14)
		more.name = "More"
		more.focus_mode = Control.FOCUS_NONE
		more.custom_minimum_size = Vector2(110, SLIP_H - 4)
		more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		more.tooltip_text = "Show all of them"
		add_child(more)
	reset_size()


func _slip(a: Dictionary, width: float) -> Control:
	var urgent: bool = a["level"] == "urgent"
	var b := FM.button(a["text"], func():
		if a["level"] == "news":      # read, and so done with
			dismiss(a)
		go(a), "btn", 14)
	b.name = a["key"]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.focus_mode = Control.FOCUS_NONE
	b.add_child(_sign(a["icon"]))
	b.add_theme_font_override("font", FM.font("strong" if urgent else "body"))
	for state_name in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var sb := paper(a["level"])
		if state_name.contains("hover"):
			sb.tint = Color(0.90, 0.94, 1.0)
		b.add_theme_stylebox_override(state_name, sb)
	for colour in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(colour, FM.RED if urgent else FM.INK if a["level"] == "notice" else FM.INK_SOFT)
	b.custom_minimum_size = Vector2(width, SLIP_H)
	b.tooltip_text = tip_of(a) + "\n\nRight click: put away for this round"
	b.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			b.accept_event()
			dismiss(a))
	return b


## The icon on the tab, edged in cream along its own shape.
static func _sign(icon: String) -> TextureRect:
	var r := FM.icon_rect(icon, 25)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = Vector2(17.5, (SLIP_H - 25.0) * 0.5)
	r.size = Vector2(25, 25)
	r.material = ShaderMaterial.new()
	r.material.shader = preload("res://ui/icon_halo.gdshader")
	return r


## The slip itself: a coloured tab for the icon (red urgent, yellow notice, blue the rest), then paper with a torn end.
static func paper(level: String) -> StyleBox:
	var kind: String = {"urgent": "slip_urgent", "notice": "slip_notice"}.get(level, "slip_note")
	var t := ArtMap.tex("ui", kind)
	var sb := FM.PaintBox.make(t, Vector2(60, 60))
	var w := float(t.get_width())
	var end := 40.0 if kind == "slip_note" else 170.0
	sb.cols = [[0.0, 84.0, false], [190.0, 240.0, false], [240.0, w - end, true], [w - end, w, false]]
	sb.set_content_margin_all(4)
	sb.content_margin_left = 62
	sb.content_margin_right = end * 0.2
	return sb


static func tip_of(a: Dictionary) -> String:
	var out: Array = [a["text"]]
	for part in String(a["tip"]).split("\n"):
		var line := ""
		for word in part.split(" "):
			if line != "" and line.length() + word.length() > 60:
				out.append(line)
				line = word
			else:
				line = word if line == "" else line + " " + word
		out.append(line)
	return "\n".join(out)


func dismiss(a: Dictionary) -> void:
	_gone[_id(a["key"])] = {"turn": g.m.state.turn, "w": a["w"]}
	g.refresh()


func urgent() -> Array:
	return shown.filter(func(a): return a["level"] == "urgent")


## Where the alert points. A grouped one moves on with every click.
func go(a: Dictionary) -> void:
	var to: Dictionary = a["go"]
	var ids: Array = to.get("ids", [])
	var i := 0
	if not ids.is_empty():
		i = int(_step.get(_id(a["key"]), 0)) % ids.size()
		_step[_id(a["key"])] = i + 1
	match to.get("kind", ""):
		"menu":
			g.menu = ""
			g._open_menu(to["menu"])
		"territory":
			g.show_place(ids[i])
		"army":
			var army: Dictionary = g.m.rules.war.army(int(ids[i]))
			if not army.is_empty():
				g._go_to_army(army)
		"card":
			var c: String = ids[i]
			var p: PlayerState = g.m.state.players[g.me]
			if p.hand.has(c):
				g._deselect()
				g.picked = c
				g.picked_i = p.hand.find(c)
				g.refresh()
