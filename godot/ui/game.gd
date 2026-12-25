## The game screen, in the field-manual style: resource bar, map plate, army panel, card hand.
## Every action goes through App.submit(), so the same screen works for hot-seat and online play.
extends Control

const HAND_H := 300
const PILE := Vector2(76, 104)     # a corner pile: a small stack and its caption
const HAND_SIDE := 172.0          # kept clear at each end of the hand, for the piles and the seal button
const BAR_H := 62
const REPLAY_WAIT := 8000          # ms the reports wait for the map at most
const CTX_TOP := 128
const HAND_K := 0.56              # size of a card held in the hand
const Names := preload("res://ui/names.gd")
const RegionMap := preload("res://ui/region_map.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const MoveBar := preload("res://ui/move_bar.gd")
const PeopleView := preload("res://ui/people_view.gd")
const AlertSlips := preload("res://ui/alert_slips.gd")
const Supply := preload("res://ui/panels/supply.gd")
const OnlineBar := preload("res://ui/online_bar.gd")
const MENUS := [["Units", "infantry"], ["Goods", "m_goods"], ["Nations", "m_nations"], ["Estates", "m_estates"], ["Wonders", "m_veil"], ["Score", "m_score"], ["Log", "m_log"]]
## each menu popup: [title, width]
const POPUPS := {"Units": ["The army list", 1116], "Goods": ["The goods ledger", 1000], "Nations": ["The nations", 1116],
	"Estates": ["The estates", 1116], "Wonders": ["Wonders and the Veil", 1040], "Score": ["The race", 920], "Alerts": ["Alerts", 720], "Log": ["Dispatches", 760]}
## the head plate's counters: [key, icon]
const RESOURCES := [["gold", "gold"], ["works", "works"], ["Grain", "grain"], ["Materiel", "steel"], ["Luxuries", "lux"],
	["Fuel", "fuel"], ["renown", "renown"], ["energy", "energy"], ["vp", "vp"]]
const RES_HELP := {"gold": "buys cards at a Market, settles debts and pays for agents and mercenaries.",
	"Grain": "feeds your people, armies and settlers.", "Materiel": "arms, ships and heavy building.",
	"Luxuries": "courts, wonders and the Market.", "Fuel": "burnt at Upkeep by rail, engines and industry."}
const UPGRADES := {"draw": "Draws a card", "cheaper": "Costs 1 less", "plus": "Improved (+)"}
const Feel := preload("res://ui/feel.gd")
const FRAMES := {"intrigue": "card_intrigue", "law": "card_law", "war": "card_war"}
const WARES := {"card": "Buy the card", "upgrade": "Improve a card", "dev": "A development, built at once", "merc": "Hire mercenaries", "remove": "Remove a card from your deck"}
const BUILD_NAMES := {"fort": "Fort", "rail": "Railway", "road": "Road"}
const HEADING_NAMES := {"E": "east", "NE": "north-east", "NW": "north-west", "W": "west", "SW": "south-west", "SE": "south-east"}

var m: Match
var me := 0                      # the local seat planning now (or the first local seat)
var map2d: MapView
var map3d: Map3D
var round_lbl: Label
var phase_lbl: Label
var clock_lbl: Label
var clock_icon: TextureRect
var leader_rect: TextureRect
var crest_rect: TextureRect
var fog_btn: Button
var res_box: HBoxContainer
var army_box: VBoxContainer
var hand: FMHand
var ctx_panel: PanelContainer     # the panel on the right: whatever is selected
var seal_btn: Button
var hint: Label
var menu := ""                    # open menu: a MENUS name or ""
var menu_btns := {}
var head_plate: PanelContainer    # phase, clock and the menu buttons: stays above an open menu
var menu_layer: Control           # an open menu: the dimming and the popup over it
var menu_pop: PanelContainer
var menu_title: Label
var menu_scroll: ScrollContainer
var menu_pad: MarginContainer
var menu_body: VBoxContainer
var _menu_shown := ""             # which menu the popup was last filled with
var right_w := 420.0              # width of the right-hand column, from the screen
var pile_open := ""               # "Draw" or "Discard" while that pile is spread out
var pile_view: Control            # the plate showing it
var _pile_sig := ""
var energy_seal: Control
var hand_k := HAND_K
var title_w := 330.0              # width of the nation plate, narrower on small screens
var head_lbl: Label               # running head of the side panel
var results_seen := false         # the results plate has been put away
var results: Control
var _seen := {}                   # what was on the board at the last refresh, to react to what changed
var _acted_on := ""               # the region the last order concerned
var draw_btn: Button
var discard_btn: Button
var _dragging := false
var drag_layer: Control           # the play boxes shown while a card is dragged
var drag_ghost: FMCard            # the card itself, out of the hand and on the pointer
var drag_grab := Vector2.ZERO     # where on the card it was taken hold of
var drag_over: PanelContainer     # the play box under the pointer
var drop_boxes: Array = []        # [{node, act}]
var picked := ""
var picked_i := -1
var card_group := ""             # the picked card's open choice: "muster", "develop", ... or "court"
var muster_shown := ""           # the unit whose full card the muster list shows
var muster_picks: Array = []      # units gathered to be raised with one card
var picking := {}                # a territory is being chosen on the map: {hint, allowed, then}
var sel_region := ""
var sel_territory := ""
var sel_army := {}
var sel_fleet := {}
var march_field := {}             # the selected army's ways over the hexes (Terrain.march_field); {} if it can't march
var march_pin := {}               # an order waiting to be confirmed: {kind: march/attack/move, army, turn, region, hex, cover}
var _cover_note := ""             # why the last click could not widen the pinned cover
var march_hover := Terrain.NO_HEX
var _click_hex := Terrain.NO_HEX  # the mini-hex of the map click being handled
var march_plate: PanelContainer   # the move bar (and the confirm button) under the selected army
var plate_bar: MoveBar
var plate_points: Label
var plate_note: Label
var plate_cover: Label            # "Covers 3 of 5 hexes"
var plate_hint: Label
var plate_btn: Button
var overlay: Control             # draft / choices
var alerts: AlertSlips            # the slips under the nation plate
var nation_plate: PanelContainer
var confirm_box: Control          # "seal anyway?"
var _confirm_seat := -1
var handover: Control            # hot-seat: pass the device
var fog_on := true
var _shown_state: GameState
var _shown_turn := -1
var _held := false              # the choices and reports are waiting for the replay
var _replay_since := -1
var _last_planner := -2
var _plan_clock := 0.0
var _choice_sig := ""
var online: Control              # ui/online_bar.gd, in an online game
var _sent_from := {}             # card id -> where on the screen it went, until the host has answered
var _drag_turn := 0
func _ready() -> void:
	theme = FM.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	m = App.match_
	FM.paper_bg(self)
	var vp := get_viewport_rect().size
	right_w = clampf(vp.x * 0.26, 376.0, 440.0)
	title_w = 330.0 if vp.x >= 1500 else 270.0
	if vp.x < 1500:
		hand_k = 0.5
	Names.civs = m.state.players.map(func(q): return q.civ)
	# ---- the map fills the screen; everything else floats above it
	if App.settings["map_view"] == "3d":
		map3d = Map3D.new()
		add_child(map3d)
		map3d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		map3d.setup(m.state)
		map3d.set_style(7)
		for n in m.state.region_names:
			if m.state.regions[n]["kind"] == "capital" and m.state.regions[n]["owner"] == _local_active():
				map3d.dist = 15.0
				map3d.focus(n)
		map3d.region_clicked.connect(_on_region)
		map3d.sea_clicked.connect(_on_sea)
		map3d.hex_clicked.connect(func(k: Vector2i): _click_hex = k)
		map3d.hex_hovered.connect(func(k: Vector2i):
			march_hover = k
			if march_pin.is_empty():
				_draw_march())
	else:
		map2d = MapView.new()
		map2d.state = m.state
		map2d.hex_size = min((vp.x - 20) / (1.7320508 * (m.state.W + 0.5)), (vp.y - 20) / (1.5 * m.state.H + 0.5))
		map2d.region_clicked.connect(_on_region)
		map2d.sea_clicked.connect(_on_sea)
		add_child(map2d)
	_build_march_plate()                # right above the map, so every panel draws over it
	# ---- top left: the nation's plate
	var tp := FM.floating(self, Vector2(12, 10), Vector2(title_w, 108), "panel", 22, 14)
	nation_plate = tp
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 6)
	tp.add_child(th)
	leader_rect = FM.figure(null, Vector2(52 if vp.x >= 1500 else 44, 72))
	th.add_child(leader_rect)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -3)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(tv)
	crest_rect = FM.figure(null, Vector2(48 if vp.x >= 1500 else 38, 64))
	th.add_child(crest_rect)
	var vol := FM.italic("Vol. I · The Nations", 13)
	vol.clip_text = true
	tv.add_child(vol)
	round_lbl = FM.italic("", 15, FM.INK)
	round_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(round_lbl)
	# ---- top: the resources, on a plain ruled plate
	var bar_w := vp.x - title_w - 24 - right_w - 24
	var bar := FM.floating(self, Vector2(title_w + 24, 10), Vector2(bar_w, BAR_H), "panel", 30, 10)
	res_box = HBoxContainer.new()
	res_box.add_theme_constant_override("separation", 0)
	bar.add_child(res_box)
	# ---- top right: phase and clock, then the menu icons
	var sp := FM.floating(self, Vector2(vp.x - right_w - 12, 10), Vector2(right_w, 124), "panel", 18, 13)
	head_plate = sp
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 2)
	sp.add_child(head)
	var pv := HBoxContainer.new()
	phase_lbl = FM.title("", 18, FM.RED)
	phase_lbl.clip_text = true
	phase_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	phase_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_child(phase_lbl)
	clock_icon = FM.icon_rect("timer", 20)
	pv.add_child(clock_icon)
	clock_lbl = FM.italic("", 15, FM.INK)
	pv.add_child(clock_lbl)
	head.add_child(pv)
	head.add_child(FM.rule())
	var icons := HBoxContainer.new()
	icons.add_theme_constant_override("separation", 2 if vp.x >= 1500 else 0)
	head.add_child(icons)
	for entry in MENUS:
		var nm: String = entry[0]
		var b := _icon_button(entry[1], nm, func(): _open_menu(nm), nm)
		b.focus_mode = Control.FOCUS_NONE       # so that Enter never presses it again
		if vp.x < 1500:                         # eight buttons on the narrower plate
			b.custom_minimum_size.x = 40
			b.add_theme_font_size_override("font_size", 11)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		menu_btns[nm] = b
		icons.add_child(b)
	# the map overlays, kept apart from the menus
	fog_btn = _icon_button("m_fog", "Fog of war", func():
		fog_on = not fog_on
		_shown_state = null
		refresh())
	var toggles := HBoxContainer.new()
	toggles.position = Vector2(title_w + 24, 78)
	toggles.add_theme_constant_override("separation", 4)
	add_child(toggles)
	toggles.add_child(fog_btn)
	var relief_btn := _icon_button("m_relief", "Show the hex grid", func(): pass)
	relief_btn.toggle_mode = true
	relief_btn.toggled.connect(func(on: bool):
		if map3d:
			map3d.set_hex_grid(on))
	toggles.add_child(relief_btn)
	# ---- right: the context panel, ending above the resting hand and the seal
	var panel_end := vp.y - maxf(FMHand.PEEK * hand_k + 10.0, PILE.y + 58.0)
	ctx_panel = FM.floating(self, Vector2(vp.x - right_w - 12, CTX_TOP + 12), Vector2(right_w, panel_end - CTX_TOP - 12), "panel", 18, 18)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 2)
	ctx_panel.add_child(outer)
	var top := HBoxContainer.new()
	head_lbl = FM.italic("", 14)
	head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_lbl.clip_text = true
	top.add_child(head_lbl)
	top.add_child(_close_btn())
	outer.add_child(top)
	outer.add_child(FM.rule())
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(sc)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(stack)
	army_box = VBoxContainer.new()      # the current selection
	army_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	army_box.add_theme_constant_override("separation", 6)
	stack.add_child(army_box)
	# ---- bottom corners: the draw pile and the energy seal (left), the discard pile and the orders seal (right)
	draw_btn = _pile_button(Vector2(12, vp.y - PILE.y - 6), "Draw")
	discard_btn = _pile_button(Vector2(vp.x - PILE.x - 12, vp.y - PILE.y - 6), "Discard")
	energy_seal = Control.new()
	energy_seal.size = Vector2(90, 90)
	energy_seal.position = Vector2(12 + (PILE.x - 90) * 0.5, vp.y - PILE.y - 102).max(Vector2(4, 0))
	energy_seal.draw.connect(_draw_energy)
	add_child(energy_seal)
	seal_btn = FM.button("Seal orders", _seal, "btn_red", 20)
	seal_btn.position = Vector2(vp.x - 162, vp.y - PILE.y - 56)
	seal_btn.size = Vector2(150, 44)
	add_child(seal_btn)
	alerts = AlertSlips.new(self)
	add_child(alerts)
	# ---- bottom: the hand, across the screen between the piles, resting half below the edge
	hand = FMHand.new()
	hand.position = Vector2(HAND_SIDE, vp.y - HAND_H)
	hand.size = Vector2(vp.x - HAND_SIDE * 2, HAND_H)
	hand.blocked = func(): return (online != null and online.blocks()) or menu != "" or drag_layer != null or pile_view != null or overlay != null or results != null or confirm_box != null or (handover != null and handover.visible)
	add_child(hand)
	hand.deck = draw_btn
	hand.pile = discard_btn
	hand.covered = func(): return handover != null and handover.visible
	hand.came_back.connect(func():
		_cancel_drag()
		_deselect()
		refresh())
	Feel.watch(ctx_panel, ctx_panel, false)
	hint = FM.italic("", 18, FM.RED)
	hint.position = Vector2(HAND_SIDE, vp.y - FMHand.PEEK * hand_k - FMHand.RAISE - 46)
	hint.size = Vector2(hand.size.x, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_color_override("font_outline_color", FM.PAPER)
	hint.add_theme_constant_override("outline_size", 12)
	hint.clip_text = true
	add_child(hint)
	_build_menu()                       # over the whole board; the head plate goes above it
	App.applied.connect(func(_pid, _cmd):
		refresh())
	App.game_changed.connect(func():
		m = App.match_
		refresh())
	if App.is_online():
		online = OnlineBar.new(self)
		add_child(online)
	App.run_cpus()
	refresh()

func _icon_button(icon: String, tip: String, action: Callable, caption := "", side := 40) -> Button:
	var b := FM.button(caption, action, "btn", 13)
	b.icon = FM.icon(icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP if caption != "" else VERTICAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(46, 56) if caption != "" else Vector2(side, side)
	b.add_theme_font_override("font", FM.font("body"))
	for state_name in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var sb: StyleBox = theme.get_stylebox(state_name, "Button").duplicate()
		sb.set_content_margin_all(2 if caption != "" else 6)
		b.add_theme_stylebox_override(state_name, sb)
	b.tooltip_text = tip
	return b

## The draw and discard piles: a small stack of card backs, drawn, with its name below.
func _pile_button(at: Vector2, nm: String) -> Button:
	var b := FM.button("", func(): _open_pile(nm), "btn", 18)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.position = at
	b.size = PILE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.draw.connect(_draw_pile.bind(b, nm))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	add_child(b)
	return b

func _draw_pile(b: Button, nm: String) -> void:
	var ci := b.get_canvas_item()
	var full := Rect2(3, 2, 64, 82)
	var tint := FM.SLATE if nm == "Draw" else FM.SEPIA
	for i in [2, 1, 0]:
		var r := Rect2(full.position + Vector2(3, 3) * i, full.size)
		b.draw_rect(r, FM.LIGHT)
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for s in 4:
			FM.Ink.line(ci, c[s], c[(s + 1) % 4], FM.INK, 1.2, i * 4 + s)
	FM.Ink.wash(ci, full.grow(-5.0), Color(tint, 0.6 if b.is_hovered() else 0.34), nm.hash())
	FM.Ink.corners(ci, full.grow(-2.0), 9.0)
	var mid := full.get_center()
	b.draw_circle(mid, 22.0, FM.LIGHT)
	b.draw_arc(mid, 22.0, 0.0, TAU, 40, FM.INK, 1.4, true)
	var p: PlayerState = m.state.players[me]
	var count := str(Feel.ticked(b, "%d|%d|%s" % [m.get_instance_id(), me, nm], (p.deck if nm == "Draw" else p.discard).size()))
	b.draw_string(FM.font("title"), Vector2(mid.x - 22, mid.y + 9), count, HORIZONTAL_ALIGNMENT_CENTER, 44, 24, FM.INK)
	b.draw_rect(Rect2(mid.x - 30, 90, 60, 15), Color(FM.PAPER, 0.92))
	b.draw_string(FM.font("italic"), Vector2(mid.x - 30, 102), nm, HORIZONTAL_ALIGNMENT_CENTER, 60, 15, FM.INK)

## The Energy left, as a large wax seal above the draw pile.
func _draw_energy() -> void:
	var p: PlayerState = m.state.players[me]
	var at := energy_seal.size * 0.5
	var blob := PackedVector2Array()
	for i in 22:
		blob.append(at + Vector2.from_angle(TAU * i / 22.0) * (39.0 + FM.Ink.jit(i, 7) * 6.0))
	energy_seal.draw_colored_polygon(blob, FM.RED if p.energy > 0 else Color("#8d8983"))
	blob.append(blob[0])
	energy_seal.draw_polyline(blob, FM.INK, 1.4, true)
	energy_seal.draw_arc(at, 31.0, 0.0, TAU, 40, Color(FM.LIGHT, 0.55), 1.2, true)
	var text := "%d/%d" % [p.energy, m.rules.energy_max(p)]
	Feel.pips(energy_seal, "%d|%d" % [m.get_instance_id(), me], p.energy, m.rules.energy_max(p))
	energy_seal.draw_string(FM.font("title"), Vector2(0, at.y + 11), text, HORIZONTAL_ALIGNMENT_CENTER, energy_seal.size.x, 32, FM.LIGHT)

func _open_menu(nm: String) -> void:
	_close_pile()
	menu = "" if menu == nm else nm
	get_viewport().gui_release_focus()
	refresh()

func _close_menu() -> void:
	menu = ""
	refresh()

func _open_pile(nm: String) -> void:
	if menu != "":
		_close_menu()
	pile_open = nm
	_pile_sig = ""
	_refresh_piles(m.state.players[me])

func _close_pile() -> void:
	pile_open = ""
	if pile_view != null:
		pile_view.queue_free()
		pile_view = null

func _deselect() -> void:
	_close_pile()
	menu = ""
	picked = ""
	picked_i = -1
	card_group = ""
	muster_picks = []
	picking = {}
	sel_region = ""
	sel_territory = ""
	sel_army = {}
	sel_fleet = {}
	march_pin = {}

func _local_active() -> int:
	if m.state.over:
		return App.local_seats[0] if not App.local_seats.is_empty() else 0
	var a := m.active().pid
	return a if App.local_seats.has(a) else (App.local_seats[0] if not App.local_seats.is_empty() else 0)

func _my_turn() -> bool:
	return not m.state.over and App.local_seats.has(m.active().pid)

func send(cmd: Dictionary) -> void:
	App.submit(me, cmd)

# ================================================================== refresh
func refresh() -> void:
	me = _local_active()
	var s := m.state
	var p: PlayerState = s.players[me]
	if m.simultaneous and m.planning_pid != _last_planner:
		_plan_clock = 0.0
		if m.planning_pid >= 0 and _last_planner >= 0 and App.local_seats.size() > 1 and m.planning_pid != _last_planner:
			_show_handover(m.planning_pid)
		_last_planner = m.planning_pid
	var wars: Array = m.rules.wars_of(me).map(func(q): return s.players[q].civ if q is int else Names.kingdom(q))
	round_lbl.text = "%s\nPl. %s · round %d of %d%s" % [p.civ, FM.roman(maxi(1, min(s.turn, s.rounds))), min(s.turn, s.rounds), s.rounds, ("  ·  at war with " + ", ".join(wars)) if not wars.is_empty() else ""]
	leader_rect.texture = ArtMap.leader(p.civ)
	crest_rect.texture = ArtMap.crest(p.civ)
	if s.over:
		phase_lbl.text = "The game is over"
	elif not _my_turn():
		phase_lbl.text = "Waiting for %s" % m.active().civ
	elif s.stats.has("countdown_from"):
		var left: int = s.rounds - s.turn
		phase_lbl.text = "The last round" if left <= 0 else "%d more round%s after this" % [left, "" if left == 1 else "s"]
	else:
		phase_lbl.text = "Plan your orders"
	fog_btn.modulate = Color.WHITE if fog_on else Color(1, 1, 1, 0.5)
	fog_btn.tooltip_text = "Fog of war: " + ("on" if fog_on else "off")
	_refresh_resources(p)
	_refresh_hand(p)
	if drag_layer != null and online != null and (picked_i < 0 or not _my_turn() or m.state.turn != _drag_turn):
		_cancel_drag.call_deferred()
	_refresh_map(p)
	_refresh_context(p)
	_draw_march()                # after the panel, which has just made a new move bar
	_refresh_piles(p)
	_refresh_alerts(p)           # before the menu, which may list them
	_refresh_menu(p)
	Feel.heard(self)
	if online != null:
		online.after_refresh()
	# news of the round waits until the map has finished acting it out
	_held = _replaying()
	if _held:
		if overlay != null:
			overlay.queue_free()
			overlay = null
		return
	_react(p)
	_show_choice(p)
	_show_results()

## Is the map still acting out the last round? Never waited for longer than REPLAY_WAIT.
func _replaying() -> bool:
	if map3d == null or not map3d.is_playing() or map3d.hold_play:
		_replay_since = -1
		return false
	if _replay_since < 0:
		_replay_since = Time.get_ticks_msec()
	return Time.get_ticks_msec() - _replay_since < REPLAY_WAIT


func _process(delta: float) -> void:
	if _held and not _replaying():
		refresh()
	_place_march_plate()
	_place_menu()
	if alerts != null:
		alerts.visible = _alerts_allowed()
	if clock_icon != null:
		clock_icon.visible = clock_lbl.text != ""
	if online != null:          # the host keeps the clocks
		online.clock()
		return
	if m == null or m.state.over or not _my_turn() or (handover != null and handover.visible):
		clock_lbl.text = ""
		return
	_plan_clock += delta
	var left := -1.0
	var clocked := false
	if m.round_mode == "timed":
		clocked = true
		left = float(m.plan_seconds) - _plan_clock
	else:
		# Ready: once everyone else has sealed, the last player gets the last-player clock
		var humans := m.state.players.filter(func(q): return not q.is_cpu and not m.state.owned(q.pid).is_empty()).size()
		if humans <= 1:
			clock_lbl.text = ""
			return
		if m.simultaneous and humans > 1 and m.humans_waiting().size() <= 1 and m.human_plans.size() >= 1:
			clocked = true
			left = float(m.last_player_clock) - _plan_clock
	if clocked and left <= 0.0:
		clock_lbl.text = "0:00"
		_end_turn()
		return
	clock_lbl.text = "%d:%02d" % [int(left) / 60, int(left) % 60] if clocked else ("Ready %d/%d" % [m.human_plans.size(), m.state.players.filter(func(q): return not q.is_cpu).size()] if m.simultaneous else "")

func _clear(box: Control) -> void:
	for c in box.get_children():
		c.queue_free()

# ================================================================== alerts
## Slips stay away while the map acts out a round, while the device is passed, and under choices and piles.
func _alerts_allowed() -> bool:
	return _my_turn() and overlay == null and pile_view == null and results == null and drag_layer == null and not _dragging \
		and not _held and (handover == null or not handover.visible) and (map3d == null or not map3d.is_playing())

func _refresh_alerts(p: PlayerState) -> void:
	if confirm_box != null and (_confirm_seat != me or not _my_turn()):
		_close_confirm()
	var top := nation_plate.position.y + nation_plate.size.y + 8.0
	alerts.position = Vector2(12, top)
	var room := energy_seal.position.y - 8.0 - top      # down to the Energy seal
	alerts.fill(p, title_w, room)
	alerts.visible = _alerts_allowed()

## The seal button: a last word while something urgent is still open.
func _seal() -> void:
	if online != null and App.net.client.sealed.has(me):
		App.net.unseal()
		return
	if not App.settings.get("confirm_alerts", true) or not _my_turn() or alerts.urgent().is_empty():
		_end_turn()
		return
	_close_confirm()
	_confirm_seat = me
	confirm_box = Control.new()
	confirm_box.z_index = 210
	confirm_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(confirm_box)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	confirm_box.add_child(dim)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel", 26, 28))
	confirm_box.add_child(pc)
	Feel.popup(confirm_box, pc, "seal")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	_centred(v, FM.title("Seal these orders?", 26), 460)
	v.add_child(FM.rule())
	for a in alerts.urgent().slice(0, 8):
		var l := FM.label(a["text"], 16, FM.RED, "strong")
		l.tooltip_text = AlertSlips.tip_of(a)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_child(FM.row([FM.icon_rect(a["icon"], 22), l], 9))
	v.add_child(FM.rule())
	var back := FM.button("Go back", _close_confirm, "btn", 17)
	var anyway := FM.button("Seal anyway", func():
		_close_confirm()
		_end_turn(), "btn_red", 17)
	var row := FM.row([back, anyway], 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	pc.resized.connect(func(): pc.position = ((get_viewport_rect().size - pc.size) / 2.0).round())
	pc.position = ((get_viewport_rect().size - pc.get_combined_minimum_size()) / 2.0).round()

func _close_confirm() -> void:
	if confirm_box != null:
		confirm_box.queue_free()
		confirm_box = null

# ================================================================== resources
func _res(icon: String, value: String, tip: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.tooltip_text = tip
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(FM.icon_rect(icon, 28 if get_viewport_rect().size.x >= 1500 else 18))
	h.add_child(FM.label(value, 18))
	Feel.tick(h.get_child(1), "%d|%d|%s" % [m.get_instance_id(), me, icon], value)
	h.add_theme_constant_override("separation", 3)
	for c in h.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if res_box.get_child_count() > 0 and get_viewport_rect().size.x >= 1500:
		res_box.add_child(FM.divider(26))
	res_box.add_child(h)

# ================================================================== resources
func _refresh_resources(p: PlayerState) -> void:
	_clear(res_box)
	var led: Dictionary = m.rules.ledger(p)
	for key in RESOURCES:
		var k: String = key[0]
		var value := ""
		match k:
			"gold": value = FM.thousands(int(p.gold))
			"works": value = str(int(p.works))
			"renown": value = str(p.renown)
			"energy": value = "%d/%d" % [p.energy, m.rules.energy_max(p)]
			"vp": value = "%d/%d" % [p.vp, _target()]
			_: value = str(int(p.stock[k]))
		_res(key[1], value, _res_tip(k, p, led))

func _target() -> int:
	return int(m.rules.q["targets"].get(str(m.state.seats), 18))

## What a resource is for, and what the next Upkeep is sure to do to it.
func _res_tip(key: String, p: PlayerState, led: Dictionary) -> String:
	var t: Array[String] = []
	match key:
		"renown":
			t.append("Renown %d of %d" % [p.renown, 10])
			t.append("Your name in the world: it scores when high, sways kingdoms and breaks final ties.")
		"energy":
			t.append("Energy %d of %d" % [p.energy, m.rules.energy_max(p)])
			t.append("Cards cost Energy to play. It refills each round.")
		"vp":
			t.append("Score %d, first to %d starts the last two rounds" % [p.vp, _target()])
			for source in p.vp_src:
				t.append("    %s  %d" % [source, p.vp_src[source]])
		"works":
			var l: Dictionary = led["labour"]
			t.append("Works %d: labour for building and mustering this round." % l["have"])
			t.append("    Going into projects at Upkeep  %d" % l["projects"])
			t.append("    Will be lost  %d" % l["wasted"])
			t.append("Unused labour is lost.")
			t.append("")
			t.append("Next round: %d Works" % int(led["works"]["sure"]))
			for line in led["works"]["lines"]:
				t.append("    %s  %+d" % [line[0], int(line[1])])
		_:
			t.append("%s: %s" % [{"gold": "Gold"}.get(key, key), RES_HELP[key]])
			if key == "Grain":
				var food: Dictionary = m.rules.ppl.food(p)
				var next: Dictionary = m.rules.ppl.forecast(p)
				t.append("")
				t.append("Made this round  %d" % food["harvest"])
				t.append("%d of %d people live off the land." % m.rules.ppl.living_off_land(p))
				t.append("People need  %d" % food["people"])
				t.append("Armies need  %d" % food["armies"])
				t.append("Spare  %d" % food["spare"])
				if food["short"] > 0:
					t.append("Short  %d: someone goes hungry" % food["short"])
				t.append("People at the next Upkeep: %+d" % (next["arrive"].size() - next["leave"].size()))
			if led.has(key):
				t.append("")
				t.append("Sure to change at the next Upkeep: %+d" % int(led[key]["sure"]))
				for line in led[key]["lines"]:
					t.append("    %s  %+d" % [line[0], int(line[1])])
	return "\n".join(t)

# ================================================================== hand
static func nice(n: String) -> String:
	return Names.place(n)

## A territory has no name of its own: its type and its region.
func _tname(tid: String) -> String:
	if not m.state.T.has(tid):
		return tid
	return "%s, %s" % [m.state.TTYPE.get(tid, "land"), nice(m.state.T[tid]["h"])]

func _price(price: Dictionary) -> String:
	var parts: Array = []
	for k in price:
		if int(price[k]) > 0:
			parts.append("%d %s" % [int(price[k]), {"gold": "Gold", "works": "Works", "energy": "Energy"}.get(k, k)])
	return ", ".join(parts)

func _card_title(c: String) -> String:
	return Describe.card(m.rules, m.state.players[me], c)["name"]

func _card_body(c: String) -> String:
	var p: PlayerState = m.state.players[me]
	var text: String = Describe.card(m.rules, p, c)["text"]
	var up: String = p.upgrades.get(c, "")
	if up != "":
		text = "%s. %s" % [UPGRADES[up], text]
	return text

func _card_pic(c: String) -> Texture2D:
	var s := m.state
	var id := c.substr(2)
	match c.left(2):
		"R:":
			if s.regions.has(id):
				var pic := ArtMap.region(s, s.regions[id])
				return pic if pic != null else FM.tex("pic_plains")
			return FM.tex("pic_plains")
		"C:":
			var d: Dictionary = Content.table("CARDS4").get(id, {})
			var art := ArtMap.court(id, d.get("effect", {}))
			if art != null:
				return art
			return FM.tex({"intrigue": "pic_intrigue", "war": "pic_military", "exploration": "pic_coast", "trade": "pic_coast"}.get(d.get("kind", ""), "pic_court"))
		"I:":
			var found := ArtMap.issue(id.split("@")[0])
			return found if found != null else FM.tex("pic_issue")
	return FM.tex("pic_court")

func _card_frame(c: String) -> String:
	match c.left(2):
		"R:":
			return "card_land"
		"I:":
			return "card_issue"
		"T:":
			return "card_sig"
	if c.begins_with("C:" + Rules.RITE):
		return "card_rite"
	return FRAMES.get(Content.table("CARDS4").get(c.substr(2), {}).get("kind", ""), "card_court")

func make_card(c: String, k: float = 0.5, cost := -2) -> FMCard:
	var p: PlayerState = m.state.players[me]
	var cv: int = cost if cost != -2 else m.rules.card_cost(p, c, "resolve" if c.begins_with("I:") else "")
	var fc := FMCard.make(_card_title(c), _card_body(c), _card_pic(c), _card_frame(c), cv, k)
	fc.tooltip_text = _card_tooltip(p, c)
	fc.key = c
	return fc

## The hand as shown: online, a card whose play the host has not answered is already gone from it.
func _held_cards(p: PlayerState) -> Array:
	if online == null:
		return p.hand
	var out: Array = p.hand.duplicate()
	for c in App.net.client.cards_sent():
		out.erase(c)
	return out

## The host turned the play down: the card swings home, with the reason.
func play_refused(card: String, why: String) -> void:
	if _sent_from.has(card):
		hand.returning[card] = _sent_from[card]
		_sent_from.erase(card)
	refresh()
	for fc in hand.cards:
		if fc.key == card:
			hand.refuse(fc, why)
			return

func _refresh_hand(p: PlayerState) -> void:
	var my := _my_turn() and m.active().pid == me
	var held := _held_cards(p)
	if picked_i >= held.size() or (picked_i >= 0 and held[picked_i] != picked):
		picked_i = held.find(picked)
	var list: Array = []
	for i in held.size():
		var c: String = held[i]
		var fc := make_card(c, hand_k)
		fc.visible = not (i == picked_i and c == picked and drag_layer != null)
		fc.in_fan = true
		fc.draggable = true
		fc.selected = i == picked_i and c == picked
		fc.disabled = not my
		if my and fc.cost > p.energy:
			fc.why = "Not enough Energy: this takes %d and you have %d." % [fc.cost, p.energy]
		if my:
			fc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		fc._restyle()
		fc.pressed.connect(func():
			var again := picked_i == i and picked == c
			_deselect()
			if not again:
				picked = c
				picked_i = i
			refresh())
		fc.drag_started.connect(func(): _start_drag(i, c, fc.grab))
		list.append(fc)
	hand.seat = "%d|%d" % [m.get_instance_id(), me]
	hand.set_cards(list)
	seal_btn.disabled = not my
	seal_btn.text = "Seal orders" if m.simultaneous else "End turn"
	if m.state.over:
		hint.text = ""
	elif not my:
		hint.text = "" if online != null else "Orders are sealed. The round resolves when every nation is ready."
	elif not picking.is_empty():
		hint.text = picking["hint"] + " (right click to cancel)"
	else:
		hint.text = ""

# ------------------------------------------------------------------ what a card can do
## One thing to do with the picked card, checked against the rules. `then` replaces sending it at once.
func _entry(p: PlayerState, c: String, label: String, action: String, arg: Dictionary, icon := "m_log", help := "", then := Callable()) -> Dictionary:
	var check: Dictionary = m.rules.check_play(p, c, action, arg)
	var act := Callable()
	if check["why"] == "":
		act = then if then.is_valid() else func(): _play_card(c, action, arg)
	return {"label": label, "help": help, "cost": check["cost"], "price": check["price"], "why": check["why"], "act": act, "icon": icon,
		"project": check.get("project", false)}

## An entry that leads to a further choice: it is open if anything behind it is.
func _group(c: String, name: String, label: String, icon: String, help: String, subs: Array, none := "") -> Dictionary:
	var open := subs.filter(func(x): return x["act"].is_valid())
	var why: String = "" if not open.is_empty() else (subs[0]["why"] if not subs.is_empty() else none)
	var act := Callable()
	if why == "":
		act = func():
			picked = c
			picked_i = _held_cards(m.state.players[me]).find(c)
			card_group = name
			refresh()
	return {"label": label, "help": help if why == "" else why, "cost": (open[0]["cost"] if not open.is_empty() else -1), "price": {}, "why": why, "act": act, "icon": icon}

func _play_card(c: String, action: String, arg: Dictionary) -> void:
	if c.begins_with("R:"):
		_acted_on = c.substr(2)
	_discard_flight(c)
	_deselect()
	send({"type": "play", "card": c, "action": action, "arg": arg})
	refresh()

func _card_tooltip(p: PlayerState, c: String) -> String:
	var t: Array[String] = [_card_title(c), _card_body(c)]
	if c.begins_with("I:") and m.rules.iss != null:
		var price: Dictionary = m.rules.iss.price(p, c)
		var cost: Dictionary = {"energy": price["energy"]}
		cost.merge(price["cost"])
		t.append("To resolve: " + (_price(cost) if _price(cost) != "" else "free"))
	return "\n".join(t)

## The top level of what p can do with card c: what the drag boxes and the side panel first show.
func _card_options(p: PlayerState, c: String) -> Array:
	if not _my_turn() or m.active().pid != me:
		return []
	if c.begins_with("I:"):
		return [_entry(p, c, "Resolve it", "resolve", {}, "morale", "Pay its price and the card is gone.")]
	if c.begins_with("T:"):
		return [_entry(p, c, "Call on the treaty", "treaty", {}, "peace", "Use what the treaty gives.")]
	if c.begins_with("R:"):
		return _region_options(p, c)
	var subs := _court_options(p, c)
	if subs.size() <= 1:
		return subs
	return [_group(c, "court", "Play…", "m_log", "Choose how.", subs)]

func _region_options(p: PlayerState, c: String) -> Array:
	var r: Dictionary = m.state.regions.get(c.substr(2), {})
	if r.is_empty():
		return []
	var by := {}
	for pl in m.rules.plays_for(p, c):
		if not by.has(pl["action"]):
			by[pl["action"]] = []
		by[pl["action"]].append(pl)
	var subs := func(action: String) -> Array:
		return by.get(action, []).map(func(pl): return {"label": "", "why": pl["why"], "cost": pl["cost"], "act": (func(): pass) if pl["ok"] else Callable()})
	var got: Dictionary = m.rules.dev.region_output(r)
	var out: Array = [_entry(p, c, "Levy", "levy", {}, "works", "Collect its yield again: " + (_price(got) if _price(got) != "" else "nothing"))]
	out.append(_group(c, "muster", "Muster", "infantry", "Raise a unit here.", subs.call("muster"), "Nothing can be raised here."))
	out.append(_group(c, "expand", "Expand", "move", "Settle free land next to it.", subs.call("expand"), "No free land borders this region."))
	if by.has("voyage"):
		out.append(_group(c, "voyage", "Voyage", "ship", "Send a ship to unknown shores.", subs.call("voyage")))
	out.append(_group(c, "develop", "Develop", "m_relief", "Build one of its three developments.", subs.call("develop"), "Nothing is offered here."))
	if by.has("caravan"):
		out.append(_group(c, "caravan", "Caravan", "gold", "Open a trade route from here.", subs.call("caravan")))
	return out

## Every way to play a court card or a rite, each with its target.
func _court_options(p: PlayerState, c: String) -> Array:
	var name := c.substr(2)
	if name.begins_with(Rules.RITE):
		return _rite_options(p, c)
	var s := m.state
	var d: Dictionary = Content.table("CARDS4").get(name, {})
	var e: Dictionary = m.rules.card_effect(p, name)
	var help: String = d.get("text", "")
	var out: Array = []
	var rivals: Array = s.players.filter(func(q): return q.pid != me)
	if e.has("op"):
		for q in rivals:
			out.append_array(_op_entries(p, c, e["op"], q, q.civ))
	elif e.has("spymaster"):
		for q in rivals:
			out.append(_entry(p, c, "Place an agent in %s" % Names.short(q.civ), "card", {"pid": q.pid}, "m_spy", help))
			if int(p.agents.get(q.pid, 0)) > 0:
				for op in Content.table("OPERATIONS")["ops"]:
					out.append_array(_op_entries(p, c, op, q, "%s, %s" % [op, Names.short(q.civ)], true))
	elif name == "Embargo":
		for q in rivals:
			out.append(_entry(p, c, "Embargo %s" % Names.short(q.civ), "card", {"pid": q.pid}, "war", help))
	elif e.has("march"):
		for a in m.rules.war.armies_of(me):
			out.append(_entry(p, c, "%s, %s" % [_army_name(a), nice(a["reg"])], "card", {"army": a["id"]}, "infantry", help))
	elif e.has("merc"):
		for t in m.rules.war.roster(p, false):
			out.append(_entry(p, c, "Hire %s" % UnitCard.data(t).get("title", t), "card", {"unit": t}, UnitCard.role_icon(t), help))
	elif e.has("survey"):
		for r in s.owned(me):
			for id in r.get("offer", []):
				out.append(_develop_entry(p, c, "card", r, id, {"region": r["name"]}))
	if out.is_empty():
		out.append(_entry(p, c, "Play", "card", {}, "m_log", help))
	return out

## One operation against rival q: Steal asks what, Sabotage and Incite ask where.
func _op_entries(p: PlayerState, c: String, op: String, q: PlayerState, label: String, named := false) -> Array:
	var base := {"pid": q.pid}
	if named:
		base["op"] = op
	var help: String = Content.table("CARDS4").get(op, {}).get("text", "")
	if op == "Steal":
		return Content.table("DIPLOMACY")["goods"].map(func(g):
			var arg := base.merged({"what": g})
			return _entry(p, c, "%s: take %s" % [label, {"gold": "Gold"}.get(g, g)], "card", arg, "m_spy", help))
	if Content.table("OPERATIONS")["ops"][op] != "territory":
		return [_entry(p, c, label, "card", base, "m_spy", help)]
	var tids: Array = m.rules.territories_of(q.pid)
	var good := tids.filter(func(t): return m.rules.check_play(p, c, "card", base.merged({"tid": t}))["why"] == "")
	var probe: String = good[0] if not good.is_empty() else (tids[0] if not tids.is_empty() else "")
	return [_entry(p, c, label + "…", "card", base.merged({"tid": probe}), "m_spy", help, func():
		pick_place("Choose a territory of %s" % q.civ, func(t): return good.has(t), func(t): _play_card(c, "card", base.merged({"tid": t}))))]

func _rite_options(p: PlayerState, c: String) -> Array:
	var circle := c.substr(2).trim_prefix(Rules.RITE)
	var info: Dictionary = Content.table("CIRCLES4").get(circle, {})
	var out: Array = []
	for over in [false, true]:
		var effects: Dictionary = info.get("over" if over else "rite", {})
		var word := "Overcast" if over else "Cast"
		var help := "%s (%d Veil)" % [info.get("over_text" if over else "text", ""), m.rules.veil.rite_veil(over)]
		var targets: Array = []        # [label, target]
		if effects.has("army_edge"):
			targets = m.rules.war.armies_of(me).map(func(a): return [_army_name(a), a["id"]])
		elif effects.has("fleet_move"):
			targets = m.state.fleets.filter(func(f): return f["owner"] == me).map(func(f): return ["Fleet in " + nice(f["sea"]), f["id"]])
		elif effects.has("storm"):
			targets = m.state.seas.keys().map(func(z): return [nice(z), z])
		elif effects.has("resolve_issue"):
			targets = p.hand.filter(func(x): return x.begins_with("I:")).map(func(x): return [_card_title(x), x])
		elif effects.has("close_rift") or effects.has("see") or effects.has("wreck") or effects.has("blight") \
				or int(effects.get("calm", 99)) <= 1 or int(effects.get("heal", 99)) <= 2:
			var arg := {"over": over}
			out.append(_entry(p, c, "%s on a territory…" % word, "card", arg, "m_veil", help, func():
				pick_place("Choose the target of the rite", func(_t): return true, func(t): _play_card(c, "card", {"over": over, "target": t}))))
			continue
		else:
			out.append(_entry(p, c, word, "card", {"over": over}, "m_veil", help))
			continue
		if targets.is_empty():
			out.append({"label": word, "help": help, "cost": 1, "price": {}, "why": "There is nothing to aim it at.", "act": Callable(), "icon": "m_veil"})
		for t in targets:
			out.append(_entry(p, c, "%s on %s" % [word, t[0]], "card", {"over": over, "target": t[1]}, "m_veil", help))
	return out

## The territories of region r that development `id` can go on; [""] if the region card itself takes it.
func _sites(p: PlayerState, r: Dictionary, id: String) -> Array:
	var tids: Array = r["terr"].keys()
	tids.sort()
	var out := tids.filter(func(t): return m.rules.dev.why_not(p, r, id, t) == "")
	if out.is_empty() and m.rules.dev.why_not(p, r, id, "") == "":
		return [""]
	return out

## Building one offered development: where there is a choice of site, it is asked for on the map.
func _develop_entry(p: PlayerState, c: String, action: String, r: Dictionary, id: String, extra := {}) -> Dictionary:
	var sites := _sites(p, r, id)
	var tids: Array = r["terr"].keys()
	tids.sort()
	var first: String = sites[0] if not sites.is_empty() else (tids[0] if not tids.is_empty() else "")
	var arg := {"id": id, "tid": first}
	arg.merge(extra)
	var site: String = "" if first == "" else ("on " + m.state.TTYPE.get(first, "land"))
	if sites.size() > 1:
		site = "choose the site"
	var label := "%s%s" % [id, (" (%s)" % nice(r["name"])) if extra.has("region") else ""]
	var then := Callable()
	if sites.size() > 1:
		then = func():
			pick_place("Choose where to build the %s" % id, func(t): return sites.has(t), func(t):
				_play_card(c, action, arg.merged({"tid": t}, true)))
	var entry := _entry(p, c, label, action, arg, "m_relief", Content.table("DEVELOPMENTS")[id]["text"], then)
	entry["site"] = site
	return entry

# ------------------------------------------------------------------ the card in the side panel
func _card_view(p: PlayerState) -> void:
	army_box.add_child(FM.heading(_card_title(picked), 24))
	if card_group != "" and card_group != "court":
		_group_view(p, picked)
		return
	var opts := _court_options(p, picked) if card_group == "court" else _card_options(p, picked)
	_line(army_box, _card_body(picked), 15, FM.INK_SOFT, "italic")
	if opts.is_empty():
		_line(army_box, "This card can't be played right now.", 15)
	for o in opts:
		_option_row(army_box, o)
	if picked.begins_with("R:") and m.state.regions.has(picked.substr(2)):
		army_box.add_child(FM.rule())
		_region_view(picked.substr(2), false)      # the card's own heading names it

## One option as a button; greyed with the reason under it when it can't be done.
func _option_row(box: Control, o: Dictionary, help := false) -> Button:
	var tail: Array = []
	if o["cost"] >= 0:
		tail.append("%d Energy" % o["cost"])
	tail.append_array(_price_words(o["price"], o.get("project", false)))
	if o.get("site", "") != "":
		tail.append(o["site"])
	var b := FM.button(o["label"] + ("\n" + " · ".join(tail) if not tail.is_empty() else ""), o["act"] if o["act"].is_valid() else func(): pass, "btn", 14)
	b.icon = FM.icon(o["icon"])
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 24)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.tooltip_text = o["help"]
	b.disabled = not o["act"].is_valid()
	box.add_child(b)
	if o["why"] != "" and b.disabled:
		_line(box, o["why"], 13, FM.RED, "italic")
	elif help and o["help"] != "":
		_line(box, o["help"], 13, FM.INK_SOFT, "italic")
	return b

## A price in words; a project pays its goods now and its Works as they come.
func _price_words(price: Dictionary, project: bool) -> Array:
	var now: Dictionary = price.duplicate()
	var total := int(now.get("works", 0))
	if project:
		now.erase("works")
	var out: Array = [] if _price(now) == "" else [_price(now)]
	if project:
		var p: PlayerState = m.state.players[me]
		var rate := int(m.rules.ledger(p).get("works", {}).get("sure", 0))
		if rate < total:
			out.append("Project: %d of %d Works a round" % [maxi(rate, 0), total])
		else:       # only this round is too short of labour
			out.append("Project: %d of %d Works now, the rest later" % [int(p.works), total])
	return out

## The second step of a region card: which unit, which way, which building, which market.
func _group_view(p: PlayerState, c: String) -> void:
	var rn := c.substr(2)
	var r: Dictionary = m.state.regions[rn]
	army_box.add_child(FM.button("‹ Back", func():
		card_group = ""
		muster_picks = []
		refresh(), "btn", 14))
	match card_group:
		"muster":
			_muster_view(p, c, r)
		"expand":
			var bonus: Dictionary = m.rules.expand_bonus(p, r)
			var span: Array = m.rules.settle.range_of(p, r, "", bonus)
			_option_row(army_box, _entry(p, c, "Let the settlers spread", "expand", {"target": ""}, "move", "They claim %d to %d hexes wherever there is room." % span), true)
			var aims: Array = m.rules.settle.targets(p, r)
			var probe: String = aims[0] if not aims.is_empty() else ""
			_option_row(army_box, _entry(p, c, "Aim at a territory…", "expand", {"target": probe}, "m_relief", "Click a highlighted territory next to the region.", func():
				pick_place("Choose where the settlers go", func(t): return aims.has(t), func(t): _play_card(c, "expand", {"target": t}))), true)
		"voyage":
			_line(army_box, "Choose a heading. The ship reports when it lands or turns back.", 14, FM.INK_SOFT, "italic")
			for h in m.rules.settle.headings(p, r):
				_option_row(army_box, _entry(p, c, "Sail %s" % HEADING_NAMES.get(h, h), "voyage", {"heading": h}, "ship"))
		"develop":
			_line(army_box, "The next development costs %s." % _price(m.rules.dev.cost(r)), 14, FM.INK_SOFT, "italic")
			for id in r.get("offer", []):
				_option_row(army_box, _develop_entry(p, c, "develop", r, id), true)
		"caravan":
			for d in m.rules.trade.destinations(p, r):
				var who := "wild shores"
				if d["owner"] is int:
					who = m.state.players[d["owner"]].civ
				elif d["owner"] != null:
					who = Names.kingdom(d["owner"])
				var label := "%s to %s" % ["Merchantman" if d["sea"] else "Caravan", _tname(d["to"]) if not d["rumour"] else "a rumoured market"]
				var about := "%s · +%d Gold a round%s · %d round%s out · %s risk" % [who, d["income"],
					(", +%d to them" % d["gain"]) if d["gain"] > 0 else "", d["rounds"], "" if d["rounds"] == 1 else "s", d["risk"]]
				var o := _entry(p, c, label, "caravan", {"dest": {"to": d["to"], "sea": d["sea"]}}, "ship" if d["sea"] else "gold", about)
				_option_row(army_box, o, true)

## The muster list: click units to gather them, then raise them all with the one card.
func _muster_view(p: PlayerState, c: String, r: Dictionary) -> void:
	var roster: Array = m.rules.war.roster(p, false) + m.rules.war.roster(p, true)
	if roster.is_empty():
		_line(army_box, "Your nation can raise nothing yet.", 15)
		return
	if not roster.has(muster_shown):
		muster_shown = roster[0]
	muster_picks = muster_picks.filter(func(u): return roster.has(u))
	var places: int = m.rules.ppl.muster_cap(p, r)
	_line(army_box, "%d of %d places. Click a unit to add it." % [muster_picks.size(), places], 15, FM.INK, "strong")
	var chips := _chip_flow()
	var any := false
	for t in roster:
		var room: bool = muster_picks.size() < places and m.rules.check_play(p, c, "muster", {"units": muster_picks + [t]})["why"] == ""
		var chip := _unit_chip(t, func():
			muster_shown = t
			if room:
				muster_picks.append(t)
			refresh())
		chip.modulate = Color.WHITE if room else Color(1, 1, 1, 0.45)
		chips.add_child(chip)
		any = any or room
	if not any and muster_picks.size() < places:
		_line(army_box, "You can pay for no more.", 14, FM.INK_SOFT, "italic")
	if not muster_picks.is_empty():
		_line(army_box, "To be raised. Click one to take it back.", 13, FM.INK_SOFT, "italic")
		var chosen := _chip_flow()
		for i in muster_picks.size():
			chosen.add_child(_unit_chip(muster_picks[i], func():
				muster_picks.remove_at(i)
				refresh()))
	var label := "Raise" if muster_picks.size() < 2 else "Raise %d units" % muster_picks.size()
	if muster_picks.is_empty():
		var none := FM.button("Raise", func(): pass, "btn", 15)
		none.disabled = true
		army_box.add_child(none)
	else:
		var entry := _entry(p, c, label, "muster", {"units": muster_picks.duplicate()}, UnitCard.role_icon(muster_picks[0]), "Raise them in this region.")
		_option_row(army_box, entry)
		if _would_starve(p, muster_picks, entry["price"]):
			_line(army_box, "Not enough Grain: someone would go hungry.", 14, FM.RED, "strong")
	var full: Control = UnitCard.unit(muster_shown)
	full.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	army_box.add_child(full)

func _chip_flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	army_box.add_child(flow)
	return flow

func _unit_chip(t: String, clicked: Callable) -> Control:
	var chip: Control = UnitCard.chip(t)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chip.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			clicked.call())
	return chip

## Would the next Upkeep still feed everyone once these are raised?
func _would_starve(p: PlayerState, units: Array, price: Dictionary) -> bool:
	var now := 0
	for a in m.rules.war.armies_of(p.pid):
		now += a["units"].size()
	var land := units.filter(func(t): return not UnitCard.data(t).get("sea", false)).size()
	var per := float(m.rules.q["units_per_grain"])
	var extra := ceili((now + land) / per) - ceili(now / per)
	var food: Dictionary = m.rules.ppl.food(p)
	var held: int = int(p.stock.get("Grain", 0)) + m.rules.ppl.coming(p, "Grain") - int(price.get("Grain", 0))
	return extra > 0 and held < food["people"] + food["armies"] + extra

# ------------------------------------------------------------------ choosing a territory on the map
## Close the menu; the next click on a territory `allowed` says yes to calls `then` with it.
func pick_place(hint_text: String, allowed: Callable, then: Callable) -> void:
	menu = ""
	_close_pile()
	march_pin = {}
	picking = {"hint": hint_text, "allowed": allowed, "then": then}
	refresh()

## Close the menu, move the map to a territory and select its region.
func show_place(tid: String) -> void:
	if not m.state.T.has(tid):
		return
	_deselect()
	sel_region = m.state.T[tid]["h"]
	sel_territory = tid
	if map3d:
		map3d.focus(sel_region)
	refresh()

func _picked_territory(region: String, under: String) -> void:
	var allowed: Callable = picking["allowed"]
	var tid := under
	if not m.state.T.has(tid) or m.state.T[tid]["h"] != region or not allowed.call(tid):
		tid = ""
		var tids: Array = m.state.regions.get(region, {}).get("terr", {}).keys()
		tids.sort()
		for t in tids:       # a click on the region of the only choice counts
			if allowed.call(t):
				tid = t
				break
	if tid == "":
		return
	var then: Callable = picking["then"]
	picking = {}
	then.call(tid)
	refresh()

# ------------------------------------------------------------------ dragging a card onto a play box
func _start_drag(i: int, c: String, grab := Vector2(-1, -1)) -> void:
	_end_drag()
	_deselect()
	picked = c
	picked_i = i
	_dragging = true
	_drag_turn = m.state.turn
	refresh()
	_dragging = false
	var p: PlayerState = m.state.players[me]
	drag_layer = Control.new()
	drag_layer.z_index = 180
	drag_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	drag_layer.mouse_filter = Control.MOUSE_FILTER_STOP      # drops are read in _input; this holds the drag cursor
	drag_layer.mouse_default_cursor_shape = Control.CURSOR_DRAG
	add_child(drag_layer)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_layer.add_child(dim)
	Feel.ease_in(dim, null)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_layer.add_child(centre)
	Feel.ease_in(centre, centre)
	var opts := _card_options(p, c)
	var grid := GridContainer.new()
	grid.columns = clampi(opts.size(), 1, 4)
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(grid)
	for o in opts:
		var tail: Array = []
		if o["cost"] >= 0:
			tail.append("%d Energy" % o["cost"])
		if _price(o["price"]) != "":
			tail.append(_price(o["price"]))
		grid.add_child(_drop_box(o["label"], o["help"] if o["act"].is_valid() else o["why"], " · ".join(tail), o["act"], o["icon"]))
	if opts.is_empty():
		grid.add_child(_drop_box("Can't be played", "Nothing to do with this card right now.", "", Callable()))
	drag_ghost = make_card(c, hand_k)
	drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_ghost.tooltip_text = ""
	drag_grab = grab if grab.x >= 0.0 else drag_ghost.size * Vector2(0.5, 0.2)
	drag_layer.add_child(drag_ghost)
	hand.carry(drag_ghost, i, drag_grab)      # the hand moves it: lag, swing and shadow
	if i >= 0 and i < hand.cards.size():
		hand.cards[i].visible = false

## The card shrinks over a play box, so that the box can still be read, and the box takes a blue wash.
func _hover_box(box: PanelContainer) -> void:
	if box == drag_over:
		return
	for d in drop_boxes:
		Feel.lit(d["node"], FM.box("panel", 26, 20), 2 if d["node"] == box else (1 if d["act"].is_valid() else 0))
	drag_over = box
	if box != null:
		Feel.Sfx.play("hover")
	hand.carry_small(box != null, box.get_global_rect().end.y if box != null else 0.0)

## A drop on nothing, Escape or a right click: the card swings back to its slot.
func _cancel_drag() -> void:
	if drag_ghost == null:
		_end_drag()
		return
	Feel.Sfx.play("card_drop")
	hand.take_back(picked_i, drag_ghost)
	_end_drag()
	refresh()

func _drop_box(label: String, help: String, cost: String, act: Callable, icon := "m_log") -> PanelContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", FM.box("panel", 26, 20))
	box.custom_minimum_size = Vector2(228, 200)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	var pic := FM.icon_rect(icon, 52)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	for row in [[FM.title(label, 20), label], [FM.italic(help, 14, FM.INK_SOFT), help], [FM.title(cost, 16, FM.RED), cost]]:
		var l: Label = row[0]
		if row[1] == "":
			continue
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 188
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	box.modulate.a = 1.0 if act.is_valid() else 0.6
	if act.is_valid():      # the places that will take the card light up while it is held
		Feel.lit(box, FM.box("panel", 26, 20), 1)
	drop_boxes.append({"node": box, "act": act})
	return box

func _end_drag() -> void:
	if drag_layer != null:
		drag_layer.queue_free()
		ctx_panel.visible = true
	drag_layer = null
	drag_ghost = null
	drag_over = null
	drop_boxes.clear()

func _input(ev: InputEvent) -> void:
	if online != null and online.blocks():
		return
	if confirm_box != null:          # only its own buttons, or Escape to go back
		if ev is InputEventKey and ev.pressed and not ev.echo:
			get_viewport().set_input_as_handled()
			if ev.keycode == KEY_ESCAPE:
				_close_confirm()
		return
	if drag_layer == null:
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_ENTER, KEY_KP_ENTER] and not march_pin.is_empty() \
				and menu == "" and overlay == null and (handover == null or not handover.visible):
			get_viewport().set_input_as_handled()
			_confirm_pin()
			return
		if not picking.is_empty() and ((ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT) \
				or (ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE)):
			picking = {}
			get_viewport().set_input_as_handled()
			refresh()
			return
		if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
			if menu != "":             # only the menu is put away
				_close_menu()
				get_viewport().set_input_as_handled()
				return
			if pile_view != null:      # only the pile is put away; the selection stays
				_close_pile()
				get_viewport().set_input_as_handled()
				return
			if not march_pin.is_empty():    # first the plan, then the selection
				march_pin = {}
				get_viewport().set_input_as_handled()
				refresh()
				return
			_deselect()
			refresh()
		return
	# ask Input too: Godot sends itself mouse motions without buttons whenever the cursor has to be refreshed
	if ev is InputEventMouseMotion and not (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_cancel_drag()       # the button was let go somewhere we never heard about
	elif ev is InputEventMouseMotion:
		var over: PanelContainer = null
		for d in drop_boxes:
			if d["act"].is_valid() and d["node"].get_global_rect().has_point(ev.position):
				over = d["node"]
		_hover_box(over)
	elif ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var act := Callable()
		for d in drop_boxes:
			if d["node"].get_global_rect().has_point(ev.position):
				act = d["act"]
		get_viewport().set_input_as_handled()
		if act.is_valid():
			hand.play_into = ev.position
			hand.take_back(picked_i, drag_ghost)
			_end_drag()
			act.call()
			hand.play_into = Vector2.INF
			refresh()
		else:
			_cancel_drag()
	elif (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT) or (ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE):
		_cancel_drag()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ reactions: show on the board what just changed
## The played card leaves the hand: into the place it was dropped, or over to the discard pile.
func _discard_flight(c: String) -> void:
	if picked_i >= 0 and picked_i < hand.cards.size() and hand.cards[picked_i].key == c:
		_sent_from[c] = hand.play_into if hand.play_into != Vector2.INF else discard_btn.get_global_rect().get_center()
		hand.gone(picked_i)

# ------------------------------------------------------------------ reactions: show on the board what just changed
func _board_now(p: PlayerState) -> Dictionary:
	var s := m.state
	var built := {}
	for tid in s.devs:
		var up: int = s.devs[tid].filter(func(d): return not d["ruin"]).size()
		built[s.T[tid]["h"]] = built.get(s.T[tid]["h"], 0) + up
	var regions := {}
	for rn in s.region_names:
		var r: Dictionary = s.regions[rn]
		regions[rn] = [r["owner"], hash([r["imps"], built.get(rn, 0)])]
	var have := {"gold": p.gold, "works": p.works, "grain": p.stock["Grain"], "steel": p.stock["Materiel"], "lux": p.stock["Luxuries"], "fuel": p.stock["Fuel"]}
	return {"me": me, "regions": regions, "roads": s.road.size() + s.rail.size(), "have": have}

## Rings and rising icons over whatever changed since the last look, whoever changed it (as far as it can be seen).
func _react(p: PlayerState) -> void:
	if map3d == null or map3d.mh == null or m.state.mhex == null:
		return
	var now := _board_now(p)
	var was := _seen
	_seen = now
	if was.is_empty() or was["me"] != now["me"]:
		return
	var spot := func(rn: String) -> Variant:
		var at: Variant = map3d.region_spot(rn)
		if at == null or (fog_on and not map3d.fog_vals.is_empty()):
			var i: int = -1 if at == null else map3d.mh.index_at(Vector2(at.x, at.z))
			if i < 0 or map3d.fog_vals[i] == 0:
				return null
		return at
	for rn in now["regions"]:
		var a: Array = was["regions"].get(rn, [])
		var b: Array = now["regions"][rn]
		var at: Variant = spot.call(rn)
		if a.is_empty() or a == b or at == null:
			continue
		if a[0] != b[0]:
			map3d.ping(at, m.state.players[b[0]].color if b[0] >= 0 else Color("#6b6f76"), 1.1)
		else:
			map3d.ping(at, Color("#d08a12"))
			map3d.rise(at, [[FM.icon("works"), "Built"]])
	var home := _acted_on
	if home == "":
		for r in m.state.owned(me):
			if r["kind"] == "capital":
				home = r["name"]
	var gains: Array = []
	for k in now["have"]:
		var d: int = int(now["have"][k]) - int(was["have"][k])
		if d != 0:
			gains.append([FM.icon(k), "%+d" % d])
	var here: Variant = spot.call(home) if m.state.regions.has(home) else null
	if here != null:
		if not gains.is_empty():
			map3d.rise(here, gains)
		if now["roads"] > was["roads"]:
			map3d.ping(here, Color("#8a6a3c"), 0.8)
	_acted_on = ""

# ------------------------------------------------------------------ the context panel
func _refresh_context(p: PlayerState) -> void:
	_clear(army_box)
	head_lbl.text = "Field orders"
	ctx_panel.visible = true
	if drag_layer != null or _dragging:
		ctx_panel.visible = false
	elif not picking.is_empty():
		army_box.add_child(FM.heading(picking["hint"], 20))
		_line(army_box, "Click a highlighted territory on the map.", 15)
		army_box.add_child(FM.button("Cancel", func():
			picking = {}
			refresh(), "btn", 15))
	elif picked != "" and p.hand.has(picked):
		_card_view(p)
	elif not sel_fleet.is_empty():
		_fleet_panel(p, sel_fleet)
	elif not sel_army.is_empty():
		_army_view(p, sel_army)
	elif sel_region != "" and m.state.regions.has(sel_region):
		_region_view(sel_region)
	elif _my_turn() and not m.rules.claimable(p).is_empty():
		army_box.add_child(FM.heading("In revolt", 20))
		for tid in m.rules.claimable(p):
			_claim_button(army_box, p, tid)
	else:
		ctx_panel.visible = false

## The corner piles and the Energy seal; and the spread-out pile, rebuilt only when what it shows has changed.
func _refresh_piles(p: PlayerState) -> void:
	draw_btn.queue_redraw()
	discard_btn.queue_redraw()
	energy_seal.queue_redraw()
	energy_seal.tooltip_text = _res_tip("energy", p, {})
	draw_btn.tooltip_text = "Draw pile: %d cards" % p.deck.size()
	discard_btn.tooltip_text = "Discard pile: %d cards" % p.discard.size()
	if pile_open == "":
		return
	# the draw pile is shown alphabetically: its order stays secret. The discard is newest first.
	var list: Array = (p.deck if pile_open == "Draw" else p.discard).duplicate()
	if pile_open == "Draw":
		list.sort_custom(func(a, b): return _card_title(a).naturalnocasecmp_to(_card_title(b)) < 0)
	else:
		list.reverse()
	var sig := str([pile_open, me, list])
	if sig != _pile_sig:
		_pile_sig = sig
		_build_pile_view(list)

func _build_pile_view(list: Array) -> void:
	var scrolled := 0
	if pile_view != null:
		scrolled = pile_view.find_child("Scroll", true, false).scroll_vertical
		pile_view.queue_free()
	var vp := get_viewport_rect().size
	pile_view = Control.new()
	pile_view.z_index = 190
	pile_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(pile_view)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_pile())
	pile_view.add_child(dim)
	var sz := Vector2(minf(1116, vp.x - 80), vp.y - 120)
	var pc := FM.floating(pile_view, ((vp - sz) / 2.0).round(), sz, "panel", 26, 26)
	Feel.popup(pile_view, pc, "pile")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	var top := HBoxContainer.new()
	var th := FM.title("%s pile (%d)" % [pile_open, list.size()], 26)
	th.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(th)
	var x := FM.button("×", _close_pile, "btn", 18)
	x.tooltip_text = "Close"
	top.add_child(x)
	v.add_child(top)
	if pile_open == "Draw":
		v.add_child(FM.italic("Listed alphabetically: the order you will draw them in is secret.", 14))
	v.add_child(FM.rule())
	if list.is_empty():
		var none := FM.italic("Nothing here yet." if pile_open == "Discard" else "The draw pile is empty.", 18)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		none.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(none)
	var sc := ScrollContainer.new()
	sc.name = "Scroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.visible = not list.is_empty()
	v.add_child(sc)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 8)
	sc.add_child(pad)
	var grid := GridContainer.new()
	grid.columns = clampi(int((sz.x - 60) / 176.0), 1, 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	pad.add_child(grid)
	for c in list:
		var fc := make_card(c, 0.5)
		fc.mouse_filter = Control.MOUSE_FILTER_PASS      # the wheel goes through to the list
		grid.add_child(fc)
	sc.set_deferred("scroll_vertical", scrolled)

# ================================================================== map
## People, room and likely arrivals in each of p's own territories, for the map.
func _people_shown(p: PlayerState) -> Dictionary:
	var ppl = m.rules.ppl
	var coming: Array = ppl.forecast(p)["arrive"]
	var out := {}
	for tid in m.rules.territories_of(p.pid):
		out[tid] = [ppl.count(tid), ppl.capacity(tid), coming.count(tid)]
	return out


func _refresh_map(p: PlayerState) -> void:
	var targets := {}
	var seas := {}
	if not picking.is_empty():
		for tid in m.state.T:
			if picking["allowed"].call(tid):
				targets[m.state.T[tid]["h"]] = true
	# a chosen land card lights up its region
	var lit := picked.substr(2) if picked.begins_with("R:") else sel_region
	_refresh_march(p)
	if not march_field.get("range", {}).is_empty():
		lit = ""                 # the army's own region lit up would drown the shaded range
	if not sel_fleet.is_empty() and sel_fleet["owner"] == me and _my_turn():
		for z in m.state.seas:
			if _can_sail(sel_fleet, z):
				seas[z] = true
	if map2d:
		map2d.state = m.state
		map2d.targets = targets
		map2d.attack_targets = {}
		map2d.sea_targets = seas
		map2d.selected = lit
		map2d.selected_sea = sel_fleet.get("sea", "")
		map2d.queue_redraw()
	if map3d:
		var want_viewer := me if fog_on and not m.state.over else -1
		if _shown_state != m.state or _shown_turn != m.state.turn or map3d.viewer != want_viewer:
			map3d.viewer = want_viewer
			map3d.show_state(m.state, lit)
			_shown_state = m.state
			_shown_turn = m.state.turn
		map3d.hover_hexes = not march_field.is_empty()
		map3d.show_people(_people_shown(p))
		map3d.show_range(march_field.get("range", {}))      # before highlight, which paints it
		map3d.highlight(targets, {}, seas, lit)

func _on_region(n: String) -> void:
	var hit := _click_hex
	_click_hex = Terrain.NO_HEX
	# what is under the pointer: an army piece of yours, or ground
	var mine: Dictionary = {}
	var piece := false
	var territory := ""
	if map3d and map3d.mh != null:
		var i: int = map3d.mh.index_at(map3d._last_hit)
		if i >= 0:
			territory = map3d.mh.tid[i]
	if not picking.is_empty():
		_picked_territory(n, territory)
		return
	if map3d and map3d.mh != null:
		var under := _piece_at(hit)
		if not under.is_empty():
			mine = under
			piece = true
	else:
		for a in m.rules.war.armies_of(me):
			if a["reg"] == n:
				mine = a
				piece = true
				break
	# with an army in hand a click only plots; the second click, Enter or the button sends
	if not sel_army.is_empty() and _my_turn() and sel_army["owner"] == me and not march_field.is_empty():
		if _hex_march():
			if _march_click(n, hit, mine):
				return
		elif not piece:
			for k in march_field["range"]:      # the flat map: any hex of the region clicked
				var i: int = m.state.mhex.index[k]
				if m.state.T[m.state.mhex.tid[i]]["h"] == n:
					_pin_march(k, n)
					return
	_deselect()
	if piece:        # a wide army's hexes may lie outside its own region
		n = mine["reg"]
		territory = mine.get("ter", territory)
	sel_region = n
	sel_territory = territory
	sel_army = mine if piece else {}
	refresh()

# ------------------------------------------------------------------ marching: plot, then confirm
## Your army under the pointer, or {}: one covering the clicked hex comes before one whose figure is hit.
func _piece_at(hit: Vector2i) -> Dictionary:
	var mine: Array = m.rules.war.armies_of(me)
	if _hex_march():
		var on: Array = mine.filter(func(a): return m.state.mhex.footprint(a).has(hit))
		for a in on:      # where two overlap: the one centred there, else the one already in hand
			if m.state.mhex.army_key(a) == hit:
				return a
		if not on.is_empty():
			return sel_army if on.has(sel_army) else on[0]
	for a in mine:
		if _on_piece(a):
			return a
	return {}

## Is the click on this army's piece? Its base on the ground, or the figure standing on it.
func _on_piece(a: Dictionary) -> bool:
	var spot: Variant = map3d._army_spot(a)
	if spot != null and map3d._last_hit.distance_to(spot) < 0.2:
		return true
	var node: Node3D = map3d._army_nodes.get(a["id"])
	if node == null or not node.visible:
		return false
	var base: Vector2 = map3d.cam.unproject_position(node.global_position)
	var top: Vector2 = map3d.cam.unproject_position(node.global_position + Vector3(0, 0.36, 0))
	var h := maxf(16.0, base.distance_to(top))
	return Rect2(base.x - h * 0.4, base.y - h, h * 0.8, h * 1.1).has_point(map3d._press)

## A click while the selected army can march over the hexes: edit the pinned cover, confirm, or move the pin.
## `under` is your army's piece that was clicked, if any. False: the click means something else.
func _march_click(n: String, hit: Vector2i, under: Dictionary) -> bool:
	var a := sel_army
	var ter: Terrain = m.rules.ter
	var from: Vector2i = march_field["from"]
	var wide := MiniHex.cover_max(a) > 1
	var pinned := not march_pin.is_empty()
	_cover_note = ""
	if pinned:
		var to: Vector2i = march_pin["hex"]
		var cover: Array = march_pin["cover"]
		if hit == to:
			_confirm_pin()
			return true
		if cover.has(hit):       # and whatever hung on to the rest by it
			march_pin["cover"] = MiniHex.joined(to, cover.filter(func(k): return k != hit), MiniHex.cover_max(a))
			refresh()
			return true
		if ter.cover_options(a, march_field, to, cover).has(hit):
			march_pin["cover"] = cover + [hit]
			refresh()
			return true
		if wide and cover.size() >= MiniHex.cover_max(a) and _beside(cover, hit) and _may_cover(hit):
			var n_units: int = a["units"].size()
			_cover_note = "Covers its %d hexes" % MiniHex.cover_max(a) if n_units >= MiniHex.COVER_MAX else "Only %d units: %d hexes at most" % [n_units, n_units]
			refresh()
			return true
	if not under.is_empty() and under["id"] != a["id"]:
		return false
	var own_piece: bool = not pinned and not under.is_empty()
	if own_piece or hit == from:       # spread out anew where it stands
		if not wide:
			return false
		_pin_march(from, a["reg"])
		return true
	if march_field["range"].has(hit):
		_pin_march(hit, n)
		return true
	return false

func _pin_march(to: Vector2i, region: String) -> void:
	var a := sel_army
	var cover: Array = m.state.mhex.footprint(a) if to == march_field["from"] else m.rules.ter.cover_default(a, march_field, to)
	march_pin = {"region": region, "hex": to, "cover": cover, "army": a["id"], "turn": m.state.turn}
	refresh()

func _beside(cover: Array, k: Vector2i) -> bool:
	return MiniHex.neighbours(k).any(func(nb): return cover.has(nb))

func _may_cover(k: Vector2i) -> bool:
	return march_field["range"].has(k) or march_field["own"].has(k) or k == march_field["from"]

## Does this cover differ from the hexes the army holds now?
func _cover_changed(a: Dictionary, cover: Array) -> bool:
	var now: Array = m.state.mhex.footprint(a)
	return now.size() != cover.size() or not cover.all(func(k): return now.has(k))

## Armies are moved over the mini-hexes (3D map), not region by region.
func _hex_march() -> bool:
	return map3d != null and m.state.mhex != null and m.rules.ter.on()

func _confirm_pin() -> void:
	if march_pin.is_empty() or sel_army.is_empty() or not _my_turn():
		return
	var pin := march_pin
	var a := sel_army
	if _march_route()["path"].is_empty() or _march_idle():
		return
	march_pin = {}
	_cover_note = ""
	march_hover = Terrain.NO_HEX
	var cover: Array = pin["cover"].map(func(k): return [int(k.x), int(k.y)])
	send({"type": "march", "army": a["id"], "hex": [int(pin["hex"].x), int(pin["hex"].y)], "cover": cover,
		"storm": bool(pin.get("storm", false))})
	refresh()

## Once per refresh: the selected army's routes, and whether the pinned march still stands.
func _refresh_march(_p: PlayerState) -> void:
	march_field = {}
	if not sel_army.is_empty() and sel_army["owner"] == me and _my_turn() and m.state.mhex != null and m.rules.ter.on():
		march_field = m.rules.ter.march_field(sel_army)
	if march_pin.is_empty():
		_cover_note = ""
		return
	var keep: bool = not march_field.is_empty() and march_pin["army"] == sel_army["id"] and march_pin["turn"] == m.state.turn
	keep = keep and not m.rules.ter.march_path(march_field, march_pin["hex"])["path"].is_empty()
	if keep:
		march_pin["cover"] = m.rules.ter.cover_clean(sel_army, march_field, march_pin["hex"], march_pin["cover"])
	else:
		march_pin = {}
		_cover_note = ""

## The march already ordered for the selected army, or {}.
func _ordered() -> Dictionary:
	var order: Dictionary = sel_army.get("order", {})
	return order if order.get("kind", "") == "march" else {}

## The pinned route, else the one to the hex under the pointer.
func _march_route() -> Dictionary:
	var to: Vector2i = march_hover
	if not march_pin.is_empty():
		to = march_pin.get("hex", Terrain.NO_HEX)
	if march_field.is_empty() or to == Terrain.NO_HEX:
		return {"path": [], "cost": [], "reach": 0}
	return m.rules.ter.march_path(march_field, to)

static func _num(x: float) -> String:
	x = snappedf(x, 0.1)
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x

## The hexes to show for the army in hand, and how many they are: the pinned cover with what may be added, else
## the suggestion for the hex under the pointer, else the ordered cover, else (a count only) what it holds now.
func _cover_shown() -> Dictionary:
	var out := {"cover": [], "more": {}, "chosen": false, "n": 0}
	if sel_army.is_empty() or m.state.mhex == null:
		return out
	var a := sel_army
	out["n"] = m.state.mhex.footprint(a).size()
	if march_field.is_empty():
		return out
	var ter: Terrain = m.rules.ter
	if not march_pin.is_empty():
		out["cover"] = march_pin["cover"]
		out["more"] = ter.cover_options(a, march_field, march_pin["hex"], march_pin["cover"])
		out["chosen"] = true
	elif march_field["range"].has(march_hover):
		out["cover"] = ter.cover_default(a, march_field, march_hover)
	elif not _ordered().is_empty():
		out["cover"] = _ordered()["cover"]
		out["chosen"] = true
	if not out["cover"].is_empty():
		out["n"] = out["cover"].size()
	return out

## The odds of the march that is pinned, else of the one ordered; {} when it starts no fight.
func _odds() -> Dictionary:
	var plan: Dictionary = march_pin if not march_pin.is_empty() else _ordered()
	if plan.is_empty() or sel_army.is_empty() or sel_army["owner"] != me:
		return {}
	return m.rules.war.odds(sel_army, plan["hex"], plan["cover"])

## Is the march's goal behind walls somebody else holds? Then the player may storm them.
func _walled() -> bool:
	if march_pin.is_empty() or m.state.mhex == null:
		return false
	var mh: MiniHex = m.state.mhex
	var tid: String = mh.tid[mh.index[march_pin["hex"]]]
	var holder: Variant = m.rules.ter.holder(tid)
	if holder is int and holder == me:
		return false
	return holder != null and m.rules.war.walls_left(tid) > 0

## Draw the route and the cover on the map and bring the move bar up to date.
func _draw_march() -> void:
	var route := _march_route()
	var shown := _cover_shown()
	var pinned := not march_pin.is_empty()
	if route["path"].is_empty() and not _ordered().is_empty():
		var order := _ordered()
		route = {"path": order["path"], "cost": order["cost"], "reach": order["path"].size() - 1}
		pinned = true
	if map3d:
		map3d.show_path(route["path"], route["reach"], pinned)
		map3d.show_cover(shown["cover"] if menu == "" else [], shown["more"], shown["chosen"])
	if sel_army.is_empty() or sel_army["owner"] != me or march_plate == null:
		return
	var a := sel_army
	var full: float = m.rules.ter.army_mp(a)
	var takes := 0.0
	if route["reach"] > 0:
		takes = minf(route["cost"][-1], full)
	plate_bar.set_points(full, full, takes)
	plate_points.text = "%s of %s" % [_num(takes), _num(full)]
	var odds := _odds()
	plate_note.text = "Odds %d%%" % roundi(float(odds["chance"]) * 100.0) if not odds.is_empty() else ""
	plate_note.visible = plate_note.text != ""
	var most := MiniHex.cover_max(a)
	var thin: bool = _hex_march() and most > 1 and m.rules.ter.thin(a, shown["n"])
	plate_cover.text = "Covers %d of %d hexes%s" % [shown["n"], most, " · thin: −1 in battle" if thin else ""] if _hex_march() and most > 1 else ""
	plate_cover.visible = plate_cover.text != ""
	plate_cover.add_theme_color_override("font_color", FM.RED if thin else FM.INK)
	var hint_text := ""
	if not march_pin.is_empty() and most > 1:
		hint_text = _cover_note if _cover_note != "" else ("Click hexes to add or drop" if shown["n"] < most else "")
	plate_hint.text = hint_text
	plate_hint.visible = hint_text != ""
	plate_hint.add_theme_color_override("font_color", FM.RED if _cover_note != "" else FM.INK_SOFT)
	plate_btn.visible = not march_pin.is_empty()
	plate_btn.text = _march_word()
	plate_btn.disabled = _march_idle()

## What the confirm button says.
func _march_word() -> String:
	if not march_pin.is_empty():
		if not march_field.is_empty() and march_pin["hex"] == march_field["from"]:
			return "Draw in" if march_pin["cover"].size() < m.state.mhex.footprint(sel_army).size() else "Spread out"
		if not _odds().is_empty():
			return "Attack"
	return "March"

## Staying put with the same hexes: nothing to send.
func _march_idle() -> bool:
	return not march_pin.is_empty() and not march_field.is_empty() and march_pin["hex"] == march_field["from"] \
			and not _cover_changed(sel_army, march_pin["cover"])

# ------------------------------------------------------------------ fleets
## Can fleet f reach sea z this round?
func _can_sail(f: Dictionary, z: String) -> bool:
	if z == f["sea"]:
		return false
	var navy = m.rules.war._navy()
	var way: Array = navy.route(f["sea"], z)
	return way.size() >= 2 and way.size() - 1 <= navy.speed(f)

func _build_march_plate() -> void:
	march_plate = PanelContainer.new()
	march_plate.add_theme_stylebox_override("panel", FM.box("panel", 16, 9))
	march_plate.visible = false
	add_child(march_plate)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	march_plate.add_child(v)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	plate_bar = MoveBar.new()
	row.add_child(plate_bar)
	plate_points = FM.italic("", 14, FM.INK)
	row.add_child(plate_points)
	plate_note = FM.italic("", 14, FM.RED)
	plate_cover = FM.label("", 14)
	plate_hint = FM.italic("", 13)
	for l in [plate_note, plate_cover, plate_hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	plate_btn = FM.button("March", _confirm_pin, "btn_red", 16)
	plate_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate_btn.focus_mode = Control.FOCUS_NONE
	v.add_child(plate_btn)

## Every frame: the plate stands by the army's piece, clear of the hexes being chosen.
func _place_march_plate() -> void:
	if march_plate == null:
		return
	var at: Variant = null
	if map3d and not sel_army.is_empty() and sel_army["owner"] == me and picking.is_empty() and menu == "" and picked == "" and drag_layer == null and not _dragging and pile_view == null \
			and overlay == null and not (is_instance_valid(results) and results.visible) and not (is_instance_valid(handover) and handover.visible):
		at = map3d.army_on_screen(sel_army["id"])
	march_plate.visible = at != null
	if at != null:
		march_plate.reset_size()
		var spot := _plate_spot(at, march_plate.size)
		if alerts != null and alerts.visible and alerts.get_child_count() > 0 and alerts.get_global_rect().intersects(Rect2(spot, march_plate.size)):
			spot.x = alerts.get_global_rect().end.x + 8.0        # not under the slips
		march_plate.position = spot.round()

## Under the piece if that hides none of the hexes in question; else below, beside or above them.
func _plate_spot(at: Vector2, sz: Vector2) -> Vector2:
	var under := at + Vector2(-sz.x * 0.5, 14)
	if not _hex_march():
		return under
	var mh: MiniHex = m.state.mhex
	var hexes: Array = mh.footprint(sel_army)
	var pinned := not march_pin.is_empty()
	if pinned:
		hexes = march_pin["cover"]
	var keep := Rect2()
	var first := true
	for k in hexes:
		var r := _hex_on_screen(k, 1.0)
		keep = r if first else keep.merge(r)
		first = false
	if pinned:      # room round the goal, so that the plate stays put while hexes are added
		keep = keep.merge(_hex_on_screen(march_pin["hex"], 2.6))
	if first or not Rect2(under, sz).intersects(keep):
		return under
	var vp := get_viewport_rect().size
	var room := Rect2(8, 140, vp.x - 16, vp.y - 140 - FMHand.PEEK * hand_k - 8)
	if ctx_panel.visible:
		room.size.x = ctx_panel.position.x - 16
	var mid := keep.get_center()
	for spot in [Vector2(mid.x - sz.x * 0.5, keep.end.y + 4), Vector2(keep.end.x + 8, mid.y - sz.y * 0.5),
			Vector2(keep.position.x - sz.x - 8, mid.y - sz.y * 0.5), Vector2(mid.x - sz.x * 0.5, keep.position.y - sz.y - 4)]:
		if room.encloses(Rect2(spot, sz)):
			return spot
	return under

## The screen box round a mini-hex, `k_size` times as wide.
func _hex_on_screen(k: Vector2i, k_size: float) -> Rect2:
	var i: int = map3d.mh.index.get(k, -1)
	var j: int = -1
	for nb in MiniHex.neighbours(k):
		j = map3d.mh.index.get(nb, -1)
		if j >= 0:
			break
	if i < 0 or j < 0:
		return Rect2()
	var at := func(c: Vector2) -> Vector2: return map3d.cam.unproject_position(Vector3(c.x, map3d.height_at(c), c.y))
	var mid: Vector2 = at.call(map3d.mh.centre[i])
	var half := mid.distance_to(at.call(map3d.mh.centre[j])) * 0.55 * k_size
	return Rect2(mid - Vector2(half, half), Vector2(half, half) * 2.0)

func _on_sea(sz: String) -> void:
	if not picking.is_empty():
		return
	if not sel_fleet.is_empty() and sel_fleet["owner"] == me and _my_turn() and _can_sail(sel_fleet, sz):
		send({"type": "sail", "fleet": sel_fleet["id"], "to": sz})
		refresh()
		return
	var here: Array = m.state.fleets.filter(func(f): return f["sea"] == sz and not f["ships"].is_empty())
	var mine: Array = here.filter(func(f): return f["owner"] == me)
	_deselect()
	sel_fleet = mine[0] if not mine.is_empty() else (here[0] if not here.is_empty() else {})
	refresh()

# ================================================================== army and fleet panels
func _close_btn() -> Button:
	var b := FM.button("×", func():
		_deselect()
		refresh(), "btn", 16)
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.tooltip_text = "Close"
	return b

func _army_view(p: PlayerState, a: Dictionary) -> void:
	var own: bool = a["owner"] == me
	var card: Control = UnitCard.army(m.rules, a, own, _army_name(a))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	army_box.add_child(card)
	_line(army_box, nice(a["reg"]), 14, FM.INK_SOFT, "italic")
	if not own or not _my_turn():
		return
	var order: Dictionary = a.get("order", {})
	var kind: String = order.get("kind", "")
	if kind != "":
		var said := {"march": "Ordered to march%s." % (", storming the walls" if order.get("storm", false) else ""), "hold": "Ordered to hold.",
			"entrench": "Ordered to dig in.", "raze": "Ordered to raze.", "burn": "Ordered to burn the land.",
			"embark": "Ordered to take ship."}
		_line(army_box, said.get(kind, kind), 15, FM.INK, "strong")
	if not march_pin.is_empty():
		if _walled():
			var storm := FM.button("Storm the walls: %s" % ("yes" if march_pin.get("storm", false) else "no"), func():
				march_pin["storm"] = not march_pin.get("storm", false)
				refresh(), "btn_slate" if march_pin.get("storm", false) else "btn", 14)
			storm.tooltip_text = "Assault at once, at a cost, instead of laying siege."
			army_box.add_child(storm)
		var go := FM.button(_march_word(), _confirm_pin, "btn_red", 18)
		go.disabled = _march_idle()
		army_box.add_child(go)
	var odds := _odds()
	if not odds.is_empty():
		_line(army_box, "Odds of winning: %d%% (%s against %s)" % [roundi(float(odds["chance"]) * 100.0), _num(odds["att"]), _num(odds["def"])], 15, FM.RED)
		for why in odds["why"]:
			_line(army_box, "    %s  %+d" % [why[0], int(why[1])], 13, FM.INK_SOFT)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	army_box.add_child(row)
	for o in _army_orders(a):
		var cmd: Dictionary = o[1]
		var chosen: bool = kind == cmd["type"] and order.get("id", "") == cmd.get("id", order.get("id", ""))
		var b := FM.button(o[0], func():
			march_pin = {}
			send(cmd)
			refresh(), "btn_slate" if chosen else "btn", 14)
		b.tooltip_text = o[2]
		row.add_child(b)
	if kind == "march":
		row.add_child(FM.button("Cancel the march", func():
			send({"type": "hold", "army": a["id"]})
			refresh(), "btn", 14))
	var others: Array = m.rules.war.armies_of(me)
	if others.size() > 1:
		var next: Dictionary = others[(others.find(a) + 1) % others.size()]
		row.add_child(FM.button("Next army ›", _go_to_army.bind(next), "btn", 14))
	var how := "Shaded on the map: how far it can go. Click a hex there, add or drop the hexes to cover, then click it again to order the march." \
		if _hex_march() else "Click a region, then confirm."
	army_box.add_child(FM.wrap(FM.italic(how, 14, FM.GREEN), 0))

## The orders that keep an army where it is: [label, command, tooltip].
func _army_orders(a: Dictionary) -> Array:
	var id: int = a["id"]
	var out: Array = [["Hold", {"type": "hold", "army": id}, "Stay put and stand ready."],
		["Entrench", {"type": "entrench", "army": id}, "Stay put and dig in: a better defence each round."]]
	if m.rules.war.may_raze(a):
		var built: Array = m.rules.dev.built(a["ter"])
		var share := "Wreck it and carry off a share."
		if built.size() < 2:
			out.append(["Raze", {"type": "raze", "army": id}, share])
		else:
			for d in built:
				out.append(["Raze %s" % d["id"], {"type": "raze", "army": id, "id": d["id"]}, share])
	if m.rules.war.may_burn(a):
		out.append(["Burn the land", {"type": "burn", "army": id}, "2 people are lost, the army loots 2 Grain and gains 1 war score."])
	return out

func _fleet_panel(p: PlayerState, f: Dictionary) -> void:
	var own: bool = f["owner"] == me
	var card: Control = UnitCard.fleet(m.rules, f, own)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	army_box.add_child(card)
	if not own or not _my_turn():
		return
	if f.has("order") and not f["order"].is_empty():
		_line(army_box, "Ordered to %s." % nice(f["order"]["to"]), 15, FM.INK, "strong")
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	army_box.add_child(row)
	for o in [["patrol", "Patrol", "Guard the sea it lies in."], ["escort", "Escort", "Protect your trade through these waters."],
			["raid", "Raid", "Prey on the trade of others."]]:
		var b := FM.button(o[1], func():
			send({"type": "mission", "fleet": f["id"], "mission": o[0]})
			refresh(), "btn_slate" if f.get("mission", "") == o[0] else "btn", 14)
		b.tooltip_text = o[2]
		row.add_child(b)
	for a in m.rules.war.armies_of(me):
		var coasts := _landings(f, a)
		if coasts.is_empty():
			continue
		army_box.add_child(FM.button("Embark %s…" % _army_name(a), func():
			pick_place("Choose where %s goes ashore" % _army_name(a), func(t): return coasts.has(t), func(t):
				send({"type": "embark", "army": a["id"], "fleet": f["id"], "to": t})), "btn", 14))
	_line(army_box, "Click a highlighted sea to sail there.", 14, FM.GREEN, "italic")

## Where fleet f could land army a this round; empty if it can't take them aboard.
func _landings(f: Dictionary, a: Dictionary) -> Array:
	var navy = m.rules.war._navy()
	var room := 0
	for x in f["ships"]:
		room += int(UnitCard.data(x["t"]).get("carry", 0))
	if room < a["units"].size() or not navy.seas_of(a["ter"]).has(f["sea"]):
		return []
	var near := {}
	for z in m.state.seas:
		near[z] = z == f["sea"] or _can_sail(f, z)
	return m.state.T.keys().filter(func(t): return t != a["ter"] and navy.seas_of(t).any(func(z): return near.get(z, false)))

# ================================================================== the menu popups
func _build_menu() -> void:
	menu_layer = Control.new()
	menu_layer.z_index = 185
	menu_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_layer.visible = false
	add_child(menu_layer)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_menu())
	menu_layer.add_child(dim)
	menu_pop = FM.floating(menu_layer, Vector2.ZERO, Vector2.ZERO, "panel", 26, 26)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	menu_pop.add_child(v)
	var top := HBoxContainer.new()
	menu_title = FM.title("", 26)
	menu_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(menu_title)
	var x := FM.button("×", _close_menu, "btn", 18)
	x.name = "Close"
	x.focus_mode = Control.FOCUS_NONE
	x.tooltip_text = "Close"
	top.add_child(x)
	v.add_child(top)
	v.add_child(FM.rule())
	menu_scroll = ScrollContainer.new()
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(menu_scroll)
	menu_pad = MarginContainer.new()
	menu_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_pad.add_theme_constant_override("margin_top", 4)
	menu_pad.add_theme_constant_override("margin_bottom", 6)
	menu_pad.add_theme_constant_override("margin_right", 8)
	menu_scroll.add_child(menu_pad)
	menu_body = VBoxContainer.new()
	menu_body.add_theme_constant_override("separation", 8)
	menu_pad.add_child(menu_body)
	Feel.watch(menu_layer, menu_pop)
	head_plate.move_to_front()          # clicks go by tree order: the menu buttons stay reachable

# ================================================================== the menu popups
## Fill the open menu again, keeping its place in the list.
func _refresh_menu(p: PlayerState) -> void:
	for nm in menu_btns:
		menu_btns[nm].modulate = Color(0.75, 0.85, 1.0) if nm == menu else Color.WHITE
	menu_layer.visible = menu != ""
	head_plate.z_index = 186 if menu != "" else 0
	if map3d:
		map3d.keys_on = menu == ""         # the map reads the movement keys itself
	var fresh := menu != _menu_shown
	_menu_shown = menu
	var at := 0 if fresh else menu_scroll.scroll_vertical
	var across := 0
	var strip: ScrollContainer = menu_body.find_child("Cards", true, false)
	if strip != null and not fresh:
		across = strip.scroll_horizontal
	for c in menu_body.get_children():
		c.hide()
		c.name = "old"
		c.queue_free()
	if menu == "":
		return
	menu_title.text = POPUPS[menu][0]
	match menu:
		"Units": _refresh_units(menu_body, p, across)
		"Log": _refresh_log(menu_body)
		_: _fill_panel(menu, menu_body, p)
	_place_menu()
	menu_scroll.set_deferred("scroll_vertical", at)

## A menu drawn by ui/panels/<name>.gd.
func _fill_panel(nm: String, box: Control, p: PlayerState) -> void:
	var path := "res://ui/panels/%s.gd" % nm.to_lower()
	var panel: Script = load(path) if ResourceLoader.exists(path) else null
	if panel == null or not panel.can_instantiate():
		_line(box, "Not ready.", 16)
		return
	panel.call("fill", self, box, p)

## Every frame: as wide as its menu asks, as tall as its contents, centred but never over the head plate.
func _place_menu() -> void:
	if menu_layer == null or not menu_layer.visible:
		return
	var vp := get_viewport_rect().size
	var w := minf(POPUPS[menu][1], vp.x - 80)
	if menu == "Units":      # no wider than the row of cards needs
		var n: int = m.rules.war.armies_of(me).size() + m.state.fleets.filter(func(f): return f["owner"] == me).size()
		w = clampf(n * (UnitCard.W + 12.0) + 60.0, minf(620, w), w)
	var top := head_plate.position.y + head_plate.size.y + 6.0
	var chrome := menu_pop.get_combined_minimum_size().y
	var h := clampf(chrome + menu_pad.get_combined_minimum_size().y, 200.0, minf(vp.y - 120, vp.y - top - 10.0))
	menu_pop.size = Vector2(w, h)
	menu_pop.position = Vector2((vp.x - menu_pop.size.x) * 0.5, maxf(top, (vp.y - h) * 0.5)).round()

## Columns side by side in `box`, sharing its width by the given ratios.
func _columns(box: Control, ratios: Array) -> Array:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	box.add_child(h)
	var out: Array = []
	for r in ratios:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_stretch_ratio = r
		v.add_theme_constant_override("separation", 6)
		h.add_child(v)
		out.append(v)
	return out

# ------------------------------------------------------------------ the army list
func _army_name(a: Dictionary) -> String:
	return "%s. Corps" % FM.roman(maxi(1, m.rules.war.armies_of(a["owner"]).find(a) + 1))

func _refresh_units(box: Control, _p: PlayerState, across := 0) -> void:
	var armies: Array = m.rules.war.armies_of(me)
	var fleets: Array = m.state.fleets.filter(func(f): return f["owner"] == me and not f["ships"].is_empty())
	if armies.is_empty() and fleets.is_empty():
		var none := FM.wrap(FM.italic("No armies in the field. Play a region card and choose “Muster” to raise a unit there.", 17), 0)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(none)
		return
	var sc := ScrollContainer.new()
	sc.name = "Cards"
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	sc.add_child(row)
	for a in armies:
		row.add_child(_listed(UnitCard.army(m.rules, a, true, _army_name(a)), nice(a["reg"]), _go_to_army.bind(a)))
	for f in fleets:
		row.add_child(_listed(UnitCard.fleet(m.rules, f, true), nice(f["sea"]), func():
			_deselect()
			sel_fleet = f
			refresh()))
	sc.gui_input.connect(func(ev):       # two fingers up and down slide the row too
		if ev is InputEventPanGesture:
			sc.scroll_horizontal += int(ev.delta.y * 40.0)
			sc.accept_event())
	sc.set_deferred("scroll_horizontal", across)

## A stat card in the list with its Select button.
func _listed(card: Control, where: String, select: Callable) -> Control:
	var v := VBoxContainer.new()
	v.add_child(FM.button("Select · %s" % where, select, "btn", 14))
	v.add_child(card)
	return v

func _go_to_army(a: Dictionary) -> void:
	_deselect()
	sel_army = a
	sel_region = a["reg"]
	sel_territory = a.get("ter", "")
	if map3d and map3d.mh != null:
		var spot: Variant = map3d._army_spot(a)
		if spot != null:
			map3d.zoom_goal = 0.0
			map3d.target = Vector3(spot.x, 0, spot.y)
			map3d._clamp_target()
			map3d._place_camera()
	refresh()

# ================================================================== panes
func _h(box: Control, text: String, size := 22) -> void:
	box.add_child(FM.heading(text, size))

## An empty pane: a small picture with its caption.
func _empty(box: Control, set_name: String, pic: String, text: String) -> void:
	var t := ArtMap.tex(set_name, pic)
	if t != null:
		box.add_child(FM.figure(t, Vector2(0, 170)))
	box.add_child(FM.wrap(FM.caption("Fig. 1. " + text, 15), 0))

func _line(box: Control, text: String, size := 16, col := FM.INK, kind := "body") -> Label:
	var l := FM.wrap(FM.label(text, size, col, kind), 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(l)
	return l

# ================================================================== the region card in the side panel
func _region_view(rn: String, headed := true) -> void:
	var box := army_box
	var p: PlayerState = m.state.players[me]
	var s := m.state
	var r: Dictionary = s.regions[rn]
	var o: int = r["owner"]
	if headed:
		_h(box, nice(rn), 24)
	if o >= 0:
		_line(box, "Held by %s" % s.players[o].civ, 15, FM.INK_SOFT, "italic")
	elif r["npc"] != "":
		_line(box, "%s, relations with you %d" % [Names.kingdom(r["npc"]), s.get_rel(me, r["npc"])], 15, FM.INK_SOFT, "italic")
	else:
		_line(box, "Held by nobody", 15, FM.INK_SOFT, "italic")
	if s.mhex != null:
		var view := RegionMap.new()
		box.add_child(view)
		view.setup(s, rn, s.players[o].color.lightened(0.35) if o >= 0 else Color("#d9cfae"))
	var tids: Array = r.get("terr", {}).keys()
	tids.sort()
	if not tids.has(sel_territory):
		sel_territory = tids[0] if not tids.is_empty() else ""
	if o == me:
		_priority_button(box, p, rn)
	var forecast: Dictionary = m.rules.ppl.forecast(p)
	for tid in tids:
		var seen := PeopleView.in_sight(self, tid)
		var bits: Array = [s.TTYPE.get(tid, "land")]
		var out: Dictionary = m.rules.dev.territory_output(tid)
		if seen and _price(out) != "":
			bits.append("+" + _price(out))
		if seen and m.rules.ppl.besieged(tid):
			bits.append("besieged")
		if s.restless.has(tid):
			bits.append("Restless")
		if s.occ.has(tid):
			bits.append("occupied")
		var b := FM.button(" · ".join(bits), func():
			sel_territory = tid
			refresh(), "btn_slate" if tid == sel_territory else "btn", 14)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(b)
		if seen:
			box.add_child(PeopleView.pips(m.rules, tid, forecast))
	if sel_territory != "":
		_territory_view(box, p, sel_territory)
	if o == me and not r.get("offer", []).is_empty():
		_offer_view(box, p, r)
	_armies_view(box, p, rn)

func _territory_view(box: Control, p: PlayerState, tid: String) -> void:
	var s := m.state
	box.add_child(FM.rule())
	_line(box, "%s on %s" % [s.TTYPE.get(tid, "Land"), s.TT.get(tid, "plains")], 16, FM.INK, "strong")
	var about: String = Content.table("TYPES").get(s.TTYPE.get(tid, ""), {}).get("text", "")
	if about != "":
		_line(box, about, 13, FM.INK_SOFT, "italic")
	if s.TTYPE.get(tid, "") == "Mine":
		_line(box, "A coal mine: it gives Fuel." if s.coal.has(tid) else "An ore mine: it gives Materiel.", 14)
	if PeopleView.in_sight(self, tid):
		if m.rules.ppl.besieged(tid):
			_line(box, "Besieged: it lives only on what it makes itself.", 14, FM.RED, "strong")
		_built_view(box, tid)
	var mine: bool = m.rules.owner_of(tid) == me and _my_turn()
	var circle: Dictionary = s.T[tid].get("circle", {})
	if circle.get("found", false):
		var info: Dictionary = Content.table("CIRCLES4")[circle["name"]]
		var favour := int(circle["favour"].get(me, 0))
		_line(box, "%s: favour %d of 2, asks %s" % [circle["name"], favour, _demand(info["demand"])], 14)
		if mine and favour < 2:
			var why := "" if m.rules.veil.can_use_magic(p) else "Your nation does not court circles."
			_command_button(box, "Court the %s" % circle["name"], {"type": "court", "tid": tid}, why)
	if s.wonders.has(tid) and s.wonders[tid]["found"]:
		var w: Dictionary = s.wonders[tid]
		var info: Dictionary = Content.table("WONDERS4")[w["name"]]
		_line(box, "%s%s: %s" % [w["name"], " (restored)" if w["restored"] else "", info["restored_text" if w["restored"] else "held_text"]], 14)
		if mine and not w["restored"]:
			var check: Dictionary = m.rules.won.check_restore(p, tid)
			_command_button(box, "Restore it (%s)" % ", ".join(_price_words(check["price"], check["project"])), {"type": "restore", "tid": tid}, check["why"])
	if _my_turn() and s.occ.get(tid, -1) == me and m.rules.dip != null:
		_command_button(box, "Annex by force", {"type": "annex", "tid": tid}, m.rules.dip.annex_check(p, tid))
	if _my_turn() and m.rules.claimable(p).has(tid):
		_claim_button(box, p, tid)
	if mine:
		_build_view(box, p, tid)

func _demand(demand: Dictionary) -> String:
	var parts: Array = []
	for k in demand:
		if k == "unit":
			parts.append("a unit")
		elif k == "disorder":
			parts.append("Disorder here")
		elif k == "renown":
			parts.append("%d Renown" % int(demand[k]))
		else:
			parts.append(_price({k: demand[k]}))
	return " and ".join(parts)

## The developments of a territory with their staff, its slots and its open projects.
func _built_view(box: Control, tid: String) -> void:
	var s := m.state
	for d in PeopleView.standing(s, tid):
		var st: Dictionary = PeopleView.state_of(m.rules, tid, d)
		var name := _line(box, d["id"], 15, FM.INK, "strong")
		name.tooltip_text = Content.table("DEVELOPMENTS")[d["id"]]["text"]
		name.mouse_filter = Control.MOUSE_FILTER_PASS
		_line(box, st["text"], 13, FM.RED if st["bad"] else FM.INK_SOFT, "italic")
	var owner: int = m.rules.owner_of(tid)
	var slots: int = m.rules.dev.slots(tid)
	var pre: String = s.prebuilt.get(tid, "")
	var used: int = m.rules.dev.built(tid).filter(func(d): return d["id"] != pre).size()
	var mine: Array = s.projects.filter(func(x): return x["tid"] == tid and x["pid"] == owner)
	used += mine.filter(func(x): return x["kind"] == "develop").size()
	_line(box, "%d of %d building slot%s used" % [mini(used, slots), slots, "" if slots == 1 else "s"], 14, FM.INK_SOFT)
	if owner != me:
		return
	for row in PeopleView.labour(m.rules, s.players[me])["rows"]:
		if row["pr"]["tid"] == tid:
			PeopleView.project_row(self, box, row, false)

## Where the first new person of each round goes.
func _priority_button(box: Control, p: PlayerState, rn: String) -> void:
	var on: bool = p.priority == rn
	var b := FM.button(("✓ " if on else "") + "Settle here first", func():
		send({"type": "priority", "region": "" if on else rn})
		refresh(), "btn_slate" if on else "btn", 14)
	b.disabled = not _my_turn()
	b.tooltip_text = "The first new person each round goes here, if there is room."
	box.add_child(b)

## A button for one command, greyed with `why` under it.
## Why a button that asks the host is shut for now, or "".
func host_busy(kinds: Array) -> String:
	if online != null and kinds.any(func(k): return App.net.client.is_waiting(k)):
		return "Waiting for the host"
	return ""

func _command_button(box: Control, label: String, cmd: Dictionary, why := "") -> void:
	if why == "" and online != null:
		var args := cmd.duplicate(true)
		args.erase("type")
		if App.net.client.sent_already(cmd["type"], args):
			why = "Waiting for the host"
	var b := FM.button(label, func():
		send(cmd)
		refresh(), "btn", 14)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = why != ""
	box.add_child(b)
	if why != "":
		_line(box, why, 13, FM.RED, "italic")

func _claim_button(box: Control, p: PlayerState, tid: String) -> void:
	_command_button(box, "Take %s first (3 Gold)" % _tname(tid), {"type": "claim_rebel", "tid": tid}, "" if p.gold >= 3 else "You need 3 Gold.")

## Buildings for one territory: what stands in the way is said, not hidden.
func _build_view(box: Control, p: PlayerState, tid: String) -> void:
	_h(box, "Build", 18)
	var options: Array = []       # [what, into, label]
	for what in BUILD_NAMES:
		options.append([what, "", BUILD_NAMES[what]])
	if m.state.TTYPE.get(tid, "") == "Wilds":
		for into in Content.table("TYPES")["Wilds"]["into"].get(m.state.TT.get(tid, "plains"), []):
			options.append(["wilds", into, "Develop into " + into])
	for o in options:
		var check: Dictionary = m.rules.check_build(p, o[0], tid, o[1])
		var cmd := {"type": "build", "what": o[0], "tid": tid}
		if o[1] != "":
			cmd["into"] = o[1]
		var b := FM.button(" · ".join([o[2]] + _price_words(check["price"], check["project"])), func():
			_acted_on = m.state.T[tid]["h"]
			send(cmd)
			refresh(), "btn", 14)
		b.disabled = check["why"] != ""
		b.tooltip_text = check["why"]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(b)

## The region card's three developments; built from here by playing the card.
func _offer_view(box: Control, p: PlayerState, r: Dictionary) -> void:
	_h(box, "Developments", 18)
	_line(box, "The next one here costs %s." % _price(m.rules.dev.cost(r)), 14, FM.INK_SOFT, "italic")
	for key in ["charter", "extra"]:
		if r.get(key, "") != "":
			_line(box, "On the card: %s" % r[key], 14)
	var card: String = "R:" + String(r["name"])
	for id in r["offer"]:
		if _held_cards(p).has(card) and _my_turn():
			_option_row(box, _develop_entry(p, card, "develop", r, id), true)
		else:
			_line(box, "%s: %s" % [id, Content.table("DEVELOPMENTS")[id]["text"]], 14)
	if not p.hand.has(card):
		_line(box, "Play this region's card to build one.", 13, FM.INK_SOFT, "italic")

## Armies standing in the region, if you can see them.
func _armies_view(box: Control, p: PlayerState, rn: String) -> void:
	var mh: MiniHex = m.state.mhex
	var sight := PackedByteArray()
	if fog_on and mh != null and not m.state.over:
		sight = mh.fog(m.state, me)
	for a in m.state.armies:
		if a["reg"] != rn or a["units"].is_empty():
			continue
		var own: bool = a["owner"] == me
		if not own and not sight.is_empty() and not mh.footprint(a).any(func(k): return sight[mh.index[k]] == 2):
			continue
		box.add_child(FM.rule())
		var card: Control = UnitCard.army(m.rules, a, own, _army_name(a) if own else "Army of " + Names.short(m.state.players[a["owner"]].civ))
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(card)
		if own:
			box.add_child(FM.button("Select army", _go_to_army.bind(a), "btn", 14))

func _emblem(civ: String) -> Texture2D:
	var t := ArtMap.crest(civ)
	return t if t != null else FM.icon("m_nations")

func _sources(q: PlayerState) -> String:
	var src: Array = []
	for k in q.vp_src:
		src.append("%s %d" % [k, q.vp_src[k]])
	return " · ".join(src)

## The end of the game: a plate with the victor at its head and the nations ranked below.
func _show_results() -> void:
	if not m.state.over or results_seen:
		if results != null:
			results.queue_free()
			results = null
		return
	if results != null:
		return
	var vp := get_viewport_rect().size
	results = Control.new()
	results.z_index = 210
	results.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(results)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	results.add_child(dim)
	var pc := FM.floating(results, Vector2.ZERO, Vector2(minf(980, vp.x - 40), minf(800, vp.y - 40)), "panel", 26, 26)
	pc.position = ((vp - pc.size) / 2.0).round()
	Feel.popup(results, pc, "results")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	v.add_child(FM.plate_head("Twilight of the Old World — Vol. I: The Reckoning", "Pl. %s" % FM.roman(maxi(1, min(m.state.turn, m.state.rounds)))))
	var ps: Array = m.state.players.duplicate()
	ps.sort_custom(func(a, b): return [a.vp, a.renown] > [b.vp, b.renown])
	var won: PlayerState = m.state.players[int(m.state.stats.get("winner", ps[0].pid))]
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 28)
	v.add_child(top)
	var k := 1.0 if vp.y >= 850 else 0.72
	if ArtMap.crest(won.civ) != null:
		top.add_child(FM.crested(ArtMap.crest(won.civ), Vector2(170, 180) * k, won.color))
	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	for l in [FM.italic("The age closes. It belongs to", 18), FM.title(won.civ.to_upper(), int(46 * k) + 4), FM.italic("%d points%s" % [won.vp, "  ·  your nation" if won.pid == me else ""], 18, FM.INK)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(l)
	top.add_child(tv)
	if ArtMap.leader(won.civ) != null:
		top.add_child(FM.figure(ArtMap.leader(won.civ), Vector2(140, 170) * k))
	v.add_child(FM.heading("The order of the powers", 20))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var grid := FM.table(5, ["", "Nation", "", "Points", "Won by"], 14)
	sc.add_child(grid)
	for i in ps.size():
		var q: PlayerState = ps[i]
		grid.add_child(FM.title(FM.roman(i + 1), 20))
		grid.add_child(FM.row([FM.figure(_emblem(q.civ), Vector2(30, 34)), FM.title(q.civ, 18)], 6))
		grid.add_child(FM.meter(q.vp, maxf(float(won.vp), 1.0), q.color, Vector2(110, 14)))
		grid.add_child(FM.label(str(q.vp), 18, FM.INK, "strong"))
		var src := FM.wrap(FM.italic(_sources(q), 14), 0)
		src.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(src)
	var btns := FM.row([FM.button("See the board", func():
		results_seen = true
		_show_results(), "btn", 17), FM.button("Return to the menu", func():
		App.net.leave()          # no table stays open behind the title page
		App.goto("res://ui/landing.tscn"), "btn_red", 17)], 14)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(btns)

func _refresh_log(box: Control) -> void:
	# the planner's copy keeps no log: read the game's own
	var all: Array = (m._real_rules.s if m.planning_pid >= 0 else m.state).log_lines
	var lines: Array = all.slice(max(0, all.size() - 80))
	lines.reverse()
	if lines.is_empty():
		_empty(box, "actions", "letters", "No dispatches yet. The first arrive when the round resolves.")
		return
	var list := FM.table(1)
	box.add_child(list)
	for l in lines:
		_line(list, Names.prose(l), 14)

# ================================================================== draft, choices and the hot-seat hand-over
func _overlay_base() -> VBoxContainer:
	if overlay != null:
		overlay.queue_free()
	overlay = Control.new()
	overlay.z_index = 200
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel", 26, 30))
	overlay.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	pc.add_child(v)
	pc.resized.connect(func(): pc.position = (get_viewport_rect().size - pc.size) / 2.0)
	Feel.popup(overlay, pc, "choice")
	return v

# ================================================================== choices
func _show_choice(p: PlayerState) -> void:
	# a choice that comes while a card is being dragged waits for the drop
	if online != null and drag_layer != null and overlay == null:
		return
	# answered: the window goes at once. A Market stays up, shut until the host has sold.
	var answered: bool = online != null and App.net.client.is_waiting("choice")
	if answered and overlay != null and not p.pending.is_empty() and p.pending[0]["kind"] == "market" \
			and App.net.client.waiting.any(func(o): return o["kind"] == "choice" and _is_purchase(p, o["args"])):
		for b in overlay.find_children("*", "Button", true, false) + overlay.find_children("*", "FMCard", true, false):
			b.disabled = true
		_choice_sig = ""
		return
	if answered or p.pending.is_empty() or not _my_turn() or (handover != null and handover.visible):
		if overlay != null:
			overlay.queue_free()
			overlay = null
		return
	var ch: Dictionary = p.pending[0]
	var sig := str(m.state.turn) + str(ch) + str(int(p.gold))
	if overlay != null and sig == _choice_sig:
		return
	_choice_sig = sig
	var v := _overlay_base()
	match ch["kind"]:
		"supply":
			Supply.build(self, v, p, ch)
		"dispatch":
			_dispatch_sheet(v, p, ch)
		"market":
			_market_stall(v, p, ch)
		_:
			_pick_list(v, p, ch)

## Buying leaves the Market open; "close" does not.
func _is_purchase(p: PlayerState, args: Dictionary) -> bool:
	var i: int = args.get("index", -1)
	var options: Array = p.pending[0]["options"]
	return i >= 0 and i < options.size() and options[i] is Dictionary and options[i].get("ware", "") != "close"

func _choose(index: int) -> void:
	send({"type": "choice", "index": index})
	refresh()

func _centred(box: Control, l: Label, width := 0) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if width > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = width
	box.add_child(l)
	return l

## The round's news: a short sheet, one column to each item, and a way to pass them all by.
func _dispatch_sheet(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	_centred(v, FM.title("THE DISPATCH", 34))
	_centred(v, FM.italic("Round %d. Take one, or pass them by." % m.state.turn, 16, FM.INK_SOFT))
	v.add_child(FM.rule())
	var grid := GridContainer.new()
	grid.columns = mini(ch["options"].size(), 4)
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	for i in ch["options"].size():
		var o: Dictionary = ch["options"][i]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		grid.add_child(col)
		var news := _centred(col, FM.italic(o.get("news", ""), 16, FM.INK), 230)
		news.custom_minimum_size.y = 66
		if o.has("card"):
			var fc := make_card("C:" + String(o["card"]), 0.6)
			fc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			fc.pressed.connect(_choose.bind(i))
			fc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			col.add_child(fc)
			_centred(col, FM.italic(String(o.get("rarity", "")).capitalize(), 14, FM.INK_SOFT))
			col.add_child(FM.button("Take it", _choose.bind(i), "btn", 16))
		else:
			var pic := FM.icon_rect("m_goods", 120)
			pic.custom_minimum_size = Vector2(192, 276)
			col.add_child(pic)
			_centred(col, FM.italic("A Market: buy what you like", 14, FM.INK_SOFT))
			col.add_child(FM.button("Visit it", _choose.bind(i), "btn", 16))
	var skip := FM.button("Skip: take %d Gold" % int(m.rules.q["skip_gold"]), _choose.bind(-1), "btn_slate", 17)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(skip)

func _market_stall(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	_centred(v, FM.title("The Market", 30))
	_centred(v, FM.italic("You have %d Gold. Buy as much as you can pay for." % int(p.gold), 16, FM.INK_SOFT))
	v.add_child(FM.rule())
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 16)
	v.add_child(cards)
	var rest := VBoxContainer.new()
	rest.add_theme_constant_override("separation", 6)
	v.add_child(rest)
	var close := -1
	for i in ch["options"].size():
		var o: Dictionary = ch["options"][i]
		if o["ware"] == "close":
			close = i
			continue
		var label := "%s · %d Gold" % [WARES.get(o["ware"], "Buy"), int(o["price"])]
		var b := FM.button(label, _choose.bind(i), "btn", 16)
		b.disabled = p.gold < int(o["price"])
		b.tooltip_text = "You can't pay for it." if b.disabled else ""
		if o["ware"] == "card":
			var col := VBoxContainer.new()
			var fc := make_card("C:" + String(o["card"]), 0.55)
			fc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			col.add_child(fc)
			col.add_child(b)
			cards.add_child(col)
		else:
			rest.add_child(b)
	var leave := FM.button("Leave the Market", _choose.bind(close), "btn_red", 18)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(leave)

## Generals, estate rewards, and the second pick of a purchase: a list to choose from.
func _pick_list(v: VBoxContainer, p: PlayerState, ch: Dictionary) -> void:
	var ctx: Dictionary = ch["ctx"]
	var title := "Choose"
	match ch["kind"]:
		"general":
			var a: Dictionary = m.rules.war.army(int(ctx["army"]))
			var name := _army_name(a) if not a.is_empty() else "your army"
			title = "A veteran of the %s learns more" % name if ctx.get("vet", false) else "A general takes command of the %s" % name
		"reward":
			title = "Choose a free development" if ctx.get("act", "") == "develop" else "The %s reward you" % ctx.get("estate", "estates")
		"card":
			var what: String = ctx.get("act", ctx.get("then", ""))
			title = {"remove": "Which card leaves your deck?", "upgrade": "Which card is improved?", "dev": "Which development?", "merc": "Whom do you hire?"}.get(what, "Choose")
	_centred(v, FM.title(title, 26), 640)
	v.add_child(FM.rule())
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.custom_minimum_size.x = 640
	sc.add_child(list)
	var none := -1
	for i in ch["options"].size():
		var o: Variant = ch["options"][i]
		if o == null:
			none = i
			continue
		var b := FM.button(_choice_text(p, o), _choose.bind(i), "btn", 15)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(b)
	sc.custom_minimum_size.y = minf(list.get_child_count() * 52.0, get_viewport_rect().size.y - 280.0)
	if ch["kind"] == "reward" or none >= 0:
		var no := FM.button("Cancel" if none >= 0 else "Decline", _choose.bind(none), "btn_slate", 16)
		no.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(no)

func _choice_text(p: PlayerState, o: Variant) -> String:
	if o is String:
		return "%s: %s" % [o, Content.table("GENERALS4").get(o, {}).get("text", "")]
	if o.has("text"):
		return String(o["text"])
	if o.has("upgrade"):
		return "%s: %s" % [_card_title(o["card"]), UPGRADES[o["upgrade"]]]
	if o.has("card"):
		return "%s: %s" % [_card_title(o["card"]), Describe.card(m.rules, p, o["card"])["text"]]
	if o.has("unit"):
		return UnitCard.data(o["unit"]).get("title", o["unit"])
	return "%s in %s: %s" % [o["id"], _tname(o["tid"]) if o["tid"] != "" else nice(o["region"]), Content.table("DEVELOPMENTS")[o["id"]]["text"]]

func _show_handover(pid: int) -> void:
	menu = ""
	_close_pile()
	if handover != null:
		handover.queue_free()
	var q: PlayerState = m.state.players[pid]
	if map3d:
		map3d.hold_play = true
	handover = Control.new()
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
	var t := FM.title("Pass the dispatches to", 26, FM.INK_SOFT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var t2 := FM.title(q.civ, 48)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t2)
	var t3 := FM.italic("Round %d. Everyone else, look away: orders are secret until the round resolves." % m.state.turn, 18)
	t3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t3)
	var b := FM.button("Open the orders", func():
		handover.visible = false
		_plan_clock = 0.0
		_choice_sig = ""
		if map3d:
			map3d.hold_play = false
			map3d.play_round(m.state.playback)
		refresh(), "btn_red", 22)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(280, 54)
	v.add_child(b)

func _end_turn() -> void:
	if _my_turn():
		Feel.stamp(self, seal_btn)
	_close_confirm()
	_end_drag()
	_deselect()
	_plan_clock = 0.0
	send({"type": "end_turn"})
