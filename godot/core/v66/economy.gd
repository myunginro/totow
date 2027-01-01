## The V6.6 economy (§3, §4, §6, the Upkeep of §17): jobs, output, links, food, plants, projects, growth, mood and
## migration. run() is the only place goods are made and moved; forecast() runs it on a clone, so that what the
## screen promises and what the Upkeep does cannot differ.
extends RefCounted

const Names := preload("res://ui/names.gd")
const Data := preload("res://core/v66/data.gd")
const SUPPLY := ["armies", "rail", "plants"]
const RECEIPT := ["before", "made", "bought", "captured", "after", "used", "sold", "lost", "kept"]

var e

# Scratch of one run. Instance members, never static: every clone has its own engine.
var _pool := {}        # rn -> {good: n} made here and not yet used or sent on
var _store := {}       # pid -> {good: n} at the store
var _promised := {}    # pid -> {good: n} set aside for contracts
var _ledger := {}      # pid -> {"seller|good": n} bought goods still in the store
var _from_ledger := {} # "seller|buyer|good" -> bought goods used out of the store this run
var _rec := {}         # pid -> the receipt
var _deals: Array = [] # this round's deliveries
var _demands: Array = []
var _entr := {}        # pid -> entrances of the store
var _reach := {}       # pid -> {rn: true}
var _adj := {}         # rn -> [[other, key]]
var _transit := {}     # pid -> foreign units crossing its land
var _dry := {}         # pid -> true: no Fuel for the rail this Upkeep
var _works := {}       # pid -> Works made
var _batches := {}     # "tid|i" -> {"ran": n, "why": words}
# The last forecasts made: [_signature(), {pid: forecast}], or empty. Per engine like the scratch, so a clone starts with none.
var _seen: Array = []
var _player_vars: Array = []


func _init(engine) -> void:
	e = engine


func _q() -> Dictionary:
	return Data.table("economy")


# ================================================================== the land as the economy sees it
func _region(rn: String) -> Dictionary:
	return e.s.v66["regions"][rn]


func _site(tid: String) -> Dictionary:
	return e.s.v66["sites"].get(tid, {})


func _tids(rn: String) -> Array:
	return e.s.regions.get(rn, {}).get("terr", {}).keys()


func _owner(rn: String) -> int:
	var o = e.s.regions.get(rn, {}).get("owner", -1)
	return -1 if o == null else int(o)


func _taken(tid: String, pid: int) -> bool:
	return e.s.occ.has(tid) and int(e.s.occ[tid]) != pid


## Every territory in enemy hands: the region gives its owner nothing and lets nothing through.
func _overrun(rn: String) -> bool:
	var pid := _owner(rn)
	var tids := _tids(rn)
	return not tids.is_empty() and tids.all(func(t): return _taken(t, pid))


func _mine(pid: int) -> Array:
	var out: Array = []
	for rn: String in e.s.v66["regions"]:
		if _owner(rn) == pid:
			out.append(rn)
	return out


func _mods(rn: String) -> Dictionary:
	var r := _region(rn)
	if not r.has("mods"):
		r["mods"] = {}
	return r["mods"]


func _nmods(pid: int) -> Dictionary:
	return e.s.v66["nations"][pid]["mods"]


func _policy(pid: int, id: String) -> bool:
	return e.deck != null and e.deck.policy(pid, id)


func _backing(pid: int, estate: String) -> bool:
	return e.est != null and e.est.backing(pid, estate)


func _opposed(pid: int, estate: String) -> bool:
	return e.est != null and e.est.opposed(pid, estate)


func _build(rn: String, id: String) -> Dictionary:
	var pid := _owner(rn)
	for tid: String in _tids(rn):
		if _taken(tid, pid):
			continue
		for b: Dictionary in _site(tid).get("builds", []):
			if b["id"] == id and b.get("state", "ok") != "damaged":
				return b
	return {}


func _town(rn: String) -> bool:
	var r := _region(rn)
	return int(r["stage"]) >= 3 and int(r["people"]) >= int(_q()["town_people"])


func _room(rn: String) -> int:
	return e.land.room(rn) if e.land != null else 2 * _tids(rn).size()


func _add_people(rn: String, n: int) -> void:
	if e.land != null:
		e.land.add_people(rn, n)
	else:
		_region(rn)["people"] = maxi(0, int(_region(rn)["people"]) + n)


# ================================================================== jobs and output
## Who does what in a region: deposits first (Grain before the rest), then plants; the others give Works.
func _staff(rn: String) -> Dictionary:
	var pid := _owner(rn)
	var r := _region(rn)
	var left := int(r["people"])
	var stage := int(r["stage"])
	var dig := {}
	var plants: Array = []
	var deposits := 0
	var hands := 0
	var order: Array = _q()["deposit_order"]
	for good: String in order:
		for tid: String in _tids(rn):
			var site := _site(tid)
			if _good(site) != good or _taken(tid, pid):
				continue
			var n: int = mini(left, int(site.get("level", 0)))
			dig[tid] = n
			left -= n
			deposits += n
	if stage >= 2:
		for id: String in _q()["plant_order"]:
			for tid: String in _tids(rn):
				if _taken(tid, pid):
					continue
				var builds: Array = _site(tid).get("builds", [])
				for i in builds.size():
					var b: Dictionary = builds[i]
					if b["id"] != id:
						continue
					var levels: int = int(b.get("level", 1)) if stage >= 3 else 1
					var n: int = 0 if b.get("state", "ok") == "damaged" or _stopped(tid) else mini(left, levels)
					plants.append({"tid": tid, "i": i, "id": id, "levels": levels, "staffed": n})
					left -= n
					hands += n
	return {"dig": dig, "plants": plants, "deposits": deposits, "hands": hands, "free": left}


func _good(site: Dictionary) -> String:
	var good := String(site.get("good", ""))
	return "Materiel" if good == "Ore" else good


func _stopped(tid: String) -> bool:
	return int(_site(tid).get("mods", {}).get("stopped", -1)) >= e.s.turn


## The Works of the free hands, with everything that adds to them.
func _region_works(rn: String, staff: Dictionary) -> int:
	var pid := _owner(rn)
	var r := _region(rn)
	var mood := int(r["mood"])
	if pid < 0 or mood <= 0 or _overrun(rn):
		return 0
	var free: int = staff["free"]
	var n: int = free + int(_q()["mood_works"][mood])
	if int(_mods(rn).get("schools", 0)) > 0 or not _build(rn, "school").is_empty():
		n += free / int(_q()["school_free_per_work"])
	if _policy(pid, "long_hours") and not staff["plants"].is_empty():
		n += 1
	if _town(rn) and _backing(pid, "Workers"):
		n += 1
	return n + _wonder(rn, "works")


## Owning a region, not occupying it, shows its owner the Wonder that stands there.
func _own_wonders() -> void:
	for tid: String in e.s.wonders:
		var w: Dictionary = e.s.wonders[tid]
		var owner := _owner(String(e.s.T[tid]["h"]))
		if not w["found"] and owner >= 0 and not _taken(tid, owner):
			w["found"] = true
			e.s.emit("wonder", {"pid": owner, "private": true,
					"text": "%s stands in %s, and is yours to restore." % [w["name"], Names.territory(e.s, tid)]})


## What the Wonders of a region give under one key (§14).
func _wonder(rn: String, key: String) -> int:
	return e.cards.wonder_effect(rn, key) if e.cards != null else 0


func jobs(rn: String) -> Dictionary:
	var staff := _staff(rn)
	# soldiers left the region's people when they were raised; these are the ones standing here now
	var soldiers := 0
	for a: Dictionary in e.s.armies:
		if int(a.get("owner", -1)) == _owner(rn) and _tids(rn).has(a.get("ter", "")):
			soldiers += a.get("units", []).size()
	return {"deposits": staff["deposits"], "plants": staff["hands"], "soldiers": soldiers, "free": staff["free"],
		"works": _region_works(rn, staff)}


