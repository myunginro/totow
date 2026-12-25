## Shared wording and small widgets for the menu panels.
extends RefCounted

const Names := preload("res://ui/names.gd")

const GOODS := ["gold", "Grain", "Materiel", "Luxuries", "Fuel"]


static func goods_name(key: String) -> String:
	return {"gold": "Gold", "works": "Works"}.get(key, key)


static func goods(what: Dictionary) -> String:
	var parts: Array = []
	for k in ["gold", "works", "Grain", "Materiel", "Luxuries", "Fuel"]:
		if int(what.get(k, 0)) != 0:
			parts.append("%d %s" % [int(what[k]), goods_name(k)])
	return ", ".join(parts)


## A territory by its type and its region, which is what the map shows.
static func land(s: GameState, tid: String) -> String:
	return "%s of %s" % [s.TTYPE.get(tid, "land"), Names.place(s.T[tid]["h"])]


static func card(s: GameState, rules, c: String) -> String:
	if c.begins_with("R:"):
		return Names.place(c.substr(2))
	if c.begins_with("T:"):
		var t: Dictionary = rules.dip.treaty_by_id(int(c.substr(2)))
		return "a treaty" if t.is_empty() else String(t["kind"])
	if c.begins_with("I:"):
		var x := c.substr(2).split("@")
		var where := "" if x.size() < 2 else " (%s)" % (land(s, x[1]) if s.T.has(x[1]) else x[1])
		return x[0] + where
	return c.substr(2)


## One side of an offer in words, or "nothing".
static func terms(s: GameState, t: Dictionary) -> String:
	var parts: Array = []
	var g := goods(t)
	if g != "":
		parts.append(g + (" a round for %d rounds" % int(t["rounds"]) if int(t.get("rounds", 0)) > 0 else ""))
	for tid in t.get("cede", []):
		parts.append(land(s, tid))
	if t.has("settle"):
		parts.append("the border at " + land(s, t["settle"]))
	if t.has("merchant"):
		parts.append("a captured merchant")
	if t.has("dossier"):
		parts.append("the Dossier on " + s.players[int(t["dossier"])].civ)
	if t.has("honours"):
		parts.append("Honours (2 points)")
	if t.has("reparations"):
		parts.append("reparations (6 Gold over 3 rounds)")
	if t.has("embargo"):
		parts.append("an embargo on " + s.players[int(t["embargo"])].civ)
	if t.get("spare", false):
		parts.append("a promise not to raze")
	return "nothing" if parts.is_empty() else "; ".join(parts)


## "label  − value +"; `changed` gets the new value.
static func stepper(label: String, value: int, low: int, high: int, changed: Callable) -> Control:
	var name := FM.label(label, 15)
	name.custom_minimum_size = Vector2(92, 0)
	var shown := FM.label(str(value), 16, FM.INK, "strong")
	shown.custom_minimum_size = Vector2(30, 0)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var less := FM.button("−", func(): changed.call(maxi(low, value - 1)), "btn", 14)
	var more := FM.button("+", func(): changed.call(mini(high, value + 1)), "btn", 14)
	less.disabled = value <= low
	more.disabled = value >= high
	less.name = "less " + label
	more.name = "more " + label
	return FM.row([name, less, shown, more], 4)


## A button that is greyed, with the reason as its tooltip and in words beside it, when it can't be used.
static func action(box: Control, text: String, why: String, cb: Callable, style := "btn") -> Button:
	var b := FM.button(text, cb, style, 14)
	b.name = text
	b.disabled = why != ""
	b.tooltip_text = why
	var h := FM.row([b], 8)
	if why != "":
		var l := FM.wrap(FM.label(why, 14, FM.INK_SOFT, "italic"), 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
	box.add_child(h)
	return b


## A row of choices, the chosen one inked in.
static func choices(box: Control, options: Array, chosen: Variant, picked: Callable) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	for o in options:
		var value: Variant = o[0]
		var b := FM.button(o[1], func(): picked.call(value), "btn", 13)
		b.name = o[1]
		b.toggle_mode = true
		b.button_pressed = typeof(value) == typeof(chosen) and value == chosen
		flow.add_child(b)
	box.add_child(flow)
