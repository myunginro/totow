## What an online game adds to the game screen (ui/game.gd): who has sealed, the clocks, the host's menu, short
## slips for refusals, the cover over a lost line and the question before leaving.
extends Control

const Feel := preload("res://ui/feel.gd")
const Offer := preload("res://ui/panels/offer.gd")
const WARN := 30.0                  # seconds left at which the clock turns red and sounds once
const SLIP := 5.0                   # seconds a notice stays
const TIMERS := [["Off", 0], ["2 min", 120], ["4 min", 240], ["8 min", 480], ["A day", 86400]]

var g                               # the game screen
var c                               # core/net/client.gd
var _said := ""                     # a reason already shown on the card
var net: Net
var bar: PanelContainer             # who has sealed
var buttons: HBoxContainer          # Host and Leave, beside the map toggles
var crests: HBoxContainer
var host_btn: Button
var leave_btn: Button
var note: PanelContainer
var note_lbl: Label
var slips: VBoxContainer
var menu: PanelContainer            # the host's, or null
var cover: Control                  # lost line, host gone: over everything
var cover_kind := ""                # "lost", "gone" or ""
var ask_box: Control                # "leave the game?"
var quit_after := false             # the question was asked by closing the window
var _warned := {}                   # "round|clock" -> true
var _sig := ""


func _init(game) -> void:
	g = game
	c = App.net.client
	net = App.net
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 230                    # over menus, choices and results
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", FM.box("panel", 16, 6))
	bar.position = Vector2(12, g.TOGGLES_Y + 46)
	add_child(bar)
	crests = FM.row([], 2)
	bar.add_child(crests)
	buttons = FM.row([], 4)
	buttons.position = Vector2(150, g.TOGGLES_Y + 2)
	add_child(buttons)
	if c.is_host:
		host_btn = FM.button("Host", toggle_menu, "btn", 14)
		host_btn.focus_mode = Control.FOCUS_NONE
		buttons.add_child(host_btn)
	leave_btn = FM.button("Leave", ask_leave, "btn", 14)
	leave_btn.focus_mode = Control.FOCUS_NONE
	buttons.add_child(leave_btn)
	note = PanelContainer.new()
	note.add_theme_stylebox_override("panel", FM.box("panel_single", 12, 5))
	note.position = Vector2(12, g.TOGGLES_Y + 94)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.visible = false
	add_child(note)
	note_lbl = FM.italic("", 15, FM.INK)
	note.add_child(note_lbl)
	slips = VBoxContainer.new()
	slips.add_theme_constant_override("separation", 4)
	slips.position = Vector2(12, g.TOGGLES_Y + 130)
	slips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(slips)
	c.status_changed.connect(_refresh)
	c.lobby_changed.connect(_refresh)
	c.notice.connect(slip)
	c.order_refused.connect(_on_refused)
	net.line_lost.connect(_on_lost)
	net.line_back.connect(_on_back)
	net.host_left.connect(_on_host_left)
	net.gave_up.connect(_on_gave_up)
	net.removed.connect(_show_gone)
	get_tree().auto_accept_quit = false
	_refresh()
	if net.lost:
		_on_lost()


func _exit_tree() -> void:
	get_tree().auto_accept_quit = true


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST:
		return
	if c.is_host and net.online and c.phase != "over" and ask_box == null:
		ask_leave()
		quit_after = true
	else:
		net.leave()
		get_tree().quit()


## How far down the left column it reaches, for the alert slips to start under.
func bottom() -> float:
	var last: Control = note if note.visible else bar
	return last.position.y + last.size.y


## Nothing under this may be used.
func blocks() -> bool:
	return cover != null or ask_box != null


func seat_name(i: int) -> String:
	var seats: Array = c.lobby.get("seats", [])
	return str(seats[i]["name"]) if i < seats.size() else ""


func _people() -> Array:
	var seats: Array = c.lobby.get("seats", [])
	return range(seats.size()).filter(func(i): return seats[i]["kind"] == "human")


func _state_of(i: int) -> String:
	if c.computer.has(i):
		return "computer"
	if c.missing.has(i):
		return "missing"
	return "sealed" if c.sealed.has(i) else "planning"


func _refresh() -> void:
	if not is_inside_tree() or c.state == null:
		return
	var sig := str([_people(), _people().map(_state_of), _people().map(seat_name), c.paused, c.phase, c.timer])
	if sig != _sig:
		_sig = sig
		for x in crests.get_children():
			crests.remove_child(x)
			x.queue_free()
		for i in _people():
			crests.add_child(_crest(i))
		if menu != null:
			_fill_menu()
	var words := ""
	var away: Array = c.missing.filter(func(i): return not c.computer.has(i)).map(seat_name)
	if c.paused:
		words = "The game is paused." if c.is_host else "Paused by the host."
	elif c.computer.has(c.seat):
		words = "The computer holds your seat."
	elif not away.is_empty():
		words = "Not here: %s." % ", ".join(away)
	note.visible = words != ""
	note_lbl.text = words
	note.reset_size()
	bar.reset_size()


