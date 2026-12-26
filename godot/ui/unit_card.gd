## Stat cards for units, ships, armies and fleets: a name plate, the traits that matter as short labels, a headcount,
## and a ruled bar for every number. Every label here stands for a rule; nothing is flavour.
extends RefCounted

const Portrait := preload("res://ui/general_portrait.gd")
const Names := preload("res://ui/names.gd")
const War := preload("res://core/v4/war.gd")
const Words := preload("res://ui/panels/words.gd")
const PeopleView := preload("res://ui/people_view.gd")
const W := 276.0

## The most each bar shows.
const FULL := {"power": 10.0, "move": 8.0, "sight": 5.0, "strength": 40.0, "siege": 4.0, "width": 5.0, "dug": 3.0, "eats": 6.0,
	"guns": 4.0, "hull": 10.0, "speed": 3.0, "carry": 6.0, "all_guns": 24.0, "all_hull": 60.0, "all_carry": 24.0}
## tag: [good, label, what it does]
const TRAITS := {
	"cavalry": [true, "Far-sighted", "The army sees one hex farther."],
	"spotter": [true, "Spotter", "+1 edge in battle, and the army sees one hex farther."],
	"artillery": [true, "Breaches walls", "Speeds up a siege."],
	"sapper": [true, "Undermines walls", "Speeds up a siege."],
	"marine": [true, "Lands fighting", "An army of marines lands without a penalty."],
	"mountain": [true, "Mountaineers", "An army of these crosses hills and mountains at 1 move a hex."],
	"rail_only": [false, "Bound to the rails", "Moves only along rail."],
	"magic": [false, "Needs the Veil", "Can't be raised once the Veil has failed."],
}
const ROLE_ICON := {"Horse": "cavalry", "Scout": "cavalry", "Gun": "artillery", "Engine": "landship", "Mage": "mages", "Engineer": "works"}
const ROLE_ART := {"Horse": "Cuirassiers", "Scout": "Uhlans", "Gun": "Artillery", "Engine": "Landship", "Mage": "Battle Wizards",
	"Engineer": "Sappers", "Guard": "Grenadiers", "Light": "Jager", "Militia": "Levy", "Marine": "Marines"}
const GOODS_ICON := {"works": "works", "gold": "gold", "Grain": "grain", "Materiel": "steel", "Luxuries": "lux", "Fuel": "fuel"}


static func data(t: String) -> Dictionary:
	return Content.table("UNITS4").get(t, {})


static func picture(t: String) -> Texture2D:
	var d := data(t)
	if d.get("sea", false):
		return ArtMap.ship(t)
	var own := ArtMap.tex("units", t)
	return own if own != null else ArtMap.tex("units", ROLE_ART.get(d.get("role", ""), "Conscripts"))


static func role_icon(t: String) -> String:
	return "ship" if data(t).get("sea", false) else ROLE_ICON.get(data(t).get("role", ""), "infantry")


# ------------------------------------------------------------------ cards
static func unit(t: String, hp := 10.0, merc := false) -> Control:
	var d := data(t)
	var v := _plate(d.get("title", t))
	_kind(v, role_icon(t), d.get("role", ""))
	var pic := picture(t)
	if pic != null:
		v.add_child(_art(pic, 104))
	var traits: Array = []
	for tag in d.get("tags", []):
		if TRAITS.has(tag):
			traits.append(TRAITS[tag])
	var upkeep: Dictionary = d.get("upkeep", {})
	if not upkeep.is_empty():
		traits.append([false, "Needs %s" % Words.goods(upkeep), "Paid at each Upkeep. Without it, half power and move."])
	if merc:
		traits.append([false, "Mercenary", "Costs 1 Gold each Upkeep and deserts if unpaid."])
	_traits(v, traits)
	var sea: bool = d.get("sea", false)
	if hp < 10.0:
		_health(v, hp / 10.0, "%d%%" % roundi(hp * 10.0))
	if sea:
		_stat(v, "s_guns", "Guns", d["guns"], FULL["guns"], "What it hits with.")
		_stat(v, "s_hull", "Hull", d["hull"], FULL["hull"], "The hits it takes to sink.")
		_stat(v, "ship", "Speed", d["speed"], FULL["speed"], "Seas crossed in a round.")
		if d.has("carry"):
			_stat(v, "s_carry", "Carries", d["carry"], FULL["carry"], "Units it can land.")
	else:
		_stat(v, "s_power", "Power", d.get("power", 0), FULL["power"], "Its share of the army's strength.")
		_stat(v, "s_move", "Move", d.get("move", 0), FULL["move"], "An army moves as fast as its slowest unit.")
		_stat(v, "s_sight", "Sight", MiniHex.sight_of({"units": [{"t": t}]}), FULL["sight"], "Hexes seen around it.")
	var price := {"works": d.get("works", 0)}
	price.merge(d.get("goods", {}))
	_price(v, price)
	return v.get_meta("plate")


