## Nations and independent peoples: who stands where, who is at war for what, and who is courting whom.
extends RefCounted

const C := preload("res://ui/v66/sheets/common.gd")
const Deal := preload("res://ui/v66/sheets/deal.gd")
const Bits := preload("res://ui/bits.gd")
const Names := preload("res://ui/names.gd")
const WIDE := 1180.0
const MEASURES := [["Industry", "works"], ["Prosperity", "people"], ["Commerce", "caravan"], ["Dominion", "land"], ["Legacy", "honours"]]


static func title(_sh) -> String:
	return "Nations"


static func build(sh) -> void:
	Deal.offers_block(sh, sh.body)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	for q: PlayerState in sh.s.players:
		grid.add_child(_nation(sh, q))
	sh.body.add_child(grid)
	_free(sh)


static func _total(score: Dictionary) -> int:
	var n := 0
	for k in score:
		n += int(score[k])
	return n


static func standing(sh, pid: int) -> Control:
	var now: Dictionary = sh.e.stand.score(pid) if sh.e.stand != null else {}
	var next: Dictionary = sh.e.stand.rising(pid, sh.me) if sh.e.stand != null else {}
	var row := C.wrapped_row(14)
	row.add_child(C.text("Standing %d → %d" % [_total(now), _total(next)], 15, FM.INK, 0, "strong"))
	row.get_child(0).tooltip_text = "Now, and rising as far as you can see"
	row.get_child(0).mouse_filter = Control.MOUSE_FILTER_PASS
	for m in MEASURES:
		row.add_child(Bits.count(m[1], str(int(now.get(m[0], 0))), "%s: %d now, %d rising" % [m[0], int(now.get(m[0], 0)), int(next.get(m[0], 0))], FM.INK, 18))
	return row


static func _war_lines(sh, pid: int) -> Array:
	var out: Array = []
	for a: Dictionary in sh.s.v66.get("aims", []):
		if int(a.get("by", -1)) != pid:
			continue
		var at: String = str(a.get("at", ""))
		if at.begins_with("army:"):
			at = "(their army)"
		elif sh.s.v66["regions"].has(at):
			at = C.region_name(sh, at)
		elif sh.s.T.has(at):
			at = C.Names.territory(sh.s, at)
		else:
			at = at.replace("|", " – ")
		var aim: String = {"annex": "Annex", "open": "Open the way", "reparations": "Reparations", "break": "Break their arms",
			"liberate": "Liberate"}.get(str(a.get("aim", "")).to_lower(), str(a.get("aim", "")).capitalize())
		var held := "won" if a.get("done", false) else "held %d of 2 Upkeeps" % mini(int(a.get("held", 0)), 2)
		out.append("War on %s: %s%s (%s)" % [str(a["free"]) if a.has("free") else C.civ(sh, int(a.get("on", -1))), aim, " " + at if at != "" else "", held])
	return out


static func _nation(sh, q: PlayerState) -> Control:
	var mine: bool = q.pid == sh.me
	var v := C.column(4)
	var head := C.row([C.crest(q.civ, 40), C.line(q.civ + (" (you)" if mine else ""), 19, FM.INK, "strong")], 8)
	if not mine:
		var war := C.at_war(sh, q.pid)
		var trust := C.trust_of(sh, q.pid)
		head.add_child(C.text("At war" if war else trust, 15, FM.RED if war or trust == "Wary" else (FM.GREEN if trust == "Trusted" else FM.INK_SOFT), 0, "strong"))
		var pid := q.pid
		var deal := FM.button("Deal", func(): sh.open("deal", pid), "btn", 14)
		deal.name = "Deal%d" % pid
		head.add_child(deal)
	v.add_child(head)
	v.add_child(standing(sh, q.pid))
	for line: String in _war_lines(sh, q.pid):
		v.add_child(C.line(line, 14, FM.RED))
	if not mine:
		var view := C.nation(sh, q.pid)
		var treaties := C.words(view.get("treaties", []))
		v.add_child(C.line("Treaties with you: %s" % (treaties if treaties != "" else "none"), 14))
		var depends := []
		var lean: Variant = view.get("depends")
		if lean is Dictionary:
			for g: String in lean.get("you", []):
				depends.append("you depend on them for %s" % C.good(g))
			for g: String in lean.get("them", []):
				depends.append("they depend on you for %s" % C.good(g))
		if not depends.is_empty():
			var said := "; ".join(depends)
			v.add_child(C.line(said.left(1).to_upper() + said.substr(1) + ".", 14, FM.SLATE))
	var tile := Bits.tile(v, mine)
	tile.name = "Nation%d" % q.pid
	return tile


static func _free(sh) -> void:
	C.section(sh.body, "Independent peoples")
	var free: Dictionary = sh.s.v66.get("free", {})
	if free.is_empty():
		C.empty(sh.body, "There are none left.")
		return
	var grid := GridContainer.new()
	grid.name = "Free"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	for name_: String in free:
		var who := name_
		var f: Dictionary = free[name_]
		var v := C.column(4)
		var head := C.row([C.line(Names.kingdom(name_), 17, FM.INK, "strong")], 8)
		if str(f.get("character", "")) != "":
			head.add_child(C.text(str(f["character"]).capitalize(), 14, FM.INK_SOFT, 0, "italic"))
		for rn: String in sh.s.v66["regions"]:
			if str(sh.s.regions.get(rn, {}).get("npc", "")) == name_ and (sh.e.look == null or sh.e.look.know(sh.me, rn) > 0):
				var at := rn
				var see := FM.button("Show", func(): sh.go(at), "btn", 13)
				see.name = "Show"
				head.add_child(see)
				break
		var deal := FM.button("Deal", func(): sh.open("deal", who), "btn", 13)
		deal.name = "Deal"
		head.add_child(deal)
		v.add_child(head)
		var deals := C.wrapped_row(12)
		for side in [["Wants", f.get("want", "")], ["Offers", f.get("offer", "")]]:
			deals.add_child(C.text(side[0], 13, FM.INK_SOFT, 0, "strong"))
			var what := str(side[1])
			if what in C.GOODS or what == "gold":
				deals.add_child(C.goods_bit(what))
			else:
				deals.add_child(C.text({"transit": "Transit", "": "–"}.get(what, what.capitalize()), 14))
		v.add_child(deals)
		var infl: Array = f.get("infl", [])
		var inf := C.wrapped_row(16)
		for i in mini(infl.size(), sh.s.players.size()):
			var civ := C.civ(sh, i)
			var one := C.row([C.crest(civ, 22), C.text("●".repeat(clampi(int(infl[i]), 0, 3)) + "○".repeat(3 - clampi(int(infl[i]), 0, 3)), 15)], 3)
			one.tooltip_text = "%s: Influence %d of 3" % [civ, int(infl[i])]
			inf.add_child(one)
		v.add_child(inf)
		var prot := int(f.get("prot", -1))
		v.add_child(C.line("Protectorate of %s" % C.civ(sh, prot) if prot >= 0 else "Nobody's protectorate yet: Influence 3, and more than anyone.", 14, FM.SLATE if prot >= 0 else FM.INK_SOFT))
		var tile := Bits.tile(v)
		tile.name = "Free_" + name_
		grid.add_child(tile)
	sh.body.add_child(grid)
