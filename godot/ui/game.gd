## The game screen, in the field-manual style: resource bar, map plate, army panel, card hand.
## Every action goes through App.submit(), so the same screen works for hot-seat and online play.
extends Control

const RIGHT_W := 460
const HAND_H := 300
const BAR_H := 62
const ACT_W := 300
const TITLE_W := 330
const ACT_H := 250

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
var army_panel: PanelContainer
var tabs_panel: PanelContainer
var act_box: VBoxContainer
var seal_btn: Button
var hint: Label
var tabs: TabContainer
var panes := {}
var picked := ""
var picked_i := -1
var pending_plays: Array = []    # plays waiting for a map click (expand, voyage)
var sel_region := ""
var sel_army := {}
var sel_fleet := {}
var overlay: Control             # draft / choices
var handover: Control            # hot-seat: pass the device
var fog_on := true
var army_open := true
var _shown_state: GameState
var _shown_turn := -1
var _last_planner := -2
var _plan_clock := 0.0
var _choice_sig := ""


func _ready() -> void:
	theme = FM.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	m = App.match_
	FM.paper_bg(self)
	var vp := get_viewport_rect().size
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
	else:
		map2d = MapView.new()
		map2d.state = m.state
		map2d.hex_size = min((vp.x - 20) / (1.7320508 * (m.state.W + 0.5)), (vp.y - 20) / (1.5 * m.state.H + 0.5))
		map2d.region_clicked.connect(_on_region)
		map2d.sea_clicked.connect(_on_sea)
		add_child(map2d)
	# ---- top left: the title plate
	var tp := FM.floating(self, Vector2(12, 10), Vector2(TITLE_W, 96), "panel", 22, 10)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 8)
	tp.add_child(th)
	leader_rect = FM.figure(null, Vector2(58, 70))
	th.add_child(leader_rect)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -6)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(tv)
	crest_rect = FM.figure(null, Vector2(56, 64))
	th.add_child(crest_rect)
	tv.add_child(FM.title("Twilight of the Old World", 17))
	round_lbl = FM.italic("", 15, FM.INK)
	round_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(round_lbl)
	# ---- top: the resource bar (slate plaque + inked parchment bar)
	var bar_w := vp.x - TITLE_W - 24 - RIGHT_W - 24
	var bar := FM.floating(self, Vector2(TITLE_W + 24, 12), Vector2(bar_w, BAR_H), "bar", 30, 6)
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 0)
	bar.add_child(bar_row)
	var plq := PanelContainer.new()
	plq.add_theme_stylebox_override("panel", FM.box("plaque_slate", 22, 10))
	plq.custom_minimum_size = Vector2(112, 46)
	var plbl := FM.title("Resources", 16, FM.LIGHT)
	plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plq.add_child(plbl)
	bar_row.add_child(plq)
	res_box = HBoxContainer.new()
	res_box.add_theme_constant_override("separation", 0)
	res_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_row.add_child(res_box)
	# ---- top right: phase, clock and view toggles
	var sp := FM.floating(self, Vector2(vp.x - RIGHT_W - 12, 10), Vector2(RIGHT_W, 74), "panel", 22, 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	sp.add_child(head)
	var pv := VBoxContainer.new()
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_theme_constant_override("separation", -4)
	phase_lbl = FM.title("", 17, FM.RED)
	phase_lbl.clip_text = true
	phase_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pv.add_child(phase_lbl)
	var cr := HBoxContainer.new()
	clock_icon = FM.icon_rect("timer", 20)
	cr.add_child(clock_icon)
	clock_lbl = FM.italic("", 15, FM.INK)
	cr.add_child(clock_lbl)
	pv.add_child(cr)
	head.add_child(pv)
	fog_btn = FM.button("Fog", func():
		fog_on = not fog_on
		_shown_state = null
		refresh(), "btn", 14)
	head.add_child(fog_btn)
	head.add_child(FM.button("Army", func():
		army_open = not army_panel.visible
		if not army_open:
			sel_army = {}
			sel_fleet = {}
		refresh(), "btn", 14))
	head.add_child(FM.button("Ledger", func():
		tabs_panel.visible = not tabs_panel.visible
		_place_right(), "btn", 14))
	# ---- right: the army panel, and the ledger under it (both can be closed)
	army_panel = FM.floating(self, Vector2(vp.x - RIGHT_W - 12, 96), Vector2(RIGHT_W, 400))
	var av0 := VBoxContainer.new()
	army_panel.add_child(av0)
	var asc := ScrollContainer.new()
	asc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	asc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	av0.add_child(asc)
	army_box = VBoxContainer.new()
	army_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	army_box.add_theme_constant_override("separation", 6)
	asc.add_child(army_box)
	tabs_panel = FM.floating(self, Vector2(vp.x - RIGHT_W - 12, 506), Vector2(RIGHT_W, vp.y - 518), "panel", 26, 10)
	tabs = TabContainer.new()
	tabs_panel.add_child(tabs)
	tabs.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	for nm in ["Land", "Goods", "Nations", "Estates", "Bazaar", "Veil", "Score", "Log"]:
		var sc := ScrollContainer.new()
		sc.name = nm
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var bx := VBoxContainer.new()
		bx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bx.add_theme_constant_override("separation", 6)
		sc.add_child(bx)
		tabs.add_child(sc)
		panes[nm] = bx
	tabs_panel.visible = false
	# ---- bottom left: orders for the chosen card, builds, and the seal
	var act_panel := FM.floating(self, Vector2(12, vp.y - ACT_H - 12), Vector2(ACT_W, ACT_H))
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 6)
	act_panel.add_child(av)
	var asc2 := ScrollContainer.new()
	asc2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	asc2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	av.add_child(asc2)
	act_box = VBoxContainer.new()
	act_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_box.add_theme_constant_override("separation", 4)
	asc2.add_child(act_box)
	hint = FM.wrap(FM.italic("", 14, FM.RED), ACT_W - 40)
	av.add_child(hint)
	seal_btn = FM.button("Seal orders", _end_turn, "btn_red", 20)
	seal_btn.custom_minimum_size = Vector2(0, 46)
	av.add_child(seal_btn)
	# ---- bottom: the hand, fanned on an arc between the orders panel and the right column
	hand = FMHand.new()
	hand.position = Vector2(ACT_W + 56, vp.y - HAND_H)
	hand.size = Vector2(vp.x - ACT_W - 56 - RIGHT_W - 36, HAND_H)
	add_child(hand)
	App.applied.connect(func(pid, cmd): refresh())
	App.game_changed.connect(func():
		m = App.match_
		refresh())
	App.run_cpus()
	refresh()


