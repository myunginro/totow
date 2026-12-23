## Armies, garrisons, battles, wars and peace, front supply, fleets, naval battle and pirates
## (port of the v0.8 military parts of game.py, supply.py and navy.py).
class_name Military
extends RefCounted

const PIRATE := -2
const ARMY_CAP := 8
const FLEET_CAP := 8
const GENERIC_UNITS := ["Levy", "Conscripts", "Jager", "Uhlans", "Grenadiers", "Cuirassiers", "Artillery", "Landship"]
const GENERIC_SHIPS := ["Frigate", "Steam Corvette", "Ship of the Line", "Monitor", "Ironclad"]

var s: GameState
var rules: Rules
var _next_id := 1


func _init(state: GameState, r: Rules) -> void:
	s = state
	rules = r


# ------------------------------------------------------------------ definitions
func unit_def(t: String) -> Dictionary:
	var d = Content.table("UNIT_DEFS").get(t)
	if d == null:
		d = Content.table("NATIONAL_LAND").get(t, {})
	return d


func ship_def(t: String) -> Dictionary:
	return Content.table("SHIPS").get(t, {})


func flag(t: String, f: String) -> bool:
	var d := unit_def(t)
	if d.is_empty():
		d = ship_def(t)
	return bool(d.get(f, false))


func power(units: Array) -> float:
	var pw: Dictionary = Content.table("UNITS")
	var t := 0.0
	for u in units:
		t += float(pw.get(u["t"], 3)) * float(u["hp"]) / 10.0
	return t


## When a unit can first be raised (round), from its definition.
func unit_gate(t: String) -> int:
	var d := unit_def(t)
	if d.is_empty():
		d = ship_def(t)
	return int(d.get("gate", 1))


## v3 rosters: the nation's share of the common pool plus its national units, each from its first round.
func _roster(p: PlayerState, sea: bool) -> Array[String]:
	var N: Dictionary = Content.table("NATIONS").get(p.civ, {})
	var out: Array[String] = []
	for t in N.get("common", []) + N.get("national", []):
		var is_ship = Content.table("SHIPS").has(t)
		if is_ship != sea or s.turn < unit_gate(t):
			continue
		var d := ship_def(t) if is_ship else unit_def(t)
		if d.get("horror", false) or d.get("aircraft", false) or (is_ship and d.get("civil", false)):
			continue                      # called or flown by national rules not built yet; transports are separate
		if d.get("mage", 0) and t == "Battle Wizards" and rules.mg.circles_of(p).is_empty():
			continue
		if d.get("rail_only", false) and not s.owned(p.pid).any(func(r): return r["rail"]):
			continue
		out.append(t)
	return out


func available_units(p: PlayerState) -> Array[String]:
	if Content.table("NATIONS").get(p.civ, {}).has("common"):
		return _roster(p, false)
	var out: Array[String] = []
	for t in GENERIC_UNITS:
		if t == "Landship" and s.turn < 10:
			continue
		if t in ["Cuirassiers", "Grenadiers"] and s.turn < 4:
			continue
		out.append(t)
	for t in Content.table("NATION_UNITS").get(p.civ, []):
		if Content.table("NATIONAL_LAND").has(t):
			out.append(t)
	if p.perks.has("cavalry") and not out.has("Cuirassiers"):
		out.append("Cuirassiers")
	if not rules.mg.circles_of(p).is_empty():
		out.append("Battle Wizards")
	return out


func available_ships(p: PlayerState) -> Array[String]:
	if Content.table("NATIONS").get(p.civ, {}).has("common"):
		return _roster(p, true)
	var out: Array[String] = []
	for t in GENERIC_SHIPS:
		if t == "Steam Corvette" and s.turn < 5:
			continue
		if t in ["Ironclad", "Monitor"] and s.turn < 10:
			continue
		out.append(t)
	for t in Content.table("NATION_UNITS").get(p.civ, []):
		if Content.table("SHIPS").has(t) and not ship_def(t).get("civil", false):
			out.append(t)
	return out


func build_cost(t: String) -> Array:
	var d := unit_def(t)
	if d.is_empty():
		d = ship_def(t)
	var b: Array = d.get("build", [3, {}])
	return [float(b[0]), b[1] if b.size() > 1 else {}, int(b[2]) if b.size() > 2 else 0]


# ------------------------------------------------------------------ garrisons
func init_garrisons() -> void:
	s.wars = {}
	s.truces = {}
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		r["garrison"] = []
		match r["kind"]:
			"gp":
				r["garrison"] = [_u("Conscripts"), _u("Conscripts"), _u("Conscripts"), _u("Grenadiers")]
			"kingdom", "militarist":
				if r["seat"]:
					r["garrison"] = [_u("Conscripts"), _u("Conscripts"), _u("Levy")]
					if r["kind"] == "militarist":
						r["garrison"].append(_u("Jager"))
				else:
					r["garrison"] = [_u("Levy"), _u("Conscripts")]
			"lordship":
				if r["owner"] == -1:
					r["garrison"] = [_u("Levy"), _u("Levy")]
	for p in s.players:
		var a := new_army(p.pid, p.capital)
		a["units"] = [_u("Conscripts"), _u("Conscripts"), _u("Levy")]


func _u(t: String) -> Dictionary:
	return {"t": t, "hp": 10.0, "xp": 0}


## Defenders of a region with no army in it.
func defenders(r: Dictionary) -> Array:
	var o: int = r["owner"]
	if o >= 0:
		var a := army_at(r["name"], o)
		if not a.is_empty():
			return a["units"]
		if r["garrison"].is_empty():
			for i in int(r["level"]):
				r["garrison"].append(_u("Levy"))
			if r["imps"].has("Fort") or r["kind"] == "capital":
				r["garrison"].append(_u("Conscripts"))
	return r["garrison"]


# ------------------------------------------------------------------ armies
func new_army(pid: int, rn: String) -> Dictionary:
	var a := {"id": _next_id, "owner": pid, "reg": rn, "units": [], "morale": 7.0, "last": rn, "rest": -1, "acted": -1, "works": 0,
		"general": rules.pick_general(pid, _next_id), "formation": "line", "formation_next": "line"}
	_next_id += 1
	s.armies.append(a)
	if rules.tm.on():
		rules.tm.t_sync()
	return a


func armies_of(pid: int) -> Array:
	return s.armies.filter(func(a): return a["owner"] == pid and not a["units"].is_empty())


func army_at(rn: String, pid: int = -99) -> Dictionary:
	for a in s.armies:
		if a["reg"] == rn and not a["units"].is_empty() and (pid == -99 or a["owner"] == pid):
			return a
	return {}


