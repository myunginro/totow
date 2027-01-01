## Your deck and state: the piles (never the order of the draw pile), the four policy seats, the Programs being built
## and the turning points.
extends RefCounted

const C := preload("res://ui/v66/sheets/common.gd")
const Bits := preload("res://ui/bits.gd")
const WIDE := 1180.0
const SEATS := ["Labour", "Trade", "Army", "Realm"]
const PROGRAMS := 2


static func title(_sh) -> String:
	return "Deck and policies"


static func build(sh) -> void:
	var p: PlayerState = sh.player
	for pile in [["Hand", p.hand], ["Draw pile (not in order)", p.deck], ["Discard", p.discard]]:
		var list: Array = pile[1]
		C.section(sh.body, "%s: %d" % [pile[0], list.size()])
		if list.is_empty():
			C.empty(sh.body, "Empty.")
			continue
		var row := C.wrapped_row(8)
		row.name = String(pile[0]).get_slice(" ", 0)
		var counts := C.counted(list)
		for card: String in counts:
			row.add_child(C.mini(sh, card, false, Callable(), "", counts[card]))
		sh.body.add_child(row)
	_programs(sh)
	_policies(sh)
	_points(sh)


static func _programs(sh) -> void:
	var all: Array = sh.s.v66.get("projects", []).filter(func(x): return int(x.get("pid", -1)) == sh.me)
	var programs: int = all.filter(func(x): return x.get("program", false)).size()
	C.section(sh.body, "Under construction: %d of %d Programs" % [programs, PROGRAMS])
	if all.is_empty():
		C.empty(sh.body, "Nothing is being built. Works wait for a project.")
	for i in all.size():
		var x: Dictionary = all[i]
		var total := int(x.get("total", 0))
		var left := int(x.get("left", 0))
		var where := ""
		if sh.s.T.has(str(x.get("tid", ""))):
			where = C.Names.territory(sh.s, x["tid"])
		elif str(x.get("rn", "")) != "":
			where = C.region_name(sh, x["rn"])
		elif str(x.get("link", "")) != "":
			where = " – ".join(Array(str(x["link"]).split("|")).map(func(rn): return C.region_name(sh, rn)))
		var row := C.row([C.text("%d." % (i + 1), 15, FM.INK, 0, "strong"),
			C.line("%s%s" % [C.plain(str(x.get("what", x.get("card", "")))) if str(x.get("card", "")) == "" else C.plain(x["card"]), ", " + where if where != "" else ""], 15),
			FM.meter(total - left, maxf(1, total), FM.SLATE, Vector2(160, 14)),
			Bits.count("works", "%d of %d" % [total - left, total], "Works paid; %d still needed" % left, FM.INK, 18)], 10)
		if i > 0:
			var id: Variant = x["id"]
			var first: Button = sh.order_button("Build first", func(): sh.send({"type": "project_first", "id": id}), "", "btn", 13)
			first.name = "First%s" % id
			row.add_child(first)
		else:
			var gets := C.text("Gets Works first", 13, FM.INK_SOFT, 0, "italic")
			row.add_child(gets)
		sh.body.add_child(Bits.tile(row))


static func _policies(sh) -> void:
	C.section(sh.body, "Policies")
	var row := HBoxContainer.new()
	row.name = "Policies"
	row.add_theme_constant_override("separation", 10)
	for seat in SEATS:
		var v := C.column(4)
		v.add_child(C.text(seat, 13, FM.INK_SOFT, 0, "strong"))
		var id := str(sh.player.policies.get(seat, ""))
		var d := C.policy_of(id) if id != "" else {}
		if d.is_empty():
			v.add_child(C.line("Empty. Policies are offered in Dispatch.", 14, FM.INK_SOFT, "italic"))
		else:
			v.add_child(C.line(d["name"], 16, FM.INK, "strong"))
			v.add_child(C.line(d["effect"], 14))
		var tile := Bits.tile(v, not d.is_empty())
		tile.size_flags_vertical = Control.SIZE_FILL
		row.add_child(tile)
	sh.body.add_child(row)


static func _points(sh) -> void:
	if sh.e.stand == null:
		return
	C.section(sh.body, "Turning points: 5 each, at most 4 count")
	var open: Array = Data66.table("standing").get("open_legacy", [])
	var grid := GridContainer.new()
	grid.name = "Points"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	for x: Dictionary in sh.e.stand.legacy_list(sh.me):
		var v := C.column(2)
		var done: bool = x["done"]
		var kind := "open to all" if x["id"] in open else "yours alone"
		var head := C.row([FM.icon_rect("honours", 22), C.line(x["name"], 15, FM.INK, "strong"), C.text(kind, 13, FM.INK_SOFT, 0, "italic")], 6)
		v.add_child(head)
		v.add_child(C.line(x["text"], 14))
		v.add_child(C.line(str(x.get("progress", "")), 14, FM.GREEN if done else FM.SLATE, "strong"))
		grid.add_child(Bits.tile(v, done))
	sh.body.add_child(grid)
