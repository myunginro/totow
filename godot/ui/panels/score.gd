## The Score popup: the race to the target, where every nation's points come from, the awards and our plan.
extends RefCounted

const Names := preload("res://ui/names.gd")
const Cards := preload("res://ui/unit_card.gd")

## source -> what earns it, in the rulebook's order
const SOURCES := {
	"Realm": "1 per 4 territories owned. Held.",
	"Development": "1 per 8 people. Held.",
	"Commerce": "1 per trade route you sent to another nation, up to 4. Held.",
	"Conquest": "2 per territory ceded to you in a peace. Held.",
	"Honours": "2 per Honours peace term. Kept.",
	"Wonders": "2 per wonder held, 3 if restored. Held.",
	"Estates": "2 when your own estate first reaches favour 5. Kept.",
	"Discovery": "1 per first landing on a coast, up to 3 (kept), and 1 per relic (held).",
	"Rifts": "1 per Rift closed outside your land. Kept.",
	"Renown": "1 at Renown 6, 2 at 9.",
	"Grand Army": "2 to the single leader in units.",
	"Grand Fleet": "2 to the single leader in warships.",
	"Grand Railway": "2 to the single leader in rail.",
	"Plan bonus": "1 per 2 points from your plan's sources, up to 3.",
	"Debt": "-1 per Debt Due you carry.",
}
## award -> what it counts, and its icon
const AWARD_UNIT := {"Grand Army": ["units", "infantry"], "Grand Fleet": ["warships", "ship"], "Grand Railway": ["rail", "m_road"]}


static func fill(g, box: Control, p: PlayerState) -> void:
	# keeps the right edge clear of the popup's scroll bar
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_right", 18)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	margin.add_child(page)
	var s: GameState = g.m.state
	var nations: Array = s.players.duplicate()
	nations.sort_custom(func(a, b): return [a.vp, a.renown, b.pid] > [b.vp, b.renown, a.pid])
	_race(g, page, p, nations)
	_sources(g, page, p, nations)
	_awards(g, page, p)
	_plan(g, page, p)


static func _target(g) -> int:
	return int(g.m.rules.q["targets"].get(str(g.m.state.seats), 18))


static func _race(g, box: Control, p: PlayerState, nations: Array) -> void:
	var s: GameState = g.m.state
	var target := _target(g)
	var line := "Round %d of %d" % [s.turn, s.rounds]
	var colour := FM.INK
	if s.over:
		line = "The game is over."
		colour = FM.RED
	elif s.stats.has("countdown_from"):
		var left: int = s.rounds - s.turn + 1
		line = "Countdown: %d round%s left" % [left, "" if left == 1 else "s"]
		colour = FM.RED
	var head := FM.row([FM.icon_rect("timer", 24), FM.label(line, 17, colour, "strong"),
		FM.icon_rect("vp", 24), FM.label("Race to %d" % target, 17, FM.INK, "strong")], 8)
	Cards._tip(head, "The first nation to %d points starts a %d-round countdown. The highest score wins, ties going to Renown." % [target, g.m.rules.q["countdown"]])
	box.add_child(head)
	var list := FM.table(4)
	box.add_child(list)
	for q in nations:
		list.add_child(FM.figure(g._emblem(q.civ), Vector2(30, 32)))
		var nm := FM.label(q.civ + (" (us)" if q == p else ""), 15, FM.INK, "strong" if q == p else "body")
		nm.custom_minimum_size.x = 230
		list.add_child(nm)
		var track := FM.meter(q.vp, target, q.color, Vector2(200, 16))
		track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(track)
		list.add_child(FM.label("%d of %d" % [q.vp, target], 16, FM.INK, "strong"))


