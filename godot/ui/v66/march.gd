## Plotting a march for the selected army on the V6.6 table: the reach, the way, the cover, the plate by the army with
## its cover and odds, and the aim asked before the first hostile order against a nation. As in ui/game.gd.
extends RefCounted

const MoveBar := preload("res://ui/move_bar.gd")
const Bits := preload("res://ui/bits.gd")

var t                              # the table
var field := {}                    # the selected army's ways over the hexes; {} if it can't march
var pin := {}                      # an order waiting to be confirmed: {army, turn, hex, cover, storm}
var hover: Vector2i = Terrain.NO_HEX
var note := ""                     # why the last click could not widen the cover
var plate: PanelContainer
var _bar: MoveBar
var _points: Label
var _cover_n: Label
var _cover_row: Control
var _hint: Label
var _fight: VBoxContainer
var _go: Button
var _title: Label
var _sig := ""


func _init(table) -> void:
	t = table
	plate = PanelContainer.new()
	plate.name = "MarchPlate"
	plate.add_theme_stylebox_override("panel", FM.box("panel", 16, 9))
	plate.visible = false
	t.add_child(plate)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	plate.add_child(v)
	_title = FM.label("", 15, FM.INK, "strong")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)
	var row := FM.row([], 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	_bar = MoveBar.new()
	row.add_child(_bar)
	_points = FM.italic("", 14, FM.INK)
	row.add_child(_points)
	_cover_n = FM.label("", 14, FM.INK, "strong")
	_cover_row = FM.row([FM.icon_rect("s_width", 18), _cover_n], 3)
	_cover_row.name = "Cover"
	row.add_child(_cover_row)
	_hint = FM.italic("", 13, FM.RED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_hint)
	_fight = VBoxContainer.new()
	_fight.add_theme_constant_override("separation", 3)
	v.add_child(_fight)
	_go = FM.button("March", confirm, "btn_red", 16)
	_go.name = "Go"
	_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_go.focus_mode = Control.FOCUS_NONE
	v.add_child(_go)
func army() -> Dictionary:
	if t.sel.get("kind", "") != "army":
		return {}
	for a in t.m.state.armies:
		if str(a["id"]) == str(t.sel["id"]):
			return a
	return {}


func mine() -> bool:
	var a := army()
	return not a.is_empty() and a["owner"] == t.me and t.my_turn()


func _on() -> bool:
	return t.map3d != null and t.m.state.mhex != null and t.m.rules.ter != null and t.m.rules.ter.on()


## The army changed, or the game did: the reach again, and whether the pinned march still stands.
func refresh() -> void:
	field = {}
	if mine() and _on():
		field = t.m.rules.ter.march_field(army())
	if pin.is_empty():
		note = ""
		return
	var keep: bool = not field.is_empty() and str(pin["army"]) == str(army()["id"]) and pin["turn"] == t.m.state.turn
	keep = keep and not t.m.rules.ter.march_path(field, pin["hex"])["path"].is_empty()
	if keep:
		pin["cover"] = t.m.rules.ter.cover_clean(army(), field, pin["hex"], pin["cover"])
	else:
		pin = {}
		note = ""


func cancel() -> bool:
	if pin.is_empty():
		return false
	pin = {}
	note = ""
	return true


# ------------------------------------------------------------------ the map
## A click while the selected army can march: edit the pinned cover, confirm, or move the pin. `under`: your army that
## was clicked, if any. False: the click means something else.
func click(hit: Vector2i, under: Dictionary) -> bool:
	if field.is_empty() or hit == Terrain.NO_HEX:
		return false
	var a := army()
	var ter: Terrain = t.m.rules.ter
	var from: Vector2i = field["from"]
	var wide := MiniHex.cover_max(a) > 1
	var pinned := not pin.is_empty()
	note = ""
	if pinned:
		var to: Vector2i = pin["hex"]
		var cover: Array = pin["cover"]
		if hit == to:
			confirm()
			return true
		if cover.has(hit):
			pin["cover"] = MiniHex.joined(to, cover.filter(func(k): return k != hit), MiniHex.cover_max(a))
			t.refresh()
			return true
		if ter.cover_options(a, field, to, cover).has(hit):
			pin["cover"] = cover + [hit]
			t.refresh()
			return true
		if wide and cover.size() >= MiniHex.cover_max(a) and MiniHex.neighbours(hit).any(func(nb): return cover.has(nb)) \
				and (field["range"].has(hit) or field["own"].has(hit) or hit == from):
			var n: int = a["units"].size()
			note = "%d hexes at most" % MiniHex.cover_max(a)
			plate.tooltip_text = "Covers its %d hexes" % n if n >= MiniHex.COVER_MAX else "Only %d units: %d hexes at most" % [n, n]
			t.refresh()
			return true
	if not under.is_empty() and str(under["id"]) != str(a["id"]):
		return false
	var own_piece: bool = not pinned and not under.is_empty()
	if own_piece or hit == from:
		if not wide:
			return false
		_pin(from)
		return true
	if field["range"].has(hit):
		_pin(hit)
		return true
	return false


func _pin(to: Vector2i) -> void:
	var a := army()
	var cover: Array = t.m.state.mhex.footprint(a) if to == field["from"] else t.m.rules.ter.cover_default(a, field, to)
	pin = {"hex": to, "cover": cover, "army": a["id"], "turn": t.m.state.turn}
	t.refresh()


func _route() -> Dictionary:
	var to: Vector2i = hover
	if not pin.is_empty():
		to = pin["hex"]
	if field.is_empty() or to == Terrain.NO_HEX:
		return {"path": [], "cost": [], "reach": 0}
	return t.m.rules.ter.march_path(field, to)


func _ordered() -> Dictionary:
	var order: Dictionary = army().get("order", {})
	return order if order.get("kind", "") == "march" else {}


func _cover_shown() -> Dictionary:
	var out := {"cover": [], "more": {}, "chosen": false, "n": 0}
	var a := army()
	if a.is_empty() or t.m.state.mhex == null:
		return out
	out["n"] = t.m.state.mhex.footprint(a).size()
	if field.is_empty():
		return out
	var ter: Terrain = t.m.rules.ter
	if not pin.is_empty():
		out["cover"] = pin["cover"]
		out["more"] = ter.cover_options(a, field, pin["hex"], pin["cover"])
		out["chosen"] = true
	elif field["range"].has(hover):
		out["cover"] = ter.cover_default(a, field, hover)
	elif not _ordered().is_empty():
		out["cover"] = _ordered()["cover"]
		out["chosen"] = true
	if not out["cover"].is_empty():
		out["n"] = out["cover"].size()
	return out


## Those the pinned march would be hostile to: it ends on their land or on their army.
func targets() -> Array:
	var out: Array = []
	var a := army()
	if pin.is_empty() or a.is_empty() or field.is_empty() or pin["hex"] == field["from"]:
		return out
	var war = t.m.rules.war
	var mh: MiniHex = t.m.state.mhex
	var tid: String = mh.tid[mh.index[pin["hex"]]]
	var holder: Variant = t.m.rules.ter.holder(tid)
	if holder != null and not (holder is int and holder == t.me):
		if holder is int:
			var e = t.e
			var crossing: bool = e != null and e.pol != null and e.pol.may_cross(t.me, t.m.state.T[tid]["h"])
			if not crossing:
				out.append(holder)
		else:
			out.append(holder)
	var sight: PackedByteArray = war.sight(t.me)
	for b in t.m.state.armies:
		var q: int = b["owner"]
		if q == t.me or q < 0 or out.has(q) or b["units"].is_empty():
			continue
		if t.m.rules.ter.army_seen(t.me, sight, b) and mh.footprint(b).any(func(k): return pin["cover"].has(k)):
			out.append(q)
	return out


## Nations hit by the pin against whom no aim is named yet: the first hostile order asks for one.
func unaimed() -> Array:
	var e = t.e
	if e == null or e.war == null:
		return []
	return targets().filter(func(q): return q is int and e.war.aims_against(t.me, q).is_empty() \
		and not e.war.aim_targets(t.me, q).is_empty())


func _command() -> Dictionary:
	var cmd := {"type": "march", "army": pin["army"], "hex": pin["hex"], "cover": pin["cover"]}
	if pin.get("storm", false):
		cmd["storm"] = true
	return cmd


func _idle() -> bool:
	if pin.is_empty() or field.is_empty() or pin["hex"] != field["from"]:
		return false
	var now: Array = t.m.state.mhex.footprint(army())
	var cover: Array = pin["cover"]
	return now.size() == cover.size() and cover.all(func(k): return now.has(k))


func confirm() -> void:
	if pin.is_empty() or army().is_empty() or not t.my_turn():
		return
	if _route()["path"].is_empty() or _idle():
		return
	var ask := unaimed()
	if not ask.is_empty():
		t.ask_aim(ask[0], confirm)
		return
	var cmd := _command()
	pin = {}
	note = ""
	hover = Terrain.NO_HEX
	t.send(cmd)


# ------------------------------------------------------------------ drawing
func draw() -> void:
	var a := army()
	var route := _route()
	var shown := _cover_shown()
	var pinned := not pin.is_empty()
	if not a.is_empty() and route["path"].is_empty() and not _ordered().is_empty():
		var order := _ordered()
		route = {"path": order["path"], "cost": order["cost"], "reach": order["path"].size() - 1}
		pinned = true
	if t.map3d != null:
		t.map3d.show_path(route["path"], route["reach"], pinned)
		t.map3d.show_cover(shown["cover"], shown["more"], shown["chosen"])
	if a.is_empty() or a["owner"] != t.me:
		return
	var general: Variant = a.get("general", {})
	_title.text = str(general.get("name", "Army")) if general is Dictionary and not general.is_empty() else "Army"
	var full: float = t.m.rules.ter.army_mp(a) if _on() else 0.0
	var takes := 0.0
	if route["reach"] > 0:
		takes = minf(route["cost"][-1], full)
	_bar.set_points(full, full, takes)
	_points.text = "%s/%s" % [_num(takes), _num(full)]
	var most := MiniHex.cover_max(a)
	_cover_row.visible = most > 1
	_cover_n.text = "%d/%d" % [shown["n"], most]
	_cover_row.tooltip_text = "Covers %d of %d hexes" % [shown["n"], most]
	_hint.text = note if not pin.is_empty() else ""
	_hint.visible = _hint.text != ""
	if note == "":
		plate.tooltip_text = "Shaded: how far it can go\nClick a hex there, then click it again or press Enter."
	_fill_fight()
	_go.visible = not pin.is_empty()
	_go.disabled = _idle()
	_go.text = _word()


func _word() -> String:
	if pin.is_empty():
		return "March"
	if not field.is_empty() and pin["hex"] == field["from"]:
		return "Draw in" if pin["cover"].size() < t.m.state.mhex.footprint(army()).size() else "Spread out"
	if not unaimed().is_empty():
		return "Name an aim"
	return "Attack" if not _odds().is_empty() else "March"


func _odds() -> Dictionary:
	var plan: Dictionary = pin if not pin.is_empty() else _ordered()
	if plan.is_empty() or army().is_empty() or army()["owner"] != t.me:
		return {}
	return t.m.rules.war.odds(army(), plan["hex"], plan["cover"])


func _walled() -> bool:
	if pin.is_empty() or t.m.state.mhex == null:
		return false
	var mh: MiniHex = t.m.state.mhex
	var tid: String = mh.tid[mh.index[pin["hex"]]]
	var holder: Variant = t.m.rules.ter.holder(tid)
	return holder != null and not (holder is int and holder == t.me) and t.m.rules.war.walls_left(tid) > 0


func _fill_fight() -> void:
	var odds := _odds()
	var foes: Array = targets()
	var walled := _walled()
	var sig := str([odds, foes, walled, pin.get("storm", false), pin.get("army", -1)])
	if sig == _sig:
		return
	_sig = sig
	for c in _fight.get_children():
		_fight.remove_child(c)
		c.queue_free()
	if not odds.is_empty():
		var chance := float(odds["chance"])
		var bar := Bits.odds(chance, 1.0 - chance, 0.0, Vector2(200, 18))
		bar.name = "Odds"
		bar.tooltip_text = "Odds of winning %d%%\nStrength %s against %s." % [roundi(chance * 100.0), _num(odds["att"]), _num(odds["def"])]
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_fight.add_child(bar)
	for q in foes:
		var who: String = t.m.state.players[q].civ if q is int else t.Names.kingdom(q)
		var l := FM.row([FM.icon_rect("war", 18), FM.label(str(who), 13, FM.RED, "strong")], 4)
		l.alignment = BoxContainer.ALIGNMENT_CENTER
		Bits.still(l, "Hostile with %s" % who)
		_fight.add_child(l)
	if walled:
		var on: bool = pin.get("storm", false)
		var storm := FM.button("Storm the walls ✓" if on else "Storm the walls", func():
			pin["storm"] = not pin.get("storm", false)
			t.refresh(), "btn", 13)
		storm.name = "Storm"
		storm.focus_mode = Control.FOCUS_NONE
		storm.tooltip_text = "Storm\nAssault at once, at a cost, instead of laying siege."
		storm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_fight.add_child(storm)


static func _num(x: float) -> String:
	x = snappedf(x, 0.1)
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x


## Every frame: the plate stands by the army's piece, inside the free part of the screen.
func place() -> void:
	var at: Variant = null
	if t.map3d != null and mine() and t.picked == "" and not t.covered():
		at = t.map3d.army_on_screen(army()["id"])
		if at == null and not field.is_empty():
			at = t.free_rect().get_center()
	plate.visible = at != null
	if at == null:
		return
	plate.reset_size()
	var room: Rect2 = t.free_rect()
	var spot: Vector2 = at + Vector2(70, -plate.size.y * 0.5)
	# beside the piece and the hexes in question, on whichever side has room
	if spot.x + plate.size.x > room.end.x:
		spot.x = at.x - 70 - plate.size.x
	plate.position = spot.clamp(room.position, (room.end - plate.size).max(room.position)).round()
