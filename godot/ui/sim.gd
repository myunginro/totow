## Simulation lab: run CPU games inside the engine (one at a time or in batches), save and load them,
## step through any game turn by turn with its log, and see (and export) the board at any moment.
## Saved games from the normal Save menu open here too: the lab re-runs their commands.
extends Control

const Names := preload("res://ui/names.gd")
const Developments := preload("res://core/v4/developments.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const PeopleView := preload("res://ui/people_view.gd")
const TREATY_ICON := {"Non-aggression": "peace", "Open Border": "alliance", "Spare": "raze", "Withdraw": "move", "Embargoed": "embargo", "Peace": "peace"}

var sim_dir: String:
	get:
		return GameEdition.sim_dir(App.edition)
const DIFFS := ["normal", "hard", "easy", "mixed"]
const SIZES := ["small", "standard", "large", "huge"]

var rec: SimRecord
var frame := 0
var playing := false
var play_t := 0.0
var sel_region := ""
var only_major := false

# config
var seats_spin: SpinBox
var seed_edit: LineEdit
var rounds_spin: SpinBox
var size_opt: OptionButton
var diff_opt: OptionButton
var batch_spin: SpinBox
var name_edit: LineEdit
var load_opt: OptionButton
# view
var map_holder: Control
var map3d: Map3D
var map2d: MapView
var slider: HSlider
var frame_label: Label
var status_label: Label
var chart: SimChart
var tabs: TabContainer
var panes := {}
var batch_box: VBoxContainer
var speed_opt: OptionButton
# background work
var thread: Thread
var progress := 0.0
var job := ""
var batch_results: Array = []
var view_rules = null             # rules bound to the frame on screen


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Content.load_all()
	UIKit.backdrop(self)
	var vp := get_viewport_rect().size
	# ---- left: configuration, batches, saved sims
	var left := PanelContainer.new()
	left.position = Vector2(8, 8)
	left.size = Vector2(300, vp.y - 16)
	add_child(left)
	var ls := ScrollContainer.new()
	left.add_child(ls)
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.custom_minimum_size = Vector2(276, 0)
	lv.add_theme_constant_override("separation", 6)
	ls.add_child(lv)
	lv.add_child(FM.heading("Simulation lab", 20))
	seats_spin = _spin(4, 8, 6)
	lv.add_child(UIKit.row([UIKit.label("Nations", 14), seats_spin]))
	seed_edit = LineEdit.new()
	seed_edit.text = "6000"
	seed_edit.custom_minimum_size = Vector2(90, 0)
	lv.add_child(UIKit.row([UIKit.label("Seed", 14), seed_edit, UIKit.button("Random", func(): seed_edit.text = str(randi() % 100000))]))
	rounds_spin = _spin(6, 30, 14)
	lv.add_child(UIKit.row([UIKit.label("Rounds", 14), rounds_spin]))
	size_opt = UIKit.option(["Small", "Standard", "Large", "Huge"], 1, func(_i): pass)
	lv.add_child(UIKit.row([UIKit.label("Map", 14), size_opt]))
	diff_opt = UIKit.option(["All normal", "All hard", "All easy", "Mixed"], 0, func(_i): pass)
	lv.add_child(UIKit.row([UIKit.label("CPUs", 14), diff_opt]))
	lv.add_child(UIKit.button("Run one game", _run_one))
	batch_spin = _spin(2, 200, 10)
	lv.add_child(UIKit.row([UIKit.button("Run batch", _run_batch), batch_spin, UIKit.label("games", 14)]))
	status_label = UIKit.label("", 13, FM.RED)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(270, 0)
	lv.add_child(status_label)
	lv.add_child(FM.heading("Save and load", 18))
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "name"
	lv.add_child(UIKit.row([name_edit, UIKit.button("Save", _save)]))
	load_opt = OptionButton.new()
	load_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_child(UIKit.row([load_opt, UIKit.button("Open", _load)]))
	lv.add_child(UIKit.button("Back to menu", func(): App.goto("res://ui/landing.tscn")))
	lv.add_child(FM.heading("Batch", 18))
	batch_box = VBoxContainer.new()
	lv.add_child(batch_box)
	_refresh_saves()
	# ---- centre: map, timeline, chart
	var cx := 316.0
	var cw := vp.x - cx - 448
	map_holder = Control.new()
	map_holder.position = Vector2(cx, 8)
	map_holder.size = Vector2(cw, vp.y - 340)
	map_holder.clip_contents = true
	add_child(map_holder)
	var bar := PanelContainer.new()
	bar.position = Vector2(cx, vp.y - 300)
	bar.size = Vector2(cw, 100)
	add_child(bar)
	var bv := VBoxContainer.new()
	bar.add_child(bv)
	slider = HSlider.new()
	slider.min_value = 0
	slider.step = 1
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v): _show(int(v)))
	bv.add_child(slider)
	frame_label = FM.italic("Fig. 1. No game loaded.", 15)
	frame_label.position = Vector2(cx + 8, vp.y - 328)
	add_child(frame_label)
	speed_opt = UIKit.option(["1 turn/s", "4 turns/s", "1 round/s"], 1, func(_i): pass)
	var transport := HFlowContainer.new()
	bv.add_child(transport)
	for c in [UIKit.button("|<", func(): _show(0)), UIKit.button("< round", func(): _jump_round(-1)),
		UIKit.button("<", func(): _show(frame - 1)), UIKit.button("Play / pause", func(): playing = not playing),
		UIKit.button(">", func(): _show(frame + 1)), UIKit.button("round >", func(): _jump_round(1)),
		UIKit.button(">|", func(): if rec: _show(rec.frames.size() - 1)), speed_opt, UIKit.button("Export PNG", _export)]:
		transport.add_child(c)
	chart = SimChart.new()
	chart.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chart.position = Vector2(cx, vp.y - 192)
	chart.size = Vector2(cw, 184)
	chart.clicked_round.connect(func(r): _jump_to_round(r))
	add_child(chart)
	# ---- right: inspector tabs
	tabs = TabContainer.new()
	tabs.position = Vector2(vp.x - 440, 8)
	tabs.size = Vector2(432, vp.y - 16)
	tabs.add_theme_font_size_override("font_size", 14)
	add_child(tabs)
	for nm in ["Scores", "Log", "Nations", "Region", "Stats"]:
		var sc := ScrollContainer.new()
		sc.name = nm
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(box)
		tabs.add_child(sc)
		panes[nm] = box


