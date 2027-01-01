## The battle popup (ui/v66/sheets/battle.gd): real battles of the war_test start carry who fought and what each
## lost, a rival's unit types and edges never reach a view, the sheet builds for victory, defeat, onlooker, garrison
## and sea battle, and the screen opens it before the round's report.
extends SceneTree

const Commands := preload("res://core/commands.gd")
const March := preload("res://core/v4/march.gd")
const Navy := preload("res://core/v4/navy.gd")
const View := preload("res://core/net/view.gd")


class Catcher extends Logger:
	var list: Array = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool,
			error_type: int, _traces: Array) -> void:
		if error_type != ERROR_TYPE_WARNING:
			list.append("%s:%d %s %s" % [file, line, code, rationale])


var fails := 0
var errors := Catcher.new()
var tool_
var Battle


func _initialize() -> void:
	OS.add_logger(errors)
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print(("ok   " if ok else "FAIL ") + what)


func _run() -> void:
	Content.load_all()
	tool_ = load("res://tools/make_war_save.gd")
	Battle = load("res://ui/v66/sheets/battle.gd")
	var m := _war()
	_rounds(m)
	_garrison(_war())
	_sea(_war())
	await _sheet(m)
	await _table()
	check(errors.list.is_empty(), "no script or engine error (%d)" % errors.list.size())
	for line in errors.list.slice(0, 8):
		print("     ", line)
	print("%d failures" % fails)
	quit(0 if fails == 0 else 1)


func _war() -> Match:
	var m := Match.from_setup(tool_.setup_for(tool_.SEED, false))
	while not m.state.over and m.active().is_cpu:
		m.cpu_turn()
	return m


func _blow(m: Match) -> Dictionary:
	var b: Array = tool_.attacks(m, 0, 1)[0]
	return {"type": "march", "army": b[0]["id"], "hex": [b[2].x, b[2].y]}


## Every side of every battle adds up.
func _adds_up(e: Dictionary) -> bool:
	for side in ["att", "def"]:
		for x: Dictionary in e["sides"][side]:
			if x.has("garrison"):
				continue
			var n := int(x.get("n", x.get("ships", -1)))
			var lost := int(x["lost"])
			if lost < 0 or lost > n or bool(x["gone"]) != (lost == n):
				return false
			if x.has("units") and (x["units"].size() != n or x["lost_units"].size() != lost):
				return false
			if e["t"] == "battle" and lost != int(e["losses"].get(x["id"], 0)):
				return false
	return true


func _rounds(m: Match) -> void:
	var before := {}
	for a in m.state.armies:
		before[a["id"]] = a["units"].map(func(u): return u["t"])
	check(Commands.apply(m, 0, _blow(m)), "the march is ordered")
	Commands.apply(m, 0, {"type": "end_turn"})
	var fights: Array = m.state.playback.filter(func(e): return e["t"] == "battle")
	check(not fights.is_empty(), "the round brings a battle (%d)" % fights.size())
	if fights.is_empty():
		return
	var e: Dictionary = fights[0]
	check(e.has("tid") and m.state.T.has(e["tid"]) and e.has("edges"), "it says where, and the edges")
	check(fights.all(func(x): return _adds_up(x)), "the sides and losses add up")
	check(e["sides"]["att"][0]["units"] == before[e["sides"]["att"][0]["id"]], "units are as they stood before the battle")

	var owners := {}
	for side in ["att", "def"]:
		owners[int(e["sides"][side][0]["owner"])] = side
	var me: int = owners.keys()[0]
	var seen := View.battle_seen(e, me)
	var mine: String = owners[me]
	var theirs := "def" if mine == "att" else "att"
	check(seen["sides"][theirs].all(func(x): return x["units"].is_empty() and x["lost_units"].is_empty() and x["name"] == "" and x["n"] > 0), "a rival's unit types and general are hidden, the number is not")
	check(seen["edges"][theirs].is_empty() and seen["edges"][mine] == e["edges"][mine], "only one's own edges are told")
	check(seen["sides"][mine] == e["sides"][mine] and View.battle_seen(seen, me) == seen, "one's own side is whole")
	check(not e["sides"][theirs][0]["units"].is_empty(), "the state's own event is untouched")

	# the host's view: also when every army of one's own was destroyed
	var lines: Array = []
	var view: Dictionary = View.for_seat(m.state, me, m.rules, {}, lines, [])
	var sent: Array = view["state"]["playback"].filter(func(x): return x["t"] == "battle")
	check(not sent.is_empty() and sent[0]["sides"][theirs].all(func(x): return x["units"].is_empty())
		and sent[0]["edges"][theirs].is_empty(), "the view hides the same")
	var dark := PackedByteArray()
	dark.resize(m.state.mhex.keys.size())
	var gone: Array = View._playback(m.state, me, dark, [], [])
	check(gone.any(func(x): return x["t"] == "battle"), "a battle of one's own reaches the view with the army gone")
	var other: int = range(4).filter(func(p): return not owners.has(p))[0]
	check(not View._playback(m.state, other, dark, [], []).any(func(x): return x["t"] == "battle"), "not another's, out of sight")


