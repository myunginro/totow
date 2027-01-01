## The V6.6 game screen: the map fills it; the hand, the seal and the pickers are its own, the HUD, the panel, the map
## tips and the large sheets are loaded beside it. It shows what e.look and e.cards.check() say and works out no rule;
## everything it does goes through send(). Contract: context/docs/v66_build.md, "The screen".
extends Control

const Names := preload("res://ui/names.gd")
const Feel := preload("res://ui/feel.gd")
const Sfx := preload("res://ui/sfx.gd")
const Bits := preload("res://ui/bits.gd")
const Card := preload("res://ui/v66/card.gd")
const March := preload("res://ui/v66/march.gd")
const SheetParts := preload("res://ui/v66/sheets/common.gd")
const OnlineBar := preload("res://ui/online_bar.gd")
const GameMenu := preload("res://ui/game_menu.gd")
const SCENE := "res://ui/v66/table.tscn"
const PARTS := {"hud": "res://ui/v66/hud.gd", "panel": "res://ui/v66/panel.gd", "tip": "res://ui/v66/tip.gd",
	"sheets": "res://ui/v66/sheets.gd"}
const LENSES := ["realm", "supply", "trade", "people", "war", "future"]
const TOGGLES_Y := 100             # read by ui/online_bar.gd, whose pieces are then moved out of the HUD's way
const HAND_H := 320.0
const REPLAY_WAIT := 8000          # ms the sheets wait for the map at most
const REALM_DIST := Vector2(8.4, 19.0)    # camera distances at which plaques are open (map3d/realm_marks.gd)
const BASICS := [["labour", "Labour gang", "works", "+2 Works toward one project."],
	["militia", "Militia", "militia", "1 Works: raise 1 Militia in a Secured region."],
	["repair", "Repair", "develop", "1 Works: fix one building or link."],
	["scout", "Scout", "sight", "See one region next to your sight."]]
const LEGAL := Color("#c8972f")


## The game menu rebuilds the game screen after a change of scale: it must rebuild this one.
class Menu extends GameMenu:
	func _leave_settings(reopen: bool) -> void:
		App.store_settings()
		if App.is_online() or DisplayServer.get_name() == "headless" \
				or is_equal_approx(get_tree().root.content_scale_factor, float(App.settings["ui_scale"])):
			return
		_busy = true
		carry = {"open": reopen, "handover": _passing(), "clock": g._plan_clock, "planner": g._last_planner,
			"results": g.results_seen, "fog": g.fog_on}
		if g.map3d:
			carry["view"] = [g.map3d.target, g.map3d.dist, g.map3d.yaw, g.map3d.pitch_bias]
		App.goto(SCENE)


var m: Match
var me := 0                        # the local seat planning now (or the first local seat)
var online: Control                # ui/online_bar.gd, in an online game
var map3d: Map3D
var hand: FMHand
var seal_btn: Button
var clock_lbl: Label
var phase_lbl: Label
var hint: Label
var handover: Control
var game_menu: GameMenu
var bird_btn: Button               # none here; the game menu asks for it
var fog_on := true
var menu := ""                     # the V4 menus; always shut here
var lens := "realm"
var sel := {"kind": "", "id": ""}
var picked := ""                   # the card being placed, or ""
var results_seen := false
var alerts = null                  # ui/feel.gd reads it for its sounds; the slips are the HUD's

var e:
	get:
		return m.rules.v66 if m != null and m.rules != null else null
var look:
	get:
		var engine = e
		return engine.look if engine != null else null

var march: March
var hud: Control
var panel: Control
var tip: Node
var sheets: Control
var overlay_marks: Control         # the gold rings and dashes on the legal places
var status_slip: PanelContainer
var picker: PanelContainer         # the one small choice box
var picker_rows: Array = []
var picker_sel := -1
var _picker_go: Button
var _picker_title := ""
var confirm_box: Control
var drag_layer: Control
var drag_ghost: FMCard
var preview: PanelContainer
var _aim_box := Rect2()            # the screen box of the place under the dragged card
var _how := "card"                 # "card", or the Basic Order's name
var _targets: Array = []           # every legal `at` of the picked card
var _picked_first := ""            # of two places, the first one chosen
var _drag_key := ""                # the place last previewed
var _drag_turn := 0
var _glow := {}
var _lent := ""                    # the lens to give back
var _held_replay := false
var _replay_since := -1
var _last_planner := -2
var _plan_clock := 0.0
var _shown_sig := []
var _paint := {"wash": {}, "over": {}, "lens": false}
var _plaques := {}                 # look.plaques() and look.sites(), until the next refresh
var _sites = null
var _said_at := 0
var _reported := {}                # seat -> the round whose report was shown
var _scores := {}                  # seat -> {round: its standing while planning it}
var _dispatched := {}              # seat -> the round whose Dispatch was shown
var _ended := false
var _asked_general := ""
var _sent_from := {}
var _framed := false
var _slip := 0


func _ready() -> void:
	theme = FM.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	m = App.match_
	FM.paper_bg(self)
	var vp := get_viewport_rect().size
	Names.civs = m.state.players.map(func(q): return q.civ)
	_build_map()
	overlay_marks = Control.new()
	overlay_marks.name = "Legal"
	overlay_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_marks.draw.connect(_draw_legal)
	add_child(overlay_marks)
	march = March.new(self)
	hud = _part("hud")
	panel = _part("panel")
	if panel != null:
		panel.visible = false
	_build_hand(vp)
	_build_status(vp)
	tip = _part("tip")          # watches the pointer and shows its own card
	sheets = _part("sheets")
	if sheets != null:
		sheets.z_index = 200          # over the hand's raised cards and the picker
	App.applied.connect(func(_pid, _cmd): refresh())
	App.game_changed.connect(func():
		m = App.match_
		_shown_sig = []
		refresh())
	if App.is_online():
		online = OnlineBar.new(self)
		add_child(online)
		_move_online()
	game_menu = Menu.new(self)
	add_child(game_menu)
	App.run_cpus()
	refresh()
	_frame_when_laid_out()


## The HUD's columns have their size a couple of frames after they are built.
func _frame_when_laid_out() -> void:
	for i in 3:
		await get_tree().process_frame
	frame_realm()


## One of the screens written beside this one, if it is there. Each takes the table, however it asks for it.
func _part(key: String) -> Node:
	var path: String = PARTS[key]
	if not ResourceLoader.exists(path):
		return null
	var script = load(path)
	if script == null or not script.can_instantiate():
		return null
	var args := 0
	for meth: Dictionary in script.get_script_method_list():
		if meth["name"] == "_init":
			args = meth["args"].size()
	var node: Node = script.new(self) if args > 0 else script.new()
	if args == 0:
		if node.has_method("setup"):
			node.setup(self)
		elif "t" in node:
			node.set("t", self)
	add_child(node)
	return node


func _build_map() -> void:
	map3d = App.take_map(m.state)
	add_child(map3d)
	map3d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map3d.setup(m.state)
	map3d.set_style(7)
	map3d.set_realm_map(func() -> Dictionary: return _paint)
	map3d.realm.ask = _ask_plaque
	map3d.realm.ask_links = _ask_links
	map3d.realm.ask_site = _ask_site
	map3d.traffic.ask = func() -> Dictionary: return look.traffic(me) if look != null else {"links": [], "feeds": []}
	map3d.marks.relation = func(q: int) -> String:
		return "" if q == me else ("m_war" if m.rules.at_war(me, q) else ("m_ally" if m.rules.dip.open_border(q, me) else ""))
	map3d.set_bird(App.settings["bird_eye"], true)
	map3d.region_clicked.connect(_on_map_click)
	map3d.sea_clicked.connect(_on_map_click)
	map3d.hex_clicked.connect(func(k: Vector2i): _click_hex = k)
	map3d.hex_hovered.connect(func(k: Vector2i):
		march.hover = k
		if march.pin.is_empty() and march.mine():
			march.draw())


