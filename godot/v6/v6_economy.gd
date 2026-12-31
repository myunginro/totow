class_name V6Economy
extends RefCounted

const GOODS := V6Content.GOODS
const EPS := V6Routes.EPS
var world: Dictionary
var rules: Dictionary
var groups := {}
var keys := {}
var order := []
var routes: V6Routes
var trace := []
var firm_results := []
var denied_assets := {}
var round_number: int
var trade := 0.0
var payments := 0.0


static func goods() -> Dictionary:
	return {"food": 0.0, "oil": 0.0, "ore": 0.0}


static func condition(site: Dictionary) -> float:
	return maxf(0, 1 - site.damage) * maxf(0, 1 - site.disruption)


static func active(site: Dictionary) -> bool:
	return site.owner >= 0 and site.integration == 0


static func settle(world_state: Dictionary) -> void:
	for site: Dictionary in world_state.sites:
		site.integration = maxi(0, int(site.integration) - 1)
		site.timer = maxi(0, int(site.timer) - 1)
		if site.timer == 0:
			site.pending = 0
			site.pending_recipe = ""
		site.disruption = maxf(0, site.disruption - 0.1)


func _init(world_state: Dictionary, checkpoint: int) -> void:
	world = world_state
	rules = world.rules
	round_number = checkpoint


func resolve() -> Dictionary:
	denied_assets = _denied_assets()
	var capacities := _build_groups()
	routes = V6Routes.new(world, groups, keys, capacities, round_number)
	for id: int in order:
		var g: Dictionary = groups[id]
		for good: String in GOODS:
			g.got[good] = minf(g.supply[good], g.demand[good])
			g.supply[good] -= g.got[good]
	_domestic(false)
	var before := _treasury()
	_market()
	var after := _treasury()
	assert(absf(before - after) < 1e-6)
	_domestic(true)
	var totals := {"raw": goods(), "waste": goods(), "consumed": goods(),
		"stock_before": goods(), "stock_after": goods(), "trade": trade, "payments": payments}
	for g: Dictionary in groups.values():
		_consume(g, totals)
	for good: String in GOODS:
		assert(absf(totals.raw[good] + totals.stock_before[good] - totals.consumed[good] - totals.stock_after[good] - totals.waste[good]) < 1e-6)
	var national := _summarize()
	var edges := []
	for leg: Vector2i in routes.limits:
		edges.append({"a": leg.x, "b": leg.y, "capacity": routes.limits[leg],
			"used": routes.limits[leg] - routes.remaining[leg]})
	return {"groups": groups, "keys": keys, "totals": totals, "nations": national,
		"edges": edges, "trace": trace, "firm": firm_results, "denied_assets": denied_assets}


func _treasury() -> float:
	var total := 0.0
	for nation: Dictionary in world.nations:
		total += nation.gold
	return total


func _denied_assets() -> Dictionary:
	var denied := {}
	for occupation: Dictionary in world.get("occupations", []):
		var site := int(occupation.site)
		if world.sites[site].owner == occupation.owner:
			continue
		var assets: Dictionary = world.cell_map[site].assets
		for kind: String in assets:
			if assets[kind] in occupation.cells:
				denied.get_or_add(site, {})[kind] = true
	return denied


