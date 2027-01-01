## Online play before the game: host a table, join one, or take up a saved one; then the table itself, where
## seats are taken and the host starts.
extends Control

const WorldOptions := preload("res://ui/world_options.gd")
const DIFFS := ["easy", "normal", "hard"]
const TIMERS := [["Off", 0], ["2 minutes", 120], ["4 minutes", 240], ["8 minutes", 480], ["A day", 86400]]
const LASTS := [["Off", 0], ["1 minute", 60], ["2 minutes", 120]]
const UNREACHED := "Outside your network, friends need port %d (UDP) forwarded on your router, until Steam support comes."

var page := ""                    # "choose", "host", "join", "resume", "table"
var message := ""                 # what went wrong, shown in red on the page
var pane: PanelContainer
var body: VBoxContainer
var name_edit: LineEdit
var addr_edit: LineEdit
var port_spin: SpinBox
var game_edit: LineEdit
var seed_edit: LineEdit
var world := WorldOptions.world_defaults()
var rules_opts := WorldOptions.rules_defaults()
var seats := 6
var rounds := 14
var difficulty := "normal"
var timer := 0
var last_clock := 60


func _ready() -> void:
	if App.edition != GameEdition.V4:
		seats = 4
		rounds = 8
	world = WorldOptions.world_defaults(App.edition)
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.backdrop(self)
	Content.load_all()
	difficulty = App.settings["difficulty"]
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	pane = PanelContainer.new()
	pane.add_theme_stylebox_override("panel", FM.box("panel", 26, 26))
	centre.add_child(pane)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	pane.add_child(body)
	App.net.lobby_changed.connect(_on_lobby)
	App.net.join_failed.connect(_on_join_failed)
	App.net.removed.connect(_on_turned_out)
	App.net.host_left.connect(_on_host_left)
	show_page("table" if App.net.online and not App.net.connecting else "choose")


func show_page(p: String) -> void:
	page = p
	var scrolled := 0
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	var vp := get_viewport_rect().size
	var wide: float = {"choose": 620.0, "host": 1180.0, "join": 640.0, "resume": 860.0, "table": 820.0}[p]
	pane.custom_minimum_size = Vector2(minf(wide, vp.x - 30), 0)
	pane.size = Vector2.ZERO
	body.add_child(FM.plate_head("Twilight of the Old World", "Correspondence"))
	var head := FM.title({"choose": "Online game", "host": "A new table", "join": "Join a table", "resume": "A saved game",
		"table": "The table"}[p], 28)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(head)
	body.add_child(FM.rule())
	if message != "":
		var m := FM.wrap(FM.label(message, 17, FM.RED, "strong"), 400)
		m.name = "Message"
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(m)
	match p:
		"choose": _choose_page()
		"host": _host_page()
		"join": _join_page()
		"resume": _resume_page()
		"table": _table_page()


func _go(p: String) -> void:
	message = ""
	show_page(p)


