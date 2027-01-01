## Caravans and Merchantmen: destinations, paths over the mini-hexes, the journey, the standing route and what cuts it.
extends RefCounted

const Names := preload("res://ui/names.gd")
const Freight := preload("res://core/v65/freight.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


func _t() -> Dictionary:
	return Content.table("ROUTES")


# ------------------------------------------------------------------ slots and who may trade
func slots(p: PlayerState) -> int:
	var n: int = int(_t()["slots"]) + int(rules.estate_effect(p, "route_slots")) + int(rules.law(p, "route_slot"))
	for tid in rules.territories_of(p.pid):
		if s.TTYPE.get(tid, "") in ["Market", "Harbour"]:
			n += 1
	for r in s.owned(p.pid):
		n += int(rules.dev.total(r, "slots"))
	return clampi(n, 0, int(_t()["slots_max"]))


## Routes holding a slot: a captured merchant holds none.
func used(p: PlayerState) -> int:
	return s.trade.filter(func(r): return r["owner"] == p.pid and r["state"] != "captured").size()


## Standing charters and bilateral routes that actually delivered at the last Upkeep.
func active(p: PlayerState) -> Array:
	return s.trade.filter(func(r):
		return r["owner"] == p.pid and r["state"] == "standing" and not r["cut"] \
			and (not rules.has_v65_rules() or rules.owner_of(r["to"]) < 0 or not r.get("delivery", {}).get("goods", {}).is_empty()))


## May nothing run between these two nations? A law of either, or a term of peace.
func embargoed(a: int, b: int) -> bool:
	for pair in [[a, b], [b, a]]:
		var law = s.players[pair[0]].policies.get("Embargo")
		if law is int and law == pair[1]:
			return true
		for t in s.treaties:
			if t["kind"] == "Embargoed" and t["a"] == pair[0] and t["data"]["against"] == pair[1]:
				return true
	return false


## `to` is a pid or a kingdom's name.
func _closed(pid: int, to: Variant) -> bool:
	if to is int:
		return rules.at_war(pid, to) or embargoed(pid, to)
	return to == null or s.wars.has("%d|%s" % [pid, to])


## The territory of holding r a route of this kind starts from, or "".
func origin(p: PlayerState, r: Dictionary, sea: bool) -> String:
	var type := "Harbour" if sea else "Market"
	var tids: Array = r["terr"].keys()
	tids.sort()
	for tid in tids:
		if s.TTYPE.get(tid, "") == type and rules.owner_of(tid) == p.pid and not s.occ.has(tid) and not rules.ppl.besieged(tid):
			if not sea or not rules.war.blockaded(tid):
				return tid
	return ""


# ------------------------------------------------------------------ destinations
## Up to 4 places a merchant from this region could go: {"to", "sea", "owner", "income", "gain", "rounds",
## "risk", "rumour", "path"}. Stable within a round.
func destinations(p: PlayerState, r: Dictionary) -> Array:
	# an online client can't work them out itself: the host sends what it found
	if s.route_offers.has(r.get("name", "")) and r.get("owner") == p.pid:
		return s.route_offers[r["name"]].duplicate(true)
	var all: Array = []
	for sea in [false, true]:
		var from := origin(p, r, sea)
		if from == "":
			continue
		var goals := {}
		for tid in s.T:
			if _is_destination(p, tid):
				goals[tid] = true
		var paths := _paths(p, from, goals, sea)
		for tid in paths:
			all.append({"to": tid, "sea": sea, "path": paths[tid]})
	if all.is_empty():
		return []
	all.sort_custom(func(a, b): return a["to"] < b["to"] if a["path"].size() == b["path"].size() else a["path"].size() < b["path"].size())
	# the nearest is always on offer; the others are whoever's name came up this year
	var out: Array = [all.pop_front()]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, p.pid, r["name"], "routes"])
	while out.size() < int(_t()["offer"]) and not all.is_empty():
		var pick: Dictionary = all.pop_at(rng.randi_range(0, all.size() - 1))
		if not out.any(func(o): return o["to"] == pick["to"]):
			out.append(pick)
	return out.map(func(o): return _option(p, o["to"], o["sea"], o["path"]))


