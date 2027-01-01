## The game screen, in the field-manual style: resource bar, map plate, army panel, card hand.
## Every action goes through App.submit(), so the same screen works for hot-seat and online play.
extends Control

const HAND_H := 300
const PILE := Vector2(76, 104)     # a corner pile: a small stack and its caption
const HAND_SIDE := 172.0          # kept clear at each end of the hand, for the piles and the seal button
const TOP_H := 92          # the plates across the top
const VP_W := 100
const TOGGLES_Y := TOP_H + 16
const REPLAY_WAIT := 8000          # ms the reports wait for the map at most
const SITES_MOST := 60             # places on offer that are still worth marking one by one
const CTX_TOP := 128
const HAND_K := 0.56              # size of a card held in the hand
const Names := preload("res://ui/names.gd")
const Developments := preload("res://core/v4/developments.gd")
const Region := preload("res://ui/panels/region.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const MoveBar := preload("res://ui/move_bar.gd")
const PeopleView := preload("res://ui/people_view.gd")
const AlertSlips := preload("res://ui/alert_slips.gd")
const Diplomat := preload("res://ui/diplomat.gd")
const EstatesBar := preload("res://ui/estates_bar.gd")
const Bits := preload("res://ui/bits.gd")
const War := preload("res://core/v4/war.gd")
const Foresight := preload("res://core/v4/foresight.gd")
const Supply := preload("res://ui/panels/supply.gd")
const WorksGauge := preload("res://ui/works_gauge.gd")
const OperationsDesk := preload("res://ui/operations_desk.gd")
const MapOrders := preload("res://ui/map_orders.gd")
const LandTip := preload("res://ui/land_tip.gd")
const Choices := preload("res://ui/choices.gd")
const OnlineBar := preload("res://ui/online_bar.gd")
const TerritoryPop := preload("res://ui/panels/territory_pop.gd")
const MusterPop := preload("res://ui/panels/muster_pop.gd")
const DevelopPop := preload("res://ui/panels/develop_pop.gd")
const PlansPop := preload("res://ui/panels/plans_pop.gd")
const ActView := preload("res://ui/panels/act_view.gd")
const PickBox := preload("res://ui/pick_box.gd")
const ArmyTabs := preload("res://ui/army_tabs.gd")
const RegionParts := preload("res://ui/region_parts.gd")
## The menus with a button. Score, Estates and Log open from the score, the estates strip and the nation plate.
const MENUS := [["Units", "infantry"], ["Goods", "goods"], ["Nations", "nations"], ["Wonders", "wonders"]]
## each menu popup: [title, width]
const POPUPS := {"Units": ["The army list", 1116], "Goods": ["The goods ledger", 1000], "Nations": ["The nations", 1116],
	"Estates": ["The estates", 1116], "Wonders": ["Wonders and the Veil", 1040], "Score": ["The race", 920], "Alerts": ["Alerts", 720], "Log": ["Dispatches", 760]}
## the goods in the head plate: [key, icon]. Energy has its seal, the score its own plate, Works its gauge.
const RESOURCES := [["gold", "gold"], ["Grain", "grain"], ["Materiel", "steel"], ["Luxuries", "lux"],
	["Fuel", "fuel"]]
const RES_HELP := {"gold": "buys cards at a Market, settles debts and pays for intrigue and mercenaries.",
	"Grain": "feeds your people and armies; spare Grain sends homesteaders to free land beside yours.", "Materiel": "arms, ships and heavy building.",
	"Luxuries": "courts, wonders and the Market.", "Fuel": "burnt at Upkeep by rail, engines and industry."}
const UPGRADES := {"draw": "Draw 1", "cheaper": "Costs 1 less", "plus": "Improved (+)"}
const Feel := preload("res://ui/feel.gd")
const IconText := preload("res://ui/icon_text.gd")
const ChoiceBox := preload("res://ui/choice_box.gd")
const LandMarks := preload("res://ui/land_marks.gd")
const Expand := preload("res://ui/panels/expand.gd")
const SettleMarks := preload("res://map3d/settle_marks.gd")
const FRAMES := {"intrigue": "card_intrigue", "law": "card_law", "war": "card_war"}
const WARES := {"card": "Buy the card", "upgrade": "Improve a card", "dev": "A development, built at once", "merc": "Hire mercenaries", "remove": "Remove a card from your deck"}
const HEADING_NAMES := {"E": "east", "NE": "north-east", "NW": "north-west", "W": "west", "SW": "south-west", "SE": "south-east"}

var m: Match
var me := 0                      # the local seat planning now (or the first local seat)
var map2d: MapView
var map3d: Map3D
var round_lbl: Label
var phase_lbl: Label
var clock_lbl: Label
var clock_icon: TextureRect
var vp_plate: PanelContainer      # the score, top left
var vp_num: Label
var vp_goal: Label
var vp_meter: Control
var estates_bar: Control          # ui/estates_bar.gd, top centre
var status_slip: PanelContainer   # phase and clock, above the seal button
var fog_btn: Button
var bird_btn: Button
var res_box: HBoxContainer
var works_gauge: WorksGauge
var _lit := []                     # what is lit for the pointer on the map: [territory, in the chosen region, that region]
var _map_at := Vector2.ZERO        # where the pointer last was on the map
var army_box: VBoxContainer
var hand: FMHand
var ctx_panel: PanelContainer     # the panel on the right: whatever is selected
var seal_btn: Button
var yield_btn: Button
var hint: Label
var nation_lbl: Label
var menu := ""                    # open menu: a MENUS name or ""
var menu_btns := {}
var head_plate: PanelContainer    # the goods and the menu buttons: stays above an open menu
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
const CAMPAIGN_RES_HELP := {"gold": "pays freight, deals, projects and upkeep.",
	"Grain": "feeds your people and armies and supplies expeditions and settlements.",
	"Luxuries": "pay for some projects, policies and dealings with the old powers."}

var energy_seal: Control
var operations_desk: OperationsDesk
var hand_k := HAND_K
var title_w := 330.0              # width of the nation plate, narrower on small screens
var ctx_top: Control              # the side panel's close button, where the view has no header of its own for it
var army_tabs: ArmyTabs           # the region's armies, as flags from under the side panel
var terr_pop := TerritoryPop.new(self)
var muster_pop := MusterPop.new(self)
var develop_pop := DevelopPop.new(self)
var plans_pop := PlansPop.new(self)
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
var drag_map := {}               # the current card's legal map targets and their checked quotes
var drag_preview: PanelContainer
var map_drop := {}               # exact destination waiting for a choice of unit, route or rite
var drop_boxes: Array = []        # [{node, act, deed}]
var picked := ""
var picked_i := -1
var card_group := ""             # the picked card's open choice: "expand", "voyage", "caravan" or "court"
var settle_picks: Array = []     # territories chosen for the Expand in hand
var settle_lit := ""             # the one pointed at, on the map or in the panel
var settle_marks: SettleMarks
var muster_picks: Array = []      # units gathered in the muster popup, to be raised with one card
var budget := {}                  # the picked card's own choice: its X, payment, discards, region or project
var muster_into := 0              # the army they join: an id, War.NEW_ARMY, or 0 while the player has not said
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
var plate_cover: Control          # the hexes it covers, of those it may
var plate_cover_n: Label
var plate_fight: VBoxContainer    # odds, edges, the cost of starting a war
var _fight_sig := ""
var plate_hint: Label
var plate_btn: Button
var overlay: Control             # draft / choices
var choices := Choices.new(self)  # what fills it
var alerts: AlertSlips            # the slips under the nation plate
var diplomat                      # his report slip (ui/diplomat.gd)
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
const GameMenu := preload("res://ui/game_menu.gd")
var game_menu: GameMenu           # ui/game_menu.gd, the button at the top right and Escape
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
		map3d = App.take_map(m.state)      # made ready behind the loading screen, or a new one
		add_child(map3d)
		map3d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		map3d.setup(m.state)
		map3d.set_style(7)
		map3d.set_campaign_map(m.rules.has_v65_rules())
		for n in m.state.region_names:
			if m.state.regions[n]["kind"] == "capital" and m.state.regions[n]["owner"] == _local_active():
				map3d.dist = 15.0
				map3d.focus(n)
		map3d.region_clicked.connect(_on_region)
		map3d.sea_clicked.connect(_on_sea)
		map3d.set_meta("tip_card", func(at: Vector2): return LandTip.ask(self, at))
		map3d.mouse_exited.connect(_light_under.bind(""))       # before the sidebar lights what it points at
		map3d.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouse:
				_map_at = ev.position)
		map3d.hex_clicked.connect(func(k: Vector2i): _click_hex = k)
		map3d.hex_hovered.connect(func(k: Vector2i):
			march_hover = k
			if Expand.active(self):
				_settle_point(_tid_at(k))
				return
			if not picking.is_empty():
				_show_sites()
				return
			if march_pin.is_empty():
				_draw_march())
	else:
		map2d = MapView.new()
		map2d.state = m.state
		map2d.hex_size = min((vp.x - 20) / (1.7320508 * (m.state.W + 0.5)), (vp.y - 20) / (1.5 * m.state.H + 0.5))
		map2d.region_clicked.connect(_on_region)
		map2d.campaign = m.rules.has_v65_rules()
		if map2d.campaign:
			map2d.territory_clicked.connect(_on_region)
		map2d.sea_clicked.connect(_on_sea)
		add_child(map2d)
	_build_march_plate()                # right above the map, so every panel draws over it
	# ---- top left: the score, then the nation's name
	_build_vp_plate()
	var tp := FM.floating(self, Vector2(12 + VP_W + 6, 10), Vector2(title_w - VP_W - 6, TOP_H), "panel", 22, 9)
	nation_plate = tp
	_opens(nation_plate, "Log")        # its tooltip lists the wars
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -3)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tp.add_child(tv)
	nation_lbl = FM.title("", 20)
	nation_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nation_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nation_lbl.add_theme_constant_override("line_spacing", -4)
	tv.add_child(nation_lbl)
	round_lbl = FM.italic("", 15, FM.INK)
	round_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var when := FM.row([round_lbl, FM.icon_rect("m_log", 18)], 6)
	when.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_child(when)
	for c in when.find_children("*", "Control", true, false) + [when, nation_lbl]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# ---- top right: the goods, then the menu icons
	var sp := FM.floating(self, Vector2(vp.x - right_w - 12, 10), Vector2(right_w, 124), "panel", 18, 13)
	head_plate = sp
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 2)
	sp.add_child(head)
	res_box = HBoxContainer.new()
	res_box.add_theme_constant_override("separation", 0)
	head.add_child(res_box)
	works_gauge = WorksGauge.new(self)
	head.add_child(works_gauge)
	# ---- top centre: the estates
	estates_bar = EstatesBar.new(self)
	add_child(estates_bar)
	estates_bar.setup(Rect2(title_w + 24, 10, vp.x - title_w - 24 - right_w - 24, TOP_H))
	var icons := HBoxContainer.new()
	icons.add_theme_constant_override("separation", 2 if vp.x >= 1500 else 0)
	head.add_child(icons)
	for entry in MENUS:
		var nm: String = entry[0]
		var caption := "Economy" if nm == "Goods" and m.rules.has_v65_rules() else nm
		var b := _icon_button(entry[1], caption, func(): _open_menu(nm), caption)
		b.focus_mode = Control.FOCUS_NONE       # so that Enter never presses it again
		if vp.x < 1500:                         # the narrower plate
			b.add_theme_font_size_override("font_size", 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		menu_btns[nm] = b
		icons.add_child(b)
	# the game menu, narrower and set apart
	icons.add_child(FM.divider(40))
	var menu_b := _icon_button("m_menu", "Game menu (Esc)", func(): game_menu.open(), "", 30 if vp.x < 1500 else 36)
	menu_b.name = "GameMenuButton"
	menu_b.focus_mode = Control.FOCUS_NONE
	menu_b.custom_minimum_size.y = 56
	icons.add_child(menu_b)
	# the map overlays, kept apart from the menus
	fog_btn = _icon_button("m_fog", "Fog of war", func():
		fog_on = not fog_on
		_shown_state = null
		refresh())
	var toggles := HBoxContainer.new()
	toggles.position = Vector2(12, TOGGLES_Y)
	toggles.add_theme_constant_override("separation", 4)
	add_child(toggles)
	toggles.add_child(fog_btn)
	fog_btn.visible = map3d != null or map2d.campaign
	if map3d:
		var relief_btn := _icon_button("hexgrid", "Show the hex grid", func(): pass)
		relief_btn.toggle_mode = true
		relief_btn.toggled.connect(map3d.set_hex_grid)
		toggles.add_child(relief_btn)
		bird_btn = _icon_button("m_bird", "Look straight down (V)", func(): pass)
		bird_btn.toggle_mode = true
		bird_btn.focus_mode = Control.FOCUS_NONE
		bird_btn.toggled.connect(func(on: bool):
			map3d.set_bird(on)
			App.settings["bird_eye"] = on
			App.store_settings())
		bird_btn.set_pressed_no_signal(App.settings["bird_eye"])
		map3d.set_bird(App.settings["bird_eye"], true)
		map3d.marks.relation = func(q: int) -> String:
			return "" if q == me else ("m_war" if m.rules.at_war(me, q) else ("m_ally" if m.rules.dip.open_border(q, me) else ""))
		toggles.add_child(bird_btn)
		if not m.rules.has_v65_rules():
			settle_marks = SettleMarks.new(map3d)
			map3d.add_child(settle_marks)
		var yield_tip := "What the land gives (Y)\nGoods and troubles of every territory; from further off, of every region."
		if m.rules.has_v65_rules():
			yield_tip = "Territory economy (Y)\nLocal output, plant Works, construction remaining, and freight hubs."
		yield_btn = _icon_button("land", yield_tip, func(): pass)
		yield_btn.name = "Yields"
		yield_btn.toggle_mode = true
		yield_btn.focus_mode = Control.FOCUS_NONE
		if map3d.yields != null:
			map3d.yields.ask = _land_gives
			var yields_setting := "yields_v65" if m.rules.has_v65_rules() else "yields"
			map3d.yields.on = App.settings[yields_setting]
			yield_btn.toggled.connect(func(on: bool):
				map3d.yields.on = on
				_refresh_yields()
				App.settings[yields_setting] = on
				App.store_settings())
			yield_btn.set_pressed_no_signal(App.settings[yields_setting])
			toggles.add_child(yield_btn)
	# ---- right: the context panel, ending above the resting hand and the seal
	var panel_end := vp.y - maxf(FMHand.PEEK * hand_k + 10.0, PILE.y + 96.0)      # and above the phase slip
	army_tabs = ArmyTabs.new(self)      # before the panel, so that they come out from under it
	add_child(army_tabs)
	ctx_panel = FM.floating(self, Vector2(vp.x - right_w - 12, CTX_TOP + 12), Vector2(right_w, panel_end - CTX_TOP - 12), "panel", 18, 18)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 2)
	ctx_panel.add_child(outer)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_END
	top.add_child(_close_btn())
	ctx_top = top
	outer.add_child(top)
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
	if m.rules.has_v65_rules():
		operations_desk = OperationsDesk.new(self)
		add_child(operations_desk)
	else:
		energy_seal = Control.new()
		energy_seal.size = Vector2(90, 90)
		energy_seal.position = Vector2(12 + (PILE.x - 90) * 0.5, vp.y - PILE.y - 102).max(Vector2(4, 0))
		energy_seal.draw.connect(_draw_energy)
		add_child(energy_seal)
	seal_btn = FM.button("End turn", _seal, "btn_red", 18)
	seal_btn.position = Vector2(vp.x - 162, vp.y - PILE.y - 56)
	seal_btn.size = Vector2(150, 44)
	seal_btn.tooltip_text = "End turn\nEnd your planning. The round is played out once everyone is ready."
	add_child(seal_btn)
	_build_status_slip()
	alerts = AlertSlips.new(self)
	add_child(alerts)
	diplomat = Diplomat.new(self)
	add_child(diplomat)
	# ---- bottom: the hand, across the screen between the piles, resting half below the edge
	hand = FMHand.new()
	hand.position = Vector2(HAND_SIDE, vp.y - HAND_H)
	hand.size = Vector2(vp.x - HAND_SIDE * 2, HAND_H)
	hand.blocked = func(): return (online != null and online.blocks()) or (game_menu != null and game_menu.is_open()) or menu != "" or drag_layer != null or pile_view != null or overlay != null or results != null or confirm_box != null or (handover != null and handover.visible)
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
	game_menu = GameMenu.new(self)
	add_child(game_menu)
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

