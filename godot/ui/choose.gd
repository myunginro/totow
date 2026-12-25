## Choosing a nation. Each seat is dealt three nations (two at 7-8 seats) and sees each as a field-manual plate:
## crest and leader, motto, the bible's opening and origins, how it plays, notable units, strengths and weaknesses.
## Hot-seat players take turns behind a hand-over screen; CPUs choose for themselves at the end.
extends Control

var setup: Dictionary
var humans: Array
var turn := 0                 # index into humans
var picks := {}               # seat -> nation
var plates: HBoxContainer
var head: Label
var handover: Control


func _ready() -> void:
	theme = FM.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	FM.paper_bg(self)
	setup = App.choose_setup
	humans = App.choose_humans
	if setup.is_empty():
		var seats := 4
		setup = {"seats": seats, "seed": 1234, "offers": Match.deal(seats, 1234), "seat_kinds": [], "foci": ["build", "war", "trade", "explore"]}
		humans = [0]
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_right = -16
	v.offset_top = 8
	v.offset_bottom = -12
	v.add_theme_constant_override("separation", 4)
	add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(FM.italic("Twilight of the Old World — Vol. I: The Nations", 17, FM.INK))
	top.add_child(FM.divider(26))
	head = FM.italic("", 17)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.clip_text = true
	top.add_child(head)
	top.add_child(FM.button("Back", func(): App.goto("res://ui/setup.tscn"), "btn", 15))
	v.add_child(top)
	v.add_child(FM.rule())
	plates = HBoxContainer.new()
	plates.add_theme_constant_override("separation", 2)
	plates.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(plates)
	_next()


func _next() -> void:
	if turn >= humans.size():
		_finish()
		return
	var seat: int = humans[turn]
	if humans.size() > 1:
		_show_handover(seat)
	_show_offer(seat)


func _show_offer(seat: int) -> void:
	for c in plates.get_children():
		c.queue_free()
	var offer: Array = setup["offers"][seat]
	head.text = "Seat %d: choose the nation you will lead (%d offered; no other seat sees these)" % [seat + 1, offer.size()]
	for i in offer.size():
		if i > 0:
			plates.add_child(FM.pillar())
		plates.add_child(_plate(offer[i], seat, i))


## One nation, laid out like a page of the field manual: what decides the pick on the front, history behind.
func _plate(key: String, seat: int, index: int = 0) -> Control:
	var N: Dictionary = Content.table("NATIONS")[key]
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", FM.box("panel", 26, 20))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 4)
	pc.add_child(outer)
	outer.add_child(FM.plate_head("The Nations", "Pl. %s" % FM.roman(index + 1)))
	# masthead: crest in its wreath, name, motto, leader
	var full: String = N.get("name", key)
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 6)
	var crest := ArtMap.crest(key)
	mh.add_child(FM.crested(crest if crest != null else FM.icon("m_nations"), Vector2(100, 106)))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -3)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var big := full
	var small := ""
	for pre in ["Kingdom of ", "Order of ", "Peoples of the ", "Lords of ", "Hierarchy of ", "The Crowns of ", "The Confederated Holds of ", "The "]:
		if full.begins_with(pre):
			small = pre.strip_edges()
			big = full.substr(pre.length())
			break
	if small != "":
		tv.add_child(_centred(FM.title(small.to_upper(), 18)))
	var bl := _centred(FM.title(big.to_upper(), 34 if big.length() < 11 else 24))
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(bl)
	tv.add_child(FM.rule())
	var motto := _centred(FM.label(String(N.get("motto", "")).to_upper(), 13))
	motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(motto)
	mh.add_child(tv)
	var ld := ArtMap.leader(key)
	if ld != null:
		mh.add_child(FM.figure(ld, Vector2(78, 96)))
	outer.add_child(mh)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(sc)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(pages)
	var front := _page(pages)
	var back := _page(pages)
	back.visible = false
	_front(front, N)
	_history(back, N)
	var turn_btn := FM.button("History", func(): pass, "btn", 16)
	turn_btn.pressed.connect(func():
		back.visible = not back.visible
		front.visible = not back.visible
		sc.scroll_vertical = 0
		turn_btn.text = "Forces" if back.visible else "History")
	var b := FM.button("Lead %s" % (full if get_viewport_rect().size.x >= 1500 else key), func(): _pick(seat, key), "btn_red", 17)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.custom_minimum_size = Vector2(0, 42)
	outer.add_child(FM.row([turn_btn, b]))
	return pc


