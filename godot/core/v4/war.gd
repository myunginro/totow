## War: armies and generals, mustering, orders, garrisons, walls, sieges and occupation. Movement and land battles
## are in march.gd, the sea in navy.gd. Numbers live in data/v4/war.json.
extends RefCounted

const Supply := preload("res://core/v4/supply.gd")
const March := preload("res://core/v4/march.gd")
const Navy := preload("res://core/v4/navy.gd")
const Names := preload("res://ui/names.gd")
const PIRATE := -2
## roles raised anywhere, with no building
const FREE_ROLES := ["Militia", "Line", "Light", "Mage"]

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


## pid -> what it sees, kept while planning and while a step's orders are replayed; rules.order() clears it.
var seen := {}
var keep_sight := false


## What pid sees (MiniHex.fog), as asked for every hex a computer considers and every march it orders.
func sight(pid: int) -> PackedByteArray:
	if not rules.planning and not keep_sight:
		return s.mhex.fog(s, pid)
	if not seen.has(pid):
		seen[pid] = s.mhex.fog(s, pid)
	return seen[pid]


# the helpers hold no state of their own, so they are made when needed (no reference cycles to break)


func _march() -> March:
	return March.new(s, rules)


func _navy() -> Navy:
	return Navy.new(s, rules)


static func num(key: String) -> Variant:
	return Content.table("WAR")[key]


static func unit(t: String) -> Dictionary:
	return Content.table("UNITS4").get(t, {})


## What this kind of unit or ship takes at each Upkeep: {good: n}.
static func running(t: String) -> Dictionary:
	return Supply.cost(unit(t))


## Does this kind of unit burn Fuel at each Upkeep?
static func burns(t: String) -> bool:
	return running(t).has("Fuel")


## A unit's or a ship's share of its printed strength: a cold steam one has only part.
static func vigour(u: Dictionary) -> float:
	return float(num("cold_share")) if u.get("cold", false) else 1.0


## A unit's strength at full health.
static func power(u: Dictionary) -> float:
	return float(unit(u["t"]).get("power", 3)) * vigour(u)


## What hunger does to an army in a fight: 0 when it is fed and rested, down to -3.
static func morale_edge(a: Dictionary) -> int:
	return int(a.get("morale", num("morale_max"))) - int(num("morale_max"))


# ================================================================== sides
static func war_key(pid: int, other: Variant) -> String:
	if other is String:
		return "%d|%s" % [pid, other]
	return "%d|%d" % [mini(pid, other), maxi(pid, other)]


## Is player pid at war with `other` (a player, an old kingdom's name, the pirates, or null for nobody)?
func hostile(pid: int, other: Variant) -> bool:
	if other == null:
		return false
	if other is String:
		return s.wars.has(war_key(pid, other))
	if other == pid:
		return false
	if pid == PIRATE or other == PIRATE:
		return true
	return rules.at_war(pid, other)


## May pid's army stand on host's land: its own, or under an Open Border?
func passes(pid: int, host: Variant) -> bool:
	if not host is int or host < 0 or pid < 0:
		return false
	return host == pid or (rules.get("dip") != null and rules.dip.open_border(host, pid))


## Does pid see what `other` sees (other's land is open to it)?
func sees(pid: int, other: Variant) -> bool:
	if not other is int or other < 0 or pid < 0:
		return false
	return other == pid or (rules.get("dip") != null and rules.dip.sees(pid, other))


## Has an End War signed this round closed `other`'s border to pid?
func shut_out(pid: int, other: Variant) -> bool:
	var dip: Variant = rules.get("dip")
	return dip != null and other is int and other >= 0 and pid >= 0 and other != pid and not dip.treaty(pid, other, "Peace").is_empty()


## Has pid's army agreed by deal to stay out of this territory's region (Withdraw)?
func barred(pid: int, tid: String) -> bool:
	return pid >= 0 and rules.get("dip") != null and rules.dip.barred(pid, s.T[tid]["h"])


## A hostile act against a nation or an old kingdom. Pirates are nobody's war.
func act(pid: int, other: Variant, what: String, tid := "") -> void:
	if rules.get("dip") == null or other == null or pid < 0 or (other is int and (other < 0 or other == pid)):
		return
	rules.dip.hostile_act(pid, other, what, tid)


## War score for pid against another nation, for a row of WAR_SCORE (its own number of points, if given).
func score(pid: int, other: Variant, row: String, points := -1) -> void:
	if pid < 0 or not other is int or other < 0 or rules.get("dip") == null:
		return
	var t: Dictionary = Content.table("WAR_SCORE")
	var n: int = points if points >= 0 else int(t[row])
	if n > 0:
		rules.dip.add_score(pid, other, n, t["why"][row])


## A battle won: nothing against a loser with one unit and no walls, else 1 and 1 per 2 more units they lost
## than the winner.
func score_battle(pid: int, other: Variant, had: int, lost: int, own_lost: int, walled := false) -> void:
	var t: Dictionary = Content.table("WAR_SCORE")
	if had >= int(t["battle_least"]) or walled:
		score(pid, other, "battle", int(t["battle"]) + maxi(0, lost - own_lost) / int(t["battle_per_units"]))


## A battle fought between two nations: a war's peace may ask for Honours after enough of them.
func fought(pid: int, other: Variant) -> void:
	var w: Dictionary = s.wars.get(war_key(pid, other), {}) if other is int and other >= 0 else {}
	if not w.is_empty():
		w["battles"] = int(w.get("battles", 0)) + 1


