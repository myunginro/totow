## What the computer's people, stores and labour ask of it: how much each good is worth this round, what the Grain
## and other stores can keep under arms and supplied, and how long a project would take. Reckoned once a pass and kept in the context.
extends RefCounted


static func reckon(c: Dictionary) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	c["income"] = rules.income(p)
	c["costs"] = rules.upkeep_costs(p)
	c["food"] = rules.ppl.food(p)
	c["running"] = rules.ppl.running(p)      # running costs of every good
	c["fuel"] = c["running"]["Fuel"]
	# asked for by nearly every valuation, and slow to work out
	c["coming"] = {"Grain": rules.ppl.coming(p, "Grain"), "Fuel": rules.ppl.coming(p, "Fuel")}
	for k in c["running"]:
		if c["running"][k]["need"] > 0 and not c["coming"].has(k):
			c["coming"][k] = rules.ppl.coming(p, k)
	var open := 0
	for x in rules.ppl.projects(p):
		if x["tid"] == "" or not s.occ.has(x["tid"]):
			open += int(x["left"])
	c["open"] = open
	c["slots"] = int(rules.ppl.num("max_projects")) - rules.ppl.projects(p).size()
	# not all of next round's labour will be spare
	c["labour"] = maxf(1.0, float(c["income"].get("works", 0)) * float(c["w"]["project_share"]))
	var lands: Array = rules.territories_of(p.pid)
	var room := 0
	var roomy := 0
	for tid in lands:
		if s.occ.has(tid) or s.restless.has(tid):
			continue
		# land below what feeds itself fills up without Grain
		var free: int = maxi(0, rules.ppl.capacity(tid) - maxi(rules.ppl.count(tid), rules.ppl.off_land(tid)))
		room += free
		roomy += int(free > 0)
	c["growth"] = {"limit": maxi(1, lands.size() / int(rules.ppl.num("growth_per"))), "room": room, "roomy": roomy}
	c["frontier"] = 0 if rules.settle == null else rules.settle.frontier(p).size()
	c["want_grain"] = _want_grain(c)


## Grain a round still to be found: to feed everyone, and a little over so that people arrive. A full store puts it
## off, and farms already begun count.
static func _want_grain(c: Dictionary) -> int:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var want := due(c, "Grain") - coming(c, "Grain") + mini(1, int(c["growth"]["room"]))
	want -= int(float(p.stock.get("Grain", 0.0)) / float(c["w"]["rounds_kept"]))
	for x in rules.ppl.projects(p):
		match x["kind"]:
			"develop":
				want -= int(rules.dev.data(x["what"]).get("effect", {}).get("out", {}).get("Grain", 0))
	return maxi(0, want)


## What a new person is worth: points, a hand in the works, a place in the ranks and on the walls, less the Grain
## they will eat (only the first few of a territory live off the land, and those come back by themselves).
static func person(c: Dictionary) -> float:
	var meals: float = Cpu.price(c, "Grain") * c["horizon"] / float(c["rules"].ppl.num("per_grain"))
	return maxf(0.2, Cpu.point(c) / float(c["rules"].q["score"]["people_per"]) + float(c["w"]["person"])
			- meals * float(c["w"]["mouth"]))


## What one Grain is worth as a share of a homesteaders' territory.
static func _land_grain(c: Dictionary) -> float:
	return (float(c["w"]["land"]) + person(c)) / float(c["rules"].q["homestead"]["grain"])


## What will reach the stores of a good before it is next eaten or burnt.
static func coming(c: Dictionary, key: String) -> int:
	if c["coming"].has(key):
		return c["coming"][key]
	return int(c["income"].get(key, 0))


## The running costs of a good at the next Upkeep.
static func running(c: Dictionary, key: String) -> int:
	return int(c["running"].get(key, {}).get("need", 0))


## What the next Upkeep takes of a good.
static func due(c: Dictionary, key: String) -> int:
	match key:
		"gold":
			return c["costs"]["land"] + c["costs"]["mercs"] + c["costs"]["supply"] + running(c, key)
		"Grain":
			return c["food"]["people"] + c["food"]["armies"] + running(c, key)
	return running(c, key)


static func stored(c: Dictionary, key: String) -> float:
	return float(c["p"].gold) if key == "gold" else float(c["p"].stock.get(key, 0.0))


## Of a store, what may be spent without leaving people unfed or things idle. Grain goes to the walls' defenders
## before anyone's supper.
static func spendable(c: Dictionary, key: String) -> float:
	var stock := stored(c, key)
	if key == "Grain" and not c["threat"].is_empty():
		return stock
	if key in ["Grain", "Fuel"] or running(c, key) > 0:
		return stock - maxf(0.0, due(c, key) - coming(c, key))
	return stock


