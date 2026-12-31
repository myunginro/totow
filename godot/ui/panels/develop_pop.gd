## The popup of Develop: new plans, a Fort or Rail as three picture boxes, their prices in goods, and one button. A region
## card opens it, so does a card that develops by choice (Engineers' Survey), and an empty building place. Shut with
## Escape, the right button or a click beside it. Every check is dev.check and rules.check_play.
extends RefCounted

const Bits := preload("res://ui/bits.gd")
const Box := preload("res://ui/choice_box.gd")
const Choices := preload("res://ui/choices.gd")
const PickBox := preload("res://ui/pick_box.gd")
const NO_CARD := "Needs this region's card in hand"
const WHATS := ["plans", "fort", "rail"]

var g
var card := ""                 # the card being played; "": shut
var region := ""
var fort := ""                 # the territory the Fort would go on
var sheet: Control
var picker: Choices.Picker
var _kept := {}
var _seat := -1
var _sig := ""


func _init(game) -> void:
	g = game


func open(card_: String, region_ := "", tid := "") -> void:
	close()
	card = card_
	region = region_ if region_ != "" else card_.substr(2)
	fort = tid
	_seat = g.me


func close() -> void:
	card = ""
	_kept.clear()
	_drop()


func _drop() -> void:
	_sig = ""
	picker = null
	if sheet != null:
		sheet.queue_free()
		sheet = null
		if g.map3d:
			g._show_sites()


func _held(p: PlayerState) -> bool:
	return g._held_cards(p).has(card)


## Called with the side panel: draws, redraws or puts away the popup.
func refresh(p: PlayerState) -> void:
	if card == "":
		return
	var s: GameState = g.m.state
	var r: Dictionary = s.regions.get(region, {})
	if g.me != _seat or r.is_empty() or r.get("owner", -1) != g.me or not g._my_turn() or g.m.active().pid != g.me or s.over \
			or not g.picking.is_empty() or g.overlay != null or g.drag_layer != null or g._held:
		close()
		return
	var sig := str([card, region, fort, s.turn, p.works, p.gold, p.stock, p.hand, p.energy, p.energy_spent, s.devs, s.projects, s.occ])
	if sheet != null and sig == _sig:
		return
	_drop()
	_sig = sig
	_draw(p, r)


## The territories of the region a Fort may stand on, and why none may.
func _sites(p: PlayerState, r: Dictionary) -> Array:
	var tids: Array = r["terr"].keys()
	tids.sort()
	return tids.filter(func(t): return g.m.rules.dev.check(p, r, "fort", t)["why"] == "")


## {price, why, project, energy, entry} of one choice.
func _choice(p: PlayerState, r: Dictionary, what: String, tid: String) -> Dictionary:
	var survey := not card.begins_with("R:")
	var bonus: Dictionary = {}
	if survey:       # its own Works arrive before the price is paid
		var e: Dictionary = g.m.rules.card_effect(p, card.substr(2))
		bonus["extra"] = int(e.get("gain", {}).get("works", 0))
	var c: Dictionary = g.m.rules.dev.check(p, r, what, tid, bonus)
	var out := {"price": c["price"], "why": c["why"], "project": c["project"], "energy": 0, "entry": {}}
	if not _held(p):
		out["why"] = NO_CARD
		return out
	var arg := {"what": what}
	if what == "fort":
		arg["tid"] = tid
	if survey:
		arg["region"] = region
	var entry: Dictionary = g._entry(p, card, g.DEVELOP[what][0], "card" if survey else "develop", arg, g.DEVELOP[what][1])
	out["entry"] = entry
	out["energy"] = maxi(0, int(entry["cost"]))
	out["project"] = entry["project"] and entry["act"].is_valid()
	if out["why"] == "" and not entry["act"].is_valid():
		out["why"] = entry["why"] if entry["why"] != "" else "It can't be done now."
	return out


