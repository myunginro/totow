## v3 society and diplomacy: Support, petitions on fixed rounds, Ministers, the 4th-Energy roads, the Bazaar,
## Defensive Alliances, border disputes (odds, then a roll), double time and army footprints.
class_name Society3
extends RefCounted

var s: GameState
var rules: Rules

const PETITION_ROUNDS := [4, 8, 12, 16]
const MINISTER_POWER := {
	"Crown": "+1 Summit vote", "Nobility": "+1 Renown every 2 rounds", "Industrialists": "+1 Works a round",
	"Workers": "+½ Grain a round", "Academy": "+1 card in your draft", "Merchants": "+1 trade route slot",
	"Army": "+1 morale for every army", "Admiralty": "+1 to fleet strength", "Clergy": "an Issue purged every 3 rounds",
	"Chancery": "+1 spy cap"}
const BAZAAR_PRICE := [2, 3, 4, 5]


func _init(state: GameState, r: Rules) -> void:
	s = state
	rules = r


func on() -> bool:
	return bool(rules.q.get("v3_society", true))


# ------------------------------------------------------------------ Support (0-6)
func support(p: PlayerState, e: String) -> int:
	if not p.estates.has(e):
		return 0
	var v := clampi(3 + roundi(float(p.est.get(e, 0.0))), 0, 6)
	if e == "Crown" and p.civ == "Abnite Kingdom":
		v = maxi(v, 3)
	if p.ministers.has(e):
		v = maxi(v, 3)
	return v


# ------------------------------------------------------------------ petitions (rounds 4, 8, 12, 16)
func petitions_round(p: PlayerState) -> void:
	var t := s.turn
	for pt in p.petitions.duplicate():
		if rules.soc.petition_met(p, pt):
			p.petitions.erase(pt)
			rules.vp(p, "Petitions", 1)
			rules.est_add(p, pt["est"], 1.0)
			s.stat("petition_met")
			s.emit("petition", {"pid": p.pid, "text": "%s meets the %s petition (+1 VP)" % [p.civ, pt["est"]]})
		elif t >= int(pt["due"]):
			p.petitions.erase(pt)
			rules.est_add(p, pt["est"], -1.0)
			s.stat("petition_lapsed")
	if not PETITION_ROUNDS.has(t) or p.estates.is_empty():
		return
	var low: String = p.estates[0]
	for e in p.estates:
		if support(p, e) < support(p, low):
			low = e
	var kind: String = {"Nobility": "regions", "Army": "battle", "Merchants": "route", "Industrialists": "levelup", "Workers": "peace",
		"Clergy": "peace", "Academy": "expedition", "Crown": "calm", "Admiralty": "route", "Chancery": "covert"}.get(low, "deliver")
	var lv := 0
	for r in s.owned(p.pid):
		lv += r["level"]
	var base := {"regions": s.owned(p.pid).size(), "battle": p.bwins, "route": p.routes.size(), "levelup": lv,
		"expedition": p.discovery, "covert": p.covert_log.get("wins", 0), "peace": t}
	var need: int = {"deliver": 1, "regions": 2, "battle": 1, "route": 1, "levelup": 2, "peace": 3, "calm": 0, "expedition": 2, "covert": 1}[kind]
	var pt := {"est": low, "kind": kind, "base": base.get(kind, 0), "need": need, "due": t + 4, "vp": 1, "start": t}
	if kind == "deliver":
		var wants: Array = Content.table("ESTATE_WANTS").get(low, ["Grain"])
		pt["good"] = s.pick(wants) if not wants.is_empty() else "Grain"
		pt["need"] = 2
	p.petitions.append(pt)
	s.stat("petitions_posted")


# ------------------------------------------------------------------ Ministers
func minister_seats(p: PlayerState) -> int:
	var cities := s.owned(p.pid).filter(func(r): return r["imps"].has("City")).size()
	return 2 if cities >= 4 else 1


## The estate an Appoint Minister card would seat (highest Support at 5+, not yet seated), or "".
func minister_candidate(p: PlayerState) -> String:
	if p.ministers.size() >= minister_seats(p):
		return ""
	var best := ""
	for e in p.estates:
		if p.ministers.has(e) or support(p, e) < 5:
			continue
		if best == "" or support(p, e) > support(p, best):
			best = e
	return best


