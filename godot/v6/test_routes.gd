extends SceneTree


func _initialize() -> void:
	var world := {"edges": [{"a": 0, "b": 1}, {"a": 1, "b": 2}],
		"transit_fee": 0.12, "transit": [{"a": 0, "b": 1, "start": 2, "end": 3}]}
	var groups := {0: {"owner": 0}, 1: {"owner": 1}, 2: {"owner": 2}}
	var keys := {0: 0, 1: 1, 2: 2}
	var capacities := [2.0, 1.0]
	var checks := []
	checks.append(V6Routes.new(world, groups, keys, capacities, 2).quote(0, 2).is_empty())
	world.transit.append({"a": 1, "b": 2, "start": 2, "end": 3})
	var routes := V6Routes.new(world, groups, keys, capacities, 2)
	var quote := routes.quote(0, 2)
	checks.append(not quote.is_empty())
	if not quote.is_empty():
		checks.append(absf(quote.bill[1] - 0.52) < 1e-6)
		checks.append(absf(quote.bill[0] - 0.10) < 1e-6)
		checks.append(absf(quote.fee - 0.62) < 1e-6)
		checks.append(absf(routes.move(quote.legs, 0.7) - 0.7) < 1e-6)
		checks.append(absf(routes.move(quote.legs, 0.6) - 0.3) < 1e-6)
		checks.append(routes.quote(0, 2).is_empty())
	checks.append(V6Routes.new(world, groups, keys, capacities, 4).quote(0, 2).is_empty())
	world["hostilities"] = [{"a": 0, "b": 1, "end": 3}]
	checks.append(V6Routes.new(world, groups, keys, capacities, 2).quote(0, 2).is_empty())
	print("Transit consent, expiry, freight, hostility and shared capacity: ", checks)
	quit(0 if checks.all(func(result: bool) -> bool: return result) else 1)
