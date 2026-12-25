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


func allied(pid: int, other: Variant) -> bool:
	var dip: Variant = rules.get("dip")
	return other is int and (other == pid or (dip != null and dip.allied(pid, other)))


## Marching or landing on another's land without leave declares war. False: a peace keeps the army out.
func enter(pid: int, other: Variant) -> bool:
	if other == null or allied(pid, other) or hostile(pid, other):
		return true
	var dip: Variant = rules.get("dip")
	if dip == null or (other is int and not dip.treaty(pid, other, "Peace").is_empty()):
		return false
	dip.declare(s.players[pid], other)
	return hostile(pid, other)


## A battle won against a nation is worth 1 Renown, once a round.
func renown_for_win(pid: int) -> void:
	var key := "renown_win_%d" % pid
	if int(s.stats.get(key, -1)) == s.turn:
		return
	s.stats[key] = s.turn
	var dip: Variant = rules.get("dip")
	if dip != null:
		dip.renown(s.players[pid], 1, "Won a battle")
	else:
		rules.gain(s.players[pid], "renown", 1)


## War score for pid in its war with `other`; a battle also counts toward the two a peace conquest needs.
func add_score(pid: int, other: Variant, points: int, battle := false) -> void:
	if pid < 0 or (other is int and other < 0):
		return
	var w: Dictionary = s.wars.get(war_key(pid, other), {})
	if w.is_empty():
		return
	w["score"][str(pid)] = int(w["score"].get(str(pid), 0)) + points
	if battle:
		w["battles"] = int(w.get("battles", 0)) + 1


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


## Three specialties for a new general (or a veteran's second one). A person picks; a computer picks by its plan.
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
	while offer.size() < 3:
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
	if not p.is_cpu:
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


## Why this region card can't raise t for want of a building ("" = it can).
func why_not_raise(_p: PlayerState, r: Dictionary, t: String) -> String:
	var need := trainer(t)
	if need == "" or rules.dev == null:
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
	works = maxi(1, works)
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
func _muster_plan(p: PlayerState, r: Dictionary, units: Array, tid: String, into := 0) -> Dictionary:
	if units.is_empty() or units.size() > rules.ppl.muster_cap(p, r):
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


func can_muster(p: PlayerState, r: Dictionary, units: Array, tid := "", into := 0) -> bool:
	return not _muster_plan(p, r, units, tid, into).is_empty()


## Raise units (or build ships at a Harbour) with a region card: all of them, or none.
func muster(p: PlayerState, r: Dictionary, units: Array, tid := "", into := 0) -> bool:
	var plan := _muster_plan(p, r, units, tid, into)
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
	add_score(pid, owner, int(num("score")["burn"]))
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
		"storm": bool(args.get("storm", false))}
	return true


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
## `people` -1 counts who lives there; a player who can't see the land passes 0.
func garrison(tid: String, people: int = -1) -> Array:
	if rules.ter.holder(tid) == null:
		return []
	var out: Array = []
	for i in maxi(1, (rules.ppl.count(tid) if people < 0 else people) / int(rules.ppl.num("garrison_per"))):
		out.append({"t": "Levy", "hp": 10.0})
	if s.regions[s.T[tid]["h"]]["imps"].has("Fort") or s.TTYPE.get(tid, "") in ["Garrison Town", "Capital"]:
		out.append({"t": "Conscripts", "hp": 10.0})
	return out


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
	if h is String:
		rules.tm.take_territory(s.players[pid], tid, "conquest")
		rules.event("territory_gained", pid, {"tid": tid, "how": "conquest"})
		s.emit("war", {"pid": pid, "text": "%s takes %s from %s" % [s.players[pid].civ, Names.territory(s, tid), Names.kingdom(h)]})
	elif h is int and h != pid and s.occ.get(tid, -1) != pid:
		s.occ[tid] = pid
		rules.event("occupied", h, {"tid": tid, "type": s.TTYPE.get(tid, ""), "by": pid})
		var iss: Variant = rules.get("iss")
		if iss != null:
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
		if a["units"].is_empty() or a["owner"] == pid or allied(pid, a["owner"]):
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
	for tid in s.occ:
		var wonder: bool = s.wonders.has(tid)
		add_score(s.occ[tid], rules.ter.holder(tid), int(num("score")["wonder" if wonder else "occupy"]))
	var navy := _navy()
	navy.blockade_round()
	_weariness()
	navy.pirates()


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
