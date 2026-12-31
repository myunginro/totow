## The nations as a web: yours in the middle, the others round it, each crest in a ring that shows its reputation. A line
## says how two stand: red and jagged = Hostile, blue double = Non-aggression, green dashes = Open Border, a travelling
## caravan = a trade route, thin grey = a neighbour one can deal with, none = no contact. A round counter on a treaty;
## a red flag at one's own end = a Grievance. Pointing at a crest lights its lines.
extends Control

const Bits := preload("res://ui/bits.gd")
const Names := preload("res://ui/names.gd")

const NODE_R := 34.0
const HOME_R := 48.0
const GREY := Color("#9d988f")
const BLUE := Color("#3f5f86")

signal picked(pid: int)

var g
var me := 0
var chosen := -1
var hover := -1
var spots := {}             # pid -> Vector2
var ties: Array = []        # {"a", "b", "war", "nap", "border", "routes", "deal"}: a is always me on my own lines
var flags: Array = []       # [holder, against]
var _nodes := {}            # pid -> Button
var _marks: Array = []      # invisible tooltip spots, rebuilt with the layout
var _caravans: Array = []


func setup(game, viewer: PlayerState, who: int) -> void:
	g = game
	me = viewer.pid
	chosen = who
	name = "Web"
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var s: GameState = g.m.state
	var dip = g.m.rules.dip
	for a in s.players.size():
		for b in range(a + 1, s.players.size()):
			var x: int = a
			var y: int = b
			if y == me:
				x = b
				y = a
			var t := {"a": x, "b": y, "war": g.m.rules.at_war(x, y), "nap": _left(dip.treaty(x, y, "Non-aggression")),
				"border": _left(dip.treaty(x, y, "Open Border")), "routes": 0, "deal": false}
			if x == me:
				t["routes"] = dip._routes_between(x, y)
				t["deal"] = dip.can_deal(x, y) == ""
			ties.append(t)
	for q in s.players:
		if q.pid == me:
			continue
		if dip.grievance(me, q.pid):
			flags.append([me, q.pid])
		if dip.grievance(q.pid, me):
			flags.append([q.pid, me])
	for q in s.players:
		var b := _node(q)
		_nodes[q.pid] = b
		add_child(b)
	resized.connect(_layout)
	_layout.call_deferred()


func _left(t: Dictionary) -> int:
	return -1 if t.is_empty() else maxi(0, int(t["until"]) - g.m.state.turn)


func _layout() -> void:
	if size.x < 10.0:
		return
	var s: GameState = g.m.state
	var mid := Vector2(size.x * 0.5, (size.y - 26.0) * 0.5 + 2.0)
	var rx := size.x * 0.5 - 76.0
	var ry := mid.y - NODE_R - 12.0
	var others: Array = s.players.filter(func(q): return q.pid != me)
	spots = {me: mid}
	for i in others.size():
		var at := -PI / 2.0 + TAU * i / others.size()
		# the lowest nodes keep clear of the key and their own names
		spots[others[i].pid] = mid + Vector2(cos(at) * rx, sin(at) * (ry if sin(at) < 0.0 else ry - 20.0))
	for pid in _nodes:
		var b: Button = _nodes[pid]
		var r: float = HOME_R if pid == me else NODE_R
		b.size = Vector2(maxf(r * 2.0 + 12.0, 128.0), r * 2.0 + 36.0)
		b.position = (spots[pid] - Vector2(b.size.x * 0.5, r + 4.0)).round()
	_place_marks()
	queue_redraw()