## What one worked deposit gives.
func _dug(rn: String, tid: String, workers: int) -> int:
	var r := _region(rn)
	var per: int = int(_q()["per_level"]) if int(r["stage"]) >= 2 else int(_q()["per_level_claimed"])
	var n := workers * per
	if int(r["mood"]) == 1:
		n = maxi(0, n - 1)
	return n + int(_site(tid).get("mods", {}).get("plenty", 0))


## {good: n} at full supply, Works from Power Houses under "works".
func out(rn: String) -> Dictionary:
	var got := {}
	if _owner(rn) < 0 or int(_region(rn)["mood"]) <= 0 or _overrun(rn):
		return got
	var staff := _staff(rn)
	for tid: String in staff["dig"]:
		var good := _good(_site(tid))
		var n := _dug(rn, tid, staff["dig"][tid])
		if n > 0:
			got[good] = int(got.get(good, 0)) + n
	for plant: Dictionary in staff["plants"]:
		var made: Dictionary = _q()["plants"][plant["id"]]["out"]
		for good: String in made:
			var n: int = int(made[good]) * int(plant["staffed"])
			if int(_region(rn)["mood"]) == 1:
				n = maxi(0, n - 1)
			if n > 0:
				got[good] = int(got.get(good, 0)) + n
	for good: String in _q()["goods"]:
		var found := _wonder(rn, good)
		if found > 0:
			got[good] = int(got.get(good, 0)) + found
	return got


# ================================================================== links
func _adjacency() -> Dictionary:
	var adj := {}
	for key: String in e.s.v66["links"]:
		var l: Dictionary = e.s.v66["links"][key]
		for ends: Array in [[l["a"], l["b"]], [l["b"], l["a"]]]:
			if not adj.has(ends[0]):
				adj[ends[0]] = []
			adj[ends[0]].append([ends[1], key])
	return adj


func _open(l: Dictionary) -> bool:
	if int(l.get("cut", -1)) >= e.s.turn or int(l.get("stopped", l.get("mods", {}).get("stopped", -1))) >= e.s.turn:
		return false
	if l["kind"] == "sea":
		return not _build(l["a"], "port").is_empty() and not _build(l["b"], "port").is_empty()
	return true


func cap(key: String) -> int:
	var l: Dictionary = e.s.v66["links"].get(key, {})
	if l.is_empty():
		return 0
	return _plain_cap(l) + _wonder(l["a"], "cap") + _wonder(l["b"], "cap")


## What the link carries without the Wonders, which only ever add.
func _plain_cap(l: Dictionary) -> int:
	var base := int(_q()["links"][l["kind"]])
	if l["kind"] == "rail" and (_dry.has(_owner(l["a"])) or _dry.has(_owner(l["b"]))):
		base = int(_q()["rail_unfuelled"])
	return base + int(l.get("bonus", 0))


## May pid's goods pass through rn? goods_ok lets them cross land that is not pid's: the partner's, unclaimed
## land, and anyone who grants transit to either end of the deal.
func _passable(rn: String, pid: int, partner: int, goods_ok: bool) -> bool:
	var owner := _owner(rn)
	if owner >= 0 and _overrun(rn):
		return false
	if owner == pid:
		return true
	if not goods_ok:
		return false
	if owner >= 0 and owner == partner:
		return true
	if owner < 0 and String(e.s.regions.get(rn, {}).get("npc", "")) == "":
		return true
	return e.pol != null and (e.pol.may_cross(pid, rn) or (partner >= 0 and e.pol.may_cross(partner, rn)))


## Fewest links from any of `sources` to any of `targets` ({rn: true}): the link keys in order, or null.
func _find(sources: Array, targets: Dictionary, pid: int, partner: int, goods_ok: bool, need_room: bool, free_pass := false):
	var came := {}
	var queue: Array = []
	for rn: String in sources:
		if targets.has(rn):
			return []
		if not came.has(rn):
			came[rn] = []
			queue.append(rn)
	var at := 0
	while at < queue.size():
		var rn: String = queue[at]
		at += 1
		for step: Array in _adj.get(rn, []):
			var other: String = step[0]
			var key: String = step[1]
			var l: Dictionary = e.s.v66["links"][key]
			if came.has(other) or not _open(l):
				continue
			# the Wonders are asked only of a link that is full without them
			if need_room and _plain_cap(l) <= int(l.get("used", 0)) and cap(key) <= int(l.get("used", 0)):
				continue
			if not (free_pass or _passable(other, pid, partner, goods_ok)):
				continue
			came[other] = came[rn] + [key]
			if targets.has(other):
				return came[other]
			queue.append(other)
	return null


func path(from_rn: String, to_rn: String, pid: int, goods_ok := false) -> Array:
	_adj = _adjacency()
	# a route for goods ends in the partner's land, which is open to it
	var partner := _owner(to_rn) if _owner(to_rn) != pid else _owner(from_rn)
	var found = _find([from_rn], {to_rn: true}, pid, partner if goods_ok else -1, goods_ok, false)
	return [] if found == null else found


## The end a path of links sets out from.
func _start_of(keys: Array, sources: Array) -> String:
	var l: Dictionary = e.s.v66["links"][keys[0]]
	if keys.size() > 1:
		var next: Dictionary = e.s.v66["links"][keys[1]]
		return l["a"] if l["b"] in [next["a"], next["b"]] else l["b"]
	return l["a"] if sources.has(l["a"]) else l["b"]


## Moves up to n of a good over whatever room the links have left; returns what got through. Every link counts
## both directions and every shipper against the same number.
func _carry(sources: Array, targets: Dictionary, n: int, good: String, pid: int, partner := -1,
		goods_ok := false, free_pass := false) -> int:
	var moved := 0
	while moved < n:
		var found = _find(sources, targets, pid, partner, goods_ok, true, free_pass)
		if found == null:
			break
		if found.is_empty():
			return n
		var take := n - moved
		for key: String in found:
			take = mini(take, cap(key) - int(e.s.v66["links"][key].get("used", 0)))
		var hosts := {}
		var at := _start_of(found, sources)
		for key: String in found:
			var l: Dictionary = e.s.v66["links"][key]
			# which way it went, for the map: {the end it goes to: {good: how many}}
			at = l["b"] if at == l["a"] else l["a"]
			if not l.has("way"):
				l["way"] = {}
			if not l["way"].has(at):
				l["way"][at] = {}
			l["way"][at][good] = int(l["way"][at].get(good, 0)) + take
			l["used"] = int(l.get("used", 0)) + take
			if not l.has("goods"):
				l["goods"] = {}
			l["goods"][good] = int(l["goods"].get(good, 0)) + take
			var foreign := false
			for end: String in [l["a"], l["b"]]:
				var owner := _owner(end)
				if owner >= 0 and owner != pid and owner != partner and partner >= 0:
					foreign = true
					hosts[owner] = true
			if foreign:
				l["foreign"] = int(l.get("foreign", 0)) + take
		for host: int in hosts:
			_transit[host] = int(_transit.get(host, 0)) + take
		moved += take
	return moved


# ================================================================== the store
## The Capital, and every Depot with a way to it (a Depot spares the links, not the cut). Without a Capital the
## Depots serve alone; with neither, the store follows the most people.
func _entrances(pid: int) -> Array:
	var held := _mine(pid).filter(func(rn): return not _overrun(rn))
	var capital: String = e.s.players[pid].capital
	var out: Array = [capital] if held.has(capital) else []
	for rn: String in held:
		if rn != capital and not _build(rn, "depot").is_empty() \
				and (out.is_empty() or out[0] != capital or _find([capital], {rn: true}, pid, -1, false, false) != null):
			out.append(rn)
	if out.is_empty() and not held.is_empty():
		var best: String = held[0]
		for rn: String in held:
			if int(_region(rn)["people"]) > int(_region(best)["people"]):
				best = rn
		out.append(best)
	return out


func _joined(pid: int, entrances: Array) -> Dictionary:
	var seen := {}
	var queue: Array = entrances.duplicate()
	for rn: String in queue:
		seen[rn] = true
	var at := 0
	while at < queue.size():
		for step: Array in _adj.get(queue[at], []):
			if not seen.has(step[0]) and _open(e.s.v66["links"][step[1]]) and _passable(step[0], pid, -1, false):
				seen[step[0]] = true
				queue.append(step[0])
		at += 1
	return seen