## The ledger sits under the army panel, or takes the whole column when no army is shown.
func _place_right() -> void:
	var vp := get_viewport_rect().size
	var top := 96.0 + (army_panel.size.y + 10.0 if army_panel.visible else 0.0)
	tabs_panel.position = Vector2(vp.x - RIGHT_W - 12, top)
	tabs_panel.size = Vector2(RIGHT_W, vp.y - top - 12)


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
	var wars: Array = m.rules.wars_of(me).map(func(q): return s.players[q].civ)
	round_lbl.text = "%s\nRound %d of %d%s" % [p.civ, min(s.turn, s.rounds), s.rounds, ("  ·  at war with " + ", ".join(wars)) if not wars.is_empty() else ""]
	leader_rect.texture = ArtMap.leader(p.civ)
	crest_rect.texture = ArtMap.crest(p.civ)
	if s.over:
		phase_lbl.text = "The game is over"
	elif not s.summit_call.is_empty():
		phase_lbl.text = "Summit called: " + " & ".join(s.summit_call["measures"])
	else:
		phase_lbl.text = "Plan your orders" if _my_turn() else "Waiting for %s" % m.active().civ
	fog_btn.text = "Fog on" if fog_on else "Fog off"
	_refresh_resources(p)
	_refresh_hand(p)
	_refresh_map(p)
	_refresh_army(p)
	_refresh_region()
	_refresh_ledger(p)
	_refresh_nations(p)
	_refresh_estates(p)
	_refresh_bazaar(p)
	_refresh_magic(p)
	_refresh_score()
	_refresh_log()
	_show_choice(p)


func _process(delta: float) -> void:
	if clock_icon != null:
		clock_icon.visible = clock_lbl.text != ""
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


# ================================================================== resources
func _res(icon: String, value: String, tip: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.tooltip_text = tip
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(FM.icon_rect(icon, 30))
	h.add_child(FM.label(value, 18))
	h.add_theme_constant_override("separation", 3)
	if res_box.get_child_count() > 0:
		res_box.add_child(FM.divider(30))
	res_box.add_child(h)


func _refresh_resources(p: PlayerState) -> void:
	_clear(res_box)
	var s := m.state
	_res("gold", FM.thousands(int(p.gold)), "Gold")
	_res("grain", str(int(p.stock["Grain"] * 10)), "Grain (×10)")
	_res("steel", str(int(p.stock["Steel"] * 10)), "Steel (×10)")
	_res("fuel", str(int(p.stock["Fuel"] * 10)), "Fuel (×10)")
	_res("lux", str(int(p.stock["Luxuries"] * 10)), "Luxuries (×10)")
	_res("works", str(int(p.works)), "Works (Industry this round)")
	_res("energy", "%d/%d" % [p.energy, m.rules.energy_max(p)], "Energy" + ("  (4th Energy earned: %s)" % ", ".join(p.fourth.keys()) if not p.fourth.is_empty() else ""))
	_res("spies", str(p.spies), "Spies")
	_res("renown", str(p.renown), "Renown")
	if s.veil >= 0.0:
		_res("veil", str(int(s.veil)), "The Veil Reserve: every rite spends it, and it never comes back")
	_res("vp", str(p.vp), "Points (race to %d)" % int(m.rules.q.get("race_target", 42)))


# ================================================================== hand
static func nice(n: String) -> String:
	var i := n.find("~")
	return n.substr(0, i) if i > 0 else n


func _card_title(c: String) -> String:
	if c.begins_with("R:"):
		return nice(m.state.regions[c.substr(2)]["name"] if m.state.regions.has(c.substr(2)) else c.substr(2))
	if c.begins_with("I:"):
		return c.substr(2).split("@")[0]
	return c.substr(2)


func _card_body(c: String) -> String:
	var s := m.state
	if c.begins_with("R:") and s.regions.has(c.substr(2)):
		var r: Dictionary = s.regions[c.substr(2)]
		var types := {}
		for t in r["terr"]:
			var ty: String = s.TTYPE.get(t, "")
			if ty != "":
				types[ty] = types.get(ty, 0) + 1
		return "Tier %d %s. %s" % [r["level"], r["rtype"], ", ".join(types.keys().slice(0, 3)) if not types.is_empty() else ("Produces " + r["good"] if r["good"] != "" else "")]
	if c.begins_with("C:"):
		return Describe.effects(Content.table("CARDS").get(c.substr(2), [0, {}])[1])
	if c.begins_with("S:"):
		return Describe.effects(Content.table("SIGNATURE").get(c.substr(2), {}))
	if c.begins_with("I:"):
		return "A crisis that clogs your hand until it is resolved."
	return ""


func _card_pic(c: String) -> Texture2D:
	var s := m.state
	var pic: Texture2D = null
	if c.begins_with("R:") and s.regions.has(c.substr(2)):
		pic = ArtMap.region(s, s.regions[c.substr(2)])
	elif c.begins_with("C:"):
		pic = ArtMap.court(c.substr(2), Content.table("CARDS").get(c.substr(2), [0, {}])[1])
	elif c.begins_with("I:"):
		pic = ArtMap.issue(c.substr(2))
	elif c.begins_with("S:"):
		pic = ArtMap.tex("works", "exhibition")
	if pic != null:
		return pic
	if c.begins_with("R:") and s.regions.has(c.substr(2)):
		var r: Dictionary = s.regions[c.substr(2)]
		if r["imps"].has("City") or r["level"] >= 3 or r["kind"] == "capital":
			return FM.tex("pic_town")
		var cnt := {}
		for t in r["terr"]:
			var ty: String = s.TTYPE.get(t, "")
			if ty in ["Harbour", "Fishery"]:
				return FM.tex("pic_coast")
			var b: String = {"plains": "plains", "steppe": "plains", "urban": "town", "forest": "forest", "jungle": "forest", "marsh": "plains",
				"hills": "hills", "mountains": "mountains"}.get(s.TT.get(t, "plains"), "plains")
			cnt[b] = cnt.get(b, 0) + 1
		var best := "plains"
		for k in cnt:
			if cnt[k] > cnt.get(best, 0):
				best = k
		return FM.tex("pic_" + best)
	if c.begins_with("I:"):
		return FM.tex("pic_issue")
	if c.begins_with("C:"):
		var e: Dictionary = Content.table("CARDS").get(c.substr(2), [0, {}])[1]
		for k in e:
			if k in ["unit", "unit2", "war_unit", "peace_unit", "callup", "drill", "campaign", "forced_march", "alpine", "mamluks", "giant"]:
				return FM.tex("pic_military")
			if k in ["spies", "covert", "envoy", "security", "intrigue"]:
				return FM.tex("pic_intrigue")
			if k in ["seek_circle", "mages", "rite"]:
				return FM.tex("pic_magic")
			if k in ["route", "market", "subs", "gold_per_route"]:
				return FM.tex("pic_coast")
			if k in ["works", "rail", "road", "levelup"]:
				return FM.tex("pic_town")
	return FM.tex("pic_court")


func _card_frame(c: String) -> String:
	if c.begins_with("R:"):
		return "card_land"
	if c.begins_with("I:"):
		return "card_issue"
	if c.begins_with("S:"):
		return "card_sig"
	if c.begins_with("C:"):
		var e: Dictionary = Content.table("CARDS").get(c.substr(2), [0, {}])[1]
		if e.has("spies") or e.has("covert") or e.has("envoy"):
			return "card_intrigue"
	return "card_court"


func make_card(c: String, k: float = 0.5, cost := -2) -> FMCard:
	var p: PlayerState = m.state.players[me]
	var cv: int = cost if cost != -2 else m.rules.card_cost(p, c, "order")
	var fc := FMCard.make(_card_title(c), _card_body(c), _card_pic(c), _card_frame(c), cv, k)
	fc.tooltip_text = _card_tooltip(c)
	return fc


func _refresh_hand(p: PlayerState) -> void:
	_clear(act_box)
	var my := _my_turn() and m.active().pid == me
	if picked_i >= p.hand.size() or (picked_i >= 0 and p.hand[picked_i] != picked):
		picked_i = p.hand.find(picked)
	var list: Array = []
	for i in p.hand.size():
		var c: String = p.hand[i]
		var fc := make_card(c, 0.56)
		fc.in_fan = true
		fc.selected = i == picked_i and c == picked
		fc.disabled = not my
		fc._restyle()
		fc.pressed.connect(func():
			picked = "" if picked_i == i else c
			picked_i = -1 if picked == "" else i
			pending_plays.clear()
			refresh())
		list.append(fc)
	hand.set_cards(list)
	seal_btn.disabled = not my
	seal_btn.text = "Seal orders" if m.simultaneous else "End turn"
	if s_over():
		hint.text = "Game over. " + ", ".join(m.state.players.map(func(q): return "%s %d" % [q.civ, q.vp]))
		return
	if not my:
		act_box.add_child(FM.italic("Orders are sealed. The round resolves when every nation is ready.", 15))
		return
	if picked != "":
		act_box.add_child(FM.title(_card_title(picked), 18))
		_show_modes(p)
	else:
		act_box.add_child(FM.italic("Choose a card, an army, or a territory.", 15))
	for rn in p.orders_turn:
		for o in m.rules.build_options(p, m.state.regions[rn]):
			var what: String = o["what"]
			var nm: String = {"level": "next tier", "city": "City", "fort": "Fort", "port": "Port", "rail": "railway", "battery": "Coastal Battery"}.get(what, what)
			var b := FM.button("Build %s · %s (%d)" % [nm, rn, int(o["cost"])], func(): send({"type": "build", "region": rn, "what": what}), "btn", 14)
			b.icon = FM.icon("works")
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 20)
			act_box.add_child(b)


