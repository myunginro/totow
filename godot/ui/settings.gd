## Settings from the title page: the pages of the in-game menu (ui/settings_pages.gd) side by side, and what only
## the title page offers. Saved to user://settings.cfg on the way out.
extends Control

const Pages := preload("res://ui/settings_pages.gd")


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.backdrop(self)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", FM.box("panel", 26, 30))
	centre.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(FM.plate_head("Twilight of the Old World", "Settings"))
	var columns := FM.row([], 16)
	v.add_child(columns)
	var left := _column(columns)
	columns.add_child(FM.pillar())
	var right := _column(columns)
	var opts := {"label_w": 210, "control_w": 190}
	_section(left, "audio", opts)
	_section(left, "graphics", opts)
	_section(right, "gameplay", opts)
	right.add_child(FM.heading("New games", 20))
	Pages.build_title_only(right, opts)
	var back := FM.button("Back", _leave, "btn_red", 18)
	back.name = "Back"
	back.custom_minimum_size = Vector2(220, 44)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.icon = FM.icon("tri_left")
	back.add_theme_constant_override("icon_max_width", 24)
	v.add_child(back)


func _column(row: HBoxContainer) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 4)
	c.custom_minimum_size = Vector2(500, 0)
	row.add_child(c)
	return c


func _section(box: VBoxContainer, page: String, opts: Dictionary) -> void:
	box.add_child(FM.heading(Pages.PAGES[page][0], 20))
	Pages.build(page, box, Callable(), opts)


func _leave() -> void:
	App.store_settings()
	App.goto("res://ui/landing.tscn")


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_leave()
