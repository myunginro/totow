## V6.6 economy (core/v66/economy.gd) on small hand-made positions, plus the real opening.
##   Godot --headless --path . -s res://tests/test_v66_economy.gd
extends SceneTree

const GOODS := ["Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms"]

var fails := 0
var rules
var s
var e


class StubWar:
	extends RefCounted
	var e
	var units := {}      # pid -> {"grain", "gold", "fuel"}

	func upkeep_units(pid: int) -> Dictionary:
		return units.get(pid, {"grain": 0, "gold": 0, "fuel": 0})


class StubPol:
	extends RefCounted
	var e
	var wanted := {}     # contract id -> units this round (default: its n)
	var got := {}        # contract id -> [sent, used]
	var open := {}       # "guest|rn" -> true

	func deliveries() -> Array:
		return e.s.v66["contracts"].map(func(c): return {"contract": c, "want": int(wanted.get(c["id"], c["n"]))})

	func delivered(c: Dictionary, n: int, used: int) -> void:
		got[c["id"]] = [n, used]

	func may_cross(guest: int, rn: String) -> bool:
		return open.has("%d|%s" % [guest, rn])


class StubDeck:
	extends RefCounted
	var e
	var on := {}         # "pid|policy" -> true

	func policy(pid: int, id: String) -> bool:
		return on.has("%d|%s" % [pid, id])


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func same(got, want, what: String) -> void:
	check(got == want, what if got == want else "%s: got %s, want %s" % [what, got, want])


func _init() -> void:
	load("res://core/content.gd").load_all()
	_opening_numbers()
	_one_person_one_job()
	_plants()
	_full_link()
	_cut_link()
	_depot()
	_hunger_and_mood()
	_growth()
	_migration()
	_contracts()
	_projects_and_orders()
	_balance()
	_forecast()
	_real_opening()
	print("\n%d failure(s)" % fails)
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------------ hand-made positions
func world(seats := 2) -> void:
	if rules != null:
		rules.dispose()
	s = GameState.new()
	s.seats = seats
	s.turn = 1
	s.secret_seed = 7
	for i in seats:
		var p := PlayerState.new(i, ["Kahedriya", "Aurebor", "Qolla", "Haus Rang de Fre"][i], "build")
		p.capital = "P%d Capital" % i
		p.estates = ["Workers", "Clergy", "Army"]
		s.players.append(p)
	rules = Rules.new(s)
	rules.q["edition"] = "v66"
	rules.use_edition()
	e = rules.v66
	e.blank()
	var war := StubWar.new()
	var pol := StubPol.new()
	var deck := StubDeck.new()
	war.e = e
	pol.e = e
	deck.e = e
	e.war = war
	e.pol = pol
	e.deck = deck
	e.cards = null
	e.est = null
	for p: PlayerState in s.players:
		for g: String in GOODS:
			p.stock[g] = 0.0
		p.gold = 10.0
		p.works = 0.0


## A region with one territory per entry of `lands`: [good, level] or [] for bare land.
func region(rn: String, owner: int, people: int, lands: Array, stage := 3, mood := 2) -> void:
	var terr := {}
	for i in maxi(1, lands.size()):
		var tid := "%s#%d" % [rn, i]
		terr[tid] = true
		s.T[tid] = {"h": rn, "adj": {}}
		var land: Array = lands[i] if i < lands.size() else []
		e.s.v66["sites"][tid] = {"good": land[0] if not land.is_empty() else "",
			"level": land[1] if not land.is_empty() else 0, "limit": 3, "slots": 2, "builds": [], "mods": {}}
	s.regions[rn] = {"name": rn, "owner": owner, "npc": "", "terr": terr, "imps": [], "seas": PackedStringArray()}
	s.region_names.append(rn)
	e.s.v66["regions"][rn] = {"stage": stage, "since": 0, "people": people, "mood": mood, "why": [], "prize": "",
		"claims": [], "cut": 0, "hungry": 0, "built": false, "fair": 0, "short": {}, "net": {}, "left": {}, "idle": [],
		"mut": 0, "mods": {}}


func link(a: String, b: String, kind := "road") -> String:
	var key := a + "|" + b if a < b else b + "|" + a
	e.s.v66["links"][key] = {"a": key.get_slice("|", 0), "b": key.get_slice("|", 1), "kind": kind, "river": false,
		"bonus": 0, "cut": 0, "used": 0, "cap": 0, "goods": {}, "foreign": 0}
	return key


