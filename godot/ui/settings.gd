## Settings: audio, display, interface, gameplay defaults. Saved to user://settings.cfg.
extends Control

var s := {}


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.backdrop(self)
	s = App.settings.duplicate()
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", FM.box("panel", 26, 30))
	panel.custom_minimum_size = Vector2(720, 0)
	centre.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	panel.add_child(v)
	v.add_child(FM.plate_head("Twilight of the Old World", "Settings"))
	v.add_child(FM.heading("Audio", 20))
	for k in [["master", "Master volume"], ["music", "Music"], ["sfx", "Effects"]]:
		v.add_child(UIKit.row([_name(k[1]), UIKit.slider(0, 1, 0.05, s[k[0]], func(x): s[k[0]] = x)]))
	v.add_child(FM.heading("Display", 20))
	var fs := CheckBox.new()
	fs.text = "Fullscreen"
	fs.button_pressed = s["fullscreen"]
	fs.toggled.connect(func(on): s["fullscreen"] = on)
	v.add_child(fs)
	v.add_child(UIKit.row([_name("Interface scale"), UIKit.slider(0.75, 1.5, 0.05, s["ui_scale"], func(x): s["ui_scale"] = x)]))
	v.add_child(UIKit.row([_name("Map view"), UIKit.option(["3D (organic regions)", "2D (hexes)"], 0 if s["map_view"] == "3d" else 1, func(i): s["map_view"] = "3d" if i == 0 else "2d")]))
	v.add_child(UIKit.row([_name("Animation speed"), UIKit.slider(0.25, 3, 0.25, s["anim_speed"], func(x): s["anim_speed"] = x)]))
	var rm := CheckBox.new()
	rm.text = "Reduced motion (no springs, swings or shakes)"
	rm.button_pressed = s["reduced_motion"]
	rm.toggled.connect(func(on): s["reduced_motion"] = on)
	v.add_child(rm)
	v.add_child(FM.heading("Gameplay", 20))
	var diffs := ["easy", "normal", "hard"]
	v.add_child(UIKit.row([_name("Default CPU difficulty"), UIKit.option(["Easy", "Normal", "Hard"], diffs.find(s["difficulty"]), func(i): s["difficulty"] = diffs[i])]))
	for k in [["autosave", "Autosave every round"], ["confirm_end_turn", "Confirm before ending a turn with Energy left"], ["confirm_alerts", "Ask before sealing while something urgent is open"]]:
		var c := CheckBox.new()
		c.text = k[1]
		c.button_pressed = s[k[0]]
		c.toggled.connect(func(on): s[k[0]] = on)
		v.add_child(c)
	v.add_child(UIKit.row([UIKit.button("Save", func():
		App.settings = s
		App.save_settings()
		App.goto("res://ui/landing.tscn")), UIKit.button("Back", func(): App.goto("res://ui/landing.tscn"))]))


func _name(text: String) -> Label:
	var l := UIKit.label(text)
	l.custom_minimum_size = Vector2(240, 0)
	return l
