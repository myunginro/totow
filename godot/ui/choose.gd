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
	v.offset_left = 18
	v.offset_right = -18
	v.offset_top = 10
	v.offset_bottom = -14
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var top := HBoxContainer.new()
	top.add_child(FM.title("Twilight of the Old World", 26))
	top.add_child(FM.divider(28))
	head = FM.italic("", 20, FM.INK)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	top.add_child(FM.button("Back", func(): App.goto("res://ui/setup.tscn"), "btn", 15))
	v.add_child(top)
	plates = HBoxContainer.new()
	plates.add_theme_constant_override("separation", 14)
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
	for n in offer:
		plates.add_child(_plate(n, seat))


## One nation, laid out like a page of the field manual.
func _plate(key: String, seat: int) -> Control:
	var N: Dictionary = Content.table("NATIONS")[key]
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	pc.add_child(outer)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	var w := 440.0
	# masthead: crest, name, motto, leader
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 10)
	var crest := ArtMap.crest(key)
	mh.add_child(FM.figure(crest if crest != null else FM.icon("vp"), Vector2(96, 104)))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -4)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var full: String = N.get("name", key)
	var words := full.split(" ")
	var big := full
	var small := ""
	for pre in ["Kingdom of ", "Order of ", "Peoples of the ", "Lords of ", "Hierarchy of ", "The Crowns of ", "The Confederated Holds of ", "The "]:
		if full.begins_with(pre):
			small = pre.strip_edges()
			big = full.substr(pre.length())
			break
	if small != "":
		tv.add_child(FM.title(small, 18, FM.INK_SOFT))
	var bl := FM.title(big, 34 if big.length() < 14 else 26)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(bl)
	tv.add_child(FM.title(String(N.get("motto", "")).to_upper(), 13, FM.RED))
	mh.add_child(tv)
	var ld := ArtMap.leader(key)
	if ld != null:
		mh.add_child(FM.figure(ld, Vector2(76, 92)))
	v.add_child(mh)
	v.add_child(FM.rule())
	if String(N.get("impression", "")) != "":
		v.add_child(FM.wrap(FM.italic("“" + String(N["impression"]) + "”", 16, FM.INK), w))
	_section(v, "Origins & history")
	v.add_child(FM.wrap(FM.label(String(N.get("origins", "")), 14), w))
	_section(v, "In play")
	v.add_child(FM.wrap(FM.label(String(N.get("play", "")), 15), w))
	var plans: Array = N.get("plans", [])
	var mag: String = {"none": "No magic", "suppress": "Suppresses magic", "relics": "Trades relics, never casts", "brokers": "Brokers rites, never casts",
		"casts": "Casts rites", "sparing": "Casts sparingly (one rite a round)", "rationed": "Rations its rites"}.get(N.get("magic", ""), "")
	v.add_child(FM.wrap(FM.italic("Suggested plans: %s  ·  %s" % [" / ".join(plans.map(func(x): return x.capitalize())), mag], 14), w))
	_section(v, "Estates")
	var est: Array = N.get("estates", [])
	var er := HFlowContainer.new()
	er.add_theme_constant_override("h_separation", 6)
	for i in est.size():
		var e: String = est[i]
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -2)
		cell.add_child(FM.figure(ArtMap.estate(e), Vector2(64, 64)))
		var el := FM.label(e if i < 4 else "+ " + e, 12, FM.GOLD if i == 4 else FM.INK, "title")
		el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		el.custom_minimum_size = Vector2(80, 0)
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_child(el)
		er.add_child(cell)
	v.add_child(er)
	_section(v, "Notable units")
	var ug := GridContainer.new()
	ug.columns = 3
	ug.add_theme_constant_override("h_separation", 8)
	ug.add_theme_constant_override("v_separation", 4)
	for t in N.get("national", []):
		var is_ship = Content.table("SHIPS").has(t)
		var d: Dictionary = Content.table("SHIPS")[t] if is_ship else Content.table("NATIONAL_LAND").get(t, {})
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -2)
		cell.tooltip_text = String(d.get("note", ""))
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.add_child(FM.figure(ArtMap.ship(t) if is_ship else ArtMap.unit(t), Vector2(132, 78)))
		var nl := FM.italic(t, 13, FM.INK)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.custom_minimum_size = Vector2(132, 0)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_child(nl)
		var stat := ""
		if is_ship:
			stat = "%s · %.1f guns / %d hull" % [_ship_role(t), float(d.get("guns", 0)), int(d.get("hull", 0))]
		else:
			stat = "%s · %d power / %d move" % [String(d.get("role", "")), int(Content.table("UNITS").get(t, 0)), int(d.get("move", 0))]
		var sl := FM.label(stat, 11, FM.INK_SOFT)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.custom_minimum_size = Vector2(132, 0)
		cell.add_child(sl)
		ug.add_child(cell)
	v.add_child(ug)
	var com: Array = N.get("common", [])
	v.add_child(FM.wrap(FM.italic("Also raises: " + ", ".join(com), 13), w))
	# strengths and weaknesses side by side
	var sw := HBoxContainer.new()
	sw.add_theme_constant_override("separation", 12)
	for pair in [["Key strengths", N.get("strengths", []), FM.GREEN], ["Key weaknesses", N.get("weaknesses", []), FM.RED]]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(FM.title(String(pair[0]).to_upper(), 15, pair[2]))
		for line in pair[1]:
			col.add_child(FM.wrap(FM.label("• " + String(line), 14), w / 2.0 - 10))
		sw.add_child(col)
	v.add_child(FM.rule())
	v.add_child(sw)
	var b := FM.button("Lead %s" % full, func(): _pick(seat, key), "btn_red", 18)
	b.custom_minimum_size = Vector2(0, 46)
	outer.add_child(b)
	return pc


func _ship_role(t: String) -> String:
	var d: Dictionary = Content.table("SHIPS")[t]
	if d.get("civil", false):
		return "Transport"
	if float(d.get("hull", 0)) >= 9:
		return "Ironclad"
	if int(d.get("speed", 2)) <= 1:
		return "Monitor"
	if float(d.get("guns", 0)) >= 2.4:
		return "Line ship"
	return "Escort"


func _section(v: VBoxContainer, t: String) -> void:
	v.add_child(FM.title(t.to_upper(), 17))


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