## The score, big, with how far it is to the last rounds. A click opens the race.
## A click on a plate opens a menu.
func _opens(plate: Control, nm: String) -> void:
	plate.mouse_filter = Control.MOUSE_FILTER_STOP
	plate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	plate.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			Feel.Sfx.play("click")
			_open_menu(nm))

func _build_vp_plate() -> void:
	vp_plate = FM.floating(self, Vector2(12, 10), Vector2(VP_W, TOP_H), "panel", 22, 6)
	_opens(vp_plate, "Score")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	vp_plate.add_child(v)
	# the heading face has only old-style figures, where 0 reads as "o"
	vp_num = FM.label("0", 42, FM.INK, "strong")
	vp_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(vp_num)
	vp_goal = FM.label("", 13, FM.INK_SOFT, "strong")
	var row := FM.row([FM.icon_rect("vp", 17), vp_goal], 3)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var gap := Control.new()
	gap.custom_minimum_size.y = 9
	v.add_child(gap)
	vp_meter = FM.meter(0, 1, FM.GOLD, Vector2(VP_W - 20, 8))
	v.add_child(vp_meter)
	for c in v.find_children("*", "Control", true, false) + [v]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE

## Phase and clock: a paper slip over the seal button, gone while it has nothing to say.
func _build_status_slip() -> void:
	status_slip = PanelContainer.new()
	status_slip.add_theme_stylebox_override("panel", FM.box("panel_single", 10, 4))
	status_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status_slip)
	phase_lbl = FM.label("", 15, FM.RED, "strong")
	clock_icon = FM.icon_rect("timer", 16)
	clock_lbl = FM.italic("", 15, FM.INK)
	status_slip.add_child(FM.row([phase_lbl, clock_icon, clock_lbl], 5))

func _place_status() -> void:
	clock_icon.visible = clock_lbl.text != ""
	phase_lbl.visible = phase_lbl.text != ""
	status_slip.visible = phase_lbl.visible or clock_icon.visible
	if status_slip.visible:
		status_slip.reset_size()
		status_slip.position = Vector2(get_viewport_rect().size.x - 12.0, seal_btn.position.y - 4.0) - status_slip.size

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
	energy_seal.draw_texture_rect(ArtMap.tex("ui", "seal" if p.energy > 0 else "seal_spent"), Rect2(at - Vector2(45, 45), Vector2(90, 90)), false)
	var text := "%d/%d" % [p.energy, m.rules.energy_max(p)]
	Feel.pips(energy_seal, "%d|%d" % [m.get_instance_id(), me], p.energy, m.rules.energy_max(p))
	energy_seal.draw_string(FM.font("title"), Vector2(0, at.y + 11), text, HORIZONTAL_ALIGNMENT_CENTER, energy_seal.size.x, 32, FM.LIGHT)
	var next := _energy_next(p)
	if next != 0:       # a tag on the seal: kept or owed for the next round
		var tag := at + Vector2(31, -30)
		energy_seal.draw_circle(tag, 15.0, FM.PAPER)
		energy_seal.draw_arc(tag, 15.0, 0.0, TAU, 24, FM.INK, 1.4, true)
		energy_seal.draw_string(FM.font("strong"), tag + Vector2(-15, 6), "%+d" % next, HORIZONTAL_ALIGNMENT_CENTER, 30, 16,
			FM.RED if next < 0 else FM.GREEN.darkened(0.2))

## What the next round's Energy gains or loses from what is done now: kept over, lent or owed.
func _energy_next(p: PlayerState) -> int:
	var kept := p.energy if m.rules.won != null and m.rules.won.effect(p.pid, "energy_keep") > 0 else mini(p.energy, int(p.boons.get("store", 0)))
	return kept + p.energy_next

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
	settle_picks = []
	settle_lit = ""
	muster_picks = []
	muster_into = 0
	budget = {}
	picking = {}
	map_drop = {}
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
## For the map's layer of goods (map3d/yield_marks.gd): what a territory gives a round, and what stands out about it.
func _land_gives(tid: String) -> Dictionary:
	var s := m.state
	var seen := 0
	for i in map3d.mh.hexes_of.get(tid, []):
		seen = maxi(seen, map3d.sight(map3d.mh.keys[i]))
	if seen == 0 or (seen < 2 and m.rules.has_v65_rules()):
		return {}
	var marks: Array = Region._states(self, s.players[me], tid, seen == 2, _forecast).map(func(x): return x[0]).filter(func(x): return x != "fog")
	if s.wonders.has(tid) and s.wonders[tid]["found"]:
		marks.append("wonders")
	if s.T[tid].get("circle", {}).get("found", false):
		marks.append("place:Circle")
	var region: String = s.T[tid]["h"]
	if seen == 2 and m.rules.morale.of(region) <= 1:
		marks.append("mood:%d" % m.rules.morale.of(region))
	var goods: Dictionary = m.rules.dev.territory_output(tid) if seen == 2 else m.rules.dev.base_out(tid)
	var report := {"goods": goods, "pic": LandMarks.emblem(s, tid), "marks": marks, "mine": m.rules.owner_of(tid) == me}
	if m.rules.has_v65_rules():
		report["economy"] = LandMarks.site_marks(m.rules, me, tid)
		marks.erase("building")
	return report


var _forecast := {}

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
	nation_lbl.text = p.civ
	round_lbl.text = "Round %d of %d" % [min(s.turn, s.rounds), s.rounds]
	nation_plate.tooltip_text = ("At peace" if wars.is_empty() else "Hostile with " + ", ".join(wars)) + "\nClick for the log"
	if s.over:
		phase_lbl.text = "The game is over"
	elif not _my_turn():
		phase_lbl.text = "Waiting for %s" % m.active().civ
	elif s.stats.has("countdown_from"):
		var left: int = s.rounds - s.turn
		phase_lbl.text = "The last round" if left <= 0 else "%d more round%s after this" % [left, "" if left == 1 else "s"]
	else:
		phase_lbl.text = ""
	fog_btn.modulate = Color.WHITE if fog_on else Color(1, 1, 1, 0.5)
	fog_btn.tooltip_text = "Fog of war: " + ("on" if fog_on else "off")
	_refresh_resources(p)
	_refresh_score(p)
	estates_bar.refresh(p)
	_refresh_hand(p)
	if drag_layer != null:
		if picked_i < 0 or not _my_turn() or m.state.turn != _drag_turn:
			_cancel_drag.call_deferred()
		elif not drag_map.is_empty():
			drag_map["targets"] = MapOrders.targets(m.rules, p, picked, drag_map["kind"])
			_update_map_drag(get_viewport().get_mouse_position(), true)
	_refresh_map(p)
	_refresh_context(p)
	_draw_march()                # after the panel, which has just made a new move bar
	_refresh_piles(p)
	_refresh_alerts(p)           # before the menu, which may list them
	_refresh_diplomat()
	_refresh_menu(p)
	_refresh_foresight(p)
	Feel.heard(self)
	if online != null:
		online.after_refresh()
	_place_status()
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
	if map3d != null:
		map3d.chosen_army = sel_army.get("id", -1)
	if map3d != null and get_viewport().gui_get_hovered_control() == map3d:
		_light_under(LandTip.under(self, _map_at))
	if _held and not _replaying():
		refresh()
	_place_march_plate()
	_place_menu()
	if alerts != null:
		alerts.visible = _alerts_allowed()
	_show_diplomat()
	if online != null:          # the host keeps the clocks
		online.clock()
		_place_status()
		return
	if m == null or m.state.over or not _my_turn() or (handover != null and handover.visible):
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
		# Ready: once everyone else has sealed, the last player gets the last-player clock
		var humans := m.state.players.filter(func(q): return not q.is_cpu and not m.state.owned(q.pid).is_empty()).size()
		if humans <= 1:
			clock_lbl.text = ""
			_place_status()
			return
		if m.simultaneous and humans > 1 and m.humans_waiting().size() <= 1 and m.human_plans.size() >= 1:
			clocked = true
			left = float(m.last_player_clock) - _plan_clock
	if clocked and left <= 0.0:
		clock_lbl.text = "0:00"
		_place_status()
		_end_turn()
		return
	clock_lbl.text = "%d:%02d" % [int(left) / 60, int(left) % 60] if clocked else ("Ready %d/%d" % [m.human_plans.size(), m.state.players.filter(func(q): return not q.is_cpu).size()] if m.simultaneous else "")
	_place_status()

func _clear(box: Control) -> void:
	for c in box.get_children():
		c.hide()
		c.name = "old"      # so that the new ones can take their names
		c.queue_free()

# ================================================================== alerts
## Slips stay away while the map acts out a round, while the device is passed, and under choices and piles.
func _alerts_allowed() -> bool:
	return _my_turn() and overlay == null and develop_pop.sheet == null and pile_view == null and results == null and drag_layer == null and not _dragging \
		and not _held and (handover == null or not handover.visible) and (map3d == null or not map3d.is_playing())