static func _sources(g, box: Control, p: PlayerState, nations: Array) -> void:
	g._h(box, "Where the points come from", 20)
	var list := FM.table(1 + nations.size(), [], 8)
	list.headed = true
	box.add_child(list)
	list.add_child(FM.label("SOURCE", 14, FM.INK_SOFT, "strong"))
	for q in nations:
		var head := FM.figure(g._emblem(q.civ), Vector2(30, 32))
		head.tooltip_text = q.civ
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(head)
	for source in SOURCES:
		# a source nobody has scored from says nothing
		if nations.all(func(q): return int(q.vp_src.get(source, 0)) == 0):
			continue
		var name := FM.label(source, 15)
		name.tooltip_text = SOURCES[source]
		name.mouse_filter = Control.MOUSE_FILTER_PASS
		list.add_child(name)
		for q in nations:
			var n := int(q.vp_src.get(source, 0))
			list.add_child(_number("·" if n == 0 else str(n), FM.INK if n != 0 else FM.INK_SOFT, q == p))
	list.add_child(FM.label("Total", 15, FM.INK, "strong"))
	for q in nations:
		list.add_child(_number(str(q.vp), FM.INK, true))


static func _number(text: String, colour: Color, strong: bool) -> Label:
	var l := FM.label(text, 15, colour, "strong" if strong else "body")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func _awards(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var score = g.m.rules.score
	g._h(box, "Awards", 20)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 10)
	box.add_child(cards)
	for award in score.AWARDS:
		var counts: Array = s.players.map(func(q): return [score.measure(q.pid, award), q])
		counts.sort_custom(func(a, b): return a[0] > b[0])
		var best: int = counts[0][0]
		var leads := "Nobody yet"
		if best > 0:
			leads = "Tied: nobody scores" if counts[1][0] == best else ("We lead" if counts[0][1] == p else "%s leads" % Names.short(counts[0][1].civ))
		var v: VBoxContainer = Cards._plate(award)
		var plate: Control = v.get_meta("plate")
		plate.custom_minimum_size.x = 250
		plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		plate.size_flags_vertical = Control.SIZE_FILL
		cards.add_child(plate)
		Cards._count(v, AWARD_UNIT[award][1], leads, "%d points to the single leader in %s." % [g.m.rules.q["score"]["award"], AWARD_UNIT[award][0]],
			"%d pts" % g.m.rules.q["score"]["award"])
		# the three ahead, and us
		var shown: Array = counts.filter(func(c): return c[0] > 0).slice(0, 3)
		if not shown.any(func(c): return c[1] == p):
			shown.append(counts.filter(func(c): return c[1] == p)[0])
		for c in shown:
			var bar := Cards.Bar.new()
			bar.share = float(c[0]) / maxf(1.0, best)
			bar.col = c[1].color
			bar.custom_minimum_size = Vector2(0, 13)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var num := FM.label(str(c[0]), 16, FM.INK, "strong")
			num.custom_minimum_size.x = 26
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			var row := FM.row([FM.figure(g._emblem(c[1].civ), Vector2(24, 26)), bar, num], 6)
			row.tooltip_text = "%s: %d %s" % [c[1].civ, c[0], AWARD_UNIT[award][0]]
			v.add_child(row)


static func _plan(g, box: Control, p: PlayerState) -> void:
	var q: Dictionary = g.m.rules.q
	var sources: Array = q["plan_sources"].get(p.focus, [])
	g._h(box, "Our plan: %s" % p.focus.capitalize(), 20)
	var from := 0
	for source in sources:
		from += int(p.vp_src.get(source, 0))
	var per := int(q["score"]["plan_per"])
	var most := int(q["score"]["plan_max"])
	var bonus := int(p.vp_src.get("Plan bonus", 0))
	var bar := FM.meter(from, per * most, p.color, Vector2(260, 16))
	var next := "full" if bonus >= most else "%d more for the next" % ((bonus + 1) * per - from)
	var row := FM.row([FM.label(" + ".join(sources), 15, FM.INK, "strong"), bar,
		FM.icon_rect("vp", 22), FM.label("+%d" % bonus, 17, FM.INK, "strong"), FM.italic(next, 14)], 8)
	Cards._tip(row, "1 bonus point for every %d points from these, up to %d." % [per, most])
	box.add_child(row)