func reach(pid: int) -> Dictionary:
	_adj = _adjacency()
	return _joined(pid, _entrances(pid))


func _targets(rns: Array) -> Dictionary:
	var out := {}
	for rn: String in rns:
		out[rn] = true
	return out


# ================================================================== orders
func set_favour(p: PlayerState, rn: String) -> bool:
	if not e.s.v66["regions"].has(rn) or _owner(rn) != p.pid:
		return false
	e.s.v66["nations"][p.pid]["favoured"] = rn
	return true


func set_supply(p: PlayerState, order: Array) -> bool:
	if order.size() != SUPPLY.size() or not SUPPLY.all(func(word): return order.has(word)):
		return false
	e.s.v66["nations"][p.pid]["supply"] = order.duplicate()
	return true


func project_first(p: PlayerState, id) -> bool:
	var list: Array = e.s.v66["projects"]
	var at := -1
	var first := -1
	for i in list.size():
		if int(list[i]["pid"]) != p.pid:
			continue
		if first < 0:
			first = i
		if int(list[i]["id"]) == int(id):
			at = i
	if at < 0:
		return false
	var chosen: Dictionary = list[at]
	list.remove_at(at)
	list.insert(first, chosen)
	return true


## Commodity Exchange: two of one good for one of another, once a round.
func exchange(p: PlayerState, give: String, get_: String) -> bool:
	var mods := _nmods(p.pid)
	var goods: Array = _q()["goods"]
	var n := int(_q()["exchange"]["give"])
	if not mods.has("exchange") or int(mods.get("exchanged", -1)) == e.s.turn or give == get_ \
			or not goods.has(give) or not goods.has(get_) or int(p.stock.get(give, 0)) < n:
		return false
	p.stock[give] = float(p.stock[give]) - n
	p.stock[get_] = float(p.stock.get(get_, 0.0)) + int(_q()["exchange"]["get"])
	mods["exchanged"] = e.s.turn
	return true


func _key(key: String) -> String:
	match key:
		"Ore":
			return "Materiel"
		"Gold":
			return "gold"
		"Works":
			return "works"
		"Veil":
			return "veil"
	return key


func can_pay(p: PlayerState, price: Dictionary) -> bool:
	for k: String in price:
		var key := _key(k)
		var have: float = p.gold if key == "gold" else (p.works if key == "works"
				else (e.s.veil if key == "veil" else float(p.stock.get(key, 0.0))))
		if float(price[k]) > 0.0 and have < float(price[k]):
			return false
	return true


func pay(p: PlayerState, price: Dictionary) -> bool:
	if not can_pay(p, price):
		return false
	for k: String in price:
		var key := _key(k)
		var n := float(price[k])
		if n <= 0.0:
			continue
		match key:
			"gold":
				p.gold -= n
			"works":
				p.works -= n
			"veil":
				e.s.veil -= n
				if e.cards != null and not e.rules.planning:
					e.cards.show_circles()
			_:
				p.stock[key] = float(p.stock.get(key, 0.0)) - n
	return true


# ================================================================== projects
func project(p: PlayerState, d: Dictionary) -> bool:
	var program: bool = d.get("program", false)
	var running: int = e.s.v66["projects"].filter(func(x): return int(x["pid"]) == p.pid and x.get("program", false)).size()
	if program and running >= int(_q()["max_programs"]):
		return false
	var left := int(d.get("left", d.get("total", 0)))
	e.s.v66["projects"].append({"id": e.s.next_id, "pid": p.pid, "card": d.get("card", ""), "what": d.get("what", ""),
		"rn": d.get("rn", ""), "tid": d.get("tid", ""), "link": d.get("link", ""), "arg": d.get("arg", {}).duplicate(true),
		"left": left, "total": int(d.get("total", left)), "program": program})
	e.s.next_id += 1
	e.s.v66["nations"][p.pid]["programs"] = running + (1 if program else 0)
	return true


func finish(done: Dictionary) -> void:
	if e.cards != null:
		e.cards.finish(done)


## The Works that orders left unspent go into projects, first in the list first.
func _build_projects(pid: int, works: int) -> int:
	var list: Array = e.s.v66["projects"]
	var spent := 0
	for x: Dictionary in list.duplicate():
		if int(x["pid"]) != pid:
			continue
		var n: int = mini(works - spent, int(x["left"]))
		x["left"] = int(x["left"]) - n
		spent += n
		if int(x["left"]) <= 0:
			list.erase(x)
			finish(x)
	e.s.v66["nations"][pid]["programs"] = list.filter(func(x): return int(x["pid"]) == pid and x.get("program", false)).size()
	return spent


# ================================================================== the Upkeep
func run() -> void:
	var s: GameState = e.s
	var seats: Array = e.seat_order()
	var goods: Array = _q()["goods"]
	_clear()
	_own_wonders()
	_adj = _adjacency()
	for l: Dictionary in s.v66["links"].values():
		l["used"] = 0
		l["goods"] = {}
		l["way"] = {}
		l["foreign"] = 0
		l["left"] = 0
	for rn: String in s.v66["regions"]:
		var r := _region(rn)
		r["short"] = {}
		r["net"] = {}
		r["left"] = {}
		r["idle"] = []
	for p: PlayerState in s.players:
		_open_books(p)
	for pid: int in seats:
		_entr[pid] = _entrances(pid)
		_reach[pid] = _joined(pid, _entr[pid])
	for pid: int in seats:
		_output(pid)
	for pid: int in seats:
		_demand(pid)
	if e.pol != null:
		for d: Dictionary in e.pol.deliveries():
			_deals.append({"contract": d["contract"], "want": int(d["want"]), "sent": 0, "pulled": 0, "held": 0})

	# a region eats and burns what it makes itself before anything travels
	for phase in 5:
		for pid: int in seats:
			for d: Dictionary in _phase(pid, phase):
				_take_local(d)
	for phase in 5:
		for pid: int in seats:
			for d: Dictionary in _phase(pid, phase):
				if d["cat"] != "plants":
					_take_network(d)
		for pid: int in seats:
			for d: Dictionary in _phase(pid, phase):
				if d["cat"] == "plants":
					_batch(d)
				else:
					_take_imports(d)
					_take_granary(d)
		if phase == 0:
			_promise(seats)
	_ship_rest(seats)
	for pid: int in seats:
		_send_in(pid)
	_net_bought()
	for pid: int in seats:
		_close_needs(pid)
	for pid: int in seats:
		_grow(pid)
	for good: String in goods:
		for p: PlayerState in s.players:
			p.stock[good] = float(_store[p.pid][good])
	_settle_contracts()
	for pid: int in seats:
		_money(pid)
	for pid: int in seats:
		var p: PlayerState = s.players[pid]
		# Works left over from the orders build; what no project takes is lost, and the new Works arrive
		var leftover := int(p.works)
		var spent := _build_projects(pid, leftover)
		p.works = float(_works[pid])
		_rec[pid]["works"] = {"leftover": leftover, "spent": spent, "lost": leftover - spent, "made": _works[pid]}
	_moods()
	_migrate(seats)
	_close_books(seats)


func _clear() -> void:
	for scratch: Dictionary in [_pool, _store, _promised, _ledger, _from_ledger, _rec, _entr, _reach, _transit, _dry, _works, _batches]:
		scratch.clear()
	_deals = []
	_demands = []


