## The estates across the top of the screen: favour, what each wants next, and the speech notes under them: who will
## like or mind what you are about to do, what has just changed, and a word when one is rested on. Their lines are
## data/v4/estate_lines.json.
extends Control

const Feel := preload("res://ui/feel.gd")
const Panel_ := preload("res://ui/panels/estates.gd")
const Voice := preload("res://core/v4/estate_voice.gd")
const H := 92.0
const MOST_W := 880.0
const FLASH := 2.5                    # seconds a note on a change stays, and a little more for a long line
const GREET := 4.0
const DWELL := 0.4                    # seconds the pointer rests on a cell before its estate speaks
const MOST_LINES := 4
const UNKNOWN := ["m_estates", "Objective"]
## what a counted check asks for: [icon, caption]
const CHECKS := {"territories": ["m_yield", "Gain land"], "regions": ["m_relief", "Regions"], "developed": ["works", "Develop"],
	"coast": ["ship", "Coast"], "big_towns": ["s_men", "Big towns"], "routes": ["m_road", "Routes"], "treaties": ["peace", "Treaties"],
	"units": ["infantry", "Army"], "ships": ["ship", "Fleet"]}
const EVENTS := {"treaty_signed": ["peace", "Treaty"], "battle_won": ["war", "Win battle"], "built": ["works", "Develop"],
	"coast_landed": ["ship", "Voyage"], "issue_resolved": ["morale", "Issues"], "mustered": ["infantry", "Raise units"],
	"operation_won": ["spies", "Spy work"], "rail_built": ["m_road", "Rail"], "route_opened": ["m_bazaar", "New route"],
	"territory_gained": ["m_yield", "Gain land"], "warship_built": ["ship", "Warship"]}
const GOOD_ICON := {"gold": "gold", "works": "works", "Grain": "grain", "Materiel": "steel", "Luxuries": "lux", "reputation": "reputation"}

var g
var plate: PanelContainer
var cells: HBoxContainer
var notes: Control                    # the speech notes' layer, over menus, choices and the drag
var _by := {}                         # estate -> its Cell
var _sig := ""
var _said := ""
var _src = null                       # the control the pointer is on, if it has notes
var _hover: Array = []
var _standing: Array = []             # the picked card's only play, or the pinned attack
var _flash: Array = []
var _flash_left := 0.0
var _was := {}                        # estate -> [favour, objective id] at the last look at this seat
var _was_key := ""
var _foretold := {}                   # "after.key|estate" -> the slots a note before it was filled with
var _greeted := {}                    # "match|seat" -> true
var _over := ""                       # the estate whose cell the pointer is on
var _dwell := 0.0
var _idle: Array = []                 # its line, while nothing else is said


func _init(game) -> void:
	g = game
	name = "EstatesBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## `room`: the free stretch between the left column and the goods plate.
func setup(room: Rect2) -> void:
	var w := minf(room.size.x, MOST_W)
	plate = FM.floating(self, Vector2(roundf(room.position.x + (room.size.x - w) * 0.5), room.position.y), Vector2(w, H), "light", 12, 3)
	cells = HBoxContainer.new()
	cells.add_theme_constant_override("separation", 0)
	plate.add_child(cells)
	notes = Control.new()
	notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notes.z_index = 205               # over the drag layer, menus and choices, under online messages
	add_child(notes)


## What a need is shown as: [icon, caption].
static func want(need: Dictionary) -> Array:
	match need["check"]:
		"event":
			var match_: Dictionary = need.get("match", {})
			if need["event"] == "paid":
				var key: String = match_.get("key", "")
				return [GOOD_ICON.get(key, "gold"), {"gold": "Spend Gold", "works": "Spend Works"}.get(key, "Spend")]
			if need["event"] == "built" and match_.get("family", "") == "rider":
				return ["cavalry", "Riders"]
			if need["event"] == "built" and match_.has("goods"):
				return ["works", "Industry"]
			return EVENTS.get(need["event"], UNKNOWN)
		"have":
			var key: String = need["key"]
			return [GOOD_ICON.get(key, "gold"), {"gold": "Hold Gold", "Grain": "Hold Grain", "reputation": "Reputation"}.get(key, "Hold")]
		"makes":
			return [GOOD_ICON.get(need["good"], "gold"), "Make %s" % ("Works" if need["good"] == "works" else String(need["good"]))]
		"own_type":
			return ["m_yield", "Places"]
	return CHECKS.get(need["check"], UNKNOWN)


