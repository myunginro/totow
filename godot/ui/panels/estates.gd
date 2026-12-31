## The estates side by side: favour, what each likes and hates, the objective it has set and what comes of it.
extends RefCounted

const Bits := preload("res://ui/bits.gd")
const ModelPic := preload("res://ui/model_pic.gd")

const MOOD_TINT := {"Rebellious": FM.RED, "Restive": FM.GOLD, "Content": FM.SLATE, "Loyal": FM.GREEN, "Devoted": FM.GREEN}
## what moves an estate -> its icons
const EVENT_ICONS := {"treaty_signed": ["peace"], "peace_signed": ["peace"], "treaty_kept": ["alliance"], "word_broken": ["broken"],
	"territory_gained": ["land"], "territory_lost": ["occupied"], "rift_closed": ["veil"], "issue_resolved": ["resolve"],
	"rite_cast_in": ["rite"], "battle_won": ["war"], "battle_lost": ["war"], "upkeep_peace": ["timer", "peace"],
	"warship_built": ["ship"], "sea_battle_won": ["patrol"], "harbour_blockaded": ["embargo"], "route_opened": ["route"],
	"route_cut": ["cutoff"], "war_with_partner": ["war", "trade"], "built": ["develop"], "paid": ["gold"], "grain_spare": ["grain"],
	"hunger": ["hungry"], "turned_restless": ["restless"], "occupied": ["occupied"], "razed": ["raze"], "operation_won": ["agent"],
	"intrigue_exposed": ["sight", "agent"], "rail_built": ["railway"], "mustered": ["muster"], "coast_landed": ["voyage"]}
const UNKNOWN_EVENT := ["estates"]
## what patronage or rebellion changes -> [icons, how its number is written: "+" as it is, "-" turned round, "x2"]
const EFFECTS := {"security": [["hold", "agent"], "+"], "upkeep_gold": [["timer", "gold"], "+"], "upkeep_works": [["timer", "works"], "+"],
	"upkeep_Materiel": [["timer", "steel"], "+"], "expand_off": [["expand", "works"], "-"], "resolve_off": [["resolve", "gold"], "-"],
	"muster_off": [["muster", "works"], "-"], "muster_double": [["muster"], "x2"], "ship_off": [["ship", "works"], "-"],
	"develop_off": [["develop", "works"], "-"], "build_off": [["building", "works"], "-"], "route_slots": [["route"], "+"],
	"route_pay": [["route", "gold"], "+"], "dispatch_plus": [["card"], "+"], "attack": [["strength", "agent"], "+"]}


static func fill(g, box: Control, p: PlayerState) -> void:
	var rules: Dictionary = Content.table("ESTATES")
	box.add_child(_neglect(g.m.state.turn, rules))
	var row := HBoxContainer.new()
	row.name = "EstateTiles"
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for e in g.m.rules.est.view(p):
		row.add_child(_estate(g, p, e, int(rules["max"])))


## The next check for neglect: an hourglass, the rounds left, a falling mark.
static func _neglect(turn: int, rules: Dictionary) -> Control:
	var every := int(rules["neglect_every"])
	var next := ceili(maxi(turn, 1) / float(every)) * every
	if next > int(rules["neglect_last"]):
		return Bits.still(FM.row([FM.icon_rect("timer", 22), FM.italic("no more checks", 14)], 4), "No more checks for neglect.")
	var left := next - turn
	var r := FM.row([FM.icon_rect("timer", 22), Bits.figure_text("now" if left == 0 else str(left)), FM.icon_rect("favour", 22), FM.icon_rect("down", 18)], 4)
	r.alignment = BoxContainer.ALIGNMENT_END
	return Bits.still(r, "An estate left unserved loses favour at the check in round %d (%s)." % [next,
		"this round" if left == 0 else "in %d round%s" % [left, "" if left == 1 else "s"]])