func _open_books(p: PlayerState) -> void:
	var pid := p.pid
	var nation: Dictionary = e.s.v66["nations"][pid]
	_store[pid] = {}
	_promised[pid] = {}
	_works[pid] = 0
	var ledger: Dictionary = nation.get("report", {}).get("bought", {}).duplicate()
	var rec := {"goods": {}, "stops": [], "grow": [], "move": [], "arrived_foreign": 0, "food": {"need": 0, "met": 0}}
	for good: String in _q()["goods"]:
		_store[pid][good] = int(p.stock.get(good, 0.0))
		_promised[pid][good] = 0
		var line := {}
		for word: String in RECEIPT:
			line[word] = 0
		line["before"] = _store[pid][good]
		rec["goods"][good] = line
	_rec[pid] = rec
	_ledger[pid] = ledger
	# bought goods that orders have spent since the last Upkeep were used
	for good: String in _q()["goods"]:
		var held := 0
		for key: String in ledger:
			if key.get_slice("|", 1) == good:
				held += int(ledger[key])
		if held > _store[pid][good]:
			_use_bought(pid, good, held - _store[pid][good])


func _use_bought(pid: int, good: String, n: int) -> void:
	for seller: int in e.seat_order():
		var key := "%d|%s" % [seller, good]
		var take: int = mini(n, int(_ledger[pid].get(key, 0)))
		if take <= 0:
			continue
		n -= take
		_ledger[pid][key] = int(_ledger[pid][key]) - take
		var deal := "%d|%d|%s" % [seller, pid, good]
		_from_ledger[deal] = int(_from_ledger.get(deal, 0)) + take


func _note(pid: int, good: String, word: String, n: int) -> void:
	_rec[pid]["goods"][good][word] += n


func _put(rn: String, good: String, n: int) -> void:
	if n == 0:
		return
	if not _pool.has(rn):
		_pool[rn] = {}
	_pool[rn][good] = int(_pool[rn].get(good, 0)) + n


func _here(rn: String, good: String) -> int:
	return int(_pool.get(rn, {}).get(good, 0))


func _net(rn: String, good: String, n: int) -> void:
	var net: Dictionary = _region(rn)["net"]
	net[good] = int(net.get(good, 0)) + n


func _output(pid: int) -> void:
	for rn: String in _mine(pid):
		_requisition(pid, rn)
		if int(_region(rn)["mood"]) <= 0 or _overrun(rn):
			continue
		var staff := _staff(rn)
		for tid: String in staff["dig"]:
			var good := _good(_site(tid))
			var n := _dug(rn, tid, staff["dig"][tid])
			_put(rn, good, n)
			_note(pid, good, "made", n)
			_net(rn, good, n)
		for good: String in _q()["goods"]:
			var found := _wonder(rn, good)
			if found > 0:
				_put(rn, good, found)
				_note(pid, good, "made", found)
				_net(rn, good, found)
		_works[pid] += _region_works(rn, staff)
		_charcoal(pid, rn, staff)


## Each forest territory fuels one plant batch of its region, or of a neighbour with the better process.
func _charcoal(pid: int, rn: String, staff: Dictionary) -> void:
	var hungry := 0
	for plant: Dictionary in staff["plants"]:
		hungry += int(plant["staffed"])
	if hungry <= 0:
		return
	var forests := 0
	for from: String in e.s.v66["regions"]:
		var kind := int(_mods(from).get("charcoal", 0))
		if _owner(from) != pid or kind <= 0:
			continue
		var beside: bool = kind >= 2 and _adj.get(from, []).any(func(step): return step[0] == rn)
		if from == rn or beside:
			forests += _tids(from).filter(func(t): return e.s.TT.get(t, "") == "forest" and not _taken(t, pid)).size()
	var n := mini(forests, hungry)
	_put(rn, "Fuel", n)
	_note(pid, "Fuel", "made", n)
	_net(rn, "Fuel", n)


## An occupier who requisitions takes half of what the occupied sites would give.
func _requisition(pid: int, rn: String) -> void:
	if String(e.s.v66["occupy"].get(rn, "")) != "requisition":
		return
	var taken := {}
	for tid: String in _tids(rn):
		var good := _good(_site(tid))
		if good == "" or not _taken(tid, pid) or int(e.s.occ[tid]) < 0:
			continue
		var per: int = int(_q()["per_level"]) if int(_region(rn)["stage"]) >= 2 else int(_q()["per_level_claimed"])
		var key := "%d|%s" % [int(e.s.occ[tid]), good]
		taken[key] = int(taken.get(key, 0)) + int(_site(tid).get("level", 0)) * per
	for key: String in taken:
		var by := int(key.get_slice("|", 0))
		var good := key.get_slice("|", 1)
		var n: int = int(taken[key]) / 2
		_store[by][good] += n
		_note(by, good, "captured", n)


# ------------------------------------------------------------------ what is needed
func _upkeep_units(pid: int) -> Dictionary:
	return e.war.upkeep_units(pid) if e.war != null else {}


## Where pid's ready units stand: {rn: units}. Abroad they are fed from the Capital.
func _army_weights(pid: int) -> Dictionary:
	var home := _mine(pid).filter(func(rn): return not _overrun(rn))
	var out := {}
	if home.is_empty():
		return out
	var base: String = _entr[pid][0] if not _entr[pid].is_empty() else home[0]
	for a: Dictionary in e.s.armies:
		if int(a.get("owner", -1)) != pid or a.get("reserve", false):
			continue
		var rn: String = e.s.T.get(a.get("ter", ""), {}).get("h", base)
		if not home.has(rn):
			rn = base
		out[rn] = int(out.get(rn, 0)) + a.get("units", []).size()
	if out.is_empty():
		out[base] = 1
	return out


## Whole units shared out by exact shares, the largest remainders first.
func _round_up(shares: Array) -> Dictionary:
	var sum := 0.0
	for share: Array in shares:
		sum += float(share[1])
	var left := ceili(sum - 0.0001)
	var out := {}
	var rest: Array = []
	for i in shares.size():
		var whole := floori(float(shares[i][1]) + 0.0001)
		out[shares[i][0]] = int(out.get(shares[i][0], 0)) + whole
		left -= whole
		rest.append([float(shares[i][1]) - whole, i])
	rest.sort_custom(func(a, b): return a[1] < b[1] if is_equal_approx(a[0], b[0]) else a[0] > b[0])
	for i in mini(left, rest.size()):
		out[shares[rest[i][1]][0]] += 1
	return out


func _want(pid: int, rn: String, cat: String, good: String, n: int) -> void:
	if n > 0:
		_demands.append({"pid": pid, "rn": rn, "cat": cat, "need": {good: n}, "have": {}, "done": false})


func _demand(pid: int) -> void:
	var units := _upkeep_units(pid)
	var held := _mine(pid).filter(func(rn): return not _overrun(rn))
	var armies := _army_weights(pid)
	var total := 0
	for rn: String in armies:
		total += int(armies[rn])
	var food: Array = []
	for rn: String in held:
		food.append([rn, float(_region(rn)["people"]) / int(_q()["people_per_grain"])])
	for rn: String in armies:
		food.append([rn, float(units.get("grain", 0)) * armies[rn] / total])
	var meals := _round_up(food)
	for rn: String in meals:
		_want(pid, rn, "food", "Grain", meals[rn])
		_rec[pid]["food"]["need"] += meals[rn]
	var engines: Array = []
	for rn: String in armies:
		engines.append([rn, float(units.get("fuel", 0)) * armies[rn] / total])
	var burn := _round_up(engines)
	for rn: String in burn:
		_want(pid, rn, "armies", "Fuel", burn[rn])
	var batches := _plan_plants(pid, held)
	_rail(pid, int(units.get("fuel", 0)), batches)
	for rn: String in held:
		if _town(rn):
			_want(pid, rn, "towns", "Luxuries", int(_q()["town_luxuries"]))