func s_over() -> bool:
	return m.state.over


func _card_tooltip(c: String) -> String:
	if c.begins_with("C:"):
		return Describe.effects(Content.table("CARDS").get(c.substr(2), [0, {}]))
	if c.begins_with("S:"):
		return Describe.effects(Content.table("SIGNATURE").get(c.substr(2), {}))
	if c.begins_with("R:") and m.state.regions.has(c.substr(2)):
		var r: Dictionary = m.state.regions[c.substr(2)]
		return "%s, tier %d, %s%s" % [r["rtype"], r["level"], r["good"] if r["good"] != "" else "no goods", ", enhancements: " + ", ".join(r["enh"].map(func(e): return "%s %d" % [e[0], e[1]])) if not r["enh"].is_empty() else ""]
	return ""


func _show_modes(p: PlayerState) -> void:
	var seen := {}
	for pl in m.rules.legal_plays(p):
		if pl["card"] != picked:
			continue
		var mode: String = pl["mode"]
		var label := ""
		match mode:
			"order": label = "Produce"
			"sig": label = "Signature"
			"sell": label = "Market day"
			"route": label = "Open a trade route"
			"covert": label = "Covert: " + String(pl["arg"]["label"])
			"muster": label = "Raise %s" % pl["arg"]
			"commission": label = "Build ship: %s" % pl["arg"]
			"expedition": label = "Expedition"
			"expand": label = "Settle…"
			"voyage": label = "Set sail…"
			"envoy": label = "Envoy to " + String(pl["arg"])
			"invest": label = "Invest in " + String(pl["arg"])
			"patronage": label = "Fund " + String(pl["arg"])
			"card": label = "Play"
			"issue": label = "Resolve it"
			"INTRIGUE": label = "Intrigue (1 spy)"
			_: label = mode.capitalize()
		if mode in ["expand", "voyage"]:
			if seen.has(mode):
				continue
			seen[mode] = true
			act_box.add_child(FM.button(label + "  [%d]" % pl["cost"], func():
				pending_plays = m.rules.legal_plays(p).filter(func(x): return x["card"] == picked and x["mode"] == mode)
				hint.text = "Click a highlighted territory on the map."
				_refresh_map(p), "btn", 15))
			continue
		var cmd := {"type": "play", "card": pl["card"], "mode": mode, "arg": pl["arg"], "region": pl.get("region", "")}
		act_box.add_child(FM.button(label + "  [%d]" % pl["cost"], func():
			picked = ""
			send(cmd), "btn", 15))


# ================================================================== map
func _refresh_map(p: PlayerState) -> void:
	var targets := {}
	var attacks := {}
	var seas := {}
	for pl in pending_plays:
		targets[pl["arg"] if pl["mode"] == "expand" else pl["arg"]["target"]] = true
	var mil := m.rules.mil
	if not sel_army.is_empty() and mil.can_act(sel_army):
		for n in mil.move_targets(sel_army):
			targets[n] = true
		if p.energy >= 1:
			for n in mil.attack_targets(p, sel_army):
				attacks[n] = true
	if not sel_fleet.is_empty() and mil.fleet_can_act(sel_fleet):
		for sz in m.state.seas[sel_fleet["sea"]]["adj"]:
			seas[sz] = true
	if map2d:
		map2d.state = m.state
		map2d.targets = targets
		map2d.attack_targets = attacks
		map2d.sea_targets = seas
		map2d.selected = sel_region
		map2d.selected_sea = sel_fleet.get("sea", "")
		map2d.queue_redraw()
	if map3d:
		var want_viewer := me if fog_on and not m.state.over else -1
		if _shown_state != m.state or _shown_turn != m.state.turn or map3d.viewer != want_viewer:
			map3d.viewer = want_viewer
			map3d.show_state(m.state, sel_region)
			_shown_state = m.state
			_shown_turn = m.state.turn
		map3d.highlight(targets, attacks, seas, sel_region)


