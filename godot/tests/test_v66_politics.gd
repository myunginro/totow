## V6.6 politics: contracts, permission, Commerce, dependence, deals, trust and the independent peoples, in small
## positions made by hand on one opening.
extends SceneTree

const View := preload("res://core/net/view.gd")
const Commands := preload("res://core/commands.gd")

var failures := 0
var m: Match
var s: GameState
var v


func _initialize() -> void:
	Content.load_all()
	_fresh()
	_draft()
	_life_cycle()
	_route_and_permission()
	_commerce()
	_dependence()
	_notice_and_breaking()
	_buy_order()
	_deals()
	_independents()
	_shared_map()
	_orders_from_outside()
	m.rules.dispose()
	quit(0 if failures == 0 else 1)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + what)


func _fresh() -> void:
	if m != null:
		m.rules.dispose()
	m = Match.from_setup({"edition": GameEdition.V66, "seats": 4, "seed": 5000, "rounds": 8, "world": {"size": 0.5},
		"seat_kinds": range(4).map(func(_i): return {"kind": "human"})})
	s = m.state
	v = m.rules.v66
	s.offers = []
	s.v66["contracts"] = []


func _p(pid: int) -> PlayerState:
	return s.players[pid]


## A seller and a buyer with a route between them.
func _pair() -> Array:
	for a in 4:
		for b in 4:
			if a != b and v.pol.linked(a, b):
				return [a, b]
	return [0, 1]


func _sell(a: int, b: int, good: String, n: int, price: int, rounds: int) -> Dictionary:
	var ok: bool = v.pol.offer(_p(a), {"to": b, "give": [{"t": "contract", "good": good, "n": n, "price": price, "rounds": rounds}]})
	ok = ok and v.pol.answer(_p(b), s.offers[-1]["id"], true)
	return s.v66["contracts"][-1] if ok else {}


func _draft() -> void:
	v.pol._draft()
	check(not s.offers.is_empty() and s.offers.all(func(o): return o["state"] == "open" and o["round"] == 1),
		"round 1 carries a drafted offer as a normal offer")
	var o: Dictionary = s.offers[0]
	var to: int = o["to"]
	check(v.pol.offer(_p(to), {"to": o["from"], "get": o["give"]}) and s.offers.filter(func(x): \
			return v.pol._pair(x["from"], x["to"]) == v.pol._pair(o["from"], to)).size() == 1,
		"either side can change the draft")
	check(v.pol.answer(_p(o["from"]), s.offers[-1]["id"], false) and s.v66["contracts"].is_empty(), "or refuse it")


func _life_cycle() -> void:
	_fresh()
	var ab := _pair()
	var a: int = ab[0]
	var b: int = ab[1]
	var turn := s.turn
	var c := _sell(a, b, "Grain", 2, 1, 2)
	check(not c.is_empty() and c["from"] == a and c["to"] == b and c["until"] == turn + 1, "a contract is agreed")
	var got: Array = v.pol.deliveries()
	check(got.size() == 1 and got[0]["want"] == 2, "it asks the economy for 2")
	var gold := [_p(a).gold, _p(b).gold]
	v.pol.delivered(c, 2, 2)
	check(_p(a).gold == gold[0] + 2 and _p(b).gold == gold[1] - 2 and c["sent"] == 2 and c["used"] == 2,
		"the buyer pays for what arrives")
	v.pol.tick()
	check(s.v66["contracts"].size() == 1, "it stays listed after its last Upkeep for standing to read")
	s.turn += 1
	v.pol.deliveries()
	s.turn += 1
	check(v.pol.deliveries().is_empty() and s.v66["contracts"].is_empty(), "and lapses after its term")
	s.turn = turn
	_p(b).gold = 1.0
	c = _sell(a, b, "Grain", 2, 1, 2)
	check(v.pol.deliveries()[0]["want"] == 1, "a poor buyer gets what it can pay for")
	s.v66["trust"][v.pol._pair(a, b)] = -1
	check(v.pol.deliveries().is_empty(), "a Wary partner needs the whole sum in advance")
	var free: int = v.pol.contract_room(a)
	check(free == v.pol.slots(a) - 1, "a contract takes a place")
	s.v66["contracts"] = []
	var n := 0
	while v.pol.why_contract(a, b, "Grain", 1, 1, 2) == "" and n < 12:
		v.pol._make(a, b, "Grain", 1, 1, 2)
		n += 1
	check(n == mini(v.pol.slots(a), v.pol.slots(b)) and n >= 2, "places run out (%d)" % n)
	_fresh()
	s.wars["%d|%d" % [mini(a, b), maxi(a, b)]] = {"a": mini(a, b), "b": maxi(a, b), "from": 1, "last": 1, "att": a,
		"battles": 0, "score": {}, "why": {}}
	check(v.pol.why_contract(a, b, "Grain", 1, 1, 2) == "You are at war" and not v.pol.peace(a, b), "no contract at war")


