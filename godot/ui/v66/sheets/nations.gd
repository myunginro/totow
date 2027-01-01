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
	var row := C.wrapped_row(12)
	var a := _total(now)
	var b := _total(next)
	row.add_child(Bits.count("vp", str(a) if a == b else "%d→%d" % [a, b],
		"Standing %d → %d\nNow, and rising as far as you can see" % [a, b], FM.INK, 18))
	for m in MEASURES:
		row.add_child(Bits.count(m[1], str(int(now.get(m[0], 0))), "%s: %d now, %d rising" % [m[0], int(now.get(m[0], 0)), int(next.get(m[0], 0))], FM.INK, 18))
	return row


## The war aims of a nation: who against, the aim in short and in full, and for how many Upkeeps it has been held.
static func _aims(sh, pid: int) -> Array:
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
		var key := str(a.get("aim", "")).to_lower()
		var aim: String = {"annex": "Annex", "open": "Open the way", "reparations": "Reparations", "break": "Break their arms",
			"liberate": "Liberate"}.get(key, key.capitalize())
		var done: bool = a.get("done", false)
		var held := mini(int(a.get("held", 0)), 2)
		var on: String = str(a["free"]) if a.has("free") else C.civ(sh, int(a.get("on", -1)))
		var tail := " " + at if at != "" else ""
		out.append({"on": on, "free": a.has("free"), "short": {"open": "Open", "break": "Break"}.get(key, aim) + tail,
			"held": 2 if done else held,
			"said": "War on %s: %s%s (%s)" % [on, aim, tail, "won" if done else "held %d of 2 Upkeeps" % held]})
	return out


static func _aim(x: Dictionary) -> Control:
	var row := FM.row([FM.icon_rect("war", 18)], 5)
	if x["free"]:
		row.add_child(C.text(Names.kingdom(x["on"]), 13, FM.RED))
	else:
		row.add_child(C.crest(x["on"], 20))
	row.add_child(C.text(x["short"], 14, FM.RED, 0, "strong"))
	row.add_child(C.dots(x["held"], 2, ""))
	Bits.still(row, x["said"])
	return row


## Treaties as icons with the rounds they have left; who leans on whom as crest, good, crest.
static func _ties(sh, q: PlayerState) -> Control:
	var view := C.nation(sh, q.pid)
	var row := C.wrapped_row(14)
	var treaties: Variant = view.get("treaties", [])
	for t: Variant in (treaties if treaties is Array else []):
		var kind: String = str(t.get("kind", "")) if t is Dictionary else str(t)
		var said := "Treaty with you: %s" % C.words(t)
		var icon: String = {"nap": "pact", "guarantee": "alliance", "transit": "route", "map": "sight"}.get(kind, "offer")
		if t is Dictionary and t.has("until"):
			row.add_child(Bits.count(icon, str(maxi(0, int(t["until"]) - sh.s.turn + 1)), said, FM.INK, 20))
		else:
			row.add_child(C.mark(icon, said))
	var lean: Variant = view.get("depends")
	if lean is Dictionary:
		for side in [["you", q.civ, C.civ(sh, sh.me), "You depend on them for %s."], ["them", C.civ(sh, sh.me), q.civ, "They depend on you for %s."]]:
			for g: String in lean.get(side[0], []):
				var one := FM.row([C.crest(side[1], 20), C.good_icon(g, 18), FM.icon_rect("tri_right", 12), C.crest(side[2], 20)], 2)
				row.add_child(Bits.still(one, side[3] % C.good(g)))
	return row