func _refresh_alerts(p: PlayerState) -> void:
	if confirm_box != null and (_confirm_seat != me or not _my_turn()):
		_close_confirm()
	var top := TOGGLES_Y + fog_btn.get_combined_minimum_size().y + 8.0      # under the map toggles
	if online != null:
		top = maxf(top, online.bottom() + 8.0)
	if operations_desk != null:
		operations_desk.visible = _alerts_allowed() and menu == "" and picking.is_empty()
		operations_desk.show_for(p, top)
		if operations_desk.visible:
			top += operations_desk.get_combined_minimum_size().y + 8.0
	alerts.position = Vector2(12, top)
	var room := (draw_btn.position.y if operations_desk != null else energy_seal.position.y) - 8.0 - top      # down to the Energy seal
	alerts.fill(p, title_w, room)
	alerts.visible = _alerts_allowed()

## The diplomat's slip hangs under the head plate, out of the way of menus.
func _refresh_diplomat() -> void:
	diplomat.fill(Vector2((get_viewport_rect().size.x - right_w) * 0.5 + 60.0, head_plate.position.y + head_plate.size.y + 10.0))
	_show_diplomat()

func _show_diplomat() -> void:
	if diplomat != null:
		diplomat.visible = diplomat.get_meta("on", false) and menu == "" and picking.is_empty() and _alerts_allowed()