func _build_groups() -> Array:
	var capacities := []
	var adjacency := {}
	for i in world.edges.size():
		var edge: Dictionary = world.edges[i]
		var a: Dictionary = world.sites[int(edge.a)]
		var b: Dictionary = world.sites[int(edge.b)]
		var link: float = a.link + b.link
		var cap: float = edge.base * (0.5 + 0.38 * link) if edge.kind == "sea" else edge.base + 0.65 * link
		cap *= rules.logistics * minf(condition(a), condition(b))
		var asset: String = "port" if edge.kind == "sea" else "link"
		for endpoint: Dictionary in [a, b]:
			if denied_assets.get(int(endpoint.id), {}).has(asset):
				cap *= 0.15
		capacities.append(cap)
		if cap >= 0.25 and a.region == b.region and a.owner == b.owner and active(a) and active(b):
			adjacency.get_or_add(int(a.id), []).append(int(b.id))
			adjacency.get_or_add(int(b.id), []).append(int(a.id))
	var gateways: Array = [] if world.get("geography", "M") == "L" else world.gateways
	gateways = gateways.map(func(id: float) -> int: return int(id))
	for site: Dictionary in world.sites:
		var id := int(site.id)
		if not active(site):
			continue
		if not keys.has(id):
			keys[id] = id
			var frontier := [id]
			var cursor := 0
			while cursor < frontier.size():
				var node: int = frontier[cursor]
				cursor += 1
				if node in gateways:
					continue
				for other: int in adjacency.get(node, []):
					if not keys.has(other) and other not in gateways:
						keys[other] = id
						frontier.append(other)
			groups[id] = {"owner": int(site.owner), "sites": [], "supply": goods(), "production": goods(),
				"stockstart": goods(), "reserve": goods(), "demand": goods(), "got": goods(),
				"stock_draw": goods(), "imported": goods(), "exported": goods(),
				"recipes": {}, "factory": 0.0, "pop": 0.0, "fuel": 0.0}
		var g: Dictionary = groups[keys[id]]
		g.sites.append(site)
		g.pop += site.population
		var quality := condition(site)
		var factor: float = quality * site.will
		var denied: Dictionary = denied_assets.get(id, {})
		var factory_factor: float = 0.0 if denied.has("industry") else factor
		g.factory += (site.factories - site.pending) * factory_factor
		var counts: Dictionary = site.recipes.duplicate()
		var standard: float = site.factories
		for count: float in counts.values():
			standard -= count
		counts["standard"] = counts.get("standard", 0) + standard
		if site.pending:
			var recipe: String = site.pending_recipe if not site.pending_recipe.is_empty() else "standard"
			counts[recipe] = counts.get(recipe, 0) - site.pending
		for recipe: String in counts:
			g.recipes[recipe] = g.recipes.get(recipe, 0.0) + maxf(0, counts[recipe]) * factory_factor
		for good: String in GOODS:
			var raw: float = 0.0 if denied.has(good) else site.geology[good] * site.extraction[good] * factor
			g.production[good] += raw
			g.supply[good] += raw
			g.stockstart[good] += site.stock[good]
			g.reserve[good] += minf(site.stock[good], rules.reserve_rate * site.warehouse * quality)
	for station: Array in world.stations:
		if keys.has(int(station[0])):
			groups[keys[int(station[0])]].fuel += station[2]
	for g: Dictionary in groups.values():
		if rules.labor != "none":
			var tight: bool = rules.labor == "tight"
			var work := maxf(0.15, g.pop - g.fuel * (1.1 if tight else 0.45))
			g.factory = minf(g.factory, work / (1.15 if tight else 0.7))
		var installed := 0.0
		for quantity: float in g.recipes.values():
			installed += quantity
		g.civil_need = rules.food_need * g.pop
		g.demand.food = g.civil_need
		g.demand.oil = g.fuel
		for recipe: String in g.recipes:
			g.recipes[recipe] *= g.factory / maxf(EPS, installed)
			for good: String in GOODS:
				g.demand[good] += g.recipes[recipe] * world.recipes[recipe][good]
	order = groups.keys()
	order.sort_custom(func(a: int, b: int) -> bool:
		var left := posmod(groups[a].owner - round_number, world.nations.size())
		var right := posmod(groups[b].owner - round_number, world.nations.size())
		return a < b if left == right else left < right)
	return capacities


func _domestic(reserves: bool) -> void:
	for dst: int in order:
		var g: Dictionary = groups[dst]
		var sources := [dst] + order if reserves else order
		for good: String in GOODS:
			for src: int in sources:
				if groups[src].owner != g.owner or (not reserves and src == dst):
					continue
				var source: Dictionary = groups[src]
				var pool: Dictionary = source.reserve if reserves else source.supply
				var quantity := minf(pool[good], g.demand[good] - g.got[good])
				if quantity <= EPS:
					continue
				var path: Variant = routes.domestic(src, dst)
				if path == null:
					continue
				quantity = routes.move(path, quantity)
				pool[good] -= quantity
				g.got[good] += quantity
				if reserves:
					source.stock_draw[good] += quantity
				_record("reserve" if reserves else "domestic", src, dst, good, quantity, path)