func _foot(buttons: Array) -> void:
	body.add_child(FM.rule())
	var row := FM.row(buttons, 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(row)


func _button(text: String, act: Callable, style := "btn", size_ := 17) -> Button:
	var b := FM.button(text, act, style, size_)
	b.custom_minimum_size.x = 150
	return b


func _choose_page() -> void:
	for e in [["Host", "You run the game on this computer and friends join you.", func(): _go("host")],
			["Join", "Sit down at a table a friend is hosting.", func(): _go("join")],
			["Resume a saved game", "Take up a game you hosted before.", func(): _go("resume")]]:
		var b := FM.button(e[0], e[2], "btn_red" if e[0] == "Host" else "btn", 20)
		b.custom_minimum_size = Vector2(340, 48)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		body.add_child(b)
		var say := FM.italic(e[1], 15)
		say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(say)
	_foot([_button("Back", func(): App.goto("res://ui/landing.tscn"))])


# ------------------------------------------------------------------ what is remembered
func _label(text: String, w := 150.0) -> Label:
	return WorldOptions.name_label(text, w)


func _name_row(w := 150.0) -> Control:
	name_edit = LineEdit.new()
	name_edit.text = App.settings["online_name"] if App.settings["online_name"] != "" else "Player%d" % (randi() % 100)
	name_edit.max_length = 24
	name_edit.custom_minimum_size = Vector2(200, 0)
	return FM.row([_label("Your name", w), name_edit])


func _port_row(w := 150.0) -> Control:
	port_spin = SpinBox.new()
	port_spin.min_value = 1024
	port_spin.max_value = 65535
	port_spin.value = App.settings["online_port"]
	return FM.row([_label("Port", w), port_spin])


func _remember() -> String:
	var who := name_edit.text.strip_edges()
	if who == "":
		who = "Player"
	App.settings["online_name"] = who
	App.settings["online_port"] = int(port_spin.value)
	App.save_settings()
	return who


# ------------------------------------------------------------------ host
func _host_page() -> void:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = minf(520.0, get_viewport_rect().size.y - 260.0)
	body.add_child(sc)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 22)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	sc.add_child(cols)
	var v := _column(cols)
	v.add_child(FM.heading("The table", 20))
	game_edit = LineEdit.new()
	game_edit.text = "Game of " + Time.get_date_string_from_system()
	game_edit.max_length = 40
	game_edit.custom_minimum_size = Vector2(200, 0)
	var taken := FM.italic("A saved game has this name: hosting replaces it.", 13, FM.RED)
	taken.visible = Net.saves(App.edition).has(_save_name())
	game_edit.text_changed.connect(func(_t): taken.visible = Net.saves(App.edition).has(_save_name()))
	v.add_child(FM.row([_label("Game name"), game_edit]))
	v.add_child(taken)
	v.add_child(_name_row())
	v.add_child(_port_row())
	v.add_child(FM.row([_label("Nations"), _spin(4, 4 if App.edition == GameEdition.V66 else 8, seats, func(x): seats = x)]))
	v.add_child(FM.row([_label("Last round"), _spin(8, 20, rounds, func(x): rounds = x)]))
	v.add_child(FM.row([_label("Computers"), UIKit.option(["Easy", "Normal", "Hard"], DIFFS.find(difficulty), func(i): difficulty = DIFFS[i])]))
	v.add_child(FM.row([_label("Round timer"), _pick(TIMERS, timer, func(x): timer = x)]))
	v.add_child(FM.row([_label("Last player"), _pick(LASTS, last_clock, func(x): last_clock = x)]))
	seed_edit = LineEdit.new()
	seed_edit.text = str(randi() % 100000)
	seed_edit.custom_minimum_size = Vector2(120, 0)
	v.add_child(FM.row([_label("Map seed"), seed_edit, FM.button("Random", func(): seed_edit.text = str(randi() % 100000), "btn", 14)]))
	var wide := get_viewport_rect().size.x >= 1500
	var lw := 160.0 if wide else 124.0
	var sw := 120.0 if wide else 90.0
	WorldOptions.world(_column(cols), world, lw, sw, App.edition)
	WorldOptions.ground(_column(cols), world, rules_opts, lw, sw, App.edition)
	_foot([_button("Back", func(): _go("choose")), _button("Open the table", _host, "btn_red", 19)])


