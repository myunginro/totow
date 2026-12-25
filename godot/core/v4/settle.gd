## Expanding by land and sea, first landings and border disputes (rulebook v4: Expansion and building).
## While a nation plans, expand() and voyage() only pay; land is claimed when the order replays at resolve.
extends RefCounted

const Names := preload("res://ui/names.gd")

const HEADINGS := ["E", "NE", "NW", "W", "SW", "SE"]
const KINGDOM_KINDS := ["kingdom", "militarist", "gp"]

var s: GameState
var rules
var _memo := {}                  # what a planning nation has already worked out; rules.order() clears it


func _init(state: GameState, r) -> void:
	s = state
	rules = r


# ------------------------------------------------------------------ by land
## Neighbouring territories of region r that settlers from it could be aimed at.
func targets(p: PlayerState, r: Dictionary) -> Array:
	var out: Array = []
	for tid in r["terr"]:
		for u in s.T[tid]["adj"]:
			if not out.has(u) and _open(u) and _free_hexes(u) > 0:
				out.append(u)
	out.sort()
	return out if not _reachable(p, r).is_empty() else []


## Fewest and most mini-hexes an Expand from r would claim. target "" lets the settlers spread.
## bonus: {"hexes": int, "no_grain": bool}. [0, 0] when there is nowhere to go.
func range_of(p: PlayerState, r: Dictionary, target: String = "", bonus: Dictionary = {}) -> Array:
	if _reachable(p, r).is_empty():
		return [0, 0]
	var t: Dictionary = Content.table("EXPAND")
	var f := _factor(p, r, target, bonus)
	var extra := int(bonus.get("hexes", 0))
	var lo := clampi(int(t["base"]) + f, int(t["min"]), int(t["max"])) + extra
	var hi := clampi(int(t["base"]) + int(t["spread"]) + f, int(t["min"]), int(t["max"])) + extra
	return [lo, hi]


## Send settlers from region r, aimed at a neighbouring territory or "" for anywhere.
func expand(p: PlayerState, r: Dictionary, target: String = "", bonus: Dictionary = {}) -> bool:
	if _reachable(p, r).is_empty() or (target != "" and not targets(p, r).has(target)):
		return false
	var cost: Dictionary = Content.table("V4")["expand"].duplicate()
	if bonus.get("no_grain", false):
		cost.erase("Grain")
	if not rules.can_pay(p, cost):
		return false
	var t: Dictionary = Content.table("EXPAND")
	var rng := _rng([p.pid, r["name"], target, "expand"])
	var f := _factor(p, r, target, bonus)
	var n := clampi(int(t["base"]) + rng.randi_range(0, int(t["spread"])) + f, int(t["min"]), int(t["max"])) + int(bonus.get("hexes", 0))
	rules.pay(p, cost)
	if not rules.planning:
		_grow(p, _front(p, r), n, target, rng)
	return true


func _factor(p: PlayerState, r: Dictionary, target: String, bonus: Dictionary) -> int:
	var t: Dictionary = Content.table("EXPAND")
	var grain_cost: int = 0 if bonus.get("no_grain", false) else int(Content.table("V4")["expand"]["Grain"])
	# only Grain that neither people nor armies will eat
	var food: Dictionary = rules.ppl.food(p)
	var spare: int = int(p.stock.get("Grain", 0)) - grain_cost - int(food["people"]) - int(food["armies"])
	var f := clampi(floori(spare / float(t["grain_per_hex"])), 0, int(t["grain_max"]))
	var border := _reachable(p, r)
	if target != "":
		border = border.filter(func(i): return s.mhex.tid[i] == target)
	if border.any(func(i): return s.road.has(i) or s.rail.has(i)):
		f += 1
	var rough := 9
	for tid in ([target] if target != "" else border.map(func(i): return s.mhex.tid[i])):
		rough = mini(rough, int(t["rough"].get(s.TT.get(tid, "plains"), 0)))
	return f - (rough if rough < 9 else 0)


