## The round's battles, one at a time, before anything else of the new round: who fought, what each side lost and
## what came of it. The sheet's argument is list(); what a seat may not know is cut by View.battle_seen().
extends RefCounted

const C := preload("res://ui/v66/sheets/common.gd")
const Bits := preload("res://ui/bits.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const View := preload("res://core/net/view.gd")
const WIDE := 760.0
const SIDE_W := 320.0


## The battles of the last round that pid may be told of, its own first. `seen` says whether a hex or a sea is in
## sight (for those it took no part in). Each is a copy with "own" and "after": what followed it.
static func list(s: GameState, pid: int, seen: Callable) -> Array:
	var own: Array = []
	var others: Array = []
	for i in s.playback.size():
		var e: Dictionary = s.playback[i]
		if not (e["t"] in ["battle", "sea_battle"]) or not e.has("sides"):
			continue
		var mine: bool = View.fought_in(e, pid)
		if not mine and not seen.call(e.get("hex", e.get("sea", ""))):
			continue
		var x := View.battle_seen(e, pid)
		x["own"] = mine
		x["after"] = _after(s, i)
		(own if mine else others).append(x)
	return own + others


## What the events after this battle say of it: which beaten armies fell back or gave up, and who took the land.
static func _after(s: GameState, at: int) -> Dictionary:
	var e: Dictionary = s.playback[at]
	var out := {"fell": {}, "taken": -1}
	if e["t"] != "battle":
		return out
	var beaten: Array = e["sides"]["def" if e["won"] else "att"].map(func(x): return x["id"])
	var winners: Array = e["sides"]["att"].map(func(x): return x["owner"])
	for i in range(at + 1, s.playback.size()):
		var f: Dictionary = s.playback[i]
		if f["t"] == "retreat" and f["army"] in beaten and not out["fell"].has(f["army"]):
			out["fell"][f["army"]] = not f.get("cover", []).is_empty()      # false: it surrendered
		elif f["t"] == "occupy" and e["won"] and f["tid"] == e["tid"] and f["by"] in winners:
			out["taken"] = f["by"]
	return out


static func _at(sh) -> int:
	return clampi(int(sh.ui.get("i", 0)), 0, maxi(0, _all(sh).size() - 1))


static func _all(sh) -> Array:
	return sh.arg if sh.arg is Array else []


static func title(sh) -> String:
	var all := _all(sh)
	if all.is_empty():
		return "Battle"
	var e: Dictionary = all[_at(sh)]
	if e["t"] == "sea_battle":
		return "Battle of %s" % C.Names.place(str(e["sea"]))
	return "Battle of %s" % C.Names.territory(sh.s, str(e.get("tid", "")))


static func build(sh) -> void:
	var all := _all(sh)
	if all.is_empty():
		C.empty(sh.body, "No battle to tell of.")
		_foot(sh, {}, 0, 0)
		return
	var i := _at(sh)
	var e: Dictionary = all[i]
	var mine := _my_side(sh, e)
	var won_side: String = "att" if e["won"] else "def"
	var word: String = "%s wins" % _nation(sh, e["sides"][won_side][0]["owner"])
	var tint: Color = FM.INK
	if mine != "":
		word = "Victory" if mine == won_side else "Defeat"
		tint = FM.GREEN if mine == won_side else FM.RED
	var verdict := FM.title(word, 40, tint)
	verdict.name = "Outcome"
	verdict.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sh.body.add_child(verdict)

	var chance: float = clampf(float(e["odds"]), 0.0, 1.0)
	var bar := Bits.odds(chance, 0.0, 1.0 - chance, Vector2(240, 18))
	bar.name = "Odds"
	bar.tooltip_text = "The attacker had a %d%% chance" % roundi(chance * 100)
	var odds := C.row([bar], 10)
	odds.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.body.add_child(odds)

	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 12)
	for side in ["att", "def"]:
		two.add_child(_side(sh, e, side, side == mine))
	sh.body.add_child(two)

	var said := _followed(sh, e)
	if said != "":
		var l := C.line(said, 16, FM.INK, "italic")
		l.name = "After"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sh.body.add_child(l)
	_foot(sh, e, i, all.size())


static func _foot(sh, e: Dictionary, i: int, count: int) -> void:
	var foot := C.row([], 8)
	foot.alignment = BoxContainer.ALIGNMENT_END
	var tid := str(e.get("tid", ""))
	if e.get("t", "") == "battle" and sh.s.T.has(tid):
		var see := FM.button("Show on map", func():
			sh.t.set("_looking", tid)      # the report waits while the player looks
			sh.go(tid, "site", tid)
			if sh.t.has_method("say"):
				sh.t.say("Close the panel to go on."), "btn", 15)
		see.name = "Show"
		foot.add_child(see)
	if i + 1 < count:
		var more := FM.button("Next battle (%d of %d)" % [i + 2, count], func():
			sh.ui["i"] = i + 1
			sh._later(), "btn_slate")
		more.name = "Next"
		foot.add_child(more)
	else:
		var done := FM.button("Continue", sh.close, "btn_slate")
		done.name = "Confirm"
		foot.add_child(done)
	sh.foot.add_child(foot)


static func _my_side(sh, e: Dictionary) -> String:
	for side in ["att", "def"]:
		if e["sides"][side].any(func(x): return View._is_seat(x["owner"], sh.me)):
			return side
	return ""


