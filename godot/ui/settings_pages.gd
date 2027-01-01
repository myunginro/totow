## Every setting's one definition, for the game menu (ui/game_menu.gd) and the title page's settings
## (ui/settings.gd). A change goes into App.settings and is applied at once; the caller writes them down
## (App.store_settings) when the page is left. The interface scale alone waits until then.
extends RefCounted

const Traffic := preload("res://map3d/traffic.gd")

const PAGES := {"gameplay": ["Gameplay", "m_play_set"], "graphics": ["Graphics", "m_screen"], "audio": ["Audio", "m_audio"]}


## Fill `box` with a page. `changed` is told the key of each change; `opts`: label_w, control_w, online.
static func build(page: String, box: VBoxContainer, changed := Callable(), opts := {}) -> void:
	var w := {"label": int(opts.get("label_w", 250)), "control": int(opts.get("control_w", 250)), "changed": changed}
	match page:
		"gameplay":
			_switch(box, w, "autosave", "Autosave every round")
			_switch(box, w, "confirm_alerts", "Ask before ending a turn", "Ask before ending the turn while something urgent is open")
			_switch(box, w, "confirm_choices", "Confirm big choices", "Choices, ending a turn and spending that can't be taken back ask for a second click")
			_slider(box, w, "anim_speed", "Animation speed", 0.25, 3.0, 0.25, func(x): return "%s×" % String.num(x, 2))
			_switch(box, w, "reduced_motion", "Reduced motion", "No springs, swings or shakes")
			_switch(box, w, "bird_eye", "Look straight down", "The map seen from straight above (V in the game)")
			_choice(box, w, "army_style", "Armies on the map", [["Soldiers", "men"], ["Counters", "counters"]])
		"graphics":
			_switch(box, w, "fullscreen", "Fullscreen")
			_slider(box, w, "ui_scale", "Interface scale", 0.75, 1.5, 0.05, func(x): return "%d%%" % roundi(x * 100.0))
			var note := FM.italic("The scale changes when a game is next opened." if opts.get("online", false) else "The scale changes when you leave this page.", 13)
			note.name = "ScaleNote"
			note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			box.add_child(note)
			if Traffic.vehicles:
				_slider(box, w, "vehicle_size", "Trains, trucks and ships", 0.15, 1.0, 0.01, _percent)
			_switch(box, w, "shadows", "Shadows")
			_switch(box, w, "paper_grain", "Paper grain", "The grainy paper texture laid over the map")
			_choice(box, w, "aa", "Smooth edges", [["Off", 0], ["2×", 2], ["4×", 4]])
			_switch(box, w, "vsync", "Vertical sync")
			_choice(box, w, "max_fps", "Frame limit", [["30", 30], ["60", 60], ["120", 120], ["None", 0]])
		"audio":
			_slider(box, w, "master", "Master volume", 0.0, 1.0, 0.05, _percent, "m_audio")
			_slider(box, w, "music", "Music", 0.0, 1.0, 0.05, _percent, "m_music")
			_slider(box, w, "sfx", "Effects", 0.0, 1.0, 0.05, _percent, "m_sfx")


## What only the title page offers: both are taken up by the next game.
static func build_title_only(box: VBoxContainer, opts := {}) -> void:
	var w := {"label": int(opts.get("label_w", 250)), "control": int(opts.get("control_w", 250)), "changed": Callable()}
	_choice(box, w, "difficulty", "Computer difficulty", [["Easy", "easy"], ["Normal", "normal"], ["Hard", "hard"]])
	_choice(box, w, "map_view", "Map", [["3D", "3d"], ["2D hexes", "2d"]])