func _node(q: PlayerState) -> Button:
	var s: GameState = g.m.state
	var dip = g.m.rules.dip
	var pid: int = q.pid
	var mine: bool = pid == me
	var r: float = HOME_R if mine else NODE_R
	var b := Button.new()
	b.name = q.civ
	b.flat = true
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var said: Array = [q.civ, "Reputation %d of 10, %d point%s" % [q.reputation, q.vp, "" if q.vp == 1 else "s"]]
	var offer: bool = not mine and dip.open_offer(me, pid).get("to", -1) == me
	if not mine:
		if g.m.rules.at_war(me, pid):
			said.append("Hostile to you")
		if offer:
			said.append("An offer of theirs waits")
		var why: String = dip.can_deal(me, pid)
		if why != "":
			said.append("No contact: no shared border or route")
	b.tooltip_text = "\n".join(said)
	var tex: Texture2D = g._emblem(q.civ)
	b.draw.connect(func():
		var c := Vector2(b.size.x * 0.5, r + 4.0)
		var ci := b.get_canvas_item()
		if pid == chosen:
			b.draw_circle(c, r + 8.0, Color(FM.SKY, 0.8))
		b.draw_circle(c, r, FM.PAPER)
		# the ring: reputation, ten parts
		var tint: Color = FM.RED if dip.hated(pid) else (FM.GOLD if q.reputation >= 7 else BLUE)
		for i in 10:
			var from := -PI / 2.0 + TAU * i / 10.0 + 0.04
			b.draw_arc(c, r - 3.5, from, from + TAU / 10.0 - 0.08, 6, tint if i < q.reputation else Color(FM.INK, 0.12), 6.0, true)
		b.draw_arc(c, r, 0, TAU, 48, FM.INK, 1.5, true)
		b.draw_arc(c, r - 7.0, 0, TAU, 48, FM.INK, 1.0, true)
		var box := Vector2(r, r) * 1.3
		var k := minf(box.x / tex.get_width(), box.y / tex.get_height())
		var sz := tex.get_size() * k
		b.draw_texture_rect(tex, Rect2(c - sz * 0.5, sz), false)
		# the number, small, at the foot of the ring
		var at := c + Vector2(r * 0.74, r * 0.66)
		b.draw_circle(at, 10.0, FM.PAPER)
		b.draw_arc(at, 10.0, 0, TAU, 24, tint, 2.0, true)
		b.draw_string(FM.font("strong"), at + Vector2(-10, 5), str(q.reputation), HORIZONTAL_ALIGNMENT_CENTER, 20, 13, FM.INK)
		if offer:
			var o := c + Vector2(r * 0.74, -r * 0.7)
			b.draw_circle(o, 13.0, FM.PAPER)
			b.draw_arc(o, 13.0, 0, TAU, 24, FM.RED, 2.0, true)
			b.draw_texture_rect(FM.icon("offer"), Rect2(o - Vector2(10, 10), Vector2(20, 20)), false)
		var nm: String = "You" if mine else Names.short(q.civ)
		var f := FM.font("strong")
		var wide := minf(f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 10.0, b.size.x)
		var label := Rect2(c.x - wide * 0.5, c.y + r + 3.0, wide, 18.0)
		b.draw_rect(label, Color(FM.PAPER, 0.9))
		b.draw_string(f, Vector2(label.position.x, label.position.y + 14.0), nm, HORIZONTAL_ALIGNMENT_CENTER, wide, 14, FM.INK)
		FM.Ink.line(ci, Vector2(label.position.x + 3, label.end.y), Vector2(label.end.x - 3, label.end.y), Color(q.color, 0.9), 3.0, pid))
	b.pressed.connect(func():
		picked.emit(pid))
	b.mouse_entered.connect(func(): _point(pid))
	b.mouse_exited.connect(func(): _point(-1))
	return b


func _point(pid: int) -> void:
	hover = pid
	for q in _nodes:
		var tied: bool = ties.any(func(x): return _drawn(x) and [x["a"], x["b"]].has(pid) and [x["a"], x["b"]].has(q))
		var near: bool = pid < 0 or pid == me or q == pid or q == me or tied
		_nodes[q].modulate.a = 1.0 if near else 0.35
	for c in _caravans:
		c.modulate.a = 1.0 if pid < 0 or pid == me or c.get_meta("to") == pid else 0.12
	queue_redraw()


func _drawn(t: Dictionary) -> bool:
	return t["war"] or t["nap"] >= 0 or t["border"] >= 0 or (t["a"] == me and (t["routes"] > 0 or t["deal"]))


## The ends of a tie, clear of both rings.
func _ends(t: Dictionary) -> Array:
	var a: Vector2 = spots[t["a"]]
	var b: Vector2 = spots[t["b"]]
	var along := (b - a).normalized()
	return [a + along * ((HOME_R if t["a"] == me else NODE_R) + 7.0), b - along * ((HOME_R if t["b"] == me else NODE_R) + 7.0)]


