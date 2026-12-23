## Core tests, no plugin needed: godot --headless --path . -s res://tests/test_core.gd
extends SceneTree

var failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAIL: " + what)
	else:
		print("ok   " + what)


func _snapshot(m: Match) -> String:
	var parts: Array[String] = []
	for n in m.state.region_names:
		parts.append("%s:%d:%d" % [n, m.state.regions[n]["owner"], m.state.regions[n]["level"]])
	return ",".join(parts)


func _init() -> void:
	Content.load_all()
	# determinism: same seed, same game
	var a := Match.create(6, 6000)
	a.run_cpus()
	var b := Match.create(6, 6000)
	b.run_cpus()
	check(_snapshot(a) == _snapshot(b), "same seed gives the same game")
	check(a.state.over and a.state.turn >= 8 and a.state.turn <= 24 and (a.state.turn == 24 or a.state.stats.has("countdown_from")), "game ends at the countdown or round 24")
	# setup
	var m := Match.create(4, 5000, [0])
	m.simultaneous = false               # these checks drive one seat directly
	var p: PlayerState = m.state.players[0]
	m.rules.start_turn(p)
	check(m.state.owned_names(0).size() == 3, "a nation starts with its capital and two home regions")
	check(p.hand.size() == 5, "draw 5")
	# expand
	var cost := m.rules.expand_cost(p)
	var full := roundi(2.0 + 0.3 * 3)
	check(cost == (maxi(1, roundi(full * float(m.rules.q.get("expand_terr_mult", 0.5)))) if m.rules.tm.on() else full), "expand cost = 2 + 0.3 per region (halved per Expand with territories)")
	var free := ""
	for r in m.state.owned(0):
		for t in m.rules.expand_targets(r):
			free = t
	p.works = 10
	var before := m.state.owned_names(0).size()
	check(free != "" and m.rules.expand(p, free), "expand into an empty neighbour")
	check(m.state.owned_names(0).size() == before + 1 and p.works <= 10 - cost, "expand takes the land and spends Industry (plus rough-land extra)")
	# voyage: sites border no nation and land after travel
	var coast: Dictionary = {}
	for r in m.state.owned(0):
		if not r["seas"].is_empty():
			coast = r
	if not coast.is_empty():
		var sites := m.rules.voyage_sites(p, coast)
		var ok := true
		for site in sites:
			ok = ok and not m.rules.foreign_adj(0, site["target"])
		check(not sites.is_empty() and ok, "voyage sites exist and border no other nation")
		p.gold = 20
		p.works = 10
		p.stock["Grain"] = 3
		m.rules.q["v3_voyages"] = false      # this checks the landing itself; v3 drift is random
		check(m.rules.launch_voyage(p, coast, sites[0]), "launch a voyage")
		var t: String = sites[0]["target"]
		m.state.turn = m.state.voyages[0]["arrive"]
		m.rules.voyages_round()
		check(m.state.regions[t]["owner"] == 0, "the voyage lands and founds a foothold")
		check(m.rules.overseas(p).has(t), "the foothold counts as overseas")
	# --- sim mode: recording, determinism, save and re-run
	var setup := SimRecord.cpu_setup(4, 4242, 6, {"size": "small"}, "mixed")
	var r1 := SimRecord.new()
	r1.run(setup)
	var r2 := SimRecord.new()
	r2.run(setup, [], false)
	check(JSON.stringify(r1.summary["players"]) == JSON.stringify(r2.summary["players"]), "a sim gives the same result with or without frames")
	check(r1.frames.size() == 1 + 6 or r1.frames.size() == 1 + 6 * 4, "one frame at the start and one per round (simultaneous) or turn")
	check(r1.frames[3]["state"].turn <= r1.frames[-1]["state"].turn and r1.frames[3]["state"] != r1.frames[4]["state"], "frames are separate snapshots")
	r1.save("user://sims/_test.json")
	var r3 := SimRecord.load_file("user://sims/_test.json")
	check(r3 != null and JSON.stringify(r3.summary["players"]) == JSON.stringify(r1.summary["players"]), "a saved sim re-runs to the same result")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sims/_test.json"))
	# --- territories and terrain
	if m.rules.tm.on():
		var land0 := m.rules.tm.land(0)
		check(land0 > 3.0 and land0 < m.state.owned_names(0).size() + 0.01, "land is counted in region-equivalents")
		var sizes := {}
		for g in m.state.gsize:
			sizes[m.state.gsize[g]] = true
		check(sizes.size() >= 3, "regions come in several sizes")
		check(m.state.river_list.size() > 0 and not m.state.passes.is_empty(), "the map has rivers and mountain passes")
		var cap: Dictionary = m.state.regions[p.capital]
		check(m.rules.tm.level_cap(cap) == 3, "a whole region can reach tier 3")
		# split a region between two nations: the holder of one territory is capped at tier 1
		var wild: String = ""
		for n in m.state.region_names:
			if m.state.regions[n]["kind"] == "wild" and m.state.gsize.get(n, 0) >= 3 and m.state.regions[n]["owner"] == -1:
				wild = n
				break
		var q2: PlayerState = m.state.players[1]
		m.rules.tm.take_n = 1
		m.rules.take(q2, wild, "settle")
		m.rules.tm.take_n = 0
		var hq := m.rules.tm.holding_of(wild, 1)
		check(not hq.is_empty() and hq["terr"].size() == 1 and m.rules.tm.level_cap(hq) == 1, "one territory of a region: a holding capped at tier 1")
		check(m.state.regions[wild]["owner"] == -1 and m.state.region_names.has(hq["name"]), "the rest of the region stays with its old holder")
		m.rules.tm.take_whole = true
		m.rules.take(q2, wild, "settle")
		m.rules.tm.take_whole = false
		check(m.rules.tm.whole(m.rules.tm.holding_of(wild, 1)), "taking the rest merges it into one holding")
		var a0: Dictionary = m.rules.mil.new_army(0, p.capital)
		a0["units"] = [{"t": "Levy", "hp": 10.0}]
		check(m.state.T.has(a0.get("ter", "")), "armies stand on a territory")
	# --- organic map: rules neighbours touch on screen
	var om := OrganicMap.new()
	om.build(m.state, 3)
	check(om.missing_pairs(m.state).is_empty(), "every pair of neighbouring regions touches on the organic map")
	print("%d failed" % failed)
	quit(1 if failed else 0)
