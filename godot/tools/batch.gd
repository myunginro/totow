## Headless batch runner.
## godot --headless --path . -s res://tools/batch.gd -- <seats> <first_seed> <games> [difficulties, e.g. hard,normal] ['rules json']
## With a difficulty list, seats rotate through it each game, so every difficulty plays every seat and nation.
## STATS_DUMP=<file> also writes the per-game averages as JSON.
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var seats := int(args[0]) if args.size() > 0 else 6
	var seed0 := int(args[1]) if args.size() > 1 else 6000
	var games := int(args[2]) if args.size() > 2 else 5
	var diffs: Array = args[3].split(",") if args.size() > 3 else ["normal"]
	var rules_over: Dictionary = JSON.parse_string(args[4]) if args.size() > 4 else {}
	var t0 := Time.get_ticks_msec()
	var lands := 0.0
	var vp := 0.0
	var stats := {}
	var by_diff := {}
	var by_focus := {}
	var sources := {}
	var held := {"people": 0.0, "grain": 0.0, "fuel": 0.0, "units": 0.0}
	var lead_changes := 0.0
	var spread := 0.0
	var rounds := 0.0
	var first_war := 0.0
	var at_war := 0
	for g in games:
		var rot: Array = []
		for i in seats:
			rot.append(diffs[(i + g) % diffs.size()])
		# a fresh generated world per game (the exported worlds are only five per seat count)
		var m := Match.create(seats, seed0 + g, [], WorldGen.generate(seats, seed0 + g), {"difficulty": rot, "rules": rules_over})
		# what happened, counted from the rules' events
		var seen := {"first_war": 0, "events": stats}
		m.state.event.connect(func(e):
			var kind: String = e["kind"]
			if kind == "war" and String(e.get("text", "")).contains(" are now Hostile"):
				kind = "hostile_pair"
				if seen["first_war"] == 0:
					seen["first_war"] = e["turn"]
			seen["events"][kind] = seen["events"].get(kind, 0.0) + 1.0)
		var leader := -1
		while not m.state.over:
			var turn := m.state.turn
			m.cpu_turn()
			if m.state.turn != turn:
				var top: PlayerState = m.state.players[0]
				for p in m.state.players:
					if p.vp > top.vp:
						top = p
				if top.pid != leader and m.state.turn > 6:
					lead_changes += 1
				leader = top.pid
		var best: PlayerState = m.state.players[int(m.state.stats.get("winner", 0))]
		var low := 999
		for p in m.state.players:
			lands += m.rules.territories_of(p.pid).size()
			vp += p.vp
			low = mini(low, p.vp)
			for k in p.vp_src:
				sources[k] = sources.get(k, 0.0) + p.vp_src[k]
			var d: String = rot[p.pid]
			if not by_diff.has(d):
				by_diff[d] = [0, 0, 0.0]
			by_diff[d][0] += 1
			by_diff[d][2] += p.vp
			if not by_focus.has(p.focus):
				by_focus[p.focus] = [0, 0]
			by_focus[p.focus][0] += 1
		for p in SimRecord.summarize(m)["players"]:
			for k in held:
				held[k] += p[k]
		spread += best.vp - low
		rounds += m.state.turn
		by_diff[rot[best.pid]][1] += 1
		by_focus[best.focus][1] += 1
		if seen["first_war"] > 0:
			first_war += seen["first_war"]
			at_war += 1
		for k in m.state.stats:
			if k != "winner" and k != "countdown_from":
				stats[k] = stats.get(k, 0.0) + m.state.stats[k]
		m.rules.dispose()
	var n := float(games * seats)
	print("games %d seats %d: rounds %.1f, territories at end %.1f, VP %.1f, first war round %.1f (%d games), lead changes after round 6 %.1f, winner-to-last VP gap %.1f" % [
		games, seats, rounds / games, lands / n, vp / n, first_war / maxi(1, at_war), at_war, lead_changes / games, spread / games])
	for d in by_diff:
		print("  %-7s seats %4d  win rate vs fair share %.2fx  mean VP %.1f" % [d, by_diff[d][0], float(by_diff[d][1]) / games / (float(by_diff[d][0]) / n), by_diff[d][2] / by_diff[d][0]])
	for f in by_focus:
		print("  focus %-8s seats %4d  win rate vs fair share %.2fx" % [f, by_focus[f][0], float(by_focus[f][1]) / games / (float(by_focus[f][0]) / n)])
	var line: Array[String] = []
	for k in sources:
		line.append("%s %.1f" % [k, sources[k] / n])
	print("VP per nation by source: " + ", ".join(line))
	print("at the end, per nation: people %.1f, grain %.1f, fuel %.1f, units %.1f" % [
		held["people"] / n, held["grain"] / n, held["fuel"] / n, held["units"] / n])
	var keys: Array = stats.keys()
	keys.sort()
	line.clear()
	var avg := {}
	for k in keys:
		avg[k] = stats[k] / games
		line.append("%s %.1f" % [k, avg[k]])
	print("per game: " + ", ".join(line))
	if OS.get_environment("STATS_DUMP") != "":
		var fh := FileAccess.open(OS.get_environment("STATS_DUMP"), FileAccess.WRITE)
		fh.store_string(JSON.stringify(avg))
		fh.close()
	print("%.2fs (%.2fs per game)" % [(Time.get_ticks_msec() - t0) / 1000.0, (Time.get_ticks_msec() - t0) / 1000.0 / games])
	quit()
