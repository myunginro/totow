## Agents in rival nations, operations with visible odds, the hidden Watch, Sweep and exposure.
extends RefCounted

const Names := preload("res://ui/names.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


func _t() -> Dictionary:
	return Content.table("OPERATIONS")


func agents(p: PlayerState, rival: int) -> int:
	return int(p.agents.get(rival, 0))


func can_place(p: PlayerState, rival: int) -> bool:
	return rival != p.pid and rival >= 0 and rival < s.players.size() and agents(p, rival) < int(_t()["agents_max"])


func place(p: PlayerState, rival: int) -> bool:
	if not can_place(p, rival):
		return false
	p.agents[rival] = agents(p, rival) + 1
	return true


## "" or why this operation can't be run. target: {"pid", "tid" (Sabotage, Incite), "what" (Steal)}.
func check(p: PlayerState, op: String, target: Dictionary) -> String:
	var pid: int = target.get("pid", -1)
	if not _t()["ops"].has(op) or pid == p.pid or pid < 0 or pid >= s.players.size():
		return "Choose an operation and a rival"
	if agents(p, pid) < 1:
		return "You need an agent there"
	if op == "Steal" and not Content.table("DIPLOMACY")["goods"].has(target.get("what", "")):
		return "Choose what to take"
	if _t()["ops"][op] == "territory":
		var tid: String = target.get("tid", "")
		if not s.T.has(tid) or rules.owner_of(tid) != pid:
			return "Choose one of their territories"
		if op == "Sabotage" and rules.dev.built(tid).is_empty():
			return "There is nothing to wreck there"
	return ""


## The Security anyone can work out: the court's, or the territory's with its army and its crowds.
func security(op: String, target: Dictionary) -> int:
	var t: Dictionary = _t()["security"]
	if _t()["ops"][op] == "court":
		return maxi(1, int(t["court"]) + rules.estate_effect(s.players[target["pid"]], "security"))
	var tid: String = target["tid"]
	var n := int(t["territory"])
	if s.armies.any(func(a): return a["owner"] == target["pid"] and a.get("ter", "") == tid and not a["units"].is_empty()):
		n += int(t["army"])
	if s.TTYPE.get(tid, "") == "Capital" or rules.ppl.count(tid) >= int(rules.ppl.num("big_town")):
		n += int(t["big"])
	return maxi(1, n + rules.estate_effect(s.players[target["pid"]], "security"))


## The Watch law's extra Security, which the odds shown don't include. Its value: "" or true for the court, else a region.
func _watch(op: String, target: Dictionary) -> int:
	var at = s.players[target["pid"]].policies.get("Watch")
	if at == null:
		return 0
	var court: bool = at is bool or str(at) == ""
	var covered: bool = court if _t()["ops"][op] == "court" else (not court and str(at) == s.T[target["tid"]]["h"])
	return int(_t()["watch"]) if covered else 0


func _attack(p: PlayerState, pid: int) -> int:
	var n: int = maxi(0, int(_t()["attack"]) + agents(p, pid) + rules.estate_effect(p, "attack"))
	for r in s.trade:
		if r["owner"] == p.pid and r["state"] != "captured" and rules.owner_of(r["to"]) == pid:
			return n + int(_t()["route_bonus"])
	return n


func _chances(p: PlayerState, op: String, pid: int, defence: int) -> Dictionary:
	var win: float = rules.con.odds(_attack(p, pid), defence, 0, 0)
	var exposed: float = (1.0 - win) * float(_t()["exposed_share"])
	return {"success": win, "quiet": 1.0 - win - exposed, "exposed": exposed}


## The chances shown before committing: {"success", "quiet", "exposed"}.
func odds(p: PlayerState, op: String, target: Dictionary) -> Dictionary:
	return _chances(p, op, target["pid"], security(op, target))


## Run an operation. Returns "success", "quiet", "exposed", or "" if it can't be run.
func run(p: PlayerState, op: String, target: Dictionary) -> String:
	if check(p, op, target) != "":
		return ""
	var pid: int = target["pid"]
	var true_odds := _chances(p, op, pid, security(op, target) + _watch(op, target))
	var count := "ops|%d" % p.pid
	s.stats[count] = int(s.stats.get(count, 0)) + 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, p.pid, pid, op, target.get("tid", ""), s.stats[count], "spy"])
	var x := rng.randf()
	if x < true_odds["success"]:
		_succeed(p, op, target)
		rules.event("operation_won", p.pid, {"op": op})
		s.emit("covert", {"pid": p.pid, "private": true, "text": "%s's %s operation in %s succeeds" % [p.civ, op, s.players[pid].civ]})
		return "success"
	if x < true_odds["success"] + true_odds["quiet"]:
		s.emit("covert", {"pid": p.pid, "private": true, "text": "%s's %s operation in %s fails quietly" % [p.civ, op, s.players[pid].civ]})
		return "quiet"
	_expose(p, s.players[pid])
	return "exposed"


