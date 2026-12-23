## Headless batch runner.
## godot --headless --path . -s res://tools/batch.gd -- <seats> <first_seed> <games> [difficulties, e.g. hard,normal] [legacy]
## With a difficulty list, seats rotate through it each game, so every difficulty plays every seat and nation.
## "legacy" runs the classic CPU without the Brain, for comparison.
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var seats := int(args[0]) if args.size() > 0 else 6
	var seed0 := int(args[1]) if args.size() > 1 else 6000
	var games := int(args[2]) if args.size() > 2 else 5
	var diffs: Array = args[3].split(",") if args.size() > 3 else ["normal"]
	var legacy := args.size() > 4 and args[4] == "legacy"
	var rules_over: Dictionary = JSON.parse_string(args[5]) if args.size() > 5 else {}
	var t0 := Time.get_ticks_msec()
	var regions := 0.0
	var contact := 0.0
	var contact_n := 0
	var vp := 0.0
	var stats := {}
	var wins := {}
	var by_diff := {}
	var by_focus := {}
	var lead_changes := 0.0
	var spread := 0.0
	var first_war := 0.0
	for g in games:
		var rot: Array = []
		for i in seats:
			rot.append(diffs[(i + g) % diffs.size()])
		# a fresh generated world per game (the exported worlds are only five per seat count)
		var m := Match.create(seats, seed0 + g, [], WorldGen.generate(seats, seed0 + g), {"difficulty": rot, "rules": rules_over})
		if legacy:
			for p in m.state.players:
				p.memory = {}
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
		var top2: PlayerState = m.state.players[0]
		var low := 999
		for p in m.state.players:
			regions += m.rules.tm.land(p.pid)
			vp += p.vp
			low = min(low, p.vp)
			if p.contact_t >= 0:
				contact += p.contact_t
				contact_n += 1
			if p.vp > top2.vp:
				top2 = p
			var d: String = rot[p.pid]
			if not by_diff.has(d):
				by_diff[d] = [0, 0, 0.0]
			by_diff[d][0] += 1
			by_diff[d][2] += p.vp
			if not by_focus.has(p.focus):
				by_focus[p.focus] = [0, 0]
			by_focus[p.focus][0] += 1
		spread += top2.vp - low
		by_diff[rot[top2.pid]][1] += 1
		by_focus[top2.focus][1] += 1
		first_war += m.state.firsts.get("war", 19)
		for k in m.state.stats:
			stats[k] = stats.get(k, 0.0) + m.state.stats[k]
		for p2 in m.state.players:
			p2.memory = {}
		m.rules.dispose()
	var n := float(games * seats)
	print("games %d seats %d%s: regions at end %.1f, VP %.1f, first land contact round %.1f, first war round %.1f, lead changes after round 6 %.1f, winner-to-last VP gap %.1f" % [
		games, seats, " (legacy CPU)" if legacy else "", regions / n, vp / n, contact / max(1, contact_n), first_war / games, lead_changes / games, spread / games])
	for d in by_diff:
		print("  %-7s seats %4d  win rate vs fair share %.2fx  mean VP %.1f" % [d, by_diff[d][0], float(by_diff[d][1]) / games / (float(by_diff[d][0]) / n), by_diff[d][2] / by_diff[d][0]])
	for f in by_focus:
		print("  focus %-8s seats %4d  win rate vs fair share %.2fx" % [f, by_focus[f][0], float(by_focus[f][1]) / games / (float(by_focus[f][0]) / n)])
	var keys2 := ["battles", "conquests", "wars_declared", "peace", "mustered", "ships_built", "sea_battles", "pirates_sunk", "routes_opened", "exports", "covert", "rites", "breaches", "enh_drafted", "petition_met", "wonders_built", "grow_expand", "grow_organic", "grow_claim", "voyage_landed", "cs_annexed", "hungry", "front_hungry", "riots", "issues", "war_measures_taken"]
	var line: Array[String] = []
	for k in keys2:
		line.append("%s %.1f" % [k, stats.get(k, 0.0) / games])
	print("per game: " + ", ".join(line))
	if OS.get_environment("STATS_DUMP") != "":
		var avg := {}
		for k in stats:
			avg[k] = stats[k] / games
		var fh := FileAccess.open(OS.get_environment("STATS_DUMP"), FileAccess.WRITE)
		fh.store_string(JSON.stringify(avg))
		fh.close()
	for t in [4, 8]:
		var gl: Array[String] = []
		for k in ["grow_expand", "grow_organic", "grow_claim", "voyage_launched", "voyage_landed", "conquests", "cs_annexed"]:
			gl.append("%s %.1f" % [k, stats.get("probe_%s@%d" % [k, t], 0.0) / games])
		print("growth@%d %s" % [t, ", ".join(gl)])
	for t in [4, 8, 12]:
		var pl: Array[String] = []
		for f in ["build", "explore", "trade", "war"]:
			var nn: float = stats.get("probe_n%d_%s" % [t, f], 0.0)
			if nn > 0:
				pl.append("%s: pow %.1f land %.1f gold %.1f" % [f, stats.get("probe_pow%d_%s" % [t, f], 0.0) / nn, stats.get("probe_land%d_%s" % [t, f], 0.0) / nn, stats.get("probe_gold%d_%s" % [t, f], 0.0) / nn])
		print("probe %d  %s" % [t, "  ".join(pl)])
	var bt: Array = []
	var nb := 0.0
	for k in stats:
		if k.begins_with("battle_terr_"):
			nb += stats[k]
	for k in stats:
		if k.begins_with("battle_terr_"):
			bt.append("%s %.0f%%" % [k.substr(12), 100.0 * stats[k] / max(nb, 1.0)])
	var tline: Array = []
	for k in ["rivers", "lakes", "passes", "passes_opened", "territories_taken", "mopups", "river_assaults", "river_crossings", "zoc_stops", "defend_moves", "march_attacks", "attrition_hp", "moves_blocked", "pontoons", "roads", "expand_terrain_extra"]:
		tline.append("%s %.1f" % [k, stats.get(k, 0.0) / games])
	print("terrain per game: " + ", ".join(tline))
	print("battles by terrain: " + ", ".join(bt))
	print("%.2fs (%.2fs per game)" % [(Time.get_ticks_msec() - t0) / 1000.0, (Time.get_ticks_msec() - t0) / 1000.0 / games])
	quit()
