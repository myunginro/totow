## A card's plain text laid out with icons: the icon stands in place of the word after a number ("+4 Works"), "draw 2
## cards" becomes +2 and a card, and "Pay 3 Gold:" a ruled price with an arrow. Words wrap and centre; the layout is
## worked out once and drawn once, so a moving card costs nothing. With `marks`, the first line of the text is a
## penalty and the second its price (Issues). The data stays plain text.
extends Control

const ICONS := {"Gold": "gold", "Works": "works", "Grain": "grain", "Materiel": "steel", "Luxuries": "lux", "Fuel": "fuel",
	"Energy": "energy", "Reputation": "reputation", "Veil": "veil"}
const MARKS := ["short", "resolve"]
const LEAD := 3.0                  # taken from each line's height, as the labels do

static var _price: RegEx
static var _draws: RegEx
static var _counts: RegEx
static var _names: RegEx
static var _letters: RegEx

var text := ""
var px := 14
var color := FM.INK
var marks := false
var _lines: Array = []             # [{"items": [{"runs", "w"}], "w"}]
var _laid := -1.0


## Text as wide as `width` (0: whatever room it is given), as tall as it needs.
static func make(t: String, size_px: int, width := 0.0, tint := FM.INK) -> Control:
	var c: Control = load("res://ui/icon_text.gd").new()
	c.text = t
	c.px = size_px
	c.color = tint
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(width, 0)
	if width > 0.0:
		c.custom_minimum_size.y = height_of(t, size_px, width, false)
	else:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## Text for a box of a set size, at the largest size from `top` that fits it.
static func fitted(t: String, box: Vector2, top: int, tint := FM.INK, with_marks := false) -> Control:
	var at := top
	if not with_marks and _bare(_marked(t)):       # nothing but numbers and icons: they can be large
		at = roundi(top * 1.8)
	while at > 6 and not _fits(t, at, box, with_marks):
		at -= 1
	var c: Control = load("res://ui/icon_text.gd").new()
	c.text = t
	c.px = at
	c.color = tint
	c.marks = with_marks
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = box
	return c


static func height_of(t: String, size_px: int, width: float, with_marks: bool) -> float:
	var n := _layout(t, size_px, width, with_marks).size()
	return n * _line_h(size_px)


static func _fits(t: String, size_px: int, box: Vector2, with_marks: bool) -> bool:
	var lines := _layout(t, size_px, box.x, with_marks)
	return lines.size() * _line_h(size_px) <= box.y and lines.all(func(l): return l["w"] <= box.x)


static func _line_h(size_px: int) -> float:
	return FM.font("body").get_height(size_px) - (LEAD if size_px >= 12 else 1.0)


static func _compile() -> void:
	if _price != null:
		return
	var goods := "(Gold|Works|Grain|Materiel|Luxuries|Fuel|Energy|Reputation|Veil)"
	_price = RegEx.create_from_string("\\bPay (\\d+) " + goods + ":")
	_draws = RegEx.create_from_string("\\b[Dd]raw (a|\\d+)(?: cards?\\b|(?=[.,;]|$))")
	_names = RegEx.create_from_string("[\u0001\u0003][^\u0002]*\u0002")
	_letters = RegEx.create_from_string("\\p{L}")
	_counts = RegEx.create_from_string("([+\\-−]?(?:\\d+X?|X)) " + goods + "\\b")


## The line with marks for what is drawn: \u0001name\u0002 an icon, \u0003n:name\u0002 a price.
static func _marked(line: String) -> String:
	_compile()
	var s := line
	for m in _price.search_all(line):
		s = s.replace(m.get_string(), "\u0003%s:%s\u0002 →" % [m.get_string(1), ICONS[m.get_string(2)]])
	for m in _draws.search_all(s):
		var n: String = m.get_string(1)
		s = s.replace(m.get_string(), "+%s\u0001card\u0002" % ("1" if n == "a" else n))
	for m in _counts.search_all(s):
		s = s.replace(m.get_string(), "%s\u0001%s\u0002" % [m.get_string(1), ICONS[m.get_string(2)]])
	return s