func _spin(a: int, b: int, v: int) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = a
	s.max_value = b
	s.value = v
	return s


func _setup_from_ui(seed: int) -> Dictionary:
	return SimRecord.cpu_setup(int(seats_spin.value), seed, int(rounds_spin.value), {"size": SIZES[size_opt.selected]},
		DIFFS[diff_opt.selected]).merged({"edition": App.edition})


# ------------------------------------------------------------------ running (in a thread)
func _busy() -> bool:
	return thread != null and thread.is_alive()


func _run_one() -> void:
	if _busy():
		return
	var s := _setup_from_ui(int(seed_edit.text))
	job = "Running game (seed %s)" % seed_edit.text
	thread = Thread.new()
	thread.start(func():
		var r := SimRecord.new()
		r.run(s, [], true, func(x): progress = x)
		return r)


func _run_batch() -> void:
	if _busy():
		return
	var n := int(batch_spin.value)
	var seed0 := int(seed_edit.text)
	var setups: Array = []
	for g in n:
		setups.append(_setup_from_ui(seed0 + g))
	job = "Batch of %d games" % n
	batch_results.clear()
	thread = Thread.new()
	thread.start(func():
		var out: Array = []
		for g in setups.size():
			var r := SimRecord.new()
			r.run(setups[g], [], false)
			out.append({"setup": setups[g], "summary": r.summary, "ms": r.ms})
			progress = float(g + 1) / setups.size()
		return out)


func _load() -> void:
	if _busy() or load_opt.item_count == 0:
		return
	var path: String = load_opt.get_item_metadata(load_opt.selected)
	job = "Re-running " + path.get_file()
	thread = Thread.new()
	thread.start(func(): return SimRecord.load_file(path, func(x): progress = x))


func _process(delta: float) -> void:
	if thread != null:
		if thread.is_alive():
			status_label.text = "%s… %d%%" % [job, int(progress * 100)]
		else:
			var res = thread.wait_to_finish()
			thread = null
			progress = 0.0
			if res is SimRecord:
				_open(res)
				status_label.text = "Done in %.1f s. %s wins (%s) by %d VP." % [res.ms / 1000.0, res.summary["winner_civ"], res.summary["winner_focus"], res.summary["gap"]]
			elif res is Array:
				batch_results = res
				_show_batch()
				status_label.text = "Batch done."
			else:
				status_label.text = "Could not open that file."
	if playing and rec != null:
		play_t += delta
		var per: float = [1.0, 0.25, 1.0][speed_opt.selected]
		if play_t >= per:
			play_t = 0.0
			if speed_opt.selected == 2:
				_jump_round(1)
			else:
				_show(frame + 1)
			if frame >= rec.frames.size() - 1:
				playing = false


