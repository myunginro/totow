## Estates and petitions, unrest and disposition, defection, war measures, city-state diplomacy, expeditions
## (port of the social and diplomatic parts of v8/game.py and growth.py).
class_name Society
extends RefCounted

var s: GameState
var rules: Rules


func _init(state: GameState, r: Rules) -> void:
	s = state
	rules = r


# ------------------------------------------------------------------ estates
func estates_round(p: PlayerState) -> void:
	var atwar := not rules.wars_of(p.pid).is_empty()
	if atwar:
		rules.est_add(p, "Merchants", -0.5)
		rules.est_add(p, "Army", 0.3)
	else:
		rules.est_add(p, "Clergy", 0.3)
		rules.est_add(p, "Workers", 0.3)
	var own := s.owned(p.pid)
	var circ := rules.mg.circles_of(p)
	rules.est_add(p, "Academy", 0.3 * circ.size())
	rules.est_add(p, "Clergy", -0.15 * circ.size())
	rules.est_add(p, "Admiralty", 0.3 * p.routes.values().filter(func(m): return m == "sea").size())
	rules.est_add(p, "Merchants", 0.2 * p.routes.size())
	rules.est_add(p, "Crown", -0.3 * own.filter(func(r): return r["unrest"]).size())
	rules.est_add(p, "Industrialists", 0.2 * own.filter(func(r): return r["tag"] == "Industrial" and r["level"] >= 2).size())
	var th: Array = rules.q["tree_at"]
	var EC: Dictionary = Content.table("ESTATE_CARDS")
	for e in p.estates:
		p.est[e] = p.est.get(e, 0.0) * 0.85
		if p.est[e] < -1.5:
			rules.add_issue(p, Content.table("ESTATE_ISSUE").get(e, "Scandal"))
			p.est[e] += 2.0
			s.stat("estate_crisis")
		while p.t(e) < 3 and p.stand.get(e, 0.0) >= float(th[p.t(e)]):
			p.tier[e] = p.t(e) + 1
			s.stat("tree_t%d" % p.tier[e])
			if p.tier[e] == 1:
				var opts: Array = EC.get(e, ["Ministry"])
				var pick = rules.decide(p, "estate_card", s.sample(opts, min(3, opts.size())), {"estate": e})
				if pick != null:
					p.discard.append("C:" + String(pick))
			elif p.tier[e] == 2:
				var best := rules.best_slot_region(p)
				if best != "":
					rules.draft_enhancement(p, best)
			else:
				rules.vp(p, "Capstones", 1)
				p.fourth["ministry"] = true
				s.emit("capstone", {"pid": p.pid, "text": "%s completes the %s tree" % [p.civ, e]})
	if s.turn % int(rules.q["offer_every"]) == 0:
		var pleased: Array = p.estates.filter(func(x): return p.est.get(x, 0.0) >= 1.5)
		if not pleased.is_empty():
			var e2: String = pleased[0]
			for x in pleased:
				if p.est[x] > p.est[e2]:
					e2 = x
			var have := {}
			for c in p.all_cards():
				if c.begins_with("C:"):
					have[c.substr(2)] = have.get(c.substr(2), 0) + 1
			var POL: Dictionary = Content.table("POLICIES")
			var pool: Array = EC[e2].filter(func(c): return have.get(c, 0) < 2 and not (POL.has(c) and p.policies.has(c)) and not (c == "Charter" and p.extra_slots >= 2))
			if pool.is_empty():
				pool = EC[e2]
			var pick2 = rules.decide(p, "estate_card", s.sample(pool, min(3, pool.size())), {"estate": e2})
			if pick2 != null:
				p.discard.append("C:" + String(pick2))
				s.stat("estate_offers")
	if not p.draft_q.is_empty():
		rules.draft_enhancement(p, p.draft_q.pop_front())