# ------------------------------------------------------------------ the cells
func refresh(p: PlayerState) -> void:
	var est = g.m.rules.est
	var view: Array = est.view(p)
	var wants: Array = view.map(func(e):
		var id: String = p.objectives[e["estate"]]["id"]
		return [] if id == "" else want(est.data(e["estate"])["tree"]["nodes"][id]["need"]))
	var sig := str(view, wants)
	if sig != _sig:
		_sig = sig
		_build(view, wants)
	_look(p)
	_show()


## What has changed since the last look at this seat, one note for each estate it touches. Waits while the round is
## still being acted out or the device is being passed.
func _look(p: PlayerState) -> void:
	if g._replaying() or (g.handover != null and g.handover.visible):
		return
	var key := "%d|%d" % [g.m.get_instance_id(), g.me]
	var fresh := key != _was_key
	_was_key = key
	if fresh:
		_was = {}
		_foretold = {}
		_flash = []
	var moved: Array = []
	for e in p.estates:
		var now := [int(p.favour[e]), String(p.objectives[e]["id"])]
		if _was.has(e) and _was[e] != now:
			moved.append(_after(p, e, _was[e], now))
		_was[e] = now
	moved = moved.filter(func(n): return n["favour"] != 0 or n["text"] != "")
	if not moved.is_empty():
		var longest := 0
		for n in moved:
			longest = maxi(longest, n["text"].length())
		_say_for(moved, FLASH + longest * 0.02)


## The one thing estate e says about going from `was` to `now` ([favour, objective id]).
func _after(p: PlayerState, e: String, was: Array, now: Array) -> Dictionary:
	var d: int = now[0] - was[0]
	var why: String = p.estate_log[e].get("why", "")
	var key := ""
	if was[1] != "" and now[1] == "":
		key = "after.goal_met." + was[1]
	elif d != 0 and why == "neglect":
		key = "neglect.hit"
	elif d != 0 and why != "" and why != "goal":
		key = "after.%s.%s" % ["like" if d > 0 else "hate", why]
	else:
		key = Voice.mood_key(was[0], now[0])
		if key == "" and now[1] != was[1] and now[1] != "":
			key = "goal.new." + now[1]
	return {"estate": e, "sign": -1 if d < 0 else 1, "favour": d, "goal": false, "sure": true, "later": false,
		"text": "" if key == "" else _line(p, e, key)}


func _line(p: PlayerState, e: String, key: String) -> String:
	var rules = g.m.rules
	var vars: Dictionary = _foretold.get(key + "|" + e, {}).duplicate()
	vars.merge(Voice.vars_of(rules, p, e, {}), true)
	return Voice.line(e, key, vars, Voice.salt(rules, p))["text"]


func _say_for(list: Array, seconds: float) -> void:
	_flash = list
	_flash_left = seconds


## In the first round, once: the nation's own estate greets the player as soon as nothing is in the way.
func _greet() -> void:
	if g.m.state.turn != 1 or not g._my_turn() or g._held or g.overlay != null or g.menu != "" or g.drag_layer != null \
			or (g.handover != null and g.handover.visible) or (g.map3d != null and g.map3d.is_playing()):
		return
	var key := "%d|%d" % [g.m.get_instance_id(), g.me]
	if _greeted.has(key):
		return
	_greeted[key] = true
	var p: PlayerState = g.m.state.players[g.me]
	var common: Array = Content.table("ESTATES")["common"]
	for e in p.estates:
		var text := "" if common.has(e) else _line(p, e, "greeting")
		if text != "":
			_say_for([{"estate": e, "plain": true, "text": text}], GREET)
			_show()
			return