func build(rn: String, id: String, at := 0, level := 1) -> Dictionary:
	var b := {"id": id, "level": level, "state": "ok", "why": "", "ran": 0}
	e.s.v66["sites"]["%s#%d" % [rn, at]]["builds"].append(b)
	return b


func r(rn: String) -> Dictionary:
	return e.s.v66["regions"][rn]


func stock(pid: int, good: String, n := -1) -> int:
	if n >= 0:
		s.players[pid].stock[good] = float(n)
	return int(s.players[pid].stock.get(good, 0))


func report(pid := 0) -> Dictionary:
	return e.s.v66["nations"][pid]["report"]


func balanced(pid: int, what: String) -> bool:
	var ok := true
	for good: String in report(pid)["goods"]:
		var x: Dictionary = report(pid)["goods"][good]
		var into: int = x["before"] + x["made"] + x["bought"] + x["captured"]
		var away: int = x["after"] + x["used"] + x["sold"] + x["lost"] + x["kept"]
		if into != away or x["after"] < 0 or x["after"] != stock(pid, good):
			print("     %s: pid %d %s %s" % [what, pid, good, x])
			ok = false
	return ok


## A §16 nation: three Integrated home regions joined by roads, 12 people, six of them at its deposits.
func nation(pid: int, deposits: Dictionary) -> void:
	var lands: Array = []
	for good: String in deposits:
		lands.append([good, deposits[good]])
	region("P%d Capital" % pid, pid, 4, [lands[0], []])
	region("P%d B" % pid, pid, 4, [lands[1], []])
	region("P%d C" % pid, pid, 4, [lands[2], []])
	link("P%d Capital" % pid, "P%d B" % pid)
	link("P%d Capital" % pid, "P%d C" % pid)
	var start: Dictionary = load("res://core/v66/data.gd").table("nations")["start"]
	for good: String in start["stock"]:
		stock(pid, good, int(start["stock"][good]))


# ------------------------------------------------------------------ the tests
func _opening_numbers() -> void:
	print("\n-- the first Upkeep of section 16")
	var profiles: Dictionary = load("res://core/v66/data.gd").table("nations")["profiles"]
	var grain := {"Kahedriya": 6, "Aurebor": 4, "Qolla": 2, "Haus Rang de Fre": 4}
	for name_: String in grain:
		world(1)
		nation(0, profiles[name_]["deposits"])
		e.war.units[0] = {"grain": 1.0, "gold": 0, "fuel": 0}      # two ready Infantry
		var deposits: Dictionary = profiles[name_]["deposits"]
		var works := 0
		var workers := 0
		for rn: String in ["P0 Capital", "P0 B", "P0 C"]:
			var j: Dictionary = e.eco.jobs(rn)
			works += j["works"]
			workers += j["deposits"]
		e.eco.run()
		same([workers, works, int(s.players[0].works)], [6, 6, 6], "%s: 6 at deposits, 6 giving Works" % name_)
		same(report()["goods"]["Grain"]["made"], grain[name_], "%s makes %d Grain" % [name_, grain[name_]])
		same(report()["food"]["need"], 4, "%s: food costs 4 with two ready units" % name_)
		same(report()["food"]["met"], 4, "%s is fed" % name_)
		for good: String in deposits:
			if good != "Grain":
				same(report()["goods"][good]["made"], 2 * int(deposits[good]), "%s makes %d %s" % [name_, 2 * deposits[good], good])
		same(int(s.players[0].gold), 10 + 3, "%s: 3 Gold of tax" % name_)
		check(balanced(0, name_), "%s: the goods balance" % name_)
	# Qolla's stores last two rounds without help
	world(1)
	nation(0, profiles["Qolla"]["deposits"])
	e.war.units[0] = {"grain": 1.0, "gold": 0, "fuel": 0}
	var short: Array = []
	for turn in 3:
		s.turn = turn + 1
		e.eco.run()
		short.append(report()["food"]["need"] - report()["food"]["met"])
	same(short, [0, 0, 2], "Qolla is fed for two rounds and short in the third")


