## Works as a gauge under the goods (ui/game.gd): what this round's orders spent, what the open projects will take at
## Upkeep, and what is free (and lost if nothing takes it). Hovering lists each user. Works aren't stored, so the
## whole is what the nation had at the start of the Plan, with what cards and Levies added since.
extends Control

const PeopleView := preload("res://ui/people_view.gd")
const Ink := preload("res://ui/ink.gd")
const WIDE := 300.0
const SPENT := FM.SEPIA
const TAKEN := FM.SLATE
const ORDER_ICONS := {"muster": "muster", "develop": "develop", "expand": "expand", "voyage": "voyage", "caravan": "route",
	"levy": "levy", "card": "card", "build": "building", "restore": "wonders"}

var g
var spent := 0
var taken := 0
var free := 0


func _init(game) -> void:
	g = game
	name = "WorksGauge"
	custom_minimum_size = Vector2(0, 17)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func show_for(p: PlayerState) -> void:
	var labour := PeopleView.labour(g.m.rules, p)
	taken = labour["used"]
	free = labour["lost"]
	spent = 0
	for x in p.ledger.get("works", []):
		spent += maxi(0, -int(x["n"]))
	tooltip_text = "Works %d of %d free" % [free, spent + taken + free]
	queue_redraw()


func _draw() -> void:
	var total := spent + taken + free
	var mid := size.y * 0.5
	draw_texture_rect(FM.icon("works"), Rect2(0, mid - 9, 18, 18), false)
	var said := "%d / %d" % [free, total]
	var f := FM.font("strong")
	var wide := f.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(f, Vector2(size.x - wide, mid + 5), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, FM.INK)
	var bar := Rect2(23, mid - 6, maxf(10.0, size.x - 23 - wide - 8), 12)
	var ci := get_canvas_item()
	draw_rect(bar, FM.LIGHT)
	var x := bar.position.x
	var step := bar.size.x / maxf(1.0, total)
	for part in [[spent, SPENT], [taken, TAKEN]]:
		if part[0] > 0:
			Ink.wash(ci, Rect2(x, bar.position.y, step * part[0], bar.size.y), Color(part[1], 0.85), x as int + 3)
			x += step * part[0]
	if free > 0:        # pale, with the pen's hatching
		draw_rect(Rect2(x, bar.position.y, bar.end.x - x, bar.size.y), Color(FM.STRAW, 0.3))
		var h := x + 3.0
		while h < bar.end.x + bar.size.y:
			var a := Vector2(minf(h, bar.end.x), bar.position.y + maxf(0.0, h - bar.end.x))
			var b := Vector2(maxf(x, h - bar.size.y), bar.end.y - maxf(0.0, x - (h - bar.size.y)))
			draw_line(a, b, Color(FM.INK_SOFT, 0.4), 1.0, true)
			h += 5.0
	if total > 1 and total <= 40:
		for i in range(1, total):
			var at := bar.position.x + step * i
			draw_line(Vector2(at, bar.position.y), Vector2(at, bar.end.y), Color(FM.INK, 0.35), 1.0)
	draw_rect(bar, FM.INK, false, 1.2)


func _make_custom_tooltip(_text: String) -> Object:
	var p: PlayerState = g.m.state.players[g.me]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.add_child(FM.row([FM.icon_rect("works", 24), FM.label("Works %d of %d free" % [free, spent + taken + free], 16, FM.INK, "strong")], 6))
	v.add_child(FM.rule())
	for row in PeopleView.labour(g.m.rules, p)["rows"]:
		var pr: Dictionary = row["pr"]
		var total := maxi(1, int(pr["cost"]["works"]))
		var left := int(pr["left"])
		var pace := "stopped"
		if row["in"] >= left:
			pace = "done this round"
		elif row["in"] > 0:
			pace = "%d rounds left" % ceili(left / float(row["in"]))
		v.add_child(_line("building", TAKEN, PeopleView.project_name(g.m.state, pr), "−%d" % row["in"]))
		var detail := FM.row([FM.meter(total - left, total, FM.GOLD, Vector2(80, 10)),
			FM.label("%d/%d · %s" % [total - left, total, pace], 13, FM.RED if row["in"] == 0 else FM.INK_SOFT)], 6)
		var indent := MarginContainer.new()
		indent.add_theme_constant_override("margin_left", 26)
		indent.add_child(detail)
		v.add_child(indent)
	for x in p.ledger.get("works", []):
		var n := int(x["n"])
		v.add_child(_line(ORDER_ICONS.get(_deed(x), "works"), SPENT if n < 0 else FM.GREEN, _name(x), ("+%d" if n > 0 else "−%d") % absi(n)))
	v.add_child(_line("idle", FM.STRAW, "Free: lost at the end of the round" if free > 0 else "Free", str(free), FM.RED if free > 0 else FM.INK))
	return v


static func _deed(x: Dictionary) -> String:
	return String(x["args"].get("action", "")) if x["kind"] == "play" else String(x["kind"])


## What the order was, in a few words.
func _name(x: Dictionary) -> String:
	var args: Dictionary = x["args"]
	var arg: Dictionary = args.get("arg", {})
	match _deed(x):
		"develop":
			return "Develop: %s" % arg.get("id", "")
		"muster":
			var units: Array = arg.get("units", [])
			return "Muster: %s" % (Content.table("UNITS4").get(units[0], {}).get("title", units[0]) if units.size() == 1 else "%d units" % units.size())
		"card":
			return String(args.get("card", "")).substr(2)
		"build":
			return "Build: %s" % {"fort": "Fort", "rail": "railway", "road": "road"}.get(args.get("what", ""), args.get("into", ""))
		"choice":
			return "A reward"
		"expand", "voyage", "caravan", "levy", "restore":
			return _deed(x).capitalize()
	return String(x["kind"]).capitalize()


func _line(icon: String, mark: Color, text: String, figure: String, tint := FM.INK) -> Control:
	var key := ColorRect.new()
	key.color = mark
	key.custom_minimum_size = Vector2(4, 16)
	var l := FM.label(text, 14, tint)
	l.custom_minimum_size.x = WIDE - 70
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return FM.row([key, FM.icon_rect(icon, 18), l, FM.label(figure, 14, tint, "strong")], 5)