## An army. `full` = false for a rival's: only its size shows, never what is in it.
## `tight` 1 or 2: the card for the side panel, on one screen (2 on a low one).
static func army(rules, a: Dictionary, full := true, title := "", tight := 0) -> Control:
	var s: GameState = rules.s
	var who: PlayerState = s.players[a["owner"]]
	var units: Array = a["units"]
	var g: Dictionary = a.get("general", {})
	var v := _plate(title if title != "" else ("Army of %s" % Names.place(a["reg"])), tight)
	if not full:
		_kind(v, "infantry", who.civ)
		_count(v, "s_men", "%d unit%s" % [units.size(), "" if units.size() == 1 else "s"], "")
		_stat(v, "s_width", "Frontage", s.mhex.footprint(a).size(), FULL["width"], "Hexes it stands on.")
		_stat(v, "s_dug", "Entrenched", int(a.get("dug", 0)), FULL["dug"], "Edge in defence, one for each round dug in.")
		v.add_child(_note("What they are, your scouts can't tell."))
		return v.get_meta("plate")
	var traits: Array = []
	for key in ["spec", "vet"]:
		if g.get(key, "") != "":
			traits.append([true, g[key], Content.table("GENERALS4")[g[key]]["text"]])
	if units.any(func(u): return Terrain.has_tag(u["t"], "spotter")):
		traits.append(TRAITS["spotter"])
	if a.has("siege"):
		var walls: int = rules.war.walls(a["siege"]["tid"])
		traits.append([true, "Besieging %d of %d" % [a["siege"]["progress"], walls], "The walls fall when progress matches them."])
	var cold: Array = units.filter(func(u): return u.get("cold", false))
	if not cold.is_empty():
		var lack: String = PeopleView.lacking(rules, a["owner"], _upkeep_of(cold))
		traits.append([false, "%d idle: no %s" % [cold.size(), lack], "Half power and move until their running costs are paid."])
	if units.any(func(u): return u.get("merc", false)):
		traits.append([false, "Mercenaries", "1 Gold each at Upkeep; they desert if unpaid."])
	if tight > 0:
		_army_tight(rules, v, a, traits, tight)
		return v.get_meta("plate")
	# the general, with what the army can do beside the portrait
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 1)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if g.get("name", "") != "":
		side.add_child(FM.wrap(FM.label("Gen. " + g["name"], 16, FM.INK, "strong"), 0))
	_trait_rows(side, traits)
	v.add_child(FM.row([Portrait.make(g.get("spec", ""), int(a["id"]), who.color, Vector2(82, 98)), side], 10))
	var cap: int = rules.war.army_cap(a)
	_count(v, "s_men", "%d of %d units" % [units.size(), cap], "Units in the army, and the most it can hold.", "Battles won: %d" % int(g.get("wins", 0)))
	_health(v, units.size() / float(cap), "")
	_morale(v, a)
	var help := int(Terrain.has_spec(a, "Sapper"))
	for u in units:
		help += int(Terrain.has_tag(u["t"], "artillery") or Terrain.has_tag(u["t"], "sapper"))
	_stat(v, "s_power", "Strength", rules.war.strength(units), FULL["strength"], "The power of all its units.")
	_stat(v, "s_move", "Move", rules.ter.army_mp(a), FULL["move"], "Set by its slowest unit.")
	_stat(v, "s_sight", "Sight", MiniHex.sight_of(a), FULL["sight"], "Hexes seen around it, one more from high ground.")
	_stat(v, "s_siege", "Siege", 1 + mini(help, int(Content.table("WAR")["siege_bonus_max"])), FULL["siege"], "Walls brought down each round.")
	_stat(v, "s_width", "Frontage", s.mhex.footprint(a).size(), FULL["width"], "Hexes it stands on.")
	_stat(v, "s_dug", "Entrenched", int(a.get("dug", 0)), FULL["dug"], "Edge in defence, one for each round dug in.")
	_stat(v, "s_eat", "Grain eaten", units.size() * (0.25 if Terrain.has_spec(a, "Quartermaster") else 0.5), FULL["eats"], "Each Upkeep; the total for all your armies is rounded up.", true)
	_running(v, units)
	_roster(v, units)
	return v.get_meta("plate")