func _crest(i: int) -> Control:
	var state := _state_of(i)
	var civ: String = c.state.players[i].civ
	var box := Control.new()
	box.name = "Seat%d" % i
	box.custom_minimum_size = Vector2(30, 34)
	box.set_meta("state", state)
	var words: String = {"computer": "the computer plays", "missing": "not here", "sealed": "has sealed", "planning": "planning"}[state]
	box.tooltip_text = "%s\n%s%s: %s" % [civ, seat_name(i), " (you)" if i == c.seat else "", words]
	var tex: Texture2D = ArtMap.crest(civ)
	box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var col: Color = c.state.players[i].color
	box.draw.connect(func():
		if i == c.seat:
			box.draw_rect(Rect2(3, 32, 24, 2), FM.INK)
		var tint := Color(1, 1, 1, 0.3 if state == "missing" else 1.0)
		if tex != null:
			var k := minf(28.0 / tex.get_width(), 30.0 / tex.get_height())
			var sz := tex.get_size() * k
			box.draw_texture_rect(tex, Rect2(Vector2(15, 15) - sz * 0.5, sz), false, tint)
		else:
			box.draw_circle(Vector2(15, 15), 12.0, Color(col, tint.a))
		var at := Vector2(23, 25)
		if state == "sealed":            # a drop of wax
			var blob := PackedVector2Array()
			for n in 14:
				blob.append(at + Vector2.from_angle(TAU * n / 14.0) * (7.0 + FM.Ink.jit(n, i) * 1.6))
			box.draw_colored_polygon(blob, FM.RED)
			blob.append(blob[0])
			box.draw_polyline(blob, FM.INK, 1.0, true)
		elif state == "computer" or state == "missing":
			box.draw_circle(at, 8.0, FM.LIGHT)
			box.draw_arc(at, 8.0, 0.0, TAU, 20, FM.INK, 1.2, true)
			box.draw_string(FM.font("strong"), at + Vector2(-8, 4.5), "C" if state == "computer" else "?",
				HORIZONTAL_ALIGNMENT_CENTER, 16, 12, FM.INK))
	return box


# ------------------------------------------------------------------ the game screen's own labels
## After the screen has refreshed: say what only an online game knows.
func after_refresh() -> void:
	if c.state == null or c.state.over:
		return
	var words := ""
	if net.lost:
		words = "Connection lost"
	elif c.phase == "resolving":
		words = "The round is resolving"
	elif c.computer.has(c.seat):
		words = "The computer plays for you"
	elif c.sealed.has(c.seat):
		words = "Sealed: waiting"
		g.hint.text = "Orders are sealed. You may unseal until the last nation has sealed."
	if words != "":
		g.phase_lbl.text = words
	if c.phase == "resolving" or c.sealed.has(c.seat):
		g.seal_btn.text = "Resolving…" if c.phase == "resolving" else "Unseal"
		g.seal_btn.disabled = c.phase != "planning" or c.cut


static func clock_words(seconds: float) -> String:
	var n := int(ceil(seconds))
	if n >= 3600:
		return "%dh %02dm" % [n / 3600, n / 60 % 60]
	return "%d:%02d" % [n / 60, n % 60]


func clock() -> void:
	var text := ""
	var red := false
	if c.phase == "planning" and c.state != null and not c.state.over:
		var left: float = c.timer_left
		var last := false
		if c.last_left >= 0.0 and (left < 0.0 or c.last_left < left):
			left = c.last_left
			last = true
		if left >= 0.0:
			text = ("Last seal " if last else "") + clock_words(left)
			red = left <= WARN
			var key := "%d|%s" % [c.state.turn, last]
			if red and not c.paused and not _warned.has(key) and not c.sealed.has(c.seat) and c.can_order():
				_warned[key] = true
				Feel.Sfx.play("alert_urgent", 0.0)
			if c.paused:
				text = "Paused " + text
		elif c.paused:
			text = "Paused"
	g.clock_lbl.text = text
	g.clock_lbl.add_theme_color_override("font_color", FM.RED if red else FM.INK)


