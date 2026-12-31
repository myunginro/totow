## The computer's armies and fleets: where to march, when to storm, dig in, raze or run.
extends RefCounted

const Needs := preload("res://ai/needs.gd")


## Order every army and fleet that stood when the turn began (ids of ones raised since may differ on replay).
static func plan(c: Dictionary, army_ids: Array, fleet_ids: Array) -> void:
	var rules = c["rules"]
	var mine: Array = army_ids.map(func(i): return rules.war.army(i)).filter(func(a): return not a.is_empty() and not a["units"].is_empty())
	mine.sort_custom(func(a, b): return rules.war.strength(a["units"]) > rules.war.strength(b["units"]))
	mine = _claim(c, mine)
	var goals := _goals(c)
	var claimed := {}
	var aboard := _embark(c, mine, fleet_ids)
	for a in mine:
		if not aboard["armies"].has(a["id"]):
			_army(c, a, goals, claimed)
	_fleets(c, fleet_ids.filter(func(i): return not aboard["fleets"].has(i)))


## Claim what pays, the best first; returns the armies still free to move.
static func _claim(c: Dictionary, mine: Array) -> Array:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var able: Array = mine.filter(func(a): return rules.war.claim_check(p, a) == "")
	able.sort_custom(func(a, b): return Brain.land_value(c, a["ter"]) > Brain.land_value(c, b["ter"]))
	var done := {}
	for a in able:
		if rules.war.claim_check(p, a) == "" and rules.order(p, "claim", {"army": a["id"]}):
			done[a["id"]] = true
	return mine.filter(func(a): return not done.has(a["id"]))


## May this nation or kingdom be fought: at war already, or the one this turn's plan attacks?
static func foe(c: Dictionary, h: Variant) -> bool:
	if h == null:
		return false
	return c["rules"].war.hostile(c["p"].pid, h) or (h is int and h == c.get("target", -1))


## Territories worth marching on or back to: [tid, value].
static func _goals(c: Dictionary) -> Array:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	var out: Array = []
	for tid in s.T:
		var v := 0.0
		var h: Variant = rules.ter.holder(tid)
		if rules.veil.is_rift(tid):
			v = Cpu.point(c) if s.T[tid]["adj"].keys().any(func(u): return rules.owner_of(u) == p.pid) else 0.0
		elif c["threat"].has(tid) or (s.occ.has(tid) and h is int and h == p.pid):
			# a garrison that can see off what is near needs less help
			v = float(w["territory"]) * (0.6 if _holds_alone(c, tid) else 1.3)
		elif s.occ.get(tid, -1) == p.pid:
			# hold it until it can be Claimed
			v = float(w["territory"]) * 0.9 if _worth_holding(c, tid) else 0.0
		elif foe(c, h):
			v = float(w["territory"]) * (1.6 if s.TTYPE.get(tid, "") == "Capital" else 1.0) + _feeds(c, tid)
		elif s.cities.has(tid) and h is String and _may_storm(c, tid):
			v = float(w["territory"]) + _feeds(c, tid)
		elif c["wary"].has(tid):
			# a strange army at the door
			v = float(w["territory"]) * 0.5
		if v > 0.0:
			out.append([tid, v])
	# bring soldiers down to the coast where an empty transport waits for an enemy out of marching reach
	if not landings(c).is_empty():
		var waters := {}
		for f in s.fleets:
			if f["owner"] == p.pid and _capacity(c, f) > 0:
				waters[f["sea"]] = true
		for tid in rules.territories_of(p.pid):
			if rules.war._navy().seas_of(tid).any(func(x): return waters.has(x)):
				out.append([tid, float(w["territory"]) * 0.7])
	return out


## Is there, or nearly, the war score to Claim this occupied land?
static func _worth_holding(c: Dictionary, tid: String) -> bool:
	var rules = c["rules"]
	var h: int = rules.owner_of(tid)
	return h >= 0 and c["left"] > 1 and rules.dip.war_score(c["p"].pid, h) + 2 >= rules.war.claim_price(tid)


## Would the walls and the people of tid beat off the enemies beside it?
static func _holds_alone(c: Dictionary, tid: String) -> bool:
	var rules = c["rules"]
	var s: GameState = c["s"]
	if s.occ.has(tid):
		return false
	var near: Array = [tid] + s.T[tid]["adj"].keys()
	var theirs := 0.0
	for a in s.armies:
		if near.has(a["ter"]) and rules.war.hostile(c["p"].pid, a["owner"]):
			theirs += rules.war.strength(a["units"])
	return rules.war.strength(rules.war.garrison(tid)) * (1.0 + 0.25 * rules.war.walls_left(tid)) > theirs