func seat_minister(p: PlayerState) -> bool:
	var e := minister_candidate(p)
	if e == "":
		return false
	p.ministers.append(e)
	s.stat("ministers")
	match e:
		"Merchants":
			p.extra_slots += 1
		"Chancery":
			p.v3["spy_cap"] = 1
	s.emit("minister", {"pid": p.pid, "text": "%s seats its %s as Minister (%s)" % [p.civ, e, MINISTER_POWER.get(e, "")]})
	return true


func ministers_round(p: PlayerState) -> void:
	for e in p.ministers:
		match e:
			"Nobility":
				if s.turn % 2 == 0:
					p.renown = mini(int(rules.q["renown_cap"]), p.renown + 1)
			"Industrialists":
				p.bonus_works += 1
			"Workers":
				p.stock["Grain"] = p.stock.get("Grain", 0.0) + 0.5
			"Army":
				for a in rules.mil.armies_of(p.pid):
					a["morale"] = minf(10.0, float(a["morale"]) + 1.0)
			"Clergy":
				if s.turn % 3 == 0:
					rules.remove_issue(p)


# ------------------------------------------------------------------ the 4th Energy: roads through your own estates
## Each road needs its estate in your nation at Support 3+. Earned roads last the game.
func roads_round(p: PlayerState) -> void:
	if not p.fourth.is_empty():
		return
	for e in p.estates:
		if support(p, e) < 3:
			continue
		if road_met(p, e):
			p.fourth[e] = true
			if p.first_four < 0:
				p.first_four = s.turn
			s.stat("fourth_" + e)
			s.stat("fourth_energy")
			s.emit("fourth", {"pid": p.pid, "text": "%s earns a 4th Energy (%s road)" % [p.civ, road_name(e)]})
			return


func road_name(e: String) -> String:
	return {"Crown": "Minister", "Nobility": "Imperial Court", "Industrialists": "Mass Production", "Workers": "Workers' Councils",
		"Academy": "Royal Society", "Merchants": "Chartered Company", "Army": "General Staff", "Admiralty": "Naval Ministry",
		"Clergy": "Synod's Blessing", "Chancery": "Bureau of Information"}.get(e, e + " road")


func road_need(e: String) -> String:
	return {"Crown": "Seat a Minister", "Nobility": "Own 4 Cities", "Industrialists": "3 Mines at tier 2+",
		"Workers": "6 territories at tier 2+, none in Unrest", "Academy": "2 University Towns at tier 3, or 3 finds and a first landing",
		"Merchants": "5 routes, 2 of them overseas or to old kingdoms", "Army": "Win a peace that gives you land",
		"Admiralty": "6 ships and a Coastal Battery, or 3 sea battles won", "Clergy": "Close a Rift, or hold 2 relics",
		"Chancery": "3 successful operations"}.get(e, "(your nation's own road)")


func road_met(p: PlayerState, e: String) -> bool:
	var owned: Array = s.owned(p.pid)
	match e:
		"Crown":
			return not p.ministers.is_empty()
		"Nobility":
			return owned.filter(func(r): return r["imps"].has("City")).size() >= 4
		"Industrialists":
			var n := 0
			for r in owned:
				if r["level"] < 2:
					continue
				for t in r["terr"]:
					if s.TTYPE.get(t, "") == "Mine":
						n += 1
			return n >= 3 or p.wonders.has("Grand Difference Engine")
		"Workers":
			var t2 := owned.filter(func(r): return r["level"] >= 2)
			var terr := 0
			for r in t2:
				terr += r["terr"].size()
			return terr >= 6 and not owned.any(func(r): return r["unrest"])
		"Academy":
			var uni := 0
			for r in owned:
				if r["level"] >= 3:
					for t in r["terr"]:
						if s.TTYPE.get(t, "") == "University Town":
							uni += 1
			return uni >= 2 or (p.discovery >= 3 and int(p.v3.get("landings", 0)) >= 1)
		"Merchants":
			var far := 0
			for rn in p.routes:
				if p.routes[rn] == "sea" or (s.regions.has(rn) and s.regions[rn]["owner"] < 0):
					far += 1
			return p.routes.size() >= 5 and far >= 2
		"Army":
			return bool(p.v3.get("peace_won", false))
		"Admiralty":
			var ships := 0
			for f in rules.mil.fleets_of(p.pid):
				ships += f["ships"].size()
			var bat := owned.any(func(r): return r["imps"].has("Coastal Battery"))
			return (ships >= 6 and bat) or int(p.v3.get("sea_wins", 0)) >= 3
		"Clergy":
			return int(p.v3.get("rifts", 0)) >= 1 or int(p.vp_src.get("Relics", 0)) >= 2
		"Chancery":
			return int(p.covert_log.get("wins", 0)) >= 3
	return false