## Is a marked line free of words?
static func _bare(s: String) -> bool:
	return _names.sub(s, "", true).strip_edges() != "" and _letters.search(_names.sub(s, "", true)) == null


## One line of the text as words; a word is a list of runs: {"t": text}, {"icon": name} or {"price": n, "icon"}.
static func _words(line: String) -> Array:
	var s := _marked(line)
	if _bare(s):
		s = s.replace("\u0002.", "\u0002").replace("\u0002,", "\u0002").replace("\u0002;", "\u0002")
	var out: Array = []
	for word in s.split(" ", false):
		var runs: Array = []
		var text_run := ""
		var i := 0
		while i < word.length():
			var ch: String = word[i]
			if ch == "\u0001" or ch == "\u0003":
				if text_run != "":
					runs.append({"t": text_run})
					text_run = ""
				var end := word.find("\u0002", i)
				var body := word.substr(i + 1, end - i - 1)
				if ch == "\u0001":
					runs.append({"icon": body})
				else:
					runs.append({"price": body.get_slice(":", 0), "icon": body.get_slice(":", 1)})
				i = end + 1
			else:
				text_run += ch
				i += 1
		if text_run != "":
			runs.append({"t": text_run})
		out.append(runs)
	return out


static func _run_w(run: Dictionary, size_px: int) -> float:
	var f := FM.font("body")
	if run.has("price"):
		return f.get_string_size(run["price"], HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + size_px * 1.2 + size_px * 0.5
	if run.has("icon"):
		return size_px * 1.2
	return f.get_string_size(run["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x


static func _layout(t: String, size_px: int, width: float, with_marks: bool) -> Array:
	var space := FM.font("body").get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var out: Array = []
	var row := 0
	for part in t.split("\n", false):
		var words := _words(part)
		if with_marks and row < MARKS.size():
			words.push_front([{"icon": MARKS[row]}])
		row += 1
		var line := {"items": [], "w": 0.0}
		for runs in words:
			var w := 0.0
			for r in runs:
				w += _run_w(r, size_px)
			var add: float = w + (space if not line["items"].is_empty() else 0.0)
			if not line["items"].is_empty() and line["w"] + add > width:
				out.append(line)
				line = {"items": [], "w": 0.0}
				add = w
			line["items"].append({"runs": runs, "w": w, "x": line["w"] + add - w})
			line["w"] += add
		if not line["items"].is_empty():
			out.append(line)
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and size.x != _laid:
		_laid = size.x
		if size_flags_horizontal == Control.SIZE_EXPAND_FILL:
			custom_minimum_size.y = height_of(text, px, size.x, marks)
		_lines = []
		queue_redraw()


func _draw() -> void:
	if _lines.is_empty():
		_lines = _layout(text, px, size.x, marks)
	var f := FM.font("body")
	var h := _line_h(px)
	var y := maxf(0.0, (size.y - _lines.size() * h) * 0.5)
	var base := y + (h + f.get_ascent(px) - f.get_descent(px)) * 0.5
	var side := px * 1.2
	for line in _lines:
		var left: float = (size.x - line["w"]) * 0.5
		for item in line["items"]:
			var x: float = left + item["x"]
			for r in item["runs"]:
				var w := _run_w(r, px)
				if r.has("price"):
					var plate := Rect2(x, y + 0.5, w - px * 0.1, h - 1.0)
					draw_rect(plate, FM.SHADE)
					draw_rect(plate, Color(FM.INK, 0.6), false, 1.0, true)
					draw_string(f, Vector2(x + px * 0.25, base), r["price"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
					var tw := f.get_string_size(r["price"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
					draw_texture_rect(FM.icon(r["icon"]), Rect2(x + px * 0.3 + tw, y + (h - side) * 0.5, side, side), false)
				elif r.has("icon"):
					draw_texture_rect(FM.icon(r["icon"]), Rect2(x, y + (h - side) * 0.5, side, side), false)
				else:
					draw_string(f, Vector2(x, base), r["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
				x += w
		y += h
		base += h