func _garrison(m: Match) -> void:
	var s := m.state
	var march = March.new(s, m.rules)
	var army: Dictionary = s.armies.filter(func(a): return a["owner"] == 0)[0]
	var tid: String = s.T.keys().filter(func(t): return m.rules.ter.holder(t) is int and m.rules.ter.holder(t) == 1)[0]
	army["ter"] = tid
	army["reg"] = s.T[tid]["h"]
	army["hex"] = s.mhex.keys[s.mhex.hexes_of[tid][0]]
	army["cover"] = [army["hex"]]
	var u: Dictionary = march._u(army, [army["hex"]])
	u["caught"] = false
	s.playback = []
	march._units = [u]
	march._assault([u], 0, tid)
	var e: Dictionary = s.playback[0]
	check(e["def"] == -1 and e["sides"]["def"][0]["id"] == -1 and e["sides"]["def"][0]["owner"] == 1
		and e["sides"]["def"][0]["garrison"] > 0, "a garrison is a side of its own")
	check(_adds_up(e), "the assault's losses add up")


func _sea(m: Match) -> void:
	var s := m.state
	var sea: String = s.seas.keys()[0]
	var ship: String = Content.table("UNITS4").keys().filter(func(t): return Content.table("UNITS4")[t].get("sea", false) and float(Content.table("UNITS4")[t].get("guns", 0)) > 0.0)[0]
	var fleet := func(id: int, owner: int, n: int) -> Dictionary:
		var ships: Array = []
		for i in n:
			ships.append({"t": ship, "hp": 10.0})
		return {"id": id, "owner": owner, "sea": sea, "ships": ships, "mission": "patrol", "order": {}}
	s.fleets = [fleet.call(901, 0, 4), fleet.call(902, 1, 2)]
	s.playback = []
	Navy.new(s, m.rules)._fight(sea, [s.fleets[0]], [s.fleets[1]])
	var e: Dictionary = s.playback.filter(func(x): return x["t"] == "sea_battle")[0]
	check(e["sides"]["att"][0]["ships"] == 4 and e["sides"]["def"][0]["ships"] == 2 and _adds_up(e)
		and e["sides"]["att"][0]["lost"] + e["sides"]["def"][0]["lost"] == e["sunk"], "a sea battle's ships add up")