## A hand-made line of links a - c - b, with a third nation in the middle.
func _route_and_permission() -> void:
	_fresh()
	var a := 0
	var b := 1
	var c := 2
	var mid: String = v.land.regions_of(c).filter(func(rn): return rn != _p(c).capital)[0]
	s.v66["links"] = {}
	check(not v.pol.linked(a, b) and v.pol.why_contract(a, b, "Grain", 1, 1, 2) == "No linked route you may both use",
		"no route, no contract")
	v.land.new_link(_p(a).capital, mid, "road", false)
	v.land.new_link(mid, _p(b).capital, "road", false)
	check(not v.pol.may_cross(a, mid) and not v.pol.linked(a, b), "no permission across a third nation")
	check(v.pol.offer(_p(c), {"to": a, "give": [{"t": "transit", "rounds": 2}]}) \
			and v.pol.answer(_p(a), s.offers[-1]["id"], true), "transit is agreed")
	check(v.pol.may_cross(a, mid) and v.pol.linked(a, b) and v.pol.why_contract(a, b, "Grain", 1, 1, 2) == "",
		"with transit the contract can be made")
	s.turn += 2
	v.pol.tick()
	check(not v.pol.may_cross(a, mid), "transit runs out")
	_p(c).policies["Trade"] = "free_trade"
	check(v.pol.may_cross(a, mid), "Free Trade may not refuse peaceful transit")


func _commerce() -> void:
	_fresh()
	var ab := _pair()
	var a: int = ab[0]
	var b: int = ab[1]
	for l: Dictionary in s.v66["links"].values():
		l["foreign"] = 0
	var there: Dictionary = v.pol._make(a, b, "Grain", 2, 1, 3)
	v.pol.delivered(there, 2, 0)
	check(v.stand.metrics(a)[2] == 0.0 and v.stand.metrics(b)[2] == 0.0, "stored goods earn no Commerce")
	v.pol.delivered(there, 0, 2)
	check(v.stand.metrics(a)[2] == 2.0 and v.stand.metrics(b)[2] == 2.0, "both sides gain when bought goods are used")
	var back: Dictionary = v.pol._make(b, a, "Grain", 2, 1, 3)
	v.pol.delivered(back, 2, 2)
	check(v.stand.metrics(a)[2] == 0.0 and v.stand.metrics(b)[2] == 0.0, "circular trade earns nothing")


func _dependence() -> void:
	_fresh()
	var c: Dictionary = v.pol._make(0, 1, "Fuel", 2, 1, 4)
	s.v66["nations"][1]["report"] = {"goods": {"Fuel": {"used": 4}}}
	c["used"] = 2
	v.pol.tick()
	check(int(s.v66["depend"].get("1|0|Fuel", 0)) == 1, "half of what is used marks a dependence")
	v.pol.tick()
	check(int(s.v66["depend"].get("1|0|Fuel", 0)) == 2, "it counts the rounds")
	c["used"] = 1
	v.pol.tick()
	check(not s.v66["depend"].has("1|0|Fuel"), "less than half does not")


func _notice_and_breaking() -> void:
	_fresh()
	var ab := _pair()
	var a: int = ab[0]
	var b: int = ab[1]
	var c := _sell(a, b, "Grain", 1, 0, 4)
	check(v.pol.end_contract(_p(b), c["id"], false) and c["notice"] and v.pol.deliveries().size() == 1,
		"notice still delivers this round")
	check(v.pol.trust(a, b) == 0 and not v.pol.end_contract(_p(b), c["id"], false), "notice costs no trust, and is given once")
	s.turn += 1
	check(v.pol.deliveries().is_empty(), "and then it is over")
	s.turn -= 1
	c = _sell(a, b, "Grain", 1, 0, 4)
	check(v.pol.end_contract(_p(a), c["id"], true) and v.pol.contract(c["id"]).is_empty(), "it can be broken at once")
	check(v.pol.trust(a, b) == -1 and v.war.has_cause(b, a), "which costs trust and gives the wronged a cause")
	check(v.pol.witnesses(a, b).all(func(w): return v.pol.trust(a, w) == -1), "every witness turns Wary")
	check(not v.pol.offer(_p(a), {"to": b, "give": [{"t": "guarantee"}]}), "Wary nations cannot sign a guarantee")
	_p(b).gold = 20.0
	_sell(a, b, "Grain", 1, 1, 4)
	for i in 2:
		s.v66["contracts"][-1]["sent"] = 1
		v.pol.tick()
	check(v.pol.trust(a, b) == 0, "two rounds of kept terms mend it a step")


