## V6.6 standing: the measures, the two-Upkeep mean, the ten turning points, rising and the ending, on a small
## hand-made position (a stand-in engine, so that only core/v66/standing.gd and estates.gd are tried).
extends SceneTree

const CIVS := ["Kahedriya", "Aurebor", "Qolla", "Haus Rang de Fre"]

var failed := 0
var checks := 0


class Rules66:
	var s: GameState
	var wars := {}
	func _init(state: GameState) -> void:
		s = state
	func at_war(a: int, b) -> bool:
		return wars.has("%d|%d" % [mini(a, b), maxi(a, b)])
	func owner_of(tid: String) -> int:
		return int(s.regions[s.T[tid]["h"]]["owner"])


class Land:
	var rising := {}
	func stage_need(rn: String) -> Array:
		return [] if rising.has(rn) else ["something"]


class Look:
	var seen := {}
	func know(pid: int, rn: String) -> int:
		return int(seen.get("%d|%s" % [pid, rn], 0))


class Eco:
	var grow := []
	func forecast(_pid: int) -> Dictionary:
		return {"grow": grow}


class Engine66:
	var s: GameState
	var rules
	var land
	var eco
	var look
	var deck
	var cards
	var pol
	var est
	var stand
	func seat_order() -> Array:
		return range(s.players.size())


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
	print("%s %s" % ["ok  " if cond else "FAIL", what])


## Each profile as §16 opens: 3 Integrated regions of 4 people.
func position() -> Engine66:
	var e := Engine66.new()
	var s := GameState.new()
	e.s = s
	s.secret_seed = 7
	s.seats = 4
	s.turn = 0
	e.rules = Rules66.new(s)
	e.land = Land.new()
	e.look = Look.new()
	e.eco = Eco.new()
	s.v66 = {"regions": {}, "sites": {}, "links": {}, "nations": [], "projects": [], "contracts": [], "free": {},
		"aims": [], "depend": {}}
	for pid in 4:
		s.players.append(PlayerState.new(pid, CIVS[pid], "build"))
		s.v66["nations"].append({"profile": CIVS[pid], "estates": [], "stance": {}, "petition": {}, "ignored": {},
			"legacy": {}, "legacy_private": [], "marks": {}, "history": [], "leads": [], "report": {}, "mods": {}})
		for i in 3:
			region(e, "r%d%d" % [pid, i], pid, 3, 4)
	e.stand = load("res://core/v66/standing.gd").new(e)
	e.stand.setup()
	return e


func region(e: Engine66, rn: String, owner: int, stage: int, people: int) -> Dictionary:
	var tid := rn + "t"
	e.s.regions[rn] = {"owner": owner, "npc": "", "terr": {tid: true, tid + "2": true}}
	if not e.s.region_names.has(rn):
		e.s.region_names.append(rn)
	for t in [tid, tid + "2"]:
		e.s.T[t] = {"h": rn}
		e.s.v66["sites"][t] = {"good": "", "level": 0, "limit": 0, "builds": []}
	e.s.v66["regions"][rn] = {"stage": stage, "people": people, "mood": 2, "hungry": 0, "cut": 0, "prize": ""}
	return e.s.v66["regions"][rn]


func close(e: Engine66) -> void:
	e.s.turn += 1
	e.stand.close()


func done(e: Engine66, id: String, pid := 0) -> bool:
	return e.s.v66["nations"][pid]["legacy"].has(id)


## Give pid both private turning points under test.
func deal(e: Engine66, ids: Array, pid := 0) -> void:
	e.s.v66["nations"][pid]["legacy_private"] = ids


func _init() -> void:
	load("res://core/content.gd").load_all()
	opening()
	points()
	mean_and_losses()
	turning_points()
	private_points()
	rising()
	ending()
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


func opening() -> void:
	var e := position()
	for pid in 4:
		var m: Array = e.stand.metrics(pid)
		ok(m == [0, 12, 0.0, 9], "%s opens at [0, 12, 0, 9]" % CIVS[pid])
		ok(e.stand.score(pid).values().all(func(v): return v == 0), "%s scores 0 before the first Upkeep" % CIVS[pid])
	close(e)
	for pid in 4:
		ok(e.s.players[pid].vp == 0, "%s scores 0 after an Upkeep with nothing changed" % CIVS[pid])
	ok(e.s.v66["nations"][0]["legacy_private"].size() == 2, "two private turning points are dealt")


func points() -> void:
	var e := position()
	for row in [["Industry", 0, 6], ["Prosperity", 12, 20], ["Commerce", 0, 8], ["Dominion", 9, 18]]:
		var m: String = row[0]
		var open: float = row[1]
		var goal: float = row[2]
		var g := goal - open
		ok(e.stand.points(m, goal) == 20, "%s: 20 at the goal" % m)
		ok(e.stand.points(m, open + g / 2) == 10, "%s: 10 halfway" % m)
		ok(e.stand.points(m, open - 3) == 0, "%s: 0 below the opening" % m)
		ok(e.stand.points(m, open + g * 1.25) == 23 or e.stand.points(m, open + g * 1.25) == 22, "%s: about 22.5 at 1.25 times" % m)
		ok(e.stand.points(m, open + g * 1.5) == 25, "%s: 25 at one and a half times" % m)
		ok(e.stand.points(m, open + g * 4) == 25, "%s: never above 25" % m)