func _is_destination(p: PlayerState, tid: String) -> bool:
	# a place always has something to buy; other land once a town has grown on it
	if (s.TTYPE.get(tid, "") == "" and rules.ppl.count(tid) < int(_t()["dest_people"])) or rules.ppl.besieged(tid):
		return false
	var owner: Variant = rules.ter.holder(tid)
	if owner == null or (owner is int and owner == p.pid) or _closed(p.pid, owner):
		return false
	if rules.has_v65_rules() and owner is int and not rules.dip.open_border(owner, p.pid):
		return false
	return not s.trade.any(func(x): return x["owner"] == p.pid and x["to"] == tid)


func _option(p: PlayerState, tid: String, sea: bool, path: Array) -> Dictionary:
	var pay := income(tid)
	var mid: Vector2i = s.mhex.army_key({"ter": tid})
	return {"to": tid, "sea": sea, "owner": rules.ter.holder(tid), "income": pay, "gain": _gain(pay),
		"rounds": journey(path), "risk": _risk(p, path, sea), "rumour": not s.explored.get(p.pid, {}).has(mid), "path": path}


## What a route there pays its sender each Upkeep: more for more people.
func income(tid: String) -> int:
	var t: Dictionary = _t()["income"]
	return mini(int(t["base"]) + rules.ppl.count(tid) / int(t["per_people"]), int(t["max"]))


func _gain(pay: int) -> int:
	return int(pay * float(_t()["gain_share"]))


func journey(path: Array) -> int:
	return maxi(1, ceili((path.size() - 1) / float(_t()["hexes_per_round"])))


func _risk(p: PlayerState, path: Array, sea: bool) -> String:
	var near := {}
	for c in path:
		near[Vector2i(c[0], c[1])] = true
	var fringe: Array = near.keys()
	for i in int(_t()["risk_range"]):
		var next: Array = []
		for k in fringe:
			for n in MiniHex.neighbours(k):
				if not near.has(n):
					near[n] = true
					next.append(n)
		fringe = next
	for a in s.armies:
		if a["owner"] != p.pid and not a["units"].is_empty() and s.mhex.footprint(a).any(func(k): return near.has(k)):
			return "armies near"
	if sea:
		for f in s.fleets:
			if f["owner"] < 0 and not f["ships"].is_empty() and s.mhex.sea_of.get(f.get("sea", ""), []).any(func(i): return near.has(s.mhex.keys[i])):
				return "pirates near"
	return "clear"


# ------------------------------------------------------------------ paths
## hex -> the neighbours a merchant may step to (same element, no closed pass). Kept on the grid, which never
## changes after setup.
func _grid() -> Array[PackedInt32Array]:
	var mh: MiniHex = s.mhex
	if not mh.links.is_empty():
		return mh.links
	var links: Array[PackedInt32Array] = []
	for i in mh.keys.size():
		var out := PackedInt32Array()
		for k in MiniHex.neighbours(mh.keys[i]):
			var j: int = mh.index.get(k, -1)
			if j < 0 or mh.water[j] != mh.water[i]:
				continue
			if mh.water[i] == 0 and mh.tid[i] != mh.tid[j] and s.blocked.has(Territories.ekey(mh.tid[i], mh.tid[j])):
				continue
			out.append(j)
		links.append(out)
	mh.links = links
	return links

## Hexes a route of p keeps out of: within one hex of a foreign army (Open Border partners aside), and unsafe seas.
## A peaceful army at either end of the route is ignored, or no capital could ever be traded with.
func danger(p: PlayerState, from: String, to: Array) -> Dictionary:
	var mh: MiniHex = s.mhex
	var out := {}
	for a in s.armies:
		var owner: int = a["owner"]
		if a["units"].is_empty() or owner == p.pid or (owner >= 0 and _open_to(p.pid, owner)):
			continue
		if (a.get("ter", "") == from or to.has(a.get("ter", ""))) and not (owner >= 0 and rules.at_war(p.pid, owner)):
			continue
		for k in mh.footprint(a):
			out[k] = true
			for n in MiniHex.neighbours(k):
				out[n] = true
	for sea in rules.war.danger(p.pid)["seas"]:
		for i in mh.sea_of.get(sea, []):
			out[mh.keys[i]] = true
	return out


## Is there an Open Border between the two, either way?
func _open_to(a: int, b: int) -> bool:
	return rules.dip.open_border(a, b) or rules.dip.open_border(b, a)


