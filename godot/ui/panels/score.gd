## The Score popup: our points by source, every nation's race to the target, the awards and our plan.
extends RefCounted

const Standing := preload("res://core/v65/standing.gd")
const Names := preload("res://ui/names.gd")
const Bits := preload("res://ui/bits.gd")

## source -> what earns it, in the rulebook's order
const SOURCES := {
	"Realm": "1 per %d territories owned. Held.",
	"Development": "1 per %d people. Held.",
	"Commerce": "1 per trade route you sent to another nation, up to 4. Held.",
	"Conquest": "2 per territory you Claimed and have held for 3 Upkeeps since.",
	"Honours": "2 per Honours peace term. Kept.",
	"City-states": "2 per free city whose seat we hold. Held.",
	"Wonders": "2 per wonder held, 3 if restored. Held.",
	"Estates": "2 when your own estate first reaches favour 5. Kept.",
	"Discovery": "1 per first landing on a coast, up to 3 (kept), and 1 per relic (held).",
	"Rifts": "1 per Rift closed outside your land. Kept.",
	"Reputation": "1 at Reputation 7, 2 at 9.",
	"Titles": "1 for each of these you hold: Pacifist, Peace Broker, Conqueror.",
	"Grand Army": "2 to the single leader in units, with 8 or more.",
	"Grand Fleet": "2 to the single leader in warships, with 3 or more.",
	"Grand Railway": "2 to the single leader in rail, with 6 or more.",
	"Plan bonus": "1 per 2 points from your plan's sources, up to 3.",
	"Debt": "-1 per Debt Due you carry.",
}
## source -> the score rule whose number its text takes
const PER := {"Realm": "realm_per", "Development": "people_per"}
## source -> [icon, colour of its stretch of a bar]; one not listed gets a crown
const LOOK := {"Realm": ["land", "6e7d45"], "Development": ["people", "8a6648"], "Commerce": ["trade", "c8972f"],
	"Conquest": ["occupied", "b4453a"], "Honours": ["honours", "d9b65c"], "City-states": ["walls", "7a5c74"], "Wonders": ["wonders", "72589a"],
	"Estates": ["estates", "4d7c74"], "Discovery": ["voyage", "3f5f86"], "Rifts": ["veil", "9a6fb0"], "Reputation": ["reputation", "93a865"],
	"Titles": ["favour", "b08a3e"],
	"Grand Army": ["infantry", "7d3b32"], "Grand Fleet": ["ship", "2c4560"], "Grand Railway": ["railway", "55504a"],
	"Plan bonus": ["upgrade", "b7794a"], "Debt": ["debt", "1c1a19"]}
const OTHER := ["vp", "8c929c"]
## title -> [icon on its medal, whether the world means it badly]
const TITLE_LOOK := {"Pacifist": ["peace", false], "Peace Broker": ["offer", false], "Merchant Prince": ["trade", false],
	"Militarist": ["infantry", false], "Conqueror": ["land", false], "Oathbreaker": ["broken", true], "Tyrant": ["burn", true]}
## award -> what it counts, and its icon
const AWARD_UNIT := {"Grand Army": ["units", "infantry"], "Grand Fleet": ["warships", "ship"], "Grand Railway": ["rail", "railway"]}


static func _earns(g, source: String) -> String:
	var text: String = SOURCES.get(source, "")
	return text % int(g.m.rules.q["score"][PER[source]]) if PER.has(source) else text


static func fill(g, box: Control, p: PlayerState) -> void:
	if g.m.rules.has_v65_rules():
		_campaign_standing(g, box, p)
		return
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	box.add_child(page)
	var nations: Array = g.m.state.players.duplicate()
	nations.sort_custom(func(a, b): return [a.vp, a.reputation, b.pid] > [b.vp, b.reputation, a.pid])
	_ours(g, page, p)
	_race(g, page, p, nations)
	_titles(g, page, p)
	_awards(g, page, p)