## What taking tid is worth for its Grain and its people, on top of the land: besieging it starves them too.
static func _feeds(c: Dictionary, tid: String) -> float:
	var rules = c["rules"]
	var v: float = rules.ppl.count(tid) * float(c["w"]["prize_people"])
	if rules.dev.base_out(tid).has("Grain"):
		v += float(c["w"]["prize_grain"])
	elif c["s"].TTYPE.get(tid, "") != "":
		v += float(c["w"]["prize_town"])
	if c["s"].cities.has(tid):
		v += _city_worth(c, tid)
	return v


## A city-state's seat is worth its 2 points and what stands in it, beyond its land and people.
static func _city_worth(c: Dictionary, tid: String) -> float:
	return 2.0 * Cpu.point(c) + c["rules"].dev.built(tid).size() * float(c["w"]["prize_city_building"])


## Is this free city's seat one to march on: within reach, not ours to annex, and weak enough for the best army?
static func _may_storm(c: Dictionary, tid: String) -> bool:
	var cache: Dictionary = c.get_or_add("may_storm", {})
	if cache.has(tid):
		return cache[tid]
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var name: String = rules.king.city_of(tid)
	var t: Dictionary = Cpu.ai("army")
	var out := false
	if rules.king.patron(name) != p.pid and (c["wars"].is_empty() or rules.war.hostile(p.pid, name)):
		var near: Array = [tid]
		for _i in int(t["city_reach"]):
			for u in near.duplicate():
				near.append_array(rules.settle._beside(u).filter(func(v): return not near.has(v)))
		if near.any(func(u): return rules.owner_of(u) == p.pid):
			var need: float = rules.war.strength(rules.war.garrison(tid)) * float(t["city_ratio"])
			out = s.armies.any(func(a): return a["owner"] == p.pid and rules.war.strength(a["units"]) >= need)
	cache[tid] = out
	return out


## Too hungry, or too cold, to attack anyone.
static func faltering(c: Dictionary, a: Dictionary) -> bool:
	var cold: int = a["units"].filter(func(u): return u.get("cold", false)).size()
	return int(a.get("hungry", 0)) > 0 or int(a.get("morale", 3)) <= 1 or cold * 2 > a["units"].size()


## Is occupied land worth holding on to: at our border, in a war we are not losing?
static func _keeping(c: Dictionary, tid: String) -> bool:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var h: Variant = rules.ter.holder(tid)
	if not h is int or rules.dip.war_score(p.pid, h) < rules.dip.war_score(h, p.pid):
		return false
	return _worth_holding(c, tid) or c["s"].T[tid]["adj"].keys().any(func(u): return rules.owner_of(u) == p.pid)


## Land we will not keep is stripped instead of marching on: burnt for its Grain and people, else a building razed.
static func _strip(c: Dictionary, a: Dictionary) -> bool:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var tid: String = a["ter"]
	if c["s"].occ.get(tid, -1) != p.pid or _keeping(c, tid):
		return false
	# not with a real enemy at its side
	if _foes_near(c, rules.ter.army_hex(a)).any(func(b): return rules.war.strength(b["units"]) > rules.war.strength(a["units"]) * 0.5):
		return false
	var hungry: bool = int(a.get("hungry", 0)) > 0 or c["food"]["short"] > 0
	# it costs a name: only the hated, who have little to lose, or the starving
	var hated: bool = rules.dip.free_to_attack(-1, p.pid)
	if not hated and not hungry:
		return false
	if rules.war.may_burn(a) and (hungry or rules.ppl.count(tid) >= int(c["w"]["burn_people"])):
		return rules.order(p, "burn", {"army": a["id"]})
	return rules.war.may_raze(a) and rules.order(p, "raze", {"army": a["id"]})


## Units a fleet can carry.
static func _capacity(c: Dictionary, f: Dictionary) -> int:
	var n := 0
	for x in f["ships"]:
		n += int(c["rules"].war.unit(x["t"]).get("carry", 0))
	return n


## Enemy coasts that don't border this nation's land: worth crossing water for.
static func landings(c: Dictionary) -> Array:
	# the coasts don't move within a turn, and asking the sea about each is slow
	if not c.has("landings"):
		c["landings"] = _landings(c)
	return c["landings"]