## The seal button: a last word while something urgent is still open.
func _seal() -> void:
	if online != null and App.net.client.sealed.has(me):
		App.net.unseal()
		return
	if not App.settings.get("confirm_alerts", true) or not _my_turn() or alerts.urgent().is_empty():
		# online, sealed orders can be unsealed until the last nation has sealed: only then is there something to ask
		if online != null and not _last_to_seal() or Bits.asked(seal_btn):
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
	_centred(v, FM.title("End your turn?", 26), 460)
	v.add_child(FM.rule())
	for a in alerts.urgent().slice(0, 8):
		var l := FM.label(a["text"], 16, FM.RED, "strong")
		l.tooltip_text = AlertSlips.tip_of(a)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_child(FM.row([FM.icon_rect(a["icon"], 22), l], 9))
	v.add_child(FM.rule())
	var back := FM.button("Go back", _close_confirm, "btn", 17)
	var anyway := FM.button("End anyway", func():
		_close_confirm()
		_end_turn(), "btn_red", 17)
	var row := FM.row([back, anyway], 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	pc.resized.connect(func(): pc.position = ((get_viewport_rect().size - pc.size) / 2.0).round())
	pc.position = ((get_viewport_rect().size - pc.get_combined_minimum_size()) / 2.0).round()

func _last_to_seal() -> bool:
	return m.state.players.all(func(q): return q.pid == me or q.is_cpu or App.net.client.sealed.has(q.pid))

func _close_confirm() -> void:
	if confirm_box != null:
		confirm_box.queue_free()
		confirm_box = null

# ================================================================== resources
func _res(icon: String, value: String, tip: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.tooltip_text = tip
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	var wide := get_viewport_rect().size.x >= 1500
	h.add_child(FM.icon_rect(icon, 21 if wide else 17))
	h.add_child(FM.label(value, 16 if wide else 14))
	Feel.tick(h.get_child(1), "%d|%d|%s" % [m.get_instance_id(), me, icon], value)
	for c in h.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_box.add_child(h)

func _refresh_resources(p: PlayerState) -> void:
	_clear(res_box)
	var led: Dictionary = m.rules.ledger(p)
	for key in RESOURCES:
		var k: String = key[0]
		var value := ""
		match k:
			"gold": value = FM.thousands(int(p.gold))
			_: value = str(int(p.stock[k]))
		_res(key[1], value, _res_tip(k, p, led))
	_standing(p)
	works_gauge.show_for(p)

func _refresh_score(p: PlayerState) -> void:
	vp_num.text = str(p.vp)
	Feel.tick(vp_num, "%d|%d|vp" % [m.get_instance_id(), me], str(p.vp))
	vp_goal.text = "Standing" if m.rules.has_v65_rules() else "/%d" % _target()
	vp_meter.share = clampf(p.vp / float(maxi(1, _target())), 0.0, 1.0)
	vp_meter.queue_redraw()
	vp_plate.tooltip_text = _res_tip("vp", p, {})

func _target() -> int:
	return 100 if m.rules.has_v65_rules() else int(m.rules.q["targets"].get(str(m.state.seats), 18))

## Beside the goods: our Reputation (its gauge in the tooltip), and the nation's mood as a flag.
func _standing(p: PlayerState) -> void:
	_res("reputation", str(p.reputation), _res_tip("reputation", p, {}))
	var rep := res_box.get_child(res_box.get_child_count() - 1)
	rep.name = "Reputation"
	var tip: String = rep.tooltip_text
	rep.set_meta("tip_card", func(_at: Vector2) -> Dictionary:
		return {"key": "reputation|%d" % p.reputation, "wait": 0.14, "make": func() -> Control: return _rep_card(p.reputation, tip)})
	var mood: float = m.rules.morale.national(p)
	var said: String = "National morale %s of 4 (%s): the mood of our regions, weighted by their people." % [_num(mood), m.rules.morale.num("names")[roundi(mood)]]
	if m.rules.morale.low(p):
		said += "\nLow: War Weariness while Hostile, and our foes gain war score."
	for r in m.state.owned(me):
		if m.rules.morale.of(r) <= 1:
			said += "\n%s is %s." % [nice(r["name"]), m.rules.morale.mood(r)]
	var flag := Bits.morale(0 if m.rules.morale.low(p) else maxi(1, roundi(mood)), said, 21 if get_viewport_rect().size.x >= 1500 else 19)
	flag.name = "Morale"
	flag.mouse_filter = Control.MOUSE_FILTER_STOP
	var room := MarginContainer.new()      # clear of the frame's corner
	room.add_theme_constant_override("margin_left", 4)
	room.add_theme_constant_override("margin_right", 6)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(flag)
	res_box.add_child(room)

func _rep_card(rep: int, tip: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(Bits.reputation(rep, "", Vector2(180, 14), not m.rules.has_v65_rules()))
	var l := FM.wrap(FM.label(tip, 14), 0)
	l.custom_minimum_size.x = 300
	v.add_child(l)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel_single", 14, 10))
	pc.add_child(v)
	return pc

## What a resource is for, and what the next Upkeep is sure to do to it.
func _res_tip(key: String, p: PlayerState, led: Dictionary) -> String:
	var t: Array[String] = []
	match key:
		"reputation":
			t.append("Reputation %d of %d" % [p.reputation, 10])
			if not m.rules.has_v65_rules():
				t.append("It scores 1 at 7, 2 at 9, and breaks ties.")
			t.append("At 3 or less anyone may act against us at no cost, and our trade pays less.")
			for title in p.titles:
				t.append("Called %s: %s." % [title, m.rules.titles.effect_text(title)])
		"energy":
			t.append("Energy %d of %d" % [p.energy, m.rules.energy_max(p)])
			t.append("Cards cost Energy to play. It refills each round.")
			t.append("Spent this round: %d of at most %d." % [p.energy_spent, int(m.rules.q["energy_max_spent"])])
			var next := _energy_next(p)
			if next > 0:
				t.append("Next round: %d more." % next)
			elif next < 0:
				t.append("Next round: %d less." % -next)
			t.append("Drawn %d/%d this round." % [p.drawn, int(m.rules.q["draw_max"])])
		"vp":
			t.append("National standing %d / 100" % p.vp if m.rules.has_v65_rules() else "Score %d, first to %d starts the last two rounds" % [p.vp, _target()])
			for source in p.vp_src:
				t.append("    %s  %d" % [source, p.vp_src[source]])
		_:
			var help: String = CAMPAIGN_RES_HELP.get(key, RES_HELP[key]) if m.rules.has_v65_rules() else RES_HELP[key]
			t.append("%s: %s" % [{"gold": "Gold"}.get(key, key), help])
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
				var going: Dictionary = m.rules.settle.parties(p)
				if going["n"] > 0:
					t.append("Homesteaders at the next Upkeep: %d, to %s (%d Grain each)" % [going["n"],
						" and ".join(going["tids"].map(_tname)), int(m.rules.q["homestead"]["grain"])])
			if led.has(key):
				t.append("")
				t.append("Sure to change at the next Upkeep: %+d" % int(led[key]["sure"]))
				for line in led[key]["lines"]:
					t.append("    %s  %+d" % [line[0], int(line[1])])
	return "\n".join(t)

# ================================================================== hand
static func nice(n: String) -> String:
	return Names.place(n)

## Its region and its type: see Names.territory.
func _tname(tid: String) -> String:
	return Names.territory(m.state, tid) if m.state.T.has(tid) else tid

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
	if c.begins_with("R:"):        # the rest of its region, shown locked on the card's face
		RegionParts.faces[_card_title(c)] = RegionParts.parts_of(m.rules, me, c.substr(2), fog_on)
	var text: String = Describe.card(m.rules, p, c)["text"]
	var up: String = p.upgrades.get(c, "")
	if up != "":
		text = "%s. %s" % [UPGRADES[up], text]
		if c.begins_with("R:"):
			RegionParts.faces[_card_title(c)]["note"] = UPGRADES[up]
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
			var art := ArtMap.tex("works", d["works_art"]) if d.has("works_art") else ArtMap.court(id, d.get("effect", {}))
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
	if c.begins_with("C:" + Rules.RITE):
		return "card_rite"
	return FRAMES.get(Content.table("CARDS4").get(c.substr(2), {}).get("kind", ""), "card_court")

## The corner signs of a court card (ui/fm_card.gd).
func _card_marks(c: String) -> Array:
	if not c.begins_with("C:"):
		return []
	var d: Dictionary = Content.table("CARDS4").get(c.substr(2), {})
	var out: Array = []
	if d.has("does"):
		out.append(d["does"])
	var e: Dictionary = d.get("effect", {})
	var recurs: bool = m.rules.has_v65_rules() and not e.get("program", false) and not e.has("law") and not e.has("survey_almanac")
	if recurs or c.begins_with("C:" + Rules.RITE) or d.get("keep", false):
		out.append("keep")
	elif not d.get("unplayable", false):
		out.append("spent")
	if Rules.fleeting(c):
		out.append("fleeting")
	return out

func make_card(c: String, k: float = 0.5, cost := -2) -> FMCard:
	var p: PlayerState = m.state.players[me]
	var cv: int = cost if cost != -2 else m.rules.card_cost(p, c, "resolve" if c.begins_with("I:") else "")
	if c.begins_with("C:"):
		var d: Dictionary = Content.table("CARDS4").get(c.substr(2), {})
		var e: Dictionary = d.get("effect", {})
		if d.get("unplayable", false) or e.has("commission") or e.has("survey_land"):
			cv = -1
	var family := ""
	if m.rules.has_v65_rules():
		cv = -1
		family = "Pressure" if c.begins_with("I:") else ("Rite" if c.begins_with("C:" + Rules.RITE) else
			str(Content.table("CARDS4").get(c.substr(2), {}).get("family", "Order")))
	var prices := MapOrders.printed_price(m.rules, p, c) if family != "" else {}
	var fc := FMCard.make(_card_title(c), _card_body(c), _card_pic(c), _card_frame(c), cv, k, _card_marks(c), family, prices)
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
		if my and not m.rules.has_v65_rules():
			var need: int = 1 if fc.cost == m.rules.X_CARD else fc.cost
			if need > p.energy:
				fc.why = "Not enough Energy: this takes %d and you have %d." % [need, p.energy]
			else:
				fc.why = m.rules.why_no_energy(p, need)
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
	seal_btn.disabled = not my or picking.has("choice")
	if not Bits.asking(seal_btn):
		seal_btn.text = "Seal orders" if m.rules.has_v65_rules() else "End turn"
	if m.state.over:
		hint.text = ""
	elif not my:
		hint.text = "" if online != null else "You are ready. The round resolves when every nation is."
	elif not picking.is_empty():
		hint.text = picking["hint"] + " (right click to cancel)"
	elif Expand.active(self):
		hint.text = "Choose the land (right click to cancel)"
	else:
		hint.text = ""

# ------------------------------------------------------------------ what a card can do
## One thing to do with the picked card, checked against the rules. `then` replaces sending it at once.
func _entry(p: PlayerState, c: String, label: String, action: String, arg: Dictionary, icon := "m_log", help := "", then := Callable()) -> Dictionary:
	var check: Dictionary = m.rules.check_play(p, c, action, arg)
	var act := Callable()
	if check["why"] == "":
		act = then if then.is_valid() else func(): _play_card(c, action, arg)
	return {"label": label, "help": help, "cost": -1 if m.rules.has_v65_rules() else check["cost"], "price": check["price"], "why": check["why"], "act": act, "icon": icon,
		"project": check.get("project", false), "card": c, "action": action, "arg": arg}

## An entry that leads to a further choice: it is open if anything behind it is.
func _group(c: String, name: String, label: String, icon: String, help: String, subs: Array, none := "") -> Dictionary:
	var open := subs.filter(func(x): return x["act"].is_valid())
	var why: String = "" if not open.is_empty() else (subs[0]["why"] if not subs.is_empty() else none)
	var act := Callable()
	if why == "":
		act = func():
			picked = c
			picked_i = _held_cards(m.state.players[me]).find(c)
			card_group = "" if name in ["muster", "develop"] else name
			if name == "expand":
				settle_picks = []
				_show_aims.call_deferred()
			if name == "muster":       # popups of their own
				muster_pop.open(c)
			elif name == "develop":
				develop_pop.open(c)
			refresh()
	return {"label": label, "help": help if why == "" else why, "cost": (open[0]["cost"] if not open.is_empty() else -1), "price": {}, "why": why, "act": act, "icon": icon}

func _play_card(c: String, action: String, arg: Dictionary, keep_site := false) -> void:
	if c.begins_with("R:"):
		_acted_on = c.substr(2)
	_discard_flight(c)
	var site := sel_territory
	var region := sel_region
	_deselect()
	send({"type": "play", "card": c, "action": action, "arg": arg})
	if keep_site:
		sel_region = region
		sel_territory = site
	refresh()

## The top level of what p can do with card c: what the drag boxes and the side panel first show.
func _card_options(p: PlayerState, c: String) -> Array:
	if not _my_turn() or m.active().pid != me:
		return []
	if c.begins_with("I:"):
		return [_entry(p, c, "Resolve it", "resolve", {}, "morale", "Pay its price and the card is gone.")]
	if c.begins_with("R:"):
		return _region_options(p, c)
	if ActView.takes(self, c) and _budget_kind(c) == "":
		return [ActView.entry(self, p, c)]
	if _budget_kind(c) != "":
		return [{"label": "Choose…", "help": Describe.card(m.rules, p, c)["text"], "cost": -1, "price": {}, "why": "", "icon": "energy", "act": func():
			picked = c
			picked_i = _held_cards(m.state.players[me]).find(c)
			card_group = "court"
			refresh()}]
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
	var out: Array = [_entry(p, c, "Levy", "levy", {}, "levy", "Collect its yield again: " + (_price(got) if _price(got) != "" else "nothing"))]
	out.append(_group(c, "muster", "Muster", "muster", "Raise a unit here.", subs.call("muster"), "Nothing can be raised here."))
	out.append(_group(c, "expand", "Expand", "expand", "Settle free land next to it.", subs.call("expand"), "No free land borders this region."))
	if by.has("voyage"):
		out.append(_group(c, "voyage", "Voyage", "ship", "Send a ship to unknown shores.", subs.call("voyage")))
	out.append(_group(c, "develop", "Develop", "develop", "New plans, a Fort, or Rail.", subs.call("develop"), "Nothing to develop here."))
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
	var help: String = Describe.card(m.rules, p, c)["text"]
	if e.has("commission") or e.has("survey_land"):
		var dev: String = e.get("commission", "")
		var sites: Array = Rules.Survey.targets(m.rules, p) if dev == "" else Rules.Industry.targets(m.rules, p, dev)
		var mark := "expand" if dev == "" else "develop"
		if sites.is_empty():
			var unavailable := _entry(p, c, "No eligible site", "card", {}, mark, help)
			unavailable["cost"] = -1
			return [unavailable]
		var entry := _entry(p, c, "Choose a site on the map", "card", {"tid": sites[0]}, mark, help, func():
			pick_place("Choose a site to survey" if dev == "" else "Choose where to build " + dev, func(t): return sites.has(t),
				func(t): _play_card(c, "card", {"tid": t}), dev))
		entry.merge({"sites": sites, "dev": dev, "cost": -1}, true)
		return [entry]
	var out: Array = []
	var rivals: Array = s.players.filter(func(q): return q.pid != me)
	if e.has("op"):
		for q in rivals:
			out.append_array(_op_entries(p, c, e["op"], q, q.civ))
	elif name == "Embargo":
		for q in rivals:
			out.append(_entry(p, c, "Embargo %s" % Names.short(q.civ), "card", {"pid": q.pid}, "war", help))
	elif e.has("march"):
		for a in m.rules.war.armies_of(me):
			out.append(_entry(p, c, "%s, %s" % [_army_name(a), nice(a["reg"])], "card", {"army": a["id"]}, "infantry", help))
	elif e.has("merc"):
		for t in m.rules.war.roster(p, false):
			out.append(_entry(p, c, "Hire %s" % UnitCard.data(t).get("title", t), "card", {"unit": t}, UnitCard.role_icon(t), help))
	if out.is_empty():
		out.append(_entry(p, c, "Play", "card", {}, "m_log", help))
	return out

## One operation against rival q: Steal asks what, Sabotage and Incite ask where.
func _op_entries(p: PlayerState, c: String, op: String, q: PlayerState, label: String) -> Array:
	var base := {"pid": q.pid}
	var help: String = Content.table("CARDS4").get(op, {}).get("text", "")
	label = "%s · %d%%" % [label, m.rules.spy.odds(p, op, {"pid": q.pid})]      # the chance it works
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

const DEVELOP := {"plans": ["New plans", "develop", "Pay, then see 3 plans and build one of them."],
	"fort": ["Fort", "walls", "Walls on one territory. It takes a building place."],
	"rail": ["Rail", "railway", "Rail across all your land in the region."]}

# ------------------------------------------------------------------ what the estates would say
func _foreseeing() -> bool:
	return _my_turn() and m.active().pid == me

func _play_deeds(o: Dictionary) -> Array:
	return Foresight.of_play(m.rules, m.state.players[me], o["card"], o["action"], o["arg"]) if _foreseeing() else []

## The deeds of a command, as a button would send it.
func _cmd_deeds(cmd: Dictionary) -> Array:
	if not _foreseeing():
		return []
	var args := cmd.duplicate(true)
	args.erase("type")
	return Foresight.of_order(m.rules, m.state.players[me], cmd["type"], args)

func _notes(deeds: Array) -> Array:
	return Foresight.reactions(m.rules, m.state.players[me], deeds) if not deeds.is_empty() and _foreseeing() else []

## While the pointer is on `control`, the estates say what they think of `deeds`.
func foresee(control: Control, deeds: Callable) -> void:
	control.mouse_entered.connect(func(): estates_bar.point(control, _notes(deeds.call())))
	control.mouse_exited.connect(func(): estates_bar.unpoint(control))

func foresee_cmd(control: Control, cmd: Dictionary) -> void:
	foresee(control, func(): return _cmd_deeds(cmd))

## The order waiting on the March button.
func _pin_cmd() -> Dictionary:
	return {"type": "march", "army": sel_army["id"], "hex": [int(march_pin["hex"].x), int(march_pin["hex"].y)],
		"cover": march_pin["cover"].map(func(k): return [int(k.x), int(k.y)]), "storm": bool(march_pin.get("storm", false))}

## What is said without pointing: a pinned attack, or the one thing the picked card can do.
func _refresh_foresight(p: PlayerState) -> void:
	var list: Array = []
	if not march_pin.is_empty() and not sel_army.is_empty() and march_pin.get("kind", "") == "attack":
		list = _notes(_cmd_deeds(_pin_cmd()))
	elif picked != "" and p.hand.has(picked):
		var open: Array = (_court_options(p, picked) if card_group == "court" else _card_options(p, picked)).filter(func(o): return o["act"].is_valid())
		if open.size() == 1 and open[0].has("card"):
			list = _notes(_play_deeds(open[0]))
	estates_bar.stand(list)

# ------------------------------------------------------------------ the card in the side panel
func _card_view(p: PlayerState) -> void:
	if not map_drop.is_empty():
		_map_drop_choices(p)
		return
	army_box.add_child(FM.heading(_card_title(picked), 24))
	if ActView.active(self) and _budget_kind(picked) == "":
		_card_words(army_box, picked)
		ActView.fill(self, army_box, p)
		return
	if _budget_kind(picked) != "":
		_card_words(army_box, picked)
		if _my_turn() and m.active().pid == me:
			_budget_view(p, picked)
		return
	if card_group not in ["", "court"]:
		_group_view(p, picked)
		return
	var opts := _court_options(p, picked) if card_group == "court" else _card_options(p, picked)
	_card_words(army_box, picked)
	if opts.is_empty():
		_line(army_box, "This card can't be played right now.", 15)
	for o in opts:
		_option_row(army_box, o)
	if picked.begins_with("R:") and m.state.regions.has(picked.substr(2)):
		army_box.add_child(FM.rule())
		_region_view(picked.substr(2), false)      # the card's own heading names it

## A card's own words in the side panel.
func _card_words(box: Control, c: String) -> void:
	var words := IconText.make(_card_body(c), 15, 0.0, FM.INK_SOFT)
	words.marks = c.begins_with("I:")
	box.add_child(words)

# ------------------------------------------------------------------ cards with a choice of their own
## "" for an ordinary card, else what has to be chosen: "pay", "refund", "cycle", "muster_x", "works_x", "ally".
func _budget_kind(c: String) -> String:
	if not c.begins_with("C:") or c.begins_with("C:" + Rules.RITE):
		return ""
	var e: Dictionary = m.rules.card_effect(m.state.players[me], c.substr(2))
	if e.get("act", "") == "progress":
		return "progress"
	for key in [["refund", "refund"], ["cycle", "cycle"], ["muster_x", "muster_x"], ["works_x", "works_x"], ["ally_energy", "ally"]]:
		if e.has(key[0]):
			return key[1]
	return "pay" if Content.table("CARDS4").get(c.substr(2), {}).has("or") else ""

## A row of picture boxes; `key` of `budget` holds what is chosen. Picking clears what hangs on it.
func _budget_boxes(key: String, items: Array, clears := []) -> void:
	var flow := _chip_flow()
	for it in items:
		var d: Dictionary = it[1]
		d.merge({"width": 128.0, "height": 60.0})
		var b: Button = ChoiceBox.make(d)
		var value: Variant = it[0]
		b.set_chosen(budget.has(key) and (value in budget[key] if key == "discards" else budget[key] == value))
		b.pressed.connect(func():
			if key == "discards":
				var picks: Array = budget.get(key, []).duplicate()
				if value in picks:
					picks.erase(value)
				else:
					picks.append(value)
				budget[key] = picks
			else:
				budget[key] = value
				for other in clears:
					budget.erase(other)
			refresh())
		flow.add_child(b)

## The hand's cards a card may throw away, as [index in hand, box]: copies of one card stay apart.
func _discardable(p: PlayerState, c: String) -> Array:
	var out: Array = []
	var own_seen := false
	for i in p.hand.size():
		var card: String = p.hand[i]
		if card.begins_with("I:") or (card == c and not own_seen):
			own_seen = own_seen or card == c
			continue
		var worth: int = maxi(0, m.rules.card_cost(p, card, ""))
		var d := {"text": _card_title(card)}
		if _budget_kind(c) == "refund":
			d["chips"] = [ChoiceBox.chip(["energy"], "+%d" % worth)]
		out.append([i, d])
	return out

func _budget_view(p: PlayerState, c: String) -> void:
	var kind := _budget_kind(c)
	var arg := {}
	var ready := false
	match kind:
		"progress":
			ActView.progress(self, army_box, p, c)
		"pay":
			var d: Dictionary = Content.table("CARDS4")[c.substr(2)]
			_budget_boxes("pay", [["", {"chips": [ChoiceBox.chip(["energy"], str(int(d["energy"])))]}],
				["goods", {"chips": [ChoiceBox.chip(["energy"], str(int(d["or"]["energy"]))),
					ChoiceBox.chip(["gold"], str(int(d["or"]["cost"]["gold"])))]}]])
			ready = budget.has("pay")
			if budget.get("pay", "") != "":
				arg = {"pay": budget["pay"]}
		"refund":
			_line(army_box, "Discard which card?", 15, FM.INK, "strong")
			_budget_boxes("discard", _discardable(p, c))
			ready = budget.has("discard") and budget["discard"] < p.hand.size()
			if ready:
				arg = {"discard": p.hand[budget["discard"]]}
		"cycle":
			_line(army_box, "Discard which cards?", 15, FM.INK, "strong")
			_budget_boxes("discards", _discardable(p, c))
			var picks: Array = budget.get("discards", []).filter(func(i): return i < p.hand.size())
			ready = not picks.is_empty()
			arg = {"discards": picks.map(func(i): return p.hand[i])}
		"ally":
			var open: Array = m.state.players.filter(func(q): return q.pid != me and m.rules.dip.open_border(q.pid, me))
			if open.is_empty():
				_line(army_box, "No nation's border is open to you.", 14, FM.RED, "italic")
			_budget_boxes("pid", open.map(func(q): return [q.pid, {"title": Names.short(q.civ), "chips": [ChoiceBox.chip(["energy"], "+1")]}]))
			ready = budget.has("pid")
			if ready:
				arg = {"pid": budget["pid"]}
		"muster_x", "works_x":
			var most: int = mini(p.energy, int(m.rules.q["energy_max_spent"]) - p.energy_spent)
			if most < 1:
				_line(army_box, "No Energy left to spend.", 14, FM.RED, "italic")
				return
			_line(army_box, "Spend how much?", 15, FM.INK, "strong")
			_budget_boxes("x", range(1, most + 1).map(func(n): return [n, {"chips": [ChoiceBox.chip(["energy"], str(n))]}]))
			if not budget.has("x"):
				return
			var x: int = mini(budget["x"], most)
			arg = {"x": x}
			if kind == "works_x":
				_line(army_box, "Into which project?", 15, FM.INK, "strong")
				var mine: Array = m.rules.ppl.projects(p)
				if mine.is_empty():
					_line(army_box, "You have no open project.", 14, FM.RED, "italic")
				_budget_boxes("project", mine.map(func(j): return [m.rules.project_key(j), {
					"title": String(j["what"]).capitalize() if j["what"] != "" else String(j["kind"]).capitalize(),
					"chips": [ChoiceBox.chip(["works"], "%d left" % j["left"])]}]))
				ready = budget.has("project")
				if ready:
					arg["project"] = budget["project"]
			else:
				_muster_x_view(p, c, x)
	if ready:
		_option_row(army_box, _entry(p, c, "Play", "card", arg, "energy"))

## General Mobilisation: a region, then the muster popup with X places.
func _muster_x_view(p: PlayerState, c: String, x: int) -> void:
	_line(army_box, "Raise where?", 15, FM.INK, "strong")
	var grid := PickBox.grid(3)
	army_box.add_child(grid)
	for r in m.state.owned(me):
		var rn: String = r["name"]
		grid.add_child(PickBox.region(self, rn, {"chosen": budget.get("region", "") == rn, "run": func():
			budget["region"] = rn
			muster_pop.open(c, rn, x)
			refresh()}))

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
	if o.has("card"):
		foresee(b, func(): return _play_deeds(o))
	if map3d and not b.disabled and not o.get("sites", []).is_empty():      # where it could stand, before it is chosen
		b.mouse_entered.connect(func(): map3d.show_sites(o["sites"], o["dev"]))
		b.mouse_exited.connect(_show_sites)
	return b

## A price in words; a project pays its goods now and its Works as they come.
func _price_words(price: Dictionary, project: bool) -> Array:
	var now: Dictionary = price.duplicate()
	var total := int(now.get("works", 0))
	if project:
		now.erase("works")
	var out: Array = [] if _price(now) == "" else [_price(now)]
	if project and m.rules.has_v65_rules():
		out.append("%d Works from spare labour" % total)
	elif project:
		var p: PlayerState = m.state.players[me]
		var rate := int(m.rules.ledger(p).get("works", {}).get("sure", 0))
		if rate < total:
			out.append("Project: %d of %d Works a round" % [maxi(rate, 0), total])
		else:       # only this round is too short of labour
			out.append("Project: %d Works total, funded by spare labour" % total)
	return out

## The second step of a region card: which way, which building, which market (units are raised in muster_pop).
func _group_view(p: PlayerState, c: String) -> void:
	var rn := c.substr(2)
	var r: Dictionary = m.state.regions[rn]
	army_box.add_child(FM.button("‹ Back", func():
		card_group = ""
		settle_picks = []
		refresh(), "btn", 14))
	match card_group:
		"expand":
			Expand.fill(self, army_box, p)
		"voyage":
			_line(army_box, "Choose a heading. The ship reports when it lands or turns back.", 14, FM.INK_SOFT, "italic")
			for h in m.rules.settle.headings(p, r):
				_option_row(army_box, _entry(p, c, "Sail %s" % HEADING_NAMES.get(h, h), "voyage", {"heading": h}, "ship"))
		"caravan":
			for d in m.rules.trade.destinations(p, r):
				var who := "wild shores"
				if d["owner"] is int:
					who = m.state.players[d["owner"]].civ
				elif d["owner"] != null:
					who = Names.kingdom(d["owner"])
				var label := "%s to %s" % ["Merchantman" if d["sea"] else "Caravan", _tname(d["to"]) if not d["rumour"] else "a rumoured market"]
				var physical: bool = m.rules.has_v65_rules() and d["owner"] is int
				var terms := "Sells surplus to demand" if physical else "+%d Gold a round" % d["income"]
				if not m.rules.has_v65_rules() and d["gain"] > 0:
					terms += ", +%d to them" % d["gain"]
				var about := "%s · %s · %d round%s out · %s risk" % [who, terms, d["rounds"],
					"" if d["rounds"] == 1 else "s", d["risk"]]
				var o := _entry(p, c, label, "caravan", {"dest": {"to": d["to"], "sea": d["sea"]}}, "ship" if d["sea"] else "gold", about)
				_option_row(army_box, o, true)

func _chip_flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	army_box.add_child(flow)
	return flow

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
## Close the menu; the next click on a territory `allowed` says yes to calls `then` with it. The territories on offer
## carry floating tiles, and `dev`, the development to be built, stands pale on each.
func pick_place(hint_text: String, allowed: Callable, then: Callable, dev := "") -> void:
	menu = ""
	_close_pile()
	march_pin = {}
	var tids: Array = m.state.T.keys().filter(allowed)
	tids.sort()
	if tids.size() > SITES_MOST:       # nearly anywhere: tiles all over the map would say nothing
		tids = []
	picking = {"hint": hint_text, "allowed": allowed, "then": then, "tids": tids, "dev": dev}
	refresh()
	if map3d != null and not tids.is_empty() and not map3d.in_view(tids):
		map3d.focus(m.state.T[tids[0]]["h"])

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
	if map2d != null and map2d.campaign and tid != "" and not allowed.call(tid):
		return
	if not m.state.T.has(tid) or m.state.T[tid]["h"] != region or not allowed.call(tid):
		tid = ""
		var tids: Array = m.state.regions.get(region, {}).get("terr", {}).keys()
		tids = tids.filter(allowed)
		if tids.size() == 1 or (map2d and not tids.is_empty()):       # a click on the region of the only choice counts
			tid = tids[0]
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
	var mode := MapOrders.kind(m.rules, p, c)
	if mode == "":
		_make_drop_boxes(p, c)
	else:
		var dev: String = m.rules.card_effect(p, c.substr(2)).get("commission", "") if mode == "build" else ""
		drag_map = {"kind": mode, "dev": dev, "targets": MapOrders.targets(m.rules, p, c, mode), "tid": ""}
		var vp := get_viewport_rect().size
		drag_preview = FM.floating(drag_layer, Vector2(vp.x - right_w - 12, CTX_TOP + 12), Vector2(right_w, 0), "panel", 18, 15)
		drag_preview.name = "MapOrderPreview"
		drag_preview.custom_minimum_size.x = right_w
		var sites: Array = drag_map["targets"].keys()
		if map3d != null and not sites.is_empty() and not map3d.in_view(sites):
			map3d.focus(m.state.T[sites[0]]["h"])
		_update_map_drag(get_viewport().get_mouse_position(), true)

	drag_ghost = make_card(c, hand_k)
	drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_grab = grab if grab.x >= 0.0 else drag_ghost.size * Vector2(0.5, 0.2)
	drag_layer.add_child(drag_ghost)
	hand.carry(drag_ghost, i, drag_grab)      # the hand moves it: lag, swing and shadow
	if i >= 0 and i < hand.cards.size():
		hand.cards[i].visible = false

func _make_drop_boxes(p: PlayerState, c: String) -> void:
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
		tail.append_array(_price_words(o["price"], o.get("project", false)))
		grid.add_child(_drop_box(o["label"], o["help"] if o["act"].is_valid() else o["why"], " · ".join(tail), o["act"], o["icon"]))
		drop_boxes.back()["deed"] = o
	if opts.is_empty():
		grid.add_child(_drop_box("Can't be played", "Nothing to do with this card right now.", "", Callable()))


func _site_under_card(at: Vector2) -> String:
	if at.y < TOP_H or (drag_preview != null and drag_preview.get_global_rect().has_point(at)):
		return ""
	if map3d != null:
		var hex: Vector2i = map3d.peek_hex(at, false)
		return _tid_at(hex) if hex != Terrain.NO_HEX else ""
	return map2d.territory_at(map2d.to_local(at))


func _update_map_drag(at: Vector2, force := false) -> void:
	var tid := _site_under_card(at)
	var options: Array = drag_map["targets"].get(tid, [])
	if options.is_empty():
		tid = ""
	if drag_ghost != null:
		hand.carry_small(tid != "", at.y + 52.0)
	if tid == drag_map["tid"] and not force:
		return
	drag_map["tid"] = tid
	_draw_map_targets()
	_clear(drag_preview)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	drag_preview.add_child(box)
	if tid == "":
		estates_bar.unpoint(drag_preview)
		_h(box, _card_title(picked), 20)
		var prompt := "No affordable target is available." if drag_map["targets"].is_empty() else "Drop on a highlighted territory."
		if drag_map["targets"].is_empty() and drag_map["kind"] == "caravan":
			prompt = "No known destination can accept the charter. Click the card to see route offers and requirements."
		_line(box, prompt, 15, FM.INK_SOFT)
	else:
		_h(box, _tname(tid), 20)
		if options.size() == 1:
			var option: Dictionary = options[0]
			_line(box, option["title"], 16, FM.INK, "strong")
			box.add_child(_map_order_price(option))
			_line(box, MapOrders.preview(m.rules, tid, drag_map["kind"], option, drag_map["dev"]), 15)
			estates_bar.point(drag_preview, _notes(_play_deeds({"card": picked, "action": "card", "arg": option["arg"]})))
		else:
			estates_bar.unpoint(drag_preview)
			_line(box, "Release here to choose an order.", 15, FM.INK_SOFT)
			for option in options.slice(0, 3):
				var label := FM.wrap(FM.label(option["title"], 14), 0)
				label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				box.add_child(FM.row([label, _map_order_price(option)], 6))
			if options.size() > 3:
				_line(box, "%d more choices" % (options.size() - 3), 13, FM.INK_SOFT)
	drag_preview.reset_size()
	Bits.still(box)


func _map_order_price(option: Dictionary) -> Control:
	var row := FM.row([], 5)
	var has_veil: bool = option["arg"].has("over")
	if not option["price"].is_empty():
		row.add_child(Bits.goods(option["price"], false, 18))
	if has_veil:
		row.add_child(Bits.count("veil", str(m.rules.veil.rite_veil(option["arg"]["over"])), "", FM.VIOLET, 18))
	if option["project"]:
		row.add_child(Bits.count("building", "", "Spare labour funds the project.", FM.INK, 18))
	return row


func _draw_map_targets() -> void:
	var sites: Array = drag_map.get("targets", {}).keys()
	var tid: String = drag_map.get("tid", "")
	if map3d != null:
		map3d.show_sites(sites, drag_map.get("dev", ""), tid, null, not drag_map.is_empty())
	else:
		map2d.site_targets.clear()
		for site in sites:
			map2d.site_targets[site] = true
		map2d.hovered_site = tid
		map2d.queue_redraw()


func _release_map_order(at: Vector2) -> void:
	var p: PlayerState = m.state.players[me]
	var tid := _site_under_card(at)
	var options: Array = drag_map["targets"].get(tid, [])
	if not _foreseeing() or m.state.turn != _drag_turn or not _held_cards(p).has(picked):
		_cancel_drag()
		return
	options = options.filter(func(offer): return m.rules.check_play(p, picked, "card", offer["arg"])["why"] == "")
	if options.is_empty():
		_cancel_drag()
		return
	var card := picked
	var choice := {"tid": tid, "options": options, "kind": drag_map["kind"], "dev": drag_map["dev"]}
	hand.take_back(picked_i, drag_ghost)
	_end_drag()
	if options.size() == 1:
		hand.play_into = at
		_apply_map_order(card, tid, options[0]["arg"])
		hand.play_into = Vector2.INF
	else:
		map_drop = choice
		refresh()


func _apply_map_order(card: String, tid: String, args: Dictionary) -> void:
	if _foreseeing() and m.rules.check_play(m.state.players[me], card, "card", args)["why"] == "":
		sel_region = m.state.T[tid]["h"]
		sel_territory = tid
		_play_card(card, "card", args, true)


func _map_drop_choices(p: PlayerState) -> void:
	var tid: String = map_drop["tid"]
	_h(army_box, _tname(tid), 21)
	_line(army_box, _card_title(picked), 15, FM.INK_SOFT)
	var card := picked
	for option in map_drop["options"]:
		var args: Dictionary = option["arg"]
		var help := MapOrders.preview(m.rules, tid, map_drop["kind"], option, map_drop["dev"])
		var entry := _entry(p, card, option["title"], "card", args, "muster" if map_drop["kind"] == "muster" else "develop", help,
			func(): _apply_map_order(card, tid, args))
		_option_row(army_box, entry, true)
	army_box.add_child(FM.button("Cancel", func():
		_deselect()
		refresh(), "btn", 14))


## The card shrinks over a play box, so that the box can still be read, and the box takes a blue wash.
func _hover_box(box: PanelContainer) -> void:
	if box == drag_over:
		return
	for d in drop_boxes:
		Feel.lit(d["node"], FM.box("panel", 26, 20), 2 if d["node"] == box else (1 if d["act"].is_valid() else 0))
	if drag_over != null:
		estates_bar.unpoint(drag_over)
	drag_over = box
	if box != null:
		Feel.Sfx.play("hover")
		var on: Array = drop_boxes.filter(func(d): return d["node"] == box and d.has("deed") and d["deed"].has("card"))
		if not on.is_empty():
			estates_bar.point(box, _notes(_play_deeds(on[0]["deed"])))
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
	for row in [[FM.title(label, 20), label], [null, help], [FM.title(cost, 16, FM.RED), cost]]:
		if row[1] == "":
			continue
		if row[0] == null:
			v.add_child(IconText.make(help, 14, 188.0, FM.INK_SOFT))
			continue
		var l: Label = row[0]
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
	if not drag_map.is_empty():
		estates_bar.unpoint(drag_preview)
		drag_map = {}
		_draw_map_targets()
		drag_preview = null
	if drag_layer != null:
		drag_layer.queue_free()
		ctx_panel.visible = true
	drag_layer = null
	drag_ghost = null
	drag_over = null
	drop_boxes.clear()

func _input(ev: InputEvent) -> void:
	if (online != null and online.blocks()) or (game_menu != null and game_menu.is_open()):
		return
	if confirm_box != null:          # only its own buttons, or Escape to go back
		if ev is InputEventKey and ev.pressed and not ev.echo:
			get_viewport().set_input_as_handled()
			if ev.keycode == KEY_ESCAPE:
				_close_confirm()
		return
	if drag_layer == null:
		if choices.input(ev):
			get_viewport().set_input_as_handled()
			return
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_V, KEY_Y] and bird_btn != null and menu == "" \
				and overlay == null and develop_pop.sheet == null and not (get_viewport().gui_get_focus_owner() is LineEdit):
			get_viewport().set_input_as_handled()
			var flip: Button = bird_btn if ev.physical_keycode == KEY_V else yield_btn
			flip.button_pressed = not flip.button_pressed
			return
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_ENTER, KEY_KP_ENTER] and not march_pin.is_empty() \
				and menu == "" and overlay == null and (handover == null or not handover.visible):
			get_viewport().set_input_as_handled()
			_confirm_pin()
			return
		if Expand.active(self) and ((ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT) \
				or (ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE)):
			if picked.begins_with("R:"):       # back to the card's actions; a court card is put down
				card_group = ""
				settle_picks = []
			else:
				_deselect()
			get_viewport().set_input_as_handled()
			refresh()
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
			# nothing left to put away: the game menu
			if picked == "" and card_group == "" and sel_region == "" and sel_territory == "" and sel_army.is_empty() and sel_fleet.is_empty():
				if not ev.echo and game_menu != null:
					get_viewport().set_input_as_handled()
					game_menu.open()
				return
			_deselect()
			refresh()
		return
	if not drag_map.is_empty():
		if ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_update_map_drag(ev.position)
			get_viewport().set_input_as_handled()
			return
		if ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_release_map_order(ev.position)
			get_viewport().set_input_as_handled()
			return
		if map3d != null and ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			map3d._gui_input(ev)
			get_viewport().set_input_as_handled()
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
	ctx_panel.visible = true
	ctx_top.visible = true
	army_tabs.clear()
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
		if not m.rules.has_v65_rules():
			_homestead_row(p)
		_region_view(sel_region)
	else:
		ctx_panel.visible = false
	terr_pop.refresh(p)
	muster_pop.refresh(p)
	develop_pop.refresh(p)

## The corner piles and the Energy seal; and the spread-out pile, rebuilt only when what it shows has changed.
func _refresh_piles(p: PlayerState) -> void:
	draw_btn.queue_redraw()
	discard_btn.queue_redraw()
	if energy_seal != null:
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
## People, room and likely arrivals in each of p's own territories in that region, for the map.
func _people_shown(p: PlayerState, region: String) -> Dictionary:
	var ppl = m.rules.ppl
	var coming: Array = ppl.forecast(p)["arrive"]
	var out := {}
	for tid in m.rules.territories_of(p.pid):
		if m.state.T[tid]["h"] != region:
			continue
		out[tid] = [ppl.count(tid), ppl.capacity(tid), coming.count(tid)]
	return out


func _refresh_yields() -> void:
	if map3d == null or map3d.yields == null:
		return
	if map3d.yields.on:
		_forecast = m.rules.ppl.forecast(m.state.players[me])
	map3d.yields.forget()


func _refresh_map(p: PlayerState) -> void:
	_refresh_yields()
	var targets := {}
	var site_targets := {}
	var seas := {}
	if not picking.is_empty():
		for tid in m.state.T:
			if (map2d or picking["tids"].is_empty()) and picking["allowed"].call(tid):
				targets[m.state.T[tid]["h"]] = true
				site_targets[tid] = true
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
		if map2d.campaign:
			map2d.show_fog(me, fog_on and not m.state.over)
			map2d.site_marks.clear()
			for tid: String in m.rules.territories_of(me):
				map2d.site_marks[tid] = LandMarks.site_marks(m.rules, me, tid)
			map2d.site_targets = site_targets
			map2d.selected_site = map_drop.get("tid", sel_territory)
		map2d.targets = targets
		map2d.attack_targets = {}
		map2d.sea_targets = seas
		map2d.selected = lit
		map2d.selected_sea = sel_fleet.get("sea", "")
		if not drag_map.is_empty():
			_draw_map_targets()
		else:
			map2d.queue_redraw()
	if map3d:
		var want_viewer := me if fog_on and not m.state.over else -1
		if _shown_state != m.state or _shown_turn != m.state.turn or map3d.viewer != want_viewer:
			map3d.viewer = want_viewer
			map3d.show_state(m.state, lit)
			_shown_state = m.state
			_shown_turn = m.state.turn
		map3d.hover_hexes = not march_field.is_empty() or not picking.is_empty() or Expand.active(self) or ActView.active(self)
		_show_sites()
		_refresh_settle_marks(p)
		map3d.choose_territory(map_drop.get("tid", sel_territory if _lit_region() != "" else ""))
		map3d.light_region("", _shown_region())
		map3d.show_people(_people_shown(p, _shown_region()))
		map3d.show_range(march_field.get("range", {}))      # before highlight, which paints it
		map3d.highlight(targets, {}, seas, lit)

## The tiles over the places on offer; the pointed-at one is filled in.
func _show_sites() -> void:
	if not drag_map.is_empty():
		_draw_map_targets()
		return
	if picking.is_empty() and ActView.active(self) and not Expand.active(self):
		map3d.show_sites(ActView.sites(self), "")
		return
	if picking.is_empty() and Expand.active(self):
		var aims := Expand.aims(self)
		map3d.show_sites(aims, "", settle_lit if aims.has(settle_lit) else "", settle_picks)
		return
	if picking.is_empty():
		map3d.show_sites([])
		return
	var tid := _tid_at(map3d._hover_hex)
	map3d.show_sites(picking["tids"], picking["dev"], tid if picking["tids"].has(tid) else "")

## A free territory pointed at, on the map or in the panel, while settling.
func _settle_point(tid: String) -> void:
	if tid == settle_lit:
		return
	settle_lit = tid
	Expand.light(self, army_box)
	if map3d != null:
		_show_sites()

## The free land must be on the screen to be chosen there.
func _show_aims() -> void:
	if map3d == null or not Expand.active(self):
		return
	var aims := Expand.aims(self)
	if not aims.is_empty() and not map3d.in_view(aims):
		map3d.focus(m.state.T[aims[0]]["h"])

## Homesteaders' next goals and the marked land, and the picks while settling.
func _refresh_settle_marks(p: PlayerState) -> void:
	if settle_marks == null:
		return
	var out := {}
	if _my_turn() and not m.state.over:
		var add := func(tid: String) -> Dictionary:
			if not out.has(tid):
				out[tid] = {"wagon": 0, "flag": false, "pick": 0, "rivals": []}
			return out[tid]
		for tid in m.rules.settle.parties(p)["tids"]:
			add.call(tid)["wagon"] += 1
		if p.homestead != "" and m.rules.settle.frontier(p).has(p.homestead):
			add.call(p.homestead)["flag"] = true
		if Expand.active(self):
			for tid in Expand.aims(self):
				for o in Expand.rivals(self, tid):
					var crest: Texture2D = ArtMap.crest(m.state.players[o].civ)
					add.call(tid)["rivals"].append(crest if crest != null else FM.icon("nations"))
			for i in settle_picks.size():
				add.call(settle_picks[i])["pick"] = i + 1
	settle_marks.show_marks(out)

func _tid_at(k: Vector2i) -> String:
	var i: int = map3d.mh.index.get(k, -1) if map3d.mh != null else -1
	return map3d.mh.tid[i] if i >= 0 else ""

## What a click would choose is lit at once: the region under the pointer, or, in the region already chosen, the
## territory. Over the interface the sidebar says what is.
func _light_under(tid: String) -> void:
	var inside: bool = tid != "" and m.state.T[tid]["h"] == _lit_region()
	var now := [tid, inside, _lit_region()]
	if now != _lit:
		_lit = now
		map3d.show_territory(tid if inside else "")
		map3d.light_region("" if tid == "" or inside else m.state.T[tid]["h"], _shown_region())

## The region chosen on the map, "" while an army, a fleet or a place is being dealt with.
func _lit_region() -> String:
	return sel_region if sel_army.is_empty() and sel_fleet.is_empty() and picking.is_empty() else ""

## The region washed white and shown with its people: a picked region card's, else the one chosen on the map.
func _shown_region() -> String:
	return picked.substr(2) if picked.begins_with("R:") else _lit_region()

## A click on land or sea this nation has never seen.
func _unexplored(hit: Vector2i) -> bool:
	return map3d != null and map3d.mh != null and map3d.viewer >= 0 and hit != Terrain.NO_HEX and map3d.sight(hit) == 0

func _on_region(n: String, flat_site := "") -> void:
	var hit := _click_hex
	_click_hex = Terrain.NO_HEX
	# what is under the pointer: an army piece of yours, or ground
	var mine: Dictionary = {}
	var piece := false
	var territory := flat_site
	if map3d and map3d.mh != null:
		if m.rules.has_v65_rules() and hit != Terrain.NO_HEX:
			territory = _tid_at(hit)
		else:
			var i: int = map3d.mh.index_at(map3d._last_hit)
			if i >= 0:
				territory = map3d.mh.tid[i]
	if plans_pop.peeking():      # only looking; a place on offer takes the plan there
		plans_pop.map_pick(_tid_at(hit) if hit != Terrain.NO_HEX else territory)
		return
	if not map_drop.is_empty():
		return
	if not picking.is_empty():
		if hit != Terrain.NO_HEX:      # the tile that was clicked, not the bent ground under it
			territory = _tid_at(hit)
		_picked_territory(n, territory)
		return
	if Expand.active(self):      # a click on free land picks it; anywhere else leaves the picks as they are
		var at := _tid_at(hit) if hit != Terrain.NO_HEX else territory
		if at != "":
			Expand.toggle(self, at)
		refresh()
		return
	if ActView.map_click(self, n, _tid_at(hit) if hit != Terrain.NO_HEX else territory):
		return
	if map3d and map3d.mh != null:
		var under := _piece_at(hit)
		if not under.is_empty():
			mine = under
			piece = true
	else:
		for a in m.rules.war.armies_of(me):
			if a["reg"] == n and (flat_site == "" or a.get("ter", "") == flat_site):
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
	var inside: bool = n == _lit_region()      # the first click takes the region, the next one a territory in it
	_deselect()
	if not piece and _unexplored(hit):      # fog hides what a click would choose
		refresh()
		return
	if piece:        # a wide army's hexes may lie outside its own region
		n = mine["reg"]
		territory = mine.get("ter", territory)
	sel_region = n
	# Campaign opens the site directly. Classic uses a second click inside most regions.
	sel_territory = territory if m.rules.has_v65_rules() or inside or piece or _frontier_has(territory) else ""
	sel_army = mine if piece else {}
	refresh()

func _frontier_has(tid: String) -> bool:
	return not m.rules.has_v65_rules() and tid != "" and _my_turn() and m.rules.settle.frontier(m.state.players[me]).has(tid)

## On free land beside ours: send the homesteaders there first, or take the mark back.
func _homestead_row(p: PlayerState) -> void:
	if not _frontier_has(sel_territory):
		return
	var tid := sel_territory
	var marked: bool = p.homestead == tid
	var b := Bits.act("settlers", "Homesteaders first", func():
		send({"type": "homestead", "tid": "" if marked else tid})
		refresh(), {"chosen": marked, "price": {"Grain": int(m.rules.q["homestead"]["grain"])}, "width": 150.0,
			"tip": "Homesteaders here first\nSpare Grain sends them to free land beside yours, at Upkeep." + ("\nClick to take the mark back." if marked else "")})
	b.name = "Homestead"
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if marked:
		Bits.marked(b, "pin", "", 20)
	army_box.add_child(b)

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
	var top: Vector2 = map3d.cam.unproject_position(node.global_position + Vector3(0, 0.2, 0))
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
	if _march_route()["path"].is_empty() or _march_idle():
		return
	var foes := str(_provoked())
	if App.settings.get("confirm_choices", true) and not _provoked().is_empty() and march_pin.get("asked", "") != foes:
		march_pin["asked"] = foes       # the first press only shows what it costs
		refresh()
		return
	var cmd := _pin_cmd()
	march_pin = {}
	_cover_note = ""
	march_hover = Terrain.NO_HEX
	send(cmd)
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

## Would ending a move on this territory start a war? [its holder] or [].
func _wronged(tid: String) -> Array:
	var war = m.rules.war
	var h: Variant = m.rules.ter.holder(tid)
	if h == null or (m.rules.veil != null and m.rules.veil.is_rift(tid)):
		return []
	if h is String:
		return [] if war.hostile(me, h) else [h]
	return [] if war.passes(me, h) or war.hostile(me, h) or war.shut_out(me, h) else [h]

## Those the pinned march would make Hostile with us: it ends on their land, or on their army.
func _provoked() -> Array:
	var out: Array = []
	if march_pin.is_empty() or sel_army.is_empty() or m.state.mhex == null or march_field.is_empty() or march_pin["hex"] == march_field["from"]:
		return out
	var war = m.rules.war
	var mh: MiniHex = m.state.mhex
	out = _wronged(mh.tid[mh.index[march_pin["hex"]]])
	var sight: PackedByteArray = war.sight(me)
	for b in m.state.armies:
		var q: int = b["owner"]
		if q == me or q < 0 or out.any(func(x): return x is int and x == q) or b["units"].is_empty() or war.hostile(me, q) or war.shut_out(me, q):
			continue
		if m.rules.ter.army_seen(me, sight, b) and mh.footprint(b).any(func(k): return march_pin["cover"].has(k)):
			out.append(q)
	return out

## What starting on q would cost, as one strip: reputation, the regions that mind, the treaties broken. An old
## kingdom asks none of these: its crest and the swords.
func _cost_strip(q: Variant) -> Control:
	var row := FM.row([], 8)
	var said: Array = []
	if q is String:
		row.add_child(FM.icon_rect("kingdom", 28))
		row.add_child(FM.icon_rect("war", 26))
		said.append("This makes us Hostile with %s." % Names.kingdom(q))
	else:
		var cost: Dictionary = m.rules.dip.attack_cost(me, q)
		row.add_child(FM.figure(_emblem(m.state.players[q].civ), Vector2(28, 30)))
		row.add_child(FM.icon_rect("war", 26))
		said.append("This makes us Hostile with %s." % m.state.players[q].civ)
		var rep := int(cost["reputation"])
		row.add_child(Bits.count("reputation", str(rep), "", FM.RED if rep < 0 else FM.GREEN, 22))
		said.append("Reputation %d." % rep if rep < 0 else "No reputation lost.")
		var regions: Array = cost["regions"]
		if not regions.is_empty():
			row.add_child(FM.row([Bits.morale(1, "", 22), Bits.figure_text("−1 ×%d" % regions.size(), 15, FM.RED)], 3))
			said.append("−1 morale in %s: they are tied to them." % ", ".join(regions.map(func(n): return nice(n))))
		for t in cost["breaks"]:
			row.add_child(FM.row([FM.icon_rect("broken", 22), Bits.figure_text(t["kind"], 14, FM.RED)], 3))
			said.append("Breaks our %s." % t["kind"])
		if cost["cause"] != "":
			row.add_child(FM.row([FM.icon_rect("offer", 20), Bits.figure_text("cause", 14, FM.GREEN.darkened(0.2))], 3))
			said.append("We have cause: %s." % cost["cause"])
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var tile := Bits.tile(row)
	tile.name = "Cost"
	return Bits.still(tile, ChoiceBox.wrapped("\n".join(said)))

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
	plate_points.text = "%s/%s" % [_num(takes), _num(full)]
	var most := MiniHex.cover_max(a)
	var wide: bool = _hex_march() and most > 1
	var thin: bool = wide and m.rules.ter.thin(a, shown["n"])
	plate_cover.visible = wide
	plate_cover_n.text = "%d/%d" % [shown["n"], most]
	plate_cover_n.add_theme_color_override("font_color", FM.RED if thin else FM.INK)
	plate_cover.tooltip_text = "Covers %d of %d hexes%s" % [shown["n"], most, "\nThin: −1 in battle." if thin else ""]
	plate_hint.text = _cover_note if not march_pin.is_empty() else ""
	plate_hint.visible = plate_hint.text != ""
	var help := "Shaded: how far it can go\nClick a hex there, then click it again to order the march." if _hex_march() else "Click a region, then confirm."
	if not march_pin.is_empty() and most > 1:
		help += " Click hexes to add or drop them from its front."
	march_plate.tooltip_text = ChoiceBox.wrapped(help)
	_fill_fight()
	plate_btn.visible = not march_pin.is_empty()
	plate_btn.text = _march_word()
	plate_btn.disabled = _march_idle()

## An edge of battle -> the icon on its chip.
const EDGE_ICONS := {"Two sides": "front", "Enveloped": "front", "Home ground": "house", "Holding": "hold", "Higher ground": "up",
	"Forest or hills": "place:Forest", "Walls": "walls", "Entrenched": "dig", "Stalwart": "honours", "Caught on the march": "move",
	"Cards": "card", "Hungry": "hungry", "Landing": "voyage", "Balloons": "sight"}

## The fight in the floating box: the odds as one bar, each edge as a chip, what starting it costs, storming.
func _fill_fight() -> void:
	var odds := _odds()
	var foes: Array = _provoked()
	var walled := _walled()
	var sig := str([odds, foes, walled, march_pin.get("storm", false)])
	if sig == _fight_sig:
		return
	_fight_sig = sig
	_clear(plate_fight)
	if not odds.is_empty():
		var chance := float(odds["chance"])
		var bar := Bits.odds(chance, 1.0 - chance, 0.0, Vector2(220, 20))
		bar.name = "Odds"
		bar.tooltip_text = "Odds of winning %d%%\nStrength %s against %s." % [roundi(chance * 100.0), _num(odds["att"]), _num(odds["def"])]
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		plate_fight.add_child(bar)
		var edges := HFlowContainer.new()
		edges.name = "Edges"
		edges.alignment = FlowContainer.ALIGNMENT_CENTER
		edges.custom_minimum_size.x = 220
		for why in odds["why"]:
			var n := int(why[1])
			var icon: String = EDGE_ICONS.get(why[0], "edge")
			var pic: Control = FM.figure(FM.place(icon.trim_prefix("place:")), Vector2(20, 20)) if icon.begins_with("place:") else FM.icon_rect(icon, 20)
			edges.add_child(Bits.chip([pic, Bits.figure_text("%+d" % n, 14, FM.GREEN.darkened(0.2) if n > 0 else FM.RED)],
				"%s\n%+d edge %s." % [why[0], n, "for us" if n > 0 else "against us"]))
		if edges.get_child_count() > 0:
			plate_fight.add_child(edges)
		else:
			edges.free()
	for q in foes:
		plate_fight.add_child(_cost_strip(q))
	if walled:
		var on: bool = march_pin.get("storm", false)
		var storm := Bits.act("storm", "", func():
			march_pin["storm"] = not march_pin.get("storm", false)
			refresh(), {"px": 26, "width": 42.0, "chosen": on,
			"tip": "Storm the walls%s\nAssault at once, at a cost, instead of laying siege." % (" (chosen)" if on else "")})
		storm.name = "Storm"
		storm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		plate_fight.add_child(storm)

## What the confirm button says.
func _march_word() -> String:
	if not march_pin.is_empty() and march_pin.get("asked", "") == str(_provoked()) and not _provoked().is_empty():
		return "Sure? Attack"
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
	plate_cover_n = FM.label("", 14, FM.INK, "strong")
	plate_cover = FM.row([FM.icon_rect("s_width", 18), plate_cover_n], 3)
	plate_cover.name = "Cover"
	plate_cover.mouse_filter = Control.MOUSE_FILTER_PASS
	for c in plate_cover.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(plate_cover)
	plate_hint = FM.italic("", 13, FM.RED)
	plate_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(plate_hint)
	plate_fight = VBoxContainer.new()
	plate_fight.add_theme_constant_override("separation", 4)
	v.add_child(plate_fight)
	_fight_sig = ""
	plate_btn = FM.button("March", _confirm_pin, "btn_red", 16)
	plate_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate_btn.focus_mode = Control.FOCUS_NONE
	foresee(plate_btn, func(): return [] if march_pin.is_empty() or sel_army.is_empty() else _cmd_deeds(_pin_cmd()))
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
	var vp := get_viewport_rect().size
	var room := Rect2(8, 140, vp.x - 16, vp.y - 140 - FMHand.PEEK * hand_k - 8)     # above the cards
	if ctx_panel.visible:
		room.size.x = ctx_panel.position.x - 16
	var under := (at + Vector2(-sz.x * 0.5, 14)).clamp(room.position, (room.end - sz).max(room.position))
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
	var hit := _click_hex
	_click_hex = Terrain.NO_HEX
	if not picking.is_empty():
		return
	if not sel_fleet.is_empty() and sel_fleet["owner"] == me and _my_turn() and _can_sail(sel_fleet, sz):
		send({"type": "sail", "fleet": sel_fleet["id"], "to": sz})
		refresh()
		return
	if _unexplored(hit):
		_deselect()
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

## The panel's cards are smaller on a low screen.
func _tight() -> int:
	return 2 if get_viewport_rect().size.y < 800.0 else 1

## One row of square orders over the card: everything on one screen.
func _army_view(p: PlayerState, a: Dictionary) -> void:
	var own: bool = a["owner"] == me
	var card: Control = UnitCard.army(m.rules, a, own, _army_name(a), _tight())
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if own and _my_turn():
		_army_row(a)
		if map3d == null:       # no floating box on the flat map
			for q in _provoked():
				army_box.add_child(_cost_strip(q))
			if not march_pin.is_empty():
				var go := FM.button(_march_word(), _confirm_pin, "btn_red", 18)
				go.disabled = _march_idle()
				army_box.add_child(go)
	army_box.add_child(card)
	var inside: Control = card.get_child(0)
	var where := FM.label(nice(a["reg"]), 13, FM.INK_SOFT, "italic")
	where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	where.clip_text = true
	if own:
		var row := _supply_row(a)
		row.add_child(where)
		inside.add_child(row)
		var name_row: Control = inside.find_child("NameRow", true, false)
		if name_row != null and _my_turn():
			_rename_pen(a, name_row)
	else:
		inside.add_child(where)

func _army_row(a: Dictionary) -> void:
	var order: Dictionary = a.get("order", {})
	var kind: String = order.get("kind", "")
	var row := HFlowContainer.new()
	row.name = "Orders"
	row.add_theme_constant_override("h_separation", 3)
	row.add_theme_constant_override("v_separation", 3)
	army_box.add_child(row)
	for o in _army_orders(a):
		var cmd: Dictionary = o[1]
		var chosen: bool = kind == cmd["type"] and order.get("id", "") == cmd.get("id", order.get("id", ""))
		var b := _square(o[3], o[0], "%s\n%s" % [o[0], o[2]], chosen, func():
			march_pin = {}
			send(cmd)
			refresh(), o[4] if o.size() > 4 else "")
		if cmd["type"] == "claim":
			_claim_price_on(b, a)
		foresee_cmd(b, cmd)
		row.add_child(b)
	var others: Array = m.rules.war.armies_of(me)
	if others.size() > 1:
		var next: Dictionary = others[(others.find(a) + 1) % others.size()]
		var go := FM.button("›", _go_to_army.bind(next), "btn", 22)
		go.name = "Next army"
		go.tooltip_text = "Next army"
		go.custom_minimum_size = Vector2(SQUARE, SQUARE)
		row.add_child(go)

const SQUARE := 46.0

## An order as a square with its icon; the words are its tooltip.
func _square(icon: String, id: String, tip: String, chosen: bool, run: Callable, why := "") -> Button:
	var b := Bits.act(icon, "", run, {"tip": tip, "px": 28, "width": SQUARE, "chosen": chosen, "why": why})
	b.name = id
	b.custom_minimum_size = Vector2(SQUARE, SQUARE)
	return b

## A small pen beside the general's name; it, or a double click on the name, turns the name into a field.
func _rename_pen(a: Dictionary, line: Control) -> void:
	var name_l: Label = line.get_node("GeneralLabel")
	var pen := FM.button("", func(): pass, "btn", 12)
	pen.name = "Rename"
	pen.tooltip_text = "Rename\nGive the general another name."
	pen.custom_minimum_size = Vector2(26, 24)
	var quill := Quill.new()
	quill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pen.add_child(quill)
	line.add_child(pen)
	var edit := func():
		var f := LineEdit.new()
		f.name = "GeneralName"
		f.max_length = War.NAME_MOST
		f.text = a["general"].get("name", "")
		f.custom_minimum_size.x = 180
		line.add_child(f)
		name_l.hide()
		pen.hide()
		f.grab_focus()
		f.select_all()
		f.text_submitted.connect(func(text):
			send({"type": "rename", "army": a["id"], "name": text})
			refresh())
	pen.pressed.connect(edit)
	name_l.mouse_filter = Control.MOUSE_FILTER_STOP
	name_l.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
			edit.call())