## One demand for every batch a staffed plant could run. Returns the Fuel they would burn.
func _plan_plants(pid: int, held: Array) -> int:
	var fuel := 0
	var idle_turn: bool = e.s.turn % 2 == 0 and _opposed(pid, "Industrialists")
	for rn: String in held:
		var r := _region(rn)
		var staff := _staff(rn)
		var batches: Array = []
		var plants := 0
		for plant: Dictionary in staff["plants"]:
			var tid: String = plant["tid"]
			var at := "%s|%d" % [tid, plant["i"]]
			var b: Dictionary = _site(tid)["builds"][plant["i"]]
			var why := ""
			if int(r["mood"]) <= 0:
				why = "Mutinous"
			elif b.get("state", "ok") == "damaged":
				why = "damaged"
			elif _stopped(tid):
				why = "stopped"
			elif plant["staffed"] <= 0:
				why = "no worker"
			elif idle_turn:
				why = "Industrialists"
				idle_turn = false
			var n: int = 0 if why != "" else int(plant["staffed"])
			if n > 0:
				n += int(_site(tid).get("mods", {}).get("shift", 0))
				plants += 1
			_batches[at] = {"ran": 0, "why": why, "tid": tid, "i": plant["i"], "rn": rn, "id": plant["id"], "pid": pid}
			for k in n:
				var need: Dictionary = _q()["plants"][plant["id"]]["in"].duplicate()
				batches.append({"pid": pid, "rn": rn, "cat": "plants", "need": need, "have": {}, "done": false,
					"at": at, "first": k == 0, "id": plant["id"]})
		# Fuel-saving Engines: one Fuel less for each plant, never below 1 for the region
		if int(_mods(rn).get("saving", 0)) > 0:
			var burnt := 0
			for d: Dictionary in batches:
				burnt += int(d["need"].get("Fuel", 0))
			var saved := mini(plants, burnt - 1)
			for d: Dictionary in batches:
				if saved > 0 and d["first"] and d["need"].has("Fuel"):
					d["need"]["Fuel"] = int(d["need"]["Fuel"]) - 1
					if d["need"]["Fuel"] <= 0:
						d["need"].erase("Fuel")
					saved -= 1
		for d: Dictionary in batches:
			fuel += int(d["need"].get("Fuel", 0))
		_demands.append_array(batches)
	return fuel


## Rail burns 1 Fuel for every three links, all or nothing: without it the rails move what a road does.
func _rail(pid: int, engine_fuel: int, plant_fuel: int) -> void:
	var rails := 0
	for l: Dictionary in e.s.v66["links"].values():
		if l["kind"] == "rail" and _owner(l["a"]) == pid and _owner(l["b"]) == pid:
			rails += 1
	if rails == 0:
		return
	var need := ceili(float(rails) / int(_q()["rail_links_per_fuel"]))
	var have: int = _total(pid, "Fuel")
	for word: String in _turns(pid):
		if word == "rail":
			break
		have -= engine_fuel if word == "armies" else plant_fuel
	if have < need or _entr[pid].is_empty():
		_dry[pid] = true
		_rec[pid]["stops"].append(["The rail has no Fuel", ""])
	else:
		_demands.append({"pid": pid, "rn": _entr[pid][0], "cat": "rail", "need": {"Fuel": need}, "have": {}, "done": false})


## What comes first after food. An online player's copy does not hold a rival's order; a forecast there takes the usual one.
func _turns(pid: int) -> Array:
	var own: Array = e.s.v66["nations"][pid]["supply"]
	return own if own.size() == 3 else ["armies", "rail", "plants"]


## Food, then the nation's own order of armies, rail and plants, then the towns.
func _phase(pid: int, phase: int) -> Array:
	var cat: String = "food" if phase == 0 else ("towns" if phase == 4 else _turns(pid)[phase - 1])
	return _demands.filter(func(d): return d["pid"] == pid and d["cat"] == cat)


# ------------------------------------------------------------------ supply
func _lacking(d: Dictionary, good: String) -> int:
	return int(d["need"][good]) - int(d["have"].get(good, 0))


func _give(d: Dictionary, good: String, n: int) -> void:
	d["have"][good] = int(d["have"].get(good, 0)) + n


func _take_local(d: Dictionary) -> void:
	for good: String in d["need"]:
		var n: int = mini(_lacking(d, good), _here(d["rn"], good))
		if n > 0:
			_put(d["rn"], good, -n)
			_give(d, good, n)


## The store and every surplus of the nation's joined regions, whether or not a link still has room.
func _total(pid: int, good: String) -> int:
	var n: int = _store[pid][good]
	for rn: String in _pool:
		if _owner(rn) == pid and _reach[pid].has(rn):
			n += _here(rn, good)
	return n


## Surplus regions first (what stays there may be lost), the store after.
func _take_network(d: Dictionary) -> void:
	var pid: int = d["pid"]
	var rn: String = d["rn"]
	if not _reach[pid].has(rn):
		return
	for good: String in d["need"]:
		var n: int = mini(_lacking(d, good), _total(pid, good) - int(_promised[pid][good]))
		for from: String in _surplus(pid, good):
			if n <= 0:
				break
			var moved := _carry([from], {rn: true}, mini(n, _here(from, good)), good, pid)
			_put(from, good, -moved)
			_give(d, good, moved)
			n -= moved
		var taken: int = mini(n, _store[pid][good])
		if taken > 0:
			taken = _carry(_entr[pid], {rn: true}, taken, good, pid)
			_store[pid][good] -= taken
			_use_bought(pid, good, taken)
			_give(d, good, taken)


func _surplus(pid: int, good: String) -> Array:
	return _pool.keys().filter(func(rn): return _owner(rn) == pid and _reach[pid].has(rn) and _here(rn, good) > 0)


# ------------------------------------------------------------------ contracts
func _domestic(pid: int) -> bool:
	return _policy(pid, "domestic_first")


## What the seller still needs of a good for itself.
func _own_need(pid: int, good: String) -> int:
	var n := 0
	for d: Dictionary in _demands:
		if d["pid"] == pid and not d["done"] and d["need"].has(good) and _reach[pid].has(d["rn"]):
			n += maxi(0, _lacking(d, good))
	return n


## A seller keeps its own table first, then what it has promised, then its armies and works.
func _promise(seats: Array) -> void:
	for d: Dictionary in _demands:
		if d["cat"] == "food":
			d["done"] = true
	for pid: int in seats:
		for x: Dictionary in _deals:
			var c: Dictionary = x["contract"]
			var from := int(c["from"])
			if from != pid or _domestic(from):
				continue
			var good := _key(c["good"])
			var n: int = clampi(x["want"] - x["sent"], 0, maxi(0, _total(from, good) - int(_promised[from][good])))
			x["held"] = n
			_promised[from][good] += n


## Ships up to n of one delivery to `targets`; returns what arrived.
func _ship(x: Dictionary, targets: Dictionary, n: int) -> int:
	var c: Dictionary = x["contract"]
	var from := int(c["from"])
	var to := int(c["to"])
	var good := _key(c["good"])
	var free: int = _total(from, good) - (int(_promised[from][good]) - int(x["held"]))
	if _domestic(from):
		free -= _own_need(from, good)
	n = mini(mini(n, int(x["want"]) - int(x["sent"])), free)
	if n <= 0 or _entr[from].is_empty():
		return 0
	var sent := _ship_by(x, targets, n, false)
	for smuggler: int in [to, from]:
		var mods := _nmods(smuggler)
		var run: Dictionary = mods.get("smuggle", {})
		if sent >= n or run.is_empty() or _key(run.get("good", "")) != good:
			continue
		var extra := _ship_by(x, targets, mini(n - sent, int(run.get("n", 0))), true)
		run["n"] = int(run["n"]) - extra
		sent += extra
	var used: int = mini(sent, int(x["held"]))
	x["held"] -= used
	_promised[from][good] -= used
	x["sent"] += sent
	_note(from, good, "sold", sent)
	_note(to, good, "bought", sent)
	return sent


func _ship_by(x: Dictionary, targets: Dictionary, n: int, free_pass: bool) -> int:
	var from := int(x["contract"]["from"])
	var to := int(x["contract"]["to"])
	var good := _key(x["contract"]["good"])
	var sent := 0
	for rn: String in _surplus(from, good):
		if sent >= n:
			return sent
		var moved := _carry([rn], targets, mini(n - sent, _here(rn, good)), good, from, to, true, free_pass)
		_put(rn, good, -moved)
		sent += moved
	var stored: int = mini(n - sent, _store[from][good])
	if stored > 0:
		stored = _carry(_entr[from], targets, stored, good, from, to, true, free_pass)
		_store[from][good] -= stored
		_use_bought(from, good, stored)
		sent += stored
	return sent