## Mini-hexes settlers from r set out from: the region's land and the nation's claims that touch it.
func _front(p: PlayerState, r: Dictionary) -> Dictionary:
	var out := {}
	var near := {}
	for tid in r["terr"]:
		for i in s.mhex.hexes_of.get(tid, []):
			out[i] = true
		for u in s.T[tid]["adj"]:
			near[u] = true
	for tid in near:
		if rules.owner_of(tid) < 0:
			for i in s.mhex.hexes_of.get(tid, []):
				if s.hown.get(i, -1) == p.pid:
					out[i] = true
	return out


## Free mini-hexes the settlers can step onto at once.
func _reachable(p: PlayerState, r: Dictionary) -> Array:
	if not rules.planning:
		return _candidates(p, _front(p, r))
	var key := "%d|%s" % [p.pid, r["name"]]
	if not _memo.has(key):
		_memo[key] = _candidates(p, _front(p, r))
	return _memo[key]


func forget() -> void:
	_memo.clear()


## Wild territory: nobody owns it and no old kingdom holds it.
func _open(tid: String) -> bool:
	if not s.T.has(tid) or rules.owner_of(tid) >= 0 or s.T[tid].has("rift"):
		return false
	return not s.regions[s.T[tid]["h"]]["kind"] in KINGDOM_KINDS


func _free_hexes(tid: String) -> int:
	var n := 0
	for i in s.mhex.hexes_of.get(tid, []):
		if not s.hown.has(i):
			n += 1
	return n


## A hex can be claimed if it is free, or another nation reached it this very round (then they roll for it).
func _claimable(p: PlayerState, i: int) -> bool:
	if s.mhex.water[i] == 1 or not _open(s.mhex.tid[i]):
		return false
	if not s.hown.has(i):
		return true
	var c: Array = s.hclaim.get(i, [-1, -1])
	return int(c[1]) == s.turn and int(c[0]) == s.hown[i] and int(c[0]) != p.pid


func _candidates(p: PlayerState, front: Dictionary) -> Array:
	var out := {}
	for i in front:
		for k in MiniHex.neighbours(s.mhex.keys[i]):
			var j: int = s.mhex.index.get(k, -1)
			if j >= 0 and not front.has(j) and _claimable(p, j):
				out[j] = true
	var list: Array = out.keys()
	list.sort()
	return list


## Claim n mini-hexes: finish part-held territories first, then the target, then open land, shared ground last.
func _grow(p: PlayerState, front: Dictionary, n: int, target: String, rng: RandomNumberGenerator) -> Array:
	var claimed: Array = []
	var touched := {}
	for _k in n:
		var best: Array = []
		var tier := 9
		for j in _candidates(p, front):
			var t := _tier(p, s.mhex.tid[j], target)
			if t < tier:
				tier = t
				best = []
			if t == tier:
				best.append(j)
		if best.is_empty():
			break
		var pick: int = best[rng.randi_range(0, best.size() - 1)]
		front[pick] = true
		if _win_hex(p, pick):
			s.hown[pick] = p.pid
			s.hclaim[pick] = [p.pid, s.turn]
			claimed.append(pick)
			touched[s.mhex.tid[pick]] = true
	_see(p, claimed)
	for tid in touched:
		_check_majority(p, tid)
	return claimed


func _tier(p: PlayerState, tid: String, target: String) -> int:
	var mine := false
	var theirs := false
	for i in s.mhex.hexes_of[tid]:
		var o: int = s.hown.get(i, -1)
		mine = mine or o == p.pid
		theirs = theirs or (o >= 0 and o != p.pid)
	if mine:
		return 0
	if tid == target:
		return 1
	return 3 if theirs else 2


## Two nations reaching one hex in the same round roll for it; more hexes nearby is an edge.
func _win_hex(p: PlayerState, i: int) -> bool:
	if not s.hown.has(i):
		return true
	var other: int = s.hown[i]
	var a := mini(p.pid, other)
	var b := maxi(p.pid, other)
	var lead := _held(s.mhex.tid[i], a) - _held(s.mhex.tid[i], b)
	var odds: float = rules.con.odds(1.0, 1.0, 1 if lead > 0 else 0, 1 if lead < 0 else 0)
	var winner := a if rules.con.roll(odds, [i, a, b, "hex"])["won"] else b
	return winner == p.pid


