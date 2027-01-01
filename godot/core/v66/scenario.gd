## Named starts: a developed table laid over the normal opening, for playing and testing later parts of the game.
## A save is the setup and its orders, so all of this must follow from the setup: it runs once from Match.create,
## after Rules.setup and before the first round is begun, and draws only on its own seeded generator.
## Everything goes through the parts' own functions; see "Named starts" in context/docs/v66_build.md.
extends RefCounted

const LOADED := 5                 # the round that has "been played": the table opens on the next one
const ROUNDS := 20                # long enough that the game does not close on the people testing it
const REGIONS := 5
const PAIRS := [[0, 1], [2, 3]]   # who fights whom
const SEA_PARTNERS := [0, 2]
## Levels of deposits a nation works, for the goods its profile has at all.
const LEVELS := {"Grain": 8, "Fuel": 4, "Materiel": 3, "Luxuries": 5}
const STOCK := {"Grain": 12, "Materiel": 8, "Fuel": 9, "Luxuries": 5, "Machines": 3, "Arms": 8}
const GOLD := 15
## [seller, buyer, good, n]
const CONTRACTS := [[2, 0, "Luxuries", 3], [0, 2, "Fuel", 3], [3, 1, "Materiel", 3], [1, 3, "Luxuries", 2]]
const POLICIES := [["Army", "provisioning"], ["Labour", "factory_act"], ["Trade", "free_trade"], ["Realm", "local_charters"]]
## Placements of armies weighed before a front is given up as too narrow.
const TRIES := 1500
const NEW_CARDS := ["Railway", "Raise Regiment", "Gun Batteries", "Field Works"]

var e
var s: GameState
var rng := RandomNumberGenerator.new()


static func apply(engine, name: String) -> void:
	if not name in ["war_test", "tutorial", "tutorial_war"] or engine.s.players.size() < 4:
		return
	var o = load("res://core/v66/scenario.gd").new()
	match name:
		"tutorial":
			o._tutorial(engine)
		"tutorial_war":
			o._tutorial_war(engine)
		_:
			o._war_test(engine)


# ================================================================== the tutorial's first rounds (ui/v66/tutor.gd)
## Seat 0's cards in the order they are drawn: round 1's hand, then round 2's, then what is left.
const TUTORIAL_DRAWS := ["Improve Works", "Raise a Plant", "Settlement Charter", "Raise Regiment", "Housing",
	"Settlement Charter", "Road Gang", "Trade Mission", "Gun Batteries", "Improve Works", "Second Shift"]
const TUTORIAL_GRAIN := 2


func _tutorial(engine) -> void:
	e = engine
	s = e.s
	var p: PlayerState = s.players[0]
	var deck: Array[String] = []
	for i in range(TUTORIAL_DRAWS.size() - 1, -1, -1):      # the top of the pile is its back
		deck.append("C:" + TUTORIAL_DRAWS[i])
	p.deck = deck
	p.stock["Grain"] = float(TUTORIAL_GRAIN)
	# seat 1 offers Grain for Gold; it stays open through round 2, when the second lesson takes it
	s.offers = s.offers.filter(func(o): return not (o["to"] is int and (o["to"] == 0 or o["from"] == 0)))
	e.pol._post({"from": 1, "to": 0, "drafted": true, "get": [],
		"give": [{"t": "contract", "good": "Grain", "n": 2, "price": 1, "rounds": 4}]})
	s.offers[-1]["round"] = 2
	e.mirror()
	s.epoch += 1
	for pid in s.players.size():
		e.look.remember(pid)


## The war lesson: the war_test table, but the army facing seat 0's first one is under strength, so that the
## lesson's attack is a good bet.
const TUTORIAL_WAR_DEFENDER := ["Conscripts"]


func _tutorial_war(engine) -> void:
	_war_test(engine)
	var foe: Dictionary = s.armies.filter(func(x): return x["owner"] == 1)[0]
	var left: Array = TUTORIAL_WAR_DEFENDER.duplicate()
	var units: Array = []
	for u: Dictionary in foe["units"]:
		if left.has(u["t"]):
			left.erase(u["t"])
			units.append(u)
	foe["units"] = units
	e.rules.war.seen.clear()