func _buy_order() -> void:
	_fresh()
	var ab := _pair()
	var a: int = ab[0]
	var b: int = ab[1]
	check(v.pol.set_buy(_p(b), "Fuel", 2, 2) and s.v66["buy"][b]["n"] == 2, "a buy order is posted")
	check(v.pol.sell(_p(a), b) and s.v66["contracts"][-1]["from"] == a and not s.v66["buy"].has(b), "and filled once")
	check(not v.pol.sell(_p(a), b), "there is nothing left to fill")
	v.pol.set_buy(_p(b), "Fuel", 1, 2)
	check(v.pol.set_buy(_p(b), "Fuel", 0, 0) and not s.v66["buy"].has(b), "0 withdraws it")
	var before: int = v.pol.price("Arms", b)
	s.v66["regions"][_p(b).capital]["short"] = {"Arms": 1}
	check(before == 4 and v.pol.price("Arms", b) == 5, "a buyer short of a good is quoted one more")


func _deals() -> void:
	_fresh()
	var ab := _pair()
	var a: int = ab[0]
	var b: int = ab[1]
	var rn: String = v.land.regions_of(b).filter(func(x): return x != _p(b).capital)[0]
	_p(a).gold = 10.0
	check(v.pol.offer(_p(a), {"to": b, "give": [{"t": "goods", "good": "gold", "n": 8}], "get": [{"t": "region", "rn": rn}]}),
		"a region is asked for Gold")
	var id: int = s.offers[-1]["id"]
	_p(a).gold = 3.0
	var gold: float = _p(b).gold
	check(not v.pol.answer(_p(b), id, true) and _p(a).gold == 3.0 and _p(b).gold == gold and s.regions[rn]["owner"] == b,
		"a deal that became impossible changes nothing")
	_p(a).gold = 10.0
	check(v.pol.answer(_p(b), id, true) and _p(b).gold == gold + 8 and s.regions[rn]["owner"] == a \
			and s.v66["regions"][rn]["stage"] == 1, "it is applied whole: the region starts Claimed")
	check(v.war.has_cause(b, a), "the former owner's claim is remembered")
	check(not v.pol.offer(_p(a), {"to": b, "give": [{"t": "nap"}, {"t": "map"}, {"t": "transit"}]}), "two terms a side at most")
	check(v.pol.offer(_p(a), {"to": b, "give": [{"t": "nap"}, {"t": "map"}]}) and v.pol.answer(_p(b), s.offers[-1]["id"], true),
		"a pact and a shared map")
	check(s.treaties.any(func(t): return t["kind"] == "nap") \
			and int(s.v66["agents"].get("%d|%s" % [b, _p(a).capital], -1)) >= s.turn, "both take effect")


## A people within pid's reach.
func _near_people(pid: int) -> String:
	var names: Array = s.v66["free"].keys()
	names.sort()
	for name: String in names:
		if v.pol._near(pid, name):
			return name
	return ""