func petitions_round(p: PlayerState) -> void:
	var t := s.turn
	for pt in p.petitions.duplicate():
		if petition_met(p, pt):
			p.petitions.erase(pt)
			rules.vp(p, "Petitions", int(pt["vp"]))
			rules.est_add(p, pt["est"], 1.5)
			s.stat("petition_met")
			s.emit("petition", {"pid": p.pid, "text": "%s meets the %s petition (+%d VP)" % [p.civ, pt["est"], pt["vp"]]})
		elif t >= int(pt["due"]):
			p.petitions.erase(pt)
			rules.est_add(p, pt["est"], -1.0)
			s.stat("petition_lapsed")
	if t % 2 == 0 and p.petitions.size() < 2 and not p.estates.is_empty():
		var e: String = s.pick(p.estates)
		var kind := "deliver" if s.rng.randf() < 0.4 else ""
		if kind == "":
			kind = {"Nobility": "regions", "Army": "battle", "Merchants": "route", "Industrialists": "levelup", "Workers": "peace",
				"Clergy": "peace", "Academy": "expedition", "Crown": "calm", "Admiralty": "route", "Chancery": "covert"}.get(e, "calm")
		var hard := s.rng.randf() < 0.35
		var lv := 0
		for r in s.owned(p.pid):
			lv += r["level"]
		var base := {"regions": s.owned(p.pid).size(), "battle": p.bwins, "route": p.routes.size(), "levelup": lv,
			"expedition": p.discovery, "covert": p.covert_log.get("wins", 0), "peace": t}
		var need: int = {"deliver": 1, "regions": 2, "battle": 1, "route": 1, "levelup": 1, "peace": 3, "calm": 0, "expedition": 2, "covert": 1}[kind] \
			+ (1 if hard and kind != "route" and kind != "calm" and kind != "deliver" else 0)
		var pt := {"est": e, "kind": kind, "base": base.get(kind, 0), "need": need, "due": t + 4, "vp": 2 if hard else 1, "start": t}
		if kind == "deliver":
			pt["good"] = s.pick(Content.table("ESTATE_WANTS")[e])
			pt["need"] = 1 + int(hard)
		p.petitions.append(pt)


func petition_met(p: PlayerState, pt: Dictionary) -> bool:
	var k: String = pt["kind"]
	var goal: int = int(pt["base"]) + int(pt["need"])
	match k:
		"deliver":
			if p.stock.get(pt["good"], 0.0) >= pt["need"]:
				p.stock[pt["good"]] -= float(pt["need"])
				return true
			return false
		"regions":
			return s.owned(p.pid).size() >= goal
		"battle":
			return p.bwins >= goal
		"route":
			return p.routes.size() >= goal
		"levelup":
			var lv := 0
			for r in s.owned(p.pid):
				lv += r["level"]
			return lv >= goal
		"expedition":
			return p.discovery >= int(pt["base"]) + 2 * int(pt["need"])
		"covert":
			return p.covert_log.get("wins", 0) >= goal
		"peace":
			return s.turn >= int(pt["start"]) + int(pt["need"]) - 1 and s.turn - p.last_war >= int(pt["need"])
		"calm":
			return s.turn >= int(pt["due"]) - 1 and not s.owned(p.pid).any(func(r): return r["unrest"])
	return false


# ------------------------------------------------------------------ unrest, disposition, defection
func unrest_round() -> void:
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		var o: int = r["owner"]
		if o < 0 or not r["unrest"]:
			continue
		if s.turn - int(r["unrest_t"]) >= int(rules.q["unrest_riot"]):
			check_defection(r)
			if r["owner"] == o and r["unrest"]:
				if r["level"] > 1:
					r["level"] -= 1
				r["unrest"] = false
				s.stat("riots")
				s.emit("riot", {"pid": o, "text": "Riots in %s (%s): the region falls a tier" % [n, s.players[o].civ]})


func disposition_round() -> void:
	for k in s.disp.keys():
		s.disp[k] *= 0.9
		if abs(s.disp[k]) < 0.05:
			s.disp.erase(k)
	var CUL: Array = Content.table("CULTURAL")
	for p in s.players:
		var pull := 0.1 * (p.wonders.size() + s.owned(p.pid).filter(func(r): return CUL.has(r["rtype"]) and r["level"] >= 2).size())
		if pull <= 0:
			continue
		for n in rules.adj_owned(p.pid):
			var o: int = s.regions[n]["owner"]
			if o >= 0 and not rules.at_war(p.pid, o):
				s.dadd(n, p.pid, min(0.5, pull))


func check_defection(r: Dictionary) -> void:
	var o: int = r["owner"]
	if o < 0 or r["kind"] == "capital":
		return
	if not rules.mil.army_at(r["name"], o).is_empty():
		return
	var best := -1
	var bv := -99.0
	for qp in s.players:
		var qid := qp.pid
		if qid == o or rules.at_war(o, qid):
			continue
		if not Array(r["adj"]).any(func(n): return s.regions[n]["owner"] == qid):
			continue
		var v := s.dget(r["name"], qid) + (1.0 if qp.claims.has(r["name"]) else 0.0)
		if v >= float(rules.q["defect_at"]) and v > bv:
			bv = v
			best = qid
	if best >= 0:
		rules.take(s.players[best], r["name"], "defect")
		r["unrest"] = false
		s.set_rel(o, best, min(s.get_rel(o, best) - 2, 2))
		s.stat("defections")


# ------------------------------------------------------------------ war measures
func war_measures_all() -> void:
	for p in s.players:
		war_measures_round(p)


