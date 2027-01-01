## The end: every nation's standing by measure and Legacy, and the winner or the shared victory. Before the game is
## over it shows the standing as it is, without anyone else's turning points.
extends RefCounted

const C := preload("res://ui/v66/sheets/common.gd")
const Nations := preload("res://ui/v66/sheets/nations.gd")
const Bits := preload("res://ui/bits.gd")
const WIDE := 980.0


static func title(sh) -> String:
	return "The end of the age" if sh.s.over else "Standing"


static func build(sh) -> void:
	var rows: Array = []
	for q: PlayerState in sh.s.players:
		var score: Dictionary = sh.e.stand.score(q.pid) if sh.e.stand != null else {}
		rows.append({"pid": q.pid, "score": score, "total": Nations._total(score) if not score.is_empty() else q.vp})
	rows.sort_custom(func(a, b): return a["total"] > b["total"] or (a["total"] == b["total"] and a["pid"] < b["pid"]))
	var winners: Array = []
	if sh.s.over:
		winners = sh.s.stats.get("winners", rows.filter(func(x): return x["total"] == rows[0]["total"]).map(func(x): return x["pid"]))
		var names: Array = winners.map(func(pid): return C.civ(sh, int(pid)))
		var said: String = "%s wins." % names[0] if names.size() == 1 else "Shared victory: %s." % " and ".join(names)
		var head := FM.title(said, 26)
		head.name = "Winner"
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sh.body.add_child(head)
	var grid := FM.table(3 + Nations.MEASURES.size(), [], 16)
	grid.name = "Scores"
	grid.headed = true
	grid.add_child(Control.new())
	grid.add_child(C.text("Nation", 13, FM.INK_SOFT, 0, "strong"))
	for m in Nations.MEASURES:
		grid.add_child(Bits.count(m[1], m[0], "", FM.INK_SOFT, 18))
	grid.add_child(C.text("Total", 13, FM.INK_SOFT, 0, "strong"))
	for x in rows:
		var pid: int = x["pid"]
		var won: bool = pid in winners
		grid.add_child(C.crest(C.civ(sh, pid), 30))
		var name_ := C.line(C.civ(sh, pid) + (" (you)" if pid == sh.me else ""), 16, FM.SLATE if won else FM.INK, "strong" if won or pid == sh.me else "body")
		name_.custom_minimum_size.x = 170
		grid.add_child(name_)
		for m in Nations.MEASURES:
			grid.add_child(C.text(str(int(x["score"].get(m[0], 0))), 17))
		grid.add_child(C.text(str(x["total"]), 22, FM.INK, 0, "strong"))
	sh.body.add_child(grid)
	if sh.e.stand == null:
		return
	C.section(sh.body, "Turning points", "" if sh.s.over else "The others' turning points are told at the end.")
	for x in rows:
		var pid: int = x["pid"]
		if pid != sh.me and not sh.s.over:
			continue
		var done: Array = sh.e.stand.legacy_list(pid).filter(func(l): return l["done"]).map(func(l): return l["name"])
		var row := FM.row([C.crest(C.civ(sh, pid), 24), C.line(", ".join(done) if not done.is_empty() else "None", 15)], 8)
		sh.body.add_child(row)
