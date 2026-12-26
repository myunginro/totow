## The old kingdoms (rulebook v4: Diplomacy): relations, arrears, Patrons, annexing and their slow decline.
## A kingdom's land is every holding nobody owns that carries its name. Standing lives in s.minor_info,
## relations in s.rel.
extends RefCounted

const Names := preload("res://ui/names.gd")

const KINDS := ["kingdom", "militarist", "gp"]

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


func _q() -> Dictionary:
	return Content.table("KINGDOMS")


## Every kingdom on the map starts with no Patron and cool relations with everyone.
func setup() -> void:
	var names := {}
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["owner"] < 0 and r["kind"] in KINDS:
			names[r["npc"]] = true
	s.minors = names.keys()
	s.minors.sort()
	for k in s.minors:
		var info: Dictionary = s.minor_info.get(k, {})
		info.merge({"patron": -1, "since": -1, "paid": {}, "attacked": {}}, true)
		s.minor_info[k] = info
		for p in s.players:
			s.set_rel(p.pid, k, int(_q()["start_relation"]))


## The holdings still under the kingdom.
func provinces(k: String) -> Array:
	return s.region_names.filter(func(n):
		var r: Dictionary = s.regions[n]
		return r["owner"] < 0 and r["npc"] == k and r["kind"] in KINDS)


func territories(k: String) -> Array:
	var out: Array = []
	for n in provinces(k):
		out.append_array(s.regions[n]["terr"].keys())
	out.sort()
	return out


## The kingdom holding this territory, or "".
func kingdom_of(tid: String) -> String:
	var r: Dictionary = s.regions[s.T[tid]["h"]]
	return r["npc"] if r["owner"] < 0 and r["kind"] in KINDS else ""


## The kingdom's Patron, or -1.
func patron(k: String) -> int:
	return int(s.minor_info.get(k, {}).get("patron", -1))


## Why p can't pay this kingdom's arrears now, or "".
func why_arrears(p: PlayerState, k: String) -> String:
	if not s.minors.has(k):
		return "That kingdom is gone."
	if int(s.minor_info[k]["paid"].get(p.pid, -1)) == s.turn:
		return "Already paid this round."
	if p.gold < int(_q()["arrears_gold"]):
		return "You need %d Gold." % int(_q()["arrears_gold"])
	return ""


## Cover a kingdom's back pay: once a round for each nation.
func pay_arrears(p: PlayerState, k: String) -> bool:
	if why_arrears(p, k) != "":
		return false
	rules.pay(p, {"gold": int(_q()["arrears_gold"])})
	s.minor_info[k]["paid"][p.pid] = s.turn
	_shift(p.pid, k, int(_q()["arrears_relation"]))
	rules.dip.reputation(p, int(_q()["arrears_reputation"]), "paid the arrears of %s" % Names.kingdom(k))
	rules.event("kingdom_paid", p.pid, {"kingdom": k})
	return true


## Attacking a kingdom ends good terms with it and cools its neighbours. Counts once a round.
func attacked(p: PlayerState, k: String) -> void:
	if not s.minors.has(k) or int(s.minor_info[k]["attacked"].get(p.pid, -1)) == s.turn:
		return
	s.minor_info[k]["attacked"][p.pid] = s.turn
	for other in friends(k):
		_shift(p.pid, other, int(_q()["friend_relation"]))
	_shift(p.pid, k, int(_q()["attack_relation"]))


## Kingdoms that share a border with k.
func friends(k: String) -> Array:
	var out := {}
	for tid in territories(k):
		for u in s.T[tid]["adj"]:
			var other := kingdom_of(u)
			if other != "" and other != k:
				out[other] = true
	return out.keys()


func _shift(pid: int, k: String, n: int) -> void:
	s.set_rel(pid, k, s.get_rel(pid, k) + n)
	_update_patron(k)


## Highest relations at 6 or more; a tie leaves the sitting Patron, or nobody. "since" marks when the Patron reached 8.
func _update_patron(k: String) -> void:
	var info: Dictionary = s.minor_info[k]
	var best := int(_q()["patron_at"]) - 1
	var top: Array = []
	for p in s.players:
		var v := s.get_rel(p.pid, k)
		if v > best:
			best = v
			top = [p.pid]
		elif v == best and not top.is_empty():
			top.append(p.pid)
	var held: int = info["patron"]
	var now: int = held if top.has(held) else (top[0] if top.size() == 1 else -1)
	if now != held:
		info["patron"] = now
		info["since"] = -1
	if now < 0 or s.get_rel(now, k) < int(_q()["annex_at"]):
		info["since"] = -1
	elif info["since"] < 0:
		info["since"] = s.turn


## Gold it takes to annex what is left of k.
func annex_cost(k: String) -> int:
	return territories(k).size() * int(_q()["annex_gold_each"])


## Why p can't annex k now, or "".
func why_annex(p: PlayerState, k: String) -> String:
	if not s.minors.has(k) or territories(k).is_empty():
		return "That kingdom is gone."
	if patron(k) != p.pid:
		return "Only its Patron may annex it."
	var since: int = s.minor_info[k]["since"]
	if since < 0:
		return "Your standing there must reach %d." % int(_q()["annex_at"])
	var wait := int(_q()["annex_rounds"]) - (s.turn - since)
	if wait > 0:
		return "Stay at standing %d for %d more round%s." % [int(_q()["annex_at"]), wait, "" if wait == 1 else "s"]
	var n := territories(k).size()
	if n > int(_q()["annex_max"]):
		return "It holds %d territories; only %d or fewer can be annexed." % [n, int(_q()["annex_max"])]
	if p.gold < annex_cost(k):
		return "You need %d Gold." % annex_cost(k)
	return ""


## A long-standing Patron takes a small kingdom whole, developments and all.
func annex(p: PlayerState, k: String) -> bool:
	if why_annex(p, k) != "":
		return false
	rules.pay(p, {"gold": annex_cost(k)})
	for tid in territories(k):
		rules.tm.take_territory(p, tid, "annex")
		rules.event("territory_gained", p.pid, {"tid": tid, "how": "annex"})
	s.minors.erase(k)
	s.emit("annex", {"pid": p.pid, "text": "%s annexes %s" % [p.civ, Names.kingdom(k)]})
	return true


## Each Upkeep: routes warm relations, and weakening kingdoms lose outer provinces to the wild.
func upkeep() -> void:
	for k in s.minors.duplicate():
		if provinces(k).is_empty():
			s.minors.erase(k)
			continue
		var traders := {}
		for route in s.trade:
			if route["state"] == "standing" and kingdom_of(route["to"]) == k:
				traders[route["owner"]] = true
		for pid in traders:
			_shift(pid, k, int(_q()["route_relation"]))
		_decline(k)
		_update_patron(k)


func _decline(k: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, k, "decline"])
	var late: bool = s.turn >= int(_q()["decline_late_round"])
	if rng.randf() >= float(_q()["decline_late_chance" if late else "decline_chance"]):
		return
	var all := provinces(k)
	var outer: Array = all.filter(func(n): return not s.regions[n]["seat"] and s.regions[n]["geo"] != k.get_slice(" (", 0))
	if outer.is_empty() or all.size() < 2:
		return
	var n: String = outer[rng.randi_range(0, outer.size() - 1)]
	var r: Dictionary = s.regions[n]
	r["kind"] = "wild"
	r["npc"] = ""
	r["garrison"] = []
	s.emit("decline", {"text": "%s breaks away from %s" % [Names.place(n), Names.kingdom(k)]})