func _war_test(engine) -> void:
	e = engine
	s = e.s
	rng.seed = hash([s.secret_seed, s.world_seed, "war_test"])
	s.turn = LOADED
	s.rounds = ROUNDS
	s.offers.clear()              # the deals drafted for round 1
	s.armies.clear()              # the opening's reserves: fresh armies below
	_lands()
	_deposits()
	_works()
	_ways()
	_people()
	_war()
	_trade()
	_cards()
	_armies()
	_upkeep()
	_settle_down()


# ================================================================== reading
func _sorted_regions() -> Array:
	var out: Array = Array(s.region_names)
	out.sort()
	return out


func _owner(rn: String) -> int:
	return int(s.regions[rn]["owner"])


func _mine(pid: int) -> Array:
	return _sorted_regions().filter(func(rn): return _owner(rn) == pid)


func _tids(rn: String) -> Array:
	var out: Array = s.regions[rn]["terr"].keys()
	out.sort()
	return out


func _free(rn: String) -> bool:
	return _owner(rn) < 0 and String(s.regions[rn]["npc"]) == "" and s.v66["regions"][rn]["claims"].is_empty()


func _beside(rn: String, pid: int) -> bool:
	return e.land.neighbours(rn).any(func(u): return _owner(u) == pid)


func _border(pid: int, other: int) -> Array:
	return _mine(pid).filter(func(rn): return _beside(rn, other))


func _coast(rn: String) -> Array:
	if s.regions[rn]["seas"].is_empty():
		return []
	return _tids(rn).filter(func(t): return e.cards._coastal(t))


# ================================================================== land
## Free regions only: first whatever puts the two sides of each war side by side, then up to five each.
func _lands() -> void:
	for pair: Array in PAIRS:
		var way := _gap(pair[0], pair[1])
		for i in way.size():
			_take(way[i], pair[0] if i == 0 else pair[1])
	var grew := true
	while grew:
		grew = false
		for pid in 4:
			if _mine(pid).size() >= REGIONS or _sorted_regions().filter(_free).size() <= 2:
				continue
			var best := ""
			var top := -999
			for rn: String in _sorted_regions():
				if not _free(rn) or not _beside(rn, pid):
					continue
				var n: int = 2 * e.land.neighbours(rn).filter(func(u): return _owner(u) == pid).size() + _tids(rn).size()
				# a trading partner needs the sea
				if SEA_PARTNERS.has(pid) and not _coast(rn).is_empty() \
						and _mine(pid).all(func(u): return _coast(u).is_empty()):
					n += 20
				if n > top:
					best = rn
					top = n
			if best != "":
				_take(best, pid)
				grew = true


## The fewest free regions that would give a and b a common border ([] if they have one, or cannot get one).
func _gap(a: int, b: int) -> Array:
	if not _border(a, b).is_empty():
		return []
	var came := {}
	var queue: Array = _mine(a)
	for rn: String in queue:
		came[rn] = []
	var at := 0
	while at < queue.size():
		var rn: String = queue[at]
		at += 1
		var next: Array = e.land.neighbours(rn).duplicate()
		next.sort()
		for u: String in next:
			if came.has(u) or not _free(u):
				continue
			came[u] = came[rn] + [u]
			if _beside(u, b):
				return came[u]
			queue.append(u)
	return []


func _take(rn: String, pid: int) -> void:
	e.land.give(rn, pid, 3, 2)


