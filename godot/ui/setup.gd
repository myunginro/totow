## Game setup: seats (human or CPU, difficulty, nation, focus), rounds, seed, and world generation options with a preview.
extends Control

const Names := preload("res://ui/names.gd")
const WorldOptions := preload("res://ui/world_options.gd")

var seats := 6
var rounds := 14
var seed_edit: LineEdit
var world := WorldOptions.world_defaults()
var rules_opts := WorldOptions.rules_defaults()
var seat_rows: VBoxContainer
var seat_cfg: Array = []
var preview: MapView
var preview_state: GameState
var info: Label
var map_area: Control
var label_w := 168.0
var slider_w := 130.0
const DIFFS := ["easy", "normal", "hard"]


func _ready() -> void:
	if App.edition != GameEdition.V4:
		seats = 4
		rounds = 8
	world = WorldOptions.world_defaults(App.edition)
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.backdrop(self)
	Content.load_all()
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 16
	page.offset_right = -16
	page.offset_top = 8
	page.offset_bottom = -12
	page.add_theme_constant_override("separation", 6)
	add_child(page)
	var volume: String = {GameEdition.V65: "Twilight of the Old World · V6.5", GameEdition.V66: "Twilight of the Old World · V6.6"}.get(App.edition,
		"Twilight of the Old World — Vol. I: The Muster")
	page.add_child(FM.plate_head(volume, "New game"))
	var root := HBoxContainer.new()
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 2)
	page.add_child(root)
	# ---- left: game and world options, in two columns
	var wide := get_viewport_rect().size.x >= 1500
	label_w = 168.0 if wide else 120.0
	slider_w = 130.0 if wide else 76.0
	var left := PanelContainer.new()
	left.add_theme_stylebox_override("panel", FM.box("panel", 26, 20))
	root.add_child(left)
	var lsc := ScrollContainer.new()
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(lsc)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	lsc.add_child(cols)
	var v := _column(cols)
	v.add_child(FM.heading("The war" if App.edition == GameEdition.V4 else "Campaign", 20))
	var seats_spin := SpinBox.new()
	seats_spin.min_value = 4
	seats_spin.max_value = 4 if App.edition == GameEdition.V66 else 8        # V6.6 has four test nations
	seats_spin.value = seats
	seats_spin.value_changed.connect(func(x):
		seats = int(x)
		_rebuild_seats())
	v.add_child(UIKit.row([_name("Nations"), seats_spin]))
	var rounds_spin := SpinBox.new()
	rounds_spin.min_value = 8
	rounds_spin.max_value = 20
	rounds_spin.value = rounds
	rounds_spin.value_changed.connect(func(x): rounds = int(x))
	v.add_child(UIKit.row([_name("Last round"), rounds_spin]))
	v.add_child(UIKit.row([_name("Rounds end"), UIKit.option(["When all are ready", "On a 2-minute timer", "On a 4-minute timer"], 0, func(i):
		rules_opts["round_mode"] = "ready" if i == 0 else "timed"
		rules_opts["plan_seconds"] = [120, 120, 240][i])]))
	seed_edit = LineEdit.new()
	seed_edit.text = str(randi() % 100000)
	seed_edit.custom_minimum_size = Vector2(120, 0)
	v.add_child(UIKit.row([_name("Map seed"), seed_edit, UIKit.button("Random", func():
		seed_edit.text = str(randi() % 100000)
		_preview())]))
	WorldOptions.world(v, world, label_w, slider_w, App.edition)
	v = _column(cols)
	WorldOptions.ground(v, world, rules_opts, label_w, slider_w, App.edition)
	root.add_child(FM.pillar())
	# ---- right: seats and preview
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	root.add_child(right)
	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", FM.box("panel", 26, 18))
	right.add_child(sp)
	seat_rows = VBoxContainer.new()
	seat_rows.add_theme_constant_override("separation", 3)
	sp.add_child(seat_rows)
	var pp := PanelContainer.new()
	pp.add_theme_stylebox_override("panel", FM.box("panel", 26, 14))
	pp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(pp)
	var chart := VBoxContainer.new()
	pp.add_child(chart)
	map_area = Control.new()
	map_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_area.clip_contents = true
	chart.add_child(map_area)
	preview = MapView.new()
	map_area.add_child(preview)
	info = FM.caption("", 14)
	info.clip_text = true
	chart.add_child(info)
	# ---- foot: always on screen
	var start := FM.button("Start game", _start, "btn_red", 20)
	start.custom_minimum_size = Vector2(220, 46)
	var foot := FM.row([FM.button("Back", func(): App.goto("res://ui/landing.tscn"), "btn", 17),
		FM.button("Redraw the map", _preview, "btn", 17), start], 14)
	foot.alignment = BoxContainer.ALIGNMENT_END
	page.add_child(foot)
	_rebuild_seats()
	map_area.resized.connect(_fit_preview)
	_preview.call_deferred()