# ------------------------------------------------------------------ viewing
func _open(r: SimRecord) -> void:
	rec = r
	name_edit.text = r.name if r.name != "" else "seed%d_%dp" % [int(r.setup["seed"]), int(r.setup["seats"])]
	for c in map_holder.get_children():
		c.queue_free()
	map3d = null
	map2d = null
	var first: GameState = r.frames[0]["state"]
	Names.use(first)
	if App.settings["map_view"] == "3d":
		map3d = Map3D.new()
		map3d.size = map_holder.size
		map_holder.add_child(map3d)
		map3d.setup(first)
		map3d.region_clicked.connect(_on_region)
	else:
		map2d = MapView.new()
		map2d.state = first
		map2d.hex_size = min((map_holder.size.x - 20) / (1.7320508 * (first.W + 0.5)), (map_holder.size.y - 10) / (1.5 * first.H + 0.5))
		map2d.region_clicked.connect(_on_region)
		map_holder.add_child(map2d)
	slider.max_value = r.frames.size() - 1
	chart.curves = r.vp_curves()
	chart.colors = first.players.map(func(p): return p.color)
	chart.queue_redraw()
	frame = -1
	_show(r.frames.size() - 1)
	_fill_stats()


func _show(i: int) -> void:
	if rec == null:
		return
	i = clampi(i, 0, rec.frames.size() - 1)
	if i == frame:
		return
	frame = i
	slider.set_value_no_signal(i)
	var fr: Dictionary = rec.frames[i]
	var st: GameState = fr["state"]
	Names.use(st)
	frame_label.text = "%s  (%d/%d)" % [fr["label"], i, rec.frames.size() - 1]
	if map3d:
		map3d.show_state(st, sel_region)
	if map2d:
		map2d.state = st
		map2d.selected = sel_region
		map2d.queue_redraw()
	chart.marker = st.turn
	chart.queue_redraw()
	_fill_scores(st)
	_fill_log(i)
	_fill_nations(st)
	_fill_region(st)


func _jump_round(d: int) -> void:
	if rec == null:
		return
	var r: int = rec.frames[frame]["state"].turn + d
	_jump_to_round(r)


func _jump_to_round(r: int) -> void:
	for j in rec.frames.size():
		if rec.frames[j]["state"].turn >= r:
			_show(j)
			return
	_show(rec.frames.size() - 1)


func _on_region(n: String) -> void:
	sel_region = n
	var f := frame
	frame = -1
	_show(f)
	tabs.current_tab = 3


func _clear(box: Control) -> void:
	for c in box.get_children():
		c.queue_free()


func _wrap(t: String, size := 13, col := UIKit.INK) -> Label:
	var l := UIKit.label(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(380, 0)
	return l


func _wrap_w(w: int, t: String, size := 12) -> Label:
	var l := _wrap(t, size)
	l.custom_minimum_size = Vector2(w, 0)
	return l


## The rules bound to one frame's state, for what is derived from it (estates, war score, walls, strength).
func _rules_for(st: GameState):
	if view_rules == null or view_rules.s != st:
		if view_rules != null:
			view_rules.dispose()
		view_rules = Rules.new(st)
	return view_rules


## An icon and a short figure; hovering names it.
func _chip(icon: String, text: String, tip: String, col := UIKit.INK) -> Control:
	var row := FM.row([FM.icon_rect(icon, 18), UIKit.label(text, 13, col)], 3)
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	return row


func _flow(children: Array) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 10)
	f.custom_minimum_size = Vector2(380, 0)
	for c in children:
		f.add_child(c)
	return f


## Label, bar, number: one row of a three-column grid.
func _bar(grid: GridContainer, label: String, value: float, full: float, tint: Color, shown: String = "") -> void:
	grid.add_child(UIKit.label(label, 12))
	grid.add_child(FM.meter(value, full, tint, Vector2(150, 11)))
	grid.add_child(UIKit.label(shown if shown != "" else str(int(value)), 12, FM.RED if value < 0 else UIKit.INK))