func _deposits() -> void:
	var table: Dictionary = Data66.table("land")["deposits"]
	var profiles: Dictionary = Data66.table("nations")["profiles"]
	for pid in 4:
		var mine := _mine(pid)
		var has: Dictionary = profiles.get(s.v66["nations"][pid]["profile"], {}).get("deposits", {})
		var sum := {}
		var load_ := {}
		for rn: String in mine:
			load_[rn] = 0
			for tid: String in _tids(rn):
				var site: Dictionary = s.v66["sites"][tid]
				var good := String(site["good"])
				if good == "":
					continue
				# far more of one good than any link or store can use is no use to anyone
				if int(sum.get(good, 0)) >= int(LEVELS[good]):
					site["good"] = ""
					site["level"] = 0
					site["limit"] = 0
					s.land_out.erase(tid)
					continue
				_dig(tid, good, clampi(int(site["level"]), 2, 3))
				sum[good] = int(sum.get(good, 0)) + int(site["level"])
				load_[rn] += int(site["level"])
		for good: String in ["Grain", "Fuel", "Materiel", "Luxuries"]:
			if int(has.get(good, 0)) <= 0:
				continue
			while int(sum.get(good, 0)) < int(LEVELS[good]):
				var best := ""
				var top := -INF
				for rn: String in mine:
					for tid: String in _tids(rn):
						if String(s.v66["sites"][tid]["good"]) != "" or s.wonders.has(tid) or s.TTYPE.get(tid, "") != "":
							continue
						# the emptiest region first, on the ground that suits the good
						var n: float = float(table.get(s.TT.get(tid, "plains"), {}).get(good, 0)) - 100.0 * load_[rn]
						if n > top:
							best = tid
							top = n
				if best == "":
					break
				var level := clampi(int(LEVELS[good]) - int(sum.get(good, 0)), 2, 3)
				_dig(best, good, level)
				sum[good] = int(sum.get(good, 0)) + level
				load_[String(s.T[best]["h"])] += level


func _dig(tid: String, good: String, level: int) -> void:
	var site: Dictionary = s.v66["sites"][tid]
	site["good"] = good
	site["level"] = level
	site["limit"] = maxi(level, int(site["limit"]))
	s.land_out[tid] = {good: level * 2}


# ================================================================== buildings
## Put a building in the first of `rns` that has a free slot for it. With `coast`, on the shore.
func _put(pid: int, rns: Array, id: String, coast := false) -> String:
	var slotted: bool = Data66.table("economy")["buildings"][id]["slot"]
	for rn: String in rns:
		for tid: String in (_coast(rn) if coast else _tids(rn)):
			if e.cards._build_at(tid, id).is_empty() and (not slotted or e.cards._free(pid, tid) > 0):
				e.cards._add_build(tid, id, 1)
				return rn
	return ""


func _works() -> void:
	for pid in 4:
		var capital: String = s.players[pid].capital
		var mine := _mine(pid)
		var rest := mine.filter(func(rn): return rn != capital)
		var enemy: int = pid ^ 1
		var front := _border(pid, enemy)
		# the fort and the ports come first: they have the fewest places to go
		_put(pid, front if not front.is_empty() else rest, "fort")
		var ports := 0
		var seas := {}
		if SEA_PARTNERS.has(pid):
			var other: int = SEA_PARTNERS[1 - SEA_PARTNERS.find(pid)]
			for rn: String in _mine(other):
				if not _coast(rn).is_empty():
					for z in s.regions[rn]["seas"]:
						seas[z] = true
		var shores := mine.filter(func(rn): return not _coast(rn).is_empty())
		shores.sort_custom(func(a, b):
			var x: bool = Array(s.regions[a]["seas"]).any(func(z): return seas.has(z))
			var y: bool = Array(s.regions[b]["seas"]).any(func(z): return seas.has(z))
			return [not x, a] < [not y, b])
		for rn: String in shores:
			if ports < 2 and _put(pid, [rn], "port", true) != "":
				ports += 1
		# plants where the most hands are left over from the deposits
		var idle := mine.duplicate()
		idle.sort_custom(func(a, b): return [_spare(b), a] < [_spare(a), b])
		_put(pid, idle, "power")
		_put(pid, idle, "arsenal" if pid < 2 else "machine")
		_put(pid, [capital] + rest, "market")
		_put(pid, rest + [capital], "granary")
		var small := mine.duplicate()
		small.sort_custom(func(a, b): return [e.land.room(a), a] < [e.land.room(b), b])
		for i in mini(2, small.size()):
			_put(pid, [small[i]], "housing")


## People a region could still hold once its deposits and plants are manned.
func _spare(rn: String) -> int:
	var n: int = e.land.room(rn) - 1
	for tid: String in _tids(rn):
		var site: Dictionary = s.v66["sites"][tid]
		n -= int(site["level"]) if String(site["good"]) != "" else 0
		n -= site["builds"].filter(func(x): return Data66.table("economy")["plants"].has(x["id"])).size()
	return n