## {tid: path as [[x, y], ...]} to every goal reachable from `from` in one sweep.
func _paths(p: PlayerState, from: String, goals: Dictionary, sea: bool) -> Dictionary:
	var mh: MiniHex = s.mhex
	var avoid := danger(p, from, goals.keys())
	var ends := {}            # hex index where a path to a goal may finish -> goals
	var starts: Array = _ports(from) if sea else [mh.index.get(mh.army_key({"ter": from}), -1)]
	for tid in goals:
		var at: Array = _ports(tid) if sea else [mh.index.get(mh.army_key({"ter": tid}), -1)]
		for i in at:
			if not ends.has(i):
				ends[i] = []
			ends[i].append(tid)
	var links := _grid()
	var road := int(_t()["move"]["road"])
	var open := int(_t()["move"]["open"])
	var rough := int(_t()["move"]["rough"])
	var limited: bool = rules.has_v65_rules() and not sea
	var came := {}
	var cost := {}
	var buckets := {0: []}
	for i in starts:
		if i >= 0 and not avoid.has(mh.keys[i]):
			cost[i] = 0
			buckets[0].append(i)
	var found := {}
	var d := 0
	var left: int = buckets[0].size()
	while left > 0 and found.size() < goals.size():
		for i in buckets.get(d, []):
			left -= 1
			if cost[i] != d:
				continue
			for tid in ends.get(i, []):
				if not found.has(tid):
					found[tid] = _walk(came, i, from, tid, sea)
			for j in links[i]:
				var tid: String = mh.tid[j]
				if limited and tid != "" and not _allows_freight(p.pid, tid):
					continue
				var step := open
				if not sea:
					if s.road.has(j) or s.rail.has(j):
						step = road
					elif s.TT.get(mh.tid[j], "plains") in Terrain.ROUGH:
						step = rough
				if avoid.has(mh.keys[j]):
					continue
				var nd := d + step
				if nd >= cost.get(j, 1 << 30):
					continue
				cost[j] = nd
				came[j] = i
				if not buckets.has(nd):
					buckets[nd] = []
				buckets[nd].append(j)
				left += 1
		buckets.erase(d)
		d += 1
	return found


## Secure land plus the holder's transit consent where a foreign nation rules.
func _allows_freight(seller: int, tid: String) -> bool:
	if s.occ.has(tid):
		return false
	var owner: int = rules.owner_of(tid)
	return owner < 0 or owner == seller or (rules.dip.open_border(owner, seller) and not _closed(seller, owner))


## Water hexes off a territory's coast.
func _ports(tid: String) -> Array:
	var mh: MiniHex = s.mhex
	var out := {}
	for i in mh.hexes_of.get(tid, []):
		for k in MiniHex.neighbours(mh.keys[i]):
			var j: int = mh.index.get(k, -1)
			if j >= 0 and mh.water[j] == 1:
				out[j] = true
	return out.keys()


func _walk(came: Dictionary, end: int, from: String, to: String, sea: bool) -> Array:
	var mh: MiniHex = s.mhex
	var out: Array = []
	var i := end
	while true:
		out.push_front([mh.keys[i].x, mh.keys[i].y])
		if not came.has(i):
			break
		i = came[i]
	if sea:
		var a: Vector2i = mh.army_key({"ter": from})
		var b: Vector2i = mh.army_key({"ter": to})
		out.push_front([a.x, a.y])
		out.push_back([b.x, b.y])
	return out


func _path(p: PlayerState, from: String, to: String, sea: bool) -> Array:
	return _paths(p, from, {to: true}, sea).get(to, [])


# ------------------------------------------------------------------ opening
## "" or why this merchant can't set out. dest: {"to", "sea"}.
func check(p: PlayerState, r: Dictionary, dest: Dictionary) -> String:
	var sea: bool = dest.get("sea", false)
	if origin(p, r, sea) == "":
		return "Needs a Harbour free of blockade here" if sea else "Needs a Market here"
	if used(p) >= slots(p):
		return "All your route slots are in use"
	if not rules.can_pay(p, _t()["merchantman" if sea else "caravan"]):
		return "Can't pay for a %s" % ("Merchantman" if sea else "Caravan")
	# an online client can't count the people there: what the host offered it stands
	var offered: bool = s.route_offers.get(r.get("name", ""), []).any(func(o): return o["to"] == dest.get("to", ""))
	if not s.T.has(dest.get("to", "")) or not (offered or _is_destination(p, dest["to"])):
		return "No route can go there"
	return ""