# ================================================================== home, supply and claims
## Is this the nation's own territory, where its armies fight harder?
func home_ground(pid: int, tid: String) -> bool:
	return pid >= 0 and rules.owner_of(tid) == pid


## Has pid held this occupation for a full round?
func _held(pid: int, tid: String) -> bool:
	return s.occ.get(tid, -1) == pid and int(s.occ_since.get(tid, s.turn)) < s.turn


func _supplies(pid: int, tid: String) -> bool:
	return passes(pid, rules.owner_of(tid)) or _held(pid, tid)


## Territories from army a to the nearest that supplies it, counted no further than `supply_far` (also the
## answer when no land leads there).
func _from_home(a: Dictionary) -> int:
	var far := int(num("supply_far"))
	var been := {a["ter"]: true}
	var ring: Array = [a["ter"]]
	for d in far:
		if ring.any(func(t): return _supplies(a["owner"], t)):
			return d
		var next: Array = []
		for t in ring:
			for u in s.T[t]["adj"]:
				if not been.has(u):
					been[u] = true
					next.append(u)
		ring = next
	return far


## What army a's distance from home costs it each Upkeep: {"distance", "gold", "morale"}.
func supply(a: Dictionary) -> Dictionary:
	var d := _from_home(a)
	var far: bool = d >= int(num("supply_far"))
	var gold := int(num("supply_far_gold")) if far else int(num("supply_near_gold")) if d >= int(num("supply_near")) else 0
	return {"distance": d, "gold": gold, "morale": -int(num("supply_far_morale")) if far else 0}


## The Gold all of pid's armies cost in supply.
func supply_of(pid: int) -> int:
	var total := 0
	for a in armies_of(pid):
		total += int(supply(a)["gold"])
	return total


## The war score a Claim of this territory takes.
func claim_price(tid: String) -> int:
	var t: Dictionary = Content.table("CLAIM")
	if s.TTYPE.get(tid, "") == "Capital":
		return int(t["capital"])
	return int(t["wonder"] if s.wonders.has(tid) else t["territory"])


## Why this army can't Claim where it stands ("" = it can). Its owner's other Claims this round count.
func claim_check(p: PlayerState, a: Dictionary) -> String:
	if a.is_empty() or a["owner"] != p.pid or a["units"].is_empty():
		return "Choose one of your armies"
	var tid: String = a["ter"]
	var owner: Variant = rules.ter.holder(tid)
	if not owner is int or owner == p.pid or s.occ.get(tid, -1) != p.pid:
		return "You don't occupy it"
	if not _held(p.pid, tid):
		return "Occupy it for a round first"
	var price := claim_price(tid)
	var claims := 0
	for b in armies_of(p.pid):
		if b["id"] == a["id"] or b["order"].get("kind", "") != "claim" or rules.ter.holder(b["ter"]) != owner:
			continue
		if b["ter"] == tid:
			return "Already claimed this round"
		price += claim_price(b["ter"])
		claims += 1
	if rules.territories_of(owner).size() - claims <= int(Content.table("CLAIM")["floor"]):
		return "Their last lands can't be claimed"
	if rules.dip.war_score(p.pid, owner) < price:
		return "Needs war score %d" % price
	return ""


## Claims whose army still stands there, with the score still to pay, change hands.
func _settle_claims() -> void:
	var claims: Array = s.claims.duplicate()
	s.claims.clear()
	claims.sort_custom(func(x, y): return [x["pid"], x["army"]] < [y["pid"], y["army"]])
	for c in claims:
		var pid: int = c["pid"]
		var tid: String = c["tid"]
		var a := army(int(c["army"]))
		var owner: Variant = rules.ter.holder(tid)
		if a.is_empty() or a["ter"] != tid or s.occ.get(tid, -1) != pid or not owner is int or not hostile(pid, owner):
			continue
		var price := claim_price(tid)
		if rules.dip.war_score(pid, owner) < price or rules.territories_of(owner).size() <= int(Content.table("CLAIM")["floor"]):
			continue
		rules.dip.spend_score(pid, owner, price, "Claim of %s" % Names.territory(s, tid))
		rules.dip.transfer(s.players[owner], s.players[pid], tid, "claim")


# ================================================================== armies and generals
const NEW_ARMY := -1           # a Muster's "army": the units form one of their own


func army(id: int) -> Dictionary:
	for a in s.armies:
		if a["id"] == id:
			return a
	return {}


func armies_of(pid: int) -> Array:
	return s.armies.filter(func(a): return a["owner"] == pid and not a["units"].is_empty())


func army_cap(a: Dictionary) -> int:
	return num("marshal_cap") if Terrain.has_spec(a, "Marshal") else num("army_cap")


## Grain the armies of p eat at Upkeep: 1 per 2 units, half as much under a Quartermaster.
func grain_need(p: PlayerState) -> int:
	var units := 0.0
	for a in armies_of(p.pid):
		units += a["units"].size() * (0.5 if Terrain.has_spec(a, "Quartermaster") else 1.0)
	return ceili(units / 2.0)


func strength(units: Array) -> float:
	var t := 0.0
	for u in units:
		t += power(u) * float(u["hp"]) / 10.0
	return t


## Lose k units, the weakest first. Returns how many went.
func lose(units: Array, k: int) -> int:
	k = clampi(k, 0, units.size())
	for n in k:
		var worst := 0
		for i in units.size():
			if power(units[i]) <= power(units[worst]):
				worst = i
		units.remove_at(worst)
	return k


