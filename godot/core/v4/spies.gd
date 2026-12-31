## Intrigue operations: one chance of success, and failure is exposure (rulebook v4: Intrigue).
extends RefCounted

const Names := preload("res://ui/names.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


func _t() -> Dictionary:
	return Content.table("OPERATIONS")


## p's running routes into the rival's land. A cut route carries no intrigue.
func routes_into(p: PlayerState, pid: int) -> int:
	return s.trade.filter(func(r): return r["owner"] == p.pid and r["state"] != "captured" and not r["cut"] \
		and rules.owner_of(r["to"]) == pid and not rules.trade.embargoed(p.pid, pid)).size()


## "" or why this operation can't be run. target: {"pid", "tid" (Sabotage, Incite), "what" (Steal)}.
func check(p: PlayerState, op: String, target: Dictionary) -> String:
	var pid: int = target.get("pid", -1)
	if not _t()["ops"].has(op) or pid == p.pid or pid < 0 or pid >= s.players.size():
		return "Choose an operation and a rival"
	if routes_into(p, pid) == 0 and not rules.dip.borders(p.pid, pid):
		return "You need a route into their land or a shared border"
	if op == "Steal" and not Content.table("DIPLOMACY")["goods"].has(target.get("what", "")):
		return "Choose what to take"
	if _t()["ops"][op] == "territory":
		var tid: String = target.get("tid", "")
		if not s.T.has(tid) or rules.owner_of(tid) != pid:
			return "Choose one of their territories"
		if op == "Sabotage" and rules.dev.built(tid).is_empty():
			return "There is nothing to wreck there"
	return ""


## The chance of success, in percent.
func odds(p: PlayerState, op: String, target: Dictionary) -> int:
	var t: Dictionary = _t()["odds"]
	var pid: int = target["pid"]
	var n: int = int(t["base"]) + int(t["route"]) * routes_into(p, pid)
	if _t()["ops"].get(op, "") == "territory" and s.armies.any(func(a): return a["owner"] == pid \
			and a.get("ter", "") == target.get("tid", "") and not a["units"].is_empty()):
		n += int(t["army"])
	n += int(t["security"]) * rules.estate_effect(s.players[pid], "security") + int(t["attack"]) * rules.estate_effect(p, "attack")
	return clampi(n, int(t["min"]), int(t["max"]))


## Run an operation. Returns "success", "exposed", or "" if it can't be run.
func run(p: PlayerState, op: String, target: Dictionary) -> String:
	if check(p, op, target) != "":
		return ""
	var pid: int = target["pid"]
	var chance := odds(p, op, target)
	var count := "ops|%d" % p.pid
	s.stats[count] = int(s.stats.get(count, 0)) + 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, p.pid, pid, op, target.get("tid", ""), s.stats[count], "spy"])
	if rng.randi_range(1, 100) <= chance:
		_succeed(p, op, target)
		rules.event("operation_won", p.pid, {"op": op})
		s.emit("covert", {"pid": p.pid, "private": true, "text": "%s's %s operation in %s succeeds" % [p.civ, op, s.players[pid].civ]})
		return "success"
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
		"Propaganda":
			rules.dip.add_grievance(p.pid, victim.pid, "manufactured", s.turn + 1)


## Ruin the development and carry off a share of what it cost to build.
func _wreck(p: PlayerState, tid: String) -> void:
	var table: Array = Content.table("DEV_COST")
	var built: int = rules.dev.count(s.regions[s.T[tid]["h"]])
	var cost: Dictionary = table[clampi(built - 1, 0, table.size() - 1)]
	rules.dev.wreck(tid)
	for k in cost:
		rules.gain(p, k, int(float(cost[k]) * float(rules.q["loot_share"])))


func _expose(p: PlayerState, victim: PlayerState) -> void:
	rules.dip.reputation(p, int(Content.table("DIPLOMACY")["reputation"]["exposed"]), "intrigue exposed")
	rules.dip.add_grievance(victim.pid, p.pid, "intrigue exposed")
	rules.event("intrigue_exposed", p.pid, {"in": victim.pid})
	s.emit("covert", {"pid": p.pid, "to": [victim.pid], "text": "%s's intrigue is exposed in %s" % [p.civ, victim.civ]})