func _one_person_one_job() -> void:
	print("\n-- one person one job")
	world(1)
	region("P0 Capital", 0, 5, [["Grain", 2], ["Materiel", 2], []])
	build("P0 Capital", "machine", 2)
	var j: Dictionary = e.eco.jobs("P0 Capital")
	same([j["deposits"], j["plants"], j["free"], j["works"]], [4, 1, 0, 0], "five people, five jobs")
	r("P0 Capital")["people"] = 7
	j = e.eco.jobs("P0 Capital")
	same([j["deposits"], j["plants"], j["free"], j["works"]], [4, 1, 2, 2], "the rest give Works")
	r("P0 Capital")["mood"] = 4
	same(e.eco.jobs("P0 Capital")["works"], 4, "Eager adds 2 Works")
	r("P0 Capital")["mood"] = 1
	same(e.eco.out("P0 Capital"), {"Grain": 3, "Materiel": 3, "Machines": 1}, "Sullen: each deposit and building gives 1 less")
	r("P0 Capital")["mood"] = 0
	same([e.eco.out("P0 Capital"), e.eco.jobs("P0 Capital")["works"]], [{}, 0], "Mutinous: nothing works")
	r("P0 Capital")["mood"] = 2
	r("P0 Capital")["stage"] = 1
	same(e.eco.out("P0 Capital"), {"Grain": 2, "Materiel": 2}, "Claimed: 1 a level and no plants")


func _plants() -> void:
	print("\n-- plants")
	world(1)
	region("P0 Capital", 0, 6, [["Fuel", 1], [], []])
	var power := build("P0 Capital", "power", 1)
	stock(0, "Grain", 2)
	e.eco.run()
	same([power["ran"], power["state"], int(s.players[0].works)], [1, "ok", 4 + 4], "one Power House batch: 1 Fuel, 4 Works")
	same([report()["goods"]["Fuel"]["made"], report()["goods"]["Fuel"]["used"], stock(0, "Fuel")], [2, 1, 1], "its Fuel is used")
	power["level"] = 2
	stock(0, "Grain", 2)
	r("P0 Capital")["people"] = 6
	e.eco.run()
	same(power["ran"], 2, "level II runs two batches")
	# no fuel
	world(1)
	region("P0 Capital", 0, 3, [["Materiel", 1], []])
	var arsenal := build("P0 Capital", "arsenal", 1)
	stock(0, "Grain", 2)
	e.eco.run()
	same([arsenal["ran"], arsenal["state"], arsenal["why"]], [0, "idle", "no Fuel"], "idle: no Fuel")
	same([stock(0, "Materiel"), report()["goods"]["Materiel"]["used"]], [2, 0], "an idle plant takes no Ore")
	same(r("P0 Capital")["idle"], [["P0 Capital#1", "arsenal", "no Fuel"]], "the region lists it")
	stock(0, "Fuel", 2)
	stock(0, "Grain", 2)
	e.eco.run()
	same([arsenal["ran"], stock(0, "Arms"), stock(0, "Fuel")], [1, 2, 1], "with Fuel it makes 2 Arms")
	# no worker
	world(1)
	region("P0 Capital", 0, 1, [["Fuel", 1], []])
	power = build("P0 Capital", "power", 1)
	e.eco.run()
	same(power["why"], "no worker", "idle: no worker")
	# stopped
	world(1)
	region("P0 Capital", 0, 4, [["Fuel", 1], []])
	power = build("P0 Capital", "power", 1)
	e.s.v66["sites"]["P0 Capital#1"]["mods"]["stopped"] = 1
	e.eco.run()
	same(power["why"], "stopped", "idle: stopped")
	s.turn = 2
	e.eco.run()
	same(power["ran"], 1, "and running the round after")
	# cut off
	world(1)
	region("P0 Capital", 0, 2, [["Fuel", 1]])
	region("P0 B", 0, 2, [[]])
	var key := link("P0 Capital", "P0 B")
	power = build("P0 B", "power", 0)
	e.s.v66["links"][key]["cut"] = 1
	stock(0, "Fuel", 5)
	e.eco.run()
	same(power["why"], "cut off", "idle: cut off")
	# Second Shift, Combine, Fuel-saving Engines, Charcoal
	world(1)
	region("P0 Capital", 0, 6, [[], []])
	var one := build("P0 Capital", "machine", 0)
	var two := build("P0 Capital", "machine", 1)
	r("P0 Capital")["mods"] = {"combine": "machine", "saving": 1}
	stock(0, "Fuel", 1)
	stock(0, "Materiel", 2)
	stock(0, "Grain", 2)
	e.eco.run()
	same([one["ran"], two["ran"], stock(0, "Machines"), stock(0, "Fuel")], [1, 1, 6, 0], "saving: 1 Fuel runs two plants; combine: +1 each")
	stock(0, "Fuel", 4)
	stock(0, "Materiel", 4)
	stock(0, "Grain", 2)
	e.s.v66["sites"]["P0 Capital#0"]["mods"]["shift"] = 1
	e.eco.run()
	same([one["ran"], two["ran"]], [2, 1], "Second Shift is one extra batch")
	check(not e.s.v66["sites"]["P0 Capital#0"]["mods"].has("shift"), "and only for one Upkeep")
	world(1)
	region("P0 Capital", 0, 3, [[], []])
	s.TT["P0 Capital#0"] = "forest"
	power = build("P0 Capital", "power", 1)
	r("P0 Capital")["mods"]["charcoal"] = 1
	e.eco.run()
	same([power["ran"], report()["goods"]["Fuel"]["made"]], [1, 1], "a forest feeds the plant with charcoal")


