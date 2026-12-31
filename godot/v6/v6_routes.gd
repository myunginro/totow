class_name V6Routes
extends RefCounted

const EPS := 1e-8
var limits := {}
var remaining := {}
var adjacency := {}
var owners := {}
var hostilities := {}
var transit := {}
var fee := 0.0


func _init(world: Dictionary, groups: Dictionary, keys: Dictionary, capacities: Array, checkpoint: int) -> void:
	for id: int in groups:
		owners[id] = groups[id].owner
		adjacency[id] = []
	for term: Dictionary in world.get("transit", []):
		if term.start <= checkpoint and term.end >= checkpoint:
			transit[pair(int(term.a), int(term.b))] = true
	for term: Dictionary in world.get("hostilities", []):
		if term.end >= checkpoint:
			hostilities[pair(int(term.a), int(term.b))] = true
	fee = world.get("transit_fee", 0.0)
	for i in world.edges.size():
		var e: Dictionary = world.edges[i]
		if not keys.has(int(e.a)) or not keys.has(int(e.b)) or capacities[i] <= EPS:
			continue
		var a: int = keys[int(e.a)]
		var b: int = keys[int(e.b)]
		if a == b:
			continue
		var leg := pair(a, b)
		if not limits.has(leg):
			adjacency[leg.x].append(leg.y)
			adjacency[leg.y].append(leg.x)
		limits[leg] = limits.get(leg, 0.0) + capacities[i]
	remaining = limits.duplicate()


static func pair(a: int, b: int) -> Vector2i:
	return Vector2i(mini(a, b), maxi(a, b))


func domestic(source: int, target: int) -> Variant:
	var queue := [source]
	var paths := {source: []}
	var cursor := 0
	while cursor < queue.size():
		var node: int = queue[cursor]
		cursor += 1
		if node == target:
			return paths[node]
		for next: int in adjacency[node]:
			var leg := pair(node, next)
			if owners[next] == owners[source] and not paths.has(next) and remaining[leg] >= EPS:
				paths[next] = paths[node] + [leg]
				queue.append(next)
	return null


func quote(source: int, target: int) -> Dictionary:
	var seller: int = owners[source]
	var buyer: int = owners[target]
	if seller == buyer or hostile(seller, buyer):
		return {}
	var allowed := [seller, buyer]
	for owner in range(4):
		if owner not in allowed and transit.has(pair(seller, owner)) and transit.has(pair(buyer, owner)) and not hostile(seller, owner) and not hostile(buyer, owner):
			allowed.append(owner)
	var queue := [{"node": source, "mask": 0, "cost": 0.0, "legs": []}]
	var seen := {}
	while not queue.is_empty():
		queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _quote_before(a, b))
		var current: Dictionary = queue.pop_front()
		var node: int = current.node
		var state := Vector2i(node, current.mask)
		if seen.has(state):
			continue
		seen[state] = true
		if node == target:
			var bill := {}
			for leg: Vector2i in current.legs:
				var operators := [owners[leg.x]]
				if owners[leg.y] != operators[0]:
					operators.append(owners[leg.y])
				operators.erase(buyer)
				for owner: int in operators:
					bill[owner] = bill.get(owner, 0.0) + charge(leg) / operators.size()
			for owner in range(4):
				if current.mask & (1 << owner):
					bill[owner] = bill.get(owner, 0.0) + fee
			return {"legs": current.legs, "fee": current.cost, "bill": bill}
		for next: int in adjacency[node]:
			var a: int = owners[node]
			var b: int = owners[next]
			var leg := pair(node, next)
			if b not in allowed or remaining[leg] <= EPS or leg in current.legs or hostile(a, b):
				continue
			if (b == seller and a != seller) or (a == buyer and b != buyer):
				continue
			if a != b and a not in [seller, buyer] and b not in [seller, buyer] and not transit.has(pair(a, b)):
				continue
			var mask: int = current.mask
			if b not in [seller, buyer]:
				mask |= 1 << b
			var cost: float = current.cost + (0.0 if a == buyer and b == buyer else charge(leg))
			if mask != current.mask:
				cost += fee
			queue.append({"node": next, "mask": mask, "cost": cost, "legs": current.legs + [leg]})
	return {}


func _quote_before(a: Dictionary, b: Dictionary) -> bool:
	if a.cost != b.cost:
		return a.cost < b.cost
	if a.node != b.node:
		return group_before(a.node, b.node)
	if a.mask != b.mask:
		return a.mask < b.mask
	for i in mini(a.legs.size(), b.legs.size()):
		var left: Vector2i = a.legs[i]
		var right: Vector2i = b.legs[i]
		if left.x != right.x:
			return left.x < right.x
		if left.y != right.y:
			return left.y < right.y
	return a.legs.size() < b.legs.size()


func group_before(a: int, b: int) -> bool:
	return a < b if owners[a] == owners[b] else owners[a] < owners[b]


func hostile(a: int, b: int) -> bool:
	return hostilities.has(pair(a, b))


func charge(leg: Vector2i) -> float:
	return 0.10 + 0.20 / maxf(0.25, limits[leg])


func available(path: Array, quantity: float) -> float:
	for leg: Vector2i in path:
		quantity = minf(quantity, remaining[leg])
	return quantity


func move(path: Array, quantity: float) -> float:
	quantity = available(path, quantity)
	for leg: Vector2i in path:
		remaining[leg] -= quantity
	return quantity
