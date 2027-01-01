## The round's report: at most five lines about you and three about the world, each leading to its place.
extends RefCounted

const C := preload("res://ui/v66/sheets/common.gd")
const Nations := preload("res://ui/v66/sheets/nations.gd")
const Bits := preload("res://ui/bits.gd")
const WIDE := 760.0
const MOST := {"you": 5, "world": 3}


static func title(sh) -> String:
	return "Round %d report" % maxi(1, sh.s.turn - 1)


static func build(sh) -> void:
	var r: Dictionary = sh.e.look.report(sh.me) if sh.e.look != null else {}
	_standing(sh)
	_stores(sh)
	for part in [["you", "About you"], ["world", "The world"]]:
		C.section(sh.body, part[1])
		var lines: Array = r.get(part[0], []).slice(0, MOST[part[0]])
		if lines.is_empty():
			C.empty(sh.body, "Nothing")
		for i in lines.size():
			sh.body.add_child(_line(sh, lines[i], "%s%d" % [part[0], i]))
	var foot := C.row([], 8)
	foot.alignment = BoxContainer.ALIGNMENT_END
	var done := FM.button("Continue", sh.close, "btn_slate")
	done.name = "Confirm"
	foot.add_child(done)
	sh.foot.add_child(foot)


## Each measure as it was while the round was planned and as it is now. The screen remembers the old one; after a
## load it does not, and only the present standing is told.
static func _standing(sh) -> void:
	if sh.e.stand == null:
		return
	var now: Dictionary = sh.e.stand.score(sh.me)
	var was: Dictionary = sh.t.score_of(sh.me, sh.s.turn - 1) if sh.t.has_method("score_of") else {}
	C.section(sh.body, "Your standing")
	var row := C.wrapped_row(22)
	row.name = "Standing"
	var total := [Nations._total(was), Nations._total(now)]
	for m in Nations.MEASURES + [["Total", "honours"]]:
		var to: int = total[1] if m[0] == "Total" else int(now.get(m[0], 0))
		var from: int = to if was.is_empty() else (total[0] if m[0] == "Total" else int(was.get(m[0], 0)))
		var words: String = str(to) if from == to else "%d→%d" % [from, to]
		var tint: Color = FM.INK_SOFT if from == to else (FM.GREEN if to > from else FM.RED)
		if m[0] == "Total" and from == to:
			tint = FM.INK
		row.add_child(Bits.count("vp" if m[0] == "Total" else m[1], words, "%s: %s" % [m[0], words], tint, 26 if m[0] == "Total" else 22))
	sh.body.add_child(row)


## What the last Upkeep did to the viewer's own stores.
static func _stores(sh) -> void:
	var goods: Dictionary = sh.s.v66["nations"][sh.me].get("report", {}).get("goods", {})
	C.section(sh.body, "Your stores")
	var row := C.wrapped_row(22)
	row.name = "Stores"
	for g: String in C.GOODS:
		var line: Dictionary = goods.get(g, {})
		var from := int(line.get("before", 0))
		var to := int(line.get("after", 0))
		if from != to:
			row.add_child(C.tag(Bits.count(C.icon_of(g), "%d→%d" % [from, to], "%s: %d → %d" % [C.good(g), from, to], FM.GREEN if to > from else FM.RED, 22), g))
	if row.get_child_count() == 0:
		row.add_child(C.text("Unchanged", 15, FM.INK_SOFT, 0, "italic"))
	sh.body.add_child(row)


static func _line(sh, x: Dictionary, name_: String) -> Control:
	var rn := str(x.get("rn", ""))
	var b := FM.button("", func(): sh.go(rn), "btn", 15)
	b.name = name_
	b.disabled = rn == ""
	b.tooltip_text = "Show %s on the map" % C.region_name(sh, rn) if rn != "" else ""
	var words := C.line(str(x.get("words", "")), 16)
	var row := C.row([FM.icon_rect(str(x.get("icon", "log")) if str(x.get("icon", "")) != "" else "log", 26), words], 10)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	b.add_child(row)
	C.Bits.still(row)
	b.add_theme_stylebox_override("disabled", FM.box("panel_single", 10, 8))
	var fit := func(): b.custom_minimum_size.y = maxf(46.0, row.get_combined_minimum_size().y + 20.0)
	row.minimum_size_changed.connect(fit)
	row.ready.connect(fit)
	return b