func _build_hand(vp: Vector2) -> void:
	var side := 190.0 if vp.x >= 1500 else 160.0
	hand = FMHand.new()
	hand.peek = Card.REST
	hand.position = Vector2(side, vp.y - HAND_H)
	hand.size = Vector2(vp.x - side * 2.0, HAND_H)
	hand.blocked = func(): return (online != null and online.blocks()) or (game_menu != null and game_menu.is_open()) \
		or _sheet_open() or confirm_box != null or drag_layer != null or (handover != null and handover.visible)
	add_child(hand)
	# where cards come from and go to, at the foot of the screen
	for i in 2:
		var at := Control.new()
		at.mouse_filter = Control.MOUSE_FILTER_IGNORE
		at.position = Vector2(side if i == 0 else vp.x - side, vp.y - 40)
		at.size = Vector2(20, 20)
		add_child(at)
		if i == 0:
			hand.deck = at
		else:
			hand.pile = at
	hand.covered = func(): return handover != null and handover.visible
	hand.came_back.connect(func():
		_cancel_drag()
		_unpick()
		refresh())
	hint = FM.italic("", 18, FM.RED)
	hint.name = "Say"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_color_override("font_outline_color", FM.PAPER)
	hint.add_theme_constant_override("outline_size", 12)
	hint.size = Vector2(hand.size.x, 28)
	hint.position = Vector2(side, vp.y - _peek() - 34)
	add_child(hint)


func _peek() -> float:
	return Card.REST * _card_k()


func _card_k() -> float:
	return clampf(get_viewport_rect().size.y / 1800.0, 0.44, 0.52)


## Bottom right: the phase and the clock over the seal button.
func _build_status(vp: Vector2) -> void:
	seal_btn = FM.button("Seal orders", _seal, "btn_red", 18)
	seal_btn.name = "Seal"
	seal_btn.focus_mode = Control.FOCUS_NONE
	seal_btn.size = Vector2(158, 46)
	seal_btn.position = Vector2(vp.x - 170, vp.y - 58)
	seal_btn.tooltip_text = "Seal orders\nEnd your planning. The round is played out once everyone is ready."
	add_child(seal_btn)
	status_slip = PanelContainer.new()
	status_slip.add_theme_stylebox_override("panel", FM.box("panel_single", 8, 4))
	status_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -3)
	status_slip.add_child(v)
	phase_lbl = FM.italic("", 13, FM.INK)
	clock_lbl = FM.label("", 17, FM.INK, "strong")
	for l in [phase_lbl, clock_lbl]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	add_child(status_slip)


func _place_status() -> void:
	status_slip.visible = phase_lbl.text != "" or clock_lbl.text != ""
	phase_lbl.visible = phase_lbl.text != ""
	clock_lbl.visible = clock_lbl.text != ""
	if status_slip.visible:
		status_slip.reset_size()
		status_slip.position = Vector2(seal_btn.position.x + seal_btn.size.x - status_slip.size.x, seal_btn.position.y - status_slip.size.y - 4)


## The online bar stands where V4 has its map toggles; here that corner holds the HUD, so it goes to the foot.
func _move_online() -> void:
	var y := get_viewport_rect().size.y
	online.bar.position = Vector2(8, y - 94)
	online.buttons.position = Vector2(224, y - 46)
	online.note.position = Vector2(8, y - 130)
	online.slips.position = Vector2(8, y - 260)


# ================================================================== who and what
func _local_active() -> int:
	var first: int = App.local_seats[0] if not App.local_seats.is_empty() else 0
	if m.state.over:
		return first
	var a := m.active().pid
	return a if App.local_seats.has(a) else first


func my_turn() -> bool:
	return not m.state.over and App.local_seats.has(m.active().pid) and m.active().pid == me


func _player() -> PlayerState:
	return m.state.players[me]


func _nation() -> Dictionary:
	var list: Array = m.state.v66.get("nations", [])
	return list[me] if me >= 0 and me < list.size() else {}


## The standing this seat had while planning a round; {} if this screen did not see it (a loaded game).
func score_of(pid: int, turn: int) -> Dictionary:
	return _scores.get(pid, {}).get(turn, {})


func _sheet_open() -> bool:
	return sheets != null and sheets.has_method("is_open") and sheets.is_open()


## Is something over the map that its plates and plans must give way to?
func covered() -> bool:
	return _sheet_open() or picker != null or confirm_box != null or (handover != null and handover.visible) \
		or (map3d != null and map3d.is_playing())


## The part of the screen the map is read in: clear of the HUD, the panel on the right and the hand.
func free_rect() -> Rect2:
	var vp := get_viewport_rect().size
	var left := 270.0
	var top := 104.0
	var bottom := vp.y - _peek() - 96.0
	if hud != null and hud.get("left_col") != null and hud.left_col.size.x > 0.0:
		left = hud.left_col.position.x + hud.left_col.size.x + 8.0
		top = maxf(hud.standing_box.size.y * 0.5, hud.estate_box.position.y + hud.estate_box.size.y) + 8.0
		if hud.bottom_col.size.y > 0.0:
			bottom = hud.bottom_col.position.y - 6.0
	return Rect2(left, top, vp.x - _panel_width() - 24.0 - left, maxf(200.0, bottom - top))


func _panel_width() -> float:
	return clampf(get_viewport_rect().size.x * 0.235, 316.0, 390.0)


## The panel on the right: under the store, ending above the hand and the seal.
func _place_panel() -> void:
	if panel == null:
		return
	if str(sel["kind"]) == "":
		panel.visible = false
		return
	var vp := get_viewport_rect().size
	var top := 100.0
	if hud != null and hud.get("store_box") != null and hud.store_box.size.y > 0.0:
		top = hud.store_box.position.y + hud.store_box.size.y + 8.0
	var w := _panel_width()
	var bottom := vp.y - _peek() - 14.0
	bottom = minf(bottom, seal_btn.position.y - (status_slip.size.y + 8.0 if status_slip.visible else 0.0) - 8.0)
	panel.position = Vector2(vp.x - w - 8.0, top)
	panel.custom_minimum_size = Vector2.ZERO
	panel.size = Vector2(w, bottom - top)


# ================================================================== acting
## The only way the screen changes the game. False: the rules turned it down (offline).
func send(cmd: Dictionary) -> bool:
	var before := App.commands.size()
	if str(cmd.get("type", "")) in ["hold", "entrench", "reserve"]:
		march.pin = {}
	App.submit(me, cmd)
	if not App.is_online() and App.commands.size() == before:
		say("That can't be done now.")
		Sfx.play("disabled")
		return false
	return true


func say(words: String) -> void:
	hint.text = words
	_said_at = Time.get_ticks_msec()


func open_sheet(name_: String, arg = null) -> void:
	if sheets == null:
		return
	_cancel_drag()
	_unpick()
	_close_picker()
	sheets.open(name_, arg)
	map3d.keys_on = false


func close_sheet() -> void:
	if sheets != null:
		sheets.close()
	map3d.keys_on = true
	refresh()


# ================================================================== selection, lenses, lights
func select(kind: String, id) -> void:
	_cancel_drag()
	_unpick()
	_close_picker()
	var was := str(sel["kind"])
	sel = {"kind": kind, "id": id}
	march.pin = {}
	if kind == "army":
		lend_lens("war")
	elif was == "army":
		give_back_lens()
	refresh()


func set_lens(name_: String) -> void:
	if not LENSES.has(name_):
		return
	_lent = ""
	lens = name_
	refresh()


## Show the lens that helps with what is in hand, and remember the one to give back.
func lend_lens(name_: String) -> void:
	if not LENSES.has(name_) or name_ == lens:
		return
	if _lent == "":
		_lent = lens
	lens = name_
	_refresh_map()
	if hud != null:
		hud.refresh()


func give_back_lens() -> void:
	if _lent == "":
		return
	lens = _lent
	_lent = ""
	_refresh_map()
	if hud != null:
		hud.refresh()


## Glow on the map for what a measure, good or estate hangs on: {region or territory: words}; {} clears.
func light(what: Dictionary) -> void:
	_glow = what
	if map3d == null:
		return
	map3d.realm.glow = what
	map3d.realm.forget()
	if picked == "":
		map3d.show_sites(what.keys().filter(func(k): return m.state.T.has(k)))


func _middle_of(tids: Array) -> Variant:
	var sum := Vector2.ZERO
	var n := 0
	for tid in tids:
		for i in map3d.mh.hexes_of.get(tid, []):
			sum += map3d.mh.centre[i]
			n += 1
	return sum / n if n > 0 else null


func _tids_of(id: String) -> Array:
	if m.state.T.has(id):
		return [id]
	return m.state.regions[id]["terr"].keys() if m.state.regions.has(id) else []