func _market() -> void:
	var contracts: Array = world.get("contracts", []).filter(func(term: Dictionary) -> bool:
		return term.start <= round_number and term.end >= round_number)
	contracts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var left := posmod(int(a.buyer) - round_number, world.nations.size())
		var right := posmod(int(b.buyer) - round_number, world.nations.size())
		if left != right:
			return left < right
		return a.id < b.id if a.start == b.start else a.start < b.start)
	for term: Dictionary in contracts:
		var need := 0.0
		for g: Dictionary in groups.values():
			if g.owner == term.buyer:
				need += g.demand[term.good] - g.got[term.good]
		var due := minf(term.quantity, need)
		var left := due
		for dst: int in order:
			if groups[dst].owner != term.buyer:
				continue
			for src: int in order:
				if left <= EPS:
					break
				if groups[src].owner != term.seller:
					continue
				var quote := routes.quote(src, dst)
				if not quote.is_empty():
					left -= _ship("firm", src, dst, term.good, left, term.price, quote)
		firm_results.append({"id": term.id, "due": due, "delivered": due - left})
	for good: String in GOODS:
		var reachable := {}
		for src: int in order:
			if groups[src].supply[good] <= EPS:
				continue
			for dst: int in order:
				if _can_spot(src, dst, good) and not routes.quote(src, dst).is_empty():
					reachable.get_or_add(src, []).append(dst)
		var asks := {}
		for src: int in reachable:
			var demand := 0.0
			var competition := 0.0
			for dst: int in reachable[src]:
				demand += groups[dst].demand[good] - groups[dst].got[good]
			for competitor: int in reachable:
				for dst: int in reachable[competitor]:
					if dst in reachable[src]:
						competition += groups[competitor].supply[good]
						break
			asks[src] = 0.70 + 0.65 * demand / maxf(EPS, demand + competition)
		while true:
			var best := {}
			for dst: int in order:
				for src: int in order:
					if not _can_spot(src, dst, good):
						continue
					var quote := routes.quote(src, dst)
					if quote.is_empty():
						continue
					var ask: float = asks.get(src, 0.85 + 0.20 / (0.5 + groups[src].supply[good]))
					var total: float = ask + quote.fee
					if total > (1.85 if good == "food" else 1.65):
						continue
					var amount := _shipment_size(src, dst, good, INF, total, quote.legs)
					if amount <= EPS:
						continue
					var candidate := {"src": src, "dst": dst, "ask": ask, "quote": quote, "total": total}
					if best.is_empty() or _spot_before(candidate, best):
						best = candidate
			if best.is_empty():
				break
			_ship("spot", best.src, best.dst, good, INF, best.ask, best.quote)


func _can_spot(src: int, dst: int, good: String) -> bool:
	var a: Dictionary = groups[src]
	var b: Dictionary = groups[dst]
	if a.owner == b.owner or a.supply[good] <= EPS or b.demand[good] - b.got[good] <= EPS or world.nations[b.owner].gold <= EPS:
		return false
	for restriction: Dictionary in world.get("restrictions", []):
		if restriction.seller == a.owner and restriction.buyer == b.owner and restriction.good == good and restriction.end >= round_number:
			return false
	return true


func _spot_before(a: Dictionary, b: Dictionary) -> bool:
	if a.total != b.total:
		return a.total < b.total
	var left := posmod(groups[a.dst].owner - round_number, world.nations.size())
	var right := posmod(groups[b.dst].owner - round_number, world.nations.size())
	if left != right:
		return left < right
	if a.src != b.src:
		return routes.group_before(a.src, b.src)
	return routes.group_before(a.dst, b.dst)


func _shipment_size(src: int, dst: int, good: String, limit: float, price: float, path: Array) -> float:
	var g: Dictionary = groups[dst]
	return routes.available(path, minf(limit, minf(groups[src].supply[good],
		minf(g.demand[good] - g.got[good], world.nations[g.owner].gold / maxf(EPS, price)))))


func _ship(kind: String, src: int, dst: int, good: String, limit: float, price: float, quote: Dictionary) -> float:
	var total: float = price + quote.fee
	var q := _shipment_size(src, dst, good, limit, total, quote.legs)
	if q <= EPS:
		return 0.0
	routes.move(quote.legs, q)
	var a: Dictionary = groups[src]
	var b: Dictionary = groups[dst]
	a.supply[good] -= q
	a.exported[good] += q
	b.got[good] += q
	b.imported[good] += q
	world.nations[a.owner].gold += q * price
	world.nations[b.owner].gold -= q * total
	for owner: int in quote.bill:
		world.nations[owner].gold += q * quote.bill[owner]
	trade += q
	payments += q * total
	_record(kind, src, dst, good, q, quote.legs, price, quote.fee)
	return q


func _record(kind: String, src: int, dst: int, good: String, quantity: float, path: Array, price := 0.0, fee := 0.0) -> void:
	trace.append({"kind": kind, "source": src, "destination": dst, "good": good,
		"quantity": quantity, "path": path, "unit_price": price, "unit_freight": fee})