func _full_link() -> void:
	print("\n-- a full link")
	world(1)
	region("P0 Capital", 0, 0, [[]])
	region("P0 B", 0, 3, [["Fuel", 3]])
	var key := link("P0 Capital", "P0 B", "track")
	stock(0, "Grain", 1)
	e.eco.run()
	# 1 Grain travels out to B, so the track's 2 has room for only 1 of B's 6 Fuel
	same([stock(0, "Fuel"), r("P0 B")["left"].get("Fuel", 0)], [1, 5], "both directions count against the same 2")
	same([e.s.v66["links"][key]["used"], e.eco.cap(key)], [2, 2], "the link is full")
	check(balanced(0, "full link"), "what did not fit is in the books")
	r("P0 B")["people"] = 0
	r("P0 B")["mods"] = {}
	world(1)
	region("P0 Capital", 0, 0, [[]])
	region("P0 B", 0, 3, [["Grain", 3]])
	key = link("P0 Capital", "P0 B", "track")
	e.eco.run()
	same([stock(0, "Grain") + report()["goods"]["Grain"]["used"] - 1, r("P0 B")["left"].get("Grain", 0)], [2, 3],
		"6 made, 1 eaten at home, 2 carried, exactly the overflow of 3 lost")
	e.s.v66["links"][key]["kind"] = "rail"
	same(e.eco.cap(key), 8, "rail moves 8")
	# food before plants
	world(1)
	region("P0 Capital", 0, 0, [[]])
	region("P0 B", 0, 6, [[], []])
	key = link("P0 Capital", "P0 B", "track")
	var power := build("P0 B", "power", 0)
	stock(0, "Grain", 2)
	stock(0, "Fuel", 2)
	e.eco.run()
	same([report()["food"]["met"], power["ran"], power["why"]], [2, 0, "link full"], "food takes the link before the plant")
	# granary keeps what does not fit
	world(1)
	region("P0 Capital", 0, 0, [[]])
	region("P0 B", 0, 3, [["Grain", 3]])
	build("P0 B", "granary", 0)
	e.eco.run()
	same([r("P0 B")["mods"]["stock"], report()["goods"]["Grain"]["kept"]], [4, 4], "a Granary holds 4")
	check(balanced(0, "granary"), "and the books say so")


func _cut_link() -> void:
	print("\n-- a cut link")
	world(1)
	region("P0 Capital", 0, 4, [["Grain", 2]])
	region("P0 B", 0, 4, [["Fuel", 1]])
	var key := link("P0 Capital", "P0 B")
	e.s.v66["links"][key]["cut"] = 1
	stock(0, "Grain", 4)
	check(not e.eco.reach(0).has("P0 B"), "B is not joined to the store")
	same(e.eco.path("P0 Capital", "P0 B", 0), [], "no path")
	e.eco.run()
	same([r("P0 B")["short"].get("Grain", 0), r("P0 B")["cut"], r("P0 B")["left"].get("Fuel", 0)], [1, 1, 2],
		"it goes hungry beside a full store and loses its surplus")
	same(r("P0 B")["mood"], 1, "and its mood falls")
	s.turn = 2
	same(e.eco.path("P0 Capital", "P0 B", 0), [key], "open again the round after")
	e.eco.run()
	same([r("P0 B")["short"], r("P0 B")["cut"]], [{}, 0], "fed again")


func _depot() -> void:
	print("\n-- a Depot")
	for depot in [false, true]:
		world(1)
		region("P0 Capital", 0, 0, [[]])
		region("P0 B", 0, 0, [[]])
		region("P0 C", 0, 3, [["Materiel", 3]])
		link("P0 Capital", "P0 B", "track")
		link("P0 B", "P0 C", "road")
		if depot:
			build("P0 B", "depot")
		e.eco.run()
		same(stock(0, "Materiel"), 4 if depot else 2, "Ore reaching the store %s a Depot" % ("with" if depot else "without"))