func _take_imports(d: Dictionary) -> void:
	var pid: int = d["pid"]
	for good: String in d["need"]:
		for x: Dictionary in _deals:
			var c: Dictionary = x["contract"]
			if _lacking(d, good) <= 0:
				break
			if int(c["to"]) != pid or _key(c["good"]) != good:
				continue
			var got := _ship(x, {d["rn"]: true}, _lacking(d, good))
			x["pulled"] += got
			_give(d, good, got)


## What no one asked for on the way goes to the buyer's store.
func _ship_rest(seats: Array) -> void:
	for d: Dictionary in _demands:
		d["done"] = true
	for pid: int in seats:
		for x: Dictionary in _deals:
			var c: Dictionary = x["contract"]
			if int(c["to"]) != pid or _entr[pid].is_empty():
				continue
			var got := _ship(x, _targets(_entr[pid]), int(x["want"]) - int(x["sent"]))
			_store[pid][_key(c["good"])] += got
	for pid: int in seats:
		for good: String in _promised[pid]:
			_promised[pid][good] = 0


## Only the net flow of a good between two nations counts, so that sending it round in a circle earns nothing.
func _net_bought() -> void:
	var net := {}
	for x: Dictionary in _deals:
		var c: Dictionary = x["contract"]
		var there := "%d|%d|%s" % [int(c["from"]), int(c["to"]), _key(c["good"])]
		var back := "%d|%d|%s" % [int(c["to"]), int(c["from"]), _key(c["good"])]
		net[there] = int(net.get(there, 0)) + int(x["sent"])
		net[back] = int(net.get(back, 0)) - int(x["sent"])
	for x: Dictionary in _deals:
		var c: Dictionary = x["contract"]
		var from := int(c["from"])
		var to := int(c["to"])
		var good := _key(c["good"])
		var deal := "%d|%d|%s" % [from, to, good]
		var left: int = maxi(0, int(net[deal]))
		x["used"] = mini(left, int(x["pulled"]))
		left -= x["used"]
		var stored: int = mini(left, int(x["sent"]) - int(x["pulled"]))
		if stored > 0:
			var key := "%d|%s" % [from, good]
			_ledger[to][key] = int(_ledger[to].get(key, 0)) + stored
		net[deal] = maxi(0, int(net[deal])) - x["used"] - maxi(0, stored)


## Tells politics what was carried and used. Called after growth, the last thing to eat from the store.
func _settle_contracts() -> void:
	if e.pol == null:
		return
	for x: Dictionary in _deals:
		var c: Dictionary = x["contract"]
		var deal := "%d|%d|%s" % [int(c["from"]), int(c["to"]), _key(c["good"])]
		var used: int = int(x.get("used", 0)) + int(_from_ledger.get(deal, 0))
		_from_ledger.erase(deal)
		e.pol.delivered(c, x["sent"], used)
	# bought earlier, used now, and nothing shipped this round
	for c: Dictionary in e.s.v66["contracts"]:
		var deal := "%d|%d|%s" % [int(c["from"]), int(c["to"]), _key(c["good"])]
		if _from_ledger.has(deal) and not _deals.any(func(x): return x["contract"] == c):
			e.pol.delivered(c, 0, _from_ledger[deal])
			_from_ledger.erase(deal)


# ------------------------------------------------------------------ eating and working
func _take_granary(d: Dictionary) -> void:
	if d["cat"] != "food":
		return
	var rn: String = d["rn"]
	var n: int = mini(_lacking(d, "Grain"), int(_mods(rn).get("stock", 0)))
	if n > 0:
		_mods(rn)["stock"] = int(_mods(rn)["stock"]) - n
		_give(d, "Grain", n)
		_note(d["pid"], "Grain", "kept", -n)


## A batch runs with all its inputs or takes none of them.
func _batch(d: Dictionary) -> void:
	var saved := _save()
	var held: Dictionary = d["have"].duplicate()
	_take_network(d)
	_take_imports(d)
	var short := ""
	for good: String in d["need"]:
		if _lacking(d, good) > 0:
			short = good
			break
	d["done"] = true
	var plant: Dictionary = _batches[d["at"]]
	if short == "":
		_run_batch(d, plant)
		return
	_restore(saved)
	d["have"] = {}
	for good: String in held:
		_put(d["rn"], good, held[good])
	var word := "Ore" if short == "Materiel" else short
	if not _reach[d["pid"]].has(d["rn"]):
		plant["why"] = "cut off"
	elif _total(d["pid"], short) > 0:
		plant["why"] = "link full"
	else:
		plant["why"] = "no %s" % word


func _save() -> Dictionary:
	var links := {}
	for key: String in e.s.v66["links"]:
		var l: Dictionary = e.s.v66["links"][key]
		links[key] = [l["used"], l["goods"].duplicate(), l["foreign"], l.get("way", {}).duplicate(true)]
	var smuggle := {}
	for p: PlayerState in e.s.players:
		var run: Dictionary = _nmods(p.pid).get("smuggle", {})
		if not run.is_empty():
			smuggle[p.pid] = int(run.get("n", 0))
	return {"links": links, "pool": _pool.duplicate(true), "store": _store.duplicate(true),
		"promised": _promised.duplicate(true), "ledger": _ledger.duplicate(true), "from": _from_ledger.duplicate(),
		"rec": _rec.duplicate(true), "transit": _transit.duplicate(), "smuggle": smuggle,
		"deals": _deals.map(func(x): return [x["sent"], x["pulled"], x["held"]])}


func _restore(saved: Dictionary) -> void:
	for key: String in saved["links"]:
		var l: Dictionary = e.s.v66["links"][key]
		l["used"] = saved["links"][key][0]
		l["goods"] = saved["links"][key][1]
		l["foreign"] = saved["links"][key][2]
		l["way"] = saved["links"][key][3]
	_pool = saved["pool"]
	_store = saved["store"]
	_promised = saved["promised"]
	_ledger = saved["ledger"]
	_from_ledger = saved["from"]
	_rec = saved["rec"]
	_transit = saved["transit"]
	for pid: int in saved["smuggle"]:
		_nmods(pid)["smuggle"]["n"] = saved["smuggle"][pid]
	for i in _deals.size():
		_deals[i]["sent"] = saved["deals"][i][0]
		_deals[i]["pulled"] = saved["deals"][i][1]
		_deals[i]["held"] = saved["deals"][i][2]


func _run_batch(d: Dictionary, plant: Dictionary) -> void:
	var pid: int = d["pid"]
	var rn: String = d["rn"]
	plant["ran"] += 1
	for good: String in d["need"]:
		_note(pid, good, "used", int(d["need"][good]))
		_net(rn, good, -int(d["need"][good]))
	var made: Dictionary = _q()["plants"][d["id"]]["out"]
	for good: String in made:
		var n := int(made[good])
		if d["first"] and int(_region(rn)["mood"]) == 1:
			n = maxi(0, n - 1)
		if d["first"] and String(_mods(rn).get("combine", "")) == d["id"]:
			var same := _batches.values().filter(func(x): return x["rn"] == rn and x["id"] == d["id"])
			var ran := same.filter(func(x): return x["ran"] > 0).size()
			if same.size() >= 2 and ran <= 2:
				n += 1
		if good == "works":
			_works[pid] += n
		else:
			_put(rn, good, n)
			_note(pid, good, "made", n)
			_net(rn, good, n)