# ------------------------------------------------------------------ notices
func slip(text: String) -> void:
	if text == _said:                  # a refused card says it on the card
		_said = ""
		return
	for x in slips.get_children():
		if x.get_meta("text", "") == text:
			return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", FM.box("panel_single", 12, 6))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_meta("text", text)
	var l := FM.label(text, 15, FM.RED)
	var room := 440.0
	if FM.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > room:
		FM.wrap(l, room)
	p.add_child(l)
	slips.add_child(p)
	while slips.get_child_count() > 4:
		var old := slips.get_child(0)
		slips.remove_child(old)
		old.queue_free()
	var t := p.create_tween()
	t.tween_interval(SLIP)
	t.tween_property(p, "modulate:a", 0.0, 0.5)
	t.tween_callback(p.queue_free)


func _on_refused(o: Dictionary, why: String) -> void:
	match o.get("kind", ""):
		"play":
			_said = why
			g.play_refused(o["args"].get("card", ""), why)
		"offer":
			Offer.returned(c.seat, o["args"]["offer"])
		"answer":
			if o["args"].has("counter"):
				Offer.returned(c.seat, o["args"]["counter"])


# ------------------------------------------------------------------ the host's menu
func toggle_menu() -> void:
	if menu != null:
		menu.queue_free()
		menu = null
		return
	menu = PanelContainer.new()
	menu.add_theme_stylebox_override("panel", FM.box("panel", 20, 14))
	menu.position = Vector2(12, g.TOGGLES_Y + 94)
	add_child(menu)
	_fill_menu()


func _fill_menu() -> void:
	for x in menu.get_children():
		menu.remove_child(x)
		x.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	menu.add_child(v)
	v.add_child(FM.button("Resume the game" if c.paused else "Pause the game", func(): net.pause(not c.paused), "btn", 14))
	v.add_child(FM.italic("Round timer", 14))
	var row := FM.row([], 4)
	v.add_child(row)
	for t in TIMERS:
		var b := FM.button(t[0], func(): net.set_timer(t[1]), "btn", 13)
		b.toggle_mode = true
		b.button_pressed = c.timer == t[1]
		row.add_child(b)
	for i in _people():
		if i == c.seat:
			continue
		if c.computer.has(i):
			v.add_child(FM.button("Give %s the seat back" % seat_name(i), func(): net.set_computer(i, false), "btn", 14))
		elif c.missing.has(i):
			v.add_child(FM.button("Let the computer play %s" % seat_name(i), func(): net.set_computer(i, true), "btn", 14))
	v.add_child(FM.button("Close", toggle_menu, "btn", 13))
	menu.reset_size()


# ------------------------------------------------------------------ covers
func _sheet(text: String, buttons: Array) -> Control:
	g._cancel_drag()
	var box := Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(centre)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel", 26, 30))
	centre.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pc.add_child(v)
	var l := FM.wrap(FM.label(text, 19), 440)
	l.name = "Words"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var row := FM.row(buttons, 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	Feel.ease_in(box, pc)
	return box


func _drop_cover() -> void:
	if cover != null:
		cover.queue_free()
	cover = null
	cover_kind = ""


func _on_lost() -> void:
	_drop_cover()
	cover_kind = "lost"
	cover = _sheet("Connection lost. Trying again…", [FM.button("Leave", _to_menu, "btn", 17)])
	g.refresh()


func _on_back() -> void:
	_drop_cover()
	slip("Connected again.")
	g.refresh()


func _on_host_left() -> void:
	_show_gone("The host has left. The game is saved on their computer.")


func _on_gave_up() -> void:
	_show_gone("Could not get back to the host. Your seat is kept: join again from the Online page.")


func _show_gone(why: String) -> void:
	_drop_cover()
	cover_kind = "gone"
	cover = _sheet(why, [FM.button("Back to the menu", _to_menu, "btn_red", 17)])


func ask_leave() -> void:
	if ask_box != null:
		return
	quit_after = false
	var text := "Leave the game? It stops for everyone. It is saved, and you can resume it from the Online page." if c.is_host \
			else "Leave the game? Your seat is kept, and you can join again."
	ask_box = _sheet(text, [FM.button("Stay", stay, "btn", 17), FM.button("Leave", func():
		var quit := quit_after
		_to_menu()
		if quit:
			get_tree().quit(), "btn_red", 17)])


func stay() -> void:
	if ask_box != null:
		ask_box.queue_free()
	ask_box = null


func _to_menu() -> void:
	net.leave()
	App.goto("res://ui/landing.tscn")


## Clicks go by tree order, not by z: stay the screen's last child.
func _process(_delta: float) -> void:
	if get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)


func _input(ev: InputEvent) -> void:
	if not ev is InputEventKey:
		return
	if blocks():
		get_viewport().set_input_as_handled()
		if ev.pressed and ev.keycode == KEY_ESCAPE:
			stay()
	elif menu != null and ev.pressed and ev.keycode == KEY_ESCAPE:
		toggle_menu()
		get_viewport().set_input_as_handled()