func _draw(p: PlayerState, r: Dictionary) -> void:
	var made: Array = g._sheet("develop")
	sheet = made[0]
	sheet.name = "DevelopPop"
	var v: VBoxContainer = made[1]
	sheet.get_child(0).gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_back())
	var keys := Keys.new()
	keys.pop = self
	sheet.add_child(keys)
	var sites := _sites(p, r)
	if not sites.has(fort):
		var all: Array = r["terr"].keys()
		all.sort()
		fort = sites[0] if not sites.is_empty() else (all[0] if not all.is_empty() else "")
	var choices: Array = WHATS.map(func(what): return _choice(p, r, what, fort if what == "fort" else ""))

	var title := FM.title("Develop · %s" % g.nice(region), 28)
	title.name = "Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := FM.row([title], 14)
	var energy := 0
	for c in choices:
		energy = maxi(energy, int(c["energy"]))
	if energy > 0:
		head.add_child(Bits.count("energy", str(energy), "Energy this card costs", FM.INK, 28))
	var shut := FM.button("Close", _back, "btn_slate", 15)
	shut.name = "Close"
	head.add_child(shut)
	v.add_child(head)
	v.add_child(FM.rule())

	picker = Choices.Picker.new(_kept, "develop|%s|%s" % [card, region])
	var row := FM.row([], 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in WHATS.size():
		var what: String = WHATS[i]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.add_child(_box(p, r, what, choices[i], sites))
		if what == "fort" and sites.size() > 1:
			var lands := PickBox.grid(2)
			lands.name = "FortSites"
			for t in sites:
				var tid: String = t
				lands.add_child(PickBox.land(g, tid, {"chosen": tid == fort, "width": 112.0, "run": func():
					fort = tid
					g.refresh()}))
			col.add_child(lands)
		row.add_child(col)
	v.add_child(row)
	var foot := FM.row([], 16)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(foot)
	picker.finish(g, foot, "Develop")


func _box(p: PlayerState, r: Dictionary, what: String, c: Dictionary, sites: Array) -> Button:
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.custom_minimum_size = Vector2(206, 0)
	var title: Label = g._centred(inner, FM.title(g.DEVELOP[what][0], 22))
	title.name = "Name"
	var tip: Array = [g.DEVELOP[what][0]]
	var verb := "Develop"
	match what:
		"plans":
			var backs := Blueprints.new()
			backs.custom_minimum_size = Vector2(206, 132)
			inner.add_child(backs)
			var at := PickBox.region_room(g, region)
			var pips := PickBox.slots(at[0], at[1], 11)
			inner.add_child(pips)
			tip.append("Pay first, then see %d plans and build one: no going back." % int(g.m.rules.q["develop"]["see"]))
			tip.append("%d of %d building places used" % at)
			verb = "Draw plans"
		"fort":
			var walls := FM.row([FM.icon_rect("fort", 120), FM.title("2", 44)], 4)
			walls.alignment = BoxContainer.ALIGNMENT_CENTER
			walls.custom_minimum_size.y = 132
			inner.add_child(walls)
			var at := PickBox.room(g, fort) if fort != "" else [0, 0]
			inner.add_child(PickBox.slots(at[0], at[1], 11))
			tip.append("Walls 2 on one territory. It takes a building place.")
			if fort != "" and c["why"] == "":
				tip.append("On " + g._tname(fort))
			verb = "Raise Fort"
		"rail":
			var lay: int = g.m.rules.dev.unrailed(r).filter(func(t): return not g.m.state.occ.has(t)).size()
			var rail := FM.row([FM.icon_rect("railway", 120), FM.title("×%d" % lay, 36)], 4)
			rail.alignment = BoxContainer.ALIGNMENT_CENTER
			rail.custom_minimum_size.y = 132
			inner.add_child(rail)
			inner.add_child(PickBox.slots(0, 0, 11))
			tip.append("Rail across %d territor%s of the region." % [lay, "y" if lay == 1 else "ies"])
			verb = "Lay Rail"
	var have := {"works": int(p.works), "gold": int(p.gold)}
	for k in ["Grain", "Materiel", "Luxuries", "Fuel"]:
		have[k] = int(p.stock.get(k, 0))
	var cost := FM.row([], 8)
	cost.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in Bits.GOODS_ORDER:
		var n := int(c["price"].get(k, 0))
		if n > 0:
			cost.add_child(Bits.count(Box.GOODS.get(k, k), str(n), "", FM.RED if n > int(have.get(k, 0)) else FM.INK, 26))
	if c["project"]:
		var mark := FM.icon_rect("building", 26)
		mark.name = "Project"
		cost.add_child(mark)
		tip.append("Not enough Works: a project. The goods now, the labour over the next rounds.")
		verb = "Start project"
	cost.custom_minimum_size.y = 30
	inner.add_child(cost)
	if not c["price"].is_empty():
		var said: Array = []
		for k in c["price"]:
			said.append("%d %s" % [int(c["price"][k]), Bits.word_of(k)])
		tip.append(", ".join(said))
	if c["why"] != "":
		tip.push_front(c["why"])
	var b := Box.make({"pic": inner, "bare": true, "width": 230.0, "height": 260.0, "tip": "\n".join(tip)})
	b.name = what
	b.disabled = c["why"] != ""
	if b.disabled:
		var lock := FM.icon_rect("locked", 24)
		lock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock)
	var entry: Dictionary = c["entry"]
	var deeds := func(): return g._play_deeds(entry) if not entry.is_empty() else []
	picker.add(b, what, verb, func(): _do(entry), deeds)
	g.foresee(b, deeds)
	if g.map3d and c["why"] == "":
		var lit: Array = sites if what == "fort" else (r["terr"].keys() if what == "plans" else g.m.rules.dev.unrailed(r))
		b.mouse_entered.connect(func(): g.map3d.show_sites(lit, ""))
		b.mouse_exited.connect(g._show_sites)
	return b