func _column(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	parent.add_child(v)
	return v


func _spin(a: int, b: int, value: int, set_it: Callable) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = a
	s.max_value = b
	s.value = value
	s.value_changed.connect(func(x): set_it.call(int(x)))
	return s


func _pick(items: Array, value: int, set_it: Callable) -> OptionButton:
	var at := 0
	for i in items.size():
		if items[i][1] == value:
			at = i
	return UIKit.option(items.map(func(x): return x[0]), at, func(i): set_it.call(items[i][1]))


func _save_name() -> String:
	return game_edit.text.strip_edges().replace(".", "-").validate_filename()


func game_setup() -> Dictionary:
	return {"edition": App.edition, "seats": seats, "seed": int(seed_edit.text), "rounds": rounds, "world": world.duplicate(), "rules": rules_opts.duplicate(),
		"difficulty": difficulty, "timer": timer, "last_player_clock": last_clock}


func _host() -> void:
	var who := _remember()
	var port := int(port_spin.value)
	message = ""
	if App.net.host(port, game_setup(), who, _save_name()) != OK:
		message = Net.port_message(port)
		var keep := game_edit.text
		show_page("host")
		game_edit.text = keep
		return
	show_page("table")


# ------------------------------------------------------------------ join
func _join_page() -> void:
	var v := _column(body)
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	addr_edit = LineEdit.new()
	addr_edit.text = App.settings["online_address"]
	addr_edit.placeholder_text = "the host's address"
	addr_edit.custom_minimum_size = Vector2(240, 0)
	v.add_child(FM.row([_label("Address"), addr_edit]))
	v.add_child(_port_row())
	v.add_child(_name_row())
	if App.net.connecting:
		for e in [addr_edit, name_edit]:
			e.editable = false
		var wait := FM.italic("Connecting…", 17, FM.INK)
		wait.name = "Connecting"
		wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(wait)
		_foot([_button("Cancel", func():
			App.net.leave()
			_go("join"))])
	else:
		_foot([_button("Back", func(): _go("choose")), _button("Join", _join, "btn_red", 19)])


func _join() -> void:
	var who := _remember()
	var address := addr_edit.text.strip_edges()
	App.settings["online_address"] = address
	App.save_settings()
	message = ""
	if address == "" or App.net.join(address, int(port_spin.value), who) != OK:
		message = "Can't reach the host. Check the address."
	show_page("join")


# ------------------------------------------------------------------ resume
func _resume_page() -> void:
	var v := _column(body)
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_name_row())
	v.add_child(_port_row())
	var saves := Net.saves(App.edition)
	saves.sort_custom(func(a, b): return FileAccess.get_modified_time(Net.Server.save_path(a, 0, App.edition)) > FileAccess.get_modified_time(Net.Server.save_path(b, 0, App.edition)))
	if saves.is_empty():
		body.add_child(FM.italic("No saved online games on this computer.", 17))
	else:
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size.y = minf(330.0, get_viewport_rect().size.y - 400.0)
		body.add_child(sc)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 8)
		sc.add_child(list)
		for s in saves:
			var info: Dictionary = Net.Server.peek(Net.Server.save_path(s, 0, App.edition))
			var row := FM.row([], 12)
			list.add_child(row)
			var text := VBoxContainer.new()
			text.add_theme_constant_override("separation", 0)
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(text)
			var who: Array = []
			if info.is_empty():
				who.append("This save can't be read.")
			else:
				for x in info["seats"]:
					if x["kind"] == "human":
						who.append("%s: %s%s" % [x["civ"], x["name"], " (host)" if x["host"] else ""])
			text.add_child(FM.label(s + ("" if info.is_empty() else "  ·  round %d of %d" % [info["round"], info["rounds"]]), 18, FM.INK, "strong"))
			var sat := FM.wrap(FM.italic(",  ".join(who), 14), 300)
			text.add_child(sat)
			var open := FM.button("Take up", func(): _resume(s), "btn", 16)
			open.disabled = info.is_empty()
			open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(open)
	_foot([_button("Back", func(): _go("choose"))])


func _resume(save: String) -> void:
	var who := _remember()
	var why: String = App.net.resume(int(port_spin.value), save, who, true)
	message = why
	show_page("resume" if why != "" else "table")