func _succeed(p: PlayerState, op: String, target: Dictionary) -> void:
	var victim: PlayerState = s.players[target["pid"]]
	match op:
		"Dossier":
			p.dossiers[victim.pid] = s.turn
		"Steal":
			var what: String = target["what"]
			var n := int(_t()["steal"])
			while n > 0 and not rules.can_pay(victim, {what: n}):
				n -= 1
			if n > 0:
				rules.pay(victim, {what: n})
				rules.gain(p, what, n)
		"Sabotage":
			_wreck(p, target["tid"])
		"Incite":
			rules.iss.add(victim, "Disorder", target["tid"])
			s.stats["incited|" + target["tid"]] = p.pid


## Ruin the development and carry off a share of what it cost to build.
func _wreck(p: PlayerState, tid: String) -> void:
	var table: Array = Content.table("DEV_COST")
	var built: int = rules.dev.count(s.regions[s.T[tid]["h"]])
	var cost: Dictionary = table[clampi(built - 1, 0, table.size() - 1)]
	rules.dev.wreck(tid)
	for k in cost:
		rules.gain(p, k, int(float(cost[k]) * float(rules.q["loot_share"])))


func _expose(p: PlayerState, victim: PlayerState) -> void:
	p.agents[victim.pid] = agents(p, victim.pid) - 1
	rules.dip.renown(p, int(Content.table("DIPLOMACY")["renown"]["exposed"]), "an agent exposed")
	rules.dip.add_grievance(victim.pid, p.pid, "an agent exposed", true)
	rules.event("agent_exposed", p.pid, {"in": victim.pid})
	s.emit("covert", {"pid": p.pid, "text": "%s's agent is exposed in %s" % [p.civ, victim.civ]})


## Expel every agent in p's nation. Returns whose they were: [[pid, agents], ...].
func sweep(p: PlayerState) -> Array:
	var found: Array = []
	for q in s.players:
		var n := agents(q, p.pid)
		if n > 0:
			found.append([q.pid, n])
			q.agents.erase(p.pid)
	var names: Array = found.map(func(f): return "%s (%d)" % [s.players[f[0]].civ, f[1]])
	s.emit("covert", {"pid": p.pid, "private": true, "text": "%s sweeps out agents: %s" % [p.civ,
		"none found" if names.is_empty() else ", ".join(names)]})
	return found


## Who stirred up the trouble in this territory, or -1.
func inciter(tid: String) -> int:
	return int(s.stats.get("incited|" + tid, -1))


## A territory p incited has rebelled: p may take it first for 3 Gold.
func claim_rebel(p: PlayerState, tid: String) -> bool:
	var cost := {"gold": int(_t()["annex_rebel_gold"])}
	if inciter(tid) != p.pid or rules.ter.holder(tid) is int or not rules.can_pay(p, cost):
		return false
	rules.pay(p, cost)
	s.stats.erase("incited|" + tid)
	rules.tm.take_territory(p, tid, "annex")
	rules.event("territory_gained", p.pid, {"tid": tid, "how": "annex"})
	return true