static func _landings(c: Dictionary) -> Array:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	if c["wars"].is_empty() and c.get("target", -1) < 0:
		return []
	var out: Array = []
	var navy = rules.war._navy()
	for tid in s.T:
		var h: Variant = rules.ter.holder(tid)
		if foe(c, h) and s.occ.get(tid, -1) != p.pid \
				and not s.T[tid]["adj"].keys().any(func(u): return rules.owner_of(u) == p.pid) and not navy.seas_of(tid).is_empty():
			out.append(tid)
	out.sort()
	return out


## Put armies aboard where a transport can set them down somewhere they should win. {"armies", "fleets"} used.
static func _embark(c: Dictionary, mine: Array, fleet_ids: Array) -> Dictionary:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	var t: Dictionary = Cpu.ai("army")
	var out := {"armies": {}, "fleets": {}}
	var coasts := landings(c)
	if coasts.is_empty():
		return out
	var navy = rules.war._navy()
	for f in s.fleets:
		if f["owner"] != p.pid or not fleet_ids.has(f["id"]) or _capacity(c, f) == 0:
			continue
		var best := {}
		var top := 0.0
		for a in mine:
			if faltering(c, a) or out["armies"].has(a["id"]) or a.has("siege") or a["units"].size() > _capacity(c, f) \
					or c["threat"].has(a["ter"]) or not navy.seas_of(a["ter"]).has(f["sea"]):
				continue
			for tid in coasts:
				for sea in navy.seas_of(tid):
					var way: Array = navy.route(f["sea"], sea)
					if way.is_empty() or way.size() - 1 > navy.speed(f) or _warships(c, sea):
						continue
					var hex: Vector2i = navy._beach(a, tid, sea)
					if hex == MiniHex.NO_HEX:
						continue
					var chance := float(rules.war.odds(a, hex, []).get("chance", 0.0))
					if chance < float(t["attack_odds"]) and (rules.war.walls(tid) == 0 or chance < 0.35):
						continue
					var v: float = chance * float(w["territory"]) * (1.6 if s.TTYPE.get(tid, "") == "Capital" else 1.0)
					if v > top:
						top = v
						best = {"army": a["id"], "fleet": f["id"], "to": tid}
		if not best.is_empty() and rules.order(p, "embark", best):
			out["armies"][best["army"]] = true
			out["fleets"][best["fleet"]] = true
	return out


static func _warships(c: Dictionary, sea: String) -> bool:
	var rules = c["rules"]
	var navy = rules.war._navy()
	return c["s"].fleets.any(func(f): return f["sea"] == sea and navy.guns(f) > 0.0 and rules.war.hostile(c["p"].pid, f["owner"]))


## May the army end its march here without starting a war nobody chose?
static func _open_to(c: Dictionary, tid: String) -> bool:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var h: Variant = rules.ter.holder(tid)
	if h is int and (rules.war.shut_out(p.pid, h) or rules.dip.barred(p.pid, c["s"].T[tid]["h"])):
		return false
	if h == null or rules.veil.is_rift(tid) or foe(c, h) or rules.war.passes(p.pid, h):
		return true
	if h is String and c["rules"].king.is_city(h):
		return _may_storm(c, tid)
	# a soldier's nation, or anyone racing for points, will take on an old kingdom next door
	return h is String and (p.focus == "war" or c["late"]) and c["wars"].is_empty() and Cpu.borders(rules, p, h)


static func _foes_near(c: Dictionary, hex: Vector2i) -> Array:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var ring: Array = [hex]
	ring.append_array(MiniHex.neighbours(hex))
	return s.armies.filter(func(b): return not b["units"].is_empty() and b["owner"] != c["p"].pid \
			and (rules.war.hostile(c["p"].pid, b["owner"]) or b["owner"] == c.get("target", -2)) \
			and s.mhex.footprint(b).any(func(k): return ring.has(k)))


## Is there an army here that marching on would turn into an enemy?
static func _bystander(c: Dictionary, keys: Array) -> bool:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	return c["s"].armies.any(func(b): return b["owner"] >= 0 and b["owner"] != p.pid and not b["units"].is_empty() \
			and b["owner"] != c.get("target", -1) and not rules.war.hostile(p.pid, b["owner"]) \
			and not rules.war.passes(p.pid, b["owner"]) and c["s"].mhex.footprint(b).any(func(k): return keys.has(k)))


