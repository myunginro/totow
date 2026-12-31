extends SceneTree

var failures := 0


func compare(actual: Variant, expected: Variant, path: String) -> void:
	if expected is Dictionary and actual is Dictionary:
		for key: Variant in expected:
			compare(actual.get(key), expected[key], path + "." + str(key))
		return
	if expected is Array and actual is Array and expected.size() == actual.size():
		for i in expected.size():
			compare(actual[i], expected[i], path + "[%s]" % i)
		return
	if expected is float and (actual is float or actual is int):
		if absf(expected - actual) < 1e-6:
			return
	elif actual == expected:
		return
	failures += 1
	if failures <= 12:
		printerr("%s expected %s, got %s" % [path, expected, actual])


func _initialize() -> void:
	var fixtures: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://v6/fixtures/opening_economy.json"))
	for id: String in fixtures:
		var opening_id: String = "corridor-4" if id == "corridor-firm" else id
		if id == "maritime-denial":
			opening_id = "maritime-4"
		var world := V6Content.opening(opening_id)
		world["contracts"] = []
		for i in fixtures[id].size():
			var expected: Dictionary = fixtures[id][i]
			var term: Variant = expected.input_contract
			if term is Dictionary:
				world.contracts.append(term)
			world["occupations"] = expected.input_occupations
			V6Economy.settle(world)
			var actual := V6Economy.new(world, i + 1).resolve()
			var keys: Array = actual.keys.keys()
			keys.sort()
			actual["keys"] = keys.map(func(site: int) -> int: return actual.keys[site])
			actual["stock"] = world.sites.map(func(site: Dictionary) -> Dictionary: return site.stock)
			actual["gold"] = world.nations.map(func(nation: Dictionary) -> float: return nation.gold)
			var edges := {}
			for leg: Dictionary in actual.edges:
				edges[V6Routes.pair(leg.a, leg.b)] = leg
			actual["input_contract"] = term
			actual["input_occupations"] = world.occupations
			actual.edges = expected.edges.map(func(leg: Dictionary) -> Variant:
				return edges.get(V6Routes.pair(int(leg.a), int(leg.b))))
			compare(edges.size(), expected.edges.size(), id + ".edge_count")
			compare(actual, expected, "%s checkpoint %d" % [id, i + 1])
	print("V6 opening, firm-order and denial parity across 16 checkpoints. Differences: ", failures)
	quit(0 if failures == 0 else 1)