func _on_region(n: String) -> void:
	var p: PlayerState = m.state.players[me]
	var mil := m.rules.mil
	for pl in pending_plays:
		var t: String = pl["arg"] if pl["mode"] == "expand" else pl["arg"]["target"]
		if t == n:
			pending_plays.clear()
			picked = ""
			send({"type": "play", "card": pl["card"], "mode": pl["mode"], "arg": pl["arg"]})
			return
	if not sel_army.is_empty() and _my_turn():
		var a := sel_army
		sel_army = {}
		if mil.attack_targets(p, a).has(n):
			send({"type": "attack", "army": a["id"], "target": n})
			return
		if mil.move_targets(a).has(n):
			send({"type": "move", "army": a["id"], "to": n})
			return
	sel_fleet = {}
	sel_region = n
	var mine := mil.army_at(n, me)
	sel_army = mine if not mine.is_empty() else {}
	if not sel_army.is_empty():
		army_open = true
	tabs.current_tab = 0
	tabs_panel.visible = true
	refresh()


func _on_sea(sz: String) -> void:
	var mil := m.rules.mil
	if not sel_fleet.is_empty() and _my_turn() and m.state.seas[sel_fleet["sea"]]["adj"].has(sz):
		var f := sel_fleet
		sel_fleet = {}
		send({"type": "sail", "fleet": f["id"], "to": sz})
		return
	sel_army = {}
	sel_fleet = mil.fleet_in(sz, me)
	refresh()


# ================================================================== army panel (as on the design sheet)
func _unit_icon(t: String) -> String:
	var st: Dictionary = Content.table("STATS").get(t, Content.table("STATS").get(m.rules.ter._base(t), {}))
	var role: String = st.get("role", "line")
	if t in ["Landship", "Steam Walkers", "Rail Guns"] or m.rules.ter._base(t) == "Landship":
		return "landship"
	return {"art": "artillery", "cav": "cavalry"}.get(role, "infantry")


func _close_btn() -> Button:
	var b := FM.button("×", func():
		army_open = false
		sel_army = {}
		sel_fleet = {}
		refresh(), "btn", 16)
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.tooltip_text = "Close"
	return b


func _refresh_army(p: PlayerState) -> void:
	_clear(army_box)
	army_panel.visible = army_open or not sel_army.is_empty() or not sel_fleet.is_empty()
	_place_right()
	if not army_panel.visible:
		return
	var mil := m.rules.mil
	var mine: Array = mil.armies_of(me)
	if not sel_fleet.is_empty():
		_fleet_panel(p, sel_fleet)
		return
	var a: Dictionary = sel_army if not sel_army.is_empty() else (mine[0] if not mine.is_empty() else {})
	if a.is_empty():
		army_box.add_child(FM.row([FM.title("No army in the field", 24), _close_btn()]))
		army_box.add_child(FM.wrap(FM.italic("Raise units with a land card's Muster order. Each new army is led by a general.", 16), 440))
		return
	var idx := mine.find(a) + 1
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -4)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(FM.title("%s. Corps" % FM.roman(maxi(1, idx)), 34))
	var g: Dictionary = a.get("general", {})
	tv.add_child(FM.italic("%s · General %s%s" % [nice(a["reg"]), g.get("spec", "—"), (" (" + g["vet"] + ")") if g.get("vet", "") != "" else ""], 16))
	head.add_child(tv)
	var cnt := {"infantry": 0, "artillery": 0, "cavalry": 0, "landship": 0}
	for u in a["units"]:
		cnt[_unit_icon(u["t"])] += 1
	for k in ["infantry", "artillery", "cavalry", "landship"]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -2)
		col.add_child(FM.icon_rect(k, 34))
		var nl := FM.label(str(cnt[k]), 17)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(nl)
		col.tooltip_text = k.capitalize()
		col.mouse_filter = Control.MOUSE_FILTER_STOP
		head.add_child(col)
	head.add_child(_close_btn())
	army_box.add_child(head)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 2)
	var seen_t := {}
	for u in a["units"]:
		if seen_t.has(u["t"]) or seen_t.size() >= 5:
			continue
		seen_t[u["t"]] = true
		var f := FM.figure(ArtMap.unit(u["t"]), Vector2(84, 84))
		f.tooltip_text = u["t"]
		strip.add_child(f)
	army_box.add_child(strip)
	army_box.add_child(FM.rule())
	# banner + roster table
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.add_child(FM.banner(p.color, 84, ArtMap.crest(p.civ)))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for h in ["Unit", "Str", "AP", "Mor", "Size"]:
		var hl := FM.title(h.to_upper(), 14, FM.INK_SOFT)
		grid.add_child(hl)
	var groups := {}
	var order: Array = []
	for u in a["units"]:
		if not groups.has(u["t"]):
			groups[u["t"]] = []
			order.append(u["t"])
		groups[u["t"]].append(u)
	var UN: Dictionary = Content.table("UNITS")
	var ST: Dictionary = Content.table("STATS")
	for t in order:
		var base: String = m.rules.ter._base(t)
		var nm := HBoxContainer.new()
		nm.add_theme_constant_override("separation", 4)
		nm.add_child(FM.icon_rect(_unit_icon(t), 24))
		nm.add_child(FM.italic(t, 16, FM.INK))
		grid.add_child(nm)
		var hp := 0.0
		for u in groups[t]:
			hp += float(u["hp"])
		grid.add_child(FM.label(str(int(UN.get(t, UN.get(base, 3)))), 17))
		grid.add_child(FM.label(str(m.rules.ter.unit_move(t)), 17))
		grid.add_child(FM.label(str(int(ST.get(t, ST.get(base, {})).get("morale", 6))), 17))
		var sz := FM.label("×%d" % groups[t].size(), 17)
		sz.tooltip_text = "Strength left: %d%%" % roundi(100.0 * hp / (10.0 * groups[t].size()))
		sz.mouse_filter = Control.MOUSE_FILTER_STOP
		grid.add_child(sz)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(grid)
	right.add_child(FM.rule())
	if m.rules.ter.on():
		m.rules.ter.refresh_mp(a)
	right.add_child(FM.row([FM.icon_rect("morale", 22), FM.label("Morale %.0f" % a["morale"], 16),
		FM.icon_rect("move", 22), FM.label("Move %.0f%s" % [a.get("mp", 0.0), " (double time)" if int(a.get("dt", -1)) == m.state.turn else ""], 16)], 6))
	body.add_child(right)
	army_box.add_child(body)
	# formation, double time, odds
	var form: String = a.get("formation", "line")
	var nxt: String = a.get("formation_next", form)
	army_box.add_child(FM.italic("Formation: %s%s" % [form.capitalize(), ("  →  " + nxt.capitalize() + " next round") if nxt != form else ""], 15))
	var my = _my_turn() and a["owner"] == me
	if my:
		var fr := HFlowContainer.new()
		fr.add_theme_constant_override("h_separation", 4)
		for f in ["column", "line", "cordon", "massed", "entrenched"]:
			var b := FM.button(f.capitalize(), func(): send({"type": "formation", "army": a["id"], "form": f}), "btn" if f != nxt else "btn_slate", 13)
			b.tooltip_text = {"column": "1 hex, +2 move, attacks at half strength", "line": "1 hex per 2 units, the all-round default",
				"cordon": "1 hex per unit (max 8): blocks passage and trade, -2 move", "massed": "1-2 hexes, +1 edge attacking, -1 move",
				"entrenched": "can't move; +1 edge defending per works level"}[f]
			fr.add_child(b)
		army_box.add_child(fr)
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 6)
		if int(a.get("dt", -1)) != m.state.turn:
			row.add_child(FM.button("Double time (1 Energy)", func(): send({"type": "double_time", "army": a["id"]}), "btn", 14))
		var other := mine.filter(func(x): return x != a)
		if not other.is_empty():
			row.add_child(FM.button("Next army ›", func():
				sel_army = other[0]
				sel_region = other[0]["reg"]
				refresh(), "btn", 14))
		army_box.add_child(row)
		if mil.can_act(a) and p.energy >= 1:
			for n in mil.attack_targets(p, a):
				var odds := mil.attack_odds(p, a, n)
				var o: int = m.state.regions[n]["owner"]
				var who: String = m.state.players[o].civ if o >= 0 else "the garrison"
				var b2 := FM.button("Attack %s (%s) · %d%%" % [nice(n), who, roundi(odds * 100)], func(): send({"type": "attack", "army": a["id"], "target": n}), "btn_red" if odds < 0.45 else "btn", 14)
				b2.icon = FM.icon("war")
				b2.expand_icon = true
				b2.add_theme_constant_override("icon_max_width", 20)
				b2.tooltip_text = "Chance to win, shown before the roll. Attacking a nation you are at peace with declares war."
				army_box.add_child(b2)
		if not sel_army.is_empty():
			army_box.add_child(FM.italic("Green on the map: move. Red: attack.", 14, FM.GREEN))