func _hunger_and_mood() -> void:
	print("\n-- hunger and mood")
	world(1)
	region("P0 Capital", 0, 8, [[]], 3, 4)
	region("P0 B", 0, 20, [[]], 3, 4)
	link("P0 Capital", "P0 B")
	e.eco.run()
	same([r("P0 Capital")["mood"], r("P0 B")["mood"]], [3, 3], "one step down however many causes")
	check(r("P0 B")["why"].size() >= 2, "every cause listed: %s" % [r("P0 B")["why"]])
	same(r("P0 B")["hungry"], 1, "rounds hungry are counted")
	world(1)
	region("P0 Capital", 0, 0, [[]], 3, 0)
	region("P0 B", 0, 0, [[]], 3, 4)
	link("P0 Capital", "P0 B")
	e.eco.run()
	same([r("P0 Capital")["mood"], r("P0 B")["mood"]], [1, 3], "with no cause it drifts toward Steady")
	world(1)
	region("P0 Capital", 0, 4, [["Grain", 1]], 3, 4)
	e.deck.on["0|central_control"] = true
	e.eco.run()
	same(r("P0 Capital")["mood"], 3, "Central Control caps at Content")
	world(1)
	region("P0 Capital", 0, 4, [[], []], 3, 3)
	build("P0 Capital", "granary")
	for turn in 3:
		s.turn = turn + 1
		e.eco.run()
	same(r("P0 Capital")["mood"], 1, "a Granary spares the first two hungry rounds (drifting meanwhile)")
	# a town wants its Luxury
	world(1)
	region("P0 Capital", 0, 6, [["Grain", 1], [], []])
	stock(0, "Grain", 1)
	stock(0, "Luxuries", 1)
	e.eco.run()
	same([r("P0 Capital")["mood"], stock(0, "Luxuries")], [3, 0], "a supplied town is content")


func _growth() -> void:
	print("\n-- growth")
	world(1)
	region("P0 Capital", 0, 2, [["Grain", 3], [], []])
	region("P0 B", 0, 2, [["Materiel", 2], [], []])
	link("P0 Capital", "P0 B")
	stock(0, "Grain", 20)
	e.eco.run()
	same(report()["grow"].size(), 2, "at most 2 a round")
	same(r("P0 Capital")["people"] + r("P0 B")["people"], 6, "they are there")
	check(balanced(0, "growth"), "their Grain is in the books")
	check(e.eco.set_favour(s.players[0], "P0 B"), "favour B")
	var before: int = r("P0 B")["people"]
	e.eco.run()
	same(report()["grow"], ["P0 B", "P0 B"] if before <= 4 else report()["grow"], "new people go to the favoured region")
	world(1)
	region("P0 Capital", 0, 2, [["Grain", 1]])
	stock(0, "Grain", 20)
	e.eco.run()
	same(r("P0 Capital")["people"], 2, "no room, no growth")


func _migration() -> void:
	print("\n-- migration")
	world(2)
	region("P0 Capital", 0, 4, [["Grain", 2], [], []])
	region("P0 B", 0, 4, [["Materiel", 1], [], []], 3, 1)
	region("P1 Capital", 1, 3, [["Grain", 3], [], []], 3, 3)
	link("P0 Capital", "P0 B")
	link("P0 B", "P1 Capital")
	e.war.units = {}
	r("P0 B")["mods"] = {}
	s.wars = {}
	e.pol.open["0|P1 Capital"] = true
	e.deck.on["1|open_settlement"] = true
	r("P0 B")["mood"] = 0
	e.eco.run()
	same(report(0)["move"], [["P0 B", "P1 Capital"]], "one leaves the Sullen region for the open neighbour")
	same([r("P0 B")["people"], r("P1 Capital")["people"] >= 4, report(1)["arrived_foreign"]], [3, true, 1], "and arrives")
	world(2)
	region("P0 Capital", 0, 4, [["Grain", 2], [], []])
	region("P0 B", 0, 4, [["Materiel", 1], [], []], 3, 0)
	region("P1 Capital", 1, 3, [["Grain", 3], [], []], 3, 3)
	link("P0 B", "P1 Capital")
	link("P0 Capital", "P0 B")
	e.eco.run()
	same(report(0)["move"], [["P0 B", "P0 Capital"]], "a closed border keeps them at home")


func _contract(id: int, from: int, to: int, good: String, n: int) -> void:
	e.s.v66["contracts"].append({"id": id, "from": from, "to": to, "good": good, "n": n, "price": 1, "until": 9,
		"extra": 0, "sent": 0, "used": 0, "notice": false})


