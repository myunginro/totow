## The two popups of a territory in the side panel: "build", what can go on an empty slot, and "land", what stands there
## and what can be done with it. Choice boxes as everywhere (ui/choices.gd, ui/choice_box.gd).
extends RefCounted

const Box := preload("res://ui/choice_box.gd")
const Choices := preload("res://ui/choices.gd")
const Region := preload("res://ui/panels/region.gd")
const Bits := preload("res://ui/bits.gd")
const NO_CARD := "Needs this region's card in hand"

var g
var kind := ""            # "", "build" or "land"
var tid := ""
var sheet: Control
var picker: Choices.Picker
var _seat := -1
var _sig := ""
var _kept := {}


func _init(game) -> void:
	g = game


func open(kind_: String, tid_: String) -> void:
	close()
	kind = kind_
	tid = tid_
	_seat = g.me


func close() -> void:
	kind = ""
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


## Called with the side panel: draws, redraws or puts away the popup.
func refresh(p: PlayerState) -> void:
	if kind == "":
		return
	var s: GameState = g.m.state
	if g.me != _seat or not s.T.has(tid) or not g.picking.is_empty() or g.overlay != null or g.drag_layer != null or g._held or s.over \
			or (kind == "build" and (g.m.rules.owner_of(tid) != g.me or not g._my_turn())):
		close()
		return
	var sig := str([kind, tid, s.turn, s.devs.get(tid), s.projects, p.works, p.gold, p.stock, p.hand, p.energy, s.occ.get(tid),
		s.regions[s.T[tid]["h"]], s.T[tid].get("circle"), s.wonders.get(tid), g._my_turn()])
	if sheet != null and sig == _sig:
		return
	_drop()
	_sig = sig
	var made: Array = g._sheet("territory " + kind)
	sheet = made[0]
	sheet.name = "TerritoryPop"
	var v: VBoxContainer = made[1]
	sheet.get_child(0).gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close())
	var keys := Keys.new()
	keys.pop = self
	sheet.add_child(keys)
	var title: Label = g._centred(v, FM.title(g._tname(tid), 30))
	title.name = "Title"
	var ground: String = s.TT.get(tid, "plains")
	var type: String = s.TTYPE.get(tid, "Land")
	var about: String = type if type.to_lower() == ground else "%s on %s" % [type, ground]
	g._centred(v, FM.italic("An empty building slot" if kind == "build" else about, 16, FM.INK_SOFT))
	v.add_child(FM.rule())
	if kind == "build":
		_build(v, p)
	else:
		_land(v, p)


func _room(head: float) -> float:
	return g.get_viewport_rect().size.y - head - 100.0


func _land(v: VBoxContainer, p: PlayerState) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.custom_minimum_size.x = 440
	Region.detail(g, box, p, tid)
	if box.get_child_count() == 0:
		g._centred(box, FM.italic("Nothing stands here.", 15, FM.INK_SOFT))
	v.add_child(Box.scroll(box, _room(150)))
	var row := FM.row([FM.button("Close", close, "btn_slate", 16)], 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)