func focus(rn_or_tid: String) -> void:
	var at: Variant = _middle_of(_tids_of(rn_or_tid))
	if at == null:
		return
	map3d.dist = clampf(map3d.dist, REALM_DIST.x, 14.0)
	map3d.zoom_goal = 0.0
	map3d.target = Vector3(at.x, 0, at.y)
	map3d._place_camera()
	# into the middle of the part that is free, not of the screen
	_shift_to(map3d.cam.unproject_position(map3d.target), free_rect().get_center())


## Move the camera so that what is under screen point `from` comes under `to`.
func _shift_to(from: Vector2, to: Vector2) -> void:
	var a: Variant = map3d._ground_at(from)
	var b: Variant = map3d._ground_at(to)
	if a != null and b != null:
		map3d.target += Vector3(a.x - b.x, 0, a.z - b.z)
		map3d._place_camera()


## The camera starts on the home regions and the borderlands, as close as they fit the free part of the screen.
## Rivals further off are not framed, and what the fog hides would read as empty paper.
func frame_realm() -> void:
	var s := m.state
	if map3d == null or map3d.cam == null:
		return
	_framed = true
	var home: Array = s.region_names.filter(func(rn): return int(s.regions[rn]["owner"]) == me)
	if home.is_empty():
		return
	var shown: Array = home.duplicate()
	for rn in home:
		for nb in _neighbours(rn):
			if not shown.has(nb) and (e.look == null or e.look.know(me, nb) > 0):
				shown.append(nb)
	var at: Array = []
	for rn in home:
		at.append_array(s.regions[rn]["terr"].keys())
	var points: Array = []
	for rn in shown:
		for tid in s.regions[rn]["terr"]:
			points.append(_middle_of([tid]))
	_frame(points.filter(func(p): return p != null), _middle_of(at))


func _neighbours(rn: String) -> Array:
	var engine = e
	return engine.land.neighbours(rn) if engine != null and engine.land != null else []


func _frame(points: Array, home: Vector2) -> void:
	if points.is_empty():
		return
	var room := free_rect().grow_individual(-16, -14, -16, -14)
	map3d.zoom_goal = 0.0
	map3d.target = Vector3(home.x, 0, home.y)
	map3d.dist = 14.0
	map3d._place_camera()
	for pass_ in 8:
		var box := Rect2()
		var first := true
		for p: Vector2 in points:
			var v: Vector2 = map3d.cam.unproject_position(Vector3(p.x, map3d.height_at(p), p.y))
			box = Rect2(v, Vector2.ZERO) if first else box.expand(v)
			first = false
		if box.size.x < 1.0 or box.size.y < 1.0:
			break
		var over := maxf(box.size.x / room.size.x, box.size.y / room.size.y)
		var was := map3d.dist
		map3d.dist = clampf(map3d.dist * lerpf(1.0, over, 0.8), REALM_DIST.x, REALM_DIST.y)
		map3d._place_camera()
		_shift_to(box.get_center(), room.get_center())
		if absf(map3d.dist - was) < 0.02 and box.get_center().distance_to(room.get_center()) < 3.0:
			break
	# where it cannot all be held, home stays in sight
	var h: Vector2 = map3d.cam.unproject_position(Vector3(home.x, 0, home.y))
	var keep := room.grow_individual(-room.size.x * 0.18, -room.size.y * 0.18, -room.size.x * 0.18, -room.size.y * 0.18)
	if not keep.has_point(h):
		_shift_to(h, h.clamp(keep.position, keep.end))


# ================================================================== refresh
func refresh() -> void:
	if m == null or hand == null:
		return
	me = _local_active()
	var s := m.state
	if m.simultaneous and m.planning_pid != _last_planner:
		_plan_clock = 0.0
		var passed := m.planning_pid >= 0 and _last_planner >= 0 and App.local_seats.size() > 1
		if m.planning_pid >= 0:
			_unpick()
			_close_picker()
			sel = {"kind": "", "id": ""}
			march.pin = {}
			give_back_lens()
		_last_planner = m.planning_pid
		if passed:
			_show_handover(m.planning_pid)
	if str(sel["kind"]) == "army" and march.army().is_empty():
		sel = {"kind": "", "id": ""}
		give_back_lens()
	var wait := not my_turn()
	if s.over:
		phase_lbl.text = "The game is over"
	elif wait:
		phase_lbl.text = "Waiting for %s" % m.active().civ
	else:
		phase_lbl.text = ""
	if picked != "" and (wait or not _player().hand.has(picked)):
		_cancel_drag()
		_unpick()
		_close_picker()
	march.refresh()
	_refresh_hand()
	_refresh_map()
	if hud != null:
		hud.refresh()
	if panel != null:
		if str(sel["kind"]) != "":
			panel.visible = true
		if panel.has_method("refresh"):
			panel.refresh()
	march.draw()
	if _sheet_open() and sheets.has_method("refresh"):
		sheets.refresh()
	seal_btn.disabled = wait
	seal_btn.text = "Seal orders"
	Feel.heard(self)
	if online != null:
		online.after_refresh()
	_place_status()
	_place_panel.call_deferred()
	_held_replay = _replaying()


func _refresh_map() -> void:
	if map3d == null or look == null:
		return
	var s := m.state
	var viewer := me if fog_on and not s.over else -1
	# the planning copy is a new object after a change of seat or an undo, and every order changes what stands
	var sig := [s.get_instance_id(), s.turn, viewer, m.rules.plan_log.size(), m.rules.get_instance_id()]
	_plaques = {}
	_sites = null
	_make_paint()
	map3d.realm.show_links = lens in ["supply", "trade"]
	map3d.realm.arrows = look.lens(me, lens).get("arrows", [])
	map3d.realm.chosen = _chosen_region()
	map3d.chosen_army = march.army().get("id", -1)
	map3d.realm.glow = _glow
	map3d.realm.forget()
	map3d.traffic.on = lens == "trade"
	map3d.traffic.forget()
	if sig != _shown_sig:
		_shown_sig = sig
		map3d.viewer = viewer
		map3d.show_state(s, "")
	else:
		map3d.highlight({}, {}, {}, "")
	map3d.hover_hexes = not march.field.is_empty() or picked != ""
	map3d.choose_territory(str(sel["id"]) if sel["kind"] == "site" else "")
	map3d.light_region("", _chosen_region())
	map3d.show_range(march.field.get("range", {}))
	_light_places()


func _chosen_region() -> String:
	match str(sel["kind"]):
		"region":
			return str(sel["id"])
		"site":
			return m.state.T[sel["id"]]["h"] if m.state.T.has(sel["id"]) else ""
	return ""


## How the land is painted, by owner and stage or by the lens: look decides, so that what is known is told in one place.
func _make_paint() -> void:
	_paint = look.paint(me, lens)


## The map asks sign by sign; look answers for the whole map at once, kept until the next refresh.
func _ask_plaque(rn: String) -> Dictionary:
	if look == null:
		return {}
	if _plaques.is_empty():
		_plaques = look.plaques(me, lens)
	return _plaques.get(rn, {})


func _ask_links() -> Array:
	return look.links(me) if look != null else []


## A place seen from close by: only what has something to say (a free slot, only while planning).
func _ask_site(tid: String) -> Dictionary:
	if look == null:
		return {}
	if _sites == null:
		_sites = look.sites(me)
	return _sites.get(tid, {})


# ================================================================== the hand
func _held() -> Array:
	var held: Array = _player().hand.duplicate()
	if online != null:
		for c in App.net.client.cards_sent():
			held.erase(c)
	return held


func _refresh_hand() -> void:
	var engine = e
	if engine == null or engine.cards == null:
		return
	var p := _player()
	var mine := my_turn()
	var left: int = engine.deck.orders_left(p) if engine.deck != null else 3
	var keep := str(_nation().get("keep", ""))
	var list: Array = []
	var held := _held()
	var kept_marked := false
	for i in held.size():
		var c: String = held[i]
		var fc: Card = Card.new()
		fc.fill(c, engine.cards.data_for(p, c), _card_k())
		fc.visible = not (drag_layer != null and c == picked)
		fc.in_fan = true
		fc.draggable = true
		fc.selected = c == picked
		fc.disabled = not mine
		if mine:
			fc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			if left <= 0:
				fc.why = "No orders left: take one back from its seal."
			elif engine.cards.targets(p, c).is_empty():
				var why := str(engine.cards.check(p, c, {}).get("why", ""))
				fc.why = why if why != "" else "Nowhere to play it yet."
		fc.set_kept(c == keep and not kept_marked)
		kept_marked = kept_marked or c == keep
		fc._restyle()
		fc.pressed.connect(_card_clicked.bind(c))
		fc.basic_asked.connect(ask_basic.bind(c))
		fc.keep_asked.connect(_keep.bind(c))
		fc.drag_started.connect(func(): _start_drag(i, c, fc.grab))
		list.append(fc)
	hand.seat = "%d|%d" % [m.get_instance_id(), me]
	hand.set_cards(list)


