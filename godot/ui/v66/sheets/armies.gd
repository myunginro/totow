## Every army of yours: state, place, supply and order. A click goes there.
extends RefCounted

const C := preload("res://ui/v66/sheets/common.gd")
const Bits := preload("res://ui/bits.gd")
const UnitCard := preload("res://ui/unit_card.gd")
const WIDE := 1040.0
const ORDERS := {"march": "Marching", "hold": "Holding", "entrench": "Digging in", "sail": "At sea", "embark": "Boarding", "": "No order"}


static func title(_sh) -> String:
	return "Armies"


static func build(sh) -> void:
	var mine: Array = sh.s.armies.filter(func(a): return int(a["owner"]) == sh.me and not a["units"].is_empty())
	if mine.is_empty():
		C.empty(sh.body, "No army", "Raise a regiment with a War card, or a Militia with a Basic Order.")
		return
	for a: Dictionary in mine:
		sh.body.add_child(_army(sh, a))


static func _order_words(v: Variant) -> String:
	var kind := ""
	if v is Dictionary:
		kind = str(v.get("kind", v.get("type", "")))
	elif v != null:
		kind = str(v)
	return ORDERS.get(kind, kind.capitalize())


static func _army(sh, a: Dictionary) -> Control:
	var id := int(a["id"])
	var view: Dictionary = sh.e.look.army(sh.me, id) if sh.e.look != null else {}
	var v := C.column(5)
	var general: Dictionary = view.get("general", a.get("general", {}))
	if general.is_empty():
		general = a.get("general", {})
	var who := str(general.get("name", general.get("spec", "")))
	var spec := str(view.get("spec", general.get("spec", "")))
	var head := C.row([FM.icon_rect("infantry", 26), C.line(who if who != "" else "An army", 17, FM.INK, "strong")], 8)
	if spec != "" and spec != who:
		head.add_child(C.text(spec, 14, FM.INK_SOFT, 0, "italic"))
	var reserve: bool = bool(a.get("reserve", false))
	# null: the warfare rules have nothing to say
	var ready: bool = not reserve if view.get("ready") == null else bool(view["ready"])
	var state := "Ready" if ready else ("Reserve" if reserve else "Mobilising")
	var about := "%s\nReserves eat nothing, but need one Upkeep to be ready." % state
	if ready:
		head.add_child(C.mark("hold", about, 20))
	else:
		head.add_child(Bits.count("idle", state, about, FM.INK_SOFT, 20))
	if view.get("supplied") != null:
		if bool(view["supplied"]):
			head.add_child(C.mark("grain", "Supplied", 20))
		else:
			head.add_child(Bits.count("cutoff", "Cut off", "Out of supply", FM.RED, 20))
	v.add_child(head)

	var units := C.wrapped_row(6)
	for u: Dictionary in a["units"]:
		var chip: Control = UnitCard.chip(str(u.get("t", u.get("unit", ""))), float(u.get("hp", 10.0)))
		units.add_child(chip)
	v.add_child(units)

	var at := str(a.get("ter", ""))
	var place: String = C.Names.territory(sh.s, at) if sh.s.T.has(at) else "At sea"
	var facts := C.wrapped_row(16)
	var size: int = a["units"].size()
	facts.add_child(Bits.count("men", str(size), "%d unit%s" % [size, "" if size == 1 else "s"], FM.INK, 18))
	if view.has("power") and not (view["power"] is Array and view["power"].is_empty()):
		var power: Variant = view["power"]
		var said := "–".join(power.map(func(x): return str(int(x)))) if power is Array else str(power if power is String else int(power))
		facts.add_child(Bits.count("strength", said, "Power %s" % said, FM.INK, 18))
	facts.add_child(Bits.count("land", place, "Where it stands", FM.INK, 18))
	var order := _order_words(view.get("order", a.get("order", {})))
	if order != ORDERS[""]:
		facts.add_child(Bits.count("move", order, "Order", FM.INK, 18))
	var aim := str(view.get("aim", {}).get("aim", "")) if view.get("aim") is Dictionary else str(view.get("aim", ""))
	if aim != "":
		facts.add_child(Bits.count("war", aim.capitalize(), "War aim", FM.RED, 18))
	v.add_child(facts)

	var see := FM.button("Go there", func(): sh.go(at, "army", id), "btn", 14)
	see.name = "Go%d" % id
	var call: Button = sh.order_button("Call up" if reserve else "Stand down", func(): sh.send({"type": "reserve", "army": id, "on": not reserve}), "", "btn", 14)
	call.name = "Reserve%d" % id
	call.tooltip_text = "Ready after one Upkeep." if reserve else "To Reserve: no Grain or wages."
	var acts := C.row([see, call], 8)
	acts.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(acts)
	var tile := Bits.tile(v)
	tile.name = "Army%d" % id
	return tile
