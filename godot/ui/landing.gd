## Landing screen: new game, online, load, settings, quit.
extends Control


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.backdrop(self)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-260, -250)
	v.custom_minimum_size = Vector2(520, 0)
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	var title := FM.title("Twilight of the Old World", 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := FM.italic("A field manual for the end of an age. 4 to 8 nations, about two hours.", 20)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(Control.new())
	v.add_child(UIKit.button("New game", func(): App.goto("res://ui/setup.tscn")))
	v.add_child(UIKit.button("V6 Experimental", func(): App.goto("res://v6/v6_screen.tscn")))
	v.add_child(UIKit.button("Online: host or join", func(): App.goto("res://ui/lobby.tscn")))
	var saves := App.list_saves()
	var cont := UIKit.button("Continue (autosave)", func(): App.load_game("autosave"))
	cont.disabled = not saves.has("autosave")
	v.add_child(cont)
	var load_row := HBoxContainer.new()
	var opt := OptionButton.new()
	for sname in saves:
		opt.add_item(sname)
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_row.add_child(opt)
	var lb := UIKit.button("Load", func(): if opt.item_count > 0: App.load_game(opt.get_item_text(opt.selected)))
	lb.disabled = saves.is_empty()
	load_row.add_child(lb)
	v.add_child(load_row)
	v.add_child(UIKit.button("Simulation lab (CPU games, replays)", func(): App.goto("res://ui/sim.tscn")))
	v.add_child(UIKit.button("Settings", func(): App.goto("res://ui/settings.tscn")))
	v.add_child(UIKit.button("Quit", func(): get_tree().quit()))