# ================================================================== links
## Roads inside a nation, rail from its capital (up to four links for the first two seats), and roads along the overland
## trade routes. The sea partners keep their old tracks between them, so the goods take to the water.
func _ways() -> void:
	var keys: Array = s.v66["links"].keys()
	keys.sort()
	var lines := [0, 0, 0, 0]
	for key: String in keys:
		var l: Dictionary = s.v66["links"][key]
		var pid := _owner(l["a"])
		var other := _owner(l["b"])
		# the old roads across a front are still there to march on
		if pid >= 0 and l["kind"] != "sea" and (other == pid or PAIRS.any(func(pair): return pid in pair and other in pair)):
			e.cards._set_kind(key, "road")
	# out from the capital first, then on from wherever the rails have reached
	for pid in 2:
		var reached: Array = [s.players[pid].capital]
		var at := 0
		while at < reached.size() and lines[pid] < 4:
			var near: Array = e.land.neighbours(reached[at]).duplicate()
			near.sort()
			for u: String in near:
				var link: Dictionary = e.land.link(reached[at], u)
				if lines[pid] < 4 and _owner(u) == pid and not reached.has(u) and not link.is_empty():
					e.cards._set_kind(e.land.key_of(reached[at], u), "rail")
					reached.append(u)
					lines[pid] += 1
			at += 1
	e.land.mirror()               # lays the sea lanes between the ports


# ================================================================== people
func _people() -> void:
	var moods := [3, 2, 3, 2, 2, 2]
	for pid in 4:
		var mine := _mine(pid)
		var capital: String = s.players[pid].capital
		var enemy: int = pid ^ 1
		# one region is still settling in: not the capital, and not on the front if it can be helped
		var young := ""
		for rn: String in mine:
			if rn != capital and (young == "" or not _beside(rn, enemy)):
				young = rn
		for i in mine.size():
			var r: Dictionary = s.v66["regions"][mine[i]]
			r["stage"] = 2 if mine[i] == young else 3
			r["since"] = LOADED - 1 if mine[i] == young else 1
			r["mood"] = moods[i % moods.size()]
			r["why"] = []
			r["built"] = true
	_fill()


## Near the room of each region, but under it.
func _fill() -> void:
	for rn: String in s.region_names:
		if _owner(rn) >= 0:
			s.v66["regions"][rn]["people"] = mini(e.land.room(rn) - 1, 9)


# ================================================================== war
func _war() -> void:
	for pair: Array in PAIRS:
		var a: int = pair[0]
		var b: int = pair[1]
		if _border(a, b).is_empty():
			continue
		# a cause on record: neither side pays for having started it
		s.v66["causes"]["%d|%d" % [a, b]] = 999
		var target: String = _border(b, a)[0]
		e.rules.dip.hostile_act(a, b, "attack", _tids(target)[0])
		s.v66["aims"] = s.v66["aims"].filter(func(x): return not (x["by"] in pair and x["on"] in pair))
		for side: Array in [[a, b], [b, a]]:
			var wanted: Array = _border(side[1], side[0]).filter(func(rn): return rn != s.players[side[1]].capital)
			if wanted.is_empty():
				e.war.set_aim(s.players[side[0]], side[1], "reparations", "")
			else:
				e.war.set_aim(s.players[side[0]], side[1], "annex", wanted[0])


# ================================================================== trade
func _trade() -> void:
	for p: PlayerState in s.players:
		p.gold = GOLD
	for c: Array in CONTRACTS:
		var from: int = c[0]
		var to: int = c[1]
		# a road along the way the goods will go overland
		if not SEA_PARTNERS.has(from) or not SEA_PARTNERS.has(to):
			var way: Array = e.eco.path(s.players[from].capital, s.players[to].capital, from, true)
			for key: String in way:
				if s.v66["links"][key]["kind"] == "track":
					e.cards._set_kind(key, "road")
		if e.pol.why_contract(from, to, c[2], c[3], 1, 4) == "":
			var made: Dictionary = e.pol._make(from, to, c[2], c[3], 1, 4)
			made["until"] = LOADED + 6
	var a: int = SEA_PARTNERS[0]
	var b: int = SEA_PARTNERS[1]
	e.pol.shift_trust(a, b, 1 - e.pol.trust(a, b), "old partners")
	e.pol._apply({"t": "nap"}, a, b)
	s.treaties[-1]["until"] = LOADED + 6