## The free hex of a territory nearest its middle, or NO_HEX.
func free_hex(tid: String) -> Vector2i:
	var mh: MiniHex = s.mhex
	var taken := {}
	for a in s.armies:
		if not a["units"].is_empty():
			for k in mh.footprint(a):
				taken[k] = true
	var hub: int = rules.ter.hub_of(tid)
	var best := Terrain.NO_HEX
	var near := INF
	for i in mh.hexes_of.get(tid, []):
		var d: float = mh.centre[i].distance_squared_to(mh.centre[hub])
		if d < near and not taken.has(mh.keys[i]):
			near = d
			best = mh.keys[i]
	return best


## A new, empty army in a territory, with its general. {} if there is no room to stand.
func new_army(pid: int, tid: String) -> Dictionary:
	var at := free_hex(tid)
	if at == Terrain.NO_HEX:
		return {}
	var a := {"id": s.next_id, "owner": pid, "reg": s.T[tid]["h"], "ter": tid, "hex": at, "units": [],
		"general": {"spec": "", "vet": "", "wins": 0}, "order": {}, "dug": 0}
	s.next_id += 1
	s.armies.append(a)
	if pid >= 0:
		offer_general(a, false)
	return a


## Appoint a new general, or choose a veteran specialty. Classic human seats can override the appointment.
func offer_general(a: Dictionary, vet: bool) -> void:
	var rng := RandomNumberGenerator.new()
	# counted for each nation: an army's id in a plan is not its id at resolution, and the offer must be the same
	if not vet:
		var key := "generals|%d" % a["owner"]
		s.stats[key] = int(s.stats.get(key, 0)) + 1
		a["general"]["nth"] = s.stats[key]
	rng.seed = hash([s.secret_seed, a["owner"], int(a["general"].get("nth", a["id"])), vet, "general"])
	var pool: Array = Content.table("GENERALS4").keys()
	pool.erase(a["general"]["spec"])
	var offer: Array = []
	# V6.6 General Staff: five to choose from
	var shown := 5 if rules.has_v66_rules() and s.v66["nations"][a["owner"]]["mods"].has("staff") else 3
	while offer.size() < shown:
		offer.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	var p: PlayerState = s.players[a["owner"]]
	var pick: String = offer[0]
	for g in num("cpu_generals").get(p.focus, []):
		if offer.has(g):
			pick = g
			break
	a["general"]["vet" if vet else "spec"] = pick
	if not vet:
		a["general"]["name"] = general_name(a["owner"], int(a["general"]["nth"]), pick)
	if not p.is_cpu and not rules.has_v65_rules():
		p.pending.append({"kind": "general", "options": offer, "ctx": {"army": a["id"], "vet": vet}})


## A person's answer to a "general" choice.
func choose_general(_p: PlayerState, ctx: Dictionary, opt: Variant) -> void:
	var a := army(int(ctx["army"]))
	if not a.is_empty() and opt != null:
		a["general"]["vet" if ctx.get("vet", false) else "spec"] = String(opt)
		if not ctx.get("vet", false):
			a["general"]["name"] = general_name(a["owner"], int(a["general"].get("nth", 0)), String(opt))


## The name of the general offered with this specialty: the same in a plan and at resolution.
func general_name(pid: int, nth: int, spec: String) -> String:
	var names: Dictionary = Content.table("GENERAL_NAMES")
	var pool: Dictionary = names.get(s.players[pid].civ, names["default"])
	var h: int = absi(hash([s.world_seed, pid, nth, spec, "name"]))
	return "%s %s" % [pool["first"][h % pool["first"].size()], pool["last"][(h / 1009) % pool["last"].size()]]


const NAME_MOST := 24

## The player's own name for a general. Other nations never see it.
func rename_general(p: PlayerState, id: int, text: String) -> bool:
	var a := army(id)
	var clean := ""
	for c in text.strip_edges().left(NAME_MOST):
		if c.unicode_at(0) >= 32 and not c in "[]{}<>":
			clean += c
	if a.is_empty() or a["owner"] != p.pid or clean.strip_edges() == "":
		return false
	a["general"]["name"] = clean.strip_edges()
	return true


# ================================================================== mustering
## Units (or ships) p's nation can raise this round.
func roster(p: PlayerState, sea: bool) -> Array:
	var nation: Dictionary = Content.table("NATIONS")[p.civ]
	var out: Array = []
	for t in nation.get("common", []) + nation.get("national", []) + (["Transport"] if sea else []):
		var d := unit(t)
		if d.is_empty() or d.get("sea", false) != sea or s.turn < int(d["gate"]) or out.has(t):
			continue
		if "civil" in d["tags"] and not d.has("carry"):
			continue
		if "magic" in d["tags"] and s.veil == 0.0:
			continue
		if "rail_only" in d["tags"] and not s.owned(p.pid).any(func(r): return r["rail"]):
			continue
		out.append(t)
	return out


## The development that lets a region raise units of t's kind, or "" if any region can (ships too).
static func trainer(t: String) -> String:
	var d: Dictionary = Content.table("UNITS4").get(t, {})
	if d.get("sea", false) or d.get("role", "") in FREE_ROLES:
		return ""
	var table: Dictionary = Content.table("DEVELOPMENTS")
	for id in table:
		if d.get("role", "") in table[id].get("effect", {}).get("trains", []):
			return id
	return ""