## A steel pen, inked.
class Quill extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var tip := c + Vector2(-7, 7)
		var pts := PackedVector2Array([tip, c + Vector2(-4, 0), c + Vector2(5, -8), c + Vector2(8, -5), c + Vector2(0, 4)])
		draw_colored_polygon(pts, FM.STRAW)
		pts.append(pts[0])
		draw_polyline(pts, FM.INK, 1.2, true)
		draw_line(tip, c + Vector2(1, -1), FM.INK, 1.0, true)

## How far the army is from what feeds it, what that costs a round, and the home edge.
func _supply_row(a: Dictionary) -> Control:
	var war = m.rules.war
	var d: Dictionary = war.supply(a)
	var far := int(War.num("supply_far"))
	var n: int = d["distance"]
	var tip := "Supply: %s%d territor%s from home (our land, rail, open borders, or land occupied a full round)." % ["" if n < far else "at least ", n, "y" if n == 1 else "ies"]
	tip += "\n%d to %d costs +%d Gold a round; %d or more +%d Gold and −%d morale." % [int(War.num("supply_near")), far - 1,
		int(War.num("supply_near_gold")), far, int(War.num("supply_far_gold")), int(War.num("supply_far_morale"))]
	var row := FM.row([Bits.supply(n, d["gold"], tip, d["morale"])], 12)
	row.name = "Supply"
	if war.home_ground(a["owner"], a["ter"]):
		row.add_child(Bits.count("edge", "+1", "Home ground: our army fights +1 better in our own land.", FM.GREEN.darkened(0.25), 20))
	return row

