## Settings: audio, display, interface, gameplay defaults. Saved to user://settings.cfg.
extends Control

var s := {}


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.backdrop(self)
	s = App.settings.duplicate()
	var panel := PanelContainer.new()
	panel.position = Vector2(80, 60)
	panel.custom_minimum_size = Vector2(720, 0)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(UIKit.label("Settings", 28))
	v.add_child(UIKit.label("Audio", 20))
	for k in [["master", "Master volume"], ["music", "Music"], ["sfx", "Effects"]]:
		v.add_child(UIKit.row([UIKit.label(k[1]), UIKit.slider(0, 1, 0.05, s[k[0]], func(x): s[k[0]] = x)]))
	v.add_child(UIKit.label("Display", 20))
	var fs := CheckBox.new()
	fs.text = "Fullscreen"
	fs.button_pressed = s["fullscreen"]
	fs.toggled.connect(func(on): s["fullscreen"] = on)
	v.add_child(fs)
	v.add_child(UIKit.row([UIKit.label("Interface scale"), UIKit.slider(0.75, 1.5, 0.05, s["ui_scale"], func(x): s["ui_scale"] = x)]))
	v.add_child(UIKit.row([UIKit.label("Map view"), UIKit.option(["3D (organic regions)", "2D (hexes)"], 0 if s["map_view"] == "3d" else 1, func(i): s["map_view"] = "3d" if i == 0 else "2d")]))
	v.add_child(UIKit.row([UIKit.label("Animation speed"), UIKit.slider(0.25, 3, 0.25, s["anim_speed"], func(x): s["anim_speed"] = x)]))
	v.add_child(UIKit.label("Gameplay", 20))
	var diffs := ["easy", "normal", "hard"]
	v.add_child(UIKit.row([UIKit.label("Default CPU difficulty"), UIKit.option(["Easy", "Normal", "Hard"], diffs.find(s["difficulty"]), func(i): s["difficulty"] = diffs[i])]))
	for k in [["autosave", "Autosave every round"], ["auto_sell", "Sell spare goods automatically"], ["confirm_end_turn", "Confirm before ending a turn with Energy left"]]:
		var c := CheckBox.new()
		c.text = k[1]
		c.button_pressed = s[k[0]]
		c.toggled.connect(func(on): s[k[0]] = on)
		v.add_child(c)
	v.add_child(UIKit.row([UIKit.button("Save", func():
		App.settings = s
		App.save_settings()
		App.goto("res://ui/landing.tscn")), UIKit.button("Back", func(): App.goto("res://ui/landing.tscn"))]))