func _draw() -> void:
	if spots.is_empty():
		return
	# others' first and faint, so that yours lie on top
	for own in [false, true]:
		for t in ties:
			if (t["a"] == me) != own or not _drawn(t):
				continue
			var alpha := 1.0 if own else 0.45
			if hover >= 0 and hover != me:
				alpha = 1.0 if t["a"] == hover or t["b"] == hover else 0.08
			var e := _ends(t)
			_tie(t, e[0], e[1], alpha, own)
	for f in flags:
		_flag(f[0], f[1])
	_key()


func _tie(t: Dictionary, a: Vector2, b: Vector2, alpha: float, own: bool) -> void:
	var along := (b - a).normalized()
	var side := along.orthogonal()
	var thick := 1.0 if own else 0.6
	if t["war"]:
		_jagged(a, b, Color(FM.RED, alpha), 3.4 * thick)
		var m := a.lerp(b, 0.5)
		var r := 15.0 if own else 10.0
		draw_circle(m, r, Color(FM.PAPER, alpha))
		draw_arc(m, r, 0, TAU, 24, Color(FM.RED, alpha), 2.0, true)
		draw_texture_rect(FM.icon("war"), Rect2(m - Vector2(r, r) * 0.82, Vector2(r, r) * 1.64), false, Color(1, 1, 1, alpha))
		return
	var both: bool = t["nap"] >= 0 and t["border"] >= 0
	if t["nap"] >= 0:
		var off := side * (6.0 if both else 0.0)
		for s in [-2.6, 2.6]:
			draw_line(a + off + side * s, b + off + side * s, Color(BLUE, alpha), 2.6 * thick, true)
	if t["border"] >= 0:
		var off := side * (-7.0 if both else 0.0)
		draw_dashed_line(a + off, b + off, Color(FM.GREEN, alpha), 4.5 * thick, 9.0, true, true)
	if t["nap"] < 0 and t["border"] < 0:
		draw_line(a, b, Color(GREY, alpha * 0.85), minf(1.4 + 1.1 * t["routes"], 4.5), true)
	if own:
		for x in _counters(t, a, b):
			draw_circle(x[0], 11.0, Color(FM.PAPER, alpha))
			draw_arc(x[0], 11.0, 0, TAU, 24, Color(x[2], alpha), 2.4, true)
			draw_string(FM.font("strong"), x[0] + Vector2(-11, 5), str(x[1]), HORIZONTAL_ALIGNMENT_CENTER, 22, 13, Color(FM.INK, alpha))


## [at, rounds left, ink, tooltip] for the treaties on one of my lines.
func _counters(t: Dictionary, a: Vector2, b: Vector2) -> Array:
	var out: Array = []
	var both: bool = t["nap"] >= 0 and t["border"] >= 0
	if t["nap"] >= 0:
		out.append([a.lerp(b, 0.4 if both else 0.5), t["nap"], BLUE, "Non-aggression\n%d rounds left" % t["nap"]])
	if t["border"] >= 0:
		out.append([a.lerp(b, 0.64 if both else 0.5), t["border"], FM.GREEN, "Open Border\n%d rounds left" % t["border"]])
	return out


func _jagged(a: Vector2, b: Vector2, col: Color, wide: float) -> void:
	var n := maxi(4, int(a.distance_to(b) / 13.0))
	var side := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array([a])
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + side * (6.0 if i % 2 == 0 else -6.0))
	pts.append(b)
	draw_polyline(pts, col, wide, true)


## A pennant at the holder's end of the line to the one it holds a Grievance against.
func _flag_at(holder: int, against: int) -> Vector2:
	var a: Vector2 = spots[holder]
	var along: Vector2 = (spots[against] - a).normalized()
	return a + along * ((HOME_R if holder == me else NODE_R) + 16.0)