## On the Claim button: the war score it takes, a pip each, filled as far as we have it.
func _claim_price_on(b: Button, a: Dictionary) -> void:
	var owner: Variant = m.rules.ter.holder(a["ter"])
	var price: int = m.rules.war.claim_price(a["ter"])
	var have: int = m.rules.dip.war_score(me, owner)
	var pips := Price.new()
	pips.name = "Price"
	pips.have = mini(have, price)
	pips.price = price
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pips.offset_top = -10.0
	b.add_child(pips)
	var v: Control = b.get_child(0)
	v.offset_bottom = -12.0

class Price extends Control:
	var have := 0
	var price := 3

	func _draw() -> void:
		var step := minf(8.0, (size.x - 6.0) / price)
		var x := (size.x - step * (price - 1)) * 0.5
		for i in price:
			var at := Vector2(x + i * step, size.y * 0.5 - 1.0)
			draw_circle(at, step * 0.38, FM.RED if i < have else FM.PAPER)
			draw_arc(at, step * 0.38, 0.0, TAU, 12, FM.INK, 1.0, true)

## The orders where an army stands: [label, command, tooltip, icon, why it is shut].
func _army_orders(a: Dictionary) -> Array:
	var id: int = a["id"]
	var out: Array = [["Hold", {"type": "hold", "army": id}, "Stay put and stand ready. Calls off a march.", "hold"],
		["Entrench", {"type": "entrench", "army": id}, "Stay put and dig in: a better defence each round.", "dig"]]
	var holder: Variant = m.rules.ter.holder(a["ter"])
	var nation: bool = holder is int and holder != me
	if nation and m.state.occ.get(a["ter"], -1) == me:
		var price: int = m.rules.war.claim_price(a["ter"])
		out.append(["Claim", {"type": "claim", "army": id}, "Claim %s instead of moving, for %d war score (we have %d). It is ours at the next Upkeep if the army still stands there, and takes a Disorder." % [
			_tname(a["ter"]), price, m.rules.dip.war_score(me, holder)], "land", m.rules.war.claim_check(m.state.players[me], a)])
	if m.rules.war.may_raze(a):
		var built: Array = m.rules.dev.built(a["ter"])
		var share := "Wreck it and carry off a share." + (" +1 war score, −1 reputation." if nation else "")
		if built.size() < 2:
			out.append(["Raze", {"type": "raze", "army": id}, share, "raze"])
		else:
			for d in built:
				out.append(["Raze %s" % d["id"], {"type": "raze", "army": id, "id": d["id"]}, share, "raze"])
	if m.rules.war.may_burn(a):
		out.append(["Burn the land", {"type": "burn", "army": id}, "2 people are lost, the army loots 2 Grain and gains 1 war score%s." % (", at 1 reputation" if nation else ""), "burn"])
	return out