func war_measures_round(p: PlayerState) -> void:
	var wars: Array = []
	for k in s.wars:
		var w: Dictionary = s.wars[k]
		if w["a"] == p.pid or w["b"] == p.pid:
			wars.append(w)
	for t0 in p.bonds.duplicate():
		if t0 <= s.turn:
			p.bonds.erase(t0)
			rules.add_issue(p, "Debt Due")
	if p.policies.has("Total War"):
		if not wars.is_empty():
			for e in p.estates:
				if e != "Army":
					rules.est_add(p, e, -0.4)
		else:
			p.policies.erase("Total War")
			rules.add_issue(p, "Debt Due")
			rules.add_issue(p, "Debt Due")
	if wars.is_empty():
		return
	var dur := 0
	for w in wars:
		dur = max(dur, s.turn - int(w["start"]))
	if dur < 3 or s.turn - p.last_offer < 2:
		return
	var squeeze := 0.0
	for g in p.front_short:
		squeeze += p.front_short[g]
	var tier := 3 if (dur >= 7 or squeeze >= 1.2) else (2 if (dur >= 5 or squeeze >= 0.5) else 1)
	var WM: Dictionary = Content.table("WAR_MEASURES")
	var CARDS: Dictionary = Content.table("CARDS")
	var pool: Array = []
	for t in range(1, tier + 1):
		for c in WM[str(t)]:
			if CARDS.has(c) and CARDS[c][1].has("policy") and p.policies.has(CARDS[c][1]["policy"]):
				continue
			pool.append(c)
	var c2: Array = pool.filter(func(c): return c != "Sell the Colonies" or not rules.overseas(p).is_empty())
	if not c2.is_empty():
		pool = c2
	var offer := s.sample(pool, min(3, pool.size()))
	p.last_offer = s.turn
	s.stat("war_offers")
	var pick = rules.decide(p, "war_measure", offer, {})
	if pick != null:
		p.discard.append("C:" + String(pick))
		s.stat("war_measures_taken")


# ------------------------------------------------------------------ city-states
func envoy_target_default(p: PlayerState):
	var best = null
	var bv := -99.0
	for k in s.minors:
		if annex_ready(p, k):
			return k
		var v := s.get_rel(p.pid, k)
		if v >= 9:
			continue
		var sc: float = v + (2 if v >= 5 and v < 7 else 0)
		if sc > bv:
			bv = sc
			best = k
	return best


func envoy(p: PlayerState, target, amt: int = 1) -> void:
	var t = target if target != null else envoy_target_default(p)
	if t == null:
		return
	if t is String and try_annex(p, t):
		return
	var bonus := 1 if (p.perks.has("porte") and t is String and s.turn % 2 == 0) else 0
	s.set_rel(p.pid, t, s.get_rel(p.pid, t) + amt + bonus)
	s.stat("envoys")
	if t is String and s.get_rel(p.pid, t) >= 6 and int(p.cs_cool.get(t, -9)) <= s.turn - 4:
		p.cs_cool[t] = s.turn
		cs_offer(p, t)
	var key := "%d|%s" % [p.pid, t]
	if t is String and s.get_rel(p.pid, t) >= 7 and not s.cs_allied.has(key):
		s.cs_allied[key] = s.turn
		s.stat("cs_alliances")
		s.emit("alliance", {"pid": p.pid, "text": "%s allies with %s" % [p.civ, t]})
		var best := ""
		for r in s.owned(p.pid):
			if r["enh"].size() < 5 and (best == "" or r["level"] > s.regions[best]["level"]):
				best = r["name"]
		if best != "":
			rules.draft_enhancement(p, best, true)


func cs_offer(p: PlayerState, k: String) -> void:
	var kind := "kingdom"
	var info = s.minor_info.get(k, {})
	if info is Dictionary:
		kind = {"mercantile": "mercantile", "militarist": "militarist"}.get(info.get("pers", "kingdom"), "kingdom")
	var opts: Array = Content.table("CS_OFFERS")[kind]
	var pick = rules.decide(p, "cs_offer", opts, {"minor": k})
	if pick != null:
		apply_cs_offer(p, k, String(pick))


func apply_cs_offer(p: PlayerState, k: String, offer: String) -> void:
	s.stat("cs_offer_" + offer)
	var mr: Array = s.region_names.filter(func(n): return s.regions[n]["npc"] == k)
	match offer:
		"trade_deal":
			var src := ""
			for n in mr:
				if s.regions[n]["good"] != "" and not p.routes.has(n):
					src = n
					break
			if src != "":
				if p.routes.size() < rules.econ.route_slots(p) + 1:
					p.routes[src] = "land"
				p.stock[s.regions[src]["good"]] = p.stock.get(s.regions[src]["good"], 0.0) + 2
		"mercenaries":
			if p.gold >= 4:
				p.gold -= 4
				rules.add_unit(p, "Jager")
				rules.add_unit(p, "Jager")
		"quest":
			p.cs_quests.append({"minor": k, "due": s.turn + 4, "base": p.bwins + p.discovery})