# ------------------------------------------------------------------ the Bazaar
func bazaar_pool() -> Array:
	var pool: Array = Content.table("CARDS").keys().filter(func(c): return not c in ["Appoint Minister"])
	pool.sort()
	return pool


func bazaar_price(c: String) -> int:
	var cd: Array = Content.table("CARDS").get(c, [1, {}])
	return BAZAAR_PRICE[clampi(int(cd[0]) + (1 if cd[1].size() >= 3 else 0), 0, 3)]


## Refill to four; one stale card rotates out each round so the row moves.
func bazaar_round() -> void:
	if not on():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, s.turn, "bazaar"])
	var pool := bazaar_pool()
	if s.bazaar.size() >= 4:
		s.bazaar.remove_at(rng.randi_range(0, s.bazaar.size() - 1))
	for c in s.bazaar.duplicate():
		if int(s.stats.get("_bought_" + c, -1)) == s.turn:
			s.bazaar.erase(c)
	var guard := 0
	while s.bazaar.size() < 4 and guard < 50:
		guard += 1
		var c: String = pool[rng.randi_range(0, pool.size() - 1)]
		if not s.bazaar.has(c):
			s.bazaar.append(c)


func buy(p: PlayerState, c: String) -> bool:
	if not s.bazaar.has(c):
		return false
	var price := bazaar_price(c)
	if p.gold < price:
		return false
	p.gold -= price
	p.discard.append("C:" + c)
	s.stats["_bought_" + c] = s.turn
	s.stat("bazaar_bought")
	return true


# ------------------------------------------------------------------ Defensive Alliances
static func akey(a: int, b: int) -> String:
	return "%d|%d" % [mini(a, b), maxi(a, b)]