## The army on one screen: portrait beside name, strength of numbers and traits; the numbers in two columns.
static func _army_tight(rules, v: Control, a: Dictionary, traits: Array, tight: int) -> void:
	var units: Array = a["units"]
	var g: Dictionary = a.get("general", {})
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 1)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if g.get("name", "") != "":
		var name := FM.label("Gen. " + g["name"], 16 if tight == 1 else 14, FM.INK, "strong")
		name.name = "GeneralLabel"
		var line := FM.row([name], 6)
		line.name = "NameRow"
		side.add_child(line)
	_trait_rows(side, traits)
	var cap: int = rules.war.army_cap(a)
	var bar := Bar.new()
	bar.share = units.size() / float(cap)
	bar.col = FM.GREEN if bar.share > 0.6 else (FM.GOLD if bar.share > 0.3 else FM.RED)
	bar.custom_minimum_size = Vector2(60, 11)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var count := FM.row([FM.icon_rect("s_men", 20), FM.label("%d/%d" % [units.size(), cap], 15, FM.INK, "strong"), bar], 6)
	_tip(count, "%d of %d units\nUnits in the army, and the most it can hold. Battles won: %d." % [units.size(), cap, int(g.get("wins", 0))])
	side.add_child(count)
	var colour: Color = rules.s.players[a["owner"]].color
	var face := Vector2(64, 76) if tight == 1 else Vector2(46, 55)
	v.add_child(FM.row([Portrait.make(g.get("spec", ""), int(a["id"]), colour, face), side], 8))
	_morale(v, a)
	var help := int(Terrain.has_spec(a, "Sapper"))
	for u in units:
		help += int(Terrain.has_tag(u["t"], "artillery") or Terrain.has_tag(u["t"], "sapper"))
	var grid := _stats_grid(v)
	_cell(grid, "s_power", "Strength", rules.war.strength(units), FULL["strength"], "The power of all its units.")
	_cell(grid, "s_move", "Move", rules.ter.army_mp(a), FULL["move"], "Set by its slowest unit.")
	_cell(grid, "s_sight", "Sight", MiniHex.sight_of(a), FULL["sight"], "Hexes seen around it, one more from high ground.")
	_cell(grid, "s_siege", "Siege", 1 + mini(help, int(Content.table("WAR")["siege_bonus_max"])), FULL["siege"], "Walls brought down each round.")
	_cell(grid, "s_width", "Frontage", rules.s.mhex.footprint(a).size(), FULL["width"], "Hexes it stands on.")
	_cell(grid, "s_dug", "Entrenched", int(a.get("dug", 0)), FULL["dug"], "Edge in defence, one for each round dug in.")
	_cell(grid, "s_eat", "Grain eaten", units.size() * (0.25 if Terrain.has_spec(a, "Quartermaster") else 0.5), FULL["eats"], "Each Upkeep; the total for all your armies is rounded up.", true)
	_needs(grid, units)
	_roster(v, units, 58 if tight == 1 else 46)