func _centred(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _page(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	parent.add_child(v)
	return v


func _front(v: VBoxContainer, N: Dictionary) -> void:
	v.add_child(FM.heading("In play", 19))
	v.add_child(FM.wrap(FM.label(String(N.get("play", "")), 15), 0))
	var plans: Array = N.get("plans", [])
	var mag: String = {"none": "No magic", "suppress": "Suppresses magic", "relics": "Trades relics, never casts", "brokers": "Brokers rites, never casts",
		"casts": "Casts rites", "sparing": "Casts sparingly (one rite a round)", "rationed": "Rations its rites"}.get(N.get("magic", ""), "")
	v.add_child(FM.wrap(FM.italic("Suggested plans: %s  ·  %s" % [" / ".join(plans.map(func(x): return x.capitalize())), mag], 14), 0))
	v.add_child(FM.heading("Notable units", 19))
	var ug := GridContainer.new()
	ug.columns = 5 if get_viewport_rect().size.x >= 1500 else 4
	ug.add_theme_constant_override("h_separation", 4)
	ug.add_theme_constant_override("v_separation", 4)
	var fig := 1
	for t in N.get("national", []):
		var d: Dictionary = Content.table("UNITS4").get(t, {})
		var is_ship: bool = d.get("sea", false)
		var stat := "%s · %s guns / %d hull" % [d.get("role", ""), str(d.get("guns", 0)), int(d.get("hull", 0))] if is_ship \
			else "%s · %d power / %d move" % [d.get("role", ""), int(d.get("power", 0)), int(d.get("move", 0))]
		var title: String = d.get("title", t)
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -2)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.tooltip_text = "%s\n%s\n%s" % [title, stat, String(d.get("note", ""))]
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.add_child(FM.figure(ArtMap.ship(t) if is_ship else ArtMap.unit(t), Vector2(78, 58)))
		var nl := FM.caption("Fig. %d. %s" % [fig, title], 13)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.custom_minimum_size = Vector2(78, 0)
		cell.add_child(nl)
		fig += 1
		ug.add_child(cell)
	ug.tooltip_text = "Also raises: " + ", ".join(N.get("common", []).map(func(c): return Content.table("UNITS4").get(c, {}).get("title", c)))
	v.add_child(ug)
	var sw := HBoxContainer.new()
	sw.add_theme_constant_override("separation", 8)
	var first := true
	for pair in [["Strengths", N.get("strengths", []), FM.GREEN], ["Weaknesses", N.get("weaknesses", []), FM.RED]]:
		if not first:
			var d := FM.divider(20)
			d.size_flags_vertical = Control.SIZE_FILL
			sw.add_child(d)
		first = false
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(FM.heading(String(pair[0]), 18, pair[2].lightened(0.45)))
		for line in pair[1]:
			col.add_child(FM.wrap(FM.label("• " + String(line), 14), 0))
		sw.add_child(col)
	v.add_child(sw)


func _history(v: VBoxContainer, N: Dictionary) -> void:
	if String(N.get("impression", "")) != "":
		v.add_child(FM.wrap(FM.italic("“" + String(N["impression"]) + "”", 16, FM.INK), 0))
	v.add_child(FM.heading("Origins & history", 19))
	if String(N.get("origins", "")) != "":
		v.add_child(FM.dropcap(String(N["origins"]), 15))
	v.add_child(FM.heading("Estates", 19))
	var est: Array = N.get("estates", [])
	var er := HFlowContainer.new()
	er.add_theme_constant_override("h_separation", 6)
	er.alignment = FlowContainer.ALIGNMENT_CENTER
	for i in est.size():
		var e: String = est[i]
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -2)
		cell.add_child(FM.figure(ArtMap.estate(e), Vector2(64, 64)))
		var el := FM.caption(e if i < 4 else "+ " + e, 13)
		el.custom_minimum_size = Vector2(80, 0)
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_child(el)
		er.add_child(cell)
	v.add_child(er)


func _pick(seat: int, key: String) -> void:
	picks[seat] = key
	turn += 1
	_next()


func _finish() -> void:
	var civs: Array = []
	var foci: Array = setup.get("foci", [])
	for i in int(setup["seats"]):
		if picks.has(i):
			civs.append(picks[i])
		else:
			civs.append(Match.cpu_pick(setup["offers"][i], foci[i] if i < foci.size() else ""))
	setup["civs"] = civs
	App.choose_setup = {}
	App.new_game(setup, humans)


func _show_handover(seat: int) -> void:
	if handover != null:
		handover.queue_free()
	handover = Control.new()
	handover.z_index = 300
	handover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(handover)
	FM.paper_bg(handover)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 16)
	handover.add_child(v)
	var t := FM.title("Pass the dispatches to Seat %d" % (seat + 1), 40)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var t2 := FM.italic("Everyone else, look away: your offered nations are secret.", 18)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t2)
	var b := FM.button("Open the dispatches", func(): handover.visible = false, "btn_red", 22)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(300, 54)
	v.add_child(b)