func _pair(kind := "road") -> String:
	world(2)
	region("P0 Capital", 0, 4, [["Grain", 3]])
	region("P1 Capital", 1, 4, [["Fuel", 2]])
	return link("P0 Capital", "P1 Capital", kind)


func _contracts() -> void:
	print("\n-- contracts")
	var key := _pair()
	_contract(1, 0, 1, "Grain", 2)
	_contract(2, 1, 0, "Fuel", 1)
	e.eco.run()
	same([e.pol.got[1], report(1)["food"]["met"]], [[2, 1], 1], "bought Grain feeds; the rest is stored, unused")
	same(e.s.v66["links"][key]["used"], 3, "contracts share the link")
	check(balanced(0, "seller") and balanced(1, "buyer"), "both books balance")
	e.pol.wanted = {1: 0, 2: 0}
	e.eco.run()
	same(e.pol.got[1], [0, 1], "stored bought Grain counts when eaten")
	# circular trade
	_pair()
	stock(0, "Fuel", 4)
	stock(1, "Fuel", 4)
	build("P0 Capital", "power")
	r("P0 Capital")["people"] = 8
	_contract(1, 0, 1, "Fuel", 2)
	_contract(2, 1, 0, "Fuel", 2)
	e.eco.run()
	same([e.pol.got[1][1], e.pol.got[2][1]], [0, 0], "goods sent in a circle earn nothing")
	# link capacity and Domestic First
	_pair("track")
	_contract(1, 0, 1, "Grain", 4)
	stock(0, "Grain", 10)
	e.eco.run()
	same(e.pol.got[1][0], 2, "a track carries 2 of the 4")
	_pair()
	_contract(1, 0, 1, "Grain", 4)
	r("P0 Capital")["people"] = 16
	e.war.units[0] = {"grain": 0, "gold": 0, "fuel": 3}
	stock(0, "Fuel", 3)
	e.eco.run()
	same(e.pol.got[1][0], 2, "a seller eats first: 6 made, 4 eaten, 2 sent")
	check(balanced(0, "short seller") and balanced(1, "buyer"), "both books balance")
	# transit
	world(3)
	region("P0 Capital", 0, 0, [["Grain", 3]])
	region("P2 Capital", 2, 0, [[]])
	region("P1 Capital", 1, 8, [[]])
	r("P0 Capital")["people"] = 3
	link("P0 Capital", "P2 Capital")
	var far := link("P2 Capital", "P1 Capital")
	_contract(1, 0, 1, "Grain", 2)
	e.eco.run()
	same(e.pol.got[1][0], 0, "no transit, no delivery")
	e.pol.open["1|P2 Capital"] = true
	e.eco.run()
	same([e.pol.got[1][0], e.s.v66["links"][far]["foreign"], report(2)["gold"]["transit"]], [2, 2, 1],
		"across a third nation: it earns 1 Gold for 2")
	s.occ["P2 Capital#0"] = 1
	e.eco.run()
	same(e.pol.got[1][0], 0, "an overrun region blocks the road")
	# requisition
	world(2)
	region("P0 Capital", 0, 4, [["Materiel", 2], ["Grain", 1]])
	s.occ["P0 Capital#0"] = 1
	region("P1 Capital", 1, 0, [[]])
	e.s.v66["occupy"]["P0 Capital"] = "requisition"
	e.eco.run()
	same([stock(1, "Materiel"), report(1)["goods"]["Materiel"]["captured"], stock(0, "Materiel")], [2, 2, 0],
		"the occupier takes half of 4")
	check(balanced(1, "occupier"), "captured goods are in the books")