func _card_node(c: String) -> Card:
	for fc in hand.cards:
		if fc.key == c:
			return fc
	return null


func _keep(c: String) -> void:
	send({"type": "keep", "card": "" if str(_nation().get("keep", "")) == c else c})


## The host turned a play down: the card comes home, with the reason.
func play_refused(card: String, why: String) -> void:
	if _sent_from.has(card):
		hand.returning[card] = _sent_from[card]
		_sent_from.erase(card)
	refresh()
	for fc in hand.cards:
		if fc.key == card:
			hand.refuse(fc, why)
			return


func _card_clicked(c: String) -> void:
	if picked == c and _how == "card":
		_unpick()
		_close_picker()
		refresh()
		return
	var fc := _card_node(c)
	if fc != null and fc.why != "":
		say(fc.why)
		return
	pick_place(c, "card")


# ================================================================== placing a card
func _card_data(c: String) -> Dictionary:
	return e.cards.data_for(_player(), c)


func _basic(how: String) -> Array:
	for b in BASICS:
		if b[0] == how:
			return b
	return []


## Every legal place or choice for this card played as `how`.
func _targets_of(c: String, how: String) -> Array:
	var engine = e
	if how == "card":
		return engine.cards.targets(_player(), c)
	if engine.deck != null:
		for f in ["basic_targets", "targets"]:
			if engine.deck.has_method(f):
				return engine.deck.call(f, _player(), how)
	return []


## Choose where the card goes: light the legal places, then click or drop. A card with no place asks at once.
func pick_place(card: String, how: String) -> void:
	if not my_turn():
		return
	_cancel_drag()
	_close_picker()
	picked = card
	_how = how
	_picked_first = ""
	_targets = _targets_of(card, how)
	if _targets.is_empty():
		var why := ""
		if how == "card":
			why = str(e.cards.check(_player(), card, {}).get("why", ""))
		say(why if why != "" else "No legal place for that now.")
		_unpick()
		refresh()
		return
	_lend_for(card, how)
	refresh()
	if _places().is_empty() or _targets[0].has("pid") or _targets[0].has("army"):
		_ask_choices(_targets, _card_anchor())
	else:
		var sites := _lit_tids()
		if not sites.is_empty() and not map3d.in_view(sites):
			focus(sites[0])
		say("Choose a lit place for %s. Right click to cancel." % _title_of(card, how))


func _unpick() -> void:
	if picked == "" and _targets.is_empty():
		return
	picked = ""
	_how = "card"
	_targets = []
	_picked_first = ""
	hint.text = ""
	give_back_lens()
	if map3d != null:
		map3d.show_sites([])


func _title_of(card: String, how: String) -> String:
	if how == "card":
		return str(_card_data(card).get("name", card.substr(2)))
	return str(_basic(how)[1])


func _lend_for(card: String, how: String) -> void:
	var name_ := "realm"
	if how == "militia" or how == "scout":
		name_ = "war"
	elif how == "card":
		var d := _card_data(card)
		match str(d.get("target", "")):
			"link", "links", "contract", "good":
				name_ = "trade"
			_:
				name_ = str({"Industry": "future", "People": "people", "Links": "supply", "War": "war", "Discovery": "future"}
						.get(str(d.get("family", "")), "realm"))
	if name_ != "realm":
		lend_lens(name_)


## The places one option names, in order.
func _places_in(at: Dictionary) -> Array:
	for k in ["tid", "link", "rn", "army"]:
		if at.has(k) and str(at[k]) != "":
			return [str(at[k])]
	for k in ["tids", "links", "rns"]:
		if at.has(k):
			return at[k].map(func(x): return str(x))
	return []


func _places() -> Dictionary:
	var out := {}
	for at in _targets:
		for p in _places_in(at):
			out[p] = true
	return out


## Territories to light for the places that can still be chosen.
func _lit_tids() -> Array:
	var out: Array = []
	for p: String in _places():
		if p == _picked_first:
			continue
		if m.state.T.has(p) or m.state.regions.has(p):
			out.append_array(_tids_of(p))
		elif p.is_valid_int():
			for a in m.state.armies:
				if str(a["id"]) == p:
					out.append(a["ter"])
	return out


func _light_places() -> void:
	if picked == "":
		overlay_marks.queue_redraw()
		return
	map3d.show_sites(_lit_tids())
	overlay_marks.queue_redraw()


func _screen_of(id: String) -> Variant:
	var at: Variant = _middle_of(_tids_of(id))
	if at == null:
		return null
	var p := Vector3(at.x, map3d.height_at(at), at.y)
	return null if map3d.cam.is_position_behind(p) else map3d.cam.unproject_position(p)


func _link_screen(key: String) -> Variant:
	var link: Dictionary = m.state.v66.get("links", {}).get(key, {})
	if link.is_empty():
		return null
	var a: Variant = _screen_of(link["a"])
	var b: Variant = _screen_of(link["b"])
	return null if a == null or b == null else (a + b) * 0.5


## Rings and dashes on what will take the card: what the ground's marks cannot say (links, regions' plaques, armies).
func _draw_legal() -> void:
	if picked == "" or map3d == null or map3d.cam == null:
		return
	for p: String in _places():
		if p == _picked_first:
			continue
		if m.state.v66.get("links", {}).has(p):
			var link: Dictionary = m.state.v66["links"][p]
			var a: Variant = _screen_of(link["a"])
			var b: Variant = _screen_of(link["b"])
			if a != null and b != null:
				overlay_marks.draw_dashed_line(a, b, FM.INK, 7.0, 12.0)
				overlay_marks.draw_dashed_line(a, b, LEGAL, 4.0, 12.0)
				_ring_at((a + b) * 0.5, 12.0)
		elif m.state.regions.has(p):
			var v: Variant = _screen_of(p)
			if v != null:
				_ring_at(v, 30.0)
		elif p.is_valid_int():
			var v: Variant = map3d.army_on_screen(int(p))
			if v != null:
				_ring_at(v + Vector2(0, -12), 26.0)


func _ring_at(at: Vector2, r: float) -> void:
	overlay_marks.draw_arc(at, r, 0.0, TAU, 40, FM.INK, 5.0, true)
	overlay_marks.draw_arc(at, r, 0.0, TAU, 40, LEGAL, 3.0, true)


## What lies under a point of the screen: {"tid", "rn", "link", "army"}, each only if something is there.
func place_at(at: Vector2) -> Dictionary:
	var out := {}
	var sign_: Array = map3d.realm.under(at)
	if not sign_.is_empty():
		match str(sign_[0]):
			"region":
				out["rn"] = str(sign_[1])
			"site":
				out["tid"] = str(sign_[1])
				out["rn"] = m.state.T[sign_[1]]["h"]
			"link":
				out["link"] = str(sign_[1])
	var hex: Vector2i = map3d.peek_hex(at)
	if out.is_empty() and hex != Terrain.NO_HEX:
		var i: int = map3d.mh.index.get(hex, -1)
		var tid: String = map3d.mh.tid[i] if i >= 0 else ""
		if m.state.T.has(tid) and (map3d.sight(hex) > 0 or (picked != "" and _places().has(m.state.T[tid]["h"]))):
			out["tid"] = tid
			out["rn"] = m.state.T[tid]["h"]
	var army := _army_under(at, hex, false)
	if not army.is_empty():
		out["army"] = str(army["id"])
	# a link is thin: near enough to its middle is on it
	if picked != "" and not out.has("link"):
		var best := 46.0
		for p: String in _places():
			var mid: Variant = _link_screen(p)
			if mid != null and at.distance_to(mid) < best:
				best = at.distance_to(mid)
				out["link"] = p
	return out