static func _stats_grid(v: Control) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)
	v.add_child(grid)
	return grid


## One number in a narrow column: icon, number, bar; the word is in the tooltip.
static func _cell(grid: Control, icon: String, label: String, value, full: float, tip: String, bad := false) -> void:
	_stat(grid, icon, "", value, full, "%s\n%s" % [label, tip], bad)
	var row: Control = grid.get_child(grid.get_child_count() - 1)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.get_child(1).hide()
	row.get_child(3).size_flags_horizontal = Control.SIZE_EXPAND_FILL


## The running costs as icons, in the grid's last place.
static func _needs(grid: Control, units: Array) -> void:
	var sum := _upkeep_of(units)
	if sum.is_empty():
		return
	var row := FM.row([FM.icon_rect("timer", 20)], 4)
	for k in sum:
		row.add_child(FM.icon_rect(GOODS_ICON.get(k, "works"), 20))
		row.add_child(FM.label("%d" % sum[k], 15, FM.INK, "strong"))
	_tip(row, "Needs %s each Upkeep." % Words.goods(sum))
	grid.add_child(row)


static func fleet(rules, f: Dictionary, full := true, tight := 0) -> Control:
	var s: GameState = rules.s
	var ships: Array = f["ships"]
	var who: String = "Pirates" if f["owner"] < 0 else s.players[f["owner"]].civ
	var v := _plate("Fleet in %s" % Names.place(f["sea"]), tight)
	if tight == 0 or not full:      # in the panel the lit order says the mission
		_kind(v, "ship", who if not full else "On %s" % f["mission"])
		_count(v, "ship", "%d ship%s" % [ships.size(), "" if ships.size() == 1 else "s"], "")
	if not full:
		v.add_child(_note("What they are, your lookouts can't tell."))
		return v.get_meta("plate")
	var now := 0.0
	var sum := {"guns": 0.0, "hull": 0.0, "carry": 0}
	var speed := 9
	for x in ships:
		var d := data(x["t"])
		now += float(x["hp"]) / 10.0
		sum["guns"] += float(d["guns"]) * float(x["hp"]) / 10.0
		sum["hull"] += float(d["hull"]) * float(x["hp"]) / 10.0
		sum["carry"] += int(d.get("carry", 0))
		speed = mini(speed, int(d["speed"]))
	_health(v, now / maxf(1.0, ships.size()), "%d%% afloat" % roundi(100.0 * now / maxf(1.0, ships.size())))
	if tight > 0:
		var grid := _stats_grid(v)
		_cell(grid, "s_guns", "Guns", sum["guns"], FULL["all_guns"], "What the fleet hits with.")
		_cell(grid, "s_hull", "Hull", sum["hull"], FULL["all_hull"], "The hits it takes to sink it all.")
		_cell(grid, "ship", "Speed", (speed if speed < 9 else 0) + int(f.get("boost", 0)), FULL["speed"], "Seas crossed in a round, set by its slowest ship.")
		_cell(grid, "s_carry", "Carries", sum["carry"], FULL["all_carry"], "Units it can land.")
		_needs(grid, ships)
		_roster(v, ships, 58 if tight == 1 else 46)
		return v.get_meta("plate")
	_stat(v, "s_guns", "Guns", sum["guns"], FULL["all_guns"], "What the fleet hits with.")
	_stat(v, "s_hull", "Hull", sum["hull"], FULL["all_hull"], "The hits it takes to sink it all.")
	_stat(v, "ship", "Speed", (speed if speed < 9 else 0) + int(f.get("boost", 0)), FULL["speed"], "Seas crossed in a round, set by its slowest ship.")
	_stat(v, "s_carry", "Carries", sum["carry"], FULL["all_carry"], "Units it can land.")
	_running(v, ships)
	_roster(v, ships)
	return v.get_meta("plate")


