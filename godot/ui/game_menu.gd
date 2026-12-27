## The game menu (the button at the top right, or Escape): save, load, settings, leave. It lies on a layer of its own
## over the whole game screen, so that a waiting choice or the hand-over is never touched. In an online game it stays
## under the online bar's messages, and saving and leaving are the host's and the online bar's business.
extends Control

const Feel := preload("res://ui/feel.gd")
const Pages := preload("res://ui/settings_pages.gd")
const Z_OFFLINE := 310        # over choices, results and the hand-over (300)
const Z_ONLINE := 220         # under the online bar (230)
const TITLES := {"front": "Game menu", "save": "Save game", "load": "Load game", "ask": "Leave the game?"}

## What a rebuilt game screen (a new interface scale) takes over from the old one.
static var carry := {}

var g                         # the game screen
var page := ""                # "" while shut
var layer: Control
var panel: PanelContainer
var back_btn: Button
var title_lbl: Label
var sub_lbl: Label
var scroll: ScrollContainer
var body: VBoxContainer
var status: Label
var _armed: Button            # the button asking "sure?"
var _quitting := false        # the "leave" page was reached by "Quit game"
var _busy := false            # loading: nothing else happens
var _handover := false


func _init(game) -> void:
	g = game
	name = "GameMenu"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = Z_ONLINE if App.is_online() else Z_OFFLINE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	if not carry.is_empty():
		_restore.call_deferred()


func is_open() -> bool:
	return page != ""


# ------------------------------------------------------------------ opening and shutting
func open(to: String = "front") -> void:
	if is_open():
		return
	g._cancel_drag()
	g._close_pile()
	if g.menu != "":
		g._close_menu()
	get_viewport().gui_release_focus()
	layer = Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close())
	layer.add_child(dim)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", FM.box("panel", 26, 26))
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	var top := FM.row([], 8)
	back_btn = _small("tri_left", "Back (Esc)", back)
	back_btn.name = "Back"
	top.add_child(back_btn)
	title_lbl = FM.title("", 28)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(title_lbl)
	var x := _small("cross", "Return to game", close)
	x.name = "Close"
	top.add_child(x)
	v.add_child(top)
	sub_lbl = FM.italic("", 15)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub_lbl)
	v.add_child(FM.rule())
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(side, 6)
	scroll.add_child(pad)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	pad.add_child(body)
	panel.resized.connect(_centre)
	_handover = _passing()
	_show(to)
	if g.map3d:
		g.map3d.keys_on = false
	Feel.popup(layer, panel, "gamemenu")
	_keep_on_top()


func close() -> void:
	if not is_open() or _busy:
		return
	var left := page
	page = ""
	_armed = null
	layer.queue_free()
	layer = null
	if g.map3d:
		g.map3d.keys_on = g.menu == ""
	if Pages.PAGES.has(left):
		_leave_settings(false)


## Escape: out of a page to the front, out of the front to the game.
func back() -> void:
	if _busy:
		return
	if page == "front":
		close()
		return
	var left := page
	_show("front")
	if Pages.PAGES.has(left):
		_leave_settings(true)


func _leave_settings(reopen: bool) -> void:
	App.store_settings()
	if App.is_online() or DisplayServer.get_name() == "headless" \
			or is_equal_approx(get_tree().root.content_scale_factor, float(App.settings["ui_scale"])):
		return
	# the game screen measured itself once: build it again
	_busy = true
	carry = {"open": reopen, "handover": _passing(), "clock": g._plan_clock, "planner": g._last_planner,
		"results": g.results_seen, "fog": g.fog_on}
	if g.map3d:
		carry["view"] = [g.map3d.target, g.map3d.dist, g.map3d.yaw, g.map3d.pitch_bias]
	App.goto("res://ui/game.tscn")


func _restore() -> void:
	var c := carry
	carry = {}
	g._plan_clock = c["clock"]
	g._last_planner = c["planner"]
	g.results_seen = c["results"]
	g.fog_on = c["fog"]
	if g.map3d and c.has("view"):
		g.map3d.target = c["view"][0]
		g.map3d.dist = c["view"][1]
		g.map3d.yaw = c["view"][2]
		g.map3d.pitch_bias = c["view"][3]
		g.map3d._place_camera()
	g._shown_state = null
	g.refresh()
	if c["handover"]:         # the next player has not taken the device yet
		g._show_handover(g.me)
		g.refresh()
	if c["open"]:
		open()


