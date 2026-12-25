## The estates: each one's favour, what moves it, and the objective it has set.
extends RefCounted

const MOOD_TINT := {"Rebellious": FM.RED, "Restive": FM.GOLD, "Content": FM.SLATE, "Loyal": FM.GREEN, "Devoted": FM.GREEN}


static func fill(g, box: Control, p: PlayerState) -> void:
	var rules: Dictionary = Content.table("ESTATES")
	g._line(box, _neglect(g.m.state.turn, rules), 15, FM.INK_SOFT, "italic")
	var view: Array = g.m.rules.est.view(p)
	var cols: Array = g._columns(box, [1.0, 1.0])
	for i in view.size():
		_estate(g, cols[i % 2], view[i], int(rules["max"]))


static func _neglect(turn: int, rules: Dictionary) -> String:
	var every := int(rules["neglect_every"])
	var next := ceili(maxi(turn, 1) / float(every)) * every
	if next > int(rules["neglect_last"]):
		return "No more checks for neglect."
	var left := next - turn
	return "An estate left unserved loses favour at the check in round %d (%s)." % [next,
		"this round" if left == 0 else "in %d round%s" % [left, "" if left == 1 else "s"]]


static func _estate(g, box: Control, e: Dictionary, most: int) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.add_child(FM.figure(ArtMap.estate(e["estate"]), Vector2(56, 56)))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	g._h(v, e["estate"], 18)
	var track := FM.row([], 4)
	for i in most:
		track.add_child(FM.meter(1.0 if i < e["favour"] else 0.0, 1.0, MOOD_TINT[e["mood"]], Vector2(26, 12)))
	track.add_child(FM.label("  %d of %d · %s" % [e["favour"], most, e["mood"]], 15,
		FM.RED if e["mood"] == "Rebellious" else FM.INK, "strong"))
	v.add_child(track)
	head.add_child(v)
	box.add_child(head)
	g._line(box, "Likes: " + e["like"], 14)
	g._line(box, "Hates: " + e["hate"], 14)
	if e["objective"] == "":
		g._line(box, "A reward is waiting for your choice.", 15, FM.GREEN, "strong")
	else:
		g._line(box, "Objective: " + e["objective"], 15, FM.INK, "strong")
		box.add_child(FM.row([FM.meter(e["progress"], e["need"], FM.GREEN, Vector2(180, 13)),
			FM.label("%d of %d" % [e["progress"], e["need"]], 14)], 8))
		g._line(box, "Reward, one of:  " + "  /  ".join(e["rewards"]), 14)
	g._line(box, "Devoted (patronage)%s: %s" % [", yours now" if e["patron"] else "", e["patronage"]], 14,
		FM.GREEN if e["patron"] else FM.INK_SOFT, "italic")
	g._line(box, "%s: %s" % ["Rebellious now" if e["mood"] == "Rebellious" else "If Rebellious", e["penalty"]], 14,
		FM.RED if e["mood"] == "Rebellious" else FM.INK_SOFT, "italic")