func _grid(columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 2)
	return g


func _head(box: Control, p: PlayerState, right: String) -> void:
	var sw := ColorRect.new()
	sw.color = p.color
	sw.custom_minimum_size = Vector2(6, 26)
	var crest := TextureRect.new()
	crest.texture = ArtMap.crest(p.civ)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.custom_minimum_size = Vector2(26, 26)
	box.add_child(FM.row([sw, crest, UIKit.label(p.civ, 16), FM.italic(right, 14)], 6))


func _fill_scores(st: GameState) -> void:
	var box: VBoxContainer = panes["Scores"]
	_clear(box)
	var rules = _rules_for(st)
	var target := int(rules.q["targets"].get(str(st.seats), 18))
	var ps: Array = st.players.duplicate()
	ps.sort_custom(func(a, b): return a.vp > b.vp)
	for p in ps:
		_head(box, p, "%d / %d" % [p.vp, target])
		box.add_child(FM.meter(p.vp, target, p.color, Vector2(380, 12)))
		var grid := _grid(3)
		var sources: Array = p.vp_src.keys()
		sources.sort_custom(func(a, b): return p.vp_src[a] > p.vp_src[b])
		for k in sources:
			_bar(grid, str(k), float(p.vp_src[k]), 8.0, FM.GOLD)
		box.add_child(grid)


func _fill_log(i: int) -> void:
	var box: VBoxContainer = panes["Log"]
	_clear(box)
	var cb := CheckBox.new()
	cb.text = "Hide musters and routes"
	cb.button_pressed = only_major
	cb.add_theme_color_override("font_color", FM.INK)
	cb.toggled.connect(func(on):
		only_major = on
		_fill_log(frame))
	box.add_child(cb)
	box.add_child(UIKit.label("This turn", 16))
	var now := rec.lines_of(i)
	for l in now:
		if only_major and _minor(l):
			continue
		box.add_child(_wrap(Names.prose(l), 13, FM.INK))
	if now.is_empty():
		box.add_child(_wrap("(nothing logged)", 12))
	box.add_child(UIKit.label("Earlier", 16))
	var a: int = rec.frames[i - 1]["log_n"] if i > 0 else 0
	var old: Array = rec.log.slice(max(0, a - 150), a)
	old.reverse()
	for l in old:
		if only_major and _minor(l):
			continue
		box.add_child(_wrap(Names.prose(l), 12))


func _minor(line: String) -> bool:
	return line.contains(" raises ") or line.contains(" sends a ")


func _fill_nations(st: GameState) -> void:
	var box: VBoxContainer = panes["Nations"]
	_clear(box)
	var rules = _rules_for(st)
	for p in st.players:
		_head(box, p, "%s · %s" % [p.focus, p.personality.get("difficulty", "?")])
		box.add_child(_flow([
			_chip("gold", str(int(p.gold)), "Gold"), _chip("works", str(int(p.works)), "Works"),
			_chip("grain", str(int(p.stock.get("Grain", 0))), "Grain"), _chip("steel", str(int(p.stock.get("Materiel", 0))), "Materiel"),
			_chip("lux", str(int(p.stock.get("Luxuries", 0))), "Luxuries"), _chip("fuel", str(int(p.stock.get("Fuel", 0))), "Fuel"), _chip("reputation", str(p.reputation), "Reputation")]))
		var armies: Array = st.armies.filter(func(a): return a["owner"] == p.pid)
		var units := 0
		var strength := 0.0
		for a in armies:
			units += a["units"].size()
			strength += rules.war.strength(a["units"])
		var ships := 0
		for f in st.fleets:
			if f["owner"] == p.pid:
				ships += f["ships"].size()
		var cards: Array = p.all_cards()
		var issues := cards.filter(func(c): return str(c).begins_with("I:")).size()
		var forces: Array = [
			_chip("infantry", "%d in %d · %d" % [units, armies.size(), roundi(strength)], "Units, armies, strength"),
			_chip("ship", str(ships), "Ships"),
			FM.italic("%d lands · %d routes · %d cards" % [rules.territories_of(p.pid).size(), rules.active_routes(p).size(), cards.size()], 13)]
		if not st.owned(p.pid).is_empty():
			forces.append(_chip("morale", "%.1f" % rules.morale.national(p), "National morale, 0 to 4"))
		for t in p.titles:
			forces.append(_chip("favour", t, rules.titles.data(t)["text"]))
		if issues > 0:
			forces.append(UIKit.label("%d issues" % issues, 13, FM.RED))
		box.add_child(_flow(forces))
		var ties: Array = []
		for foe in rules.wars_of(p.pid):
			var who: String = st.players[foe].civ if foe is int else Names.kingdom(foe)
			var score := "" if not foe is int else " %d:%d" % [rules.dip.war_score(p.pid, foe), rules.dip.war_score(foe, p.pid)]
			ties.append(_chip("war", who + score, "At war; war score", FM.RED))
		for t in st.treaties:
			if t["kind"] in TREATY_ICON and (t["a"] == p.pid or t["b"] == p.pid):
				var other: int = t["b"] if t["a"] == p.pid else t["a"]
				ties.append(_chip(TREATY_ICON[t["kind"]], st.players[other].civ, "%s, to round %d" % [t["kind"], t["until"]]))
		if not ties.is_empty():
			box.add_child(_flow(ties))
		var grid := _grid(3)
		for e in rules.est.view(p):
			_bar(grid, e["estate"], float(e["favour"]), 5.0, FM.RED if e["favour"] <= 1 else (FM.GREEN if e["favour"] >= 4 else FM.GOLD), e["mood"])
			grid.get_child(grid.get_child_count() - 3).tooltip_text = "%s %d/%d" % [e["objective"], e["progress"], e["need"]] if e["objective"] != "" else ""
			grid.get_child(grid.get_child_count() - 3).mouse_filter = Control.MOUSE_FILTER_STOP
		box.add_child(grid)
		box.add_child(FM.rule())