# ------------------------------------------------------------------ every frame and every key
func _process(_delta: float) -> void:
	if not is_open():
		return
	_keep_on_top()
	# the hand-over came up under the menu (the clock sealed): nothing of another seat stays on show
	var passing := _passing()
	if passing != _handover:
		_handover = passing
		if page in ["save", "load", "ask"]:
			_show("front")
	var sub := _where()
	if sub_lbl.text != sub:
		sub_lbl.text = sub
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and not layer.is_ancestor_of(focus):
		focus.release_focus()
	var most := get_viewport_rect().size.y - 160.0
	var want := minf((scroll.get_child(0) as Control).get_combined_minimum_size().y, most)
	if not is_equal_approx(scroll.custom_minimum_size.y, want):
		scroll.custom_minimum_size.y = want
	panel.reset_size()
	_centre()


func _centre() -> void:
	if panel != null:
		panel.position = ((get_viewport_rect().size - panel.size) / 2.0).round()


## Clicks go by tree order: stay last, or just under the online bar, which keeps itself last.
func _keep_on_top() -> void:
	var p := get_parent()
	var at := p.get_child_count() - 1
	if g.online != null and g.online.get_parent() == p:
		if get_index() == g.online.get_index() - 1:
			return
		at = g.online.get_index() - (1 if get_index() < g.online.get_index() else 0)
	if get_index() != at:
		p.move_child(self, at)


func _input(ev: InputEvent) -> void:
	if not is_open() or (g.online != null and g.online.blocks()):
		return
	if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if not ev.echo:
			back()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		close()


## Keys the menu's own controls did not take go no further (the 2D map, say).
func _unhandled_input(ev: InputEvent) -> void:
	if is_open() and (ev is InputEventKey or ev is InputEventMouseButton):
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ pages
func _passing() -> bool:
	return g.handover != null and g.handover.visible


func _round() -> int:
	return mini(g.m.state.turn, g.m.state.rounds)


func _where() -> String:
	if _passing():
		return "Round %d" % _round()
	return "%s  ·  Round %d" % [g.m.state.players[g.me].civ, _round()]


func _default_name() -> String:
	if _passing():
		return "Round %d" % _round()
	return App.clean_save_name("%s, round %d" % [App.save_nation(), _round()])


func _show(to: String) -> void:
	page = to
	_armed = null
	status = null
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	title_lbl.text = Pages.PAGES[to][0] if Pages.PAGES.has(to) else TITLES[to]
	back_btn.modulate.a = 0.0 if to == "front" else 1.0
	back_btn.disabled = to == "front"
	back_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE if to == "front" else Control.MOUSE_FILTER_STOP
	sub_lbl.text = _where()
	body.custom_minimum_size = Vector2(360 if to in ["front", "ask"] else 600, 0)
	scroll.scroll_vertical = 0
	var focus: Control = back_btn
	match to:
		"front":
			focus = _front()
		"save":
			focus = _save_page()
		"load":
			_load_page()
		"ask":
			focus = _ask_page()
		_:
			Pages.build(to, body, _changed, {"online": App.is_online()})
	focus.grab_focus.call_deferred()


func _front() -> Button:
	var online := App.is_online()
	var host: bool = online and App.net.client.is_host
	var first := _wide("Return to game", "m_play", close, "btn_red")
	var save := _wide("Save game", "m_save", _host_save if online else _show.bind("save"))
	save.disabled = online and not host
	var load_b := _wide("Load game", "m_load", func(): _show("load"))
	load_b.disabled = online
	if online:
		status = _note("The host's table also saves by itself. To load, resume from the Online page." if host else "Saving and loading are the host's.")
	for p in Pages.PAGES:
		_wide(Pages.PAGES[p][0], Pages.PAGES[p][1], _show.bind(p))
	_wide("Main menu", "m_home", _leave.bind(false))
	_wide("Quit game", "m_quit", _leave.bind(true))
	return first