func _held(tid: String, pid: int) -> int:
	var n := 0
	for i in s.mhex.hexes_of.get(tid, []):
		if s.hown.get(i, -1) == pid:
			n += 1
	return n


## Over half the hexes takes the territory; anyone else who had hexes there gets a Grievance.
func _check_majority(p: PlayerState, tid: String) -> void:
	if not _open(tid) or _held(tid, p.pid) * 2 <= s.mhex.hexes_of[tid].size():
		return
	var losers := _holders(tid)
	losers.erase(p.pid)
	_take(p, tid)
	for pid in losers:
		rules.dip.add_grievance(pid, p.pid, "a border dispute")


func _take(p: PlayerState, tid: String) -> void:
	rules.tm.take_territory(p, tid, "expand")
	rules.event("territory_gained", p.pid, {"tid": tid, "how": "expand"})


func _see(p: PlayerState, hexes: Array) -> void:
	var mem: Dictionary = s.explored.get(p.pid, {})
	for i in hexes:
		mem[s.mhex.keys[i]] = true
		for k in MiniHex.neighbours(s.mhex.keys[i]):
			mem[k] = true
	s.explored[p.pid] = mem
	rules.won.scan()
	rules.veil.scan()


# ------------------------------------------------------------------ by sea
## Headings a voyage from region r can take: those with open sea that way. Empty without a Harbour.
func headings(p: PlayerState, r: Dictionary) -> Array:
	if not r["terr"].keys().any(func(t): return s.TTYPE.get(t, "") == "Harbour"):
		return []
	var key := "sail|%d|%s" % [p.pid, r["name"]]
	if rules.planning and _memo.has(key):
		return _memo[key]
	var home := _harbour_waters(r)
	if home.is_empty():
		return []
	var sea := _sail(home)
	var min_d := int(Content.table("VOYAGES")["min_distance"])
	var out: Array = []
	for h in HEADINGS:
		if sea["order"].any(func(i): return sea["dist"][i] >= min_d and _bears(home[0], i, h)):
			out.append(h)
	if rules.planning:
		_memo[key] = out
	return out


## Send a ship from a Harbour in region r. bonus: {"hexes": int, "no_grain": bool, "no_gold": bool}.
func voyage(p: PlayerState, r: Dictionary, heading: String, bonus: Dictionary = {}) -> bool:
	if not headings(p, r).has(heading):
		return false
	var v: Dictionary = Content.table("VOYAGES")
	var cost: Dictionary = Content.table("V4")["voyage"].duplicate()
	if bonus.get("no_grain", false):
		cost.erase("Grain")
	if bonus.get("no_gold", false):
		cost.erase("gold")
	if not rules.can_pay(p, cost):
		return false
	rules.pay(p, cost)
	if rules.planning:
		return true
	var rng := _rng([p.pid, r["name"], heading, "voyage"])
	var trip := {"pid": p.pid, "heading": heading, "gold": int(cost.get("gold", 0)), "arrive": s.turn,
		"hexes": rng.randi_range(int(v["hexes"][0]), int(v["hexes"][1])) + int(bonus.get("hexes", 0))}
	trip["from"] = _harbour_waters(r)[0]
	var found := _landfall(p, trip)
	if found.is_empty():
		_return_home(p, trip)
		return true
	if _blocked(p, found["path"]):
		s.emit("voyage", {"pid": p.pid, "private": true, "text": "%s's ship is turned back at sea" % p.civ})
		return true
	_see(p, found["path"])
	if found["path"].size() > int(v["round_reach"]):
		trip["arrive"] = s.turn + 1
		s.voyages.append(trip)
	else:
		_land(p, trip, found["coast"])
	return true


## Land the long voyages that are due.
func _land_voyages() -> void:
	for trip in s.voyages.duplicate():
		if int(trip["arrive"]) > s.turn:
			continue
		s.voyages.erase(trip)
		var p: PlayerState = s.players[trip["pid"]]
		var found := _landfall(p, trip)
		if found.is_empty():
			_return_home(p, trip)
		else:
			_land(p, trip, found["coast"])