# ------------------------------------------------------------------ the table
func _table_page() -> void:
	var lob: Dictionary = App.net.lobby
	var list: Array = lob.get("seats", [])
	var resumed: bool = lob.get("resumed", false)
	var hosting: bool = App.net.is_host
	var mine: int = App.net.client.seat if App.net.client != null else -1
	if resumed:
		var t := FM.italic("%s, round %d. Seats are kept for those who had them." % [lob.get("game", "A saved game"), lob.get("round", 1)], 16, FM.INK)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(t)
	var rows := VBoxContainer.new()
	rows.name = "Seats"
	rows.add_theme_constant_override("separation", 3)
	body.add_child(rows)
	for i in list.size():
		rows.add_child(_seat_row(i, list[i], mine, hosting, resumed))
	if list.is_empty():
		rows.add_child(FM.italic("Waiting for the host…", 16))
	if hosting:
		body.add_child(FM.rule())
		var addresses: Array = Net.local_addresses()
		var at := ", ".join(addresses) if not addresses.is_empty() else "no local network found"
		var line := FM.row([FM.label("Friends on your network join at  %s   port %d" % [at, App.net.port], 17, FM.INK, "strong")], 10)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		if not addresses.is_empty():
			var copy := FM.button("Copy", func():
				DisplayServer.clipboard_set("%s:%d" % [addresses[0], App.net.port]), "btn", 14)
			copy.pressed.connect(func(): copy.text = "Copied")
			copy.tooltip_text = "Copy %s:%d" % [addresses[0], App.net.port]
			line.add_child(copy)
		body.add_child(line)
		var far := FM.wrap(FM.italic(UNREACHED % App.net.port, 14), 400)
		far.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(far)
	var leave := _button("Leave", func():
		App.net.leave()
		_go("choose"))
	if hosting:
		var start := _button("Start", func(): App.net.start_game(), "btn_red", 20)
		_foot([leave, start])
	else:
		_foot([leave, FM.italic("Waiting for the host to start.", 17, FM.INK)])


func _seat_row(i: int, st: Dictionary, mine: int, hosting: bool, resumed: bool) -> Control:
	var row := FM.row([], 10)
	row.name = "Seat%d" % i
	row.custom_minimum_size.y = 36
	var civ: String = st.get("civ", "")
	if civ != "" and ArtMap.crest(civ) != null:
		var crest := FM.figure(ArtMap.crest(civ), Vector2(30, 34))
		crest.tooltip_text = civ
		row.add_child(crest)
	else:
		var sw := ColorRect.new()
		sw.color = GameState.NATION_COLORS[i]
		sw.custom_minimum_size = Vector2(30, 22)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sw)
	var human: bool = st["kind"] == "human"
	var here: bool = st.get("here", false)
	var tags: Array = []
	if civ != "":
		tags.append(civ)
	if human:
		if i == mine:
			tags.append("you")
		if st.get("host", false):
			tags.append("host")
		if st.get("computer", false):
			tags.append("computer plays")
		elif not here:
			tags.append("missing")
	var who := FM.label(str(st["name"]) if human else "Computer", 18, FM.INK if human and here else FM.INK_SOFT, "strong")
	who.custom_minimum_size.x = 190
	who.clip_text = true
	row.add_child(who)
	var tag := FM.italic(" · ".join(tags), 14, FM.RED if human and not here else FM.INK_SOFT)
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.clip_text = true
	row.add_child(tag)
	if resumed:
		return row
	if not human:
		if hosting:
			row.add_child(UIKit.option(["Easy", "Normal", "Hard"], DIFFS.find(st["difficulty"]),
				func(k): App.net.request_seat(i, "cpu", DIFFS[k])))
		else:
			row.add_child(FM.italic(str(st["difficulty"]).capitalize(), 14))
		row.add_child(FM.button("Sit here", func(): App.net.request_seat(i, "human", st["difficulty"]), "btn", 14))
	elif hosting and i != mine:
		var out := FM.button("Remove", func(): App.net.request_seat(i, "cpu", st["difficulty"]), "btn", 14)
		out.tooltip_text = "Give the seat to the computer"
		row.add_child(out)
	return row


func _on_lobby() -> void:
	if App.net.client != null and App.net.client.seat >= 0:
		message = ""
		show_page("table")


func _on_join_failed(why: String) -> void:
	message = why
	show_page("join")


func _on_turned_out(why: String) -> void:
	message = why
	show_page("join")


func _on_host_left() -> void:
	App.net.leave()
	message = "The host has closed the table."
	show_page("join")