## What the estate whose cell is pointed at has on its mind.
func _idle_line(e: String) -> String:
	var p: PlayerState = g.m.state.players[g.me]
	var rules = g.m.rules
	var turn: int = g.m.state.turn
	var cfg: Dictionary = Content.table("ESTATES")
	var every := int(cfg["neglect_every"])
	var key := "idle." + String(rules.est.mood(p, e))
	if p.objectives[e]["id"] == "":
		key = "reward.waiting"
	elif turn % every == 0 and turn <= int(cfg["neglect_last"]) and int(p.estate_log[e]["rose"]) <= turn - every \
			and int(p.favour[e]) > 0:
		key = "neglect.soon"
	return _line(p, e, key)


func _build(view: Array, wants: Array) -> void:
	for c in cells.get_children():
		cells.remove_child(c)
		c.queue_free()
	_by = {}
	_said = ""                        # the edges are drawn on the new cells
	_over = ""                        # a new cell is not told the pointer is on it
	_idle = []
	var cw := (plate.size.x - 6.0) / maxi(1, view.size())
	for i in view.size():
		var cell := _cell(view[i], wants[i], cw)
		cell.divided = i > 0
		_by[view[i]["estate"]] = cell
		cells.add_child(cell)


func _cell(e: Dictionary, w: Array, width: float) -> Cell:
	var cell := Cell.new()
	cell.name = e["estate"]
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cell.tooltip_text = _tip(e)
	var nm: String = e["estate"]
	cell.under = func() -> float: return _under(nm)
	cell.mouse_entered.connect(func():
		_over = nm
		_dwell = 0.0)
	cell.mouse_exited.connect(func():
		if _over == nm:
			_hush())
	cell.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			Feel.Sfx.play("click")
			_hush()
			g._open_menu("Estates"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.position = Vector2(6, 2)
	v.size = Vector2(width - 12, H - 10)
	cell.add_child(v)
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 1)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := FM.row([FM.figure(ArtMap.estate(e["estate"]), Vector2(44, 44)), side], 3)
	v.add_child(head)
	if FM.font("strong").get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x <= width - 59.0:
		var l := FM.label(nm, 11, FM.INK_SOFT, "strong")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(l)
	var pips := Pips.new()
	pips.favour = int(e["favour"])
	pips.tint = FM.RED if int(e["favour"]) <= 1 else Panel_.MOOD_TINT[e["mood"]]
	pips.custom_minimum_size = Vector2(0, 13)
	side.add_child(pips)
	var waiting := w.is_empty()
	var caption := FM.label("Reward" if waiting else w[1], 12, FM.GREEN.darkened(0.25) if waiting else FM.INK, "strong")
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.clip_text = true
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(FM.row([FM.icon_rect("vp" if waiting else w[0], 16), caption], 3))
	if not waiting:
		var meter := FM.meter(e["progress"], e["need"], FM.GREEN, Vector2(20, 9))
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(FM.row([meter, FM.label("%d/%d" % [e["progress"], e["need"]], 11)], 4))
	for c in v.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cell


func _tip(e: Dictionary) -> String:
	var t: Array[String] = ["%s: favour %d of %d, %s" % [e["estate"], e["favour"], int(Content.table("ESTATES")["max"]), e["mood"]],
		"Likes: " + e["like"], "Hates: " + e["hate"], ""]
	if e["objective"] == "":
		t.append("A reward is waiting for your choice.")
	else:
		t.append("Wants: %s (%d of %d)" % [e["objective"], e["progress"], e["need"]])
		t.append("Reward, one of: " + " / ".join(e["rewards"]))
	t.append("")
	t.append("Devoted%s: %s" % [" (yours now)" if e["patron"] else "", e["patronage"]])
	t.append("%s: %s" % ["Rebellious now" if e["mood"] == "Rebellious" else "If Rebellious", e["penalty"]])
	return "\n".join(t)


# ------------------------------------------------------------------ speech notes
## The pointer is on `source`, which would do what `list` says.
func point(source: Control, list: Array) -> void:
	_src = source
	_hover = list
	_show()


func unpoint(source: Control) -> void:
	if is_instance_valid(_src) and _src == source:
		_src = null
		_hover = []
		_show()


