## Taking free land: settlers, homesteaders and ships (rulebook v4: Expansion and building). Land is taken whole.
## While a nation plans, expand() and voyage() only pay; the land is taken when the order replays at resolve.
extends RefCounted

const Names := preload("res://ui/names.gd")

const HEADINGS := ["E", "NE", "NW", "W", "SW", "SE"]
const HELD_KINDS := ["kingdom", "militarist", "gp", "city"]

var s: GameState
var rules
var _memo := {}                  # what a planning nation has already worked out; rules.order() clears it
var _aimed := {}                 # [pid, tid] -> turn: land a planned Expand has paid for and not yet taken
var _near := {}                  # tid -> the territories touching it by land (the grid never changes)
var _claims := {}                # tid -> [{"pid", "paid", "by"}], until close() decides who has it


func _init(state: GameState, r) -> void:
	s = state
	rules = r


func forget() -> void:
	_memo.clear()


# ------------------------------------------------------------------ by land
## Free territories that border region r's land.
func targets(p: PlayerState, r: Dictionary) -> Array:
	var key := "%d|%s" % [p.pid, r["name"]]
	if rules.planning and _memo.has(key):
		return _memo[key]
	var found := {}
	for tid in r["terr"]:
		for u in _beside(tid):
			if not r["terr"].has(u) and _free(p, u):
				found[u] = true
	var out: Array = found.keys()
	out.sort()
	if rules.planning:
		_memo[key] = out
	return out


## Works to settle tid from r, when it is the only pick.
func price(p: PlayerState, r: Dictionary, tid: String) -> int:
	return costs([tid], rules.expand_bonus(p, r))[0]


## Works for each of tids in one Expand. bonus: {"each_off": off every territory, "works_off": off the Expand,
## "tids_more": extra territories}. No territory costs less than 1.
func costs(tids: Array, bonus: Dictionary) -> Array:
	var off := int(bonus.get("works_off", 0))
	var out: Array = []
	for tid in tids:
		var n := maxi(1, _size_price(tid) - int(bonus.get("each_off", 0)))
		var cut := mini(off, n - 1)
		off -= cut
		out.append(n - cut)
	return out


func most(bonus: Dictionary) -> int:
	return int(Content.table("EXPAND")["max_tids"]) + int(bonus.get("tids_more", 0))


## Why r's settlers can't take tids, or "".
func why_not(p: PlayerState, r: Dictionary, tids: Array, bonus: Dictionary) -> String:
	var aims := targets(p, r)
	if aims.is_empty():
		return "No free land borders this region."
	if tids.is_empty():
		return "Choose where the settlers go."
	if tids.size() > most(bonus):
		return "Settlers can take %d territor%s at most." % [most(bonus), "y" if most(bonus) == 1 else "ies"]
	for i in tids.size():
		if not aims.has(tids[i]) or tids.find(tids[i]) != i:
			return "The settlers can't take that land."
	return ""


func expand(p: PlayerState, r: Dictionary, tids: Array, bonus: Dictionary = {}) -> bool:
	if why_not(p, r, tids, bonus) != "":
		return false
	var each := costs(tids, bonus)
	var total := 0
	for n in each:
		total += n
	if not rules.pay(p, {"works": total}):
		return false
	if rules.planning:
		for tid in tids:
			_aimed[[p.pid, tid]] = s.turn
		_memo.clear()
		return true
	for i in tids.size():
		_claim(p, tids[i], {"works": each[i]}, "settlers", {"militia": int(bonus.get("militia", 0))})
	if not rules.replaying:
		close()
	return true


func _size_price(tid: String) -> int:
	var n: int = s.mhex.hexes_of.get(tid, []).size()
	for row in Content.table("EXPAND")["sizes"]:
		if n <= int(row[0]):
			return int(row[1])
	return int(Content.table("EXPAND")["sizes"].back()[1])