## Whatever is left in the regions travels to the store. A Granary keeps its share; what finds no room is lost.
func _send_in(pid: int) -> void:
	for good: String in _q()["goods"]:
		for rn: String in _pool.keys():
			var n := _here(rn, good)
			if _owner(rn) != pid or n <= 0:
				continue
			if good == "Grain":
				var granary := _build(rn, "granary")
				if not granary.is_empty():
					var holds := int(_q()["granary"][clampi(int(granary.get("level", 1)), 1, 2) - 1])
					var keep: int = clampi(holds - int(_mods(rn).get("stock", 0)), 0, n)
					_mods(rn)["stock"] = int(_mods(rn).get("stock", 0)) + keep
					_note(pid, good, "kept", keep)
					n -= keep
			var moved := 0
			if _reach[pid].has(rn):
				moved = _carry([rn], _targets(_entr[pid]), n, good, pid)
				_store[pid][good] += moved
			if n > moved:
				_region(rn)["left"][good] = n - moved
				_note(pid, good, "lost", n - moved)
				_mark_full(rn, pid, n - moved)
			_pool[rn][good] = 0


## The first full link on the way home carries the mark.
func _mark_full(rn: String, pid: int, n: int) -> void:
	var found = _find([rn], _targets(_entr[pid]), pid, -1, false, false)
	if found == null:
		return
	for key: String in found:
		var l: Dictionary = e.s.v66["links"][key]
		if int(l["used"]) >= cap(key):
			l["left"] = int(l["left"]) + n
			return


func _close_needs(pid: int) -> void:
	for d: Dictionary in _demands:
		if d["pid"] != pid or d["cat"] == "plants":
			continue
		for good: String in d["need"]:
			var got := int(d["have"].get(good, 0))
			_note(pid, good, "used", got)
			_net(d["rn"], good, -got)
			if d["cat"] == "food":
				_rec[pid]["food"]["met"] += got
			var short: int = int(d["need"][good]) - got
			if short > 0:
				var missing: Dictionary = _region(d["rn"])["short"]
				missing[good] = int(missing.get(good, 0)) + short


# ------------------------------------------------------------------ growth
## Each new mouth costs two Grain the nation can spare: after them, the store must still cover next round's gap.
func _grow(pid: int) -> void:
	var nation: Dictionary = e.s.v66["nations"][pid]
	var cost := int(_q()["growth_grain"])
	var line: Dictionary = _rec[pid]["goods"]["Grain"]
	var made: int = line["made"] + line["bought"] - line["sold"]
	var mouths := float(_upkeep_units(pid).get("grain", 0))
	for rn: String in _mine(pid):
		if not _overrun(rn):
			mouths += float(_region(rn)["people"]) / int(_q()["people_per_grain"])
	for i in int(_q()["growth_max"]):
		var next := ceili(mouths + 1.0 / int(_q()["people_per_grain"]) - 0.0001)
		if _store[pid]["Grain"] - cost < maxi(0, next - made):
			return
		var choices := _mine(pid).filter(func(rn): return not _overrun(rn) and not _region(rn)["short"].has("Grain") \
				and int(_region(rn)["mood"]) > 0 and int(_region(rn)["people"]) < _room(rn) and _reach[pid].has(rn))
		if choices.is_empty():
			return
		choices.sort_custom(func(a, b): return _draw_of(a, nation["favoured"]) > _draw_of(b, nation["favoured"]))
		_store[pid]["Grain"] -= cost
		_use_bought(pid, "Grain", cost)
		_note(pid, "Grain", "used", cost)
		_add_people(choices[0], 1)
		_rec[pid]["grow"].append(choices[0])
		mouths += 1.0 / int(_q()["people_per_grain"])


## Jobs going spare.
func _vacancies(rn: String) -> int:
	var pid := _owner(rn)
	var places := 0
	for tid: String in _tids(rn):
		if _taken(tid, pid):
			continue
		var site := _site(tid)
		if _good(site) != "":
			places += int(site.get("level", 0))
		if int(_region(rn)["stage"]) >= 2:
			for b: Dictionary in site.get("builds", []):
				if _q()["plants"].has(b["id"]):
					places += int(b.get("level", 1)) if int(_region(rn)["stage"]) >= 3 else 1
	return places - int(_region(rn)["people"])


func _draw_of(rn: String, favoured: String) -> int:
	return (1000 if rn == favoured else 0) + clampi(_vacancies(rn), -20, 20) * 10 + int(_region(rn)["mood"])


# ------------------------------------------------------------------ gold
func _money(pid: int) -> void:
	var p: PlayerState = e.s.players[pid]
	var nation: Dictionary = e.s.v66["nations"][pid]
	var held := _mine(pid).filter(func(rn): return not _overrun(rn))
	var people := 0
	var markets := 0
	for rn: String in held:
		people += int(_region(rn)["people"])
		var mood := int(_region(rn)["mood"])
		for tid: String in _tids(rn):
			if _taken(tid, pid) or mood <= 0:
				continue
			for b: Dictionary in _site(tid).get("builds", []):
				if b["id"] == "market" and b.get("state", "ok") != "damaged":
					markets += maxi(0, int(_q()["market_gold"]) - (1 if mood == 1 else 0))
	var units := _upkeep_units(pid)
	var foreign := int(_transit.get(pid, 0))
	_rec[pid]["crossed"] = foreign
	var per := int(_q()["freight_units_per_gold"])
	var transit := foreign / per
	if transit > 0 and _policy(pid, "free_trade"):
		transit += 1
	var freight: int = foreign / per if nation["mods"].has("company") else 0
	var wonders: int = e.cards.wonder_effect(pid, "gold") if e.cards != null else 0
	var line := {"wonders": wonders, "before": int(p.gold), "taxes": people / int(_q()["people_per_gold"]), "markets": markets,
		"transit": transit, "freight": freight, "regions": maxi(0, _mine(pid).size() - int(_q()["free_regions"])),
		"wages": ceili(float(units.get("gold", 0))), "charters": _mine(pid).size() / 2 if _policy(pid, "local_charters") else 0,
		"loans": 0, "unpaid": 0}
	var loans: Array = []
	for loan: Array in nation["loans"]:
		line["loans"] += int(loan[1])
		if int(loan[0]) > 1:
			loans.append([int(loan[0]) - 1, loan[1]])
	nation["loans"] = loans
	var after: int = line["before"] + line["taxes"] + line["markets"] + line["transit"] + line["freight"] + line["wonders"] \
			- line["regions"] - line["wages"] - line["charters"] - line["loans"]
	line["unpaid"] = maxi(0, -after)
	line["after"] = maxi(0, after)
	p.gold = float(line["after"])
	_rec[pid]["gold"] = line


# ------------------------------------------------------------------ mood
## One step a round at most, with every cause listed; with none the region drifts back to Steady.
func _moods() -> void:
	for rn: String in e.s.v66["regions"]:
		var pid := _owner(rn)
		if pid < 0:
			continue
		var r := _region(rn)
		var mood := int(r["mood"])
		var short: Dictionary = r["short"]
		r["hungry"] = int(r.get("hungry", 0)) + 1 if short.has("Grain") else 0
		var cut: bool = not _overrun(rn) and not _reach[pid].has(rn)
		r["cut"] = int(r.get("cut", 0)) + 1 if cut else 0
		var why: Array = []
		if short.has("Grain") and not (r["hungry"] <= int(_q()["granary_grace"]) and not _build(rn, "granary").is_empty()):
			why.append(["Hunger", -1])
		if int(r["people"]) > _room(rn):
			why.append(["Crowded", -1])
		if _tids(rn).any(func(t): return _taken(t, pid)):
			why.append(["Occupied", -1])
		if cut:
			why.append(["Cut off", -1])
		if _town(rn):
			why.append(["No Luxuries", -1] if short.has("Luxuries") else ["Luxuries", 1])
		if _policy(pid, "factory_act") and _has_plant(rn):
			why.append(["Factory Act", 1])
		var cap_ := 4
		var capped := ""
		if _policy(pid, "central_control"):
			cap_ = 3
			capped = "Central Control"
		if _policy(pid, "long_hours") and _has_plant(rn):
			cap_ = 2
			capped = "Long Hours"
		var step := 0
		for cause: Array in why:
			step += int(cause[1])
		step = clampi(step, -1, 1)
		if why.is_empty() and mood != 2:
			step = signi(2 - mood)
			why.append(["Settling down", step])
		# the Clergy's comfort: a low region recovers a step faster, and recovers where it would only have held
		if mood < 2 and step >= 0 and _backing(pid, "Clergy") and not why.any(func(c): return c[1] < 0):
			step = mini(step + 1, 2 - mood)
			why.append(["The Clergy", 1])
		if mood + step > cap_:
			step = maxi(-1, cap_ - mood) if mood >= cap_ else cap_ - mood
			if step < 0:
				why.append([capped, step])
		# a Wonder is a floor, not a push: a push would be undone by the drift back the next round
		var floor_ := _wonder(rn, "mood")
		if floor_ > 0 and step < 0 and mood + step < floor_:
			step = mini(0, floor_ - mood)
			why.append([e.cards.wonder_name(rn), 1])
		var words := ", ".join(why.map(func(c): return c[0]))
		if step != 0:
			if e.land != null:
				e.land.mood(rn, step, words)
			else:
				r["mood"] = clampi(mood + step, 0, 4)
		r["why"] = why
		r["mut"] = int(r.get("mut", 0)) + 1 if int(r["mood"]) == 0 else 0