static func _campaign_standing(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var widths: Array = g._columns(box, [1.3, 1.0])
	var live: Control = widths[0]
	var record: Control = widths[1]
	var caption := "Round %d of %d" % [s.turn, s.rounds]
	if s.over:
		caption = "Final standing"
	elif s.stats.has("countdown_from"):
		caption = "Final session · %s" % caption
	live.add_child(FM.heading(caption, 22))
	var notes := {
		"Industry": "Powered plant output at secure sites.",
		"Prosperity": "Effective residents in secure territory.",
		"Commerce": "Local exports and transit income over two rounds.",
		"Sovereignty": "Secure holdings connected to the capital.",
	}
	for key: String in Standing.BENCHMARKS:
		var points := int(p.vp_src.get(key, 0))
		live.add_child(FM.row([FM.label(key, 16, FM.INK, "strong"), FM.meter(points, 20, FM.SLATE, Vector2(108, 8)),
			FM.label("%d / 20" % points, 15)], 8))
		live.add_child(FM.wrap(FM.label(notes[key], 14, FM.INK_SOFT), 0))
	record.add_child(FM.heading("Legacy · %d / 20" % p.vp_src.get("Legacy", 0), 22))
	for id: String in Standing.LEGACIES:
		var earned: bool = p.legacy.has(id)
		var line := FM.wrap(FM.label(Standing.LEGACIES[id], 14, FM.INK if earned else FM.INK_SOFT), 0)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		record.add_child(FM.row([FM.label("+5" if earned else "—", 16, FM.GREEN if earned else FM.INK_SOFT, "strong"), line], 8))
	record.add_child(FM.rule())
	var nations := s.players.duplicate()
	nations.sort_custom(func(a, b): return a.vp > b.vp)
	for q: PlayerState in nations:
		record.add_child(FM.row([FM.label(str(q.vp), 18, FM.INK, "strong"), FM.label(q.civ, 16)], 12))


static func _target(g) -> int:
	return int(g.m.rules.q["targets"].get(str(g.m.state.seats), 18))


static func _keys(sources: Dictionary) -> Array:
	var out: Array = SOURCES.keys().filter(func(k): return int(sources.get(k, 0)) != 0)
	out.append_array(sources.keys().filter(func(k): return not SOURCES.has(k) and int(sources[k]) != 0))
	return out


static func _stack(q: PlayerState, full: int, target: int, height: float) -> Stack:
	var bar := Stack.new()
	for k in _keys(q.vp_src):
		if int(q.vp_src[k]) > 0:
			bar.parts.append([int(q.vp_src[k]), Color(LOOK.get(k, OTHER)[1])])
	if bar.parts.is_empty() and q.vp > 0:      # points with no source noted
		bar.parts.append([q.vp, q.color])
	bar.full = full
	bar.target = target
	bar.custom_minimum_size = Vector2(200, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


static func _said(q: PlayerState) -> String:
	var parts: Array = _keys(q.vp_src).map(func(k): return "%s %d" % [k, q.vp_src[k]])
	return "%s: %d points\n%s" % [q.civ, q.vp, " · ".join(parts)]


static func _scale(g) -> int:
	var most := _target(g)
	for q in g.m.state.players:
		var sum := 0
		for k in q.vp_src:
			sum += maxi(0, int(q.vp_src[k]))
		most = maxi(most, maxi(q.vp, sum))
	return most


## Our points: the total, one bar by source, and each source as a swatch with its icon and number. The plan bonus beside.
static func _ours(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var target := _target(g)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var total := FM.row([FM.icon_rect("vp", 34), FM.title("%d" % p.vp, 30)], 4)
	var clock := FM.row([FM.icon_rect("timer", 24), Bits.figure_text("%d/%d" % [s.turn, s.rounds], 16)], 4)
	var clock_tip := "Round %d of %d." % [s.turn, s.rounds]
	if s.over:
		clock_tip = "The game is over."
	elif s.stats.has("countdown_from"):
		var left: int = s.rounds - s.turn + 1
		clock = FM.row([FM.icon_rect("timer", 30), Bits.figure_text("%d" % left, 22, FM.RED)], 4)
		clock_tip = "Countdown: %d round%s left" % [left, "" if left == 1 else "s"]
	Bits.still(clock, clock_tip)
	var race := FM.row([FM.icon_rect("score", 26), Bits.figure_text(str(target), 18)], 4)
	Bits.still(race, "Race to %d. The first nation to %d points starts a %d-round countdown. The highest score wins, ties going to Reputation." % [target, target, g.m.rules.q["countdown"]])
	var bar := _stack(p, _scale(g), target, 28)
	v.add_child(FM.row([Bits.still(total, _said(p)), Bits.still(FM.row([bar], 0), Bits.Box.wrapped(_said(p))), race, clock], 14))
	v.get_child(0).get_child(1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var legend := Bits.flow([], 6)
	for k in _keys(p.vp_src):
		var look: Array = LOOK.get(k, OTHER)
		var sw := ColorRect.new()
		sw.color = Color(look[1])
		sw.custom_minimum_size = Vector2(7, 24)
		var n := int(p.vp_src[k])
		legend.add_child(Bits.chip([sw, FM.icon_rect(look[0], 24), Bits.figure_text(str(n) if n > 0 else "−%d" % -n, 16, FM.RED if n < 0 else FM.INK)],
			"%s: %d\n%s" % [k, n, _earns(g, k)]))
	if legend.get_child_count() == 0:
		legend.add_child(Bits.chip([FM.icon_rect("vp", 22), Bits.figure_text("0", 16, FM.INK_SOFT)], "No points yet."))
	var plan := _plan(g, p)
	var under := FM.row([legend], 10)
	if plan != null:
		under.add_child(plan)
	v.add_child(under)
	box.add_child(Bits.tile(v))


static func _plan(g, p: PlayerState) -> Control:
	var q: Dictionary = g.m.rules.q
	var sources: Array = q["plan_sources"].get(p.focus, [])
	if sources.is_empty():
		return null
	var from := 0
	for source in sources:
		from += int(p.vp_src.get(source, 0))
	var per := int(q["score"]["plan_per"])
	var most := int(q["score"]["plan_max"])
	var bonus := int(p.vp_src.get("Plan bonus", 0))
	var items: Array = [FM.icon_rect("upgrade", 26)]
	for source in sources:
		items.append(FM.icon_rect(LOOK.get(source, OTHER)[0], 22))
	items.append(FM.meter(from, per * most, p.color, Vector2(90, 13)))
	items.append(FM.icon_rect("vp", 20))
	items.append(Bits.figure_text("%d/%d" % [bonus, most], 15))
	var next := "full" if bonus >= most else "%d more for the next" % ((bonus + 1) * per - from)
	var c := Bits.chip(items, "Our plan: %s. 1 bonus point for every %d points from %s, up to %d. %d so far, %s." % [
		p.focus.capitalize(), per, " and ".join(sources), most, from, next])
	c.name = "Plan"
	return c


## The nations as bars to the target line, each in its colour's crest, the stretches by source.
static func _race(g, box: Control, p: PlayerState, nations: Array) -> void:
	var target := _target(g)
	var full := _scale(g)
	var list := VBoxContainer.new()
	list.name = "Race"
	list.add_theme_constant_override("separation", 3)
	box.add_child(list)
	for q in nations:
		var crest := FM.figure(g._emblem(q.civ), Vector2(30, 32))
		var nm := FM.label(q.civ, 14, FM.INK, "strong" if q == p else "body")
		nm.custom_minimum_size.x = 170
		nm.clip_text = true
		var mark := ColorRect.new()
		mark.color = q.color
		mark.custom_minimum_size = Vector2(5, 26)
		var num := Bits.figure_text(str(q.vp), 18)
		num.custom_minimum_size.x = 30
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var gauge := Bits.reputation(q.reputation, "")
		var held := FM.row([], 1)
		held.custom_minimum_size.x = 46
		for t in q.titles:
			held.add_child(Bits.medal(TITLE_LOOK[t][0], true, 0.0, 20, TITLE_LOOK[t][1]))
		var row := FM.row([mark, crest, nm, gauge, held, _stack(q, full, target, 20), num], 8)
		var names := "" if q.titles.is_empty() else "\nCalled " + " and ".join(q.titles)
		list.add_child(Bits.still(row, Bits.Box.wrapped(_said(q) + "\nReputation %d of 10" % q.reputation + names + ("\n(us)" if q == p else ""))))


## Our titles as medals: gold when held, else a ring for how far along we are.
static func _titles(g, box: Control, p: PlayerState) -> void:
	var row := HBoxContainer.new()
	row.name = "Titles"
	row.add_theme_constant_override("separation", 6)
	var rep := VBoxContainer.new()
	rep.add_theme_constant_override("separation", 4)
	rep.alignment = BoxContainer.ALIGNMENT_CENTER
	var head := FM.row([FM.icon_rect("reputation", 30), Bits.figure_text("%d/10" % p.reputation, 18)], 4)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	rep.add_child(head)
	rep.add_child(Bits.reputation(p.reputation, "", Vector2(100, 12)))
	var rep_tile := Bits.tile(rep)
	rep_tile.name = "Reputation"
	rep_tile.size_flags_horizontal = Control.SIZE_FILL
	Bits.still(rep_tile, Bits.Box.wrapped("Reputation %d of 10. It scores 1 at 7 and 2 at 9, and breaks ties. At 3 or less anyone may attack at no cost, and no estate likes a deal with such a nation." % p.reputation))
	row.add_child(rep_tile)
	for t in g.m.rules.titles.view(p):
		var look: Array = TITLE_LOOK[t["name"]]
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		var medal := Bits.medal(look[0], t["held"], float(t["progress"]) / maxf(1.0, t["need"]), 40, look[1])
		v.add_child(medal)
		var name := FM.label(t["name"], 12, FM.INK if t["held"] else FM.INK_SOFT, "strong")
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name.custom_minimum_size = Vector2(70, 34)
		v.add_child(name)
		var at := FM.label("%d/%d" % [t["progress"], t["need"]], 12, FM.INK_SOFT)
		at.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(at)
		var tile := Bits.tile(v, t["held"])
		tile.name = t["name"]
		tile.add_theme_stylebox_override("panel", FM.box("panel_single", 4, 6, FM.SKY.lightened(0.45) if t["held"] else Color.WHITE))
		Bits.still(tile, Bits.Box.wrapped("%s%s\nEarned by: %s.\nWhile held: %s. You hold at most two, the two earned last." % [t["name"], " (ours)" if t["held"] else "", t["earn"], t["text"]]))
		row.add_child(tile)
	box.add_child(row)


## Each award as a medal: its icon, who leads, their number against ours.
static func _awards(g, box: Control, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var score = g.m.rules.score
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 8)
	box.add_child(cards)
	var worth := int(g.m.rules.q["score"]["award"])
	for award in score.AWARDS:
		var unit: Array = AWARD_UNIT.get(award, ["", "honours"])
		var counts: Array = s.players.map(func(q): return [score.measure(q.pid, award), q])
		counts.sort_custom(func(a, b): return a[0] > b[0])
		var best: int = counts[0][0]
		var tied: bool = best > 0 and counts[1][0] == best
		var leads := "Nobody yet"
		if best > 0:
			leads = "Tied: nobody scores" if tied else ("We lead" if counts[0][1] == p else "%s leads" % counts[0][1].civ)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		var title := FM.title(award, 16)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(title)
		var pic := FM.icon_rect(unit[1], 46)
		var prize := FM.row([pic, FM.icon_rect("vp", 22), Bits.figure_text("+%d" % worth, 16)], 4)
		prize.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(prize)
		var who: Control
		if best <= 0:
			who = Bits.figure_text("—", 18, FM.INK_SOFT)
		elif tied:
			who = FM.icon_rect("cross", 24)
		else:
			who = FM.figure(g._emblem(counts[0][1].civ), Vector2(32, 34))
		var ours: int = score.measure(p.pid, award)
		var cmp := FM.row([who, Bits.figure_text(str(best), 22), FM.italic("/", 16), FM.figure(g._emblem(p.civ), Vector2(24, 26)),
			Bits.figure_text(str(ours), 18, FM.GREEN.darkened(0.25) if best > 0 and ours == best and not tied else FM.INK)], 6)
		cmp.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(cmp)
		var said: Array = ["%s: %d points to the single leader in %s. %s." % [award, worth, unit[0], leads]]
		for c in counts:
			if c[0] > 0 or c[1] == p:
				said.append("%s %d" % [c[1].civ, c[0]])
		var tile := Bits.tile(v, best > 0 and not tied and counts[0][1] == p)
		tile.name = award
		Bits.still(tile, Bits.Box.wrapped("\n".join(said)))
		cards.add_child(tile)


## Stretches laid end to end on a scale of `full`, with a line at the target.
class Stack extends Control:
	var parts: Array = []        # [[points, colour]]
	var full := 18
	var target := 18

	func _draw() -> void:
		var r := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		draw_rect(r, FM.SHADE)
		var x := r.position.x
		for part in parts:
			var w: float = r.size.x * float(part[0]) / maxf(1.0, full)
			draw_rect(Rect2(x, r.position.y, w, r.size.y), part[1])
			draw_line(Vector2(x + w, r.position.y), Vector2(x + w, r.end.y), FM.PAPER, 1.5)
			x += w
		var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
		FM.Ink.poly(get_canvas_item(), pts, FM.INK, 1.2)
		var at := r.position.x + r.size.x * float(target) / maxf(1.0, full)
		draw_line(Vector2(at - 1.0, 0), Vector2(at - 1.0, size.y), FM.RED, 2.5)