func _fraction(quantity: float, need: float) -> float:
	return minf(1.0, quantity / need) if need > EPS else 1.0


func _feasible(recipe: String, capacity: float, available: Dictionary) -> float:
	for good: String in GOODS:
		var input: float = world.recipes[recipe][good]
		if input > EPS:
			capacity = minf(capacity, available[good] / input)
	return capacity


func _consume(g: Dictionary, totals: Dictionary) -> void:
	var available: Dictionary = g.got.duplicate()
	var civilian := minf(available.food, g.civil_need)
	g.food = _fraction(civilian, g.civil_need)
	available.food -= civilian
	var military := 0.0
	if rules.supply_priority == "military":
		military = minf(g.fuel, available.oil)
		available.oil -= military
	var recipes: Array = g.recipes.keys()
	recipes.sort_custom(func(a: String, b: String) -> bool:
		var left := _fraction(_feasible(a, g.recipes[a], available), g.recipes[a])
		var right := _fraction(_feasible(b, g.recipes[b], available), g.recipes[b])
		return a < b if left == right else left > right)
	var use := goods()
	g.power = 0.0
	for recipe: String in recipes:
		var powered: float = _feasible(recipe, g.recipes[recipe], available) * (0.5 + 0.5 * g.food)
		g.power += powered
		for good: String in GOODS:
			var input: float = powered * world.recipes[recipe][good]
			available[good] -= input
			use[good] += input
	if rules.utilization == "binary" and g.power + EPS < g.factory:
		g.power = 0.0
		for good: String in GOODS:
			available[good] += use[good]
		use = goods()
	if rules.supply_priority != "military":
		military = minf(g.fuel, available.oil)
	use.food += civilian
	use.oil += military
	g.readiness = _fraction(military, g.fuel)
	g.capacity = (0.42 * g.pop + 2.3 * g.power) * (0.55 + 0.45 * g.food)
	g.consumed = use
	g.waste = goods()
	for good: String in GOODS:
		var left: float = g.stock_draw[good]
		var surplus := maxf(0.0, g.supply[good] + g.got[good] - use[good])
		for site: Dictionary in g.sites:
			var draw := minf(left, minf(site.stock[good], rules.reserve_rate * site.warehouse * condition(site)))
			site.stock[good] -= draw
			left -= draw
		for site: Dictionary in g.sites:
			var stored := minf(surplus, maxf(0.0, rules.reserves * site.warehouse * condition(site) - site.stock[good]))
			site.stock[good] += stored
			surplus -= stored
			totals.stock_after[good] += site.stock[good]
		g.waste[good] = surplus
		totals.waste[good] += surplus
		totals.raw[good] += g.production[good]
		totals.consumed[good] += use[good]
		totals.stock_before[good] += g.stockstart[good]


func _summarize() -> Array:
	var national := []
	for nation: Dictionary in world.nations:
		var result := {"food": 0.0, "power": 0.0, "capacity": 0.0, "stockdraw": 0.0,
			"demand": goods(), "got": goods(), "imports": goods(), "exports": goods(), "short": goods()}
		var need := 0.0
		var size := 0
		for g: Dictionary in groups.values():
			if g.owner != nation.id:
				continue
			need += g.civil_need
			result.food += minf(g.civil_need, g.got.food)
			result.power += g.power
			result.capacity += g.capacity
			size += g.sites.size()
			for good: String in GOODS:
				result.demand[good] += g.demand[good]
				result.got[good] += g.got[good]
				result.imports[good] += g.imported[good]
				result.exports[good] += g.exported[good]
				result.stockdraw += g.stock_draw[good]
		result.food = _fraction(result.food, need)
		var gross: float = result.capacity * rules.capacity_scale
		gross = minf(gross, 5.0) + maxf(0.0, gross - 5.0) * rules.curve
		var force: float = nation.army + nation.fleet
		if rules.mobilized_only:
			force = maxf(0.0, nation.army - 1.5) + maxf(0.0, nation.fleet - 0.5)
		result.capacity = maxf(0.0, gross - rules.upkeep * force)
		for good: String in GOODS:
			result.short[good] = maxf(0, result.demand[good] - result.got[good])
		nation.gold += 0.22 * size + 0.32 * result.power
		for site: Dictionary in world.sites:
			if active(site) and site.owner == nation.id:
				site.will = clampf(site.will + (0.035 if result.food >= 0.9 else -0.095 * (1 - result.food)), 0.4, 1.0)
		national.append(result)
	return national
