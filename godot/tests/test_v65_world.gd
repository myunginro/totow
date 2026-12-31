## Compare opening geography on the same physical maps with no AI or campaign simulation.
extends SceneTree

var failures := 0


func _initialize() -> void:
	for seed in [5000, 5001, 5002]:
		var mixed := opening(seed, "mixed")
		var frontier := opening(seed, "frontier")
		var established := opening(seed, "established")
		check(frontier["physical"] == mixed["physical"] and established["physical"] == mixed["physical"],
			"%d preserves territory layout, terrain, yields and starting seats" % seed)
		check(frontier["free"] > mixed["free"] and mixed["free"] > established["free"], "%d produces distinct settlement scarcity" % seed)
		check(established["npc"] + established["player"] > established["free"], "%d established land has political owners" % seed)
		check(established["cities"] == mixed["cities"] and mixed["cities"] == frontier["cities"], "%d preserves independent city sites" % seed)
		for report in [frontier, mixed, established]:
			report.erase("physical")
		print(JSON.stringify({"seed": seed, "frontier": frontier, "mixed": mixed, "established": established}))
	quit(0 if failures == 0 else 1)


func opening(seed: int, mode: String) -> Dictionary:
	var m := Match.create(4, seed, range(4), {}, {"rules": {"political_world": mode}})
	var s := m.state
	var rules := m.rules
	var counts := {"free": 0, "npc": 0, "player": 0, "cities": s.cities.size(), "political_neighbors": [],
		"free_targets": [], "direct_rivals": [], "farm_and_fuel_sites": []}
	for tid: String in s.T:
		var holder: Variant = rules.ter.holder(tid)
		counts["free" if holder == null else ("player" if holder is int else "npc")] += 1
	for p: PlayerState in s.players:
		var borders := {}
		var rivals := {}
		var free := {}
		for r: Dictionary in s.owned(p.pid):
			for tid: String in rules.settle.targets(p, r):
				free[tid] = true
			for tid: String in r["terr"]:
				for near: String in rules.settle._beside(tid):
					var holder: Variant = rules.ter.holder(near)
					if holder is String:
						borders[holder] = true
					elif holder is int and holder != p.pid:
						rivals[holder] = true
		counts["political_neighbors"].append(borders.size())
		counts["free_targets"].append(free.size())
		counts["direct_rivals"].append(rivals.size())
		counts["farm_and_fuel_sites"].append([Rules.Industry.targets(rules, p, "Mechanical Farm").size(),
			Rules.Industry.targets(rules, p, "Boring Works").size()])
	counts["physical"] = [s.T.keys(), s.TT, s.TTYPE, s.land_out, s.players.map(func(p): return p.capital)]
	rules.dispose()
	return counts


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + description)