## The army standing on a hex or drawn under a point; only your own unless `all`.
func _army_under(at: Vector2, hex: Vector2i, all: bool) -> Dictionary:
	var shown: Array = m.state.armies.filter(func(a):
		var node: Node3D = map3d._army_nodes.get(a["id"])
		return (all or a["owner"] == me) and not a["units"].is_empty() and node != null and node.visible)
	for a in shown:
		var foot: Variant = map3d.army_on_screen(a["id"])
		if foot == null:
			continue
		var node: Node3D = map3d._army_nodes[a["id"]]
		var top: Vector2 = map3d.cam.unproject_position(node.global_position + Vector3(0, 0.2, 0))
		var h := maxf(18.0, foot.distance_to(top))
		if Rect2(foot.x - h * 0.45, foot.y - h, h * 0.9, h * 1.15).has_point(at):
			return a
	if hex != Terrain.NO_HEX and m.state.mhex != null:
		var on: Array = shown.filter(func(a): return m.state.mhex.footprint(a).has(hex))
		if not on.is_empty():
			return march.army() if on.has(march.army()) else on[0]
	return {}


## The place among what is there that the card can use: {"id", "options"}, or {} when nothing there will take it.
func _chosen_at(there: Dictionary) -> Dictionary:
	for k in ["army", "link", "tid", "rn"]:
		if not there.has(k):
			continue
		var id := str(there[k])
		if id == _picked_first:
			continue
		var fit: Array = _targets.filter(func(at):
			var ps := _places_in(at)
			return ps.has(id) and (_picked_first == "" or ps.has(_picked_first)))
		if not fit.is_empty():
			return {"id": id, "options": fit}
	# a region's plaque stands for the places in it
	if there.has("rn"):
		var rn := str(there["rn"])
		var fit: Array = _targets.filter(func(at): return _places_in(at).any(func(p): return m.state.T.has(p) and m.state.T[p]["h"] == rn))
		if not fit.is_empty():
			return {"id": rn, "options": fit}
	return {}


## A place was chosen, by click or drop.
func _use_place(there: Dictionary, at: Vector2) -> bool:
	var found := _chosen_at(there)
	if found.is_empty():
		return false
	var options: Array = found["options"]
	var more: bool = options.any(func(o): return _places_in(o).size() > 1)
	if options.size() == 1:
		_play(options[0], at)
		return true
	if more and _picked_first == "":
		_picked_first = found["id"]
		say("Choose the second place.")
		_light_places()
	_ask_choices(options, at)
	return true


func _why_not(there: Dictionary) -> String:
	if _how != "card" or there.is_empty():
		return ""
	var at := {}
	var kind := str(_card_data(picked).get("target", ""))
	if kind.begins_with("link"):
		at["link"] = there.get("link", "")
	elif kind == "army":
		at["army"] = int(there.get("army", -1))
	elif kind.begins_with("rn"):
		at["rn"] = there.get("rn", "")
	else:
		at = {"tid": there.get("tid", ""), "rn": there.get("rn", "")}
	return str(e.cards.check(_player(), picked, at).get("why", ""))


func _play(at_: Dictionary, from: Vector2) -> void:
	var card := picked
	var how := _how
	if how == "card":
		var why := str(e.cards.check(_player(), card, at_).get("why", ""))
		if why != "":
			say(why)
			Sfx.play("disabled")
			return
	_close_picker()
	_unpick()
	var cmd := {"type": "card", "card": card, "at": at_} if how == "card" else {"type": "basic", "card": card, "what": how, "at": at_}
	if from.x >= 0.0:
		hand.play_into = from
		_sent_from[card] = from
	var was := hand.cards.map(func(c): return c.key).find(card)
	if was >= 0:
		hand.gone(was)
	send(cmd)
	hand.play_into = Vector2.INF
	refresh()


# ------------------------------------------------------------------ the picker
## One small box for every choice: a row each with its price and result, select then confirm.
## rows: [{"label", "price": {}, "lines": [], "why": "", "run": Callable}]
func ask(title: String, rows: Array, anchor: Vector2, go_word := "Play") -> void:
	_close_picker()
	if rows.is_empty():
		return
	picker_rows = rows
	_picker_title = title
	picker_sel = -1
	for i in rows.size():
		if str(rows[i].get("why", "")) == "":
			picker_sel = i
			break
	picker = PanelContainer.new()
	picker.name = "Picker"
	picker.z_index = 185
	picker.add_theme_stylebox_override("panel", FM.box("panel", 20, 14))
	add_child(picker)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	picker.add_child(v)
	var head := FM.row([], 8)
	var t := FM.title(title, 19)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var x := FM.button("×", cancel, "btn", 15)
	x.name = "Cancel"
	x.focus_mode = Control.FOCUS_NONE
	head.add_child(x)
	v.add_child(head)
	var list := VBoxContainer.new()
	list.name = "Rows"
	list.add_theme_constant_override("separation", 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var buttons: Array = []
	for i in rows.size():
		var row: Dictionary = rows[i]
		var b := Button.new()
		b.name = "Row%d" % i
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = i == picker_sel
		Feel.wire_button(b)
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var chosen: bool = st.ends_with("pressed")
			var box := StyleBoxFlat.new()
			box.bg_color = Color(FM.SKY, 0.6) if chosen else (Color(FM.SKY, 0.25) if st == "hover" else Color(0, 0, 0, 0))
			box.border_color = FM.INK if chosen else Color(FM.INK, 0.45)
			box.set_border_width_all(2 if chosen else 1)
			box.set_corner_radius_all(3)
			b.add_theme_stylebox_override(st, box)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		col.position = Vector2(9, 5)
		var name_l := FM.wrap(FM.label(str(row["label"]), 15, FM.INK, "strong"), 284)
		col.add_child(name_l)
		var price: Dictionary = row.get("price", {})
		if not price.is_empty():
			col.add_child(_price_row(price))
		for line in row.get("lines", []):
			col.add_child(FM.wrap(FM.label(str(line), 13), 284))
		if str(row.get("why", "")) != "":
			col.add_child(FM.wrap(FM.label(str(row["why"]), 13, FM.RED, "strong"), 284))
		Bits.still(col)
		b.add_child(col)
		b.custom_minimum_size = Vector2(304, col.get_combined_minimum_size().y + 10)
		b.pressed.connect(func():
			picker_sel = i
			for j in buttons.size():
				buttons[j].set_pressed_no_signal(j == i)
			_picker_go.disabled = str(rows[i].get("why", "")) != "")
		buttons.append(b)
		list.add_child(b)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(list)
	sc.custom_minimum_size = Vector2(318, minf(list.get_combined_minimum_size().y, get_viewport_rect().size.y * 0.46))
	v.add_child(sc)
	_picker_go = FM.button(go_word, confirm_picker, "btn_red", 16)
	_picker_go.name = "Confirm"
	_picker_go.focus_mode = Control.FOCUS_NONE
	_picker_go.disabled = picker_sel < 0
	_picker_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_picker_go)
	picker.reset_size()
	_place_picker(anchor)
	_fit_picker(picker, buttons, list, sc, anchor)


func _fit_picker(box: PanelContainer, buttons: Array, list: Control, sc: ScrollContainer, anchor: Vector2) -> void:
	for pass_ in 2:
		await get_tree().process_frame
		if not is_instance_valid(box) or box != picker:
			return
		for b: Button in buttons:
			b.custom_minimum_size.y = (b.get_child(0) as Control).get_combined_minimum_size().y + 10.0
		sc.custom_minimum_size.y = minf(list.get_combined_minimum_size().y, get_viewport_rect().size.y * 0.46)
		_place_picker(anchor)


func _place_picker(anchor: Vector2) -> void:
	if picker == null:
		return
	picker.reset_size()
	var vp := get_viewport_rect().size
	var sz := picker.size
	var at := anchor + Vector2(-sz.x * 0.5, -sz.y - 16.0)
	if at.y < 96.0:
		at = anchor + Vector2(28.0, -sz.y * 0.5)
		if at.x + sz.x > vp.x - 8.0:
			at.x = anchor.x - sz.x - 28.0
	picker.position = at.clamp(Vector2(8, 96), (vp - sz - Vector2(8, _peek() + 8.0)).max(Vector2(8, 96))).round()


func confirm_picker() -> void:
	if picker == null or picker_sel < 0 or str(picker_rows[picker_sel].get("why", "")) != "":
		return
	var run: Callable = picker_rows[picker_sel]["run"]
	_close_picker()
	run.call()


