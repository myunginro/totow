## The popup of a territory in the side panel: what stands there and what can be done with it. An empty building place
## opens the Develop popup instead (ui/panels/develop_pop.gd).
extends RefCounted

const LandMarks := preload("res://ui/land_marks.gd")
const Box := preload("res://ui/choice_box.gd")
const Region := preload("res://ui/panels/region.gd")

var g
var kind := ""            # "" or "land"
var tid := ""
var sheet: Control
var _seat := -1
var _sig := ""


func _init(game) -> void:
	g = game


func open(kind_: String, tid_: String) -> void:
	close()
	if kind_ == "build" and not g.m.rules.has_v65_rules():
		var rn: String = g.m.state.T[tid_]["h"]
		g.develop_pop.open("R:" + rn, rn, tid_)
		g.refresh()
		return
	kind = kind_
	tid = tid_
	_seat = g.me


func close() -> void:
	kind = ""
	_drop()


func _drop() -> void:
	_sig = ""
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
	if g.me != _seat or not s.T.has(tid) or not g.picking.is_empty() or g.overlay != null or g.drag_layer != null or g._held or s.over:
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
	var gives := LandMarks.row(s, tid, LandMarks.goods_of(s, tid), 30, true)
	gives.name = "Gives"
	v.add_child(gives)
	g._centred(v, FM.italic(ground.capitalize(), 16, FM.INK_SOFT))
	v.add_child(FM.rule())
	if kind == "build":
		_build_orders(v, p)
	else:
		_land(v, p)


func _build_orders(v: VBoxContainer, p: PlayerState) -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 380
	for card: String in g._held_cards(p):
		if not card.begins_with("C:"):
			continue
		var effect: Dictionary = g.m.rules.card_effect(p, card.substr(2))
		if not effect.has("commission") or Rules.Industry.site_problem(g.m.rules, p, effect["commission"], tid) != "":
			continue
		var args := {"tid": tid}
		var confirm := func():
			close()
			g._play_card(card, "card", args)
		g._option_row(box, g._entry(p, card.substr(2), "card", args, "develop", "", confirm))
	if box.get_child_count() == 0:
		g._line(box, "There is no eligible construction order in your hand.", 15, FM.INK_SOFT)
	v.add_child(Box.scroll(box, _room(150)))
	v.add_child(FM.button("Close", close, "btn_slate", 16))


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


## Escape and the right button close. It comes before the game's own keys.
func input(ev: InputEvent) -> bool:
	if sheet == null or g.menu != "" or (g.game_menu != null and g.game_menu.is_open()) or (g.handover != null and g.handover.visible):
		return false
	var key: bool = ev is InputEventKey and ev.pressed and not ev.echo
	if (key and ev.keycode == KEY_ESCAPE) or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT):
		close()
		return true
	return false


class Keys extends Node:
	var pop

	func _input(ev: InputEvent) -> void:
		if pop.input(ev):
			get_viewport().set_input_as_handled()
