## The dispatches: the newest round first, each line led by an icon for what it is about, our own marked in our colour.
extends RefCounted

const Names := preload("res://ui/names.gd")

## The log keeps only words, so what a line is about is read from them: the first entry with a match wins.
const ABOUT := [
	["vp", ["End of round", "points", "Points:"]],
	["reputation", [" reputation: "]],
	["favour", ["is now called"]],
	["morale", ["is Mutinous", "is Sullen", "is Steady", "is Content", "is Eager"]],
	["veil", ["Veil", "Rift", "Horror", "rite", "circle", "Circle", "Coven", "Guild of"]],
	["debt", ["Debt"]],
	["peace", ["make peace", "no longer Hostile", " sign ", "Peace"]],
	["broken", ["breaks its"]],
	["war", ["are now Hostile", "turns on", "beats ", "surrenders", "burns the land", "Battle", "battle"]],
	["occupied", ["occupies", "takes ", " loses "]],
	["raze", ["razes"]],
	["kingdom", ["annexes", "breaks away"]],
	["estates", ["Devoted", "objective", "estate", "Estate"]],
	["agent", ["intrigue", "operation", "Dossier"]],
	["route", ["Caravan", "Merchantman", "merchant", "route"]],
	["ship", ["at sea", "fleet", "Fleet", "warship", "ship"]],
	["voyage", ["land at", "lands at", "coast", "voyage", "Settlers", "Homesteaders", "Colonists"]],
	["muster", ["raises ", "Muster"]],
	["restless", ["rebels", "Restless", "Issue", "deserts", "unrest", "Hunger", "hunger"]],
	["wonders", ["finds ", "restores", "recovers", "relic"]],
	["develop", ["builds ", "begins work", "completes", "finishes"]],
	["offer", ["offer", "gift", "deal"]],
	["goods", ["Market"]],
]


static func icon_for(line: String) -> String:
	for pair in ABOUT:
		for word in pair[1]:
			if line.contains(word):
				return pair[0]
	return "log"


static func fill(g, box: Control, p: PlayerState) -> void:
	# the planner's copy keeps no log: read the game's own
	var all: Array = (g.m._real_rules.s if g.m.planning_pid >= 0 else g.m.state).log_lines
	var lines: Array = all.slice(max(0, all.size() - 80))
	lines.reverse()
	if lines.is_empty():
		g._empty(box, "actions", "letters", "No dispatches yet. The first arrive when the round resolves.")
		return
	var list := VBoxContainer.new()
	list.name = "Dispatches"
	list.add_theme_constant_override("separation", 3)
	box.add_child(list)
	var head := RegEx.create_from_string("^R(\\d+): ")
	var at := ""
	for l in lines:
		var found := head.search(l)
		var said: String = l
		if found != null:
			said = l.substr(found.get_end())
			if found.get_string(1) != at:
				at = found.get_string(1)
				list.add_child(FM.heading("Round %s" % at, 18))
		var mine: bool = said.contains(p.civ)
		var mark := ColorRect.new()
		mark.color = p.color if mine else Color.TRANSPARENT
		mark.custom_minimum_size = Vector2(5, 0)
		var pic := FM.icon_rect(icon_for(said), 24)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var text := FM.wrap(FM.label(Names.prose(said), 14), 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row := FM.row([mark, pic, text], 8)
		row.set_meta("mine", mine)
		list.add_child(row)