## What a card changes about the Muster being done: {"works_off": n, "any": no buildings asked}. Set around it by Rules.
var terms: Dictionary = {}


## Why this region card can't raise t for want of a building ("" = it can).
func why_not_raise(_p: PlayerState, r: Dictionary, t: String) -> String:
	var need := trainer(t)
	if need == "" or rules.dev == null or terms.get("any", false):
		return ""
	var role: String = unit(t)["role"]
	if rules.dev.effects(r, "trains").any(func(roles): return role in roles):
		return ""
	var article := "" if need.ends_with("Works") else ("an " if need[0] in "AEIOU" else "a ")
	return "Needs %s%s in this region." % [article, need]


## What raising `t` in territory tid costs p: {"works": n, good: n}.
func muster_cost(r: Dictionary, t: String, tid: String) -> Dictionary:
	var d := unit(t)
	var works := int(d["works"])
	var est: Variant = rules.get("est")
	var p: PlayerState = s.players[r["owner"]] if est != null and int(r["owner"]) >= 0 else null
	if p != null:
		works -= est.effect(p, "ship_off" if d.get("sea", false) else "muster_off")
	if d.get("sea", false):
		for e in rules.dev.effects(r, "ship_off"):
			works -= int(e["works"])
	else:
		var land: Dictionary = num("discount").get(s.TTYPE.get(tid, ""), {})
		for e in rules.dev.effects(r, "muster_off") + ([land] if not land.is_empty() else []):
			if not e.has("tag") or e["tag"] in d["tags"]:
				works -= int(e["works"])
	works = maxi(1, works - int(terms.get("works_off", 0)))
	if p != null and not d.get("sea", false) and est.effect(p, "muster_double") > 0:
		works *= 2
	var out := {"works": works}
	for g in d["goods"]:
		out[g] = int(d["goods"][g])
	return out


## `room`: false leaves out whether there is space, for units that go straight into an army.
func _may_raise_at(p: PlayerState, r: Dictionary, t: String, tid: String, room := true) -> bool:
	if not s.T.has(tid) or s.occ.has(tid) or rules.owner_of(tid) != p.pid:
		return false
	if why_not_raise(p, r, t) != "":
		return false
	if not r["terr"].has(tid):
		# nothing comes into a besieged territory by rail
		var h: Dictionary = s.regions[s.T[tid]["h"]]
		if rules.dev.effects(r, "muster_anywhere").is_empty() or not h["rail"] or rules.ppl.besieged(tid):
			return false
	if unit(t).get("sea", false):
		return s.TTYPE.get(tid, "") == "Harbour" and not blockaded(tid) and not _navy().seas_of(tid).is_empty()
	return not room or _room(p.pid, tid) > 0


## Where p would raise `t` with this region card: land that is not besieged, then the cheapest, then one with an
## army to join. "" if none.
func muster_site(p: PlayerState, r: Dictionary, t: String) -> String:
	var tids: Array = r["terr"].keys()
	tids.sort()
	var best := ""
	var key: Array = []
	for tid in tids:
		if not _may_raise_at(p, r, t, tid):
			continue
		var k := [int(rules.ppl.besieged(tid)), muster_cost(r, t, tid)["works"], 0 if not _join(p.pid, tid).is_empty() else 1]
		if best == "" or k < key:
			best = tid
			key = k
	return best


## Armies of p standing in this region, which new units can join.
func armies_in(p: PlayerState, region: String) -> Array:
	return armies_of(p.pid).filter(func(a): return a["reg"] == region)


## Where the land units of a Muster are raised when they are to form a new army (NEW_ARMY) or join one (its id):
## {"tid", "why"}. All in one territory: not besieged, then the cheapest.
func _army_site(p: PlayerState, r: Dictionary, land: Array, tid: String, into: int) -> Dictionary:
	var a := {}
	if into > 0:
		a = army(into)
		if a.is_empty() or a["owner"] != p.pid or a["reg"] != r["name"]:
			return {"tid": "", "why": "That army is not in this region."}
		if a["units"].size() + land.size() > army_cap(a):
			return {"tid": "", "why": "That army has room for %d more." % maxi(0, army_cap(a) - a["units"].size())}
	elif land.size() > int(num("army_cap")):
		return {"tid": "", "why": "A new army holds %d units." % int(num("army_cap"))}
	var tids: Array = [tid] if tid != "" else r["terr"].keys()
	tids.sort()
	var cut_off: bool = not a.is_empty() and rules.ppl.besieged(a["ter"])
	var best := ""
	var key: Array = []
	for t in tids:
		if not land.all(func(u): return _may_raise_at(p, r, u, t, false)):
			continue
		var shut: bool = rules.ppl.besieged(t)
		if a.is_empty():
			if free_hex(t) == Terrain.NO_HEX:
				continue
		elif (shut or cut_off) and t != a["ter"]:       # nobody passes a siege
			continue
		var works := 0
		for u in land:
			works += int(muster_cost(r, u, t)["works"])
		var k := [int(shut), works]
		if best == "" or k < key:
			best = t
			key = k
	return {"tid": best, "why": "" if best != "" else "No open ground here for a new army." if a.is_empty() else "A siege keeps them from that army."}


