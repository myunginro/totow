## Run with Godot --headless --path godot -s res://tests/test_v65_industry.gd
extends SceneTree

const FARM := "C:Farm Machinery"
const PROGRAM := "C:Machine Works Program"
const View := preload("res://core/net/view.gd")

var failures := 0


func _initialize() -> void:
	var m := Match.create(4, 5000, range(4))
	var rules := m.rules
	var p: PlayerState = m.state.players[0]
	var home := rules.capital_territory(p)
	check(p.deck.size() == 12 and p.deck.has(PROGRAM), "starting deck includes industrial orders")
	var farms := Rules.Industry.targets(rules, p, "Mechanical Farm")
	check(not farms.is_empty(), "the opening has a farm site")
	if not farms.is_empty():
		_order_replay(m, farms[0])
	_program(rules, p, home)
	_interrupted_program(rules, m.state.players[1])
	_dispatch(rules, p)
	var snapshot := View.for_seat(m.state, 0, rules, {}, [], [])
	check(snapshot["players"][0]["industry"] == p.industry and not snapshot["players"][1].has("industry"),
		"host view sends workshop receipts only to their owner")
	rules.dispose()
	quit(0 if failures == 0 else 1)


func _order_replay(m: Match, tid: String) -> void:
	var rules := m.rules
	var p: PlayerState = m.state.players[0]
	p.deck.erase(FARM)
	p.hand.append(FARM)
	p.upgrades[FARM] = "plus"
	p.works = 2
	p.stock["Materiel"] = 2
	var cmd := {"type": "play", "card": FARM, "action": "card", "arg": {"tid": tid}}
	var quote := rules.check_play(p, FARM, "card", cmd["arg"])
	check(quote["why"] == "" and quote["cost"] == 0 and quote["price"]["works"] == 2 and quote["price"]["Materiel"] == 2, "upgraded order quotes its material price")
	var before: Dictionary = rules.dev.raw_output(tid)
	m.begin_plan(0)
	var plan := m.rules
	var copy: PlayerState = plan.s.players[0]
	check(not Commands.apply(m, 0, cmd.merged({"arg": {"tid": rules.capital_territory(m.state.players[1])}}, true)),
		"foreign target refused through the normal command path")
	check(copy.works == 2 and copy.stock["Materiel"] == 2 and copy.hand.has(FARM), "a refused order has no effects")
	check(Commands.apply(m, 0, cmd), "paid order can be planned without Energy")
	check(copy.works == 0 and copy.stock["Materiel"] == 0 and copy.completed_orders.has(FARM), "payment and card set-aside recorded on the plan")
	check(not Commands.apply(m, 0, cmd) and plan.dev.raw_output(tid) == before, "can't replay the same card or levy newly installed machinery")
	var order: Dictionary = plan.plan_log[0].duplicate(true)
	m.submit_plan()
	check(p.works == 2 and p.stock["Materiel"] == 2, "planning left shared state untouched")
	check(rules.replay(SimRecord._fix_ints(JSON.parse_string(JSON.stringify(order)))), "serialized order replays")
	check(rules.dev.built(tid).back()["id"] == "Improved Mechanical Farm" and p.stock["Materiel"] == 0, "replay preserves the paid upgraded development")
	rules.end_turn(p)
	check(p.discard.has(FARM) and p.completed_orders.is_empty(), "recurring order joins the discard at cleanup")
	Rules.Industry.open_for_upkeep(rules.s)
	rules.s.people[tid] = rules.ppl.capacity(tid)
	check(rules.dev.raw_output(tid)["Grain"] == before["Grain"] + 3, "staffed upgrade pays its yield at upkeep")


func _program(rules: Rules, p: PlayerState, home: String) -> void:
	p.deck.erase(PROGRAM)
	p.hand.append(PROGRAM)
	p.stock["Materiel"] = 2
	p.gold = 1
	p.works = 2
	var args := {"card": PROGRAM, "action": "card", "arg": {"tid": home}}
	check(rules.order(p, "play", args), "program accepts paid materials and opens on the map")
	check(p.stock["Materiel"] == 0 and p.gold == 0 and not p.all_cards().has(PROGRAM), "no duplicate funding or circulating program")
	rules.ppl.upkeep_projects()
	var projects: Array = rules.ppl.projects(p)
	check(projects.size() == 1 and projects[0]["left"] == 4 and not rules.dev.built(home).any(func(d): return d["id"] == "Machine Works"), "spare labour funds a partial program")
	p.works = 4
	rules.ppl.upkeep_projects()
	Rules.Industry.open_for_upkeep(rules.s)
	check(rules.ppl.projects(p).is_empty() and not p.all_cards().has(PROGRAM), "program retires when construction completes")
	rules.s.people[home] = rules.ppl.capacity(home)
	p.stock["Materiel"] = 5
	p.stock["Fuel"] = 1
	Rules.Industry.run(rules, p)
	check(p.works == 2 and p.stock["Materiel"] == 4 and p.stock["Fuel"] == 0, "limiting input caps manufacturing and unused goods stay in stock")
	Rules.Industry.run(rules, p)
	check(p.works == 2 and p.stock["Materiel"] == 4, "unpowered plant yields no free work")
	p.stock["Fuel"] = 3
	p.pending.append({"kind": "supply", "options": [{"need": {"Fuel": 3}}]})
	Rules.Industry.run(rules, p)
	check(p.works == 2 and p.stock["Fuel"] == 3, "factory respects the pending military supply choice")
	p.pending.pop_back()
	rules.s.occ[home] = 1
	Rules.Industry.run(rules, p)
	check(p.works == 2 and p.stock["Fuel"] == 3, "occupation denies both work and input withdrawals")
	rules.s.occ.erase(home)
	check(rules.dev.raw_output(home).get("works", 0) == rules.dev.base_out(home).get("works", 0), "the plant's Works cannot be collected again by Levy")
	var clone := Snapshot.clone_rules(rules)
	check(clone.s.players[0].industry == p.industry, "snapshot preserves workshop receipts")
	clone.dispose()


func _interrupted_program(rules: Rules, p: PlayerState) -> void:
	var home := rules.capital_territory(p)
	p.deck.erase(PROGRAM)
	p.hand.append(PROGRAM)
	p.stock["Materiel"] = 2
	p.gold = 1
	p.works = 2
	check(rules.order(p, "play", {"card": PROGRAM, "action": "card", "arg": {"tid": home}}), "second player opens a program")
	rules.s.restless[home] = true
	rules.ppl.upkeep_projects()
	var projects: Array = rules.ppl.projects(p)
	check(projects.size() == 1 and projects[0]["left"] == 6, "disruption pauses an unfinished program")
	rules.dev.wreck(home)
	check(p.discard.has(PROGRAM) and rules.ppl.projects(p).is_empty() and p.stock["Materiel"] == 0,
		"wrecked program returns its card and keeps paid inputs spent")
	rules.s.restless.erase(home)


func _dispatch(rules: Rules, p: PlayerState) -> void:
	p.pending.clear()
	for tid: String in rules.territories_of(p.pid):
		rules.s.people[tid] = rules.ppl.capacity(tid)
	rules.disp.offer(p)
	var options: Array = p.pending[0]["options"]
	check(options.filter(func(o): return o.get("card", "") == "Housing Association").size() == 1,
		"crowding offers one contextual Housing Association")
	var i := options.find_custom(func(o): return o.get("card", "") == "Housing Association")
	if i >= 0:
		rules.resolve_choice(p, i)
		check(p.discard.has("C:Housing Association"), "Dispatch acquisition joins the existing circulation")


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + description)