## Units the Grain can still keep under arms after the people have eaten.
static func mouths(c: Dictionary) -> int:
	if not c["threat"].is_empty():
		return 99
	var p: PlayerState = c["p"]
	var stock := float(p.stock.get("Grain", 0.0))
	var sustain: float = coming(c, "Grain") - int(c["food"]["people"]) - running(c, "Grain") + maxf(0.0, stock - 2.0) / 3.0
	var room := floori(sustain * float(c["rules"].q["units_per_grain"])) - Cpu.units_of(c)
	if not c["wars"].is_empty() and c["food"]["short"] == 0 and stock >= 2.0 * due(c, "Grain"):
		room = maxi(room, 1)
	return maxi(0, room)


## How much more of a good could be taken on as running costs.
static func headroom(c: Dictionary, key: String) -> int:
	if not c["threat"].is_empty():
		return 99
	var spare: float = coming(c, key) + stored(c, key) / 2.0 - due(c, key)
	return maxi(0, floori(spare))


## Units of this kind there are the running costs for.
static func supplied(c: Dictionary, t: String) -> int:
	var need: Dictionary = c["rules"].war.running(t)
	var most := 99
	for k in need:
		most = mini(most, headroom(c, k) / int(need[k]))
	return most


## Gold value of goods that arrive now: what is short first, then the Grain that grows new people,
## and only then what merely goes into store.
static func worth_in(c: Dictionary, bag: Dictionary) -> float:
	var v := 0.0
	var base: Dictionary = Cpu.ai("price")
	var w: Dictionary = c["w"]
	for k in bag:
		var n := float(bag[k])
		if n > 0.0 and k == "Grain":
			var short := minf(n, float(c["food"]["short"]))
			v += short * (float(base[k]) * float(w["scarce"]) + float(w["hunger"]))
			n -= short
			var idle := minf(n, float(c["running"]["Grain"]["short"]))
			v += idle * (float(base[k]) * float(w["scarce"]) + float(w["cold"]))
			n -= idle
			var g: Dictionary = c["growth"]
			var wanted := maxf(0.0, mini(g["limit"], g["room"]) - int(c["food"]["spare"]))
			var grow := minf(n, wanted)
			v += grow * maxf(Cpu.price(c, k), person(c))
			n -= grow
			if not c["rules"].has_v65_rules():
				# the rest sends homesteaders out while there is free land next door
				var t: Dictionary = c["rules"].q["homestead"]
				var room := mini(c["frontier"], int(t["max"])) * int(t["grain"])
				var send := minf(n, maxf(0.0, room - stored(c, k)))
				v += send * maxf(Cpu.price(c, k), _land_grain(c))
				n -= send
		elif n > 0.0 and c["running"].has(k):
			var short := minf(n, float(c["running"][k]["short"]))
			v += short * (float(base[k]) * float(w["scarce"]) + float(w["cold"]))
			n -= short
		v += Cpu.price(c, k) * n
	return v


## What one of a good is worth paid every round from now on.
static func rate(c: Dictionary, key: String) -> float:
	var base := float(Cpu.ai("price").get(key, 1.0))
	var w: Dictionary = c["w"]
	match key:
		"Grain":
			var balance := coming(c, key) - due(c, key)
			if c["food"]["short"] > 0 or balance < 0:
				return base * float(w["scarce"])
			var g: Dictionary = c["growth"]
			if balance < mini(g["limit"], g["room"]):
				return maxf(base, person(c))
			if not c["rules"].has_v65_rules():
				var t: Dictionary = c["rules"].q["homestead"]
				if balance < mini(c["frontier"], int(t["max"])) * int(t["grain"]):
					return maxf(Cpu.price(c, key), _land_grain(c))
		_:
			if (key == "Fuel" or running(c, key) > 0) and coming(c, key) - due(c, key) < 1:
				return base * float(w["scarce"])
	return Cpu.price(c, key)


static func yearly(c: Dictionary, bag: Dictionary) -> float:
	var v := 0.0
	for k in bag:
		v += rate(c, k) * float(bag[k])
	# Grain that is wanted comes before other goods
	v += float(c["w"]["farm"]) * clampf(float(bag.get("Grain", 0)), 0.0, float(c["want_grain"]))
	return v


## Rounds until a cost of `works` would be done if begun as a project; 0 if it can be paid now.
static func wait(c: Dictionary, works: int) -> int:
	if works <= int(c["p"].works):
		return 0
	return ceili((int(c["open"]) + works - int(c["p"].works)) / float(c["labour"]))


## How much of a thing's worth is left when it takes `rounds` to build: nothing if the game ends first.
static func in_time(c: Dictionary, rounds: int) -> float:
	if rounds <= 0:
		return 1.0
	return maxf(0.0, c["left"] - 1.0 - rounds) / maxf(1.0, c["left"] - 1.0)