func _fleet_panel(p: PlayerState, f: Dictionary) -> void:
	var mil := m.rules.mil
	var ft := FM.title("Squadron in %s" % f["sea"], 28)
	ft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	army_box.add_child(FM.row([ft, _close_btn()]))
	army_box.add_child(FM.italic("Strength %.1f" % mil.fleet_strength(f), 16))
	var strip := HBoxContainer.new()
	for x in f["ships"].slice(0, 4):
		strip.add_child(FM.figure(ArtMap.ship(x["t"]), Vector2(100, 70)))
	army_box.add_child(strip)
	army_box.add_child(FM.rule())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	for x in f["ships"]:
		grid.add_child(FM.row([FM.icon_rect("ship", 24), FM.italic(x["t"], 16, FM.INK)], 4))
		grid.add_child(FM.label("%d%%" % roundi(10.0 * float(x.get("hp", 10.0))), 16))
	army_box.add_child(grid)
	if _my_turn():
		army_box.add_child(FM.italic("Click a neighbouring sea to sail.", 14, FM.GREEN))
		for t in mil.naval_targets(f):
			var who: String = "pirates" if t["owner"] < 0 else m.state.players[t["owner"]].civ
			army_box.add_child(FM.button("Engage %s (%d ships, %.1f vs %.1f)" % [who, t["ships"].size(), mil.fleet_strength(t), mil.fleet_strength(f)], func(): send({"type": "engage", "fleet": f["id"], "target": t["id"]}), "btn", 14))


# ================================================================== panes
func _h(box: Control, text: String, size := 22) -> void:
	box.add_child(FM.title(text, size))
	box.add_child(FM.rule())


func _line(box: Control, text: String, size := 16, col := FM.INK, kind := "body") -> Label:
	var l := FM.wrap(FM.label(text, size, col, kind), 440)
	box.add_child(l)
	return l


func _refresh_region() -> void:
	var box: VBoxContainer = panes["Land"]
	_clear(box)
	if sel_region == "" or not m.state.regions.has(sel_region):
		_line(box, "Click a territory on the map.", 16, FM.INK_SOFT, "italic")
		return
	var s := m.state
	var r: Dictionary = s.regions[sel_region]
	var owner := "nobody" if r["owner"] < 0 else s.players[r["owner"]].civ
	_h(box, nice(sel_region), 24)
	_line(box, "%s, tier %d, held by %s" % [r["rtype"], r["level"], owner], 16, FM.INK_SOFT, "italic")
	if r["npc"] != "" and r["owner"] < 0:
		_line(box, "Old kingdom: %s, relations with you %d" % [r["npc"], s.get_rel(me, r["npc"])], 15)
	var types := {}
	for t in r["terr"]:
		var ty: String = s.TTYPE.get(t, "")
		if ty != "":
			types[ty] = types.get(ty, 0) + 1
	if not types.is_empty():
		_line(box, "Territories: " + ", ".join(types.keys().map(func(k): return "%s%s" % [k, (" ×%d" % types[k]) if types[k] > 1 else ""])), 15)
	_line(box, "Produces: %s" % (r["good"] if r["good"] != "" else "nothing"), 15)
	if not r["imps"].is_empty() or r["rail"]:
		_line(box, "Improvements: " + ", ".join(r["imps"] + (["Railway"] if r["rail"] else [])), 15)
	if not r["enh"].is_empty():
		var ENH: Dictionary = Content.table("ENH")
		for i in r["enh"].size():
			var e: Array = r["enh"][i]
			_line(box, "• %s %s: %s%s" % [e[0], ["common", "uncommon", "rare"][int(e[1])], Describe.effects(ENH[e[0]][int(e[1])]), "  (dormant)" if r["dormant"].has(i) else ""], 14)
	if r["owner"] == me:
		var need := m.rules.dev_need(r)
		_line(box, "Next tier needs: %s" % (need if need != "" else "Works only"), 15)
		var flags: Array = []
		if r["unrest"]: flags.append("UNREST")
		if r["restless"]: flags.append("restless")
		if r["cut_off"]: flags.append("cut off")
		if not flags.is_empty():
			_line(box, "State: " + ", ".join(flags), 15, FM.RED)
		if r["level"] < 3 and _my_turn():
			box.add_child(FM.button("Public works contract (%d Gold)" % (8 if r["level"] == 1 else 16), func(): send({"type": "contract", "region": sel_region}), "btn", 14))
	if not r["circle"].is_empty() and r["circle"]["revealed"]:
		var c: Dictionary = r["circle"]
		_line(box, "Circle: %s (favour %d/2), wants %s" % [c["name"], c["favour"], c["demand"]], 15)
		if r["owner"] == me and c["favour"] < 2 and _my_turn():
			box.add_child(FM.button("Court the circle (%s)" % c["demand"], func(): send({"type": "court", "region": sel_region}), "btn", 14))
	if r["landmark"] != "":
		_line(box, "Landmark: " + r["landmark"], 15)
	var a := m.rules.mil.army_at(sel_region)
	if not a.is_empty():
		_line(box, "Army of %s: %d units" % [s.players[a["owner"]].civ, a["units"].size()], 15)
	if m.rules.hex_rules() and m.rules.s3.on():
		for d in m.rules.s3.disputes():
			if s.T.has(d["t"]) and s.T[d["t"]]["h"] == sel_region and (d["a"] == me or d["b"] == me):
				var rival: int = d["b"] if d["a"] == me else d["a"]
				var odds := Society3.edge_odds(m.rules.s3.dispute_edge(d["t"], me, rival))
				_line(box, "Border dispute with %s: your odds %d%% (move an army in, or play Claim Dispute)" % [s.players[rival].civ, roundi(odds * 100)], 15, FM.RED)