# ================================================================== decks
func _cards() -> void:
	for p: PlayerState in s.players:
		for name: String in NEW_CARDS:
			p.deck.insert(rng.randi_range(0, p.deck.size()), "C:" + name)
		var better: Array = []
		for c: String in p.deck:
			if e.cards.data(c).has("plus") and not p.upgrades.has(c) and not better.has(c):
				better.append(c)
		for i in 3:
			if better.is_empty():
				break
			var card: String = better.pop_at(rng.randi_range(0, better.size() - 1))
			p.upgrades[card] = "plus"
		p.policies = {POLICIES[p.pid % 4][0]: POLICIES[p.pid % 4][1]}


# ================================================================== armies
func _armies() -> void:
	for p: PlayerState in s.players:
		var pid := p.pid
		if pid > 3:
			continue
		var mine := _mine(pid).filter(func(rn): return int(s.v66["regions"][rn]["stage"]) >= 3)
		var front := mine.filter(func(rn): return _beside(rn, pid ^ 1))
		var at: Array = front.duplicate()
		if mine.has(p.capital) and not at.has(p.capital):
			at.append(p.capital)
		for rn: String in mine:
			if not at.has(rn):
				at.append(rn)
		var armies: Array = [["Infantry", "Infantry", "Guns", "Cavalry"], ["Infantry", "Infantry", "Guards", "Engineers"],
				["Cavalry", "Engine", "Guns"]] if pid < 2 else [["Infantry", "Infantry", "Cavalry"], ["Infantry", "Guns"]]
		for i in armies.size():
			var rn: String = at[i % at.size()]
			for unit: String in armies[i]:
				e.war.raise(p, unit, rn, true)
	for pair: Array in PAIRS:
		_face(pair[0], pair[1], 2 if pair[0] == 0 else 1)
	e.rules.war.seen.clear()


## Stand `fronts` armies of each side where each can march on one of the enemy's this round.
func _face(a: int, b: int, fronts: int) -> void:
	var ours: Array = s.armies.filter(func(x): return x["owner"] == a)
	var theirs: Array = s.armies.filter(func(x): return x["owner"] == b)
	var ground := {a: _near_border(a, b), b: _near_border(b, a)}
	var n: int = mini(fronts, mini(ours.size(), theirs.size()))
	if n == 0:
		return
	var budget := [TRIES]
	var pairs: Array = range(n).map(func(i): return [ours[i], theirs[i]])
	# if they cannot all be fitted to the ground, as many as can
	while not pairs.is_empty() and not _fit(pairs, 0, [], ground, budget):
		pairs.pop_back()
		budget[0] = TRIES


## Place pairs[i] and those after it: each army able to march on an enemy already standing there and none losing
## its reach. A pair that leaves the next no room is moved again.
func _fit(pairs: Array, i: int, placed: Array, ground: Dictionary, budget: Array) -> bool:
	if i == pairs.size():
		return true
	var x: Dictionary = pairs[i][0]
	var y: Dictionary = pairs[i][1]
	var both: Array = placed + [x, y]
	var stood: Vector2i = y["hex"]
	for kx: Vector2i in ground[x["owner"]]:
		var was := _place(x, kx)
		if _clear(x):
			for ky: Vector2i in ground[y["owner"]]:
				var gap := _steps(kx, ky)
				if gap < 2 or gap > 4 or budget[0] <= 0:
					continue
				_place(y, ky)
				if _clear(y) and _clear(x):
					budget[0] -= 1
					if both.all(func(z): return _strikes(z, both)) and _fit(pairs, i + 1, both, ground, budget):
						return true
				_place(y, stood)
		_place(x, was)
	return false


## May x march this round onto any hex held by an enemy among `others`?
func _strikes(x: Dictionary, others: Array) -> bool:
	var reach: Dictionary = e.rules.ter.march_field(x)["range"]
	return others.any(func(y): return y["owner"] != x["owner"] and s.mhex.footprint(y).any(func(k): return reach.has(k)))