## The territory each unit of a Muster is raised in: {"at": [tids], "why"}. `into`: 0 = whatever army is at hand (the
## computers), NEW_ARMY, or the id of an army in the region. Ships always lie at their Harbour.
func muster_sites(p: PlayerState, r: Dictionary, units: Array, tid: String, into := 0) -> Dictionary:
	var land: Array = units.filter(func(t): return not unit(t).get("sea", false))
	var home := ""
	if into != 0 and not land.is_empty():
		var found := _army_site(p, r, land, tid, into)
		if found["why"] != "":
			return {"at": [], "why": found["why"]}
		home = found["tid"]
	var at: Array = []
	for t in units:
		if home != "" and not unit(t).get("sea", false):
			at.append(home)
			continue
		var site := tid if tid != "" else muster_site(p, r, t)
		if site == "" or not _may_raise_at(p, r, t, site):
			return {"at": [], "why": "Nowhere here to raise it."}
		at.append(site)
	return {"at": at, "why": ""}


## How one Muster of these units would go: {"at": [territory per unit], "pay": {payer: cost}}, where the payer is ""
## for the nation or a besieged territory paying from its own output. {} if it can't raise them all.
func _muster_plan(p: PlayerState, r: Dictionary, units: Array, tid: String, into := 0, most := 0) -> Dictionary:
	if units.is_empty() or units.size() > (most if most > 0 else rules.ppl.muster_cap(p, r)):
		return {}
	var found := muster_sites(p, r, units, tid, into)
	if found["why"] != "":
		return {}
	var at: Array = found["at"]
	var pay := {}
	var land := {}
	for i in units.size():
		var t: String = units[i]
		var sea: bool = unit(t).get("sea", false)
		if not roster(p, sea).has(t):
			return {}
		var site: String = at[i]
		if not sea and into == 0:
			land[site] = int(land.get(site, 0)) + 1
		var payer: String = site if rules.ppl.besieged(site) else ""
		var bill: Dictionary = pay.get(payer, {})
		var cost := muster_cost(r, t, site)
		for k in cost:
			bill[k] = bill.get(k, 0) + cost[k]
		pay[payer] = bill
	for site in land:
		if _room(p.pid, site) < land[site]:
			return {}
	for payer in pay:
		if not (rules.can_pay(p, pay[payer]) if payer == "" else rules.ppl.can_pay_at(p, payer, pay[payer])):
			return {}
	return {"at": at, "pay": pay}


func can_muster(p: PlayerState, r: Dictionary, units: Array, tid := "", into := 0, most := 0) -> bool:
	return not _muster_plan(p, r, units, tid, into, most).is_empty()


## Raise units (or build ships at a Harbour) with a card: all of them, or none. `most` lifts the region's cap (an X card).
func muster(p: PlayerState, r: Dictionary, units: Array, tid := "", into := 0, most := 0) -> bool:
	var plan := _muster_plan(p, r, units, tid, into, most)
	if plan.is_empty():
		return false
	for payer in plan["pay"]:
		if payer == "":
			rules.pay(p, plan["pay"][payer])
		else:
			rules.ppl.pay_at(p, payer, plan["pay"][payer])
	var home := ""
	var host: Dictionary = army(into) if into > 0 else {}
	var names: Array = []
	for i in units.size():
		var t: String = units[i]
		var site: String = plan["at"][i]
		var veil: Variant = rules.get("veil")
		if veil != null and unit(t).has("veil"):
			veil.spend(int(unit(t)["veil"]))
		if unit(t).get("sea", false):
			_navy().launch(p.pid, site, t)
			if float(unit(t)["guns"]) > 0.0:
				rules.event("warship_built", p.pid, {})
		else:
			if into == NEW_ARMY and host.is_empty():
				host = new_army(p.pid, site)
			if host.is_empty():
				_place(p.pid, site, t)
			else:
				host["units"].append({"t": t, "hp": 10.0})
			home = home if home != "" else site
		rules.event("mustered", p.pid, {"unit": t})
		names.append(unit(t)["title"])
	if home != "":
		for extra in rules.dev.effects(r, "muster_extra"):
			if not host.is_empty() and host["units"].size() < army_cap(host):
				host["units"].append({"t": extra, "hp": 10.0})
			else:
				_place(p.pid, home, extra)
	s.emit("muster", {"pid": p.pid, "private": true, "text": "%s raises %s in %s" % [p.civ, ", ".join(names), Names.place(r["name"])]})
	return true


## Units there is still room for in a territory: space in the armies there, and new armies on its free hexes.
func _room(pid: int, tid: String) -> int:
	var mh: MiniHex = s.mhex
	var n := 0
	var taken := {}
	for a in s.armies:
		if a["units"].is_empty():
			continue
		var on: Array = mh.footprint(a)
		for k in on:
			taken[k] = true
		if a["owner"] == pid and (a["ter"] == tid or on.any(func(k): return mh.tid[mh.index[k]] == tid)):
			n += maxi(0, army_cap(a) - a["units"].size())
	var free: int = mh.hexes_of.get(tid, []).filter(func(i): return not taken.has(mh.keys[i])).size()
	return n + free * int(num("army_cap"))


func _join(pid: int, tid: String) -> Dictionary:
	var mh: MiniHex = s.mhex
	var near: Dictionary = {}
	for a in armies_of(pid):
		if a["units"].size() >= army_cap(a):
			continue
		if a["ter"] == tid:
			return a
		if near.is_empty() and mh.footprint(a).any(func(k): return mh.tid[mh.index[k]] == tid):
			near = a
	return near