func _fill_region(st: GameState) -> void:
	var box: VBoxContainer = panes["Region"]
	_clear(box)
	if sel_region == "" or not st.regions.has(sel_region):
		box.add_child(_wrap("Click a region on the map.", 13))
		return
	var rules = _rules_for(st)
	var r: Dictionary = st.regions[sel_region]
	box.add_child(UIKit.label(Names.place(sel_region), 20))
	if int(r["owner"]) >= 0:
		_head(box, st.players[r["owner"]], "")
	else:
		box.add_child(FM.italic(Names.kingdom(r["npc"]) if r["npc"] != "" else "Wild land", 15))
	var tids: Array = r.get("terr", {}).keys()
	tids.sort()
	var grid := _grid(3)
	for tid in tids:
		grid.add_child(UIKit.label("%s · %d" % [Developments.look(st, tid), rules.ppl.count(tid)], 13))
		var built: Array = []
		for d in PeopleView.standing(st, tid):
			built.append(d["id"] + (" (ruin)" if d["ruin"] else ""))
		grid.add_child(UIKit.label(", ".join(built) if not built.is_empty() else "—", 12))
		var marks: Array = []
		if st.occ.has(tid):
			marks.append("occupied by " + st.players[st.occ[tid]].civ)
		if st.restless.has(tid):
			marks.append("restless")
		if st.T[tid].has("rift"):
			marks.append("Rift %d" % st.T[tid]["rift"]["strength"])
		if st.T[tid].get("circle", {}).get("found", false):
			marks.append(st.T[tid]["circle"]["name"])
		if st.wonders.has(tid) and st.wonders[tid]["found"]:
			marks.append(st.wonders[tid]["name"] + (" (restored)" if st.wonders[tid]["restored"] else ""))
		var walls: int = rules.war.walls(tid)
		if walls > 0:
			marks.append("walls %d" % walls)
		grid.add_child(UIKit.label(", ".join(marks), 12, FM.RED))
	box.add_child(grid)
	for a in st.armies:
		if a.get("ter", "") in tids and not a["units"].is_empty() and a["owner"] >= 0:
			box.add_child(UnitCard.army(rules, a, true, "Army of " + st.players[a["owner"]].civ))
	box.add_child(UIKit.label("History", 16))
	for l in rec.log.slice(0, rec.frames[frame]["log_n"]):
		if l.contains(Names.place(sel_region)):
			box.add_child(_wrap(Names.prose(l), 12))