func _do(entry: Dictionary) -> void:
	if not entry["act"].is_valid():
		return
	close()
	entry["act"].call()


## Shut with nothing spent.
func _back() -> void:
	close()
	g.refresh()


## Escape and the right button close; 1 to 3 pick a box; Enter or Space do it. It comes before the game's own keys.
func input(ev: InputEvent) -> bool:
	if sheet == null or g.menu != "" or (g.game_menu != null and g.game_menu.is_open()) or (g.handover != null and g.handover.visible):
		return false
	var key: bool = ev is InputEventKey and ev.pressed and not ev.echo
	if (key and ev.keycode == KEY_ESCAPE) or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT):
		_back()
		return true
	if not key or picker == null:
		return false
	if ev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		picker.commit()
		return true
	var n: int = ev.keycode - KEY_1
	if n < 0 or n >= picker.boxes.size():
		return false
	if not picker.boxes[n].disabled:
		picker.boxes[n].pressed.emit()
	return true


class Keys extends Node:
	var pop

	func _input(ev: InputEvent) -> void:
		if pop.input(ev):
			get_viewport().set_input_as_handled()


## Three plans face down, under a padlock and an hourglass: paid for before they are seen.
class Blueprints extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var sheet_ := Vector2(72, 100)
		var mid := size * 0.5
		for i in [0, 2, 1]:
			draw_set_transform(mid + Vector2((i - 1) * 56.0, absf(i - 1) * 6.0), (i - 1) * 0.14, Vector2.ONE)
			var r := Rect2(-sheet_ * 0.5, sheet_)
			draw_rect(r, FM.SLATE)
			for k in range(1, 6):
				draw_line(r.position + Vector2(k * 12.0, 4), r.position + Vector2(k * 12.0, sheet_.y - 4), Color(FM.LIGHT, 0.22), 1.0)
			for k in range(1, 8):
				draw_line(r.position + Vector2(4, k * 12.5), r.position + Vector2(sheet_.x - 4, k * 12.5), Color(FM.LIGHT, 0.22), 1.0)
			draw_rect(r.grow(-6.0), Color(FM.LIGHT, 0.7), false, 1.0)
			draw_rect(r, FM.INK, false, 1.6)
		draw_set_transform(Vector2.ZERO)
		draw_circle(mid + Vector2(0, 14), 30.0, FM.PAPER)
		draw_arc(mid + Vector2(0, 14), 30.0, 0.0, TAU, 40, FM.INK, 1.6, true)
		draw_texture_rect(FM.icon("locked"), Rect2(mid + Vector2(-24, -6), Vector2(34, 34)), false)
		draw_texture_rect(FM.icon("timer"), Rect2(mid + Vector2(2, 12), Vector2(26, 26)), false)