## The roads of the trade an army would cut by standing on them: nations it has no quarrel with.
static func _peaceful_routes(c: Dictionary) -> Dictionary:
	if not c.has("peaceful_routes"):
		var rules = c["rules"]
		var p: PlayerState = c["p"]
		var out := {}
		for r in c["s"].trade:
			var q: int = r["owner"]
			if q == p.pid or q == c.get("target", -1) or r["state"] == "captured" or rules.war.hostile(p.pid, q) \
					or rules.war.passes(p.pid, q):
				continue
			for k in r["path"]:
				out[Vector2i(k[0], k[1])] = true
		c["peaceful_routes"] = out
	return c["peaceful_routes"]


## Gold-like cost of ending a round at tid, far from home.
static func _supply_cost(c: Dictionary, tid: String) -> float:
	var cache: Dictionary = c.get_or_add("supply_cost", {})
	if not cache.has(tid):
		var x: Dictionary = c["rules"].war.supply({"owner": c["p"].pid, "ter": tid})
		cache[tid] = float(x["gold"]) * float(c["w"]["supply_gold"]) - float(x["morale"]) * float(c["w"]["supply_morale"])
	return cache[tid]


static func _distance(mh: MiniHex, a: Vector2i, b: Vector2i) -> float:
	var step: float = mh.centre[0].distance_to(mh.centre[mh.index[MiniHex.neighbours(mh.keys[0]).filter(func(k): return mh.index.has(k))[0]]])
	return mh.centre[mh.index[a]].distance_to(mh.centre[mh.index[b]]) / step


## How good it is for army a to end the round on `hex`, and whether to storm: [score, storm].
static func _rate(c: Dictionary, a: Dictionary, from: Vector2i, hex: Vector2i, goals: Array) -> Array:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	var t: Dictionary = Cpu.ai("army")
	var mh: MiniHex = s.mhex
	var tid: String = mh.tid[mh.index[hex]]
	var h: Variant = rules.ter.holder(tid)
	var strength: float = rules.war.strength(a["units"])
	var score := 0.0
	var storm := false
	var foes := _foes_near(c, hex)
	var foreign: bool = h != null and not rules.war.passes(p.pid, h) and s.occ.get(tid, -1) != p.pid
	if faltering(c, a) and (not foes.is_empty() or foreign):
		# hold back until fed and fuelled
		score -= float(w["territory"])
	elif not foes.is_empty():
		var odds: Dictionary = rules.war.odds(a, hex, [])
		var theirs := 0.0
		for b in foes:
			theirs += rules.war.strength(b["units"])
		if not odds.is_empty() and odds["chance"] >= float(t["attack_odds"]):
			score += float(odds["chance"]) * (float(w["territory"]) + theirs * 0.3)
		elif theirs > strength * float(t["retreat_ratio"]):
			score -= float(w["territory"]) + (theirs - strength) * 0.3
		elif not odds.is_empty() and odds["chance"] < 0.5:
			score -= float(w["territory"]) * (1.0 - float(odds["chance"]))
	elif foreign:
		var odds: Dictionary = rules.war.odds(a, hex, [])
		var chance := float(odds.get("chance", 0.0))
		# the first blow of a war should be a good one
		var need := float(t["attack_odds"])
		if not rules.war.hostile(p.pid, h):
			need = float(t["kingdom_odds"] if h is String else t["open_odds"])
		var prize: float = float(w["territory"]) + Needs.yearly(c, rules.dev.base_out(tid)) + _feeds(c, tid)
		if rules.war.walls_left(tid) > 0:
			storm = chance >= float(t["storm_odds"])
			score += prize * (chance if storm else (0.5 if chance >= 0.35 else -0.3))
		else:
			score += prize * chance if chance >= need else -prize * (1.0 - chance)
	if c["threat"].has(tid):
		score += float(w["territory"]) * 0.8
	if s.occ.get(tid, -1) == p.pid and _worth_holding(c, tid):
		score += float(w["territory"]) * 0.8
	score -= _supply_cost(c, tid)
	if rules.owner_of(tid) != p.pid and _peaceful_routes(c).has(hex):
		score -= float(w["territory"])
	# otherwise, get closer to something worth having
	var pull := 0.0
	for goal in goals:
		var at: Vector2i = mh.army_key({"ter": goal[0]})
		if at == MiniHex.NO_HEX:
			continue
		var near := _distance(mh, hex, at)
		var gain: float = (_distance(mh, from, at) - near) * float(goal[1]) / (4.0 + near)
		if absf(gain) > absf(pull) and (gain > 0.0 or pull <= 0.0):
			pull = gain
	return [score + pull, storm]