func cs_quests_round(p: PlayerState) -> void:
	for qd in p.cs_quests.duplicate():
		if p.bwins + p.discovery >= int(qd["base"]) + 2:
			p.cs_quests.erase(qd)
			rules.vp(p, "City-state quests", 1)
			s.set_rel(p.pid, qd["minor"], s.get_rel(p.pid, qd["minor"]) + 2)
		elif s.turn >= int(qd["due"]):
			p.cs_quests.erase(qd)
			s.set_rel(p.pid, qd["minor"], s.get_rel(p.pid, qd["minor"]) - 1)


func annex_cost(k: String) -> float:
	var n := s.region_names.filter(func(x): return s.regions[x]["npc"] == k and s.regions[x]["owner"] == -1).size()
	return float(rules.q["annex_gold"]) + float(rules.q["annex_per"]) * n


func annex_ready(p: PlayerState, k: String) -> bool:
	var key := "%d|%s" % [p.pid, k]
	if not s.cs_allied.has(key) or not s.minors.has(k):
		return false
	return s.turn - int(s.cs_allied[key]) >= int(rules.q["annex_rounds"]) and s.get_rel(p.pid, k) >= int(rules.q["annex_rel"]) - 1 and p.gold >= annex_cost(k)


func try_annex(p: PlayerState, k: String) -> bool:
	if not annex_ready(p, k) or s.get_rel(p.pid, k) < int(rules.q["annex_rel"]):
		return false
	var regs: Array = s.region_names.filter(func(x): return s.regions[x]["npc"] == k and s.regions[x]["owner"] == -1)
	if regs.is_empty():
		return false
	p.gold -= annex_cost(k)
	for rn in regs:
		var g0: bool = not s.regions[rn]["garrison"].is_empty()
		rules.take(p, rn, "annex")
		s.regions[rn]["lean"] = null
		if g0:
			rules.add_unit(p, "Conscripts", s.regions[rn])
	s.minors.erase(k)
	s.stat("cs_annexed")
	s.emit("annex", {"pid": p.pid, "text": "%s annexes the city-state %s (%d regions)" % [p.civ, k, regs.size()]})
	return true


# ------------------------------------------------------------------ expeditions
func expedition(p: PlayerState, free: bool = false) -> void:
	if not free:
		if p.gold < 4:
			return
		p.gold -= 4
	p.discovery += 2
	s.stat("expeditions")
	if s.owned(p.pid).any(func(r): return r["landmark"] == "The Hole into the Dark"):
		rules.mg.delve(p)
		return
	var u0 := s.rng.randf()
	if u0 < 0.06:
		p.hedge += 2
		_find(p, "a hedge wizard joins you")
		return
	if u0 < 0.09:
		rules.add_unit(p, "Giant")
		_find(p, "a giant for hire")
		return
	var u := s.rng.randf()
	if u < 0.35:
		var card: String = s.pick(["Lost Library", "Alchemist's Gold", "Old Map", "Mercenary Band", "Folded Hour", "Cargo Hold"])
		p.discard.append("C:" + card)
		_find(p, "a find: " + card)
	elif u < 0.42:
		p.spies = min(int(rules.q["spy_cap"]), p.spies + 1)
		_find(p, "an informant (+1 spy)")
	elif u < 0.5 and rules.mg.seek_circle(p, 1.0, rules.adj_owned(p.pid) + s.owned_names(p.pid)):
		_find(p, "a hidden circle")
	elif u < 0.6:
		var ar := rules.mil.armies_of(p.pid)
		if not ar.is_empty() and p.legends < 2:
			ar[0]["units"].append({"t": "Legend", "hp": 10.0, "xp": 0})
			p.legends += 1
			_find(p, "a living legend")
	elif u < 0.66:
		var k: int = s.pick(rules.q["relic_vp"])
		rules.vp(p, "Relics", k)
		_find(p, "a relic (+%d VP)" % k)
	elif u < 0.87:
		rules.add_issue(p, "Fey Debt")
		_find(p, "a fey bargain (Fey Debt)")
	elif u < 0.93:
		p.gold = min(float(rules.q["gold_cap"]), p.gold + 3)
		_find(p, "treasure (+3 Gold)")
	else:
		if not rules.colony_encounter(p):
			p.gold = min(float(rules.q["gold_cap"]), p.gold + 3)


func _find(p: PlayerState, what: String) -> void:
	s.emit("expedition", {"pid": p.pid, "text": "%s's expedition: %s" % [p.civ, what]})
