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
	for pile in [["Hand", p.hand, ""], ["Draw pile", p.deck, "Shown by name, not in the order they will be drawn."], ["Discard", p.discard, ""]]:
		var list: Array = pile[1]
		C.section(sh.body, "%s: %d" % [pile[0], list.size()], pile[2])
		if list.is_empty():
			C.empty(sh.body, "Empty")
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
	C.section(sh.body, "Under construction: %d/%d" % [programs, PROGRAMS], "%d of %d Programs" % [programs, PROGRAMS])
	if all.is_empty():
		C.empty(sh.body, "None", "Nothing is being built. Works wait for a project.")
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
			Bits.count("works", "%d/%d" % [total - left, total], "Works paid: %d of %d; %d still needed" % [total - left, total, left], FM.INK, 18)], 10)
		if i > 0:
			var id: Variant = x["id"]
			var first: Button = sh.order_button("Build first", func(): sh.send({"type": "project_first", "id": id}), "", "btn", 13)
			first.name = "First%s" % id
			row.add_child(first)
		else:
			row.add_child(C.mark("up", "Gets Works first", 20))
		sh.body.add_child(Bits.tile(row))


static func _policies(sh) -> void:
	C.section(sh.body, "Policies")
	var row := HBoxContainer.new()
	row.name = "Policies"
	row.add_theme_constant_override("separation", 10)
	for seat in SEATS:
		var id := str(sh.player.policies.get(seat, ""))
		var d := C.policy_of(id) if id != "" else {}
		var v := C.column(2)
		var head := C.text(seat, 13, FM.INK_SOFT, 0, "strong")
		v.add_child(head)
		var tip := "%s: empty\nPolicies are offered in Dispatch." % seat
		if not d.is_empty():
			var one := FM.row([], 6)
			var pic := C.art(d)
			if pic != null:
				one.add_child(FM.figure(pic, Vector2(30, 30)))
			one.add_child(C.line(d["name"], 16, FM.INK, "strong"))
			v.add_child(one)
			tip = "%s\n%s" % [d["name"], d["effect"]]
		var tile := Bits.tile(v, not d.is_empty())
		Bits.still(tile, tip)
		tile.size_flags_vertical = Control.SIZE_FILL
		row.add_child(tile)
	sh.body.add_child(row)


static func _points(sh) -> void:
	if sh.e.stand == null:
		return
	C.section(sh.body, "Turning points", "Worth 5 points each; at most 4 count.")
	var open: Array = Data66.table("standing").get("open_legacy", [])
	var grid := GridContainer.new()
	grid.name = "Points"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	var pair := RegEx.create_from_string("(\\d+) of (\\d+)")
	for x: Dictionary in sh.e.stand.legacy_list(sh.me):
		var done: bool = x["done"]
		var shared: bool = x["id"] in open
		var progress := str(x.get("progress", ""))
		var row := FM.row([FM.icon_rect("honours", 22), C.line(x["name"], 15, FM.INK, "strong")], 8)
		row.get_child(0).modulate = Color.WHITE if done else Color(1, 1, 1, 0.25)
		if not done:
			for m in pair.search_all(progress):
				var most := int(m.get_string(2))
				var now := mini(int(m.get_string(1)), most)
				row.add_child(FM.meter(now, maxf(1, most), FM.SLATE, Vector2(46, 10)))
				row.add_child(C.text("%d/%d" % [now, most], 13, FM.INK_SOFT, 0, "strong"))
		if progress.begins_with("Veil"):
			row.add_child(Bits.count("veil", progress.get_slice(" ", 2), "", FM.INK_SOFT, 18))
		row.add_child(FM.icon_rect("nations" if shared else "secret", 18))
		var tile := Bits.tile(row, done)
		Bits.still(tile, "%s\n%s\n%s\n%s" % [x["name"], x["text"], progress, "Open to all" if shared else "Yours alone"])
		grid.add_child(tile)
	sh.body.add_child(grid)