func allied(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a == b:
		return false
	var al = s.alliances.get(akey(a, b))
	return al != null and int(al["until"]) >= s.turn


func allies_of(pid: int) -> Array:
	var out: Array = []
	for p in s.players:
		if allied(pid, p.pid):
			out.append(p.pid)
	return out


func can_ally(a: int, b: int) -> bool:
	return a != b and not allied(a, b) and not rules.at_war(a, b) and s.get_rel(a, b) >= 7


## A proposal. A CPU accepts when relations are 7+ and it likes you; a human gets the offer as a choice.
func propose(p: PlayerState, b: int) -> bool:
	if not can_ally(p.pid, b):
		return false
	var q: PlayerState = s.players[b]
	if q.is_cpu:
		if Brain.opinion(q, p.pid) < 0.0 and s.get_rel(p.pid, b) < 9:
			s.stat("alliance_refused")
			return false
		form(p.pid, b)
		return true
	rules.decide(q, "alliance_offer", ["Accept", "Decline"], {"from": p.pid})
	return true


func form(a: int, b: int) -> void:
	s.alliances[akey(a, b)] = {"until": s.turn + 6, "since": s.turn}
	s.stat("alliances")
	s.emit("alliance", {"text": "%s and %s sign a Defensive Alliance (6 rounds)" % [s.players[a].civ, s.players[b].civ]})


func end_alliance(a: int, b: int, why: String) -> void:
	if s.alliances.erase(akey(a, b)):
		s.stat("alliance_ended_" + why)
		s.emit("alliance", {"text": "The alliance of %s and %s ends (%s)" % [s.players[a].civ, s.players[b].civ, why]})


## Upkeep: 1 Gold each per round; ends when the term runs out or relations fall below 5. CPUs seek pacts.
func alliances_round() -> void:
	for k in s.alliances.keys():
		var ab: PackedStringArray = k.split("|")
		var a := int(ab[0])
		var b := int(ab[1])
		if int(s.alliances[k]["until"]) < s.turn:
			s.alliances.erase(k)
			s.stat("alliance_expired")
			continue
		if s.get_rel(a, b) < 5:
			end_alliance(a, b, "relations")
			continue
		for x in [a, b]:
			s.players[x].gold = maxf(0.0, s.players[x].gold - 1.0)
	for p in s.players:
		if not p.is_cpu or allies_of(p.pid).size() >= 1:
			continue
		var best := -1
		for q in s.players:
			if q.pid != p.pid and can_ally(p.pid, q.pid) and q.is_cpu and allies_of(q.pid).is_empty():
				if best < 0 or s.get_rel(p.pid, q.pid) > s.get_rel(p.pid, best):
					best = q.pid
		if best >= 0 and hash([s.world_seed, s.turn, p.pid, "ally"]) % 4 == 0 and p.gold >= 3.0:
			propose(p, best)


## A war was declared on `target`: its allies are called. Stand Ready (or a CPU that likes the ally) joins at once;
## a CPU that likes the attacker more refuses (-2 Renown, alliance ends). Humans join by default.
func call_to_arms(attacker: int, target: int) -> void:
	for x in allies_of(target):
		if x == attacker or rules.at_war(x, attacker):
			continue
		var px: PlayerState = s.players[x]
		var refuse := px.is_cpu and s.get_rel(x, attacker) >= s.get_rel(x, target)
		if not px.is_cpu and px.v3.get("refuse_calls", false):
			refuse = true
		if refuse:
			px.renown = maxi(0, px.renown - 2)
			end_alliance(x, target, "call refused")
			s.stat("calls_refused")
			continue
		rules.mil.declare(px, attacker)
		s.wars[rules.mil.key(x, attacker)]["reason"] = "ally"
		s.stat("calls_answered")


# ------------------------------------------------------------------ Summit (called a round ahead; humans set a stance)
func call_summit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, s.turn, "summit_call"])
	var picks: Array = Rules.MEASURES.duplicate()
	for i in range(picks.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = picks[i]
		picks[i] = picks[j]
		picks[j] = tmp
	s.summit_call = {"measures": picks.slice(0, 2), "round": s.turn + 1}
	s.stat("summits_called")
	s.emit("summit_called", {"text": "A Summit is called for next round: %s" % " and ".join(s.summit_call["measures"])})


# ------------------------------------------------------------------ border disputes and same-hex settling
## Factors for a contest over territory t between a and b. Each point is an edge (about 8%).
func dispute_edge(t: String, a: int, b: int) -> int:
	var mh: MiniHex = s.mhex
	var e := 0
	var ha := 0
	var hb := 0
	for i in mh.hexes_of.get(t, []):
		var o: int = s.hown.get(i, -1)
		if o == a:
			ha += 1
		elif o == b:
			hb += 1
	e += clampi(ha - hb, -2, 2)
	for x in [[a, 1], [b, -1]]:
		var pid: int = x[0]
		for arm in rules.mil.armies_of(pid):
			if arm.get("ter", "") == t or (s.T.has(t) and s.T[t]["adj"].has(arm.get("ter", ""))):
				e += x[1]
				break
		for u in s.T.get(t, {}).get("adj", {}):
			if rules.t_owner(u) == pid:
				e += x[1]
				break
		if s.players[pid].stock.get("Grain", 0.0) >= 3.0:
			e += x[1]
	return clampi(e, -3, 3)


static func edge_odds(edge: int) -> float:
	return clampf(0.5 + 0.08 * edge, 0.1, 0.9)


## Territories nobody owns where two or more nations hold mini-hexes: [{t, a, b}].
func disputes() -> Array:
	var out: Array = []
	var mh: MiniHex = s.mhex
	if mh == null:
		return out
	var seen := {}
	for i in s.hown:
		var t: String = mh.tid[i]
		if seen.has(t) or t == "" or not s.T.has(t) or rules.t_owner(t) >= 0:
			continue
		seen[t] = true
		var cnt := {}
		for j in mh.hexes_of[t]:
			var o: int = s.hown.get(j, -1)
			if o >= 0:
				cnt[o] = cnt.get(o, 0) + 1
		if cnt.size() >= 2:
			var ks: Array = cnt.keys()
			ks.sort_custom(func(x, y): return cnt[x] > cnt[y])
			out.append({"t": t, "a": ks[0], "b": ks[1]})
	return out


## Fight out a dispute: the winner takes every claimed hex in it (and the territory if over half). The loser has a Grievance.
func contest(p: PlayerState, t: String, rival: int) -> bool:
	var odds := edge_odds(dispute_edge(t, p.pid, rival))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, s.turn, t, p.pid, rival, "dispute"])
	var won := rng.randf() < odds
	var win := p.pid if won else rival
	var lose := rival if won else p.pid
	var mh: MiniHex = s.mhex
	for j in mh.hexes_of[t]:
		if s.hown.get(j, -1) == lose:
			s.hown[j] = win
	var mine := 0
	for j in mh.hexes_of[t]:
		if s.hown.get(j, -1) == win:
			mine += 1
	if mine * 2 > mh.hexes_of[t].size():
		rules.tm.take_territory(s.players[win], t, "dispute")
	s.set_rel(lose, win, mini(s.get_rel(lose, win), 3))
	s.players[lose].v3["grievance"] = s.players[lose].v3.get("grievance", {})
	s.players[lose].v3["grievance"][win] = true
	s.stat("disputes_fought")
	s.emit("dispute", {"text": "Border dispute over %s: %s wins (%d%% odds)" % [t, s.players[win].civ, roundi(100 * (odds if won else 1.0 - odds))]})
	rules.sync_hexes()
	return won