func _host_save() -> void:
	var s = App.net.server
	var ok: bool = s != null and s.save_name != "" and s.m != null
	if ok:
		s.save()
		ok = FileAccess.file_exists(s.save_path(s.save_name))
	_say("Saved. The table also saves by itself." if ok else "The table could not be saved.", ok)


func _save_page() -> Control:
	var top := FM.row([], 8)
	var field := LineEdit.new()
	field.name = "SaveName"
	field.text = _default_name()
	field.max_length = App.NAME_LENGTH
	field.placeholder_text = "Name of the save"
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(field)
	var go := _wide("Save", "m_save", func(): pass, "btn_red", top)
	go.name = "Save"
	go.custom_minimum_size = Vector2(170, 40)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	body.add_child(top)
	status = _note("")
	var write := func():
		var slot := App.clean_save_name(field.text)
		if slot == "" or slot.to_lower() == "autosave":
			_say("Give it a name." if slot == "" else "\"autosave\" is the game's own. Choose another name.", false)
			return
		var taken: bool = App.list_saves().any(func(n): return n.to_lower() == slot.to_lower())
		if taken and _armed != go:
			_arm(go, "Overwrite?")
			return
		_disarm()
		if App.save_game(slot):
			_show("save")
			_say("Saved as \"%s\"." % slot, true)
		else:
			_say("Could not save. Is the disk full, or the folder locked?", false)
	go.pressed.connect(write)
	field.text_submitted.connect(func(_t): write.call())
	field.text_changed.connect(func(_t): _disarm())
	for info in _saves():
		if info["slot"] == "autosave":
			continue
		var row := _wide("", "", func():
			field.text = info["slot"]
			_disarm())
		row.custom_minimum_size = Vector2(0, 50)
		row.tooltip_text = "Use this name"
		var words := _save_words(info)
		words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		words.offset_left = 14
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(words)
	field.select_all.call_deferred()
	return field


## Every save, newest first.
func _saves() -> Array:
	var out: Array = App.list_saves().map(App.save_info)
	out.sort_custom(func(a, b): return a["time"] > b["time"] if a["time"] != b["time"] else a["slot"] < b["slot"])
	return out


func _save_words(info: Dictionary) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var head := FM.label(info["slot"], 17, FM.INK, "strong")
	head.clip_text = true
	v.add_child(head)
	var parts: Array = []
	if not info["ok"]:
		parts.append("damaged")
	else:
		if info["slot"] == "autosave":
			parts.append("made by the game")
		if info["nation"] != "":
			parts.append(info["nation"])
		parts.append("round %d" % info["round"])
		parts.append(info["time"].replace("T", "  ").left(17))
	var sub := FM.italic("  ·  ".join(parts), 14, FM.INK_SOFT if info["ok"] else FM.RED)
	sub.clip_text = true
	v.add_child(sub)
	for c in [head, sub]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _load_page() -> void:
	status = _note("Unsaved progress is lost by loading." if App.unsaved() else "")
	var saves := _saves()
	if saves.is_empty():
		_note("No saved games yet.")
	for info in saves:
		var slot: String = info["slot"]
		var row := FM.row([], 8)
		row.name = "Row " + slot
		row.custom_minimum_size = Vector2(0, 50)
		row.add_child(FM.icon_rect("m_log" if slot == "autosave" else "m_save", 30))
		var words := _save_words(info)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var go := FM.button("Load", func(): pass, "btn", 15)
		go.name = "Load"
		go.custom_minimum_size = Vector2(130, 40)
		go.disabled = not info["ok"]
		go.pressed.connect(func():
			if App.unsaved() and _armed != go:
				_arm(go, "Sure? Load")
				_say("Unsaved progress is lost.", false)
				return
			_load(slot))
		Pages.focus_ring(go)
		row.add_child(go)
		var bin := _small("m_bin", "Delete this save", func(): pass)
		bin.name = "Delete"
		bin.custom_minimum_size = Vector2(44, 40)
		bin.pressed.connect(func():
			if _armed != bin:
				_arm(bin, "Delete?")
				return
			var done := App.delete_save(slot)
			_show("load")
			_say("Deleted \"%s\"." % slot if done else "Could not delete it.", done))
		row.add_child(bin)
		body.add_child(row)