## A small picture of a unit with its number and, when hurt, its health; hovering shows the full card.
static func chip(t: String, hp := 10.0, merc := false, n := 1, cold := false) -> Control:
	var c := Chip.new()
	c.t = t
	c.hp = hp
	c.merc = merc
	c.n = n
	c.cold = cold
	c.pic = picture(t)
	c.custom_minimum_size = Vector2(58, 58)
	c.tooltip_text = data(t).get("title", t)
	return c


# ------------------------------------------------------------------ parts
static func _plate(title: String, tight := 0) -> VBoxContainer:
	var pc := PanelContainer.new()
	var frame: StyleBox = FM.box("panel", 16, [16, 10, 7][tight])
	if tight > 0:       # the supply line keeps clear of the corners
		frame = frame.duplicate()
		frame.content_margin_bottom += 8
	pc.add_theme_stylebox_override("panel", frame)
	pc.custom_minimum_size.x = W
	pc.set_meta("card", true)       # its icons' tips stand at its edge (ui/tips.gd)
	pc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	pc.add_child(v)
	v.set_meta("plate", pc)
	var l := FM.title(title, [23, 20, 18][tight])
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	if tight == 0:
		var o := Flourish.new()
		o.custom_minimum_size.y = 9
		v.add_child(o)
	return v


static func _kind(v: Control, icon: String, text: String) -> void:
	var row := FM.row([_medal(icon), FM.italic(text, 17, FM.INK)], 7)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)


static func _medal(icon: String) -> Control:
	var c := Medal.new()
	c.icon = FM.icon(icon)
	c.custom_minimum_size = Vector2(30, 30)
	return c


static func _art(t: Texture2D, h: float) -> Control:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size.y = h
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func _rule(v: Control) -> void:
	v.add_child(FM.rule())


static func _traits(v: Control, list: Array) -> void:
	if list.is_empty():
		return
	_rule(v)
	_trait_rows(v, list)


static func _trait_rows(v: Control, list: Array) -> void:
	for x in list:
		var mark := Mark.new()
		mark.good = x[0]
		mark.custom_minimum_size = Vector2(16, 18)
		var row := FM.row([mark, FM.label(x[1], 16, (FM.GREEN if x[0] else FM.RED).darkened(0.25))], 6)
		_tip(row, x[2])
		v.add_child(row)


static func _count(v: Control, icon: String, text: String, tip: String, right := "") -> void:
	_rule(v)
	var row := FM.row([FM.icon_rect(icon, 24), FM.label(text, 17, FM.INK, "strong")], 6)
	if right != "":
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		row.add_child(FM.italic(right, 15))
	_tip(row, tip)
	v.add_child(row)
	_rule(v)


static func _health(v: Control, share: float, text: String) -> void:
	var b := Bar.new()
	b.share = share
	b.text = text
	b.col = FM.GREEN if share > 0.6 else (FM.GOLD if share > 0.3 else FM.RED)
	b.custom_minimum_size = Vector2(0, 20 if text != "" else 13)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(b)


## One line: icon, label, number, bar. `bad`: more is worse.
static func _stat(v: Control, icon: String, label: String, value, full: float, tip: String, bad := false) -> void:
	var x := float(value)
	var name_l := FM.label(label, 16)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var num := FM.label(str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x, 17, FM.INK if x > 0.0 else FM.INK_SOFT, "strong")
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	num.custom_minimum_size.x = 34
	var b := Bar.new()
	b.share = clampf(x / full, 0.0, 1.0)
	var worth := 1.0 - b.share if bad else b.share
	b.col = FM.RED if worth <= 0.25 else (FM.GOLD if worth <= 0.6 else FM.GREEN)
	b.custom_minimum_size = Vector2(72, 11)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := FM.row([FM.icon_rect(icon, 22), name_l, num, b], 7)
	_tip(row, tip)
	v.add_child(row)


