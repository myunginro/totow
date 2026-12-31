## The planning desk brings national labour, project commitments and operating reports onto the map.
extends PanelContainer

const PeopleView := preload("res://ui/people_view.gd")
const Bits := preload("res://ui/bits.gd")

var game
var rows := VBoxContainer.new()


func _init(g) -> void:
	game = g
	name = "OperationsDesk"
	size.x = 246
	add_theme_stylebox_override("panel", FM.box("panel_single", 12, 9))
	rows.add_theme_constant_override("separation", 5)
	add_child(rows)


func show_for(p: PlayerState, top: float) -> void:
	game._clear(rows)
	position = Vector2(12, top)
	var rules: Rules = game.m.rules
	var labour: Dictionary = PeopleView.labour(rules, p)
	var jobs: Array = labour["rows"]
	var header := FM.row([FM.heading("Operations", 19), FM.button("Ledger", func(): game._open_menu("Goods"), "btn", 13)], 8)
	rows.add_child(header)
	rows.add_child(FM.rule())
	var status := "%d available · %d to projects" % [labour["lost"], labour["used"]]
	rows.add_child(FM.row([FM.icon_rect("works", 21), FM.label(status, 14, FM.INK, "strong")], 6))
	if not jobs.is_empty():
		var job: Dictionary = jobs[0]
		var project: Dictionary = job["pr"]
		var message := "%s · %d Works left" % [project["what"], project["left"]]
		if rules.ppl.project_blocked(project):
			message = "%s paused" % project["what"]
		rows.add_child(FM.label(message, 14, FM.INK_SOFT))
	var short: Array[String] = []
	var food: Dictionary = rules.ppl.food(p)
	var fuel: Dictionary = rules.ppl.fuel(p)
	if food["short"] > 0:
		short.append("%d Grain needed" % food["short"])
	if fuel["short"] > 0:
		short.append("%d Fuel needed" % fuel["short"])
	var strike := p.industry.any(func(plant): return plant["reason"] != "")
	var produced: int = p.industry.reduce(func(total, plant): return total + int(plant["works"]), 0)
	var reports: Array[String] = []
	if not p.industry.is_empty():
		reports.append("Plants made %d Works" % produced)
	if strike:
		reports.append("plant disruption")
	if not short.is_empty():
		rows.add_child(FM.wrap(FM.label(" · ".join(short), 14, FM.RED, "strong"), 0))
	if not reports.is_empty():
		rows.add_child(FM.wrap(FM.label(" · ".join(reports), 13, FM.INK_SOFT), 0))
	if game._my_turn():
		var quote := rules.emergency_quote(p)
		var muster := Bits.act("infantry", "Emergency levy", func(): game.send({"type": "emergency_muster"}),
			{"why": quote["why"], "price": quote["price"], "width": 216.0, "tip": "Raise one basic unit at the capital, once per round."})
		rows.add_child(muster)
	reset_size()