## Put a unit in a territory free of charge (rewards, mercenaries, setup): into an army there, else a new one.
## Nothing gets into a nation's own besieged land, so there the unit turns up elsewhere in the realm.
func add_unit(pid: int, tid: String, t: String, merc := false) -> Dictionary:
	if pid >= 0 and rules.owner_of(tid) == pid and rules.ppl.besieged(tid):
		tid = _open_home(pid)
		if tid == "":
			return {}
	return _place(pid, tid, t, merc)


## The capital, or else the first territory, that is neither besieged nor occupied and has room. "" if none.
func _open_home(pid: int) -> String:
	var tids: Array = rules.territories_of(pid)
	tids.sort()
	for tid in [rules.capital_territory(s.players[pid])] + tids:
		if tid != "" and not s.occ.has(tid) and not rules.ppl.besieged(tid) and _room(pid, tid) > 0:
			return tid
	return ""


func _place(pid: int, tid: String, t: String, merc := false) -> Dictionary:
	var a := _join(pid, tid)
	if a.is_empty():
		a = new_army(pid, tid)
	if a.is_empty():
		return a
	var u := {"t": t, "hp": 10.0}
	if merc:
		u["merc"] = true
	a["units"].append(u)
	return a


# ================================================================== orders
## Is there a development under this occupying army that it may wreck? id "" asks about any of them.
func may_raze(a: Dictionary, id := "") -> bool:
	var tid: String = a["ter"]
	var owner: Variant = rules.ter.holder(tid)
	var dip: Variant = rules.get("dip")
	if s.occ.get(tid, -1) != a["owner"] or (owner is int and dip != null and dip.spares(a["owner"], owner)):
		return false
	var built: Array = rules.dev.built(tid)
	return not built.is_empty() if id == "" else built.any(func(d): return d["id"] == id)


## May this army burn the land it occupies? Once a territory a round, and not where nobody is left.
func may_burn(a: Dictionary) -> bool:
	var tid: String = a["ter"]
	# a territory never loses its last person, so one holding out alone leaves nothing to drive off
	return s.occ.get(tid, -1) == a["owner"] and rules.ppl.count(tid) > 1 and int(s.stats.get("burned|" + tid, -1)) != s.turn


## Drive the people off and carry away their Grain.
func burn(a: Dictionary) -> void:
	if not may_burn(a):
		return
	var tid: String = a["ter"]
	var pid: int = a["owner"]
	var t: Dictionary = num("burn")
	var owner: Variant = rules.ter.holder(tid)
	s.stats["burned|" + tid] = s.turn
	rules.ppl.lose(tid, int(t["people"]))
	rules.gain(s.players[pid], "Grain", int(t["grain"]))
	act(pid, owner, "burn", tid)
	score(pid, owner, "burn")
	s.playback.append({"t": "burn", "tid": tid, "army": a["id"]})
	if owner is int:
		rules.event("burned", owner, {"tid": tid})
	s.emit("war", {"pid": pid, "text": "%s burns the land at %s" % [s.players[pid].civ, Names.territory(s, tid)]})


func _cell(v: Variant) -> Vector2i:
	return v if v is Vector2i else Vector2i(int(v[0]), int(v[1]))


## Store an army's or a fleet's order. Nothing moves until resolve_movement().
func set_order(p: PlayerState, kind: String, args: Dictionary) -> bool:
	if kind in ["sail", "mission", "embark"]:
		return _navy().set_order(p, kind, args)
	var a := army(int(args.get("army", -1)))
	if a.is_empty() or a["owner"] != p.pid or a["units"].is_empty():
		return false
	match kind:
		"march":
			return _order_march(a, args)
		"hold", "entrench":
			a["order"] = {"kind": kind}
		"claim":
			if claim_check(p, a) != "":
				return false
			a["order"] = {"kind": "claim"}
		"raze":
			var id: String = args.get("id", "")
			if not may_raze(a, id):
				return false
			a["order"] = {"kind": "raze", "id": id}
		"burn":
			if not may_burn(a):
				return false
			a["order"] = {"kind": "burn"}
		_:
			return false
	return true


func _order_march(a: Dictionary, args: Dictionary) -> bool:
	var ter: Terrain = rules.ter
	var field := ter.march_field(a)
	var to := _cell(args["hex"])
	var route := ter.march_path(field, to)
	if route["path"].is_empty():
		return false
	var cover: Array = args.get("cover", []).map(_cell)
	var held := ter.cover_default(a, field, to) if cover.is_empty() else ter.cover_clean(a, field, to, cover)
	a["order"] = {"kind": "march", "hex": to, "cover": held, "path": route["path"], "cost": route["cost"],
		"storm": bool(args.get("storm", false)), "attack": _aimed_at(a, held)}
	return true


## The armies of nations at peace with its owner that this march is ordered onto, as far as it sees them:
## marching there attacks them.
func _aimed_at(a: Dictionary, cover: Array) -> Array:
	var mh: MiniHex = s.mhex
	var pid: int = a["owner"]
	var out: Array = []
	var look := PackedByteArray()
	for b in s.armies:
		if b["owner"] == pid or b["owner"] < 0 or b["units"].is_empty() or hostile(pid, b["owner"]):
			continue
		if not mh.footprint(b).any(func(k): return cover.has(k)):
			continue
		if look.is_empty():
			look = sight(pid)
		if rules.ter.army_seen(pid, look, b):
			out.append(b["id"])
	return out


## Move everyone at once: the sea first (landings), then the armies, then battles and what they win.
func resolve_movement() -> void:
	_navy().resolve()
	_march().resolve()