func _return_home(p: PlayerState, trip: Dictionary) -> void:
	rules.gain(p, "gold", trip["gold"])
	s.emit("voyage", {"pid": p.pid, "private": true, "text": "%s's ship finds no free coast and returns" % p.civ})


func _land(p: PlayerState, trip: Dictionary, coast: int) -> void:
	var tid: String = s.mhex.tid[coast]
	var geo: String = s.T[tid]["geo"]
	var first: bool = not s.T[tid].has("landed")
	var claimed: Array = [coast] if _win_hex(p, coast) else []
	for i in claimed:
		s.hown[i] = p.pid
		s.hclaim[i] = [p.pid, s.turn]
	var front := {coast: true}
	claimed.append_array(_grow(p, front, int(trip["hexes"]) - 1, tid, _rng([p.pid, coast, "landing"])))
	_see(p, claimed)
	_check_majority(p, tid)
	if first and not claimed.is_empty():
		for u in s.T:
			if s.T[u]["geo"] == geo:
				s.T[u]["landed"] = p.pid
		p.kept["Discovery"] = int(p.kept.get("Discovery", 0)) + 1
		rules.event("coast_landed", p.pid, {"tid": tid})
		s.emit("voyage", {"pid": p.pid, "text": "%s is first to land at %s" % [p.civ, Names.place(s.T[tid]["h"])]})


## Sea mini-hexes off the region's Harbours.
func _harbour_waters(r: Dictionary) -> Array:
	var out: Array = []
	for tid in r["terr"]:
		if s.TTYPE.get(tid, "") != "Harbour":
			continue
		for i in s.mhex.hexes_of.get(tid, []):
			for k in MiniHex.neighbours(s.mhex.keys[i]):
				var j: int = s.mhex.index.get(k, -1)
				if j >= 0 and s.mhex.water[j] == 1 and not out.has(j):
					out.append(j)
	out.sort()
	return out


## Breadth-first over water: {"order": hexes by distance, "dist": {hex: n}, "prev": {hex: hex}}.
func _sail(from: Array) -> Dictionary:
	var order: Array = from.duplicate()
	var dist := {}
	var prev := {}
	for i in order:
		dist[i] = 0
	var head := 0
	while head < order.size():
		var i: int = order[head]
		head += 1
		for k in MiniHex.neighbours(s.mhex.keys[i]):
			var j: int = s.mhex.index.get(k, -1)
			if j >= 0 and s.mhex.water[j] == 1 and not dist.has(j):
				dist[j] = dist[i] + 1
				prev[j] = i
				order.append(j)
	return {"order": order, "dist": dist, "prev": prev}


## Does hex i lie in the heading's sixth of the compass, seen from hex from?
func _bears(from: int, i: int, heading: String) -> bool:
	var d: Vector2 = s.mhex.centre[i] - s.mhex.centre[from]
	var want := -HEADINGS.find(heading) * PI / 3.0        # map y points south
	return d.length() > 0.0 and absf(angle_difference(d.angle(), want)) <= PI / 6.0 + 0.01


## The nearest free coast on the heading: {"coast": land hex, "path": sea hexes}, or {} if there is none.
## With the restored Observatory, the roomier of the two nearest territories.
func _landfall(p: PlayerState, trip: Dictionary) -> Dictionary:
	var from: int = trip["from"]
	var sea := _sail([from])
	var min_d := int(Content.table("VOYAGES")["min_distance"])
	var wanted := 2 if rules.won.effect(p.pid, "voyage_choice") > 0 else 1
	var found := {}
	for i in sea["order"]:
		if sea["dist"][i] < min_d or not _bears(from, i, trip["heading"]):
			continue
		for k in MiniHex.neighbours(s.mhex.keys[i]):
			var j: int = s.mhex.index.get(k, -1)
			if j >= 0 and s.mhex.tid[j] != "" and not found.has(s.mhex.tid[j]) and _claimable(p, j):
				var path: Array = [i]
				while sea["prev"].has(path[0]):
					path.push_front(sea["prev"][path[0]])
				found[s.mhex.tid[j]] = {"coast": j, "path": path}
				if found.size() == wanted:
					return _roomiest(found)
	return _roomiest(found)