func _refresh_ledger(p: PlayerState) -> void:
	var box: VBoxContainer = panes["Goods"]
	_clear(box)
	_h(box, "Goods ledger")
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 16)
	for h in ["", "Stock", "Income", "Demand", "Store"]:
		grid.add_child(FM.title(h.to_upper(), 13, FM.INK_SOFT))
	var inc := m.rules.econ.income(p)
	var led: Dictionary = p.ledger
	for g in ["Grain", "Steel", "Fuel", "Luxuries"]:
		var dem := 0.0
		for c in led.get("demand", {}).get(g, {}):
			dem += led["demand"][g][c]
		grid.add_child(FM.row([FM.icon_rect({"Grain": "grain", "Steel": "steel", "Fuel": "fuel", "Luxuries": "lux"}[g], 24), FM.italic(g, 16, FM.INK)], 4))
		grid.add_child(FM.label(str(int(p.stock[g] * 10)), 16))
		grid.add_child(FM.label(str(int(inc[g] * 10)), 16))
		grid.add_child(FM.label(str(int(dem * 10)), 16))
		grid.add_child(FM.label(str(int(m.rules.econ.warehouse(p, g) * 10)), 16))
	box.add_child(grid)
	_h(box, "Priority when short", 18)
	var order: Array = p.ledger.get("order_pref", m.rules.econ.priority(p))
	var presets := [["front", "people", "regions", "colonies"], ["people", "regions", "front", "colonies"], ["people", "colonies", "regions", "front"]]
	var idx := 0
	for i in presets.size():
		if presets[i] == order:
			idx = i
	var ob := OptionButton.new()
	for it in ["Front first", "People first", "Colonies before regions"]:
		ob.add_item(it)
	ob.select(idx)
	ob.item_selected.connect(func(i): send({"type": "priority", "order": presets[i]}))
	box.add_child(ob)
	_h(box, "Exports", 18)
	_line(box, "Capacity %d. Last prices: %s" % [m.rules.econ.export_capacity(p), ", ".join(m.state.clearing.keys().map(func(g): return "%s %.1f" % [g, m.state.clearing[g]]))], 14, FM.INK_SOFT, "italic")
	var auto := CheckBox.new()
	auto.text = "Sell spare goods automatically"
	auto.button_pressed = p.memory.get("auto_sell", true)
	auto.toggled.connect(func(on): send({"type": "auto_sell", "on": on}))
	box.add_child(auto)
	for g in ["Grain", "Steel", "Fuel", "Luxuries"]:
		var k: int = int(p.orders.get(g, 0))
		box.add_child(FM.row([FM.label("%s: %d" % [g, k * 10], 15), FM.button("−", func(): send({"type": "export", "good": g, "amount": k - 1}), "btn", 14), FM.button("+", func(): send({"type": "export", "good": g, "amount": k + 1}), "btn", 14)]))
	_line(box, "Routes: " + (", ".join(p.routes.keys().map(func(rn): return "%s (%s%s)" % [rn, p.routes[rn], ", cut" if m.rules.route_cut(p, rn) else ""])) if not p.routes.is_empty() else "none"), 14)


const STANCES := ["White peace", "Modest terms", "Firm terms", "Harsh terms", "Dictate terms", "Fight on"]


func _refresh_nations(p: PlayerState) -> void:
	var box: VBoxContainer = panes["Nations"]
	_clear(box)
	var s := m.state
	var s3: Society3 = m.rules.s3
	var my := _my_turn()
	# Summit
	if not s.summit_call.is_empty():
		_h(box, "The Summit", 22)
		box.add_child(FM.picture(ArtMap.tex("actions", "summit"), Vector2(420, 150)))
		var st: Dictionary = p.v3.get("summit", {"attend": true, "votes": {}, "renown": 0}).duplicate(true)
		_line(box, "Called for the end of this round. Boycotting costs 1 Renown; Renown spent adds votes (up to 3).", 14, FM.INK_SOFT, "italic")
		var att := CheckBox.new()
		att.text = "Attend the Summit"
		att.button_pressed = bool(st.get("attend", true))
		att.disabled = not my
		att.toggled.connect(func(on):
			st["attend"] = on
			send({"type": "summit", "stance": st}))
		box.add_child(att)
		for meas in s.summit_call["measures"]:
			var aye := bool(st.get("votes", {}).get(meas, true))
			box.add_child(FM.row([FM.title(meas, 17), FM.button("Aye" if aye else "Nay", func():
				if not st.has("votes"):
					st["votes"] = {}
				st["votes"][meas] = not aye
				send({"type": "summit", "stance": st}), "btn" if aye else "btn_red", 14)]))
		var rn := int(st.get("renown", 0))
		box.add_child(FM.row([FM.label("Renown to spend: %d" % rn, 15), FM.button("−", func():
			st["renown"] = maxi(0, rn - 1)
			send({"type": "summit", "stance": st}), "btn", 14), FM.button("+", func():
			st["renown"] = mini(3, mini(p.renown, rn + 1))
			send({"type": "summit", "stance": st}), "btn", 14)]))
	_h(box, "Nations", 22)
	for q in s.players:
		if q.pid == me:
			continue
		var war := m.rules.at_war(me, q.pid)
		var ally := s3.allied(me, q.pid)
		var status := "AT WAR" if war else ("Defensive Alliance to round %d" % int(s.alliances[Society3.akey(me, q.pid)]["until"]) if ally else ("truce" if m.rules.mil.truce(me, q.pid) else "at peace"))
		var hr := HBoxContainer.new()
		hr.add_theme_constant_override("separation", 8)
		var sw := ColorRect.new()
		sw.color = q.color
		sw.custom_minimum_size = Vector2(14, 14)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hr.add_child(FM.figure(ArtMap.leader(q.civ), Vector2(48, 56)))
		hr.add_child(FM.figure(ArtMap.crest(q.civ), Vector2(44, 50)))
		var nv := VBoxContainer.new()
		nv.add_theme_constant_override("separation", -2)
		nv.add_child(FM.row([sw, FM.title(q.civ, 18), FM.icon_rect("war" if war else ("alliance" if ally else "peace"), 22)], 6))
		hr.add_child(nv)
		box.add_child(hr)
		nv.add_child(FM.label("%s · relations %d · %d points" % [status, s.get_rel(me, q.pid), q.vp], 14, FM.RED if war else FM.INK_SOFT, "italic"))
		if not my:
			continue
		var acts := HFlowContainer.new()
		acts.add_theme_constant_override("h_separation", 6)
		if war:
			var cur: int = int(p.memory.get("peace_stance", {}).get(q.pid, 5 if not p.memory.get("seek_peace", {}).get(q.pid, false) else 0))
			var ob := OptionButton.new()
			for it in STANCES:
				ob.add_item(it)
			ob.select(clampi(cur, 0, 5))
			ob.tooltip_text = "Talks happen before battles. The keener side opens; each side may concede one step."
			ob.item_selected.connect(func(i): send({"type": "peace", "enemy": q.pid, "seek": i < 5, "stance": i}))
			acts.add_child(FM.label("Terms:", 15))
			acts.add_child(ob)
		else:
			if not ally and not m.rules.mil.truce(me, q.pid):
				acts.add_child(FM.button("Declare war", func(): send({"type": "declare", "target": q.pid}), "btn_red", 14))
			if s3.can_ally(me, q.pid):
				acts.add_child(FM.button("Propose alliance", func(): send({"type": "ally", "target": q.pid}), "btn", 14))
		box.add_child(acts)
	if not s3.allies_of(me).is_empty():
		var sr := CheckBox.new()
		sr.text = "Stand Ready: join an ally's war at once"
		sr.button_pressed = bool(p.v3.get("stand_ready", false))
		sr.toggled.connect(func(on): send({"type": "stance", "key": "stand_ready", "value": on}))
		box.add_child(sr)
		var rc := CheckBox.new()
		rc.text = "Refuse calls to arms (−2 Renown, ends the alliance)"
		rc.button_pressed = bool(p.v3.get("refuse_calls", false))
		rc.toggled.connect(func(on): send({"type": "stance", "key": "refuse_calls", "value": on}))
		box.add_child(rc)
	_h(box, "Old kingdoms", 18)
	for k in s.minors:
		_line(box, "%s: relations %d%s" % [k, s.get_rel(me, k), "  (allied)" if s.cs_allied.has("%d|%s" % [me, k]) else ""], 14)