## What an attack by army a on this frontage would look like against what its owner can see.
func odds(a: Dictionary, hex: Vector2i, cover: Array) -> Dictionary:
	return _march().preview(a, hex, cover)


## A fight against something that is not an army (a Horror). True if the army wins; losses either way.
func fight_strength(a: Dictionary, foe: float, edge: float) -> bool:
	var con = rules.con
	var chance: float = con.odds(strength(a["units"]), foe, float(a.get("edge", 0)) + morale_edge(a), edge)
	var res: Dictionary = con.roll(chance, ["horror", a["ter"]])
	var share: float = num("winner_loss") * (1.0 - res["margin"]) if res["won"] else num("loser_loss") + num("loser_loss_margin") * res["margin"]
	var lost := lose(a["units"], roundi(a["units"].size() * share))
	s.playback.append({"t": "horror", "army": a["id"], "hex": rules.ter.army_hex(a), "won": res["won"], "losses": lost})
	if a["units"].is_empty():
		s.armies.erase(a)
	return res["won"]


# ================================================================== garrisons, walls and land
## The defenders of a territory with no army in it.
## `people` -1 counts who lives there; a player who can't see the land passes 0. `foe` is the attacker.
func garrison(tid: String, people: int = -1, foe: int = -1) -> Array:
	var h: Variant = rules.ter.holder(tid)
	if h == null:
		return []
	var out: Array = []
	for i in maxi(1, (rules.ppl.count(tid) if people < 0 else people) / int(rules.ppl.num("garrison_per"))):
		out.append({"t": "Levy", "hp": 10.0})
	if s.regions[s.T[tid]["h"]]["imps"].has("Fort") or s.TTYPE.get(tid, "") in ["Garrison", "Capital"]:
		out.append({"t": "Conscripts", "hp": 10.0})
	# a free city keeps a standing guard at its seat
	if h is String and s.cities.has(tid):
		for i in int(Content.table("CITIES")["guard"]):
			out.append({"t": "Conscripts", "hp": 10.0})
	# the neighbours of a Conqueror arm against them
	var titles: Variant = rules.get("titles")
	if titles != null and foe >= 0 and h is int and h != foe and titles.has(foe, "Conqueror") and _neighbours(h, foe):
		out.append({"t": "Levy", "hp": 10.0})
	return out


func _neighbours(a: int, b: int) -> bool:
	return rules.territories_of(a).any(func(t): return s.T[t]["adj"].keys().any(func(u): return rules.owner_of(u) == b))


## A territory's walls when whole. Without `developments`, what one who can't see the land would know of.
func walls(tid: String, developments := true) -> int:
	var h: Variant = rules.ter.holder(tid)
	if h == null:
		return 0
	var w: Dictionary = num("walls")
	var type: String = s.TTYPE.get(tid, "")
	var imps: Array = s.regions[s.T[tid]["h"]]["imps"]
	var out := int(w.get(type, 0))
	if imps.has("Fort"):
		out = maxi(out, int(w["Fort"]))
	if h is String and s.cities.has(tid):
		out = maxi(out, int(Content.table("CITIES")["walls"]))
	for id in (rules.dev.working(tid) if developments else []):
		out += int(Content.table("DEVELOPMENTS").get(id, {}).get("effect", {}).get("walls", 0))
	var won: Variant = rules.get("won")
	if won != null:
		out += int(won.effect_at(tid, "walls"))
	# Last Bastion
	if h is int and s.regions[s.T[tid]["h"]]["name"] == s.players[h].capital and type == "Capital" \
			and rules.territories_of(h).size() <= int(num("bastion_territories")):
		out += int(num("bastion_walls"))
	return out


## Walls still standing against the armies besieging tid.
func walls_left(tid: String) -> int:
	var done := 0
	for a in s.armies:
		if a.get("siege", {}).get("tid", "") == tid:
			done = maxi(done, int(a["siege"]["progress"]))
	return maxi(0, walls(tid) - done)


## pid's army has won tid: an old kingdom's land is taken at once, a nation's is occupied.
func conquer(pid: int, tid: String) -> void:
	var h: Variant = rules.ter.holder(tid)
	# V6.6 keeps a region whole: an independent's land is occupied like a nation's, and its title settled later
	if h is String and rules.v66 == null:
		rules.tm.take_territory(s.players[pid], tid, "conquest")
		rules.event("territory_gained", pid, {"tid": tid, "how": "conquest"})
		s.emit("war", {"pid": pid, "text": "%s takes %s from %s" % [s.players[pid].civ, Names.territory(s, tid), Names.kingdom(h)]})
		if rules.get("king") != null and rules.king.is_city(h) and rules.get("iss") != null:        # townsfolk don't take to it
			rules.iss.add(s.players[pid], "Disorder", tid)
	elif h != null and not (h is int and h == pid) and s.occ.get(tid, -1) != pid:
		s.occ[tid] = pid
		s.occ_since[tid] = s.turn
		if h is int:
			rules.event("occupied", h, {"tid": tid, "goods": s.land_out.get(tid, {}).keys(), "by": pid})
		var iss: Variant = rules.get("iss")
		if iss != null and h is int:
			iss.add(s.players[h], "Disorder", tid)
		s.playback.append({"t": "occupy", "tid": tid, "by": pid})
		s.emit("war", {"pid": pid, "text": "%s occupies %s" % [s.players[pid].civ, Names.territory(s, tid)]})