func _close_picker() -> void:
	if picker != null:
		picker.hide()
		picker.queue_free()
		picker = null
	picker_rows = []
	picker_sel = -1


## Put away whatever is being chosen.
func cancel() -> void:
	_close_picker()
	_unpick()
	refresh()


func _card_anchor() -> Vector2:
	var fc := _card_node(picked)
	var vp := get_viewport_rect().size
	if fc == null:
		return Vector2(vp.x * 0.5, vp.y - _peek() - 10.0)
	return Vector2((fc.get_global_transform() * (fc.size * 0.5)).x, vp.y - fc.size.y * FMHand.GROW + 6.0)


## The words for what one option names beyond the place it was dropped on.
func _label_of(at: Dictionary, options: Array) -> String:
	var said: Array = []
	for k: String in at:
		if options.size() > 1 and options.all(func(o): return o.get(k) == at[k]):
			continue
		var value: Variant = at[k]
		var list: Array = value if value is Array else [value]
		if k in ["tids", "rns", "links"] and _picked_first != "":
			list = list.filter(func(x): return str(x) != _picked_first)
		var names: Array = list.map(func(x): return _word_for(k, x))
		if not names.is_empty():
			said.append((" → " if k in ["tids", "rns", "links"] else ", ").join(names))
	return ", ".join(said) if not said.is_empty() else _title_of(picked, _how)


func _word_for(key: String, x) -> String:
	match key:
		"tid", "tids":
			return Names.territory(m.state, str(x))
		"rn", "rns":
			return Names.place(str(x))
		"link", "links":
			var link: Dictionary = m.state.v66.get("links", {}).get(str(x), {})
			return "%s – %s" % [Names.place(link["a"]), Names.place(link["b"])] if not link.is_empty() else str(x)
		"pid":
			return m.state.players[int(x)].civ
		"army":
			for a in m.state.armies:
				if str(a["id"]) == str(x):
					var general: Variant = a.get("general", {})
					var who := str(general.get("name", "")) if general is Dictionary else ""
					return "%s at %s" % [who if who != "" else "Army", Names.territory(m.state, a["ter"])]
			return "Army"
		"good":
			return "Ore" if str(x) == "Materiel" else str(x).capitalize()
		"card", "cards":
			return str(x).trim_prefix("C:")
		"what":
			if str(x).contains("@"):             # a project, as deck.gd names it: card@place
				var parts := str(x).split("@")
				var where: String = parts[1]
				return "%s at %s" % [parts[0], Names.territory(m.state, where) if m.state.T.has(where) else _aim_place(where)]
			var table: Dictionary = load("res://core/v66/data.gd").table("economy").get("buildings", {})
			if table.has(str(x)):
				return str(table[str(x)]["name"])
	return str(x).capitalize()


func _ask_choices(options: Array, anchor: Vector2) -> void:
	var card := picked
	var how := _how
	var p := _player()
	var rows: Array = []
	for at_ in options:
		var q: Dictionary = e.cards.check(p, card, at_) if how == "card" else {"why": "", "price": {}, "lines": [_basic(how)[3]]}
		rows.append({"label": _label_of(at_, options), "price": q.get("price", {}), "lines": _result_lines(q), "why": q.get("why", ""),
			"run": func(): _play(at_, anchor)})
	ask(_title_of(card, how), rows, anchor, "Play" if how == "card" else "Give the order")


## What changes there. The rules' `after` lines already say "was → now"; `before` is only the old half of them.
func _result_lines(q: Dictionary) -> Array:
	return q["lines"] if q.has("lines") else q.get("after", [])


# ------------------------------------------------------------------ Basic Orders
func ask_basic(card: String) -> void:
	if not my_turn() or e.deck == null:
		return
	if e.deck.orders_left(_player()) <= 0:
		say("No orders left: take one back from its seal.")
		return
	_cancel_drag()
	_unpick()
	picked = card
	var anchor := _card_anchor()
	var rows: Array = []
	for b in BASICS:
		var open: Array = _targets_of(card, b[0])
		rows.append({"label": b[1], "lines": [b[3]], "why": "" if not open.is_empty() else "Nothing to use it on now.",
			"run": func(): pick_place(card, b[0])})
	ask("Turn %s face down" % str(_card_data(card).get("name", "")), rows, anchor, "Choose")


# ------------------------------------------------------------------ dragging
func _start_drag(i: int, card: String, grab := Vector2(-1, -1)) -> void:
	_cancel_drag()
	if not my_turn():
		return
	_close_picker()
	_unpick()
	picked = card
	_how = "card"
	_targets = _targets_of(card, "card")
	_drag_turn = m.state.turn
	_drag_key = "?"
	_lend_for(card, "card")
	_refresh_map()
	drag_layer = Control.new()
	drag_layer.name = "Drag"
	drag_layer.z_index = 180
	drag_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	drag_layer.mouse_filter = Control.MOUSE_FILTER_STOP      # drops are read in _input; this holds the drag cursor
	drag_layer.mouse_default_cursor_shape = Control.CURSOR_DRAG
	add_child(drag_layer)
	preview = PanelContainer.new()
	preview.name = "Preview"
	preview.add_theme_stylebox_override("panel", FM.box("panel", 18, 12))
	preview.visible = false
	drag_layer.add_child(preview)
	drag_ghost = Card.new()
	(drag_ghost as Card).fill(card, _card_data(card), _card_k())
	drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := grab if grab.x >= 0.0 else drag_ghost.size * Vector2(0.5, 0.2)
	drag_layer.add_child(drag_ghost)
	hand.carry(drag_ghost, i, g)
	if i >= 0 and i < hand.cards.size():
		hand.cards[i].visible = false
	var sites := _lit_tids()
	if not sites.is_empty() and not map3d.in_view(sites):
		focus(sites[0])
	_update_drag(get_viewport().get_mouse_position())


## The drag preview: what it costs there and what changes, or why not.
func _update_drag(at: Vector2) -> void:
	if drag_layer == null:
		return
	var there := place_at(at) if at.y < get_viewport_rect().size.y - _peek() else {}
	var found := _chosen_at(there)
	var key := str([there, found.get("id", "")])
	hand.carry_small(not there.is_empty(), at.y + 40.0)
	if key == _drag_key:
		_place_preview(at)
		return
	_drag_key = key
	_aim_box = _box_of(there)
	map3d.show_sites(_lit_tids(), "", str(there.get("tid", "")))
	for c in preview.get_children():
		preview.remove_child(c)
		c.queue_free()
	preview.visible = not there.is_empty()
	if there.is_empty():
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	preview.add_child(v)
	var where := ""
	if there.has("tid"):
		where = Names.territory(m.state, there["tid"])
	elif there.has("link"):
		where = _word_for("link", there["link"])
	elif there.has("rn"):
		where = Names.place(there["rn"])
	v.add_child(FM.label(where if where != "" else str(_card_data(picked).get("name", "")), 16, FM.INK, "strong"))
	if found.is_empty():
		var why := _why_not(there)
		if _places().is_empty():
			v.add_child(FM.label("Drop to choose.", 14, FM.INK_SOFT))
		else:
			v.add_child(FM.wrap(FM.label(why if why != "" else "Not here.", 14, FM.RED, "strong"), 270))
	else:
		var options: Array = found["options"]
		for i in mini(3, options.size()):
			var q: Dictionary = e.cards.check(_player(), picked, options[i])
			if options.size() > 1:
				v.add_child(FM.wrap(FM.label(_label_of(options[i], options), 14, FM.INK, "strong"), 270))
			v.add_child(_price_row(q.get("price", {}), "Free"))
			for line in _result_lines(q):
				v.add_child(FM.wrap(FM.label(str(line), 14), 270))
			if str(q.get("why", "")) != "":
				v.add_child(FM.wrap(FM.label(str(q["why"]), 14, FM.RED, "strong"), 270))
		if options.size() > 3:
			v.add_child(FM.italic("%d more choices" % (options.size() - 3), 13))
	Bits.still(v)
	_place_preview(at)


## "Pay" and the price, icon then number as everywhere; `none` when there is nothing to pay.
func _price_row(price: Dictionary, none := "") -> Control:
	if price.is_empty():
		return FM.row([FM.italic(none, 14)])
	return FM.row([FM.italic("Pay", 14), SheetParts.price(price, {}, 18)], 6)


