## V6.6: what the map shows on the move (look.traffic, map3d/traffic.gd) is what the economy really carried.
extends SceneTree

const Carriers := preload("res://map3d/pieces/carriers.gd")

var fails := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	fails += int(not ok)
	print(("ok   " if ok else "FAIL ") + what)


func _run() -> void:
	var kinds := range(4).map(func(_i): return {"kind": "human"})
	var m: Match = Match.from_setup({"edition": GameEdition.V66, "seats": 4, "seed": 5000, "rounds": 8, "world": {"size": 0.5}, "seat_kinds": kinds})
	m.start_round()
	var e = m.rules.v66
	var first: Dictionary = e.look.traffic(0)
	check(first["planned"] and first["links"].any(func(l): return not l["way"].is_empty()), "round 1 shows what the next Upkeep will carry")
	check(not first["feeds"].is_empty(), "deposits send their goods to town")
	check(first["feeds"].all(func(f): return f["from"] != f["to"] and not f["goods"].has("Works")), "a feed is a good on its way between two territories")
	m.finish_round()
	e = m.rules.v66
	var s: GameState = m.state
	var moved := 0
	var sums := true
	var ends := true
	for l: Dictionary in s.v66["links"].values():
		var all := {}
		for to: String in l["way"]:
			ends = ends and to in [l["a"], l["b"]]
			for good: String in l["way"][to]:
				all[good] = int(all.get(good, 0)) + int(l["way"][to][good])
				moved += int(l["way"][to][good])
		sums = sums and all == l["goods"]
	check(moved > 0 and sums, "both directions of a link add up to its goods (%d moved)" % moved)
	check(ends, "goods go to an end of their link")
	# a region's output runs towards the Capital, not away from it
	var wrong := 0
	for rn: String in s.region_names:
		if s.regions[rn]["owner"] != 0 or rn == s.players[0].capital:
			continue
		var key: String = e.land.key_of(rn, s.players[0].capital)
		var made: Dictionary = e.look.region(0, rn).get("makes", {})
		for good: String in s.v66["links"].get(key, {}).get("way", {}).get(rn, {}):
			wrong += int(made.has(good))
	check(wrong == 0, "no region is sent what it sends out itself")
	var t0: Dictionary = e.look.traffic(0)
	check(not t0["planned"], "after an Upkeep what moved is shown")
	check(t0["links"].all(func(l): return l["way"].is_empty() or e.look.know(0, l["a"]) >= 3 or e.look.know(0, l["b"]) >= 3), "a load is seen only from inside")
	for kind: String in ["wagon", "lorry", "car", "engine", "freighter", "barge"]:
		var good_ones := true
		for good: String in Carriers.COLOR:
			var mesh: ArrayMesh = Carriers.body_mesh(kind, [good], Color.RED)
			var long: float = mesh.get_aabb().size.z
			good_ones = good_ones and mesh.get_surface_count() == 1 and long > 0.1 and absf(long - Carriers.LENGTH[kind]) < 0.08
			if absf(long - Carriers.LENGTH[kind]) >= 0.08:
				print("     ", kind, " ", good, " is ", long)
		check(good_ones, "%s: a model for every good, as long as the map takes it to be" % kind)
	print("%d failed" % fails)
	quit(int(fails > 0))