## Muster the merchant and send it off.
func open(p: PlayerState, r: Dictionary, dest: Dictionary) -> bool:
	if check(p, r, dest) != "":
		return false
	var sea: bool = dest.get("sea", false)
	var from := origin(p, r, sea)
	var path := _path(p, from, dest["to"], sea)
	if path.is_empty():
		return false
	rules.pay(p, _t()["merchantman" if sea else "caravan"])
	var pay := income(dest["to"])
	s.trade.append({"id": s.next_id, "owner": p.pid, "from": from, "to": dest["to"], "sea": sea, "state": "journey",
		"left": journey(path), "pay": pay, "gain": _gain(pay), "path": path, "cut": false})
	s.next_id += 1
	_reveal(p, path)
	rules.event("route_opened", p.pid, {"to": dest["to"], "sea": sea})
	s.emit("route", {"pid": p.pid, "at": dest["to"], "to": [rules.ter.holder(dest["to"])] if rules.ter.holder(dest["to"]) is int else [], "text": "%s sends a %s to %s" % [p.civ, "Merchantman" if sea else "Caravan",
		Names.territory(s, dest["to"])]})
	return true


func _reveal(p: PlayerState, path: Array) -> void:
	var seen: Dictionary = s.explored.get(p.pid, {})
	for c in path:
		var k := Vector2i(c[0], c[1])
		seen[k] = true
		for n in MiniHex.neighbours(k):
			if s.mhex.index.has(n):
				seen[n] = true
	s.explored[p.pid] = seen


# ------------------------------------------------------------------ Upkeep and war
## The stretch of its path a merchant on its first trip is crossing this round.
func stretch(r: Dictionary) -> Array:
	var per := int(_t()["hexes_per_round"])
	var at: int = maxi(0, (journey(r["path"]) - int(r["left"])) * per)
	return r["path"].slice(at, at + per + 1)


## The first of these nations whose land the merchant is crossing, or -1.
func _crossing(r: Dictionary, nations: Array) -> int:
	for c in stretch(r):
		var i: int = s.mhex.index.get(Vector2i(c[0], c[1]), -1)
		if i >= 0 and s.mhex.tid[i] != "":
			var o: int = rules.owner_of(s.mhex.tid[i])
			if o in nations:
				return o
	return -1


func _capture(r: Dictionary, captor: int) -> void:
	r["state"] = "captured"
	r["captor"] = captor
	rules.event("route_cut", r["owner"], {})
	s.emit("route", {"pid": r["owner"], "to": [captor], "text": "%s captures a merchant of %s" % [s.players[captor].civ, s.players[r["owner"]].civ]})


## War has just broken out: merchants crossing the new enemy's land are taken.
func war_broke(a: int, b: int) -> void:
	for r in s.trade:
		if r["state"] != "journey":
			continue
		for pair in [[a, b], [b, a]]:
			if r["owner"] == pair[0] and _crossing(r, [pair[1]]) >= 0:
				_capture(r, pair[1])


func upkeep() -> void:
	var freight := Freight.new(rules)
	for r in s.trade.duplicate():
		if r["state"] == "captured":
			continue
		var p: PlayerState = s.players[r["owner"]]
		if r["state"] == "journey":
			var enemy := _crossing(r, s.players.map(func(q): return q.pid).filter(func(q): return rules.at_war(p.pid, q)))
			if enemy >= 0:
				_capture(r, enemy)
				continue
			if _blocked(p, r):
				_reroute(p, r)      # it waits while there is no way through
				if r["cut"]:
					continue
			r["left"] -= 1
			if r["left"] > 0:
				continue
			r["state"] = "standing"
			r["left"] = int(_t()["life"])
		_standing(p, r, freight)
		r["left"] -= 1
		if r["left"] <= 0:
			s.trade.erase(r)
	if rules.has_v65_rules():
		for p: PlayerState in s.players:
			p.freight_history.append(freight.service[p.pid])
			if p.freight_history.size() > 2:
				p.freight_history.pop_front()