static func _nation(sh, q: PlayerState) -> Control:
	var mine: bool = q.pid == sh.me
	var v := C.column(5)
	var head := C.row([C.crest(q.civ, 36), C.line(q.civ, 18, FM.INK, "strong")], 8)
	if not mine:
		if C.at_war(sh, q.pid):
			head.add_child(C.mark("war", "At war", 24))
		else:
			var trust := C.trust_of(sh, q.pid)
			var word := C.text(trust, 13, FM.RED if trust == "Wary" else (FM.GREEN if trust == "Trusted" else FM.INK_SOFT), 0, "strong")
			word.tooltip_text = "Trust: %s\nKept promises raise it; broken ones lower it." % trust
			word.mouse_filter = Control.MOUSE_FILTER_PASS
			head.add_child(word)
		var pid := q.pid
		var deal := FM.button("Deal", func(): sh.open("deal", pid), "btn", 14)
		deal.name = "Deal%d" % pid
		head.add_child(deal)
	v.add_child(head)
	v.add_child(standing(sh, q.pid))
	for x: Dictionary in _aims(sh, q.pid):
		v.add_child(_aim(x))
	if not mine:
		var ties := _ties(sh, q)
		if ties.get_child_count() > 0:
			v.add_child(ties)
	var tile := Bits.tile(v, mine)
	tile.name = "Nation%d" % q.pid
	return tile


## What a free people wants or offers, as one icon.
static func _trade_mark(what: String, verb: String) -> Control:
	if what in C.GOODS or what == "gold":
		return C.tag(C.mark(C.icon_of(what), "%s %s" % [verb, C.good(what)]), what)
	if what == "transit":
		return C.mark("route", "%s transit" % verb)
	return C.text({"": "–"}.get(what, what.capitalize()), 14)


static func _free(sh) -> void:
	C.section(sh.body, "Independent peoples")
	var free: Dictionary = sh.s.v66.get("free", {})
	if free.is_empty():
		C.empty(sh.body, "None", "There are no independent peoples left.")
		return
	var grid := GridContainer.new()
	grid.name = "Free"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	for name_: String in free:
		var who := name_
		var f: Dictionary = free[name_]
		var v := C.column(4)
		var head := C.row([C.line(Names.kingdom(name_), 16, FM.INK, "strong")], 6)
		if str(f.get("character", "")) != "":
			head.add_child(C.text(str(f["character"]).capitalize(), 13, FM.INK_SOFT, 0, "italic"))
		v.add_child(head)
		var row := C.row([_trade_mark(str(f.get("want", "")), "Wants"), FM.icon_rect("tri_right", 12),
			_trade_mark(str(f.get("offer", "")), "Offers")], 3)
		var infl: Array = f.get("infl", [])
		var prot := int(f.get("prot", -1))
		var rule := "Protectorate of %s" % C.civ(sh, prot) if prot >= 0 else "Nobody's protectorate yet: Influence 3, and more than anyone."
		var inf := FM.row([], 8)
		inf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var any := false
		for i in mini(infl.size(), sh.s.players.size()):
			if int(infl[i]) <= 0:
				continue
			any = true
			var civ := C.civ(sh, i)
			var said := "%s: Influence %d of 3\n%s" % [civ, int(infl[i]), rule]
			var one := FM.row([C.crest(civ, 20), C.dots(clampi(int(infl[i]), 0, 3), 3, "")], 2)
			inf.add_child(Bits.still(one, said))
		if not any:
			inf.add_child(C.dots(0, 3, "Influence: none yet\n%s" % rule))
		row.add_child(inf)
		if prot >= 0:
			var guard := FM.row([FM.icon_rect("hold", 18), C.crest(C.civ(sh, prot), 20)], 2)
			row.add_child(Bits.still(guard, rule))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		for rn: String in sh.s.v66["regions"]:
			if str(sh.s.regions.get(rn, {}).get("npc", "")) == name_ and (sh.e.look == null or sh.e.look.know(sh.me, rn) > 0):
				var at := rn
				var see := FM.button("Show", func(): sh.go(at), "btn", 13)
				see.name = "Show"
				row.add_child(see)
				break
		var deal := FM.button("Deal", func(): sh.open("deal", who), "btn", 13)
		deal.name = "Deal"
		row.add_child(deal)
		v.add_child(row)
		var tile := Bits.tile(v)
		tile.name = "Free_" + name_
		grid.add_child(tile)
	sh.body.add_child(grid)