func _independents() -> void:
	_fresh()
	var a := 0
	var name := _near_people(a)
	check(name != "", "an independent people is within reach")
	var f: Dictionary = s.v66["free"][name]
	var want: String = f["want"]
	_p(a).stock[want] = 20.0
	for i in 3:
		f["gold"] = 20
		var had: float = _p(a).gold
		check(v.pol.offer(_p(a), {"to": name, "give": [{"t": "goods", "good": want, "n": 2}]}) and _p(a).gold > had \
				and f["infl"][a] == i + 1, "filling their want pays and gives Influence %d" % (i + 1))
		if i == 0:
			check(not v.pol.offer(_p(a), {"to": name, "give": [{"t": "goods", "good": want, "n": 2}]}), "once a round")
			check(f["prot"] == -1, "no Protectorate below 3")
		s.turn += 1
	check(f["prot"] == a, "3, and more than anyone, makes a Protectorate")
	v.pol.add_influence(name, 1, 3)
	check(f["prot"] == -1, "a tie at 3 ends it")
	v.pol.add_influence(name, 1, -1)
	check(f["prot"] == a, "leading again restores it")
	var land: Array = v.pol._free_regions(name)
	check(v.pol.may_cross(a, land[0]) and not v.pol.may_cross(1, land[0]), "it lets its protector through, nobody else")
	for rn: String in land:
		s.v66["regions"][rn]["mood"] = 3
	v.pol._free_tick()
	check(s.v66["free"].has(name), "one Content round is not enough")
	v.pol._free_tick()
	check(not s.v66["free"].has(name) and land.all(func(rn): return s.regions[rn]["owner"] == a \
			and s.v66["regions"][rn]["stage"] == 2), "after two it joins as a Secured region")
	_fresh()
	name = _near_people(a)
	f = s.v66["free"][name]
	v.pol.add_influence(name, 1, 2)
	v.war.on_hostile(a, name)
	check(s.wars.has("%d|%s" % [a, name]) and v.pol.trust(a, 1) == -1 and v.war.has_cause(1, a) and not v.war.has_cause(2, a),
		"attacking them makes those with Influence Wary and gives them a cause")
	check(v.war.aims_against(a, name).size() == 1, "and takes the default aim against them")


## A shared map opens what only one inside sees, to the partner alone, until war takes it back.
func _shared_map() -> void:
	_fresh()
	var a := 0
	var b := 1
	var rn: String = _p(b).capital
	check(not v.pol.shares_map(a, b) and not View._inside(s, a, m.rules, rn), "a rival's land is not seen from inside")
	check(v.pol.offer(_p(b), {"to": a, "give": [{"t": "map", "rounds": 2}]}) and v.pol.answer(_p(a), s.offers[-1]["id"], true),
		"a map is shared")
	check(v.pol.shares_map(a, b) and not v.pol.shares_map(b, a) and View._inside(s, a, m.rules, rn),
		"the partner's view opens, one way only")
	s.v66["agents"] = {}
	check(View._inside(s, a, m.rules, rn), "by the treaty itself, so land gained later is seen too")
	v.war.on_hostile(a, b)
	check(not v.pol.shares_map(a, b) and not View._inside(s, a, m.rules, rn), "war closes it")
	_fresh()
	v.pol.offer(_p(b), {"to": a, "give": [{"t": "map", "rounds": 2}]})
	v.pol.answer(_p(a), s.offers[-1]["id"], true)
	s.turn += 2
	check(not v.pol.shares_map(a, b), "and it runs out")


func _orders_from_outside() -> void:
	_fresh()
	var name := _near_people(0)
	var want: String = s.v66["free"][name]["want"]
	var to_name := {"offer": {"to": name, "give": [{"t": "goods", "good": want, "n": 2}], "get": []}}
	var to_seat := {"offer": {"to": 1, "give": [{"t": "nap"}], "get": []}}
	for args: Dictionary in [to_name, to_seat]:
		var shaped := Commands.shaped("offer", args)
		check(not shaped.is_empty() and shaped["ignored"] == 0, "an offer to %s has the shape of an order" % str(args["offer"]["to"]))
	m.start_round()
	m.begin_plan(0)
	m.state.players[0].stock[want] = 5.0
	m.rules.s.players[0].stock[want] = 5.0
	check(Commands.apply(m, 0, to_name.merged({"type": "offer"})) and int(m.state.v66["free"][name]["infl"][0]) == 1,
		"an order to a people by name acts on the real game")
	check(Commands.apply(m, 0, to_seat.merged({"type": "offer"})) and m.state.offers.any(func(o): return o["to"] is int and o["to"] == 1),
		"and an offer to a nation by its seat")
	s.treaties = [{"id": 900, "kind": "guarantee", "a": 0, "b": name, "from": s.turn, "until": s.turn, "data": {}}]
	v.pol.tick()
	check(s.treaties.is_empty(), "a promise to a people runs out without trouble")
	var had: int = s.v66["nations"][0]["marks"].get("felt", {}).get("keys", []).size()
	s.v66["nations"][0]["estates"] = ["Army"]
	m._real_rules.event("battle_won", 0, {"against": 1})
	check(s.v66["nations"][0]["marks"]["felt"]["keys"].has("Army|battle_won"), "a battle won reaches the estates (%d before)" % had)
