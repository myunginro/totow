## Landing screen: the title page of the manual, with new game, online, load, settings and quit.
extends Control


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.backdrop(self)
	var vp := get_viewport_rect().size
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel", 26, 30))
	pc.custom_minimum_size = Vector2(minf(1100.0, vp.x - 40), 0)
	centre.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	v.add_child(FM.plate_head("Vol. I: The Nations", "Pl. I"))
	var title := FM.title("TWILIGHT OF THE OLD WORLD", 58 if vp.x >= 1500 else 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	v.add_child(FM.rule())
	var sub := FM.italic("A field manual for the end of an age  ·  4 to 8 nations  ·  about two hours", 19, FM.INK)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(FM.rule())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	v.add_child(body)
	var art := VBoxContainer.new()
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.alignment = BoxContainer.ALIGNMENT_CENTER
	art.add_child(FM.figure(ArtMap.tex("lands", "walledcity"), Vector2(0, 340 if vp.y >= 850 else 250)))
	art.add_child(FM.caption("Fig. 1. A walled city of the old powers, in the last years of peace.", 15))
	body.add_child(art)
	body.add_child(FM.pillar())
	var menu := VBoxContainer.new()
	menu.custom_minimum_size = Vector2(360, 0)
	menu.add_theme_constant_override("separation", 10)
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(menu)
	var editions := UIKit.option(GameEdition.LABELS, GameEdition.IDS.find(App.edition),
		func(i): App.select_edition(GameEdition.IDS[i]))
	editions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.add_child(UIKit.row([FM.label("Game version", 17), editions]))
	var start := FM.button("New game", func(): App.goto("res://ui/setup.tscn"), "btn_red", 22)
	start.custom_minimum_size = Vector2(0, 52)
	menu.add_child(start)
	var learn := UIKit.button("Learn to play", func(): load("res://ui/v66/tutor.gd").menu(self))
	learn.name = "Learn"
	learn.visible = App.edition == GameEdition.V66
	menu.add_child(learn)
	var cont := UIKit.button("Continue (autosave)", func(): App.load_game("autosave"))
	menu.add_child(cont)
	menu.add_child(UIKit.button("Online: host or join", func(): App.goto("res://ui/lobby.tscn")))
	var load_row := HBoxContainer.new()
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.clip_text = true
	load_row.add_child(opt)
	var lb := UIKit.button("Load", func(): if opt.item_count > 0: App.load_game(opt.get_item_text(opt.selected)))
	load_row.add_child(lb)
	menu.add_child(load_row)
	var refresh_saves := func():
		var saves := App.list_saves()
		opt.clear()
		for slot: String in saves:
			opt.add_item(slot)
		cont.disabled = not saves.has("autosave")
		lb.disabled = saves.is_empty()
	editions.item_selected.connect(func(_i):
		refresh_saves.call()
		learn.visible = App.edition == GameEdition.V66)
	refresh_saves.call()
	menu.add_child(FM.rule())
	menu.add_child(UIKit.button("Settings", func(): App.goto("res://ui/settings.tscn")))
	menu.add_child(UIKit.button("Simulation lab", func(): App.goto("res://ui/sim.tscn")))
	menu.add_child(UIKit.button("Quit", func(): get_tree().quit()))