## Notes that hold without the pointer: the only thing the picked card can do, or the pinned attack.
func stand(list: Array) -> void:
	_standing = list
	_show()


func _hush() -> void:
	_over = ""
	_idle = []
	_show()


## Where estate e's cell tooltip may start: under the strip, and under its note.
func _under(e: String) -> float:
	var y := plate.position.y + H + 8.0
	for b in notes.get_children():
		if b.get_meta("estate") == e:
			y = b.position.y + b.size.y + 6.0
	return y


func _process(delta: float) -> void:
	_greet()
	var changed := false
	# an estate speaks when its cell is rested on and nothing else is being said
	if _over != "" and _idle.is_empty() and _hover.is_empty() and _flash.is_empty() and _standing.is_empty() \
			and _by.has(_over):
		_dwell += delta
		if _dwell >= DWELL:
			var text := _idle_line(_over)
			if text != "":
				_idle = [{"estate": _over, "plain": true, "text": text}]
				changed = true
	# a rebuild frees buttons without telling them the pointer has left
	if not _hover.is_empty() and (not is_instance_valid(_src) or _src.is_queued_for_deletion() or not _src.is_visible_in_tree()):
		_src = null
		_hover = []
		changed = true
	if not _flash.is_empty():
		_flash_left -= delta
		# small talk gives way to a popup; a warning stays over it
		if _flash_left <= 0.0 or (_flash[0].get("plain", false) and (g.overlay != null or g.menu != "")):
			_flash = []
			changed = true
	if changed:
		_show()


func _show() -> void:
	for list in [_hover, _flash, _standing]:
		if not list.is_empty():
			say(list)
			return
	say(_idle)


## A speech note under each estate named in `list`; the others go.
func say(list: Array) -> void:
	var said := str(list)
	if said == _said:
		return
	_said = said
	for c in notes.get_children():
		notes.remove_child(c)
		c.queue_free()
	var of := {}                      # estate -> its notes
	for n in list:
		# what was foretold lends its slots to what is said once it has happened
		var after: String = Voice.after_key(n.get("key", ""))
		if after != "":
			_foretold[after + "|" + n["estate"]] = n["vars"]
		if _by.has(n["estate"]):
			if not of.has(n["estate"]):
				of[n["estate"]] = []
			of[n["estate"]].append(n)
	var order: Array = _by.keys()
	var crowded := false              # two notes side by side keep to their own cells
	for i in order.size() - 1:
		crowded = crowded or (of.has(order[i]) and of.has(order[i + 1]))
	var cw := (plate.size.x - 6.0) / maxi(1, order.size())
	# narrow cells: crowded notes fan out a little past their cells, so that a full line still fits
	var fan := clampf(140.0 - cw, 0.0, 22.0) if crowded else 0.0
	var width := cw + fan - 2.0 if crowded else cw + 30.0
	for i in order.size():
		var name_: String = order[i]
		var sum := 0
		for n in of.get(name_, []):
			sum += int(n.get("sign", 0))
		_by[name_].edge = signi(sum) if of.has(name_) else 0
		_by[name_].queue_redraw()
		if of.has(name_):
			var mid := plate.position.x + 3.0 + cw * (i + 0.5)
			_bubble(name_, of[name_], mid, mid + fan * (i - (order.size() - 1) * 0.5), width)
	# stay lit over an open menu or a choice
	plate.z_index = 0
	if notes.get_child_count() > 0 and (g.menu != "" or g.overlay != null):
		plate.z_index = 201 if g.overlay != null else 186


