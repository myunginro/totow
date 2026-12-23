## Game setup: seats (human or CPU, difficulty, nation, focus), rounds, seed, and world generation options with a preview.
extends Control

var seats := 6
var rounds := 18
var seed_edit: LineEdit
var world := {"size": "standard", "land_frac": 0.58, "far_frac": 0.45, "islands": 3, "minors": 2.2, "great_powers": -1, "ocean_gap": 3,
	"coast_rough": 1.0, "bays": 6, "peninsulas": 3}
var rules_opts := {"territories": true, "terrain": true, "mountainousness": 1.0, "river_density": 1.0, "lake_density": 1.0}
var seat_rows: VBoxContainer
var seat_cfg: Array = []
var preview: MapView
var preview_state: GameState
var info: Label
const SIZES := ["small", "standard", "large", "huge"]
const DIFFS := ["easy", "normal", "hard"]


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIKit.backdrop(self)
	Content.load_all()
	var root := HBoxContainer.new()
	root.position = Vector2(30, 30)
	root.add_theme_constant_override("separation", 20)
	add_child(root)
	# ---- left: game and world options
	var left := PanelContainer.new()
	left.custom_minimum_size = Vector2(520, 820)
	root.add_child(left)
	var lsc := ScrollContainer.new()
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(lsc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lsc.add_child(v)
	v.add_child(UIKit.label("New game", 28))
	var seats_spin := SpinBox.new()
	seats_spin.min_value = 4
	seats_spin.max_value = 8
	seats_spin.value = seats
	seats_spin.value_changed.connect(func(x):
		seats = int(x)
		_rebuild_seats())
	v.add_child(UIKit.row([UIKit.label("Nations"), seats_spin]))
	var rounds_spin := SpinBox.new()
	rounds_spin.min_value = 10
	rounds_spin.max_value = 30
	rounds_spin.value = rounds
	rounds_spin.value_changed.connect(func(x): rounds = int(x))
	v.add_child(UIKit.row([UIKit.label("Rounds"), rounds_spin]))
	v.add_child(UIKit.row([UIKit.label("Rounds end"), UIKit.option(["When everyone is ready", "On a 2-minute timer", "On a 4-minute timer"], 0, func(i):
		rules_opts["round_mode"] = "ready" if i == 0 else "timed"
		rules_opts["plan_seconds"] = [120, 120, 240][i])]))
	seed_edit = LineEdit.new()
	seed_edit.text = str(randi() % 100000)
	seed_edit.custom_minimum_size = Vector2(120, 0)
	v.add_child(UIKit.row([UIKit.label("Map seed"), seed_edit, UIKit.button("Random", func(): seed_edit.text = str(randi() % 100000))]))
	v.add_child(UIKit.label("World", 20))
	v.add_child(UIKit.row([UIKit.label("Map size"), UIKit.option(["Small", "Standard", "Large", "Huge"], 1, func(i): world["size"] = SIZES[i])]))
	v.add_child(_slider_row("Land share of the home continent", 0.42, 0.72, 0.02, "land_frac"))
	v.add_child(_slider_row("Far shores (0 = none)", 0.0, 0.7, 0.05, "far_frac"))
	v.add_child(_slider_row("Ocean gap to the far shores", 2, 6, 1, "ocean_gap"))
	v.add_child(_slider_row("Islands", 0, 10, 1, "islands"))
	v.add_child(_slider_row("City-states per nation", 0.5, 4.0, 0.1, "minors"))
	v.add_child(UIKit.row([UIKit.label("Great powers"), UIKit.option(["Auto", "None", "1", "2", "3"], 0, func(i): world["great_powers"] = i - 1)]))
	v.add_child(_slider_row("Coast roughness", 0.0, 2.0, 0.1, "coast_rough"))
	v.add_child(_slider_row("Bays", 0, 15, 1, "bays"))
	v.add_child(_slider_row("Peninsulas", 0, 8, 1, "peninsulas"))
	v.add_child(UIKit.label("Terrain", 20))
	var tcb := CheckBox.new()
	tcb.text = "Territories (regions split 2-5 ways)"
	tcb.button_pressed = true
	tcb.toggled.connect(func(on): rules_opts["territories"] = on)
	var tcb2 := CheckBox.new()
	tcb2.text = "Terrain, rivers and lakes"
	tcb2.button_pressed = true
	tcb2.toggled.connect(func(on): rules_opts["terrain"] = on)
	v.add_child(UIKit.row([tcb, tcb2]))
	v.add_child(_slider_row("Mountainousness", 0.0, 2.0, 0.1, "mountainousness", rules_opts))
	v.add_child(_slider_row("River density", 0.0, 3.0, 0.1, "river_density", rules_opts))
	v.add_child(_slider_row("Lake density", 0.0, 3.0, 0.1, "lake_density", rules_opts))
	v.add_child(UIKit.button("Preview map", _preview))
	info = UIKit.label("", 14)
	v.add_child(info)
	v.add_child(UIKit.row([UIKit.button("Start game", _start, 160), UIKit.button("Back", func(): App.goto("res://ui/landing.tscn"))]))
	# ---- right: seats and preview
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 12)
	root.add_child(right)
	var sp := PanelContainer.new()
	sp.custom_minimum_size = Vector2(980, 330)
	right.add_child(sp)
	seat_rows = VBoxContainer.new()
	sp.add_child(seat_rows)
	var pp := PanelContainer.new()
	pp.custom_minimum_size = Vector2(980, 470)
	pp.clip_contents = true
	right.add_child(pp)
	preview = MapView.new()
	preview.position = Vector2(10, 10)
	pp.add_child(preview)
	_rebuild_seats()