## Land hexes of a's regions within a few steps of b's, nearest first.
func _near_border(a: int, b: int) -> Array:
	var mh: MiniHex = s.mhex
	var dist := {}
	var queue: Array = []
	for rn: String in _mine(b):
		for tid: String in _tids(rn):
			for i: int in mh.hexes_of.get(tid, []):
				dist[mh.keys[i]] = 0
				queue.append(mh.keys[i])
	var at := 0
	var out: Array = []
	while at < queue.size():
		var k: Vector2i = queue[at]
		at += 1
		if dist[k] >= 4:
			continue
		for n: Vector2i in MiniHex.neighbours(k):
			var i: int = mh.index.get(n, -1)
			if i < 0 or dist.has(n) or mh.water[i] != 0:
				continue
			dist[n] = dist[k] + 1
			queue.append(n)
			if mh.tid[i] != "" and s.T.has(mh.tid[i]) and _owner(String(s.T[mh.tid[i]]["h"])) == a:
				out.append(n)
	return out


func _steps(a: Vector2i, b: Vector2i) -> int:
	var front: Array = [a]
	var seen := {a: true}
	for d in range(1, 6):
		var next: Array = []
		for k: Vector2i in front:
			for n: Vector2i in MiniHex.neighbours(k):
				if n == b:
					return d
				if not seen.has(n):
					seen[n] = true
					next.append(n)
		front = next
	return 0 if a == b else 99


## Move army x to hex k; returns where it stood.
func _place(x: Dictionary, k: Vector2i) -> Vector2i:
	var was: Vector2i = x["hex"]
	x["hex"] = k
	x["ter"] = s.mhex.tid[s.mhex.index[k]]
	x["reg"] = s.T[x["ter"]]["h"]
	# drawn up on one hex, as a player may order it: the border is narrow
	x["cover"] = [k]
	e.rules.war.seen.clear()
	return was


## No hex shared with another army, and no enemy already touching.
func _clear(x: Dictionary) -> bool:
	var mine: Array = s.mhex.footprint(x)
	for y: Dictionary in s.armies:
		if y["id"] == x["id"] or y["units"].is_empty():
			continue
		for k: Vector2i in s.mhex.footprint(y):
			if mine.has(k):
				return false
			if y["owner"] != x["owner"] and MiniHex.neighbours(k).any(func(n): return mine.has(n)):
				return false
	return true


# ================================================================== one Upkeep, and the table as it should open
## The economy runs once so that every link shows what moved over it. Only what moved, what was made and the state
## of the plants are kept: people, moods, stores and purses are put back.
func _upkeep() -> void:
	_fill()                       # the regiments took their people from these
	for p: PlayerState in s.players:
		p.stock = STOCK.duplicate()
		p.gold = GOLD
	var regions := {}
	for rn: String in s.region_names:
		var r: Dictionary = s.v66["regions"][rn]
		regions[rn] = [r["people"], r["mood"], r["stage"], r["since"]]
	e.eco.run()
	for rn: String in s.region_names:
		var r: Dictionary = s.v66["regions"][rn]
		r["people"] = regions[rn][0]
		r["mood"] = regions[rn][1]
		r["stage"] = regions[rn][2]
		r["since"] = regions[rn][3]
		r["cut"] = 0
		r["mut"] = 0
		r["hungry"] = 0
		r["why"] = []
	for p: PlayerState in s.players:
		p.stock = STOCK.duplicate()
		p.gold = GOLD


## Forget that any of this was news: stances, petitions and standing start from the table as it now is.
func _settle_down() -> void:
	for p: PlayerState in s.players:
		var n: Dictionary = s.v66["nations"][p.pid]
		for estate: String in n["estates"]:
			n["stance"][estate] = 0
			n["ignored"][estate] = 0
		n["petition"] = {}
		var marks: Dictionary = n["marks"]
		marks.erase("felt")
		marks["met"] = []
		marks["lost"] = {}
		marks["home"] = _mine(p.pid)
		marks["units"] = e.war._count(p.pid)
		marks.erase("drawn")
		e.est._offer(p, "")
		n["history"] = [e.stand.metrics(p.pid)]
		n["legacy"] = {}
	e.stand._publish()
	s.playback.clear()
	e.mirror()
	s.epoch += 1
	e.rules.tm.recompute()
	e.rules.war.seen.clear()
	for pid in s.players.size():
		s.mhex.fog(s, pid)
		e.look.remember(pid)