static func _price(v: Control, price: Dictionary) -> void:
	_rule(v)
	var row := FM.row([], 4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in price:
		if int(price[k]) > 0:
			row.add_child(FM.icon_rect(GOODS_ICON.get(k, "works"), 22))
			row.add_child(FM.label("%d  " % int(price[k]), 16, FM.INK, "strong"))
	_tip(row, "What it costs to raise, before discounts.")
	v.add_child(row)


## Three marks, shown once morale has slipped.
static func _morale(v: Control, a: Dictionary) -> void:
	var morale := int(a.get("morale", 3))
	if morale >= 3:
		return
	var name_l := FM.label("Morale", 16)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := FM.row([FM.icon_rect("morale", 22), name_l], 7)
	for i in 3:
		var b := Bar.new()
		b.share = 1.0 if i < morale else 0.0
		b.col = FM.GOLD if morale == 2 else FM.RED
		b.custom_minimum_size = Vector2(26, 13)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	_tip(row, "%s-%d in battle. At 0, a unit deserts each round. A fed army gets 1 back a round." % [
		"Hungry. " if a.get("hungry", 0) > 0 else "", 3 - morale])
	v.add_child(row)


## What these units need between them.
static func _upkeep_of(units: Array) -> Dictionary:
	var sum := {}
	for u in units:
		var need: Dictionary = data(u["t"]).get("upkeep", {})
		for k in need:
			sum[k] = sum.get(k, 0) + int(need[k])
	return sum


## The running costs of an army or fleet, if it has any.
static func _running(v: Control, units: Array) -> void:
	var sum := _upkeep_of(units)
	if not sum.is_empty():
		v.add_child(_note("Needs %s each Upkeep." % Words.goods(sum)))


## The units of an army or fleet: one chip for each kind, hurt ones on their own.
static func _roster(v: Control, units: Array, px := 58) -> void:
	_rule(v)
	var kinds := {}
	for u in units:
		var k := [u["t"], snappedf(float(u["hp"]), 0.1), u.get("merc", false), u.get("cold", false)]
		kinds[k] = kinds.get(k, 0) + 1
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	for k in kinds:
		var c := chip(k[0], k[1], k[2], kinds[k], k[3])
		c.custom_minimum_size = Vector2(px, px)
		flow.add_child(c)
	v.add_child(flow)


static func _note(text: String) -> Label:
	var l := FM.wrap(FM.italic(text, 15), 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func _tip(c: Control, text: String) -> void:
	c.tooltip_text = text
	c.mouse_filter = Control.MOUSE_FILTER_PASS if text != "" else Control.MOUSE_FILTER_IGNORE
	for x in c.get_children():
		if x is Control:
			x.mouse_filter = Control.MOUSE_FILTER_IGNORE


# ------------------------------------------------------------------ drawn pieces
## A ruled gauge: a dark trough, a watercolour fill with a lighter crest, ticks at the quarters.
class Bar extends Control:
	var share := 1.0
	var col := FM.GREEN
	var text := ""

	func _draw() -> void:
		var r := Rect2(Vector2.ONE, size - Vector2(2, 2))
		draw_rect(r, FM.INK.lightened(0.12))
		var f := Rect2(r.position, Vector2(r.size.x * clampf(share, 0.0, 1.0), r.size.y))
		if f.size.x > 0.5:
			draw_rect(f, col)
			draw_rect(Rect2(f.position, Vector2(f.size.x, f.size.y * 0.38)), Color(1, 1, 1, 0.22))
			draw_line(Vector2(f.end.x, f.position.y), f.end, FM.LIGHT, 1.2)
		for i in range(1, 4):
			var x := r.position.x + r.size.x * i / 4.0
			draw_line(Vector2(x, r.end.y - r.size.y * 0.35), Vector2(x, r.end.y), Color(FM.PAPER, 0.4), 1.0)
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for k in 4:
			FM.Ink.line(get_canvas_item(), c[k], c[(k + 1) % 4], FM.INK, 1.4, k)
		if text != "":
			var font := FM.font("strong")
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var at := Vector2((size.x - w) * 0.5, size.y * 0.5 + 5.0)
			draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, FM.INK)
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, FM.PAPER)


