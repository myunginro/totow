## Playing a card that does a region action without the region's card: what it asks for, in the side panel, with the
## same boxes as the region card's own actions. Picks live in game.gd `budget` (settling in `settle_picks`); lands and
## regions can also be clicked on the map. Every check is rules.check_play.
extends RefCounted

const Bits := preload("res://ui/bits.gd")
const PickBox := preload("res://ui/pick_box.gd")
const Expand := preload("res://ui/panels/expand.gd")
const Names := preload("res://ui/names.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const Box := preload("res://ui/choice_box.gd")
const DOES_ICONS := {"levy": "levy", "muster": "muster", "expand": "expand", "develop": "develop", "any": "options"}
const HEADINGS := {"E": "East", "NE": "North-east", "NW": "North-west", "W": "West", "SW": "South-west", "SE": "South-east"}
const ACTION_ICONS := {"levy": ["levy", "Levy"], "muster": ["muster", "Muster"], "expand": ["expand", "Expand"],
	"voyage": ["voyage", "Voyage"], "develop": ["develop", "Develop"], "caravan": ["route", "Caravan"]}


## The card's effect if this view plays it, else {}.
static func effect(g, c: String) -> Dictionary:
	if not c.begins_with("C:") or c.begins_with("C:" + Rules.RITE):
		return {}
	var e: Dictionary = g.m.rules.card_effect(g.m.state.players[g.me], c.substr(2))
	return e if e.has("act") or e.has("survey") else {}


static func takes(g, c: String) -> bool:
	return not effect(g, c).is_empty()


static func active(g) -> bool:
	return g.picked.begins_with("C:") and g._my_turn() and g.m.active().pid == g.me and takes(g, g.picked)


## Why the card can't be played at all, or "".
static func why(g, p: PlayerState, c: String) -> String:
	var rules = g.m.rules
	var e := effect(g, c)
	var tries: Array = []
	if e.has("survey"):
		for r in g.m.state.owned(g.me):
			for pair in rules._develop_choices(p, r):
				tries.append(pair.merged({"region": r["name"]}))
	else:
		tries = rules._act_choices(p, e)
	var said := "Nothing to do with this card right now."
	for i in tries.size():
		var out: Dictionary = rules.check_play(p, c, "card", tries[i])
		if out["why"] == "":
			return ""
		if i == 0:
			said = out["why"]
	return said


## The drag box and the panel's way in: one entry that picks the card up.
static func entry(g, p: PlayerState, c: String) -> Dictionary:
	var no := why(g, p, c)
	var d: Dictionary = Content.table("CARDS4").get(c.substr(2), {})
	var act := Callable()
	if no == "":
		act = func():
			g.picked = c
			g.picked_i = g._held_cards(g.m.state.players[g.me]).find(c)
			g.refresh()
	return {"label": "Play", "help": d.get("text", "") if no == "" else no, "cost": -1 if g.m.rules.has_v65_rules() else g.m.rules.card_cost(p, c, "card"), "price": {},
		"why": no, "act": act, "icon": DOES_ICONS.get(d.get("does", ""), "develop")}


static func fill(g, box: Control, p: PlayerState) -> void:
	var c: String = g.picked
	var e := effect(g, c)
	if e.has("survey"):
		_regions(g, box, p, c, func(rn): return _survey_why(g, p, rn), func(rn):
			g.develop_pop.open(c, rn)
			g.refresh())
		return
	match e["act"]:
		"overproduce":
			_lands(g, box, p, c)
		"monopoly":
			_goods(g, box, p, c, e)
		"levy":
			_regions(g, box, p, c)
			_play(g, box, p, c, "levy", "Levy", {"region": g.budget["region"]} if g.budget.has("region") else {})
		"muster":
			_regions(g, box, p, c, func(rn): return _muster_why(g, p, c, rn), func(rn): _muster(g, p, c, e, rn))
		"expand":
			if not g.budget.has("aimed"):       # the free land must be on the screen to be chosen there
				g.budget["aimed"] = true
				g._show_aims.call_deferred()
			Expand.fill(g, box, p)
		"voyage":
			_headings(g, box, p, c)
		"plans":
			var see := int(e.get("see", g.m.rules.q["develop"]["see"]))
			box.add_child(_count("card", "×%d" % see, "You see %d plans and build one." % see))
			_regions(g, box, p, c, func(rn): return g.m.rules.check_play(p, c, "card", {"region": rn})["why"])
			_play(g, box, p, c, "develop", "Draw plans", {"region": g.budget["region"]} if g.budget.has("region") else {})
		"caravan":
			var any := false
			for plan: Dictionary in g.m.rules.plays_for(p, c):
				var dest: Dictionary = plan["arg"].get("dest", {})
				if dest.is_empty():
					continue
				any = true
				var where: String = Names.territory(g.m.state, dest["to"])
				var origin: String = g.nice(plan["arg"]["region"])
				g._option_row(box, g._entry(p, c, "%s → %s" % [origin, where], "card", plan["arg"],
					"ship" if dest["sea"] else "route"))
			if not any:
				g._line(box, "Choose a Market or Harbour with access to a trading partner.", 15, FM.INK_SOFT)
		"rail":
			_regions(g, box, p, c, func(rn): return g.m.rules.check_play(p, c, "card", {"region": rn})["why"], Callable(),
				func(rn): return _crossing(g, rn))
			_play(g, box, p, c, "railway", "Lay Rail", {"region": g.budget["region"]} if g.budget.has("region") else {})
		"progress":
			progress(g, box, p, c)


static func _count(icon: String, text: String, tip: String) -> Control:
	var row := Bits.count(icon, text, tip, FM.INK, 26)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	return row


static func _keep(g, key: String, value: Variant, clears := []) -> void:
	g.budget[key] = value
	for k in clears:
		g.budget.erase(k)
	g.refresh()


## A box for each region of ours. `run` overrides choosing it; `why_of` shuts it; `extra_of` adds a row.
static func _regions(g, box: Control, p: PlayerState, c: String, why_of := Callable(), run := Callable(), extra_of := Callable()) -> void:
	var grid := PickBox.grid(3)
	grid.name = "Regions"
	for r in g.m.state.owned(g.me):
		var rn: String = r["name"]
		var d := {"chosen": g.budget.get("region", "") == rn, "width": 118.0, "why": why_of.call(rn) if why_of.is_valid() else "",
			"run": run.bind(rn) if run.is_valid() else func(): _keep(g, "region", rn, ["first", "second", "first_i", "second_i"])}
		if extra_of.is_valid():
			var more: Array = extra_of.call(rn)
			d["extra"] = more[0]
			d["said"] = [more[1]]
		grid.add_child(PickBox.region(g, rn, d))
	box.add_child(grid)


static func _crossing(g, rn: String) -> Array:
	var r: Dictionary = g.m.state.regions[rn]
	var n: int = g.m.rules.dev.unrailed(r).filter(func(t): return not g.m.state.occ.has(t)).size()
	var row := FM.row([FM.icon_rect("railway", 22), FM.label("×%d" % n, 14, FM.INK, "strong")], 2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	return [row, "Rail would cross %d territor%s" % [n, "y" if n == 1 else "ies"]]


static func _muster_why(g, p: PlayerState, c: String, rn: String) -> String:
	var war = g.m.rules.war
	var said := "Nothing can be raised here."
	var first := true
	for t in war.roster(p, false) + war.roster(p, true):
		var out: Dictionary = g.m.rules.check_play(p, c, "card", {"region": rn, "units": [t]})
		if out["why"] == "":
			return ""
		if first:
			said = out["why"]
			first = false
	return said


static func _muster(g, p: PlayerState, c: String, e: Dictionary, rn: String) -> void:
	var places: int = int(e["most"]) if e.has("most") and int(e["most"]) > 0 else g.m.rules.ppl.muster_cap(p, g.m.state.regions[rn])
	g.budget["region"] = rn
	g.muster_pop.open(c, rn, places)
	g.refresh()


static func _survey_why(g, p: PlayerState, rn: String) -> String:
	var r: Dictionary = g.m.state.regions[rn]
	var said := ""
	for pair in g.m.rules._develop_choices(p, r):
		var out: Dictionary = g.m.rules.check_play(p, g.picked, "card", pair.merged({"region": rn}))
		if out["why"] == "":
			return ""
		if said == "":
			said = out["why"]
	return said


## The button that sends it, shut with the reason while something is missing.
static func _play(g, box: Control, p: PlayerState, c: String, icon: String, word: String, arg: Dictionary) -> void:
	var rules = g.m.rules
	var entry: Dictionary = g._entry(p, c, word, "card", arg)
	var missing: String = "Choose first." if arg.is_empty() else entry["why"]
	var b := Bits.act(icon, word, func(): g._play_card(c, "card", arg), {"why": missing, "cost": entry["cost"],
		"price": {} if arg.is_empty() else entry["price"], "width": 150.0, "tip": word})
	b.name = "Play"
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not arg.is_empty():
		if entry.get("project", false):
			Bits.marked(b, "building", "Not enough Works: a project.", 20)
		g.foresee(b, func(): return g._play_deeds(entry))
	box.add_child(b)


## Overproduction: every territory by what it gives now.
static func _lands(g, box: Control, p: PlayerState, c: String) -> void:
	var grid := PickBox.grid(2)
	grid.name = "Targets"
	var tids: Array = g.m.rules.territories_of(g.me)
	tids.sort()
	for t in tids:
		var tid: String = t
		grid.add_child(PickBox.land(g, tid, {"chosen": g.budget.get("tid", "") == tid,
			"why": g.m.rules.check_play(p, c, "card", {"tid": tid})["why"], "run": func(): _keep(g, "tid", tid)}))
	box.add_child(grid)
	_play(g, box, p, c, "levy", "Overwork", {"tid": g.budget["tid"]} if g.budget.has("tid") else {})
	if tids.size() > 4:       # the button stays in sight above a long list
		box.move_child(box.get_child(box.get_child_count() - 1), grid.get_index())


## Crown Monopoly: each good with what it would bring.
static func _goods(g, box: Control, p: PlayerState, c: String, e: Dictionary) -> void:
	var row := Bits.flow([], 6)
	row.name = "Goods"
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	for k in Content.table("LAND")["goods"]:
		var good: String = k
		var makers: int = g.m.rules._makers(p, good).size()
		if makers == 0:
			continue
		var n: int = mini(makers, int(e["max"]))
		var b := Bits.act(Box.GOODS.get(good, good), "+%d" % n, func(): _keep(g, "good", good),
			{"chosen": g.budget.get("good", "") == good, "width": 74.0,
				"tip": "%s: %d of your territories make it. +%d %s." % [Bits.word_of(good), makers, n, Bits.word_of(good)]})
		b.name = "Good_" + good
		row.add_child(b)
	box.add_child(row)
	_play(g, box, p, c, "levy", "Claim it", {"good": g.budget["good"]} if g.budget.has("good") else {})


## Royal Charter: a heading from each harbour region.
static func _headings(g, box: Control, p: PlayerState, c: String) -> void:
	for r in g.m.state.owned(g.me):
		var rn: String = r["name"]
		var all: Array = g.m.rules.settle.headings(p, r)
		if all.is_empty():
			continue
		box.add_child(Bits.still(FM.row([FM.icon_rect("ship", 22), FM.label(g.nice(rn), 15, FM.INK, "strong")], 5)))
		var row := Bits.flow([], 6)
		for k in all:
			var h: String = k
			var b := Bits.act("voyage", HEADINGS.get(h, h), func(): _keep(g, "heading", [rn, h]),
				{"chosen": g.budget.get("heading", []) == [rn, h], "px": 30})
			b.name = "Sail %s %s" % [rn, h]
			row.add_child(b)
		box.add_child(row)
	var at: Array = g.budget.get("heading", [])
	_play(g, box, p, c, "voyage", "Send", {} if at.is_empty() else {"region": at[0], "heading": at[1]})


# ------------------------------------------------------------------ Royal Progress
## Every [action, arg] the region allows, by action.
static func _choices(g, p: PlayerState, rn: String) -> Dictionary:
	var r: Dictionary = g.m.state.regions[rn]
	var out := {}
	for x in g.m.rules._region_choices(p, r):
		if x[0] == "caravan" and not x[1].has("dest"):
			continue
		if x[0] == "expand" and x[1]["tids"].is_empty():
			continue
		if x[0] == "muster":       # only what this region can raise, and each once
			var t: String = x[1]["units"][0]
			var war = g.m.rules.war
			var sea: bool = UnitCard.data(t).get("sea", false)
			if (war.muster_site(p, r, t) == "" if sea else war.why_not_raise(p, r, t) != "") or out.get("muster", []).has(x[1]):
				continue
		if x[0] == "develop" and x[1]["what"] == "fort":       # a Fort on each place it may stand
			for t in r["terr"]:
				if g.m.rules.dev.check(p, r, "fort", t)["why"] == "":
					out.get_or_add("develop", []).append({"what": "fort", "tid": t})
			continue
		out.get_or_add(x[0], []).append(x[1])
	return out


## A region, then two different things to do there.
static func progress(g, box: Control, p: PlayerState, c: String) -> void:
	_regions(g, box, p, c)
	var rn: String = g.budget.get("region", "")
	if not g.m.state.regions.has(rn):
		return
	var all := _choices(g, p, rn)
	var picked: Array = []
	for key in ["first", "second"]:
		var row := Bits.flow([FM.title("1" if key == "first" else "2", 24)], 5)
		row.name = key.capitalize()
		var other: String = g.budget.get("second" if key == "first" else "first", "")
		for a in ACTION_ICONS:
			if not all.has(a):
				continue
			var action: String = a
			var b := Bits.act(ACTION_ICONS[a][0], "", func(): _keep(g, key, action, [key + "_i"]),
				{"chosen": g.budget.get(key, "") == action, "px": 32, "width": 50.0, "tip": ACTION_ICONS[a][1],
					"why": "Two different actions." if other == action else ""})
			b.name = "%s_%s" % [key, action]
			row.add_child(b)
		box.add_child(row)
		var act: String = g.budget.get(key, "")
		if not all.has(act):
			continue
		var list: Array = all[act]
		var i: int = 0 if list.size() == 1 else int(g.budget.get(key + "_i", -1))
		if list.size() > 1:
			box.add_child(_args(g, p, key, act, list, i))
		if i >= 0 and i < list.size():
			picked.append([act, list[i]])
	var arg := {}
	if picked.size() == 2:
		arg = picked[0][1].duplicate(true)
		arg.merge({"region": rn, "action": picked[0][0], "then": {"action": picked[1][0], "arg": picked[1][1]}}, true)
	_play(g, box, p, c, "card", "Play", arg)


## Which one of an action's choices: units as pictures, land as boxes, the rest as icons with a word.
static func _args(g, p: PlayerState, key: String, action: String, list: Array, chosen: int) -> Control:
	var row := Bits.flow([], 5)
	row.name = key.capitalize() + "Args"
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	for i in list.size():
		var arg: Dictionary = list[i]
		var at := i
		var run := func(): _keep(g, key + "_i", at)
		var b: Button
		match action:
			"muster":
				var t: String = arg["units"][0]
				var pic := FM.figure(UnitCard.picture(t), Vector2(44, 40))
				b = Bits.act("muster", "", run, {"pic": pic, "chosen": i == chosen, "width": 52.0,
					"tip": UnitCard.data(t).get("title", t)})
			"expand":
				b = PickBox.land(g, arg["tids"][0], {"chosen": i == chosen, "run": run, "width": 112.0})
			"voyage":
				b = Bits.act("voyage", HEADINGS.get(arg["heading"], arg["heading"]), run, {"chosen": i == chosen, "px": 26})
			"develop":
				var what: String = arg["what"]
				var word: String = g.DEVELOP[what][0] if what != "fort" else "Fort"
				b = Bits.act(g.DEVELOP[what][1], word, run, {"chosen": i == chosen, "px": 26,
					"tip": word if what != "fort" else "Fort on " + g._tname(arg["tid"])})
			_:
				var to: String = arg["dest"]["to"]
				b = Bits.act("ship" if arg["dest"]["sea"] else "route", "%d" % (i + 1), run,
					{"chosen": i == chosen, "px": 26, "tip": "Route to " + g._tname(to)})
		b.name = "%s_arg%d" % [key, i]
		row.add_child(b)
	return row


# ------------------------------------------------------------------ the map
## A click on land while the card is up. True if it was taken.
static func map_click(g, rn: String, tid: String) -> bool:
	if not active(g) or g.muster_pop.sheet != null or g.develop_pop.sheet != null:
		return false
	var p: PlayerState = g.m.state.players[g.me]
	var c: String = g.picked
	var e := effect(g, c)
	if e.get("act", "") == "overproduce":
		if tid == "" or g.m.rules.check_play(p, c, "card", {"tid": tid})["why"] != "":
			return false
		_keep(g, "tid", tid)
		return true
	var r: Dictionary = g.m.state.regions.get(rn, {})
	if e.get("act", "") in ["monopoly", "expand", "voyage"] or r.get("owner", -1) != g.me:
		return false
	if e.has("survey"):
		if _survey_why(g, p, rn) == "":
			g.develop_pop.open(c, rn)
			g.refresh()
	elif e["act"] == "muster":
		if _muster_why(g, p, c, rn) == "":
			_muster(g, p, c, e, rn)
	else:
		_keep(g, "region", rn, ["first", "second", "first_i", "second_i"])
	return true


## The land to light while the card is up.
static func sites(g) -> Array:
	var e := effect(g, g.picked)
	var p: PlayerState = g.m.state.players[g.me]
	if e.get("act", "") == "overproduce":
		if g.budget.has("tid"):
			return [g.budget["tid"]]
		return g.m.rules.territories_of(g.me).filter(func(t): return g.m.rules.check_play(p, g.picked, "card", {"tid": t})["why"] == "")
	var rn: String = g.budget.get("region", "")
	return g.m.state.regions[rn]["terr"].keys() if g.m.state.regions.has(rn) else []