func dist(a: String, b: String, cap: int = 8) -> int:
	if a == b:
		return 0
	var seen := {a: true}
	var fr: Array = [a]
	for d in range(1, cap + 1):
		var nx: Array = []
		for x in fr:
			for n in s.regions[x]["adj"]:
				if n == b:
					return d
				if not seen.has(n):
					seen[n] = true
					nx.append(n)
		fr = nx
	return cap + 1


## The army a new unit raised at r joins (nearest own army within 6 steps with room), or {} for a new one.
func muster_target(p: PlayerState, r: Dictionary) -> Dictionary:
	var best := {}
	var bd := 7
	for a in armies_of(p.pid):
		if a["units"].size() >= ARMY_CAP:
			continue
		var d := dist(r["name"], a["reg"], 6)
		if d < bd:
			bd = d
			best = a
	return best


func muster_cost(p: PlayerState, r: Dictionary, t: String) -> float:
	var a := muster_target(p, r)
	var d := 0 if a.is_empty() else dist(r["name"], a["reg"], 6)
	if flag(t, "rail_muster") and r["rail"]:
		d = 0
	var ind: float = build_cost(t)[0]
	if p.policies.has("Conscription Act") and t in ["Levy", "Conscripts", "Veche Militia", "Askari"]:
		ind /= 2.0
	return ind + d


func can_muster(p: PlayerState, r: Dictionary, t: String) -> bool:
	if p.works < muster_cost(p, r, t):
		return false
	if p.mages < build_cost(t)[2]:
		return false
	var goods: Dictionary = build_cost(t)[1]
	for g in goods:
		if p.stock.get(g, 0.0) < float(goods[g]):
			return false
	return true


func muster(p: PlayerState, r: Dictionary, t: String) -> bool:
	if not can_muster(p, r, t):
		return false
	p.works -= muster_cost(p, r, t)
	var users: int = build_cost(t)[2]
	if users > 0:
		p.mages -= users
		rules.mg.magic_use(p, "wizards", r["name"])
	var goods: Dictionary = build_cost(t)[1]
	for g in goods:
		p.stock[g] -= float(goods[g])
	var a := muster_target(p, r)
	if a.is_empty():
		a = new_army(p.pid, r["name"])
	a["units"].append(_u(t))
	s.stat("mustered")
	s.emit("muster", {"pid": p.pid, "region": a["reg"], "text": "%s raises %s" % [p.civ, t]})
	return true


func can_act(a: Dictionary) -> bool:
	if a["acted"] == s.turn or a["rest"] >= s.turn:
		return false
	if rules.ter.on():
		rules.ter.refresh_mp(a)
		return a["mp"] > 0.0 or not a["moved"]
	return true


## Moving ignores the rest after a battle (rest only stops attacks and raids), as in the reference rules.
func can_move(a: Dictionary) -> bool:
	if a["acted"] == s.turn:
		return false
	if rules.ter.on():
		rules.ter.refresh_mp(a)
		return a["mp"] > 0.0 or not a["moved"]
	return true