## A small inked triangle: up for what helps, down for what hinders.
class Mark extends Control:
	var good := true

	func _draw() -> void:
		var m := size * 0.5
		var d := -1.0 if good else 1.0
		var pts := PackedVector2Array([m + Vector2(0, 5 * d), m + Vector2(6, -4 * d), m + Vector2(-6, -4 * d)])
		draw_colored_polygon(pts, FM.GREEN if good else FM.RED)
		pts.append(pts[0])
		draw_polyline(pts, FM.INK, 1.2, true)


## A role's icon in a double ring.
class Medal extends Control:
	var icon: Texture2D

	func _draw() -> void:
		var m := size * 0.5
		draw_circle(m, m.x - 1.0, FM.STRAW)
		draw_arc(m, m.x - 1.5, 0, TAU, 32, FM.INK, 1.6, true)
		draw_arc(m, m.x - 4.0, 0, TAU, 32, FM.INK, 0.7, true)
		if icon != null:
			draw_texture_rect(icon, Rect2(m - m * 0.68, size * 0.68), false)


## The scrolled line under a name.
class Flourish extends Control:
	func _draw() -> void:
		var ci := get_canvas_item()
		var m := size * 0.5
		var w := minf(size.x * 0.42, 110.0)
		FM.Ink.diamond(ci, m, 3.2)
		for d in [-1.0, 1.0]:
			FM.Ink.line(ci, m + Vector2(9 * d, 0), m + Vector2(w * d, 0), FM.INK, 1.1, int(d) + 2)
			draw_arc(m + Vector2(12 * d, -2.5), 2.6, 0, TAU, 14, FM.INK, 1.0, true)
			draw_arc(m + Vector2(19 * d, 2.5), 2.2, 0, TAU, 14, FM.INK, 1.0, true)
			FM.Ink.diamond(ci, m + Vector2(w * d, 0), 2.0)


class Chip extends Control:
	var t := ""
	var hp := 10.0
	var merc := false
	var n := 1
	var cold := false
	var pic: Texture2D

	func _draw() -> void:
		var r := Rect2(Vector2.ONE, size - Vector2(2, 2))
		draw_rect(r, FM.SHADE if not merc else FM.STRAW.lightened(0.45))
		if pic != null:
			var k := minf((r.size.x - 4) / pic.get_width(), (r.size.y - 4) / pic.get_height())
			var sz := pic.get_size() * k
			draw_texture_rect(pic, Rect2(r.get_center() - sz * 0.5, sz), false)
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			FM.Ink.line(get_canvas_item(), c[i], c[(i + 1) % 4], FM.INK, 1.3, i)
		if hp < 10.0:
			draw_rect(Rect2(3, size.y - 8, size.x - 6, 5), FM.INK)
			draw_rect(Rect2(4, size.y - 7, (size.x - 8) * hp / 10.0, 3), FM.GREEN if hp > 6.0 else FM.RED)
		if cold:
			draw_rect(Rect2(2, size.y - 17, size.x - 4, 15), Color(FM.PAPER, 0.92))
			draw_string(FM.font("strong"), Vector2(0, size.y - 5), "idle", HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, FM.RED)
		if n > 1:
			var at := Vector2(size.x - 11, 11)
			draw_circle(at, 9.5, FM.SLATE)
			draw_arc(at, 9.5, 0, TAU, 24, FM.INK, 1.3, true)
			var w := FM.font("strong").get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string(FM.font("strong"), at + Vector2(-w * 0.5, 5), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, FM.PAPER)

	func _make_custom_tooltip(_text: String) -> Object:
		return load("res://ui/unit_card.gd").unit(t, hp, merc)