func _load(slot: String) -> void:
	_disarm()
	if App.read_save(slot).is_empty():
		_say("\"%s\" is damaged or gone, and can't be loaded." % slot, false)
		return
	_busy = true
	_say("Loading…", true)
	for c in body.get_children():
		if c != status:
			c.visible = false
	# a long game is played through again: let the word be drawn first
	await get_tree().process_frame
	await get_tree().process_frame
	# this screen is on its way out and must not try to draw the loaded game
	var heard: Array = App.game_changed.get_connections().filter(func(c): return c["callable"].get_object() == g)
	for c in heard:
		App.game_changed.disconnect(c["callable"])
	if not App.load_game(slot):
		for c in heard:
			App.game_changed.connect(c["callable"])
		_busy = false
		_show("load")
		_say("\"%s\" can't be loaded." % slot, false)


func _leave(quit: bool) -> void:
	if App.is_online():
		var bar = g.online
		close()
		bar.ask_leave()
		bar.quit_after = quit
		return
	_quitting = quit
	if App.unsaved():
		_show("ask")
	else:
		_go()


func _ask_page() -> Button:
	var slot := _free_name(_default_name())
	_note("Something was done since the last save.\nSaving keeps it as \"%s\"." % slot)
	var keep := _wide("Save and leave", "m_save", func():
		if App.save_game(slot):
			_go()
		else:
			_say("Could not save, so the game stays open.", false), "btn_red")
	_wide("Leave without saving", "m_quit" if _quitting else "m_home", _go)
	_wide("Stay", "m_play", func(): _show("front"))
	status = _note("")
	return keep


## `name`, or with a number after it if that is taken.
func _free_name(name_: String) -> String:
	var taken: Array = App.list_saves().map(func(n): return n.to_lower())
	var out := name_
	var n := 2
	while taken.has(out.to_lower()):
		out = "%s (%d)" % [name_.left(App.NAME_LENGTH - 5), n]
		n += 1
	return out


func _go() -> void:
	App.store_settings()
	if _quitting:
		App.quit_game()
		return
	_busy = true
	App.net.leave()
	App.goto("res://ui/landing.tscn")


## A setting was changed: what the game screen has to take up.
func _changed(key: String) -> void:
	if g.map3d == null:
		return
	if key in ["shadows", "aa", "paper_grain"]:
		g.map3d.apply_graphics()
	elif key == "bird_eye" and g.bird_btn != null:
		g.bird_btn.set_pressed_no_signal(App.settings["bird_eye"])
		g.map3d.set_bird(App.settings["bird_eye"])


# ------------------------------------------------------------------ parts
func _wide(text: String, icon: String, action: Callable, style := "btn", into: Control = null) -> Button:
	var b := FM.button(text, action, style, 18)
	b.custom_minimum_size = Vector2(0, 44)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if icon != "":
		b.icon = FM.icon(icon)
		b.add_theme_constant_override("icon_max_width", 28)
		b.add_theme_constant_override("h_separation", 12)
	Pages.focus_ring(b)
	(body if into == null else into).add_child(b)
	return b


func _small(icon: String, tip: String, action: Callable) -> Button:
	var b := FM.button("", action, "btn", 14)
	b.icon = FM.icon(icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(36, 36)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb: StyleBox = g.theme.get_stylebox(st, "Button").duplicate()
		sb.set_content_margin_all(5)
		b.add_theme_stylebox_override(st, sb)
	b.tooltip_text = tip
	Pages.focus_ring(b)
	return b


func _note(text: String) -> Label:
	var l := FM.italic(text, 15, FM.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.visible = text != ""
	body.add_child(l)
	return l


func _say(text: String, good: bool) -> void:
	if status == null:
		status = _note(text)
	status.text = text
	status.visible = true
	status.add_theme_color_override("font_color", FM.INK if good else FM.RED)


## A second press on the same button does it.
func _arm(b: Button, ask: String) -> void:
	_disarm()
	_armed = b
	b.set_meta("was", [b.text, b.icon, b.custom_minimum_size])
	b.text = ask
	b.icon = null
	b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, 110)


func _disarm() -> void:
	if _armed != null and is_instance_valid(_armed):
		var was: Array = _armed.get_meta("was")
		_armed.text = was[0]
		_armed.icon = was[1]
		_armed.custom_minimum_size = was[2]
	_armed = null