static func _percent(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


static func _put(w: Dictionary, key: String, value: Variant) -> void:
	App.settings[key] = value
	match key:
		"fullscreen":
			App.apply_window()
		"shadows", "aa", "vsync", "max_fps", "army_style", "paper_grain", "vehicle_size":
			App.apply_graphics()
		"master", "music", "sfx":
			App.apply_audio()
	if w["changed"].is_valid():
		w["changed"].call(key)


static func _row(box: VBoxContainer, w: Dictionary, text: String, icon := "") -> HBoxContainer:
	var h := FM.row([], 10)
	h.custom_minimum_size = Vector2(0, 36)
	var named := FM.row([], 8)
	named.custom_minimum_size = Vector2(w["label"], 0)
	if icon != "":
		named.add_child(FM.icon_rect(icon, 26))
	named.add_child(FM.label(text, 16))
	h.add_child(named)
	box.add_child(h)
	return h


static func _switch(box: VBoxContainer, w: Dictionary, key: String, text: String, tip := "") -> void:
	var h := _row(box, w, text)
	h.tooltip_text = tip
	var b := FM.button("", func(): pass, "btn", 15)
	b.name = key
	b.toggle_mode = true
	b.button_pressed = bool(App.settings[key])
	b.custom_minimum_size = Vector2(100, 34)
	b.tooltip_text = tip
	b.add_theme_constant_override("icon_max_width", 22)
	focus_ring(b)
	var show := func(on: bool):
		b.text = "On" if on else "Off"
		b.icon = FM.icon("tick_on" if on else "tick_off")
	show.call(b.button_pressed)
	b.toggled.connect(func(on: bool):
		show.call(on)
		_put(w, key, on))
	h.add_child(b)


static func _choice(box: VBoxContainer, w: Dictionary, key: String, text: String, options: Array) -> void:
	var h := _row(box, w, text)
	var buttons := FM.row([], 4)
	var group := ButtonGroup.new()
	for o in options:
		var b := FM.button(o[0], func(): pass, "btn", 15)
		b.name = "%s_%s" % [key, o[1]]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = str(App.settings[key]) == str(o[1])
		b.custom_minimum_size = Vector2(56, 34)
		focus_ring(b)
		var value: Variant = o[1]
		b.toggled.connect(func(on: bool):
			if on:
				_put(w, key, value))
		buttons.add_child(b)
	h.add_child(buttons)


static func _slider(box: VBoxContainer, w: Dictionary, key: String, text: String, lo: float, hi: float, step: float, shown: Callable, icon := "") -> void:
	var h := _row(box, w, text, icon)
	var s := HSlider.new()
	s.name = key
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(App.settings[key])
	s.custom_minimum_size = Vector2(w["control"] - 68, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for g in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(g, _knob(28 if g == "grabber_highlight" else 26))
	var steps := FM.row([], 4)
	steps.add_child(_step_button("minus", s, -1))
	steps.add_child(s)
	steps.add_child(_step_button("plus", s, 1))
	h.add_child(steps)
	var v := FM.label(shown.call(s.value), 16, FM.INK, "strong")
	v.custom_minimum_size = Vector2(52, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(v)
	s.value_changed.connect(func(x: float):
		v.text = shown.call(x)
		_put(w, key, x))


## The painted knob at a size a slider can carry.
static func _knob(px: int) -> Texture2D:
	var img: Image = FM.icon("knob").get_image()
	if img.is_compressed():
		img.decompress()
	img.resize(px, px, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)


static func _step_button(icon: String, s: HSlider, way: int) -> Button:
	var b := FM.button("", func(): s.value += way * s.step, "btn", 14)
	b.name = "%s_%s" % [s.name, icon]
	b.icon = FM.icon(icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(30, 30)
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	focus_ring(b)
	return b


## The theme shows no focus; where keys move about, an ink-blue line does.
static func focus_ring(b: Button) -> void:
	var ring: StyleBox = FM.box("btn", 16, 8)
	ring.fill = Color(0, 0, 0, 0)
	ring.ink = FM.SLATE
	ring.width = 2.6
	b.add_theme_stylebox_override("focus", ring)