func _column(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	parent.add_child(v)
	return v


func _name(text: String) -> Label:
	var l := UIKit.label(text)
	l.custom_minimum_size = Vector2(label_w, 0)
	return l


func _rebuild_seats() -> void:
	for c in seat_rows.get_children():
		c.queue_free()
	seat_rows.add_child(FM.heading("The seats", 20))
	var nations: Array = _nations()
	var v66: bool = App.edition == GameEdition.V66
	while seat_cfg.size() < seats:
		# V6.6 has no computer players yet, so people hold every seat unless one is left idle
		seat_cfg.append({"kind": "human" if seat_cfg.is_empty() or v66 else "cpu", "difficulty": App.settings["difficulty"], "civ": "", "focus": ""})
	for i in seats:
		var c: Dictionary = seat_cfg[i]
		var kind := UIKit.option(["Human", "Idle" if v66 else "CPU"], 0 if c["kind"] == "human" else 1, func(k): c["kind"] = "human" if k == 0 else "cpu")
		var diff := UIKit.option(["Easy", "Normal", "Hard"], DIFFS.find(c["difficulty"]), func(k): c["difficulty"] = DIFFS[k])
		var civ := UIKit.option(["Random nation"] + nations, 0 if c["civ"] == "" else nations.find(c["civ"]) + 1, func(k): c["civ"] = "" if k == 0 else nations[k - 1])
		var foci := ["build", "explore", "trade", "war"]
		var focus := UIKit.option(["Random focus" if App.edition == GameEdition.V65 else "Random plan", "Build", "Explore", "Trade", "War"], 0 if c["focus"] == "" else foci.find(c["focus"]) + 1, func(k): c["focus"] = "" if k == 0 else foci[k - 1])
		var sw := ColorRect.new()
		sw.color = GameState.NATION_COLORS[i]
		sw.custom_minimum_size = Vector2(22, 22)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		kind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if v66:          # neither plays any part without a computer player
			diff.free()
			focus.free()
			seat_rows.add_child(UIKit.row([sw, UIKit.label("Seat %d" % (i + 1)), kind, civ]))
			continue
		seat_rows.add_child(UIKit.row([sw, UIKit.label("Seat %d" % (i + 1)), kind, diff, focus]))


## The nations a seat can be given: V6.6 has its four test nations.
func _nations() -> Array:
	var out: Array = Data66.table("nations").get("order", []).duplicate() if App.edition == GameEdition.V66 else []
	if out.is_empty():
		out = Content.table("NATIONS").keys()
	out.sort()
	return out


func _make_setup() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_edit.text)
	var nations: Array = _nations()
	var taken: Array = seat_cfg.slice(0, seats).map(func(c): return c["civ"]).filter(func(x): return x != "")
	var pool: Array = nations.filter(func(x): return not taken.has(x))
	var civs: Array = []
	var foci: Array = []
	var kinds: Array = []
	for i in seats:
		var c: Dictionary = seat_cfg[i]
		var civ: String = c["civ"]
		if civ == "" or civs.has(civ):
			civ = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		civs.append(civ)
		foci.append(c["focus"] if c["focus"] != "" else ["build", "explore", "trade", "war"][rng.randi_range(0, 3)])
		kinds.append({"kind": c["kind"], "peer": 1 if c["kind"] == "human" else 0, "difficulty": c["difficulty"]})
	return {"edition": App.edition, "seats": seats, "seed": int(seed_edit.text), "rounds": rounds, "world": world.duplicate(), "rules": rules_opts.duplicate(), "seat_kinds": kinds,
		"civs": civs, "foci": foci, "difficulty": App.settings["difficulty"]}


func _preview() -> void:
	var m := Match.from_setup(_make_setup())
	var w := {"W": m.state.W, "H": m.state.H, "regions": m.state.region_names.map(func(n): return m.state.regions[n])}
	preview_state = m.state
	Names.use(m.state)
	preview.state = preview_state
	preview.sea_center.clear()
	_fit_preview()
	var kinds := {}
	for r in w["regions"]:
		kinds[r["kind"]] = kinds.get(r["kind"], 0) + 1
	info.text = "%d x %d map, %d regions: %d empty, %d old kingdom, %d free city, %d great power; %d rivers, %d lakes" % [w["W"], w["H"], w["regions"].size(), kinds.get("wild", 0), kinds.get("kingdom", 0) + kinds.get("militarist", 0), m.state.cities.size(), kinds.get("gp", 0), m.state.river_list.size(), m.state.lakes.size()]


func _fit_preview() -> void:
	if preview_state == null:
		return
	var room := map_area.size
	preview.hex_size = maxf(3.0, minf(room.x / (1.7320508 * (preview_state.W + 0.5)), room.y / (1.5 * preview_state.H + 0.5)))
	preview.sea_center.clear()
	preview.position = Vector2(maxf(0.0, (room.x - preview.hex_size * 1.7320508 * (preview_state.W + 0.5)) * 0.5), maxf(0.0, (room.y - preview.hex_size * (1.5 * preview_state.H + 0.5)) * 0.5))
	preview.queue_redraw()


func _start() -> void:
	var s := _make_setup()
	var humans: Array = []
	for i in seats:
		if s["seat_kinds"][i]["kind"] == "human":
			humans.append(i)
	if App.edition == GameEdition.V66:       # no deal: the four nations are already set
		App.new_game(s, humans)
		return
	# deal the nations: each seat sees three (two at 7-8 seats) and picks one on the choosing screen
	s["offers"] = Match.deal(seats, int(seed_edit.text))
	s["civs"] = []
	App.choose_setup = s
	App.choose_humans = humans
	App.goto("res://ui/choose.tscn")