func _roomiest(found: Dictionary) -> Dictionary:
	var best := ""
	for tid in found:
		if best == "" or _free_hexes(tid) > _free_hexes(best):
			best = tid
	return found.get(best, {})


## Enemy warships or pirates on the way turn a ship back unless the nation has an escort in those waters.
func _blocked(p: PlayerState, path: Array) -> bool:
	var waters := {}
	for name in s.mhex.sea_of:
		for i in s.mhex.sea_of[name]:
			waters[i] = name
	var crossed := {}
	for i in path:
		crossed[waters.get(i, "")] = true
	var danger := false
	for f in s.fleets:
		if not crossed.has(f["sea"]) or f["ships"].is_empty():
			continue
		if f["owner"] == p.pid and f.get("mission", "") == "escort":
			return false
		danger = danger or f["owner"] < 0 or rules.at_war(p.pid, f["owner"])
	return danger


# ------------------------------------------------------------------ border disputes
func _holders(tid: String) -> Dictionary:
	var out := {}
	for i in s.mhex.hexes_of.get(tid, []):
		var o: int = s.hown.get(i, -1)
		if o >= 0:
			out[o] = int(out.get(o, 0)) + 1
	return out


## Unowned territories where two or more nations hold mini-hexes: [{"tid", "holders": {pid: hexes}}].
func disputes() -> Array:
	var out: Array = []
	var seen := {}
	for i in s.hown:
		var tid: String = s.mhex.tid[i]
		if seen.has(tid) or not _open(tid):
			continue
		seen[tid] = true
		var holders := _holders(tid)
		if holders.size() >= 2:
			out.append({"tid": tid, "holders": holders})
	return out


## The dispute is decided for winner (by agreement or contest): every claimed hex there becomes theirs.
func settle_dispute(tid: String, winner: int) -> bool:
	if not _open(tid) or _holders(tid).size() < 2:
		return false
	for i in s.mhex.hexes_of[tid]:
		if s.hown.has(i):
			s.hown[i] = winner
	if _held(tid, winner) * 2 > s.mhex.hexes_of[tid].size():
		_take(s.players[winner], tid)
	return true


func _strength(tid: String, pid: int) -> float:
	var total := 0.0
	for a in s.armies:
		if a["owner"] == pid and a.get("ter", "") == tid:
			total += rules.war.strength(a["units"])
	return total


## A disputed territory with an army on it is fought over at the shown odds.
func _contests() -> void:
	for d in disputes():
		var tid: String = d["tid"]
		var sides: Array = d["holders"].keys()
		sides.sort_custom(func(a, b): return [_strength(tid, a), d["holders"][a], b] > [_strength(tid, b), d["holders"][b], a])
		var att: int = sides[0]
		var def: int = sides[1]
		var att_s := _strength(tid, att)
		if att_s <= 0.0:
			continue
		var more: int = d["holders"][att] - d["holders"][def]
		var odds: float = rules.con.odds(att_s, maxf(1.0, _strength(tid, def)), 1 if more > 0 else 0, 1 if more < 0 else 0)
		var winner: int = att if rules.con.roll(odds, [tid, att, def, "dispute"])["won"] else def
		var loser := def if winner == att else att
		s.emit("dispute", {"text": "Border dispute over %s: %s wins (%d%% odds)" % [Names.place(s.T[tid]["h"]), s.players[winner].civ,
			roundi(100.0 * (odds if winner == att else 1.0 - odds))]})
		settle_dispute(tid, winner)
		rules.dip.add_grievance(loser, winner, "a border dispute")


## Upkeep: long voyages land, and disputes with armies present are fought.
func upkeep() -> void:
	_land_voyages()
	_contests()


func _rng(ids: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn] + ids)
	return rng