func _has_plant(rn: String) -> bool:
	return _q()["plant_order"].any(func(id): return not _build(rn, id).is_empty())


# ------------------------------------------------------------------ migration
func _unhappy(rn: String) -> String:
	var r := _region(rn)
	if r["short"].has("Grain"):
		return "hunger"
	if int(r["people"]) > _room(rn):
		return "crowding"
	return "mood" if int(r["mood"]) <= 1 else ""


## Is the way open for pid's people into the land of `to`?
func _border_open(pid: int, to: int, rn: String) -> bool:
	if pid == to:
		return true
	if to < 0 or e.rules.at_war(pid, to):
		return false
	return _policy(to, "open_settlement") or (e.pol != null and e.pol.may_cross(pid, rn))


## One person may leave each hungry, crowded or Sullen region for the best linked place with room.
func _migrate(seats: Array) -> void:
	var leaving: Array = []
	for pid: int in seats:
		for rn: String in _mine(pid):
			if not _overrun(rn) and int(_region(rn)["people"]) > 1 and _unhappy(rn) != "":
				leaving.append([pid, rn])
	for pair: Array in leaving:
		var pid: int = pair[0]
		var rn: String = pair[1]
		var best := ""
		var score := -100000
		for step: Array in _adj.get(rn, []):
			var to: String = step[0]
			var owner := _owner(to)
			if owner < 0 or not _open(e.s.v66["links"][step[1]]) or _overrun(to) or _unhappy(to) != "" \
					or int(_region(to)["people"]) >= _room(to) or int(_region(to)["mood"]) < 2 \
					or not _border_open(pid, owner, to):
				continue
			var draw := int(_region(to)["mood"]) * 100 + clampi(_vacancies(to), -20, 20)
			if _policy(owner, "open_settlement"):
				draw += 1000
			if draw > score:
				score = draw
				best = to
		if best == "":
			continue
		_add_people(rn, -1)
		_add_people(best, 1)
		var owner := _owner(best)
		_rec[pid]["move"].append([rn, best])
		if owner != pid:
			_rec[owner]["move"].append([rn, best])
			_rec[owner]["arrived_foreign"] += 1
			var marks: Dictionary = e.s.v66["nations"][owner]["marks"]
			marks["abroad"] = int(marks.get("abroad", 0)) + 1


# ------------------------------------------------------------------ the books
func _close_books(seats: Array) -> void:
	for key: String in _batches:
		var plant: Dictionary = _batches[key]
		var tid: String = plant["tid"]
		var b: Dictionary = _site(tid)["builds"][plant["i"]]
		b["ran"] = plant["ran"]
		var idle: bool = plant["ran"] == 0
		b["why"] = plant["why"] if idle else ""
		if b.get("state", "ok") != "damaged":
			b["state"] = "idle" if idle else "ok"
		if idle:
			_region(plant["rn"])["idle"].append([tid, plant["id"], plant["why"]])
			var name_: String = _q()["buildings"][plant["id"]]["name"]
			_rec[plant["pid"]]["stops"].append(["%s idle: %s" % [name_, plant["why"]], plant["rn"]])
			if e.est != null:
				e.est.event(plant["pid"], "plant_idle", {"rn": plant["rn"], "tid": tid})
	for link_key: String in e.s.v66["links"]:
		e.s.v66["links"][link_key]["cap"] = cap(link_key)
	for site: Dictionary in e.s.v66["sites"].values():
		site.get("mods", {}).erase("shift")
		site.get("mods", {}).erase("plenty")
	for pid: int in seats:
		var rec: Dictionary = _rec[pid]
		for good: String in _q()["goods"]:
			rec["goods"][good]["after"] = _store[pid][good]
		var hungry := false
		for rn: String in _mine(pid):
			var r := _region(rn)
			if r["short"].has("Grain"):
				hungry = true
				rec["stops"].append(["Hungry: %d Grain short" % r["short"]["Grain"], rn])
			if int(r.get("cut", 0)) > 0:
				rec["stops"].append(["Cut off", rn])
			for good: String in r["left"]:
				rec["stops"].append(["%d %s left behind" % [r["left"][good], "Ore" if good == "Materiel" else good], rn])
		for key: String in _ledger[pid].keys():
			if int(_ledger[pid][key]) <= 0:
				_ledger[pid].erase(key)
		rec["bought"] = _ledger[pid].duplicate()
		_nmods(pid).erase("smuggle")
		e.s.v66["nations"][pid]["report"] = rec
		if e.est != null:
			if hungry:
				e.est.event(pid, "hunger", {})
			elif int(rec["food"]["need"]) > 0:
				e.est.event(pid, "fed_and_housed", {})


# ================================================================== the forecast
## The next Upkeep, run on a copy. One run serves every seat and is made once for the game as it stands, since a screen
## asks for it many times over; each caller gets its own.
func forecast(pid: int) -> Dictionary:
	return forecasts()[pid].duplicate(true)


## {pid: forecast} for every seat. Read only.
func forecasts() -> Dictionary:
	var now := _signature()
	if _seen.is_empty() or _seen[0] != now:
		_seen = [now, _run_ahead()]
	return _seen[1]


## Everything Snapshot.clone_rules() hands to the copy that the forecast is run on, as one hash each; so a forecast
## cannot outlive any change to the game, whoever made it. The parts that never change after setup are left out.
func _signature() -> Array:
	var s: GameState = e.s
	var out: Array = [s.get_instance_id(), hash(s.seas), s.rng.seed, s.rng.state, hash(e.rules.q)]
	for prop: String in Snapshot.STATE_PROPS:
		out.append(hash(s.get(prop)))
	for p: PlayerState in s.players:
		if _player_vars.is_empty():
			for prop: Dictionary in p.get_property_list():
				if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
					_player_vars.append(prop["name"])
		for name_: String in _player_vars:
			out.append(hash(p.get(name_)))
	return out


func _run_ahead() -> Dictionary:
	var clone := Snapshot.clone_rules(e.rules)
	var copy = clone.v66
	copy.eco.run()
	var links := {}
	for key: String in copy.s.v66["links"]:
		var l: Dictionary = copy.s.v66["links"][key]
		if int(l["used"]) > 0:
			links[key] = {"used": l["used"], "way": l["way"]}
	var all := {}
	for p: PlayerState in e.s.players:
		var rec: Dictionary = copy.s.v66["nations"][p.pid]["report"]
		var goods := {}
		for good: String in rec["goods"]:
			var line: Dictionary = rec["goods"][good]
			var have := int(p.stock.get(good, 0.0))
			var after: int = line["after"]
			goods[good] = {"now": have, "make": line["made"], "use": line["used"], "in": line["bought"] + line["captured"],
				"out": line["sold"], "lost": line["lost"], "kept": line["kept"], "after": after,
				"rounds": after / (have - after) if after < have else -1}
		all[p.pid] = {"goods": goods, "works": int(rec["works"]["made"]), "gold": rec["gold"]["after"] - int(p.gold),
			"stops": rec["stops"], "grow": rec["grow"], "move": rec["move"], "links": links}
	clone.dispose()
	return all