func mean_and_losses() -> void:
	var e := position()
	var plant := {"id": "power", "level": 2, "ran": 2}
	e.s.v66["sites"]["r00t"]["builds"] = [plant, {"id": "arsenal", "level": 1, "ran": 2}, {"id": "housing", "level": 1, "ran": 0}]
	ok(e.stand.metrics(0)[0] == 3, "Industry counts plant levels that ran, not a second shift")
	close(e)
	ok(e.stand.score(0)["Industry"] == 10, "3 plant levels are half way")
	plant["ran"] = 0
	close(e)
	ok(e.stand.score(0)["Industry"] == 7, "mean of 3 and 1 levels")
	close(e)
	ok(e.stand.score(0)["Industry"] == 3, "only the last two Upkeeps count")

	var r: Dictionary = e.s.v66["regions"]["r00"]
	r["cut"] = 1
	ok(e.stand.metrics(0)[3] == 8, "a cut-off region counts one stage lower")
	r["cut"] = 0
	r["prize"] = "a strait"
	ok(e.stand.metrics(0)[3] == 11, "a Prize adds 2")
	e.s.occ["r00t"] = 1
	ok(e.stand.metrics(0)[3] == 11, "one occupied territory does not take the region off")
	e.s.occ["r00t2"] = 1
	ok(e.stand.metrics(0)[3] == 6 and e.stand.metrics(0)[1] == 8, "an occupied region counts for nobody")
	ok(e.stand.metrics(1)[3] == 9, "and not for the occupier")
	e.s.occ.clear()
	r["mood"] = 1
	ok(e.stand.metrics(0)[1] == 8, "Sullen people do not count")
	r["mood"] = 2
	r["hungry"] = 1
	ok(e.stand.metrics(0)[1] == 8, "hungry people do not count")
	e.s.v66["free"]["Vale"] = {"prot": 0}
	ok(e.stand.metrics(0)[3] == 12, "a Protectorate counts as one Claimed region")

	e.s.v66["contracts"] = [{"from": 1, "to": 0, "good": "Fuel", "used": 3, "n": 3, "until": 9},
		{"from": 0, "to": 1, "good": "Fuel", "used": 2, "n": 2, "until": 9},
		{"from": 0, "to": 2, "good": "Grain", "used": 2, "n": 2, "until": 9}]
	ok(e.stand.metrics(0)[2] == 3.0, "Commerce nets each good between two nations")
	e.s.v66["nations"][0]["report"] = {"crossed": 4}
	ok(e.stand.metrics(0)[2] == 5.0, "and adds half of foreign goods crossing")


func turning_points() -> void:
	# The Settlement
	var e := position()
	e.s.v66["aims"] = [{"by": 0, "on": 1, "aim": "annex", "at": "r10", "done": true}]
	close(e)
	close(e)
	ok(not done(e, "settlement"), "Settlement: not after one Upkeep of kept terms")
	close(e)
	ok(done(e, "settlement"), "Settlement: after two")
	ok(e.s.players[0].vp_src["Legacy"] == 5, "a turning point is worth 5")
	e = position()
	e.s.v66["aims"] = [{"by": 0, "on": 1, "aim": "annex", "at": "r10", "done": true}]
	close(e)
	close(e)
	e.rules.wars["0|1"] = true
	close(e)
	ok(not done(e, "settlement"), "Settlement: war again breaks the terms")

	# From the Ashes
	e = position()
	e.s.occ["r00t"] = 1
	close(e)
	ok(not done(e, "ashes"), "Ashes: not while occupied")
	e.s.occ.clear()
	e.s.v66["regions"]["r00"]["stage"] = 2
	close(e)
	ok(not done(e, "ashes"), "Ashes: not while only Secured")
	e.s.v66["regions"]["r00"]["stage"] = 3
	close(e)
	ok(done(e, "ashes"), "Ashes: back to Integrated")
	e = position()
	var r: Dictionary = e.s.v66["regions"]["r00"]
	r["mood"] = 0
	close(e)
	r["mood"] = 2
	close(e)
	ok(not done(e, "ashes"), "Ashes: a mutiny that never cost Integrated does not count")
	r["mood"] = 0
	r["stage"] = 2
	close(e)
	r["mood"] = 2
	close(e)
	r["stage"] = 3
	close(e)
	ok(done(e, "ashes"), "Ashes: from Mutinous back to Integrated")

	# The Great Line
	e = position()
	var links: Dictionary = e.s.v66["links"]
	links["r00|r01"] = {"a": "r00", "b": "r01", "kind": "rail", "used": 3}
	links["r01|r02"] = {"a": "r01", "b": "r02", "kind": "rail", "used": 2}
	close(e)
	ok(not done(e, "line"), "Great Line: 5 goods are one short")
	links["r01|r02"]["used"] = 3
	links["r01|r02"]["kind"] = "road"
	close(e)
	ok(not done(e, "line"), "Great Line: two regions are one short")
	links["r01|r02"]["kind"] = "rail"
	close(e)
	ok(done(e, "line"), "Great Line: three regions, 6 goods")

	# The Indispensable Nation
	e = position()
	e.s.v66["depend"] = {"1|0|Grain": 2, "2|0|Fuel": 1, "1|0|Fuel": 3}
	close(e)
	ok(not done(e, "indispensable"), "Indispensable: one nation for two rounds is not enough")
	e.s.v66["depend"]["2|0|Fuel"] = 2
	close(e)
	ok(done(e, "indispensable"), "Indispensable: two")

	# A New Province
	e = position()
	region(e, "new", 0, 2, 2)
	close(e)
	ok(not done(e, "province"), "Province: a Secured gain is not enough")
	e.s.v66["regions"]["new"]["stage"] = 3
	close(e)
	ok(done(e, "province"), "Province: Integrated")