## The sheet alone, on made-up events, for each way it can be read.
func _sheet(m: Match) -> void:
	var s := m.state
	var tid: String = s.T.keys()[0]
	var army := func(id: int, owner: int, lost: int) -> Dictionary:
		var units := ["Conscripts", "Conscripts", "Artillery"]
		return {"id": id, "owner": owner, "name": "Marshal %d" % owner, "units": units, "n": 3, "lost": lost,
			"lost_units": units.slice(0, lost), "gone": lost == 3}
	var fight := func(att: Dictionary, def: Dictionary, won: bool) -> Dictionary:
		return {"t": "battle", "hex": s.mhex.keys[0], "att": att["id"], "def": def["id"], "tid": tid, "odds": 0.6, "won": won,
			"losses": {}, "sides": {"att": [att], "def": [def]}, "edges": {"att": [["Balloons", 1]], "def": [["Forest or hills", 1]]}}
	var t = Table.new()
	t.s = s
	var sh: Control = load("res://ui/v66/sheets.gd").new(t)
	root.add_child(sh)
	var cases := {
		"victory": [fight.call(army.call(1, 0, 1), army.call(2, 1, 3), true)],
		"defeat": [fight.call(army.call(1, 0, 3), army.call(2, 1, 0), false)],
		"onlooker": [fight.call(army.call(1, 2, 1), army.call(2, 3, 1), true)],
		"garrison": [fight.call(army.call(1, 0, 1), {"id": -1, "owner": 1, "name": "", "units": [], "garrison": 4.0}, false)],
		"sea": [{"t": "sea_battle", "sea": s.seas.keys()[0], "att": 5, "def": 6, "odds": 0.5, "won": true, "sunk": 2,
			"sides": {"att": [{"id": 5, "owner": 0, "name": "", "ships": 3, "lost": 0, "gone": false}],
				"def": [{"id": 6, "owner": 1, "name": "", "ships": 2, "lost": 2, "gone": true}]}, "edges": {"att": [], "def": []}}],
	}
	var words := {"victory": "Victory", "defeat": "Defeat", "onlooker": "%s wins" % s.players[2].civ, "garrison": "Defeat", "sea": "Victory"}
	for name_: String in cases:
		s.playback = cases[name_]
		var list: Array = Battle.list(s, 0, func(_at): return true)
		sh.open("battle", list)
		await process_frame
		var said: Label = sh.find_child("Outcome", true, false)
		check(said != null and said.text == words[name_] and sh.find_child("Side_att", true, false) != null
			and sh.find_child("Side_def", true, false) != null and sh.find_child("Confirm", true, false) != null,
			"the sheet builds for %s (%s)" % [name_, "" if said == null else said.text])
		var edged: Array = [sh.find_child("Edges_att", true, false) != null, sh.find_child("Edges_def", true, false) != null]
		if name_ == "victory":
			check(edged == [true, false] and sh.find_child("Marshal*", true, false) == null, "only one's own edges show")
		if name_ == "onlooker":
			check(edged == [false, false] and sh.find_child("Cross", true, false) != null, "an onlooker sees counters, no edges")
	s.playback = cases["onlooker"] + cases["victory"]
	var both: Array = Battle.list(s, 0, func(_at): return true)
	check(both.size() == 2 and both[0]["own"] and not both[1]["own"], "one's own battle comes first")
	check(Battle.list(s, 0, func(_at): return false).size() == 1, "others only where the map is in sight")
	sh.open("battle", both)
	await process_frame
	var next: Button = sh.find_child("Next", true, false)
	check(next != null and next.text == "Next battle (2 of 2)" and sh.find_child("Confirm", true, false) == null, "a button to the next")
	next.pressed.emit()
	await process_frame
	await process_frame
	check(sh.find_child("Confirm", true, false) != null and sh.find_child("Next", true, false) == null, "and Continue on the last")
	sh.queue_free()


## What a sheet reads of the table.
class Table extends RefCounted:
	var me := 0
	var s: GameState
	var e: Table:
		get:
			return self
	var look = null

	func my_turn() -> bool:
		return true


## The screen itself: after a round with a battle the popup opens, and the report when it closes.
func _table() -> void:
	var app = root.get_node("App")
	app.dry_window = true
	app.settings["map_view"] = "3d"
	app.settings["game_edition"] = GameEdition.V66
	app.settings["autosave"] = false
	app.settings["confirm_alerts"] = false
	var setup: Dictionary = tool_.setup_for(tool_.SEED, false)
	app.new_game(setup, [0])
	var until := Time.get_ticks_msec() + 45000
	while (current_scene == null or not current_scene.has_method("open_orders") or app.loading != null) and Time.get_ticks_msec() < until:
		await process_frame
	var t = current_scene
	if t == null or not t.has_method("open_orders"):
		check(false, "the V6.6 table opened")
		return
	for i in 6:
		await process_frame
	if t._sheet_open():
		t.close_sheet()
	check(t.send(_blow(t.m)), "the screen takes the march")
	t.send({"type": "end_turn"})
	until = Time.get_ticks_msec() + 20000
	while not t._sheet_open() and Time.get_ticks_msec() < until:
		await process_frame
	check(t.sheets.sheet == "battle", "the battle popup opens first (%s)" % t.sheets.sheet)
	t.sheets.close()
	for i in 4:
		await process_frame
	check(t.sheets.sheet == "report", "and then the report (%s)" % t.sheets.sheet)
