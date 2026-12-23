## Online lobby: host a game or join one by address; take a seat; the host starts.
extends Control

var name_edit: LineEdit
var addr_edit: LineEdit
var port_spin: SpinBox
var seats_box: VBoxContainer
var status_label: Label
var start_btn: Button


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.backdrop(self)
	var panel := PanelContainer.new()
	panel.position = Vector2(80, 60)
	panel.custom_minimum_size = Vector2(900, 700)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(UIKit.label("Online game", 28))
	name_edit = LineEdit.new()
	name_edit.text = "Player%d" % (randi() % 100)
	name_edit.custom_minimum_size = Vector2(180, 0)
	addr_edit = LineEdit.new()
	addr_edit.text = "127.0.0.1"
	addr_edit.custom_minimum_size = Vector2(180, 0)
	port_spin = SpinBox.new()
	port_spin.min_value = 1024
	port_spin.max_value = 65535
	port_spin.value = Net.DEFAULT_PORT
	v.add_child(UIKit.row([UIKit.label("Your name"), name_edit]))
	v.add_child(UIKit.row([UIKit.label("Address"), addr_edit, UIKit.label("Port"), port_spin]))
	v.add_child(UIKit.row([UIKit.button("Host a 6-nation game", _host), UIKit.button("Join", _join), UIKit.button("Leave", func():
		App.net.leave()
		_refresh())]))
	status_label = UIKit.label("Not connected", 14)
	v.add_child(status_label)
	seats_box = VBoxContainer.new()
	v.add_child(seats_box)
	start_btn = UIKit.button("Start game (host)", func(): App.net.start_game())
	v.add_child(UIKit.row([start_btn, UIKit.button("Back", func():
		App.net.leave()
		App.goto("res://ui/landing.tscn"))]))
	App.net.lobby_changed.connect(_refresh)
	App.net.status.connect(func(t): status_label.text = t)
	_refresh()


func _host() -> void:
	var setup := {"seats": 6, "seed": randi() % 100000, "rounds": 18, "world": {"size": "standard"}, "difficulty": App.settings["difficulty"]}
	if App.net.host(int(port_spin.value), setup, name_edit.text) != OK:
		status_label.text = "Could not open the port"


func _join() -> void:
	if App.net.join(addr_edit.text, int(port_spin.value), name_edit.text) != OK:
		status_label.text = "Could not connect"


func _refresh() -> void:
	if not is_inside_tree():
		return
	for c in seats_box.get_children():
		c.queue_free()
	start_btn.disabled = not (App.net.online and App.net.is_host)
	var lob: Dictionary = App.net.lobby
	for i in lob.get("seats", []).size():
		var st: Dictionary = lob["seats"][i]
		var who: String = "CPU (%s)" % st["difficulty"] if st["kind"] == "cpu" else str(lob["peers"].get(int(st["peer"]), lob["peers"].get(str(st["peer"]), "?")))
		var take := UIKit.button("Take seat", func(): App.net.rpc_id(1, "request_seat", i, "human") if not App.net.is_host else App.net.request_seat(i, "human"))
		var cpu := UIKit.button("Make CPU", func(): App.net.rpc_id(1, "request_seat", i, "cpu", "normal") if not App.net.is_host else App.net.request_seat(i, "cpu", "normal"))
		cpu.disabled = not App.net.is_host
		seats_box.add_child(UIKit.row([UIKit.label("Seat %d: %s" % [i + 1, who]), take, cpu]))