## Territories that touch tid by land (a strait is no road for settlers).
func _beside(tid: String) -> Array:
	if not _near.has(tid):
		var out := {}
		for i in s.mhex.hexes_of.get(tid, []):
			for k in MiniHex.neighbours(s.mhex.keys[i]):
				var j: int = s.mhex.index.get(k, -1)
				if j >= 0 and s.mhex.water[j] == 0 and s.mhex.tid[j] != tid and s.T.has(s.mhex.tid[j]):
					out[s.mhex.tid[j]] = true
		var list: Array = out.keys()
		list.sort()
		_near[tid] = list
	return _near[tid]


## Wild territory: nobody owns it and no old kingdom or city-state holds it.
func _open(tid: String) -> bool:
	if not s.T.has(tid) or rules.owner_of(tid) >= 0 or s.T[tid].has("rift"):
		return false
	return not s.regions[s.T[tid]["h"]]["kind"] in HELD_KINDS


## Open to p: wild, or taken by another nation so lately that they still roll for it.
func _free(p: PlayerState, tid: String) -> bool:
	if _aimed.get([p.pid, tid], -1) == s.turn and rules.planning:
		return false
	return _open(tid) or (_claims.has(tid) and not _claims[tid].any(func(c): return c["pid"] == p.pid))


# ------------------------------------------------------------------ who has it
## `extra`: what a card sends along, for whoever comes away with the land: {"militia": n, "people": n}.
func _claim(p: PlayerState, tid: String, paid: Dictionary, by: String, extra: Dictionary = {}) -> void:
	var claim := {"pid": p.pid, "paid": paid, "by": by}
	claim.merge(extra)
	if _claims.has(tid):
		_claims[tid].append(claim)
		return
	_claims[tid] = [claim]
	s.settled[tid] = [p.pid, s.turn]
	rules.tm.take_territory(p, tid, "expand")
	if p.homestead == tid:
		p.homestead = ""
	_see(p, s.mhex.hexes_of.get(tid, []))


## Every claim is in: contested land is rolled for, the losers are paid back, and only the holder hears of
## the gain. Nations are taken in pid order, so seat order changes nothing.
func close() -> void:
	var tids: Array = _claims.keys()
	tids.sort()
	var held := {}            # pid -> the claims it came away with
	for tid in tids:
		var claims: Array = _claims[tid]
		claims.sort_custom(func(a, b): return a["pid"] < b["pid"])
		var win: Dictionary = claims[0]
		for i in range(1, claims.size()):
			var a: int = win["pid"]
			var b: int = claims[i]["pid"]
			var odds: float = rules.con.odds(1.0, 1.0, _edge(a, tid), _edge(b, tid))
			if not rules.con.roll(odds, [tid, a, b, "land"])["won"]:
				win = claims[i]
		var winner: PlayerState = s.players[win["pid"]]
		for c in claims:
			if c["pid"] == winner.pid:
				continue
			var loser: PlayerState = s.players[c["pid"]]
			_give_back(loser, c["paid"])
			rules.dip.add_grievance(loser.pid, winner.pid, "a race for free land")
			s.emit("settle", {"pid": loser.pid, "private": true, "tid": tid,
				"text": "%s reaches %s first" % [winner.civ, Names.territory(s, tid)]})
		if rules.owner_of(tid) != winner.pid:
			rules.tm.take_territory(winner, tid, "expand")
			_see(winner, s.mhex.hexes_of.get(tid, []))
		s.settled[tid] = [winner.pid, s.turn]
		if int(win.get("people", 0)) > 0:
			rules.ppl.add(tid, int(win["people"]) - rules.ppl.count(tid))
		if rules.war != null:
			for i in int(win.get("militia", 0)):
				rules.war.add_unit(winner.pid, tid, "Levy")
		if not held.has(winner.pid):
			held[winner.pid] = []
		held[winner.pid].append([tid, win["by"]])
	_claims.clear()
	var pids: Array = held.keys()
	pids.sort()
	for pid in pids:
		var p: PlayerState = s.players[pid]
		var said := {}                  # by -> names
		for x in held[pid]:
			var tid: String = x[0]
			rules.event("territory_gained", pid, {"tid": tid, "how": "expand"})
			if x[1] == "ship":
				_landed(p, tid)
			if not said.has(x[1]):
				said[x[1]] = []
			said[x[1]].append(Names.territory(s, tid))
		for by in said:
			s.emit("settle", {"pid": pid, "private": true, "tid": held[pid][0][0],
				"text": "%s take %s" % [{"settlers": "Settlers", "homesteaders": "Homesteaders", "ship": "Colonists"}[by],
					" and ".join(said[by])]})