func _pips(n: int, of: int = 6) -> String:
	return "●".repeat(n) + "○".repeat(maxi(0, of - n))


func _refresh_estates(p: PlayerState) -> void:
	var box: VBoxContainer = panes["Estates"]
	_clear(box)
	var s3: Society3 = m.rules.s3
	_h(box, "Estates", 22)
	for e in p.estates:
		var sup := s3.support(p, e)
		var hr := HBoxContainer.new()
		hr.add_theme_constant_override("separation", 8)
		hr.add_child(FM.figure(ArtMap.estate(e), Vector2(56, 60)))
		var nm := FM.title(e + ("  ★" if p.ministers.has(e) else ""), 17)
		nm.custom_minimum_size = Vector2(150, 0)
		hr.add_child(nm)
		var pl := FM.label(_pips(sup), 18, FM.GOLD if sup >= 5 else FM.INK)
		pl.tooltip_text = "Support %d of 6" % sup
		pl.mouse_filter = Control.MOUSE_FILTER_STOP
		hr.add_child(pl)
		if _my_turn():
			hr.add_child(FM.button("+ (3 Renown)", func(): send({"type": "renown_estate", "estate": e}), "btn", 13))
		box.add_child(hr)
		var road := "%s road: %s" % [s3.road_name(e), s3.road_need(e)]
		var l := _line(box, road + ("  ✓" if p.fourth.has(e) else ""), 13, FM.GREEN if p.fourth.has(e) else FM.INK_SOFT, "italic")
		l.tooltip_text = "Any one road gives a 4th Energy for the rest of the game, while that estate is at Support 3+."
		if p.ministers.has(e):
			_line(box, "Minister power: " + Society3.MINISTER_POWER.get(e, ""), 13, FM.GOLD, "italic")
	_line(box, "4th Energy: " + ("earned (%s)" % ", ".join(p.fourth.keys().map(func(k): return s3.road_name(k))) if not p.fourth.is_empty() else "not yet"), 15)
	var cand := s3.minister_candidate(p)
	if cand != "":
		_line(box, "The %s would serve as Minister: an Appoint Minister card will be offered in your draft." % cand, 14, FM.GOLD, "italic")
	_h(box, "Petitions", 20)
	if p.petitions.is_empty():
		_line(box, "None open. Your least content estate posts one in rounds 4, 8, 12 and 16.", 14, FM.INK_SOFT, "italic")
	for pt in p.petitions:
		_line(box, "%s want %s%s by round %d (+1 point)" % [pt["est"], pt["kind"], (" " + pt.get("good", "")) if pt["kind"] == "deliver" else "", pt["due"]], 15)
	_line(box, "Issues in your deck: %d" % m.rules.issue_count(p), 15)
	if _my_turn():
		box.add_child(FM.row([FM.button("Cure an issue (3 Renown)", func(): send({"type": "renown_cure"}), "btn", 13), FM.button("Recruit a spy (3 Gold)", func(): send({"type": "spy"}), "btn", 13)]))
	if not m.state.wrow.is_empty():
		_h(box, "Wonders", 20)
		for w in m.state.wrow:
			var prog: float = m.state.wprog.get(w[0], {}).get(me, 0.0)
			box.add_child(FM.row([FM.label("%s: %.0f/%d" % [w[0], prog, w[1]], 15), FM.button("Fund 3 Gold", func(): send({"type": "fund", "wonder": w[0], "amount": 1}), "btn", 13)]))


func _refresh_bazaar(p: PlayerState) -> void:
	var box: VBoxContainer = panes["Bazaar"]
	_clear(box)
	_h(box, "The Bazaar", 22)
	_line(box, "Four court cards for sale. Bought cards go to your discard; if two nations buy the same card, both get one.", 14, FM.INK_SOFT, "italic")
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 8)
	for c in m.state.bazaar:
		var col := VBoxContainer.new()
		var price := m.rules.s3.bazaar_price(c)
		var fc := make_card("C:" + c, 0.62, -1)
		col.add_child(fc)
		var b := FM.button("Buy · %d Gold" % price, func(): send({"type": "bazaar", "card": c}), "btn", 14)
		b.disabled = not _my_turn() or p.gold < price
		b.icon = FM.icon("gold")
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 20)
		col.add_child(b)
		flow.add_child(col)
	if m.state.bazaar.is_empty():
		_line(box, "The stalls open at the end of the first round.", 15)
	box.add_child(flow)