## `tip`: where the estate's cell is; `mid`: where the bubble would like to sit.
func _bubble(estate: String, list: Array, tip: float, mid: float, width: float) -> void:
	var b := Bubble.new()
	b.set_meta("estate", estate)
	b.add_theme_stylebox_override("panel", FM.box("panel_single", 10, 4))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	b.add_child(v)
	var inner := width - 8.0
	for n in list:
		if not n.get("plain", false):
			v.add_child(_head(n))
		var text: String = n.get("text", "")
		if text != "" and not n.get("sure", true) and not n.get("hedged", false) and not n.get("later", false):
			text = "If it works: " + text
		if text != "":
			var l := FM.wrap(FM.label(text, 12 if inner >= 140.0 else 11), inner)
			l.max_lines_visible = MOST_LINES
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_constant_override("line_spacing", -1)
			v.add_child(l)
	for c in b.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notes.add_child(b)
	var x := clampf(mid - width * 0.5, 4.0, get_viewport_rect().size.x - width - 4.0)
	b.tip = tip - x
	b.size = Vector2(width, 0)
	b.position = Vector2(x, plate.position.y + H + 8.0).round()
	b.reset_size.call_deferred()
	if not Feel.reduced():
		b.modulate.a = 0.0
		var t := b.create_tween().set_parallel(true)
		var dur := 0.14 / Feel.speed()
		t.tween_property(b, "modulate:a", 1.0, dur)
		t.tween_property(b, "position:y", b.position.y, dur).from(b.position.y - 6.0)


## The mark over a line: the arrow, the favour it moves, the goal's count and whether it comes later.
func _head(n: Dictionary) -> Control:
	var up: bool = int(n["sign"]) > 0
	var tint: Color = FM.GREEN.darkened(0.25) if up else FM.RED
	var head := FM.row([Arrow.new(up, tint)], 4)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	if int(n["favour"]) != 0:
		head.add_child(FM.label("%+d" % int(n["favour"]), 14, tint, "strong"))
	if n.get("goal", false):
		head.add_child(FM.label("%d/%d" % [int(n["progress"]), int(n["need"])], 13, FM.INK, "strong"))
	if n.get("later", false):
		head.add_child(FM.icon_rect("timer", 14))
	return head


# ------------------------------------------------------------------ drawn parts
class Cell extends Control:
	var edge := 0                     # 1 or -1 while a note shows under it
	var divided := false

	func _draw() -> void:
		var ci := get_canvas_item()
		if divided:
			FM.Ink.line(ci, Vector2(0.5, 6), Vector2(0.5, size.y - 6), Color(FM.INK, 0.35), 0.9, int(position.x))
		if edge != 0:
			var r := Rect2(Vector2(2, 1), size - Vector2(4, 2))
			var col: Color = FM.GREEN if edge > 0 else FM.RED
			draw_rect(r, Color(col, 0.14))
			draw_rect(r, col, false, 2.0)

	var under: Callable               # -> where the tooltip may start (read by ui/tips.gd): not on the speech note


class Pips extends Control:
	var favour := 0
	var tint := Color.WHITE

	func _draw() -> void:
		var step := minf(13.0, size.x / 5.0)
		var x := (size.x - step * 5.0) * 0.5 + step * 0.5
		for i in 5:
			var at := Vector2(x + i * step, size.y * 0.5)
			var r := step * 0.5 - 1.0
			draw_circle(at, r, tint if i < favour else FM.SHADE)
			draw_arc(at, r, 0.0, TAU, 20, FM.RED if favour <= 1 else FM.INK, 1.2, true)


class Arrow extends Control:
	var up := true
	var tint := Color.WHITE

	func _init(is_up: bool, col: Color) -> void:
		up = is_up
		tint = col
		custom_minimum_size = Vector2(12, 14)

	func _draw() -> void:
		var m := size * 0.5
		var d := -1.0 if up else 1.0
		var pts := PackedVector2Array([m + Vector2(0, 7 * d), m + Vector2(6, 0), m + Vector2(2, 0), m + Vector2(2, -6 * d),
			m + Vector2(-2, -6 * d), m + Vector2(-2, 0), m + Vector2(-6, 0)])
		draw_colored_polygon(pts, tint)


class Bubble extends PanelContainer:
	var tip := 0.0                    # where its pointer is, from the left edge

	func _draw() -> void:
		var at := clampf(tip, 10.0, size.x - 10.0)
		var pts := PackedVector2Array([Vector2(at - 7, 2), Vector2(at, -7), Vector2(at + 7, 2)])
		draw_colored_polygon(pts, FM.PAPER)
		draw_polyline(pts, FM.INK, 1.2, true)