## +1 for each neighbouring territory the nation owned before this round.
func _edge(pid: int, tid: String) -> int:
	return _beside(tid).filter(func(u): return rules.owner_of(u) == pid and s.settled.get(u, [-1, -1])[1] != s.turn).size()


func _give_back(p: PlayerState, paid: Dictionary) -> void:
	for k in paid:
		# during the orders this round's labour is about to lapse, so the Works come back with next round's
		if k == "works" and rules.replaying:
			p.works_penalty -= int(paid[k])
		else:
			rules.gain(p, k, paid[k])


func _see(p: PlayerState, hexes: Array) -> void:
	var mem: Dictionary = s.explored.get(p.pid, {})
	for i in hexes:
		mem[s.mhex.keys[i]] = true
		for k in MiniHex.neighbours(s.mhex.keys[i]):
			mem[k] = true
	s.explored[p.pid] = mem
	rules.won.scan()
	rules.veil.scan()


# ------------------------------------------------------------------ homesteaders
## The homesteaders the next Upkeep would send, as things stand: {"n": parties, "tids": where they go}.
func parties(p: PlayerState) -> Dictionary:
	var out := {"n": 0, "tids": []}
	if rules.has_v65_rules():
		return out
	var tids := _frontier(p)
	if tids.is_empty():
		return out
	# the store after this Upkeep's meal, then the meal after it with the people this one brings
	var coming: Dictionary = rules.ppl.forecast(p)
	var counts: Dictionary = rules.ppl._counts(p)
	for tid in coming["arrive"]:
		counts[tid] = int(counts.get(tid, 0)) + 1
	for tid in coming["leave"]:
		counts[tid] = int(counts.get(tid, 0)) - 1
	var meal: Dictionary = rules.ppl._meals(p, counts, 0)
	var store: int = int(p.stock.get("Grain", 0.0)) + rules.ppl.coming(p, "Grain") - int(rules.ppl.food(p)["eaten"])
	store -= mini(maxi(0, store), int(rules.ppl.running(p).get("Grain", {}).get("need", 0)))
	out["tids"] = tids.slice(0, _count(p, store - int(meal["people"]) - int(meal["armies"]), 2))
	out["n"] = out["tids"].size()
	return out


## At Upkeep, after the meals: every nation's parties set out at once.
func homestead() -> void:
	if rules.has_v65_rules():
		return
	var sent: Array = []
	for p in s.players:
		if s.owned(p.pid).is_empty():
			continue
		var tids := _frontier(p)
		if tids.is_empty():
			continue
		var food: Dictionary = rules.ppl.food(p)
		var spare: int = int(p.stock.get("Grain", 0.0)) - int(food["people"]) - int(food["armies"])
		sent.append([p, tids.slice(0, _count(p, spare, 1))])
	for x in sent:
		for tid in x[1]:
			var paid := {"Grain": int(rules.q["homestead"]["grain"])}
			rules.pay(x[0], paid)
			_claim(x[0], tid, paid, "homesteaders")
	close()