func private_points() -> void:
	var e := position()
	deal(e, ["lamp", "keeper"])
	e.s.wonders["r00t"] = {"name": "Lamp", "restored": true}
	close(e)
	ok(not done(e, "lamp"), "Lamp: a Wonder already restored by another is not enough")
	e.s.v66["nations"][0]["marks"]["restored"] = ["r00t"]
	close(e)
	ok(done(e, "lamp"), "Lamp: restored by us")
	e.s.T["r01t"]["circle"] = {"name": "C", "sealed": true}
	e.s.veil = 5.0
	close(e)
	ok(not done(e, "keeper"), "Keeper: not at Veil 5")
	e.s.veil = 4.0
	close(e)
	ok(done(e, "keeper"), "Keeper: at Veil 4")

	e = position()
	deal(e, ["compact", "truce"])
	e.s.v66["nations"][0]["marks"]["met"] = ["Workers", "Clergy"]
	close(e)
	ok(not done(e, "compact"), "Compact: two estates that do not quarrel")
	e.s.v66["nations"][0]["marks"]["met"].append("Army")
	close(e)
	ok(done(e, "compact"), "Compact: a rival pair")
	e.rules.wars["0|1"] = true
	close(e)
	e.rules.wars.clear()
	e.s.treaties = [{"kind": "nap", "a": 0, "b": 1, "until": 20}]
	close(e)
	close(e)
	ok(not done(e, "truce"), "Truce: two rounds are one short")
	close(e)
	ok(done(e, "truce"), "Truce: three")

	e = position()
	deal(e, ["door", "lamp"])
	e.s.v66["nations"][0]["marks"]["abroad"] = 2
	close(e)
	ok(not done(e, "door"), "Door: 2 are one short")
	e.s.v66["nations"][0]["marks"]["abroad"] = 3
	close(e)
	ok(done(e, "door"), "Door: 3")

	# at most four count
	for id in ["settlement", "ashes", "line", "province", "indispensable"]:
		e.s.v66["nations"][0]["legacy"][id] = 1
	ok(e.stand.score(0)["Legacy"] == 20, "no more than four turning points count")
	ok(e.stand.legacy_list(0).size() == 7, "the sheet lists the open five and two private")


func rising() -> void:
	var e := position()
	close(e)
	var base: Dictionary = e.stand.rising(1, 0)
	# a plant being built in land nation 0 cannot see, and a stage about to rise there
	e.s.v66["projects"] = [{"pid": 1, "what": "power", "tid": "r10t", "left": 1}]
	e.land.rising["r10"] = true
	e.s.v66["regions"]["r10"]["stage"] = 2
	e.eco.grow = ["r10", "r11"]
	ok(e.stand.rising(1, 0) == base, "rising shows a stranger nothing hidden")
	e.look.seen["0|r10"] = 2
	var seen: Dictionary = e.stand.rising(1, 0)
	ok(seen["Industry"] > base["Industry"], "a building site in sight is counted")
	ok(seen["Dominion"] == base["Dominion"] and seen["Prosperity"] == base["Prosperity"], "mood and growth need to be inside")
	var own: Dictionary = e.stand.rising(1)
	ok(own["Prosperity"] > base["Prosperity"], "one's own growth is counted")


func ending() -> void:
	var e := position()
	ok(e.s.rounds == 8, "eight rounds")
	for i in 5:
		close(e)
	ok(not e.s.stats.has("countdown_from"), "no final session before round 6")
	close(e)
	ok(e.s.stats.get("countdown_from") == 6 and not e.s.over, "announced after round 6")
	close(e)
	ok(not e.s.over, "round 7 does not end it")
	region(e, "a", 1, 3, 1)
	region(e, "b", 2, 3, 1)
	close(e)
	ok(e.s.over, "round 8 ends it")
	ok(e.s.stats["winners"] == [1, 2], "equal scores share victory")
	ok(e.s.stats["winner"] == 1 and e.s.players[1].vp > 0, "winner is set for the screens")