func _projects_and_orders() -> void:
	print("\n-- projects and orders")
	world(1)
	region("P0 Capital", 0, 6, [["Grain", 2]])
	var p: PlayerState = s.players[0]
	check(e.eco.project(p, {"card": "C:Raise a Plant", "what": "power", "left": 6, "program": true}), "a first Program")
	check(e.eco.project(p, {"card": "C:Deep Seam", "what": "seam", "left": 5, "program": true}), "a second")
	check(not e.eco.project(p, {"card": "C:x", "what": "x", "left": 1, "program": true}), "no third")
	var second: int = e.s.v66["projects"][1]["id"]
	check(e.eco.project_first(p, second), "the second goes first")
	p.works = 7.0
	e.eco.run()
	same(e.s.v66["projects"].map(func(x): return [x["what"], x["left"]]), [["power", 4]],
		"leftover Works finish one and start the other")
	same([int(p.works), report()["works"]["made"]], [4, 4], "then the new Works arrive")
	p.works = 9.0
	e.eco.run()
	same([e.s.v66["projects"].size(), report()["works"]["lost"]], [0, 5], "unspent Works are lost")
	check(e.eco.set_supply(p, ["plants", "rail", "armies"]) and not e.eco.set_supply(p, ["plants"]), "supply order")
	check(not e.eco.set_favour(p, "nowhere"), "favour one's own region only")
	check(not e.eco.exchange(p, "Grain", "Fuel"), "no Exchange without the card")
	e.s.v66["nations"][0]["mods"]["exchange"] = 1
	stock(0, "Grain", 5)
	check(e.eco.exchange(p, "Grain", "Fuel") and stock(0, "Grain") == 3 and stock(0, "Fuel") == 1, "2 for 1")
	check(not e.eco.exchange(p, "Grain", "Fuel"), "once a round")
	p.gold = 3.0
	check(not e.eco.pay(p, {"gold": 4}) and e.eco.pay(p, {"gold": 2, "Grain": 1}) and p.gold == 1.0, "paying")
	e.s.v66["nations"][0]["loans"] = [[2, 2]]
	p.gold = 10.0
	e.eco.run()
	same([report()["gold"]["loans"], e.s.v66["nations"][0]["loans"]], [2, [[1, 2]]], "War Bonds are repaid")


func _random_world(rng: RandomNumberGenerator) -> void:
	world(3)
	var goods := ["Grain", "Materiel", "Fuel", "Luxuries"]
	for pid in 3:
		for name_: String in ["Capital", "B", "C"]:
			var lands: Array = []
			for i in 3:
				lands.append([goods[rng.randi_range(0, 3)], rng.randi_range(1, 3)] if rng.randf() < 0.7 else [])
			region("P%d %s" % [pid, name_], pid, rng.randi_range(1, 9), lands, rng.randi_range(1, 3), rng.randi_range(1, 4))
		link("P%d Capital" % pid, "P%d B" % pid, ["track", "road", "rail"][rng.randi_range(0, 2)])
		link("P%d B" % pid, "P%d C" % pid, ["track", "road", "rail"][rng.randi_range(0, 2)])
		for good: String in GOODS:
			stock(pid, good, rng.randi_range(0, 6))
		e.war.units[pid] = {"grain": rng.randi_range(0, 4) * 0.5, "gold": 1, "fuel": rng.randi_range(0, 2)}
		for i in 4:
			var rn: String = "P%d %s" % [pid, ["Capital", "B", "C"][rng.randi_range(0, 2)]]
			build(rn, ["power", "machine", "arsenal", "granary", "depot", "market"][rng.randi_range(0, 5)],
				rng.randi_range(0, 2), rng.randi_range(1, 2))
	link("P0 C", "P1 Capital", "road")
	link("P1 C", "P2 Capital", "track")
	link("P2 C", "P0 Capital", "road")
	for i in 6:
		var from := rng.randi_range(0, 2)
		_contract(i, from, (from + 1 + rng.randi_range(0, 1)) % 3, goods[rng.randi_range(0, 3)], rng.randi_range(1, 4))
	for pid in 3:
		for other in 3:
			if rng.randf() < 0.5:
				for name_: String in ["Capital", "B", "C"]:
					e.pol.open["%d|P%d %s" % [pid, other, name_]] = true


func _balance() -> void:
	print("\n-- the balance over six rounds of random orders")
	for game in 8:
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + game
		_random_world(rng)
		var ok := true
		var full := true
		var moved := 0
		for turn in 6:
			s.turn = turn + 1
			for p: PlayerState in s.players:
				var rn: String = "P%d %s" % [p.pid, ["Capital", "B", "C"][rng.randi_range(0, 2)]]
				e.eco.set_favour(p, rn)
				var order: Array = [["armies", "rail", "plants"], ["plants", "armies", "rail"], ["rail", "plants", "armies"]][rng.randi_range(0, 2)]
				e.eco.set_supply(p, order)
				if rng.randf() < 0.4:
					e.eco.project(p, {"card": "C:x", "what": "x", "left": rng.randi_range(1, 9), "program": false})
				if rng.randf() < 0.3:
					e.s.v66["sites"]["%s#0" % rn]["mods"]["shift"] = 1
				if rng.randf() < 0.3:
					e.deck.on["%d|domestic_first" % p.pid] = true
			for key: String in e.s.v66["links"]:
				if rng.randf() < 0.1:
					e.s.v66["links"][key]["cut"] = s.turn
			if rng.randf() < 0.4:
				var pid := rng.randi_range(0, 2)
				s.occ["P%d C#%d" % [pid, rng.randi_range(0, 2)]] = (pid + 1) % 3
				e.s.v66["occupy"]["P%d C" % pid] = "requisition"
			e.eco.run()
			for p: PlayerState in s.players:
				ok = balanced(p.pid, "game %d round %d" % [game, s.turn]) and ok
				moved += report(p.pid)["goods"].values().reduce(func(a, x): return a + x["bought"], 0)
			for key: String in e.s.v66["links"]:
				full = full and e.s.v66["links"][key]["used"] <= e.eco.cap(key)
		check(ok, "game %d balances (%d goods traded)" % [game, moved])
		check(full, "game %d: no link over its limit" % game)