## The preview stands clear of the place aimed at and of the card in the hand's grip: right of them, else left,
## above or below; beside the pointer if the place is too big for any of these.
func _place_preview(at: Vector2) -> void:
	preview.reset_size()
	var vp := get_viewport_rect().size
	var room := Rect2(Vector2(8, 8), vp - Vector2(16, 16))
	var size_ := preview.size
	var keep := Rect2(at - Vector2(56, 72), Vector2(112, 144))
	if _aim_box.size != Vector2.ZERO:
		keep = keep.merge(_aim_box)
	var mid := keep.get_center()
	var spots := [Vector2(keep.end.x + 12.0, at.y - size_.y * 0.5), Vector2(keep.position.x - 12.0 - size_.x, at.y - size_.y * 0.5),
		Vector2(mid.x - size_.x * 0.5, keep.position.y - 12.0 - size_.y), Vector2(mid.x - size_.x * 0.5, keep.end.y + 12.0)]
	for spot: Vector2 in spots:
		spot.y = clampf(spot.y, room.position.y, maxf(room.position.y, room.end.y - size_.y))
		if spot.x >= room.position.x and spot.x + size_.x <= room.end.x and not Rect2(spot, size_).intersects(keep):
			preview.position = spot.round()
			return
	var by := at + Vector2(64, -size_.y * 0.5)
	if by.x + size_.x > vp.x - 8.0:
		by.x = at.x - 64.0 - size_.x
	preview.position = by.clamp(Vector2(8, 8), vp - size_ - Vector2(8, 8)).round()


## Where on the screen the place under the card is drawn: a territory's hexes, or a whole region's.
func _box_of(there: Dictionary) -> Rect2:
	var id := str(there.get("tid", there.get("rn", "")))
	var box := Rect2()
	var first := true
	for tid in _tids_of(id):
		for i in map3d.mh.hexes_of.get(tid, []):
			var c: Vector2 = map3d.mh.centre[i]
			var p := Vector3(c.x, map3d.height_at(c), c.y)
			if map3d.cam.is_position_behind(p):
				continue
			var on: Vector2 = map3d.cam.unproject_position(p)
			box = Rect2(on, Vector2.ZERO) if first else box.expand(on)
			first = false
	return box.grow(14.0) if not first else box


## The card was let go at this point: played there, asked about, or sent home.
func _release(at: Vector2) -> void:
	if drag_layer == null:
		return
	if not my_turn() or m.state.turn != _drag_turn or not _held().has(picked):
		_cancel_drag()
		return
	var on_map := at.y < get_viewport_rect().size.y - _peek() - 16.0
	var there := place_at(at) if on_map else {}
	var placed := not _places().is_empty()
	var found := _chosen_at(there)
	if not on_map or _targets.is_empty() or (placed and found.is_empty()):
		var why := _why_not(there)
		_cancel_drag()
		if why != "":
			say(why)
		return
	var index := hand.cards.map(func(c): return c.key).find(picked)
	hand.take_back(index, drag_ghost)
	_end_drag()
	if not placed:
		_ask_choices(_targets, at)
	elif not _use_place(there, at):
		cancel()


func _cancel_drag() -> void:
	if drag_layer == null:
		return
	if drag_ghost != null:
		Sfx.play("card_drop")
		var index := hand.cards.map(func(c): return c.key).find(picked)
		hand.take_back(index, drag_ghost)
	_end_drag()
	_unpick()
	refresh()


func _end_drag() -> void:
	if drag_layer != null:
		drag_layer.hide()
		drag_layer.queue_free()
	drag_layer = null
	drag_ghost = null
	preview = null


## The game menu puts these away before it opens.
func _close_pile() -> void:
	_close_picker()
	_close_confirm()


func _close_menu() -> void:
	menu = ""


# ================================================================== the map
var _click_hex := Terrain.NO_HEX


func _on_map_click(_name: String) -> void:
	var at: Vector2 = map3d._press
	var hex := _click_hex
	_click_hex = Terrain.NO_HEX
	click_at(at, hex)


## A click on the map at this point of the screen, over this hex.
func click_at(at: Vector2, hex: Vector2i) -> void:
	if picked != "":
		var there := place_at(at)
		if not _use_place(there, at):
			var why := _why_not(there)
			say(why if why != "" else "Not there. Choose a lit place, or right click to cancel.")
		return
	_close_picker()
	var mine := _army_under(at, hex, false)
	if march.mine() and march.click(hex, mine):
		return
	var army := mine if not mine.is_empty() else _army_under(at, hex, true)
	if not army.is_empty():
		select("army", army["id"])
		return
	var there: Array = map3d.realm.under(at)
	if not there.is_empty():
		select(str(there[0]), there[1])
		return
	if hex != Terrain.NO_HEX and map3d.sight(hex) > 0:
		var i: int = map3d.mh.index.get(hex, -1)
		var tid: String = map3d.mh.tid[i] if i >= 0 else ""
		if m.state.T.has(tid):
			select("site", tid)
			return
	select("", "")


# ================================================================== aims and generals
## Before the first hostile order against a nation: what must be held, what is won, and what it costs without a cause.
func ask_aim(on: int, then: Callable) -> void:
	var rows: Array = []
	var war = e.war
	var caused := _has_cause(on)
	for o in war.aim_targets(me, on):
		var lines: Array = [str(o.get("words", ""))]
		if not caused:
			lines.append("No just cause: witnesses turn Wary and your regions lose 1 mood.")
		rows.append({"label": "%s: %s" % [str(o["aim"]).capitalize(), _aim_place(str(o.get("at", "")))], "lines": lines,
			"run": func():
				if send({"type": "aim", "on": on, "aim": o["aim"], "at": o.get("at", "")}):
					then.call()})
	ask("Your aim against %s" % m.state.players[on].civ, rows, free_rect().get_center() + Vector2(0, 170), "Name it and march")


func _aim_place(at: String) -> String:
	if m.state.regions.has(at):
		return Names.place(at)
	if m.state.T.has(at):
		return Names.territory(m.state, at)
	return _word_for("link", at) if at.contains("|") else at


func _has_cause(on: int) -> bool:
	return e.war.has_cause(me, on)


func _ask_general() -> void:
	var p := _player()
	if p.pending.is_empty() or p.pending[0]["kind"] != "general" or picker != null:
		return
	var rows: Array = []
	var options: Array = p.pending[0]["options"]
	for i in options.size():
		var o: Variant = options[i]
		var label := str(o.get("title", o.get("name", o.get("spec", "")))) if o is Dictionary else str(o)
		var lines: Array = [str(o["text"])] if o is Dictionary and o.has("text") else []
		rows.append({"label": label.capitalize(), "lines": lines, "run": func(): send({"type": "choice", "index": i})})
	ask("Choose a general", rows, free_rect().get_center() + Vector2(0, 150), "Appoint")


# ================================================================== sealing
func _warnings() -> Array:
	var out: Array = []
	if look != null:
		for w in look.warnings(me):
			out.append(str(w))
	return out