func _fill_stats() -> void:
	var box: VBoxContainer = panes["Stats"]
	_clear(box)
	var first := "-"
	for fr in rec.frames:
		if not fr["state"].wars.is_empty():
			first = str(fr["state"].turn)
			break
	box.add_child(_wrap("First war seen in round %s." % first, 13))
	var st: Dictionary = rec.summary.get("stats", {})
	var keys: Array = st.keys().filter(func(k): return st[k] is float or st[k] is int)
	keys.sort()
	var top := 1.0
	for k in keys:
		top = maxf(top, float(st[k]))
	var grid := _grid(3)
	for k in keys:
		_bar(grid, str(k), float(st[k]), top, FM.GOLD)
	box.add_child(grid)


# ------------------------------------------------------------------ batch
func _show_batch() -> void:
	_clear(batch_box)
	var n := batch_results.size()
	if n == 0:
		return
	var seats: int = int(batch_results[0]["setup"]["seats"])
	var by_focus := {}
	var by_diff := {}
	var close := 0
	var gap := 0.0
	var vp := 0.0
	var ms := 0
	for g in batch_results:
		var s: Dictionary = g["summary"]
		ms += g["ms"]
		gap += s["gap"]
		if s["gap"] <= 3:
			close += 1
		for p in s["players"]:
			vp += p["vp"]
			for pair in [[by_focus, p["focus"]], [by_diff, p["difficulty"]]]:
				var d: Dictionary = pair[0]
				if not d.has(pair[1]):
					d[pair[1]] = [0, 0]
				d[pair[1]][0] += 1
				if p["pid"] == s["winner"]:
					d[pair[1]][1] += 1
	batch_box.add_child(_wrap_w(270, "%d games, %.1f s each. Mean VP %.1f, winner gap %.1f, close (≤3) %d%%." % [n, ms / 1000.0 / n, vp / (n * seats), gap / n, 100 * close / n], 12))
	for pair in [["Win rate vs fair share, by plan", by_focus], ["By difficulty", by_diff]]:
		batch_box.add_child(UIKit.label(pair[0], 14))
		for k in pair[1]:
			var e: Array = pair[1][k]
			batch_box.add_child(UIKit.label("  %s: %.2f× (%d seats)" % [k, float(e[1]) / e[0] * seats, e[0]], 12))
	batch_box.add_child(UIKit.label("Games (click to open)", 14))
	for g in batch_results:
		var s: Dictionary = g["summary"]
		var setup: Dictionary = g["setup"]
		var gb := UIKit.button("Seed %d: %s (%s) by %d" % [setup["seed"], s["winner_civ"], s["winner_focus"], s["gap"]], func():
			if _busy():
				return
			job = "Re-running seed %d" % setup["seed"]
			thread = Thread.new()
			thread.start(func():
				var r := SimRecord.new()
				r.run(setup, [], true, func(x): progress = x)
				return r))
		gb.clip_text = true
		gb.custom_minimum_size = Vector2(270, 0)
		batch_box.add_child(gb)


# ------------------------------------------------------------------ files
func _refresh_saves() -> void:
	load_opt.clear()
	for dir in [sim_dir, GameEdition.save_dir(App.edition)]:
		var d := DirAccess.open(dir)
		if d == null:
			continue
		for f in d.get_files():
			if f.ends_with(".json"):
				load_opt.add_item(("sim: " if dir == sim_dir else "game: ") + f.get_basename())
				load_opt.set_item_metadata(load_opt.item_count - 1, dir + "/" + f)


func _save() -> void:
	if rec == null:
		return
	rec.name = name_edit.text if name_edit.text != "" else "sim"
	var path := "%s/%s.json" % [sim_dir, rec.name.validate_filename()]
	status_label.text = "Saved to " + ProjectSettings.globalize_path(path) if rec.save(path) == OK else "Could not save"
	_refresh_saves()


func _export() -> void:
	if rec == null:
		return
	DirAccess.make_dir_recursive_absolute(sim_dir + "/shots")
	var img: Image
	if map3d:
		img = map3d.vp.get_texture().get_image()
	else:
		img = get_viewport().get_texture().get_image()
		var r := Rect2i(map_holder.global_position, map_holder.size)
		img = img.get_region(r)
	var path := "%s/shots/%s_f%03d.png" % [sim_dir, name_edit.text.validate_filename(), frame]
	img.save_png(path)
	status_label.text = "Saved " + ProjectSettings.globalize_path(path)


func _exit_tree() -> void:
	if thread != null:
		thread.wait_to_finish()
	if view_rules != null:
		view_rules.dispose()