## Claim Dispute card: contest your best-odds dispute.
func claim_dispute(p: PlayerState) -> bool:
	var best := {}
	var bo := -1.0
	for d in disputes():
		var rival := -1
		if d["a"] == p.pid:
			rival = d["b"]
		elif d["b"] == p.pid:
			rival = d["a"]
		if rival < 0:
			continue
		var o := edge_odds(dispute_edge(d["t"], p.pid, rival))
		if o > bo:
			bo = o
			best = {"t": d["t"], "r": rival}
	if best.is_empty():
		return false
	return contest(p, best["t"], best["r"])


## End of round: an army standing on a disputed territory forces the contest.
func disputes_round() -> void:
	for d in disputes():
		for pid in [d["a"], d["b"]]:
			var rival: int = d["b"] if pid == d["a"] else d["a"]
			if rules.mil.armies_of(pid).any(func(a): return a.get("ter", "") == d["t"]):
				contest(s.players[pid], d["t"], rival)
				break


# ------------------------------------------------------------------ double time and footprints
## Double time: +50% move this round, -1 morale, +1 weariness if at war. 1 Energy (free with Forced March).
func double_time(p: PlayerState, a: Dictionary, free := false) -> bool:
	if a.is_empty() or a["owner"] != p.pid or int(a.get("dt", -1)) == s.turn:
		return false
	if not free:
		if p.energy < 1:
			return false
		p.energy -= 1
	a["dt"] = s.turn
	a["morale"] = maxf(0.0, float(a["morale"]) - 1.0)
	for k in s.wars:
		var w: Dictionary = s.wars[k]
		if w["a"] == p.pid or w["b"] == p.pid:
			w["weary_" + str(p.pid)] = int(w.get("weary_" + str(p.pid), 0)) + 1
			break
	s.stat("double_time")
	return true


## Footprint in mini-hexes by formation (rulebook section 9).
static func footprint_size(a: Dictionary) -> int:
	var n: int = a["units"].size()
	match a.get("formation", "line"):
		"column":
			return 1
		"cordon":
			return clampi(n, 1, 8)
		"massed":
			return 1 if n <= 3 else 2
	return clampi(ceili(n / 2.0), 1, 3)


## The mini-hexes an army covers: grown out from the middle of its territory (cordon spreads along the border).
func footprint(a: Dictionary) -> Array:
	var mh: MiniHex = s.mhex
	var t: String = a.get("ter", "")
	if mh == null or not mh.hexes_of.has(t):
		return []
	var hx: Array = mh.hexes_of[t]
	var c := Vector2.ZERO
	for i in hx:
		c += mh.centre[i]
	c /= float(hx.size())
	var order: Array = hx.duplicate()
	if a.get("formation", "") == "cordon":
		var border := func(i: int) -> int:
			var k := 0
			for nb in MiniHex.neighbours(mh.keys[i]):
				var j: int = mh.index.get(nb, -1)
				if j >= 0 and mh.tid[j] != t:
					k += 1
			return k
		order.sort_custom(func(x, y): return border.call(x) > border.call(y))
	else:
		order.sort_custom(func(x, y): return mh.centre[x].distance_squared_to(c) < mh.centre[y].distance_squared_to(c))
	return order.slice(0, footprint_size(a))