func _seal(always_ask := false) -> void:
	if online != null and App.net.client.sealed.has(me):
		App.net.unseal()
		return
	if not my_turn():
		return
	_cancel_drag()
	cancel()
	var warn: Array = _warnings() if App.settings.get("confirm_alerts", true) else []
	if warn.is_empty() and not always_ask:
		_end_turn()
		return
	_close_confirm()
	confirm_box = Control.new()
	confirm_box.name = "Confirm"
	confirm_box.z_index = 210
	confirm_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(confirm_box)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	confirm_box.add_child(dim)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel", 26, 26))
	confirm_box.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	var t := FM.title("Seal your orders?", 26)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size.x = 440
	v.add_child(t)
	for words in warn:
		var l := FM.wrap(FM.label(words, 16, FM.RED, "strong"), 440)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var back := FM.button("Go back", _close_confirm, "btn", 17)
	back.name = "Back"
	var anyway := FM.button("Seal", _end_turn, "btn_red", 17)
	anyway.name = "Anyway"
	for b in [back, anyway]:
		b.focus_mode = Control.FOCUS_NONE
	var row := FM.row([back, anyway], 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	pc.resized.connect(func(): pc.position = ((get_viewport_rect().size - pc.size) / 2.0).round())
	pc.position = ((get_viewport_rect().size - pc.get_combined_minimum_size()) / 2.0).round()


func _close_confirm() -> void:
	if confirm_box != null:
		confirm_box.hide()
		confirm_box.queue_free()
		confirm_box = null


func _end_turn() -> void:
	if my_turn():
		Feel.stamp(self, seal_btn)
	_close_confirm()
	_cancel_drag()
	_close_picker()
	_unpick()
	if _sheet_open():
		sheets.close()
		map3d.keys_on = true
	march.pin = {}
	sel = {"kind": "", "id": ""}
	give_back_lens()
	_plan_clock = 0.0
	send({"type": "end_turn"})


func _show_handover(pid: int) -> void:
	if handover != null:
		handover.queue_free()
	if _sheet_open():
		sheets.close()
	var q: PlayerState = m.state.players[pid]
	map3d.hold_play = true
	handover = Control.new()
	handover.name = "Handover"
	handover.z_index = 300
	handover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(handover)
	FM.paper_bg(handover)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	handover.add_child(v)
	var bn := FM.banner(q.color, 120)
	bn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(bn)
	for l in [FM.title("Pass the dispatches to", 26, FM.INK_SOFT), FM.title(q.civ, 48),
			FM.italic("Round %d. Everyone else, look away: orders are secret until the round resolves." % m.state.turn, 18)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var b := FM.button("Open the orders", open_orders, "btn_red", 22)
	b.name = "Open"
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(280, 54)
	v.add_child(b)


## The next player has the device.
func open_orders() -> void:
	if handover == null or not handover.visible:
		return
	handover.visible = false
	_plan_clock = 0.0
	map3d.hold_play = false
	map3d.play_round(m.state.playback)
	refresh()
	frame_realm()


# ================================================================== every frame
func _replaying() -> bool:
	if map3d == null or not map3d.is_playing() or map3d.hold_play:
		_replay_since = -1
		return false
	if _replay_since < 0:
		_replay_since = Time.get_ticks_msec()
	return Time.get_ticks_msec() - _replay_since < REPLAY_WAIT


const BattleSheet := preload("res://ui/v66/sheets/battle.gd")
const View := preload("res://core/net/view.gd")

var _battled := {}                 # seat -> the round whose battles were shown
var _looking := ""                 # the battlefield "Show on map" took the player to: the flow waits there


## After the round: the map acts it out, then its battles, then the report, then the Dispatch, then planning.
func _flow() -> void:
	if (handover != null and handover.visible) or _replaying() or _sheet_open() or confirm_box != null or drag_layer != null:
		return
	var s := m.state
	if _looking != "":
		if str(sel["id"]) == _looking:
			return
		_looking = ""
	if sheets != null and s.turn > 1 and _battled.get(me, 0) != s.turn and (s.over or my_turn()):
		_battled[me] = s.turn
		var pid := me
		# online the host has already cut the playback to what this seat may see
		var seen := func(at) -> bool: return App.is_online() or View.in_sight(s, e.rules.war.sight(pid), at)
		var fights: Array = BattleSheet.list(s, pid, seen)
		if not fights.is_empty():
			open_sheet("battle", fights)
			return
	if s.over:
		if not _ended and sheets != null:
			_ended = true
			open_sheet("end")
		return
	if not my_turn():
		return
	if sheets != null:
		if e.stand != null:
			_scores.get_or_add(me, {})[s.turn] = e.stand.score(me)
		if s.turn > 1 and _reported.get(me, 0) != s.turn:
			_reported[me] = s.turn
			open_sheet("report")
			return
		# the Dispatch, and whatever an expedition turns up while planning, each shown once
		var waiting: Array = _player().pending.filter(func(c): return str(c["kind"]) in ["dispatch66", "find66"])
		var key := "%d|%d" % [s.turn, waiting.size()]
		if not waiting.is_empty() and _dispatched.get(me, "") != key:
			_dispatched[me] = key
			open_sheet("dispatch")
			return
	var p := _player()
	var general := "%d|%d|%d" % [me, s.turn, p.pending.size()]
	if not p.pending.is_empty() and p.pending[0]["kind"] == "general" and _asked_general != general and picker == null:
		_asked_general = general
		_ask_general()


func _process(delta: float) -> void:
	if m == null or map3d == null:
		return
	march.place()
	if picked != "":
		overlay_marks.queue_redraw()
	if _held_replay and not _replaying():
		refresh()
	_flow()
	if hint.text != "" and picked == "" and Time.get_ticks_msec() - _said_at > 4000:
		hint.text = ""
	if online != null:          # the host keeps the clocks
		online.clock()
		_place_status()
		return
	if m.state.over or not my_turn() or (handover != null and handover.visible):
		clock_lbl.text = ""
		_place_status()
		return
	_plan_clock += delta
	var left := -1.0
	var clocked := false
	if m.round_mode == "timed":
		clocked = true
		left = float(m.plan_seconds) - _plan_clock
	else:
		var humans := m.state.players.filter(func(q): return not q.is_cpu and not m.state.owned(q.pid).is_empty()).size()
		if humans <= 1:
			clock_lbl.text = ""
			_place_status()
			return
		if m.simultaneous and m.humans_waiting().size() <= 1 and m.human_plans.size() >= 1:
			clocked = true
			left = float(m.last_player_clock) - _plan_clock
	if clocked and left <= 0.0:
		clock_lbl.text = "0:00"
		_place_status()
		_end_turn()
		return
	clock_lbl.text = "%d:%02d" % [int(left) / 60, int(left) % 60] if clocked else ("Ready %d/%d" % [m.human_plans.size(),
		m.state.players.filter(func(q): return not q.is_cpu).size()] if m.simultaneous else "")
	_place_status()


# ================================================================== keys and the drag
## To the next attention slip: go to the place and select it.
func next_slip() -> void:
	if look == null:
		return
	var slips: Array = look.slips(me)
	if slips.is_empty():
		return
	var s: Dictionary = slips[_slip % slips.size()]
	_slip += 1
	var tid := str(s.get("tid", ""))
	var rn := str(s.get("rn", ""))
	if tid != "":
		select("site", tid)
		focus(tid)
	elif rn != "":
		select("region", rn)
		focus(rn)


func _input(ev: InputEvent) -> void:
	if (online != null and online.blocks()) or (game_menu != null and game_menu.is_open()):
		return
	var key: int = ev.keycode if ev is InputEventKey and ev.pressed and not ev.echo else KEY_NONE
	var right: bool = ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT
	if confirm_box != null:
		if key != KEY_NONE:
			get_viewport().set_input_as_handled()
			if key == KEY_ESCAPE:
				_close_confirm()
			elif key in [KEY_ENTER, KEY_KP_ENTER]:
				_end_turn()
		return
	if handover != null and handover.visible:
		if key != KEY_NONE:
			get_viewport().set_input_as_handled()
			if key in [KEY_ENTER, KEY_KP_ENTER]:
				open_orders()
		return
	if drag_layer != null:
		if ev is InputEventMouseMotion:
			# Godot sends itself motions without buttons when the cursor is refreshed, so ask Input too
			if not (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				_cancel_drag()
			else:
				_update_drag(ev.position)
		elif ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_release(ev.position)
			get_viewport().set_input_as_handled()
		elif right or key == KEY_ESCAPE:
			_cancel_drag()
			get_viewport().set_input_as_handled()
		return
	if _sheet_open():
		if key == KEY_ESCAPE:
			close_sheet()
			get_viewport().set_input_as_handled()
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	# a right click on a card is the card's own (Basic Order)
	if right and hand.hovered_card() == null and (picked != "" or picker != null or not march.pin.is_empty()):
		if picker != null or picked != "":
			cancel()
		else:
			march.cancel()
			refresh()
		get_viewport().set_input_as_handled()
		return
	if key == KEY_NONE:
		return
	var used := true
	match key:
		KEY_ESCAPE:
			if picker != null or picked != "":
				cancel()
			elif march.cancel():
				refresh()
			elif str(sel["kind"]) != "":
				select("", "")
			else:
				game_menu.open()
		KEY_ENTER, KEY_KP_ENTER:
			if picker != null:
				confirm_picker()
			elif not march.pin.is_empty():
				march.confirm()
			else:
				used = false
		KEY_SPACE:
			_seal(true)
		KEY_TAB:
			next_slip()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			set_lens(LENSES[key - KEY_1])
		_:
			used = false
	if used:
		get_viewport().set_input_as_handled()