func _flag(holder: int, against: int) -> void:
	var at := _flag_at(holder, against)
	var alpha := 0.12 if hover >= 0 and hover != me and holder != hover and against != hover else 1.0
	draw_line(at + Vector2(-6, 9), at + Vector2(-6, -12), Color(FM.INK, alpha), 2.0, true)
	var cloth := PackedVector2Array([at + Vector2(-6, -12), at + Vector2(12, -7), at + Vector2(-6, -1)])
	draw_colored_polygon(cloth, Color(FM.RED, alpha))
	draw_polyline(PackedVector2Array([cloth[0], cloth[1], cloth[2]]), Color(FM.INK, alpha), 1.2, true)


## The key along the foot.
func _key() -> void:
	var y := size.y - 10.0
	var x := 6.0
	var f := FM.font("body")
	for kind in ["War", "Pact", "Border", "Trade", "Cause"]:
		match kind:
			"War":
				_jagged(Vector2(x, y), Vector2(x + 34, y), FM.RED, 2.6)
			"Pact":
				for s in [-2.6, 2.6]:
					draw_line(Vector2(x, y + s), Vector2(x + 34, y + s), BLUE, 2.2, true)
			"Border":
				draw_dashed_line(Vector2(x, y), Vector2(x + 34, y), FM.GREEN, 4.0, 8.0, true, true)
			"Trade":
				draw_line(Vector2(x, y), Vector2(x + 34, y), GREY, 2.0, true)
				draw_texture_rect(FM.icon("caravan"), Rect2(x + 8, y - 10, 20, 20), false)
			"Cause":
				var at := Vector2(x + 18, y + 1)
				draw_line(at + Vector2(-6, 8), at + Vector2(-6, -10), FM.INK, 2.0, true)
				draw_colored_polygon(PackedVector2Array([at + Vector2(-6, -10), at + Vector2(10, -6), at + Vector2(-6, -1)]), FM.RED)
		draw_string(f, Vector2(x + 40, y + 5), kind, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, FM.INK_SOFT)
		x += 52.0 + f.get_string_size(kind, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x


## Tooltips on counters and flags, and the caravans going to and fro.
func _place_marks() -> void:
	for c in _marks + _caravans:
		remove_child(c)
		c.queue_free()
	_marks.clear()
	_caravans.clear()
	for t in ties:
		if t["a"] != me or not _drawn(t) or t["war"]:
			continue
		var e := _ends(t)
		for x in _counters(t, e[0], e[1]):
			_tip_spot(x[0], x[3])
		if t["routes"] > 0:
			var c := Caravan.new()
			# beside the line, clear of the counters on it
			var aside: Vector2 = (e[1] - e[0]).normalized().orthogonal() * 17.0
			c.from = e[0] + aside
			c.to = e[1] + aside
			c.texture = FM.icon("caravan")
			c.set_meta("to", t["b"])
			c.tooltip_text = "Trade\n%d route%s between you" % [t["routes"], "" if t["routes"] == 1 else "s"]
			_caravans.append(c)
			add_child(c)
	var s: GameState = g.m.state
	for f in flags:
		var held: Dictionary = s.grievances.get("%d|%d" % [f[0], f[1]], {})
		var why: String = str(held.get("why", ""))
		_tip_spot(_flag_at(f[0], f[1]), "Cause for war\n%s: %s. It fades in %d rounds" % ["You hold one against them" if f[0] == me else "They hold one against you", why,
			g.m.rules.dip.grievance_left(f[0], f[1])])


func _tip_spot(at: Vector2, tip: String) -> void:
	var c := Control.new()
	c.size = Vector2(22, 22)
	c.position = at - c.size * 0.5
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.tooltip_text = tip
	_marks.append(c)
	add_child(c)


## A small cart that travels along its line; it stands still when motion is turned down.
class Caravan extends TextureRect:
	var from := Vector2.ZERO
	var to := Vector2.ZERO

	func _init() -> void:
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter = Control.MOUSE_FILTER_PASS
		size = Vector2(26, 26)

	func _ready() -> void:
		size = Vector2(26, 26)
		set_process(not FM.Feel.reduced())
		_at(0.3)

	func _process(_delta: float) -> void:
		var k := fmod(Time.get_ticks_msec() / 9000.0, 2.0)
		_at(0.12 + 0.76 * (k if k < 1.0 else 2.0 - k))

	func _at(k: float) -> void:
		position = from.lerp(to, k) - size * 0.5