## Parties for `spare` Grain, keeping back what deals still take. `due` is the fewest rounds a payment must
## have left to fall after the Upkeep reckoned.
func _count(p: PlayerState, spare: int, due: int) -> int:
	var owed := 0
	for pay_ in s.payments:
		if int(pay_.get("left", 1)) >= due:
			if pay_["from"] == p.pid:
				owed += int(pay_["what"].get("Grain", 0))
			elif pay_["to"] == p.pid:
				owed -= int(pay_["what"].get("Grain", 0))
	var t: Dictionary = rules.q["homestead"]
	return clampi(floori((spare - maxi(0, owed)) / float(t["grain"])), 0, int(t["max"]))


## Free land beside p's own, in the order parties take it: the marked one, then the smallest, then the one
## touching most of p's land.
func _frontier(p: PlayerState) -> Array:
	var found := {}
	for tid in rules.territories_of(p.pid):
		if s.occ.has(tid):
			continue
		for u in _beside(tid):
			if _open(u) and not (rules.planning and _aimed.get([p.pid, u], -1) == s.turn):
				found[u] = true
	var keys := {}
	for tid in found:
		keys[tid] = [0 if tid == p.homestead else 1, s.mhex.hexes_of.get(tid, []).size(),
			-_beside(tid).filter(func(u): return rules.owner_of(u) == p.pid).size(), tid]
	var out: Array = found.keys()
	out.sort_custom(func(a, b): return keys[a] < keys[b])
	return out


## The free land p's homesteaders could be sent to, in the order they would take it.
func frontier(p: PlayerState) -> Array:
	return _frontier(p)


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


## Send a ship from a Harbour in region r. bonus: {"no_gold": bool}.
func voyage(p: PlayerState, r: Dictionary, heading: String, bonus: Dictionary = {}) -> bool:
	if not headings(p, r).has(heading):
		return false
	var v: Dictionary = Content.table("VOYAGES")
	var cost: Dictionary = Content.table("V4")["voyage"].duplicate()
	if bonus.get("no_gold", false):
		cost.erase("gold")
	if not rules.can_pay(p, cost):
		return false
	rules.pay(p, cost)
	if rules.planning:
		return true
	var trip := {"pid": p.pid, "heading": heading, "gold": int(cost.get("gold", 0)), "works": int(cost.get("works", 0)),
		"arrive": s.turn, "people": int(bonus.get("people", 0))}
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
		if not rules.replaying:
			close()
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
	close()


func _return_home(p: PlayerState, trip: Dictionary) -> void:
	rules.gain(p, "gold", trip["gold"])
	s.emit("voyage", {"pid": p.pid, "private": true, "text": "%s's ship finds no free coast and returns" % p.civ})


func _land(p: PlayerState, trip: Dictionary, coast: int) -> void:
	_claim(p, s.mhex.tid[coast], {"gold": int(trip["gold"]), "works": int(trip.get("works", 0))}, "ship",
		{"people": int(trip.get("people", 0))})


## The first nation to take land on a coast scores for it.
func _landed(p: PlayerState, tid: String) -> void:
	if s.T[tid].has("landed"):
		return
	var geo: String = s.T[tid]["geo"]
	for u in s.T:
		if s.T[u]["geo"] == geo:
			s.T[u]["landed"] = p.pid
	p.kept["Discovery"] = int(p.kept.get("Discovery", 0)) + 1
	rules.event("coast_landed", p.pid, {"tid": tid})
	s.emit("voyage", {"pid": p.pid, "text": "%s is first to land at %s" % [p.civ, Names.territory(s, tid)]})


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
			if j >= 0 and s.mhex.water[j] == 0 and not found.has(s.mhex.tid[j]) and _free(p, s.mhex.tid[j]):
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
		if best == "" or s.mhex.hexes_of[tid].size() > s.mhex.hexes_of[best].size():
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


## Upkeep: long voyages land, then the homesteaders set out.
func upkeep() -> void:
	_land_voyages()
	homestead()