func _fleet_panel(p: PlayerState, f: Dictionary) -> void:
	var own: bool = f["owner"] == me
	var card: Control = UnitCard.fleet(m.rules, f, own, _tight())
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if own and _my_turn():
		var order: Dictionary = f.get("order", {})
		var row := HFlowContainer.new()
		row.name = "Orders"
		row.add_theme_constant_override("h_separation", 3)
		army_box.add_child(row)
		for o in [["patrol", "Patrol", "Guard the sea it lies in."], ["escort", "Escort", "Protect your trade through these waters."],
				["raid", "Raid", "Prey on the trade of others."]]:
			row.add_child(_square(o[0], o[1], "%s\n%s\nClick a lit sea on the map to sail there." % [o[1], o[2]], f.get("mission", "") == o[0], func():
				send({"type": "mission", "fleet": f["id"], "mission": o[0]})
				refresh()))
		for a in m.rules.war.armies_of(me):
			var coasts := _landings(f, a)
			if coasts.is_empty():
				continue
			var who := _army_name(a)
			var going: bool = a.get("order", {}).get("kind", "") == "embark"
			var b := _square("embark", "Embark " + who, "Embark %s\nChoose the coast where it goes ashore." % who, going, func():
				pick_place("Choose where %s goes ashore" % who, func(t): return coasts.has(t), func(t): _embark(a["id"], f["id"], t)))
			var tag := FM.label(who.get_slice(".", 0), 11, FM.INK, "strong")
			tag.position = Vector2(4, 1)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(tag)
			row.add_child(b)
	army_box.add_child(card)

