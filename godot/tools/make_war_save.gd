## Writes the two saves of the "war_test" named start (core/v66/scenario.gd) into the V6.6 save folder:
## "War test, one seat" and "War test, hot seat". Only those two files are written, and nothing is written if a
## check fails. Run: godot --headless --path . -s tools/make_war_save.gd [-- <world seed>]
extends SceneTree

const Names := preload("res://ui/names.gd")

const SEED := 5000
const SECRET := 50001
const NAMES := ["War test, one seat", "War test, hot seat"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	Content.load_all()
	var args := OS.get_cmdline_user_args()
	var seed_ := int(args[0]) if args.size() > 0 else SEED
	var saves: Array = []
	var failed := 0
	for i in NAMES.size():
		var setup := setup_for(seed_, i == 1)
		var local: Array = [0] if i == 0 else [0, 1, 2, 3]
		var m := Match.from_setup(setup)
		print("--- %s (world seed %d)" % [NAMES[i], seed_])
		var plain := Match.from_setup(setup.merged({"scenario": ""}, true))
		for c: Array in checks(m, plain):
			if not c[0]:
				failed += 1
			print(("ok   " if c[0] else "FAIL ") + c[1])
		saves.append({"version": GameEdition.format_for(GameEdition.V66), "setup": setup, "local_seats": local,
			"commands": [], "turn": m.state.turn, "round": mini(m.state.turn, m.state.rounds),
			"nation": "Hot seat" if local.size() > 1 else str(m.state.players[0].civ),
			"time": Time.get_datetime_string_from_system()})
		m.rules.dispose()
		plain.rules.dispose()
	if failed > 0:
		print("%d checks failed: nothing was written" % failed)
		quit(1)
		return
	var dir := GameEdition.save_dir(GameEdition.V66)
	DirAccess.make_dir_recursive_absolute(dir)
	for i in NAMES.size():
		var path := "%s/%s.json" % [dir, NAMES[i]]
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			print("could not write ", path)
			quit(1)
			return
		f.store_string(JSON.stringify(saves[i]))
		f.close()
		print("wrote ", ProjectSettings.globalize_path(path))
	quit(0)


## A V6.6 setup as ui/setup.gd makes one, with the named start. One seat: the others are idle (V6.6 has no
## computer players).
static func setup_for(seed_: int, hot_seat: bool) -> Dictionary:
	var kinds: Array = []
	for i in 4:
		var human: bool = hot_seat or i == 0
		kinds.append({"kind": "human" if human else "cpu", "peer": 1 if human else 0, "difficulty": "normal"})
	return {"edition": GameEdition.V66, "seats": 4, "seed": seed_, "secret_seed": SECRET, "rounds": 20,
		"world": {"size": 0.5}, "rules": {}, "seat_kinds": kinds,
		"civs": ["Aurebor", "Haus Rang de Fre", "Kahedriya", "Qolla"], "foci": ["build", "explore", "trade", "war"],
		"difficulty": "normal", "scenario": "war_test"}


## [passed, words] for everything the start promises. `plain` is the same setup without the name.
static func checks(m: Match, plain: Match) -> Array:
	var out: Array = []
	var s := m.state
	var e = m.rules.v66
	var ok := func(good: bool, words: String): out.append([good, words])
	ok.call(s.turn == 6 and s.rounds == 20 and not s.over, "round %d of %d" % [s.turn, s.rounds])
	var mine := {}
	for pid in 4:
		mine[pid] = s.region_names.filter(func(rn): return int(s.regions[rn]["owner"]) == pid)
	for pid in 4:
		var p: PlayerState = s.players[pid]
		var list: Array = mine[pid]
		var regs: Array = list.map(func(rn): return s.v66["regions"][rn])
		var who: String = p.civ
		ok.call(list.size() >= 4 and list.size() <= 6, "%s holds %d regions: %s" % [who, list.size(), ", ".join(list.map(func(rn): return Names.place(rn)))])
		ok.call(regs.filter(func(r): return int(r["stage"]) == 3).size() >= list.size() - 1, "%s: mostly Integrated" % who)
		ok.call(regs.all(func(r): return int(r["mood"]) in [2, 3]), "%s: Steady or Content" % who)
		ok.call(list.all(func(rn): return int(s.v66["regions"][rn]["people"]) < e.land.room(rn)), "%s: people under room" % who)
		var deposits := 0
		var builds: Array = []
		var idle: Array = []
		var crowded := 0
		var bad := 0
		for rn: String in list:
			for tid: String in s.regions[rn]["terr"]:
				var site: Dictionary = s.v66["sites"][tid]
				if String(site["good"]) != "":
					deposits += 1
					if int(site["level"]) < 2 or int(site["level"]) > int(site["limit"]) or int(site["limit"]) > 3:
						bad += 1
				var taken := 0
				for b: Dictionary in site["builds"]:
					builds.append(b["id"])
					if Data66.table("economy")["buildings"][b["id"]]["slot"]:
						taken += 1
					if b["state"] != "ok":
						idle.append("%s %s" % [b["id"], b["why"]])
				if taken > int(site["slots"]):
					crowded += 1
		ok.call(deposits >= 4 and bad == 0, "%s: %d deposits at level 2-3" % [who, deposits])
		ok.call(builds.has("power") and (builds.has("machine") or builds.has("arsenal")) and builds.has("housing") \
				and builds.has("granary") and builds.has("market"), "%s: %s" % [who, ", ".join(builds)])
		ok.call(idle.is_empty() and crowded == 0, "%s: plants manned and supplied, slots kept %s" % [who, idle])
		if list.any(func(rn): return not s.regions[rn]["seas"].is_empty() and s.regions[rn]["terr"].keys().any(func(t): return e.cards._coastal(t))):
			ok.call(builds.has("port"), "%s has a Port on its coast" % who)
		var next: Dictionary = e.eco.forecast(pid)
		var troubles: Array = next["stops"].filter(func(x): return not String(x[0]).contains("left behind"))
		ok.call(troubles.is_empty(), "%s: nobody short and nothing idle next Upkeep %s" % [who, troubles])
		ok.call(int(p.stock["Grain"]) >= 8 and int(p.stock["Materiel"]) >= 6 and int(p.stock["Fuel"]) >= 6 and int(p.stock["Arms"]) >= 6 \
				and p.gold >= 12 and p.gold <= 16 and p.works > 0, "%s: stores %s, %d Gold, %d Works" % [who, p.stock, int(p.gold), int(p.works)])
		var better := p.upgrades.values().count("plus")
		ok.call(p.all_cards().size() > 10 and better >= 3 and p.policies.size() == 1, "%s: %d cards, %d improved, policy %s" % [who, p.all_cards().size(), better, p.policies.values()])

	var border := func(a: int, b: int) -> bool:
		return mine[a].any(func(rn): return e.land.neighbours(rn).any(func(u): return mine[b].has(u)))
	ok.call(border.call(0, 1), "the first two nations share a border")
	ok.call(s.region_names.filter(func(rn): return int(s.regions[rn]["owner"]) < 0 and String(s.regions[rn]["npc"]) == "").size() >= 2, "free land is left")
	ok.call(s.region_names.filter(func(rn): return String(s.regions[rn]["npc"]) != "") \
			== plain.state.region_names.filter(func(rn): return String(plain.state.regions[rn]["npc"]) != ""), "every independent people is as it was")

	var rails := [0, 0, 0, 0]
	var carried := {"road": [], "rail": [], "sea": [], "track": []}
	var lame := 0
	for key: String in s.v66["links"]:
		var l: Dictionary = s.v66["links"][key]
		var a := int(s.regions[l["a"]]["owner"])
		if l["kind"] == "rail" and a >= 0 and a == int(s.regions[l["b"]]["owner"]):
			rails[a] += 1
		if not l["goods"].is_empty():
			carried[l["kind"]].append(key)
		if l["kind"] == "sea":
			for end: String in [l["a"], l["b"]]:
				if not s.regions[end]["terr"].keys().any(func(t): return s.v66["sites"][t]["builds"].any(func(b): return b["id"] == "port")):
					lame += 1
	ok.call(rails[0] >= 2 and rails[1] >= 2, "rail links: %s" % [rails])
	ok.call(not carried["road"].is_empty() and not carried["rail"].is_empty(), "goods on %d road and %d rail links" % [carried["road"].size(), carried["rail"].size()])
	var ours: Array = carried["sea"].filter(func(k): return mine[0].has(s.v66["links"][k]["a"]) or mine[0].has(s.v66["links"][k]["b"]))
	ok.call(not ours.is_empty(), "a sea lane of %s carries goods: %s" % [s.players[0].civ, ", ".join(ours)])
	ok.call(lame == 0, "every sea lane has a Port at both ends")

	var running: Array = s.v66["contracts"]
	ok.call(running.size() >= 3 and running.filter(func(c): return c["from"] == 0 or c["to"] == 0).size() >= 2 \
			and running.all(func(c): return not m.rules.at_war(c["from"], c["to"]) and int(c["until"]) > s.turn), "%d contracts running" % running.size())
	ok.call(running.all(func(c): return int(c["sent"]) > 0), "each of them delivered")

	for pair: Array in [[0, 1], [2, 3]]:
		var a: int = pair[0]
		var b: int = pair[1]
		if pair[0] == 2 and not border.call(a, b):
			continue
		var w: Dictionary = s.wars.get("%d|%d" % [a, b], {})
		ok.call(not w.is_empty() and int(w["from"]) < s.turn, "%s and %s are at war" % [s.players[a].civ, s.players[b].civ])
		for side: Array in [[a, b], [b, a]]:
			var aims: Array = s.v66["aims"].filter(func(x): return x["by"] == side[0] and x["on"] == side[1] and not x["done"])
			ok.call(not aims.is_empty(), "%s has an aim: %s %s" % [s.players[side[0]].civ, aims[0]["aim"] if not aims.is_empty() else "", aims[0]["at"] if not aims.is_empty() else ""])
		for side: Array in [[a, b], [b, a]]:
			var fort: bool = mine[side[0]].any(func(rn): return e.land.neighbours(rn).any(func(u): return mine[side[1]].has(u)) \
					and s.regions[rn]["fort"] != "")
			if a == 0:
				ok.call(fort, "%s has a Fort on the border" % s.players[side[0]].civ)
	for pid in 4:
		var armies: Array = s.armies.filter(func(x): return x["owner"] == pid)
		var kinds := {}
		for x: Dictionary in armies:
			for u: Dictionary in x["units"]:
				kinds[u["t"]] = int(kinds.get(u["t"], 0)) + 1
		var fine: bool = armies.all(func(x): return e.war.ready(x) and e.war.in_supply(x) and x["units"].size() <= m.rules.war.army_cap(x))
		ok.call(fine and armies.size() >= (3 if pid < 2 else 2) and (pid > 1 or kinds.size() >= 6),
			"%s: %d armies ready and supplied, %s" % [s.players[pid].civ, armies.size(), kinds])
	for pair: Array in [[0, 1], [1, 0]]:
		var blows := attacks(m, pair[0], pair[1])
		var who := {}
		for x: Array in blows:
			who[x[0]["id"]] = true
		ok.call(who.size() >= 2, "%d armies of %s can march on %s this round" % [who.size(), s.players[pair[0]].civ, s.players[pair[1]].civ])
	return out


## [army, enemy army, hex]: every march of this round that a's armies could make onto one of b's.
static func attacks(m: Match, a: int, b: int) -> Array:
	var out: Array = []
	var s := m.state
	for x: Dictionary in s.armies:
		if x["owner"] != a:
			continue
		var field: Dictionary = m.rules.ter.march_field(x)
		for y: Dictionary in s.armies:
			if y["owner"] != b:
				continue
			for k: Vector2i in s.mhex.footprint(y):
				if field["range"].has(k):
					out.append([x, y, k])
					break
	return out