## Where an army may step: own land, empty land, or allied ground with no other army.
func move_targets(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var nbs: PackedStringArray = s.regions[a["reg"]].get("padj", s.regions[a["reg"]]["adj"]) if rules.ter.on() else s.regions[a["reg"]]["adj"]
	for n in nbs:
		var r: Dictionary = s.regions[n]
		if (r["owner"] == a["owner"] or rules.free_wild(n)) and army_at(n, a["owner"]).is_empty():
			var hostile := army_at(n)
			if hostile.is_empty() or hostile["owner"] == a["owner"]:
				out.append(n)
	out.sort()
	return out


## What an army may attack: other nations' land, city-states, great powers, lordships, or a hostile army on empty land.
func attack_targets(p: PlayerState, a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for n in s.regions[a["reg"]]["adj"]:
		var r: Dictionary = s.regions[n]
		if rules.ter.on() and rules.ter.attack_reach(a, n, false) == "":
			continue
		var o: int = r["owner"]
		if o == p.pid:
			continue
		if o >= 0:
			if truce(p.pid, o):
				continue
			out.append(n)
		elif r["kind"] in ["kingdom", "militarist", "lordship", "gp"]:
			out.append(n)
		elif r["kind"] == "wild":
			var h := army_at(n)
			if not h.is_empty() and h["owner"] != p.pid and at_war(p.pid, h["owner"]):
				out.append(n)
	out.sort()
	return out


func move_army(a: Dictionary, to: String) -> bool:
	if not can_move(a) or not move_targets(a).has(to):
		return false
	var from: String = a["reg"]
	if rules.ter.on():
		# walk territory by territory until we stand in `to` or run out of move points
		var moved := false
		for _i in 8:
			if a["reg"] == to or not rules.ter.terrain_move(a, to):
				break
			moved = true
			if a["mp"] <= 0.0:
				break
		if not moved:
			return false
		s.stat("army_moves")
		var txt := "%s marches %s -> %s" % [s.players[a["owner"]].civ, from, a["reg"]] if a["reg"] != from else "%s's army redeploys in %s (%s)" % [s.players[a["owner"]].civ, from, s.TT.get(a["ter"], "")]
		s.emit("move", {"pid": a["owner"], "minor": true, "text": txt})
		return true
	a["reg"] = to
	a["acted"] = s.turn
	s.stat("army_moves")
	s.emit("move", {"pid": a["owner"], "minor": true, "text": "%s marches %s -> %s" % [s.players[a["owner"]].civ, from, to]})
	return true


## Attack costs 1 Energy. Declares war on a nation if needed. Returns the battle result, or {} if not allowed.
func attack(p: PlayerState, a: Dictionary, target: String, storm: bool = false, landing: bool = false) -> Dictionary:
	var cost := int(rules.q["attack_cost"]) + (1 if storm or landing else 0)
	if bool(rules.q.get("v3_war", true)) and not rules.march_declares(p, target):
		return {}
	if not can_act(a) or p.energy < cost or (not landing and not attack_targets(p, a).has(target)):
		return {}
	var tr: Dictionary = s.regions[target]
	var o: int = tr["owner"]
	if o >= 0 and not at_war(p.pid, o):
		if truce(p.pid, o):
			return {}
		declare(p, o, target)
	if o < 0 and tr["npc"] != "" and tr["kind"] in ["kingdom", "militarist"]:
		for x in s.players:
			if x.pid != p.pid and s.get_rel(x.pid, tr["npc"]) >= 7:
				s.set_rel(x.pid, p.pid, s.get_rel(x.pid, p.pid) - 2)
		s.set_rel(p.pid, tr["npc"], 1)
	p.energy -= cost
	a["acted"] = s.turn
	var darmy := army_at(target, o) if o >= 0 else {}
	if o < 0 and tr["kind"] == "wild":
		darmy = army_at(target)
	var dunits: Array = darmy["units"] if not darmy.is_empty() else defenders(tr)
	var terr := Battle.terrain_of(tr)
	var river := false
	if rules.tm.on():
		rules.tm.attack_tid = ""
	if rules.ter.on() and not landing:
		var reach := rules.ter.attack_reach(a, target, true)
		if reach != "":
			rules.tm.attack_tid = reach
			var e := Terrain.ekey(a["ter"], reach)
			river = s.rivers.has(e) and not rules.ter.bridged(e, p)
			if terr not in ["fort", "city"]:
				terr = Terrain.BATTLE[s.TT[reach]]
		a["mp"] = 0.0
	s.stat("battle_terr_" + terr)
	var siege: bool = terr in ["fort", "city"]
	if storm:
		s.stat("storms")
	var fighting: Array = a["units"].filter(func(u): return not (p.fuel_short and flag(u["t"], "engine")))
	var benched: Array = a["units"].filter(func(u): return p.fuel_short and flag(u["t"], "engine"))
	if fighting.is_empty():
		return {}
	var hp_a := 0.0
	var hp_d := 0.0
	for u in fighting:
		hp_a += float(u["hp"])
	for u in dunits:
		hp_d += float(u["hp"])
	var est: float = hp_a / max(1.0, hp_d)
	var stance := "hold"
	if not darmy.is_empty():
		if est >= (2.4 if siege else 1.8):
			stance = "delay"
		elif est <= 1.1 and darmy["morale"] >= 7:
			stance = "counter"
	var lvl: int = darmy.get("works", 0) if not darmy.is_empty() else 0
	var edge := (1 if p.mob >= 3 else 0) + (1 if p.ballistics else 0)
	for u in fighting:
		if unit_def(u["t"]).get("edge", false):
			edge += 1
			break
	if p.steel_short and fighting.any(func(u): return flag(u["t"], "guns")):
		edge -= 1
	if landing and not fighting.all(func(u): return flag(u["t"], "marine")):
		edge -= 1
		s.stat("landings")
	if p.policies.has("The Mathematics of Artillery") and fighting.any(func(u): return u["t"] == "Artillery"):
		edge += 1
	if river:
		edge -= 1
		s.stat("river_assaults")
	var dm: float = (darmy["morale"] if not darmy.is_empty() else 6.0) + (1.0 if siege and not storm else 0.0) + 0.5 * lvl + (1.0 if river else 0.0)
	if o >= 0 and s.players[o].perks.has("fastness") and terr != "open":
		dm += 1.5
	if not tr["seas"].is_empty():
		dm -= bombard_bonus(p, tr)
	if siege and p.blast:
		dm -= 2
		p.blast = false
	if tr["landmark"] == "The Ancient Wall":
		dm += 2
		terr = "fort"
	edge += rules.army_edge(a, true)
	if not darmy.is_empty():
		edge -= rules.army_edge(darmy, false)
		dm += rules.army_def_morale(darmy)
	s.stat("battles_f_" + str(a.get("formation", "line")))
	var out := Battle.resolve(fighting, dunits, s.rng, {"terrain": terr, "edge": edge, "att_morale": a["morale"],
		"def_morale": dm, "def_stance": stance, "rounds": (8 if storm else 5) if siege else 8, "works": lvl})
	rules.ter.battle_wear(a, darmy, tr)
	a["units"] = fighting.filter(func(u): return u["hp"] > 1.0) + benched
	if not darmy.is_empty():
		darmy["units"] = darmy["units"].filter(func(u): return u["hp"] > 1.0)
	else:
		tr["garrison"] = dunits.filter(func(u): return u["hp"] > 1.0)
	a["rest"] = s.turn + 1
	s.stat("battles")
	var w := war(p.pid, o) if o >= 0 else {}
	var who: String = "the garrison" if o < 0 else s.players[o].civ
	a["works"] = 0
	if out["result"] == "att_win":
		p.bwins += 1
		if not w.is_empty():
			w["score"][str(p.pid)] += 1 + 3 + (4 if tr["kind"] == "capital" else 0)
			if not w["occ"][str(p.pid)].has(target):     # a set in the reference rules: one holding counts once
				w["occ"][str(p.pid)].append(target)
		var gd: String = tr["good"]
		if bool(rules.q["spoils"]) and gd != "":
			var loot: float = 2.0 * tr["level"]
			if o >= 0:
				var lp: PlayerState = s.players[o]
				var kk: float = min(2.0, lp.stock.get(gd, 0.0))
				lp.stock[gd] -= kk
				loot += kk
			p.stock[gd] = p.stock.get(gd, 0.0) + loot
		if bool(rules.q["spoils"]):
			p.gold = min(float(rules.q["gold_cap"]), p.gold + 2.0 * tr["level"])
		if rules.tm.on():
			rules.tm.take_whole = out.get("margin", "") == "decisive" and bool(rules.q.get("decisive_whole", true))
			rules.tm.take_n = int(rules.q.get("conquest_terr", 1))
		rules.take(p, target, "conquest")
		rules.tm.take_whole = false
		rules.tm.take_n = 0
		p.cur["conquered"] = true
		if rules.tm.on() and s.T.has(rules.tm.attack_tid) and s.regions[s.T[rules.tm.attack_tid]["h"]]["owner"] == p.pid:
			a["ter"] = rules.tm.attack_tid
			a["reg"] = s.T[a["ter"]]["h"]
		else:
			a["reg"] = rules.tm.resolve(target) if rules.tm.on() else target
		rules.remove_issue(p, "Nationalist Surge")
		if not darmy.is_empty() and o < 0:
			darmy["units"] = []
		s.stat("conquests")
		s.emit("battle", {"pid": p.pid, "region": target, "text": "%s takes %s from %s (%s)" % [p.civ, target, who, out["margin"]]})
	else:
		if not w.is_empty() and o >= 0:
			w["score"][str(o)] += 1
		if o >= 0:
			s.players[o].bwins += 1
		s.emit("battle", {"pid": p.pid, "region": target, "text": "%s is repulsed at %s by %s" % [p.civ, target, who]})
	return out


## An army that spends a whole round on empty land annexes it (once every 2 rounds).
func army_claims(p: PlayerState) -> void:
	if p.claim_t > s.turn:
		return
	for a in armies_of(p.pid):
		var rn: String = a["reg"]
		if rules.free_wild(rn) and a["last"] == rn:
			var h := army_at(rn)
			if not h.is_empty() and h["owner"] != p.pid:
				continue
			if rules.tm.on():
				rules.tm.claim_tid = a.get("ter", "")
				rules.tm.take_whole = bool(rules.q.get("claim_whole", true))
			rules.take(p, rn, "claim")
			rules.tm.take_whole = false
			rn = rules.tm.resolve(rn) if rules.tm.on() else rn
			s.regions[rn]["restless"] = true
			p.claim_t = s.turn + int(Content.rule("claim_cd"))
			return


# ------------------------------------------------------------------ wars
func key(a: int, b: int) -> String:
	return "%d_%d" % [min(a, b), max(a, b)]


func at_war(a: int, b: int) -> bool:
	return a >= 0 and b >= 0 and s.wars.has(key(a, b))


func war(a: int, b: int) -> Dictionary:
	return s.wars.get(key(a, b), {})


func wars_of(pid: int) -> Array[int]:
	var out: Array[int] = []
	for q in s.players:
		if q.pid != pid and at_war(pid, q.pid):
			out.append(q.pid)
	return out


func truce(a: int, b: int) -> bool:
	return int(s.truces.get(key(a, b), -1)) >= s.turn


func reason(p: PlayerState, q: int, rname: String) -> String:
	if p.claims.has(rname) and p.claims[rname][0] == q:
		return "claim"
	if s.get_rel(p.pid, q) <= 2:
		return "grievance"
	if rname != "" and s.dget(rname, p.pid) >= 2:
		return "liberation"
	for x in s.players:
		if x.pid != p.pid and x.pid != q and at_war(x.pid, q) and s.get_rel(p.pid, x.pid) >= 7:
			return "ally"
	return ""


func declare(p: PlayerState, q: int, rname: String = "") -> void:
	var rs := reason(p, q, rname)
	var half := 0.5 if rs != "" else 1.0
	var border := {}
	for mm in s.owned_names(p.pid):
		for n in s.regions[mm]["adj"]:
			border[n] = true
	for xp in s.players:
		var x := xp.pid
		if x == p.pid or x == q:
			continue
		var rxq := s.get_rel(x, q)
		var d := 0
		if not (at_war(x, q) or rxq <= 3):
			if rxq >= 7:
				d = -3
			elif s.owned_names(x).any(func(n): return border.has(n)):
				d = -2
			else:
				d = -1
		d = roundi(d * half)
		if d != 0:
			s.set_rel(x, p.pid, s.get_rel(x, p.pid) + d)
	s.set_rel(p.pid, q, min(s.get_rel(p.pid, q), 2))
	Brain.remember(rules, q, p.pid, "declared war on us", -3.0 if rs == "" else -1.5)
	rules.est_add(p, "Merchants", -1.5)
	rules.est_add(p, "Army", 1)
	rules.est_add(p, "Crown", 0.5 if rs != "" else -0.5)
	if rs == "" and s.rng.randf() < 0.5:
		rules.add_issue(s.players[q], "Nationalist Surge")
	s.wars[key(p.pid, q)] = {"reason": rs,"a": p.pid, "b": q, "start": s.turn, "att": p.pid,
		"score": {str(p.pid): 0.0, str(q): 0.0}, "occ": {str(p.pid): [], str(q): []}, "prev": {str(p.pid): 0.0, str(q): 0.0}}
	s.stat("wars_declared")
	s.first("war")
	if rules.s3 != null and rules.s3.on():
		rules.s3.call_to_arms(p.pid, q)
	s.emit("war", {"pid": p.pid, "target": q, "text": "%s declares war on %s%s" % [p.civ, s.players[q].civ, (" (" + rs + ")") if rs != "" else ""]})


func war_round() -> void:
	for k in s.wars.keys():
		var w: Dictionary = s.wars[k]
		s.stat("war_rounds")
		s.stat("pair_" + "-".join([s.players[w["a"]].focus, s.players[w["b"]].focus].duplicate().map(func(x): return x) if false else ([s.players[w["a"]].focus, s.players[w["b"]].focus] if s.players[w["a"]].focus < s.players[w["b"]].focus else [s.players[w["b"]].focus, s.players[w["a"]].focus])))
		for x in [w["a"], w["b"]]:
			if s.players[x].wonders.has("Cloud Dreadnought"):
				w["score"][str(x)] += 1
			var held := 0
			for n in w["occ"][str(x)]:
				if s.regions[n]["owner"] == x:
					held += 1
			w["score"][str(x)] += 0.5 * min(3, held)
		if not bool(rules.q.get("v3_peace", true)):
			peace_talks(k, w)


## Each side picks a stance 0 (sue for peace) .. 4 (fight on); peace when the sum is low enough.
func war_stance(w: Dictionary, x: int, y: int) -> int:
	var px: PlayerState = s.players[x]
	var ff := 0.0
	for g in px.front_short:
		ff += px.front_short[g]
	var weary: float = 2.5 * ff + (1.0 if px.gold < 3 else 0.0)
	var diff: float = w["score"][str(x)] - w["score"][str(y)]
	var momentum := 1 if w["score"][str(x)] > w["prev"][str(x)] else 0
	var lost := 0
	for n in w["occ"][str(y)]:
		if s.regions[n]["owner"] == y:
			lost += 1
	var gains := 0
	for n in w["occ"][str(x)]:
		if s.regions[n]["owner"] == x:
			gains += 1
	var st: float = 2.0 + diff / 6.0 - weary * 0.6 + 0.8 * momentum + (0.4 * min(2, lost) if weary < 1 else 0.0) \
		+ (0.2 if px.focus == "war" else 0.0) - (0.6 if gains >= 2 else 0.0) + px.war_bias + (0.5 if px.dossiers.has(y) else 0.0) \
		+ (0.3 if px.t("Crown") >= 2 or px.t("Chancery") >= 2 else 0.0)
	var v := clampi(roundi(st), 0, 4)
	if s.turn - int(w["start"]) >= 9:
		v = min(v, 2)
	return v


## A human sets "seek peace" per war; CPUs weigh the war.
func _stance_of(w: Dictionary, x: int, y: int) -> int:
	var px: PlayerState = s.players[x]
	if not px.is_cpu:
		if px.memory.has("peace_stance") and px.memory["peace_stance"].has(y):
			return int(px.memory["peace_stance"][y])     # 0 white peace .. 4 dictate, 5 fight on
		return 0 if px.memory.get("seek_peace", {}).get(y, false) else 4
	return war_stance(w, x, y)


func peace_talks(k: String, w: Dictionary) -> void:
	if s.turn - int(w["start"]) < 2:
		return
	var a: int = w["a"]
	var b: int = w["b"]
	var sa := _stance_of(w, a, b)
	var sb := _stance_of(w, b, a)
	w["prev"] = w["score"].duplicate()
	if sa + sb > 5 or (sa + sb > 4 and sa != sb):
		return
	make_peace(k, w, sa, sb)


func make_peace(k: String, w: Dictionary, sa: int, sb: int) -> void:
	var a: int = w["a"]
	var b: int = w["b"]
	var win: int = a if w["score"][str(a)] >= w["score"][str(b)] else b
	var lose: int = b if win == a else a
	var stance_win: int = sa if win == a else sb
	var pw: PlayerState = s.players[win]
	if stance_win < 2:
		for n in w["occ"][str(win)]:
			if s.regions[n]["owner"] == win and s.regions[n].get("prev", -1) == lose:
				rules.take(s.players[lose], n, "returned")
	else:
		var held := 0
		for n in w["occ"][str(win)]:
			if s.regions[n]["owner"] == win:
				held += 1
		var kk: int = min(4, held + int(rules.q.get("goals_plus", 1)), war_cap("goals_cap") - int(pw.vp_src.get("War goals", 0)))
		if held > 0 and kk > 0:
			pw.add_vp("War goals", kk)
		if held > 0:
			pw.v3["peace_won"] = true
	# reparations by the stance gap; a loser who can't pay takes on debt
	var stance_lose: int = sb if win == a else sa
	var rep: int = max(0, stance_win - stance_lose) * 2
	var pl: PlayerState = s.players[lose]
	var pay: float = min(pl.gold, float(rep))
	pl.gold -= pay
	pw.gold = min(float(rules.q["gold_cap"]), pw.gold + pay)
	if rep - pay >= 2:
		rules.add_issue(pl, "Debt Due")
	for n in w["occ"][str(win)]:
		if stance_win >= 2 and s.regions[n]["owner"] == win:
			s.regions[n]["lean"] = null
			s.regions[n]["restless"] = false
	s.wars.erase(k)
	s.truces[k] = s.turn + int(rules.q.get("truce", 3))
	s.stat("peace")
	s.emit("peace", {"text": "Peace between %s and %s (%s ahead)" % [s.players[a].civ, s.players[b].civ, pw.civ]})


## VP caps on conquests held and war goals shrink on crowded maps (6 x 6 / nations).
func war_cap(key: String) -> int:
	var c := int(rules.q.get(key, Content.rule(key)))
	return int(c * 6.0 / s.seats) if rules.q.get("held_by_seats", false) else c


## Conquests held 3 rounds score 1 VP each, up to the cap.
func credit_conquests() -> void:
	var cap := war_cap("held_cap")
	for p in s.players:
		for r in s.owned(p.pid):
			var c: int = r.get("conq", -1)
			if bool(rules.q.get("held_nations_only", false)) and int(r.get("prev", -1)) < 0:
				continue                      # neutral land is pacified, not won from a rival
			if c >= 0 and s.turn - c >= 3:
				var tag := "%s@%d" % [r["name"], c]
				if not p.held_credit.has(tag) and p.held_credit.size() < cap:
					p.held_credit.append(tag)
					p.add_vp("Conquests held", 1)


# ------------------------------------------------------------------ front supply
## Front basket per good (internal units) for the round.
func front_demand(p: PlayerState) -> Dictionary:
	var need := {}
	var bm: Dictionary = rules.q["basket_mult"]
	var at_war_now := not wars_of(p.pid).is_empty()
	var mobil := at_war_now or p.mob >= 1
	var mob := 1.4 if p.mob >= 3 else 1.0
	if p.policies.has("Total War") and at_war_now:
		mob *= 0.8
	for a in armies_of(p.pid):
		var dm := distance_mult(p, a["reg"])
		for u in a["units"]:
			var b: Dictionary = unit_def(u["t"]).get("mobil" if mobil else "garrison", {})
			for g in b:
				var x: float = float(b[g]) / 10.0 * dm * float(bm.get(g, 1.0))
				if mobil:
					x *= mob
				if g == "Fuel" and p.policies.has("Hyperbaric Calculus"):
					x *= 0.5
				need[g] = need.get(g, 0.0) + x
	var home := home_seas(p)
	var d := rules.sea_bfs(home.keys(), 6)
	for f in fleets_of(p.pid):
		var at_sea: bool = not home.has(f["sea"]) or at_war_now
		var dmf = 1.0 + 0.1 * min(6, int(d.get(f["sea"], 6))) if at_sea else 1.0
		for sh in f["ships"]:
			var b2: Dictionary = ship_def(sh["t"]).get("sea" if at_sea else "port", {})
			for g in b2:
				need[g] = need.get(g, 0.0) + float(b2[g]) / 10.0 * dmf * float(bm.get(g, 1.0))
	return need


func distance_mult(p: PlayerState, rn: String) -> float:
	if s.regions[rn]["owner"] == p.pid:
		return min(1.6, rules.ship_mult(p, rn))
	var seen := {rn: true}
	var fr: Array = [rn]
	for dd in range(1, 7):
		var nx: Array = []
		for x in fr:
			for n in s.regions[x]["adj"]:
				if s.regions[n]["owner"] == p.pid:
					return min(1.6, 0.1 * dd + rules.ship_mult(p, n))
				if not seen.has(n):
					seen[n] = true
					nx.append(n)
		fr = nx
	return 1.6


## Everything at the front degrades by the goods that were missing.
func apply_front_shortage(p: PlayerState, need: Dictionary, short: Dictionary) -> void:
	var frac := {}
	for g in need:
		frac[g] = short.get(g, 0.0) / need[g] if need[g] > 0 else 0.0
	p.front_need = need
	p.front_short = frac
	var fg: float = frac.get("Grain", 0.0)
	var ar := armies_of(p.pid)
	if fg > 0.05:
		s.stat("front_hungry")
		for a in ar:
			for u in a["units"]:
				u["hp"] = max(1.5, u["hp"] - 3.0 * fg)
		for f in fleets_of(p.pid):
			for sh in f["ships"]:
				sh["hp"] = max(1.5, sh["hp"] - 2.0 * fg)
		if fg >= 0.3:
			for a in ar:
				var k := int(a["units"].size() * 0.15 * fg + 0.5)
				for i in k:
					if not a["units"].is_empty():
						a["units"].sort_custom(func(x, y): return x["hp"] < y["hp"])
						a["units"].pop_front()
						s.stat("deserted")
	var fgo: float = max(frac.get("Gold", 0.0), frac.get("Luxuries", 0.0))
	if fgo > 0.1:
		s.stat("front_unpaid")
		for a in ar:
			a["morale"] = max(3.0, a["morale"] - 2.0 * fgo)
		for f in fleets_of(p.pid):
			f["morale"] = max(3.0, f["morale"] - 2.0 * fgo)
		if fgo >= 0.5:
			for a in ar:
				for u in a["units"].filter(func(u): return flag(u["t"], "mutiny")):
					a["units"].erase(u)
					s.stat("mutinied")
	p.steel_short = frac.get("Steel", 0.0) >= 0.3
	p.fuel_short = frac.get("Fuel", 0.0) >= 0.3
	for a in ar:
		var o: int = s.regions[a["reg"]]["owner"]
		if o == p.pid or o == -1:
			for u in a["units"]:
				u["hp"] = min(10.0, u["hp"] + (2.0 if p.mob >= 3 else 1.0))


## Armies that hold still at war dig in (field works, up to 2; 1 Gold each).
func field_works(p: PlayerState) -> void:
	var atw := not wars_of(p.pid).is_empty()
	for a in armies_of(p.pid):
		if a["last"] == a["reg"] and atw and a.get("works", 0) < 2 and p.gold >= 1:
			p.gold -= 1
			a["works"] = a.get("works", 0) + 1
		elif a["last"] != a["reg"] or not atw:
			a["works"] = 0
		a["last"] = a["reg"]


func raid(p: PlayerState, a: Dictionary, target: String) -> bool:
	if not can_act(a) or p.energy < int(rules.q["raid_cost"]):
		return false
	var tr: Dictionary = s.regions[target]
	var o: int = tr["owner"]
	if o < 0 or not at_war(p.pid, o) or not s.regions[a["reg"]]["adj"].has(target):
		return false
	p.energy -= int(rules.q["raid_cost"])
	var n: int = a["units"].size()
	var light = float(a["units"].filter(func(u): return flag(u["t"], "light")).size()) / max(1, n)
	var raider: bool = a["units"].any(func(u): return flag(u["t"], "raider"))
	var eff: float = 1.0 if (raider or (n <= 6 and light >= 0.5)) else max(0.05, min(1.0, 6.0 / n) * light * 0.6)
	var grain := 0.3 * n * eff
	var trickle := 0.025 * n * eff
	p.stock["Grain"] += grain
	p.stock["Steel"] += trickle
	p.stock["Fuel"] += trickle
	var qp: PlayerState = s.players[o]
	qp.stock["Grain"] = max(0.0, qp.stock["Grain"] - grain)
	s.set_rel(p.pid, o, s.get_rel(p.pid, o) - 1)
	tr["restless"] = true
	a["acted"] = s.turn
	s.stat("raids")
	s.emit("raid", {"pid": p.pid, "text": "%s raids %s" % [p.civ, target]})
	return true


## Hostile land a route may not cross: a hostile army on or next to it.
func unsafe_regions(p: PlayerState) -> Dictionary:
	var bad := {}
	for a in s.armies:
		if a["units"].is_empty() or not (a["owner"] >= 0 and at_war(a["owner"], p.pid)):
			continue
		bad[a["reg"]] = true
		for n in s.regions[a["reg"]]["adj"]:
			bad[n] = true
	return bad


func can_carry(p: PlayerState, a: Dictionary, sea: String) -> bool:
	var cap := 0
	for f in fleets_of(p.pid):
		if f["sea"] == sea:
			for sh in f["ships"]:
				cap += int(ship_def(sh["t"]).get("carry", 0))
	return cap >= a["units"].size()


## Enemy coast an army may land on: transports in one of its seas carry the whole army.
func landing_targets(p: PlayerState, a: Dictionary) -> Array:
	var out: Array = []
	for sz in s.regions[a["reg"]]["seas"]:
		if not can_carry(p, a, sz):
			continue
		for rn in s.seas[sz]["regions"]:
			var o: int = s.regions[rn]["owner"]
			if o >= 0 and o != p.pid and at_war(p.pid, o) and not out.has(rn):
				out.append(rn)
	return out


# ------------------------------------------------------------------ navy
func fleets_of(pid: int) -> Array:
	return s.fleets.filter(func(f): return f["owner"] == pid and not f["ships"].is_empty())


func fleet_in(sea: String, pid: int) -> Dictionary:
	for f in s.fleets:
		if f["sea"] == sea and f["owner"] == pid and not f["ships"].is_empty():
			return f
	return {}


func home_seas(p: PlayerState) -> Dictionary:
	var out := {}
	for n in rules.home_land(p):
		for sz in s.regions[n]["seas"]:
			out[sz] = true
	return out


func port_seas(p: PlayerState) -> Array[String]:
	var out: Array[String] = []
	for r in s.owned(p.pid):
		for sz in r["seas"]:
			if not out.has(sz):
				out.append(sz)
	out.sort()
	return out


func hostile_to(owner: int, p: PlayerState) -> bool:
	return owner == PIRATE or at_war(owner, p.pid)


func fleet_strength(f: Dictionary) -> float:
	var sh := 0.0
	var op: PlayerState = s.players[f["owner"]] if f["owner"] >= 0 else null
	for x in f["ships"]:
		var st := ship_def(x["t"])
		if st.get("steam", false) and op != null and op.fuel_short:
			continue
		sh += float(st["guns"]) * (0.5 if (op != null and op.steel_short) else 1.0) * float(x["hp"]) / 10.0
	return sh


## Seas p cannot use: hostile warships (pirate bands of 3+ count) there or next door outgun p's own there.
func unsafe_seas(p: PlayerState, pirates_too: bool = true) -> Dictionary:
	var threat := {}
	var mine := {}
	for f in s.fleets:
		if f["ships"].is_empty():
			continue
		var st := fleet_strength(f)
		if st <= 0:
			continue
		if f["owner"] == PIRATE and (not pirates_too or f["ships"].size() < int(Content.rule("pirate_block"))):
			continue
		if hostile_to(f["owner"], p):
			threat[f["sea"]] = threat.get(f["sea"], 0.0) + st
			for n in s.seas[f["sea"]]["adj"]:
				threat[n] = threat.get(n, 0.0) + st * 0.6
		elif f["owner"] == p.pid:
			mine[f["sea"]] = mine.get(f["sea"], 0.0) + st
	var out := {}
	for sz in threat:
		if threat[sz] > mine.get(sz, 0.0):
			out[sz] = true
	return out


## Share of overseas cargo that pirates skim near a region (small bands only skim).
func pirate_skim(p: PlayerState, rn: String) -> float:
	var near := {}
	for sz in s.regions[rn]["seas"]:
		near[sz] = true
		for n in s.seas[sz]["adj"]:
			near[n] = true
	var mine := 0.0
	var brigs := 0
	for f in s.fleets:
		if near.has(f["sea"]):
			if f["owner"] == p.pid:
				mine += fleet_strength(f)
			elif f["owner"] == PIRATE:
				brigs += f["ships"].size()
	if brigs == 0 or mine >= brigs * 0.8:
		return 0.0
	return min(0.3, float(Content.rule("pirate_skim")) * brigs)


func commission_cost(p: PlayerState, r: Dictionary, t: String) -> float:
	return build_cost(t)[0]


func can_commission(p: PlayerState, r: Dictionary, t: String) -> bool:
	if r["seas"].is_empty() or p.works < commission_cost(p, r, t):
		return false
	var goods: Dictionary = build_cost(t)[1]
	for g in goods:
		if p.stock.get(g, 0.0) < float(goods[g]):
			return false
	return true


func commission(p: PlayerState, r: Dictionary, t: String) -> bool:
	if not can_commission(p, r, t):
		return false
	p.works -= commission_cost(p, r, t)
	var goods: Dictionary = build_cost(t)[1]
	for g in goods:
		p.stock[g] -= float(goods[g])
	var sea: String = r["seas"][0]
	var f := fleet_in(sea, p.pid)
	if f.is_empty() or f["ships"].size() >= FLEET_CAP:
		f = new_fleet(p.pid, sea)
	f["ships"].append({"t": t, "hp": 10.0})
	s.epoch += 1
	s.stat("ships_built")
	s.emit("ship", {"pid": p.pid, "text": "%s commissions a %s" % [p.civ, t]})
	return true


func new_fleet(owner: int, sea: String) -> Dictionary:
	var f := {"id": _next_id, "owner": owner, "sea": sea, "ships": [], "morale": 7.0, "rest": -1, "acted": -1}
	_next_id += 1
	s.fleets.append(f)
	return f


func fleet_can_act(f: Dictionary) -> bool:
	return f["acted"] != s.turn and f["rest"] < s.turn


func sail(f: Dictionary, to: String) -> bool:
	if not fleet_can_act(f) or not s.seas[f["sea"]]["adj"].has(to):
		return false
	f["sea"] = to
	f["acted"] = s.turn
	s.epoch += 1
	var other := fleet_in(to, f["owner"])
	if not other.is_empty() and other != f and other["ships"].size() + f["ships"].size() <= FLEET_CAP:
		other["ships"].append_array(f["ships"])
		f["ships"] = []
	return true


## Fleets that f may fight in its sea.
func naval_targets(f: Dictionary) -> Array:
	var p: PlayerState = s.players[f["owner"]]
	return s.fleets.filter(func(x): return x["sea"] == f["sea"] and not x["ships"].is_empty() and x != f and hostile_to(x["owner"], p))


func naval_battle(fa: Dictionary, fb: Dictionary) -> Dictionary:
	s.stat("sea_battles")
	var weather := s.rng.randf()
	for rnd in 4:
		var a := _fire(fa, weather)
		var b := _fire(fb, weather)
		if a <= 0 and b <= 0:
			break
		for pair in [[fb, a], [fa, b]]:
			var dst: Dictionary = pair[0]
			var dmg: float = pair[1] * s.rng.randf_range(0.7, 1.3) * 2.2
			while dmg > 0 and not dst["ships"].is_empty():
				var sh: Dictionary = dst["ships"][s.rng.randi_range(0, dst["ships"].size() - 1)]
				var hit: float = min(dmg, 3.0)
				sh["hp"] -= hit * 10.0 / (float(ship_def(sh["t"])["hull"]) * 2.0)
				dmg -= hit
				if sh["hp"] <= 0:
					dst["ships"].erase(sh)
					s.stat("ships_sunk")
					if dst["owner"] == PIRATE:
						s.stat("pirates_sunk")
		if fa["ships"].is_empty() or fb["ships"].is_empty():
			break
	s.epoch += 1
	var win: Dictionary = fa if fleet_strength(fa) >= fleet_strength(fb) else fb
	var lose: Dictionary = fb if win == fa else fa
	retreat(lose)
	return win


func _fire(f: Dictionary, weather: float) -> float:
	var op: PlayerState = s.players[f["owner"]] if f["owner"] >= 0 else null
	var tot := 0.0
	for x in f["ships"]:
		var st := ship_def(x["t"])
		if st.get("steam", false) and op != null and op.fuel_short:
			continue
		var g: float = float(st["guns"]) * float(x["hp"]) / 10.0 * (0.5 if (op != null and op.steel_short) else 1.0)
		if weather > 0.8 and not (st.get("steam", false) or st.get("all_weather", false)):
			g *= 0.6
		tot += g
	return tot * (0.8 + 0.05 * f["morale"])


func retreat(f: Dictionary) -> void:
	if f["ships"].is_empty():
		return
	if f["owner"] == PIRATE:
		var opts: Array = s.seas[f["sea"]]["adj"]
		if not opts.is_empty():
			f["sea"] = opts[s.rng.randi_range(0, opts.size() - 1)]
		return
	var ps := port_seas(s.players[f["owner"]])
	if not ps.is_empty():
		var d := rules.sea_bfs([f["sea"]])
		ps.sort_custom(func(x, y): return int(d.get(x, 99)) < int(d.get(y, 99)))
		f["sea"] = ps[0]
	f["morale"] = max(3.0, f["morale"] - 1.0)
	f["rest"] = s.turn + 1


## Own warships next to a besieged coast lower the defenders' morale.
func bombard_bonus(p: PlayerState, tr: Dictionary) -> float:
	var b := 0.0
	for f in fleets_of(p.pid):
		if tr["seas"].has(f["sea"]) and fleet_strength(f) > 0:
			b += 1.0
	return min(2.0, b)


func fight(p: PlayerState, f: Dictionary, target: Dictionary) -> Dictionary:
	if not fleet_can_act(f) or not naval_targets(f).has(target):
		return {}
	if target["owner"] >= 0 and not at_war(p.pid, target["owner"]):
		declare(p, target["owner"])
	f["acted"] = s.turn
	var win := naval_battle(f, target)
	var who: String = "pirates" if target["owner"] == PIRATE else s.players[target["owner"]].civ
	if win == f:
		p.v3["sea_wins"] = int(p.v3.get("sea_wins", 0)) + 1
		if target["owner"] == PIRATE:
			p.gold += 3.0
			s.stat("pirate_wins")
		s.emit("sea_battle", {"pid": p.pid, "text": "%s's fleet beats %s in %s" % [p.civ, who, f["sea"]]})
	else:
		s.emit("sea_battle", {"pid": p.pid, "text": "%s's fleet is driven off by %s in %s" % [p.civ, who, target["sea"]]})
	return {"won": win == f}


# ------------------------------------------------------------------ pirates
func init_pirates() -> void:
	var seas: Array = s.seas.keys()
	seas.sort()
	var occupied := {}
	for p in s.players:
		for sz in home_seas(p):
			occupied[sz] = true
	var open: Array = seas.filter(func(x): return not occupied.has(x))
	for i in max(1, s.seats / 4):
		if not open.is_empty():
			var f := new_fleet(PIRATE, open[s.rng.randi_range(0, open.size() - 1)])
			f["ships"].append({"t": "Pirate Brig", "hp": 10.0})


func lane_wealth() -> int:
	var w := 0
	for p in s.players:
		w += rules.overseas(p).size()
		w += p.routes.size()
	return w


## Pirates follow the money: few and small at first, more and bigger as the lanes grow rich.
func pirates_round() -> void:
	var busy := {}
	for p in s.players:
		for rn in rules.overseas(p):
			for sz in s.regions[rn]["seas"]:
				busy[sz] = busy.get(sz, 0.0) + 0.7
		for rn in p.routes:
			for sz in s.regions[rn]["seas"]:
				busy[sz] = busy.get(sz, 0.0) + 1.0
	var live: Array = s.fleets.filter(func(f): return f["owner"] == PIRATE and not f["ships"].is_empty())
	for f in live:
		var opts: Array = [f["sea"]]
		opts.append_array(Array(s.seas[f["sea"]]["adj"]))
		var best: String = f["sea"]
		var bv := -1.0
		for sz in opts:
			var v: float = busy.get(sz, 0.0) + s.rng.randf() * 1.5
			if v > bv:
				bv = v
				best = sz
		f["sea"] = best
	var W := lane_wealth()
	var target := int(W * float(Content.rule("pirate_per_wealth")))
	var have := 0
	for f in live:
		have += f["ships"].size()
	s.stat("pirate_brigs", have)
	if s.turn % 2 == 0 and have < target:
		var want_fleets: int = 1 + W / 10
		if live.size() < want_fleets:
			var quiet: Array = s.seas.keys().filter(func(sz): return s.fleets.all(func(fl): return fl["sea"] != sz or fl["ships"].is_empty()))
			quiet.sort_custom(func(x, y): return busy.get(x, 0.0) > busy.get(y, 0.0))
			if not quiet.is_empty():
				var f := new_fleet(PIRATE, quiet[min(quiet.size() - 1, s.rng.randi_range(0, 2))])
				f["ships"].append({"t": "Pirate Brig", "hp": 10.0})
		elif not live.is_empty():
			for i in min(2, target - have):
				live.sort_custom(func(x, y): return x["ships"].size() < y["ships"].size())
				if live[0]["ships"].size() < 6:
					live[0]["ships"].append({"t": "Pirate Brig", "hp": 10.0})
	s.epoch += 1
	s.fleets = s.fleets.filter(func(f): return not f["ships"].is_empty())
	s.armies = s.armies.filter(func(a): return not a["units"].is_empty())


## v3 peace talks, held in the round before any battle: the side keener on peace opens, the other may make
## one counter (conceding a step), the opener one counter back; peace is signed if the stances meet.
func peace_talks_v3(k: String, w: Dictionary) -> bool:
	if s.turn - int(w["start"]) < 1:
		return false
	var a: int = w["a"]
	var b: int = w["b"]
	var sa := _stance_of(w, a, b)
	var sb := _stance_of(w, b, a)
	w["prev"] = w["score"].duplicate()
	var ok := func(x: int, y: int) -> bool: return x + y <= 4 or (x + y <= 5 and x == y)
	if not (sa <= 2 or sb <= 2):
		return false                       # nobody opens talks
	s.stat("peace_offers")
	if ok.call(sa, sb):
		make_peace(k, w, sa, sb)
		return true
	# the side less keen counters once, conceding a step; then the opener counters once
	if sa <= sb:
		sb = maxi(0, sb - 1)
		s.stat("peace_counters")
		if not ok.call(sa, sb):
			sa = maxi(0, sa - 1)
			s.stat("peace_counters")
	else:
		sa = maxi(0, sa - 1)
		s.stat("peace_counters")
		if not ok.call(sa, sb):
			sb = maxi(0, sb - 1)
			s.stat("peace_counters")
	if ok.call(sa, sb):
		make_peace(k, w, sa, sb)
		return true
	return false


## Estimated chance the attacker wins (shown before a battle is rolled): a few dry runs on a private RNG.
func battle_odds(att_units: Array, def_units: Array, opts: Dictionary) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.turn, att_units.size(), def_units.size(), "odds"])
	var wins := 0
	for _i in 16:
		var out := Battle.resolve(att_units.duplicate(true), def_units.duplicate(true), rng, opts)
		if out.get("result", "") == "att_win":
			wins += 1
	return wins / 16.0


## Odds shown before an attack: the attacker's estimated chance to win against what stands in `target` now.
func attack_odds(p: PlayerState, a: Dictionary, target: String) -> float:
	if not s.regions.has(target):
		return 0.0
	var tr: Dictionary = s.regions[target]
	var o: int = tr["owner"]
	var darmy := army_at(target, o) if o >= 0 else army_at(target)
	var dunits: Array = darmy["units"] if not darmy.is_empty() else defenders(tr)
	if dunits.is_empty():
		return 1.0
	var edge := rules.army_edge(a, true) - (rules.army_edge(darmy, false) if not darmy.is_empty() else 0)
	var dm: float = (darmy["morale"] if not darmy.is_empty() else 6.0) + 0.5 * int(tr["level"])
	return battle_odds(a["units"], dunits, {"terrain": Battle.terrain_of(tr), "edge": edge, "att_morale": a["morale"], "def_morale": dm, "rounds": 8})
