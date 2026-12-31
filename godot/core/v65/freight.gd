## The V6 residual-capacity rule applied to the campaign's actual caravan and sea paths.
## Each Upkeep shares one residual table, so opposite directions compete for the same leg.
extends RefCounted

const PRICES := {"Grain": 1, "Fuel": 2, "Materiel": 2}

var rules
var left := {}
var locally_made := {}
var service := {}


func _init(r) -> void:
	rules = r
	if rules.has_v65_rules():
		for p: PlayerState in rules.s.players:
			locally_made[p.pid] = rules.income(p)
			service[p.pid] = {"value": 0, "buyers": []}


func _legs(route: Dictionary) -> Dictionary:
	var s: GameState = rules.s
	var out := {}
	var path: Array = route["path"]
	for i in range(1, path.size()):
		var a: int = s.mhex.index.get(Vector2i(path[i - 1][0], path[i - 1][1]), -1)
		var b: int = s.mhex.index.get(Vector2i(path[i][0], path[i][1]), -1)
		if a < 0 or b < 0:
			return {}
		var key := Vector2i(mini(a, b), maxi(a, b))
		var cap := 3 if route["sea"] else 1
		if not route["sea"]:
			if rules.ter.road_step(a, b):
				cap = 2
			if rules.ter.rail_step(a, b):
				var owners := [rules.owner_of(s.mhex.tid[a]), rules.owner_of(s.mhex.tid[b])]
				if not owners.any(func(owner): return owner >= 0 and s.players[owner].rail_cold):
					cap = 4
		out[key] = cap
	if route["sea"] and not out.is_empty():
		for tid: String in [route["from"], route["to"]]:
			var owner: int = rules.owner_of(tid)
			var bonus := int(Content.table("TITLES")["Merchant Prince"]["into"]) if owner >= 0 and rules.titles.has(owner, "Merchant Prince") else 0
			out["port|" + tid] = 3 + bonus
	return out


func _reserve(p: PlayerState) -> Dictionary:
	var meals: Dictionary = rules.ppl.food(p)
	var fuel: Dictionary = rules.ppl.fuel(p)
	return {"Grain": maxi(2, int(meals["people"]) + int(meals["armies"])), "Fuel": 1 + int(fuel["need"]),
		"Materiel": 2 + rules.ppl.projects(p).size()}


func deliver(route: Dictionary, seller: PlayerState, buyer: PlayerState, transit: Array) -> Dictionary:
	var legs := _legs(route)
	var result := {"goods": {}, "receipts": 0, "paid": 0, "tolls": {}}
	if legs.is_empty():
		return result
	var capacity: int = maxi(0, 4 + rules.estate_effect(seller, "route_pay"))
	for leg in legs:
		capacity = mini(capacity, int(left.get(leg, legs[leg])))
	var need := _reserve(buyer)
	var keep := _reserve(seller)
	var fees: Dictionary = rules.upkeep_costs(buyer)
	var reserved_gold := int(fees["land"]) + int(fees["mercs"]) + int(fees["supply"])
	for good: String in PRICES:
		var surplus := maxi(0, int(seller.stock[good]) - int(keep[good]))
		var demand := maxi(0, int(need[good]) - int(buyer.stock[good]))
		var price: int = PRICES[good]
		var total := price + transit.size()
		var affordable := maxi(0, int(buyer.gold) - reserved_gold) / total
		var amount := mini(capacity, mini(demand, mini(surplus, affordable)))
		if amount <= 0:
			continue
		rules.pay(buyer, {"gold": amount * total})
		rules.pay(seller, {good: amount})
		rules.gain(buyer, good, amount)
		rules.gain(seller, "gold", amount * price)
		for pid: int in transit:
			rules.gain(rules.s.players[pid], "gold", amount)
			result["tolls"][pid] = result["tolls"].get(pid, 0) + amount
		capacity -= amount
		for leg in legs:
			left[leg] = int(left.get(leg, legs[leg])) - amount
		result["goods"][good] = amount
		result["receipts"] += amount * price
		result["paid"] += amount * total
		var local: Dictionary = locally_made[seller.pid]
		var attributable := mini(amount, maxi(0, int(local.get(good, 0))))
		local[good] = int(local.get(good, 0)) - attributable
		service[seller.pid]["value"] += attributable * price
		if attributable > 0 and not service[seller.pid]["buyers"].has(buyer.pid):
			service[seller.pid]["buyers"].append(buyer.pid)
		for pid: int in transit:
			service[pid]["value"] += amount
	return result