func _standing(p: PlayerState, r: Dictionary, freight: Freight) -> void:
	var to: Variant = rules.ter.holder(r["to"])
	r.erase("delivery")
	var v65: bool = rules.has_v65_rules()
	if not v65:
		r["pay"] = income(r["to"])
		r["gain"] = _gain(r["pay"])
		if to is int and rules.titles != null and rules.titles.has(to, "Merchant Prince"):
			r["gain"] += int(Content.table("TITLES")["Merchant Prince"]["into"])
	var ends_open: bool = not v65 or (rules.owner_of(r["from"]) == p.pid
		and _allows_freight(p.pid, r["from"]) and _allows_freight(p.pid, r["to"]) and (not to is int or to != p.pid))
	if not ends_open or _closed(p.pid, to):
		_set_cut(r)
		return
	if _blocked(p, r) or r["cut"] or (v65 and not _transit_open(p, r)):
		_raided(p, r)
		_reroute(p, r)
		return
	if rules.ppl.besieged(r["from"]) or rules.ppl.besieged(r["to"]):
		return
	if v65 and to is int:
		var tolls: Array = _transit_owners(r)
		tolls.erase(p.pid)
		tolls.erase(to)
		r["delivery"] = freight.deliver(r, p, s.players[to], tolls)
		return
	# Independent destinations retain the existing charter income until they have their own stocks.
	if v65:
		r["pay"] = income(r["to"])
		r["gain"] = _gain(r["pay"])
	_pay_charter(p, r, to)


func _transit_owners(r: Dictionary) -> Array:
	var crossed := {}
	for c in r["path"]:
		var i: int = s.mhex.index.get(Vector2i(c[0], c[1]), -1)
		if i >= 0 and s.mhex.tid[i] != "":
			var owner: int = rules.owner_of(s.mhex.tid[i])
			if owner >= 0:
				crossed[owner] = true
	var out: Array = crossed.keys()
	out.sort()
	return out


func _transit_open(p: PlayerState, r: Dictionary) -> bool:
	for c in r["path"]:
		var i: int = s.mhex.index.get(Vector2i(c[0], c[1]), -1)
		if i >= 0 and s.mhex.tid[i] != "" and not _allows_freight(p.pid, s.mhex.tid[i]):
			return false
	return true


## An army standing on the route, away from home, is cutting it: a hostile act.
func _raided(p: PlayerState, r: Dictionary) -> void:
	var path := {}
	for c in r["path"]:
		path[Vector2i(c[0], c[1])] = true
	for a in s.armies:
		var owner: int = a["owner"]
		if owner < 0 or owner == p.pid or a["units"].is_empty() or _open_to(p.pid, owner) or rules.owner_of(a.get("ter", "")) == owner:
			continue
		if s.mhex.footprint(a).any(func(k): return path.has(k)):
			rules.dip.hostile_act(owner, p.pid, "cut_route", a.get("ter", ""))


func _blocked(p: PlayerState, r: Dictionary) -> bool:
	var avoid := danger(p, r["from"], [r["to"]])
	return r["path"].any(func(c): return avoid.has(Vector2i(c[0], c[1])))


func _reroute(p: PlayerState, r: Dictionary) -> void:
	var path := _path(p, r["from"], r["to"], r["sea"])
	if path.is_empty():
		_set_cut(r)
		return
	r["path"] = path
	r["cut"] = false
	_reveal(p, path)


func _set_cut(r: Dictionary) -> void:
	if r["cut"]:
		return
	r["cut"] = true
	rules.event("route_cut", r["owner"], {})
	s.emit("route", {"pid": r["owner"], "private": true, "text": "A route of %s is cut" % s.players[r["owner"]].civ})


func _pay_charter(p: PlayerState, r: Dictionary, to: Variant) -> void:
	# a hated nation's routes pay less, and cost it more to cross a third nation
	var hated: bool = rules.dip.hated(p.pid)
	var due: int = maxi(0, int(r["pay"]) - (int(_t()["hated_cut"]) if hated else 0) + int(rules.estate_effect(p, "route_pay")))
	var crossed := {}
	for c in r["path"]:
		var i: int = s.mhex.index.get(Vector2i(c[0], c[1]), -1)
		if i >= 0 and s.mhex.tid[i] != "":
			var o: int = rules.owner_of(s.mhex.tid[i])
			if o >= 0 and o != p.pid and (not to is int or o != to):
				crossed[o] = true
	for pid in crossed:
		var toll := mini(due, int(_t()["transit"]) * (int(_t()["hated_transit"]) if hated else 1))
		due -= toll
		rules.gain(s.players[pid], "gold", toll)
	rules.gain(p, "gold", due)
	if to is int:
		rules.gain(s.players[to], "gold", int(r["gain"]))