func _refresh_magic(p: PlayerState) -> void:
	var box: VBoxContainer = panes["Veil"]
	_clear(box)
	_h(box, "The Veil", 22)
	var s := m.state
	box.add_child(FM.picture(ArtMap.tex("events", "veil storm" if s.turb > 4.0 else "veil mist"), Vector2(420, 150)))
	if s.veil >= 0.0:
		var full := 40.0 + 6.0 * s.seats
		_line(box, "Reserve %d of %d. Every rite spends it; below half a rite costs a mage more; at nothing, magic is gone." % [int(s.veil), int(full)], 15)
		var pb := ProgressBar.new()
		pb.max_value = full
		pb.value = s.veil
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 14)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("#7a4ea8")
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(FM.INK, 0.12)
		pb.add_theme_stylebox_override("fill", fill)
		pb.add_theme_stylebox_override("background", bg)
		box.add_child(pb)
	_line(box, "Turbulence %.1f (breaches above %d). Mage users this round: %d" % [s.turb, int(m.rules.q["breach_at"]), p.mages], 14, FM.INK_SOFT, "italic")
	for r in m.rules.mg.circles_of(p, false):
		var c: Dictionary = r["circle"]
		_line(box, "%s in %s: favour %d/2, rite of %s" % [c["name"], r["name"], c["favour"], c["rite"]], 15)
		if not _my_turn():
			continue
		if c["favour"] >= 2:
			box.add_child(FM.button("Perform the rite (2 mage users)", func(): send({"type": "rite", "region": r["name"]}), "btn", 14))
		else:
			box.add_child(FM.button("Court them (%s)" % c["demand"], func(): send({"type": "court", "region": r["name"]}), "btn", 14))


func _refresh_score() -> void:
	var box: VBoxContainer = panes["Score"]
	_clear(box)
	var s := m.state
	var target := int(m.rules.q.get("race_target", 42))
	_h(box, "The race to %d" % target, 22)
	if s.stats.has("countdown_from"):
		_line(box, "The countdown has begun: the game ends after round %d." % s.rounds, 15, FM.RED)
	var ps: Array = s.players.duplicate()
	ps.sort_custom(func(a, b): return a.vp > b.vp)
	for q in ps:
		var hr := HBoxContainer.new()
		var sw := ColorRect.new()
		sw.color = q.color
		sw.custom_minimum_size = Vector2(12, 12)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hr.add_child(sw)
		var nm := FM.title(q.civ, 17)
		nm.custom_minimum_size = Vector2(200, 0)
		hr.add_child(nm)
		var pb := ProgressBar.new()
		pb.max_value = target
		pb.value = q.vp
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(150, 12)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := StyleBoxFlat.new()
		fill.bg_color = q.color.darkened(0.2)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(FM.INK, 0.1)
		pb.add_theme_stylebox_override("fill", fill)
		pb.add_theme_stylebox_override("background", bg)
		hr.add_child(pb)
		hr.add_child(FM.label(" %d" % q.vp, 17))
		box.add_child(hr)
		var src: Array = []
		for k in q.vp_src:
			if not k.begins_with("aw:"):
				src.append("%s %d" % [k, q.vp_src[k]])
		_line(box, ", ".join(src), 12, FM.INK_SOFT, "italic")


func _refresh_log() -> void:
	var box: VBoxContainer = panes["Log"]
	_clear(box)
	var lines: Array = m.state.log_lines.slice(max(0, m.state.log_lines.size() - 80))
	lines.reverse()
	for l in lines:
		_line(box, l, 13, FM.INK, "italic")


# ================================================================== draft, choices and the hot-seat hand-over
func _overlay_base() -> VBoxContainer:
	if overlay != null:
		overlay.queue_free()
	overlay = Control.new()
	overlay.z_index = 200
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.08, 0.05, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var pc := PanelContainer.new()
	overlay.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	pc.add_child(v)
	pc.resized.connect(func(): pc.position = (get_viewport_rect().size - pc.size) / 2.0)
	return v


func _show_choice(p: PlayerState) -> void:
	if p.pending.is_empty() or not _my_turn() or (handover != null and handover.visible):
		if overlay != null and p.pending.is_empty():
			overlay.queue_free()
			overlay = null
		return
	var ch: Dictionary = p.pending[0]
	var sig := str(m.state.turn) + str(ch)
	if overlay != null and sig == _choice_sig:
		return
	_choice_sig = sig
	var v := _overlay_base()
	if ch["kind"] == "estate_card" and ch["ctx"].get("draft", false):
		var title := FM.title("End of round — take a card", 30)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(title)
		var sk := int(ch["ctx"].get("skip", 0))
		var sub := FM.italic("It goes into your discard. Or skip it: %s" % ("+%d Gold" % sk if sk > 0 else ("free" if sk == 0 else "costs %d Gold (your deck is large)" % -sk)), 17)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sub)
		var hr := HBoxContainer.new()
		hr.add_theme_constant_override("separation", 18)
		hr.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in ch["options"].size():
			var fc := make_card("C:" + str(ch["options"][i]), 0.7, -1)
			fc.pressed.connect(func(): send({"type": "choice", "index": i}))
			hr.add_child(fc)
		v.add_child(hr)
		var skip := FM.button("Skip the draft", func(): send({"type": "choice", "index": -1}), "btn_slate", 18)
		skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(skip)
		return
	var tt: String = {"enhancement": "Choose an enhancement for %s" % ch["ctx"].get("region", ""), "estate_card": "The %s offer you a card" % ch["ctx"].get("estate", "estates"),
		"war_measure": "A war measure is offered", "cs_offer": "%s makes you an offer" % ch["ctx"].get("minor", "An old kingdom"),
		"alliance_offer": "%s proposes a Defensive Alliance (6 rounds, 1 Gold a round each)" % m.state.players[int(ch["ctx"].get("from", 0))].civ}.get(ch["kind"], ch["kind"].capitalize())
	v.add_child(FM.wrap(FM.title(tt, 24), 620))
	for i in ch["options"].size():
		var o = ch["options"][i]
		var text := str(o)
		if ch["kind"] == "enhancement":
			text = "%s (%s): %s" % [o[0], ["common", "uncommon", "rare"][int(o[1])], Describe.effects(Content.table("ENH")[o[0]][int(o[1])])]
		elif ch["kind"] in ["estate_card", "war_measure"]:
			var cd = Content.table("CARDS").get(o, Content.table("WAR_MEASURES").get(str(o), [0, {}]))
			text = "%s: %s" % [o, Describe.effects(cd)]
		v.add_child(FM.button(text, func(): send({"type": "choice", "index": i}), "btn", 16))
	if ch["kind"] == "war_measure":
		v.add_child(FM.button("Decline", func(): send({"type": "choice", "index": -1}), "btn_slate", 16))


func _show_handover(pid: int) -> void:
	if handover != null:
		handover.queue_free()
	var q: PlayerState = m.state.players[pid]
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
		refresh(), "btn_red", 22)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(280, 54)
	v.add_child(b)


func _end_turn() -> void:
	picked = ""
	pending_plays.clear()
	sel_army = {}
	sel_fleet = {}
	_plan_clock = 0.0
	send({"type": "end_turn"})
