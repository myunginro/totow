## The world's options, shared by the solo setup screen and the online host's page: the controls write straight
## into `world` and `rules_opts`.
extends RefCounted

const SIZES := ["small", "standard", "large", "huge"]
const COMPACT := 0.5          # V6.6's map scale (§16)


static func world_defaults(edition := "") -> Dictionary:
	return {"size": COMPACT if edition == GameEdition.V66 else "standard", "land_frac": 0.58, "far_frac": 0.45, "islands": 3, "minors": 2.2, "great_powers": -1, "ocean_gap": 3,
		"coast_rough": 1.0, "bays": 6, "peninsulas": 3}


static func rules_defaults() -> Dictionary:
	return {"mountainousness": 1.0, "river_density": 1.0, "lake_density": 1.0, "political_world": "mixed"}


## "The world" heading and its controls, added to v.
static func world(v: Control, w: Dictionary, label_w: float, slider_w: float, edition := "") -> void:
	v.add_child(FM.heading("The world", 20))
	var labels: Array = ["Small", "Standard", "Large", "Huge"]
	var values: Array = SIZES.duplicate()
	if edition == GameEdition.V66:
		labels.push_front("Compact")
		values.push_front(COMPACT)
	var at := 0
	for i in values.size():
		if typeof(values[i]) == typeof(w["size"]) and values[i] == w["size"]:
			at = i
	v.add_child(UIKit.row([name_label("Map size", label_w), UIKit.option(labels, at, func(i): w["size"] = values[i])]))
	v.add_child(slider_row("Home land share", 0.42, 0.72, 0.02, w, "land_frac", label_w, slider_w))
	v.add_child(slider_row("Far shores", 0.0, 0.7, 0.05, w, "far_frac", label_w, slider_w))
	v.add_child(slider_row("Ocean gap", 2, 6, 1, w, "ocean_gap", label_w, slider_w))
	v.add_child(slider_row("Islands", 0, 10, 1, w, "islands", label_w, slider_w))
	v.add_child(slider_row("Old kingdoms", 0.5, 4.0, 0.1, w, "minors", label_w, slider_w))
	v.add_child(UIKit.row([name_label("Great powers", label_w), UIKit.option(["Auto", "None", "1", "2", "3"], int(w["great_powers"]) + 1,
		func(i): w["great_powers"] = i - 1)]))


## "The coasts" and "The ground", added to v.
static func ground(v: Control, w: Dictionary, r: Dictionary, label_w: float, slider_w: float, edition: String) -> void:
	v.add_child(FM.heading("The coasts", 20))
	v.add_child(slider_row("Coast roughness", 0.0, 2.0, 0.1, w, "coast_rough", label_w, slider_w))
	v.add_child(slider_row("Bays", 0, 15, 1, w, "bays", label_w, slider_w))
	v.add_child(slider_row("Peninsulas", 0, 8, 1, w, "peninsulas", label_w, slider_w))
	if edition == GameEdition.V65:
		v.add_child(FM.heading("Starting borders", 20))
		var model := Rules.PoliticalWorld.MODES.find(r.get("political_world", "mixed"))
		var borders := UIKit.option(Rules.PoliticalWorld.LABELS, maxi(0, model),
			func(i): r["political_world"] = Rules.PoliticalWorld.MODES[i])
		borders.tooltip_text = "Frontier leaves outlying provinces open. Established extends old kingdoms into reachable wilderness. Mixed keeps the existing borders."
		v.add_child(UIKit.row([name_label("Political world", label_w), borders]))
	v.add_child(FM.heading("The ground", 20))
	v.add_child(slider_row("Mountainousness", 0.0, 2.0, 0.1, r, "mountainousness", label_w, slider_w))
	v.add_child(slider_row("River density", 0.0, 3.0, 0.1, r, "river_density", label_w, slider_w))
	v.add_child(slider_row("Lake density", 0.0, 3.0, 0.1, r, "lake_density", label_w, slider_w))


static func name_label(text: String, w: float) -> Label:
	var l := UIKit.label(text)
	l.custom_minimum_size = Vector2(w, 0)
	return l


static func slider_row(text: String, a: float, b: float, step: float, into: Dictionary, key: String, label_w: float,
		slider_w: float) -> HBoxContainer:
	var val := UIKit.label("%.2f" % into[key] if step < 1 else str(int(into[key])))
	val.custom_minimum_size = Vector2(36, 0)
	var sl := UIKit.slider(a, b, step, float(into[key]), func(x):
		into[key] = x
		val.text = "%.2f" % x if step < 1 else str(int(x)))
	sl.custom_minimum_size = Vector2(slider_w, 0)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return UIKit.row([name_label(text, label_w), sl, val])