func _slider_row(text: String, a: float, b: float, step: float, key: String, into: Dictionary = {}) -> HBoxContainer:
	var dst: Dictionary = into if not into.is_empty() else world
	var val := UIKit.label("%.2f" % dst[key] if step < 1 else str(int(dst[key])))
	val.custom_minimum_size = Vector2(50, 0)
	var sl := UIKit.slider(a, b, step, float(dst[key]), func(x):
		dst[key] = x
		val.text = "%.2f" % x if step < 1 else str(int(x)))
	var l := UIKit.label(text)
	l.custom_minimum_size = Vector2(250, 0)
	return UIKit.row([l, sl, val])


func _rebuild_seats() -> void:
	for c in seat_rows.get_children():
		c.queue_free()
	seat_rows.add_child(UIKit.label("Seats", 20))
	var nations: Array = Content.table("NATIONS").keys()
	nations.sort()
	while seat_cfg.size() < seats:
		seat_cfg.append({"kind": "human" if seat_cfg.is_empty() else "cpu", "difficulty": App.settings["difficulty"], "civ": "", "focus": ""})
	for i in seats:
		var c: Dictionary = seat_cfg[i]
		var kind := UIKit.option(["Human (this computer)", "CPU"], 0 if c["kind"] == "human" else 1, func(k): c["kind"] = "human" if k == 0 else "cpu")
		var diff := UIKit.option(["Easy", "Normal", "Hard"], DIFFS.find(c["difficulty"]), func(k): c["difficulty"] = DIFFS[k])
		var civ := UIKit.option(["Random nation"] + nations, 0 if c["civ"] == "" else nations.find(c["civ"]) + 1, func(k): c["civ"] = "" if k == 0 else nations[k - 1])
		var foci := ["build", "explore", "trade", "war"]
		var focus := UIKit.option(["Random plan", "Build", "Explore", "Trade", "War"], 0 if c["focus"] == "" else foci.find(c["focus"]) + 1, func(k): c["focus"] = "" if k == 0 else foci[k - 1])
		var sw := ColorRect.new()
		sw.color = GameState.NATION_COLORS[i]
		sw.custom_minimum_size = Vector2(22, 22)
		seat_rows.add_child(UIKit.row([sw, UIKit.label("Seat %d" % (i + 1)), kind, diff, focus]))


func _make_setup() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_edit.text)
	var nations: Array = Content.table("NATIONS").keys()
	nations.sort()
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
	return {"seats": seats, "seed": int(seed_edit.text), "rounds": rounds, "world": world.duplicate(), "rules": rules_opts.duplicate(), "seat_kinds": kinds,
		"civs": civs, "foci": foci, "difficulty": App.settings["difficulty"]}


func _preview() -> void:
	var m := Match.from_setup(_make_setup())
	var w := {"W": m.state.W, "H": m.state.H, "regions": m.state.region_names.map(func(n): return m.state.regions[n])}
	preview_state = m.state
	preview.state = preview_state
	preview.sea_center.clear()
	preview.hex_size = min(950.0 / (1.7320508 * (w["W"] + 0.5)), 450.0 / (1.5 * w["H"] + 0.5))
	preview.queue_redraw()
	var kinds := {}
	for r in w["regions"]:
		kinds[r["kind"]] = kinds.get(r["kind"], 0) + 1
	info.text = "%d x %d map, %d regions: %d empty, %d city-state, %d great power; %d rivers, %d lakes" % [w["W"], w["H"], w["regions"].size(), kinds.get("wild", 0), kinds.get("kingdom", 0) + kinds.get("militarist", 0), kinds.get("gp", 0), m.state.river_list.size(), m.state.lakes.size()]


func _start() -> void:
	var s := _make_setup()
	var humans: Array = []
	for i in seats:
		if s["seat_kinds"][i]["kind"] == "human":
			humans.append(i)
	# deal the nations: each seat sees three (two at 7-8 seats) and picks one on the choosing screen
	s["offers"] = Match.deal(seats, int(seed_edit.text))
	s["civs"] = []
	App.choose_setup = s
	App.choose_humans = humans
	App.goto("res://ui/choose.tscn")
