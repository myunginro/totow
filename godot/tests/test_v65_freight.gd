## Exercise consent, the campaign trade resolver, and shared residual path capacity.
extends SceneTree

const Freight := preload("res://core/v65/freight.gd")
var failures := 0


func _initialize() -> void:
	var m := Match.create(4, 5000, range(4))
	var rules := m.rules
	var s := m.state
	var seller: PlayerState = s.players[0]
	var buyer: PlayerState = s.players[1]
	var pair: Array = adjacent(rules, seller)
	if pair.is_empty():
		check(false, "fixture has adjacent land for a route")
		quit(1)
		return
	var from: String = pair[0]
	var to: String = pair[1]
	rules.tm.take_territory(buyer, to, "settlement")
	s.TTYPE[from] = "Market"
	s.TTYPE[to] = "Market"
	var region: Dictionary = s.regions[s.T[from]["h"]]
	var dest := {"to": to, "sea": false}
	seller.gold = 30
	seller.stock["Materiel"] = 20
	check(rules.trade.check(seller, region, dest) != "", "a bilateral route needs consent")
	var access := {"t": "border", "rounds": 6}
	var id: int = rules.dip.propose(buyer, {"to": seller.pid, "give": [access]})
	check(id > 0 and rules.order(seller, "answer", {"id": id, "yes": true}), "destination nation grants real transit")
	check(rules.trade.open(seller, region, dest), "existing paid Caravan order opens the consented route")
	if s.trade.is_empty():
		quit(1)
		return
	var route: Dictionary = s.trade[0]
	check(route["path"].size() >= 2 and route["state"] == "journey", "caravan uses a physical route")
	s.road_links.clear()
	s.rail_links.clear()
	for i in int(route["left"]):
		prime(seller, buyer)
		rules.trade.upkeep()
	check(route["state"] == "standing" and route["delivery"]["goods"].get("Grain", 0) == 1,
		"the unpaved bottleneck delivers one unit against buyer demand")
	check(seller.stock["Grain"] == 19 and buyer.stock["Grain"] == 1 and seller.gold == 31 and buyer.gold == 29,
		"the buyer receives real goods and the seller receives actual payment")
	check(rules.active_routes(seller).size() == 1, "a delivering route contributes to existing commerce")
	prime(seller, buyer)
	seller.stock["Fuel"] = 0
	buyer.stock["Fuel"] = 20
	var freight := Freight.new(rules)
	var first := freight.deliver(route, seller, buyer, [])
	var reverse := route.duplicate(true)
	reverse["from"] = route["to"]
	reverse["to"] = route["from"]
	reverse["path"].reverse()
	var second := freight.deliver(reverse, buyer, seller, [])
	check(first["goods"] == {"Grain": 1} and second["goods"].is_empty(),
		"opposite shipments compete for the same residual leg")
	prime(seller, buyer)
	buyer.gold = 0
	rules.trade.upkeep()
	check(route["delivery"]["goods"].is_empty() and seller.gold == 30 and seller.stock["Grain"] == 20,
		"an empty purse leaves the goods and treasury untouched")
	buyer.gold = 30
	rules.dip.hostile_act(buyer.pid, seller.pid, "battle")
	var after_hostility := [seller.gold, buyer.gold]
	rules.trade.upkeep()
	check(route["cut"] and [seller.gold, buyer.gold] == after_hostility and buyer.stock["Grain"] == 0,
		"hostility stops delivery and creates no payout")
	rules.dispose()
	quit(0 if failures == 0 else 1)


func adjacent(rules: Rules, p: PlayerState) -> Array:
	for tid: String in rules.territories_of(p.pid):
		if rules.s.TTYPE.get(tid, "") == "Capital":
			continue
		for near: String in rules.settle._beside(tid):
			if rules.ter.holder(near) == null and rules.s.T[tid]["h"] != rules.s.T[near]["h"]:
				return [tid, near]
	return []


func prime(seller: PlayerState, buyer: PlayerState) -> void:
	seller.gold = 30
	buyer.gold = 30
	seller.stock["Grain"] = 20
	buyer.stock["Grain"] = 0
	buyer.stock["Fuel"] = 20
	buyer.stock["Materiel"] = 20


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + description)