func _snapshot() -> String:
	var players: Array = s.players.map(func(p): return [p.stock, p.gold, p.works])
	return var_to_str([e.s.v66, players, s.next_id, s.occ, s.epoch])


func _forecast() -> void:
	print("\n-- the forecast")
	# the clone is a real engine: no stubs, so the position uses nothing that only they would give
	for game in 4:
		var rng := RandomNumberGenerator.new()
		rng.seed = 500 + game
		_random_world(rng)
		e.war = null
		e.pol = null
		e.deck = null
		e.s.v66["contracts"] = []
		e.eco.run()
		s.turn = 2
		e.eco.project(s.players[0], {"card": "", "what": "x", "left": 3})
		var before := _snapshot()
		var f: Array = [0, 1, 2].map(func(pid): return e.eco.forecast(pid))
		check(before == _snapshot(), "game %d: the real state is untouched" % game)
		e.eco.run()
		var right := true
		for pid in 3:
			var made: Dictionary = report(pid)
			for good: String in GOODS:
				right = right and f[pid]["goods"][good]["after"] == stock(pid, good) \
						and f[pid]["goods"][good]["make"] == made["goods"][good]["made"]
			right = right and f[pid]["works"] == int(s.players[pid].works) and f[pid]["grow"] == made["grow"] \
					and f[pid]["move"] == made["move"] and f[pid]["stops"] == made["stops"]
		check(right, "game %d: the next Upkeep is what was forecast" % game)


func _real_opening() -> void:
	print("\n-- the real opening")
	if rules != null:
		rules.dispose()
		rules = null
	var m = load("res://core/match.gd").create(4, 5000, [0, 1, 2, 3], {}, {"edition": "v66"})
	rules = m.rules
	s = m.state
	e = rules.v66
	check(e != null and e.eco != null, "a V6.6 game has the economy")
	var want := {"Kahedriya": 6, "Aurebor": 4, "Qolla": 2, "Haus Rang de Fre": 4}
	var before := _snapshot()
	var f: Array = [0, 1, 2, 3].map(func(pid): return e.eco.forecast(pid))
	check(before == _snapshot(), "forecasting leaves the game untouched")
	e.eco.run()
	for p: PlayerState in s.players:
		var made: Dictionary = report(p.pid)
		same(made["goods"]["Grain"]["made"], want[p.civ], "%s makes %d Grain" % [p.civ, want[p.civ]])
		same(made["works"]["made"], 6, "%s: 6 Works" % p.civ)
		same(made["food"]["need"] - made["food"]["met"], 0, "%s is fed" % p.civ)
		check(balanced(p.pid, p.civ), "%s balances" % p.civ)
		check(f[p.pid]["goods"]["Grain"]["after"] == stock(p.pid, "Grain"), "%s: forecast as it happens" % p.civ)
	# six whole Upkeeps with every part in: nothing planned, so the forecast still has to hold
	var right := true
	var kept_books := true
	for turn in 6:
		s.turn += 1
		var next: Array = [0, 1, 2, 3].map(func(pid): return e.eco.forecast(pid))
		e.upkeep()
		for p: PlayerState in s.players:
			for good: String in GOODS:
				right = right and next[p.pid]["goods"][good]["after"] == stock(p.pid, good)
			right = right and next[p.pid]["works"] == int(p.works) and next[p.pid]["grow"] == report(p.pid)["grow"]
			kept_books = balanced(p.pid, "round %d" % s.turn) and kept_books
	check(kept_books, "six whole Upkeeps balance")
	check(right, "and each was forecast")