## Occupation lasts while the occupier is at war with the owner and has an army in the territory or next to it.
func check_occupation() -> void:
	var mh: MiniHex = s.mhex
	for tid in s.occ.keys():
		var pid: int = s.occ[tid]
		var near := armies_of(pid).any(func(a): return mh.footprint(a).any(func(k): return _touches(k, tid)))
		if not near or not hostile(pid, rules.ter.holder(tid)):
			s.occ.erase(tid)
			s.occ_since.erase(tid)


func _touches(k: Vector2i, tid: String) -> bool:
	var mh: MiniHex = s.mhex
	if mh.tid[mh.index[k]] == tid:
		return true
	return MiniHex.neighbours(k).any(func(n): return mh.index.has(n) and mh.tid[mh.index[n]] == tid)


## `starved`: territories that have already lost their people to a siege this round.
func _siege_round(a: Dictionary, starved: Dictionary) -> void:
	var tid: String = a["siege"]["tid"]
	var h: Variant = rules.ter.holder(tid)
	if a["ter"] != tid or not hostile(a["owner"], h) or a["units"].is_empty():
		a.erase("siege")
		return
	var help := int(Terrain.has_spec(a, "Sapper"))
	for u in a["units"]:
		var tags: Array = unit(u["t"]).get("tags", [])
		help += int("artillery" in tags or "sapper" in tags)
	act(a["owner"], h, "occupy", tid)
	a["siege"]["progress"] = int(a["siege"]["progress"]) + 1 + mini(help, int(num("siege_bonus_max")))
	if walls(tid) > 0 and not starved.has(tid):
		starved[tid] = true
		rules.ppl.lose(tid, int(num("siege_people")))
	if int(a["siege"]["progress"]) >= walls(tid) and not _march().defended(a["owner"], tid):
		a.erase("siege")
		conquer(a["owner"], tid)


# ================================================================== the sea, as others see it
## Hexes and seas pid's trade must keep clear of.
func danger(pid: int) -> Dictionary:
	var mh: MiniHex = s.mhex
	var hexes := {}
	for a in s.armies:
		if a["units"].is_empty() or a["owner"] == pid or passes(pid, a["owner"]) or passes(a["owner"], pid):
			continue
		for k in mh.footprint(a):
			hexes[k] = true
			for n in MiniHex.neighbours(k):
				hexes[n] = true
	return {"hexes": hexes, "seas": _navy().unsafe_seas(pid)}


## Is an enemy warship lying off this Harbour?
func blockaded(tid: String) -> bool:
	return _navy().blockader(tid) != null


# ================================================================== upkeep
func upkeep() -> void:
	var starved := {}
	for a in s.armies:
		if a.has("siege"):
			_siege_round(a, starved)
		a.erase("edge")
		a.erase("boost")
	check_occupation()
	_settle_claims()
	_war_scores()
	var navy := _navy()
	navy.blockade_round()
	_weariness()
	navy.pirates()
	# after the armies have eaten: a long supply line costs heart
	for a in s.armies:
		if a["owner"] >= 0 and not a["units"].is_empty():
			var lost := int(supply(a)["morale"])
			if lost != 0:
				a["morale"] = maxi(0, int(a.get("morale", num("morale_max"))) + lost)


## What each side of every war earns at Upkeep: land occupied, armies on the other's soil, might and morale.
func _war_scores() -> void:
	var t: Dictionary = Content.table("WAR_SCORE")
	for tid in s.occ:
		var owner: Variant = rules.ter.holder(tid)
		score(s.occ[tid], owner, "occupy", int(t["occupy"]) + rules.ppl.count(tid) / int(t["occupy_per_people"]))
		if s.wonders.has(tid):
			score(s.occ[tid], owner, "wonder")
	var mor: Variant = rules.get("morale")
	for key in s.wars:
		var w: Dictionary = s.wars[key]
		if not (w["b"] is int or w["b"] is float):
			continue
		for pair in [[int(w["a"]), int(w["b"])], [int(w["b"]), int(w["a"])]]:
			var pid: int = pair[0]
			var other: int = pair[1]
			var abroad := armies_of(pid).filter(func(a): return rules.owner_of(a["ter"]) == other).size()
			score(pid, other, "army", mini(abroad, int(t["army_max"])) * int(t["army"]))
			var mine := _army_strength(pid)
			if mine > 0.0 and mine >= float(t["might_ratio"]) * _army_strength(other):
				score(pid, other, "might_army")
			var earns := _earnings(pid)
			if earns > 0 and earns >= float(t["might_ratio"]) * _earnings(other):
				score(pid, other, "might_income")
			if mor != null and mor.low(s.players[other]):
				score(pid, other, "low_morale")


func _army_strength(pid: int) -> float:
	var out := 0.0
	for a in armies_of(pid):
		out += strength(a["units"])
	return out


## Everything a nation's land, developments and wonders pay at an Upkeep, added up.
func _earnings(pid: int) -> int:
	var out := 0
	var inc: Dictionary = rules.income(s.players[pid])
	for k in inc:
		out += int(inc[k])
	return out


## Every third round of a war wears on both sides.
func _weariness() -> void:
	var iss: Variant = rules.get("iss")
	if iss == null:
		return
	var tired := {}
	for key in s.wars:
		var w: Dictionary = s.wars[key]
		var age: int = s.turn - int(w["from"])
		if age > 0 and age % int(num("weariness_every")) == 0:
			for side in [w["a"], w["b"]]:
				if side is int or side is float:
					tired[int(side)] = true
	for pid in tired:
		iss.add(s.players[pid], "War Weariness")