static func _estate(g, p: PlayerState, e: Dictionary, most: int) -> Control:
	var est = g.m.rules.est
	var name: String = e["estate"]
	var d: Dictionary = est.data(name)
	var obj: Dictionary = p.objectives[name]
	var waiting: bool = obj["id"] == ""
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var pc := Bits.tile(v, waiting)
	pc.name = name
	pc.custom_minimum_size.x = 0

	var tall: float = 84.0 if g.get_viewport_rect().size.y >= 800.0 else 62.0
	var pic := FM.figure(ArtMap.estate(name), Vector2(tall, tall))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	var title := FM.title(name, 17)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.custom_minimum_size = Vector2(150, 30)
	v.add_child(title)

	var pips: Control = load("res://ui/estates_bar.gd").Pips.new()
	pips.favour = e["favour"]
	pips.tint = FM.RED if int(e["favour"]) <= 1 else MOOD_TINT[e["mood"]]
	pips.custom_minimum_size = Vector2(14.0 * most, 16)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fav := FM.row([FM.icon_rect("favour", 20), pips], 4)
	fav.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Bits.still(fav, "Favour %d of %d · %s" % [e["favour"], most, e["mood"]]))

	v.add_child(_taste("up", "Likes: " + e["like"], d["like"]))
	v.add_child(_taste("down", "Hates: " + e["hate"], d["hate"]))
	v.add_child(FM.rule())

	if waiting:
		var w := FM.row([FM.icon_rect("honours", 30), Bits.figure_text("Reward!", 16, FM.GREEN.darkened(0.3))], 4)
		w.alignment = BoxContainer.ALIGNMENT_CENTER
		w.custom_minimum_size.y = 80
		v.add_child(Bits.still(w, "A reward is waiting for your choice."))
	else:
		var node: Dictionary = d["tree"]["nodes"][obj["id"]]
		var want: Array = load("res://ui/estates_bar.gd").want(node["need"])
		var goal := VBoxContainer.new()
		goal.add_theme_constant_override("separation", 2)
		var head := FM.row([FM.icon_rect(want[0], 30), Bits.figure_text(want[1], 14)], 4)
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		goal.add_child(head)
		var bar := FM.row([FM.meter(e["progress"], e["need"], FM.GREEN, Vector2(96, 13)), Bits.figure_text("%d/%d" % [e["progress"], e["need"]])], 6)
		bar.alignment = BoxContainer.ALIGNMENT_CENTER
		goal.add_child(bar)
		v.add_child(Bits.still(goal, "Objective: " + e["objective"]))
		var prizes := HFlowContainer.new()
		prizes.alignment = FlowContainer.ALIGNMENT_CENTER
		prizes.add_theme_constant_override("h_separation", 3)
		prizes.add_theme_constant_override("v_separation", 3)
		prizes.custom_minimum_size.y = 36
		var rewards: Array = est.rewards(p, name, node) if g.m.rules.has_v65_rules() else node["rewards"]
		for r in rewards:
			prizes.add_child(_reward(g, r))
		v.add_child(prizes)

	v.add_child(FM.rule())
	var bad: bool = e["mood"] == "Rebellious"
	v.add_child(_standing("up", d["patronage"]["effect"], "Devoted (patronage)%s: %s" % [", yours now" if e["patron"] else "", e["patronage"]], e["patron"], false))
	v.add_child(_standing("down", d["grievance"].get("rebellious", {}), "%s: %s" % ["Rebellious now" if bad else "If Rebellious", e["penalty"]], bad, true))
	return pc


## Likes or hates: a rising or falling mark, then what does it.
static func _taste(mark: String, tip: String, taste: Dictionary) -> Control:
	var events: Variant = taste["event"]
	var row := FM.row([FM.icon_rect(mark, 18)], 3)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var seen: Array = []
	for ev in (events if events is Array else [events]):
		var icons: Array = EVENT_ICONS.get(ev, UNKNOWN_EVENT)
		var match_: Dictionary = taste.get("match", {})
		if ev == "built" and match_.get("family", "") == "rider":
			icons = ["upgrade"]
		for i in icons:
			if not seen.has(i):
				seen.append(i)
				row.add_child(FM.icon_rect(i, 26))
		for type in match_.get("type", []):
			var t := FM.figure(FM.place(type), Vector2(24, 24))
			row.add_child(t)
	row.custom_minimum_size.y = 28
	return Bits.still(row, tip)


static func _reward(g, r: Dictionary) -> Control:
	var tip: String = "Reward, one of: " + g.m.rules.est.reward_text(r)
	var items: Array = []
	match r["type"]:
		"res":
			for k in r["res"]:
				items.append(FM.icon_rect(Bits.Box.GOODS.get(k, k), 24))
				items.append(Bits.figure_text(str(int(r["res"][k]))))
		"card":
			items = [FM.icon_rect("card", 26), FM.icon_rect("plus", 12)]
		"upgrade":
			items = [FM.icon_rect("upgrade", 26)]
			if int(r.get("n", 1)) > 1:
				items.append(Bits.figure_text("×%d" % int(r["n"])))
		"remove":
			items = [FM.icon_rect("card", 26), FM.icon_rect("minus", 12)]
		"develop":
			items = [FM.icon_rect("develop", 26)]
		"unlock":
			var t := ArtMap.tex("buildings", r["id"])
			var model: String = g.m.rules.dev.data(r["id"]).get("model", "")
			if t != null:
				items = [FM.figure(t, Vector2(30, 30))]
			elif model != "":
				items = [ModelPic.of(model, 30)]
			else:
				items = [FM.icon_rect("building", 26)]
		"energy":
			items = [FM.icon_rect("energy", 26), FM.icon_rect("plus", 12)]
		_:
			items = [FM.icon_rect("honours", 26)]
	return Bits.chip(items, tip)


## The Devoted bonus or the Rebellious penalty: framed in colour while it holds, faint while it doesn't.
static func _standing(mark: String, effect: Dictionary, tip: String, live: bool, bad: bool) -> Control:
	var row := FM.row([FM.icon_rect("favour", 20), FM.icon_rect(mark, 14)], 2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for key in effect:
		var n := int(effect[key])
		var bits: PackedStringArray = String(key).split(":")
		if bits[0] == "strike" and bits.size() > 1:
			row.add_child(FM.figure(FM.place(bits[1]), Vector2(26, 26)))
			row.add_child(FM.icon_rect("idle", 24))
			continue
		var how: Array = EFFECTS.get(key, [["short"], "+"])
		for i in how[0]:
			row.add_child(FM.icon_rect(i, 22))
		var said := "×2"
		if how[1] != "x2":
			var shown: int = -n if how[1] == "-" else n
			said = "+%d" % shown if shown > 0 else "−%d" % -shown
		row.add_child(Bits.figure_text(said, 15, FM.RED if bad else FM.INK))
	var c := Bits.chip([row], tip, (FM.RED if bad else FM.GREEN).lightened(0.75) if live else Color.WHITE)
	if not live:
		row.modulate.a = 0.6
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c