## Send an army ashore from a fleet; if that starts a war, the cost is shown and asked about first.
func _embark(army: int, fleet: int, tid: String) -> void:
	var cmd := {"type": "embark", "army": army, "fleet": fleet, "to": tid}
	var foes := _wronged(tid)
	if foes.is_empty() or not App.settings.get("confirm_choices", true):
		send(cmd)
		return
	_close_confirm()
	_confirm_seat = me
	confirm_box = Control.new()
	confirm_box.name = "Landing"
	confirm_box.z_index = 210
	confirm_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(confirm_box)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	confirm_box.add_child(dim)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel", 26, 24))
	confirm_box.add_child(pc)
	Feel.popup(confirm_box, pc, "seal")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	_centred(v, FM.title(nice(m.state.T[tid]["h"]), 22), 320)
	for q in foes:
		v.add_child(_cost_strip(q))
	var back := FM.button("Go back", _close_confirm, "btn", 17)
	var go := FM.button("Land", func():
		_close_confirm()
		send(cmd)
		refresh(), "btn_red", 17)
	var row := FM.row([back, go], 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	pc.resized.connect(func(): pc.position = ((get_viewport_rect().size - pc.size) / 2.0).round())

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
		map3d.keys_on = menu == "" and not (game_menu != null and game_menu.is_open())    # the map reads the movement keys itself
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
	var v65_titles := {"Goods": "Production and trade", "Score": "National standing", "Log": "Campaign journal"}
	menu_title.text = v65_titles.get(menu, POPUPS[menu][0]) if m.rules.has_v65_rules() else POPUPS[menu][0]
	match menu:
		"Units": _refresh_units(menu_body, p, across)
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
		var none := FM.wrap(FM.italic("Raise a unit with a Regimental Commission or an Emergency Levy." if m.rules.has_v65_rules() else "No armies in the field. Play a region card and choose “Muster” to raise a unit there.", 17), 0)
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
	if headed:       # its header holds the close button
		ctx_top.visible = false
		army_tabs.fill(rn)
	if m.rules.has_v65_rules():
		Region.campaign_view(self, army_box, rn)
	else:
		Region.view(self, army_box, rn, headed)

## Why a button that asks the host is shut for now, or "".
func host_busy(kinds: Array) -> String:
	if online != null and kinds.any(func(k): return App.net.client.is_waiting(k)):
		return "Waiting for the host"
	return ""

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
	ps.sort_custom(func(a, b): return [a.vp, a.reputation] > [b.vp, b.reputation])
	var won: PlayerState = m.state.players[int(m.state.stats.get("winner", ps[0].pid))]
	var winners: Array = m.state.stats.get("winners", [won.pid])
	var winner_names := " & ".join(winners.map(func(pid): return m.state.players[pid].civ))
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 28)
	v.add_child(top)
	var k := 1.0 if vp.y >= 850 else 0.72
	if winners.size() == 1 and ArtMap.crest(won.civ) != null:
		top.add_child(FM.crested(ArtMap.crest(won.civ), Vector2(170, 180) * k, won.color))
	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	for l in [FM.italic("Shared victory" if winners.size() > 1 else "The age closes. It belongs to", 18),
		FM.title(winner_names.to_upper(), int((29 if winners.size() > 1 else 46) * k)),
		FM.italic("%d points%s" % [won.vp, "  ·  your nation" if me in winners else ""], 18, FM.INK)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(l)
	top.add_child(tv)
	if winners.size() == 1 and ArtMap.leader(won.civ) != null:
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

# ================================================================== draft, choices and the hot-seat hand-over
func _overlay_base() -> VBoxContainer:
	if overlay != null:
		overlay.queue_free()
	var made := _sheet("choice")
	overlay = made[0]
	return made[1]

## A popup over a dimmed screen: [the layer, what to fill].
func _sheet(key: String) -> Array:
	var layer := Control.new()
	layer.z_index = 200
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = FM.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel", 26, 30))
	layer.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	pc.add_child(v)
	pc.resized.connect(func(): pc.position = (get_viewport_rect().size - pc.size) / 2.0)
	Feel.popup(layer, pc, key)
	return [layer, v]

# ================================================================== choices
func _show_choice(p: PlayerState) -> void:
	# a choice that comes while a card is being dragged waits for the drop
	if online != null and drag_layer != null and overlay == null:
		return
	# a site being chosen on the map for a choice: its window waits, unless the choice has changed meanwhile
	if picking.has("choice"):
		if p.pending.is_empty() or str(p.pending[0]) != picking["choice"]:
			picking = {}
		else:
			if overlay != null:
				overlay.queue_free()
				overlay = null
			_choice_sig = ""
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
		_:
			choices.build(v, p, ch)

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