static func _nation(sh, owner: Variant) -> String:
	if owner is String:
		return C.Names.kingdom(owner)
	var pid := int(owner)
	return sh.s.players[pid].civ if pid >= 0 and pid < sh.s.players.size() else "Raiders"


static func _side(sh, e: Dictionary, side: String, mine: bool) -> Control:
	var v := C.column(6)
	v.custom_minimum_size.x = SIDE_W
	var entries: Array = e["sides"][side]
	var owner: Variant = entries[0]["owner"]
	var seat: bool = not owner is String and int(owner) >= 0 and int(owner) < sh.s.players.size()
	var flag := ColorRect.new()
	flag.color = sh.s.players[int(owner)].color if seat else FM.INK_SOFT
	flag.custom_minimum_size.y = 6
	v.add_child(flag)
	v.add_child(C.row([C.text(_nation(sh, owner), 19, FM.INK, 0, "strong"),
		C.text("Attacker" if side == "att" else "Defender", 14, FM.INK_SOFT, 0, "italic")], 10))
	for x: Dictionary in entries:
		_army(sh, v, e, x)
	var edges: Array = e.get("edges", {}).get(side, [])
	if mine and not edges.is_empty():
		var chips := C.wrapped_row(6)
		chips.name = "Edges_" + side
		for edge: Array in edges:
			var n := int(edge[1])
			chips.add_child(Bits.chip([Bits.figure_text("%s %+d" % [edge[0], n], 14, FM.GREEN if n > 0 else FM.RED)],
				"%+d on the odds" % n))
		v.add_child(chips)
	var tile := Bits.tile(v)
	tile.name = "Side_" + side
	tile.size_flags_vertical = Control.SIZE_FILL
	return tile


## One army or fleet of a side: its units (one's own by picture, a rival's as counters) and what it lost.
static func _army(sh, into: Control, e: Dictionary, x: Dictionary) -> void:
	if x.has("garrison"):
		var g := roundi(float(x["garrison"]))
		into.add_child(Bits.count("walls", str(g), "Garrison, strength %d\nThe town's own defenders." % g, FM.INK, 20))
		return
	var sea: bool = e["t"] == "sea_battle"
	var own: bool = View._is_seat(x["owner"], sh.me)
	if str(x.get("name", "")) != "":
		into.add_child(C.line(str(x["name"]), 16))
	var n := int(x["ships" if sea else "n"])
	var lost := int(x["lost"])
	var units := C.wrapped_row(4)
	units.name = "Units%d" % int(x["id"])
	if own and not sea:
		var gone: Array = x["lost_units"].duplicate()
		for t: String in x["units"]:
			var chip := UnitCard.chip(t)
			if gone.has(t):
				gone.erase(t)
				_strike(chip)
			units.add_child(chip)
	else:
		for k in n:
			var box := Counter.new()
			box.custom_minimum_size = Vector2(36, 36)
			box.icon = FM.icon("ship" if sea else "infantry")
			box.tooltip_text = "Ship" if sea else "Unit"
			box.mouse_filter = Control.MOUSE_FILTER_PASS
			if k >= n - lost:
				box.name = "Lost%d" % k
				_strike(box)
			units.add_child(box)
	into.add_child(units)
	var what := "ship" if sea else "unit"
	var said := "Lost %d of %d %s%s, %d left" % [lost, n, what, "" if n == 1 else "s", n - lost]
	var tally := C.row([Bits.count("ship" if sea else "men", "%d/%d" % [n - lost, n], said, FM.RED if lost > 0 else FM.INK, 20)], 8)
	tally.name = "Tally%d" % int(x["id"])
	if x["gone"]:
		tally.add_child(C.text("Destroyed", 16, FM.RED, 0, "strong"))
	into.add_child(tally)


## Grey it out and cross it through.
static func _strike(c: Control) -> void:
	c.modulate = Color(1, 1, 1, 0.55)
	var cross := Cross.new()
	cross.name = "Cross"
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(cross)


static func _followed(sh, e: Dictionary) -> String:
	var after: Dictionary = e.get("after", {})
	var out: Array = []
	var fell: Dictionary = after.get("fell", {})
	if not fell.is_empty():
		var who := _nation(sh, e["sides"]["def" if e["won"] else "att"][0]["owner"])
		out.append("%s %s." % [who, "fell back" if fell.values().has(true) else "surrendered"])
	if int(after.get("taken", -1)) >= 0:
		out.append("%s takes %s." % [_nation(sh, after["taken"]), C.Names.territory(sh.s, str(e["tid"]))])
	elif not e["won"] and e.get("t", "") == "battle" and int(e.get("def", 0)) < 0:
		out.append("The town holds.")
	return " ".join(out)


class Counter extends Control:
	var icon: Texture2D

	func _draw() -> void:
		var r := Rect2(Vector2.ONE, size - Vector2(2, 2))
		draw_rect(r, FM.SHADE)
		if icon != null:
			draw_texture_rect(icon, r.grow(-3), false)
		draw_rect(r, FM.INK, false, 1.3)


class Cross extends Control:
	func _draw() -> void:
		draw_line(Vector2(3, 3), size - Vector2(3, 3), FM.RED, 3.0, true)
		draw_line(Vector2(size.x - 3, 3), Vector2(3, size.y - 3), FM.RED, 3.0, true)