## The offered developments that suit this ground, then the other things that can be built here.
func _build(v: VBoxContainer, p: PlayerState) -> void:
	var s: GameState = g.m.state
	var rules = g.m.rules
	var r: Dictionary = s.regions[s.T[tid]["h"]]
	var card: String = "R:" + String(r["name"])
	picker = Choices.Picker.new(_kept, "territory|" + tid)
	var made: Array = []       # the boxes' data: {box, run, id, deeds}
	for id in r.get("offer", []):
		if not rules.dev.fits(id, tid) or s.prebuilt.get(tid, "") == id or rules.dev.built(tid).any(func(d): return d["id"] == id):
			continue
		made.append(_development(p, r, card, id))
	made.append_array(_builds(p))
	var low: bool = made.size() > Box.PER_ROW
	var boxes: Array = []
	for d in made:
		var look: Dictionary = d["box"]
		look.merge({"width": 190.0, "height": 190.0 if low else Box.H, "pic_h": 96.0 if low else Box.PIC_H})
		look["pic"] = (look["pic"] as Callable).call(84 if low else 130)
		var b := Box.make(look)
		b.name = d["id"]
		picker.add(b, d["id"], "Build", d["run"], d["deeds"])
		g.foresee(b, d["deeds"])
		boxes.append(b)
	if boxes.is_empty():
		g._centred(v, FM.italic("Nothing can be built here.", 15, FM.INK_SOFT))
	else:
		v.add_child(Box.row(boxes, _room(160)))
	var row := FM.row([FM.button("Close", close, "btn_slate", 16)], 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	picker.finish(g, row, "Build")


## A development of the region's offer, built with the region's card as the hand would.
func _development(p: PlayerState, r: Dictionary, card: String, id: String) -> Dictionary:
	var rules = g.m.rules
	var data: Dictionary = rules.dev.data(id)
	var c := Box.chips_of(data)
	var held: bool = g._held_cards(p).has(card)
	var cost: Dictionary = rules.dev.cost(r, tid).duplicate()
	var why := NO_CARD
	var entry := {}
	if held:
		entry = g._entry(p, card, id, "develop", {"id": id, "tid": tid}, "m_relief")
		why = "" if entry["act"].is_valid() else (entry["why"] if entry["why"] != "" else "It can't be built now.")
		if int(entry["cost"]) > 0:
			cost["energy"] = entry["cost"]
	var note: String = c["note"]
	if entry.get("project", false) and note == "":
		note = "A project: paid over rounds."
	return {"id": id,
		"box": {"title": id, "pic": func(px): return g.choices._building(id, px), "chips": c["chips"], "note": note, "why": why,
			"tip": "%s: %s" % [id, data.get("text", "")], "badge": Box.price_badge(cost)},
		"run": func():
			close()
			entry["act"].call(),
		"deeds": func(): return g._play_deeds(entry) if held else []}


## Fort, railway, road, and what Wilds can be turned into.
func _builds(p: PlayerState) -> Array:
	var s: GameState = g.m.state
	var options: Array = []       # [what, into, name]
	for what in Region.BUILD_NAMES:
		options.append([what, "", Region.BUILD_NAMES[what]])
	if s.TTYPE.get(tid, "") == "Wilds":
		for into in Content.table("TYPES")["Wilds"]["into"].get(s.TT.get(tid, "plains"), []):
			options.append(["wilds", into, into])
	var out: Array = []
	for o in options:
		var check: Dictionary = g.m.rules.check_build(p, o[0], tid, o[1])
		var cmd := {"type": "build", "what": o[0], "tid": tid}
		if o[1] != "":
			cmd["into"] = o[1]
		var why: String = check["why"]
		var args := cmd.duplicate(true)
		args.erase("type")
		if why == "" and g.online != null and App.net.client.sent_already("build", args):
			why = "Waiting for the host"
		var icon: String = Region.BUILD_ICONS.get(o[0], "develop")
		var into: String = o[1]
		var pic := func(px): return FM.figure(FM.place(into), Vector2(px, px)) if into != "" else FM.icon_rect(icon, roundi(px * 0.75))
		var title: String = "Clear for " + into if into != "" else o[2]
		out.append({"id": o[2],
			"box": {"title": title, "pic": pic, "why": why, "note": "A project: paid over rounds." if check["project"] and why == "" else "",
				"tip": " · ".join([title] + g._price_words(check["price"], check["project"])), "badge": Box.price_badge(check["price"])},
			"run": func():
				close()
				g._acted_on = s.T[cmd["tid"]]["h"]
				g.send(cmd)
				g.refresh(),
			"deeds": func(): return g._cmd_deeds(cmd)})
	return out


## Escape and the right button close; 1 to 9 pick a box; Enter or Space build it. It comes before the game's own keys.
func input(ev: InputEvent) -> bool:
	if sheet == null or g.menu != "" or (g.game_menu != null and g.game_menu.is_open()) or (g.handover != null and g.handover.visible):
		return false
	var key: bool = ev is InputEventKey and ev.pressed and not ev.echo
	if (key and ev.keycode == KEY_ESCAPE) or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT):
		close()
		return true
	if not key or picker == null:
		return false
	if ev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		picker.commit()
		return true
	var n: int = ev.keycode - KEY_1
	if n < 0 or n > 8 or n >= picker.boxes.size():
		return false
	if not picker.boxes[n].disabled:
		picker.boxes[n].pressed.emit()
	return true


class Keys extends Node:
	var pop

	func _input(ev: InputEvent) -> void:
		if pop.input(ev):
			get_viewport().set_input_as_handled()
