## Exercise the live map sidebar and confirm that Classic prompts stay in Classic.
extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var app = root.get_node("App")
	app.settings["map_view"] = "3d" if "--ink" in OS.get_cmdline_user_args() else "2d"
	app.settings["game_edition"] = GameEdition.V65
	app.settings["autosave"] = false
	app.new_game({"seats": 4, "seed": 5000, "seat_kinds": range(4).map(func(_i): return {"kind": "human"})}, range(4))
	for frame in 600:
		await process_frame
		if current_scene != null and current_scene.has_method("_region_view"):
			break
	var game = current_scene
	if game == null or not game.has_method("_region_view"):
		check(false, "entered the campaign scene")
		quit(1)
		return
	var rules: Rules = game.m.rules
	var p: PlayerState = game.m.state.players[game.me]
	check(game.operations_desk != null and game.energy_seal == null, "V6.5 uses Operations with no Energy seal")
	check(p.pending.all(func(choice): return choice["kind"] != "general"), "opening army has an appointed general")
	var home := rules.capital_territory(p)
	var old_count := rules.s.armies.size()
	rules.war.new_army(p.pid, home)
	if rules.s.armies.size() > old_count:
		check(rules.s.armies.back()["general"]["spec"] != "" and p.pending.all(func(choice): return choice["kind"] != "general"),
			"new army receives its general without a choice")
		rules.s.armies.pop_back()
	else:
		check(false, "new army can be created at the capital")
	check(not rules.order(p, "homestead", {"tid": ""}) and rules.why_no_exchange(p, "Grain", "gold") != "",
		"Classic expansion and exchange orders are disabled")
	var rival: PlayerState = rules.s.players[(p.pid + 1) % rules.s.players.size()]
	rival.vp = 31
	check(load("res://ui/alerts.gd").gather(rules, p).all(func(alert): return alert["key"] != "rival"), "Classic victory threshold does not trigger")
	p.works = 8
	p.gold = 5
	p.stock["Materiel"] = 5
	for name in ["Machine Works Program", "Farm Machinery"]:
		if not p.hand.has("C:" + name):
			p.hand.append("C:" + name)
	var farm: Array = Rules.Industry.targets(rules, p, "Mechanical Farm")
	var plants: Array = Rules.Industry.targets(rules, p, "Machine Works")
	check(not farm.is_empty() and not plants.is_empty(), "opening has sites for an order and a program")
	if not farm.is_empty():
		await _build(game, farm[0], "Farm Machinery", "Mechanical Farm")
		check(game.m.rules.dev.built(farm[0]).any(func(d): return d["id"] == "Mechanical Farm"),
			"sidebar order installs the farm")
	if not plants.is_empty():
		await _build(game, plants[0], "Machine Works Program", "Machine Works")
		check(game.m.state.projects.any(func(pr): return pr["tid"] == plants[0] and pr["what"] == "Machine Works"),
			"sidebar program opens a physical project")
		check(game.army_box.find_child("Project", true, false) != null, "sidebar displays project progress")
	rules = game.m.rules
	p = rules.s.players[game.me]
	var land_marks = load("res://ui/land_marks.gd")
	p.industry.append({"tid": home, "name": "Machine Works", "works": 2, "used": {"Fuel": 1}, "reason": ""})
	check(not land_marks.operations(rules, p.pid, home, true).is_empty() and land_marks.operations(rules, p.pid, home, false).is_empty() 		and land_marks.operations(rules, rival.pid, home, true).is_empty(), "plant receipts stay private and require visibility")
	if game.map2d != null:
		var hidden: Array = rules.s.T.keys().filter(func(tid): return game.map2d.sight_of(tid) == 0)
		check(not hidden.is_empty() and game.map2d.territory_at(game.map2d.wedge_center(hidden[0])) == "",
			"flat map prevents picking unexplored land")
	game._open_menu("Goods")
	await process_frame
	check(_find_button(game, "Trade", false) == null, "Economy omits the stock exchange")
	game._close_menu()
	for menu in ["Wonders", "Estates", "Nations", "Score"]:
		game._open_menu(menu)
		await process_frame
		game._close_menu()
	_check_classic()
	quit(0 if failures == 0 else 1)


func _build(game, tid: String, name: String, development: String) -> void:
	game.show_place(tid)
	await process_frame
	var button := _find_button(game.army_box, "%s · %s" % [name, development])
	check(button != null and not button.disabled, "%s is payable from the site sidebar" % name)
	if button != null and not button.disabled:
		button.pressed.emit()
		await process_frame
		check(game.sel_territory == tid, "construction keeps the selected territory")


func _find_button(node: Node, text: String, prefix := true) -> Button:
	for child in node.find_children("*", "Button", true, false):
		if child.is_visible_in_tree() and (child.text.begins_with(text) if prefix else child.text == text):
			return child
	return null


func _check_classic() -> void:
	var classic := Match.create(4, 5000, range(4), {}, {"edition": GameEdition.V4})
	var p: PlayerState = classic.state.players[0]
	p.stock["Grain"] = 10
	check(classic.rules.why_no_exchange(p, "Grain", "gold") == "" and classic.rules.order(p, "homestead", {"tid": ""}),
		"Classic retains the exchange and homestead orders")
	check(p.pending.any(func(choice): return choice["kind"] == "general"), "Classic still lets players choose their general")
	classic.rules.dispose()


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + description)