static func _army(c: Dictionary, a: Dictionary, goals: Array, claimed: Dictionary) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("army")
	var mh: MiniHex = s.mhex
	var ter: Terrain = rules.ter
	var id: int = a["id"]
	var from: Vector2i = ter.army_hex(a)
	if from == MiniHex.NO_HEX:
		return
	if a.has("siege"):
		# keep at the walls unless a storm looks good or the army is about to be caught
		var odds: Dictionary = rules.war.odds(a, from, [])
		if _foes_near(c, from).is_empty():
			if not faltering(c, a) and float(odds.get("chance", 0.0)) >= float(t["storm_odds"]):
				rules.order(p, "march", {"army": id, "hex": [from.x, from.y], "storm": true})
			return
	if _strip(c, a):
		return
	var field: Dictionary = ter.march_field(a)
	if field["from"] == MiniHex.NO_HEX:
		return
	# one hex per territory in range, and every hex beside an enemy
	var spots := {}
	for k in field["range"]:
		if claimed.has(k):
			continue
		var tid: String = mh.tid[mh.index[k]]
		if not _open_to(c, tid) or _bystander(c, [k]):
			continue
		var key: Variant = k if not _foes_near(c, k).is_empty() else tid
		if not spots.has(key) or field["cost"].get(k, 99.0) < field["cost"].get(spots[key], 99.0):
			spots[key] = k
	var stay := _rate(c, a, from, from, goals)
	var best: Vector2i = from
	var top: float = stay[0]
	var storm := false
	var noise := float(c["d"]["noise"])
	for key in spots:
		var hex: Vector2i = spots[key]
		var path: Array = ter.march_path(field, hex)["path"]
		if path.is_empty():
			continue
		var rate := _rate(c, a, from, hex, goals)
		var v: float = rate[0] - float(field["cost"].get(hex, 0.0)) * 0.01
		v *= c["rng"].randf_range(1.0 - noise, 1.0 + noise)
		if v > top + 0.05:
			top = v
			best = hex
			storm = rate[1]
	claimed[best] = true
	if best != from:
		var args := {"army": id, "hex": [best.x, best.y], "storm": storm}
		# a wide line must not lap over a stranger's army
		if _bystander(c, ter.cover_default(a, field, best)):
			args["cover"] = [[best.x, best.y]]
		rules.order(p, "march", args)
	elif not c["wars"].is_empty() or not c["threat"].is_empty():
		rules.order(p, "entrench", {"army": id})


static func _strangers(c: Dictionary, sea: String) -> bool:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	return c["s"].fleets.any(func(f): return f["sea"] == sea and f["owner"] >= 0 and f["owner"] != p.pid and not f["ships"].is_empty() \
			and not rules.war.hostile(p.pid, f["owner"]) and not rules.war.passes(p.pid, f["owner"]) \
			and not rules.war.passes(f["owner"], p.pid))


## In war, raid and lie off an enemy harbour; in peace, guard the trade.
static func _fleets(c: Dictionary, ids: Array) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var navy = rules.war._navy()
	var targets: Array = []
	for tid in s.T:
		var h: Variant = rules.ter.holder(tid)
		if s.TTYPE.get(tid, "") == "Harbour" and foe(c, h):
			targets.append(tid)
	targets.sort()
	var trades: bool = s.trade.any(func(r): return r["owner"] == p.pid and r["sea"])
	for f in s.fleets:
		if f["owner"] != p.pid or not ids.has(f["id"]) or f["ships"].is_empty():
			continue
		var way: Array = []
		var aims: Array = targets
		if _capacity(c, f) > 0 and navy.guns(f) == 0.0:
			# an empty transport goes to fetch soldiers, not to the enemy's harbours
			aims = rules.war.armies_of(p.pid).filter(func(a): return a["units"].size() <= _capacity(c, f)).map(func(a): return a["ter"])
		for tid in aims:
			for sea in navy.seas_of(tid):
				var path: Array = navy.route(f["sea"], sea)
				if not path.is_empty() and (way.is_empty() or path.size() < way.size()):
					way = path
		var to: String = way[mini(navy.speed(f), way.size() - 1)] if way.size() > 1 else f["sea"]
		# a raider goes for every foreign warship it meets, so not where strangers lie
		var mission := "escort" if trades else "patrol"
		if not c["wars"].is_empty() and not _strangers(c, to):
			mission = "raid"
		if f.get("mission", "") != mission:
			rules.order(p, "mission", {"fleet": f["id"], "mission": mission})
		if way.size() > 1:
			rules.order(p, "sail", {"fleet": f["id"], "to": to})
