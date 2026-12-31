## Running costs (v4_build.md section 14): what each building, army, fleet and the rail take at Upkeep, and what
## runs when a good falls short. Called through People (rules.ppl); static, so it holds no state of its own.
extends RefCounted

const Names := preload("res://ui/names.gd")

const GOODS := ["gold", "Grain", "Materiel", "Luxuries", "Fuel"]
## Which column of running() a kind of sink counts in.
const PART := {"dev": "devs", "army": "units", "fleet": "units", "rail": "rail"}


## The "upkeep" entry of a development, unit or ship, in whole numbers. Empty = free.
static func cost(data: Dictionary) -> Dictionary:
	var out := {}
	var u: Dictionary = data.get("upkeep", {})
	for g in u:
		if int(u[g]) > 0:
			out[g] = int(u[g])
	return out


static func _add(into: Dictionary, more: Dictionary) -> void:
	for g in more:
		into[g] = into.get(g, 0) + more[g]


static func _fits(need: Dictionary, left: Dictionary) -> bool:
	return need.keys().all(func(g): return need[g] <= left.get(g, 0))


static func store(p: PlayerState, good: String) -> int:
	return int(p.gold) if good == "gold" else int(p.stock.get(good, 0.0))


# ================================================================== the sinks
## p's active buildings with a running cost, by territory and then build order.
static func buildings(ppl, p: PlayerState) -> Array:
	var rules = ppl.rules
	var s: GameState = ppl.s
	var out: Array = []
	var tids: Array = rules.territories_of(p.pid)
	tids.sort()
	for tid in tids:
		if s.occ.has(tid) or s.restless.has(tid):
			continue
		if s.prebuilt.has(tid):
			var had := cost(rules.dev.data(s.prebuilt[tid]))
			if not had.is_empty():
				out.append({"tid": tid, "id": s.prebuilt[tid], "d": null, "need": had, "from": 0, "at": out.size()})
		for d in rules.dev.built(tid):
			var need := cost(rules.dev.data(d["id"]))
			if not need.is_empty() and rules.dev.active(d, tid):
				out.append({"tid": tid, "id": d["id"], "d": d, "need": need, "from": int(d["from"]), "at": out.size()})
	return out


## The units of an army or ships of a fleet that have a running cost, and what they take together.
static func _crew(units: Array) -> Dictionary:
	var out: Array = []
	var need := {}
	for u in units:
		var c := cost(Content.table("UNITS4").get(u["t"], {}))
		if not c.is_empty():
			out.append(u)
			_add(need, c)
	return {"units": out, "need": need}


static func _sink(key: String, kind: String, tid: String, name: String, need: Dictionary, on: bool) -> Dictionary:
	return {"key": key, "kind": kind, "tid": tid, "name": name, "need": need, "on": on}


static func _dev_sink(ppl, x: Dictionary) -> Dictionary:
	var on: bool = not (ppl.s.prebuilt_cold.has(x["tid"]) if x["d"] == null else x["d"].get("cold", false))
	return _sink("dev|%s|%s" % [x["tid"], x["id"]], "dev", x["tid"], x["id"], x["need"], on)


## Everything of p's with a running cost that the national stores pay for: territory by territory (buildings, then
## armies standing there), then fleets, then the rail. Besieged land's buildings pay from their own output.
static func sinks(ppl, p: PlayerState) -> Array:
	var s: GameState = ppl.s
	var by_tid := {}
	for x in buildings(ppl, p):
		if not ppl.besieged(x["tid"]):
			if not by_tid.has(x["tid"]):
				by_tid[x["tid"]] = []
			by_tid[x["tid"]].append(_dev_sink(ppl, x))
	var armies: Array = s.armies.filter(func(a): return a["owner"] == p.pid)
	armies.sort_custom(func(a, b): return a["id"] < b["id"])
	for a in armies:
		var crew := _crew(a["units"])
		if crew["need"].is_empty():
			continue
		var tid: String = a["ter"]
		if not by_tid.has(tid):
			by_tid[tid] = []
		by_tid[tid].append(_sink("army|%d" % a["id"], "army", tid, "Army in %s" % Names.territory(s, tid),
				crew["need"], not crew["units"].any(func(u): return u.get("cold", false))))
	var out: Array = []
	var tids: Array = by_tid.keys()
	tids.sort()
	for tid in tids:
		out.append_array(by_tid[tid])
	var fleets: Array = s.fleets.filter(func(f): return f["owner"] == p.pid)
	fleets.sort_custom(func(a, b): return a["id"] < b["id"])
	for f in fleets:
		var crew := _crew(f["ships"])
		if not crew["need"].is_empty():
			out.append(_sink("fleet|%d" % f["id"], "fleet", "", "Fleet in %s" % f["sea"], crew["need"],
					not crew["units"].any(func(u): return u.get("cold", false))))
	var rail: int = ceili(ppl.rules.rail_count(p.pid) / float(ppl.num("rail_per_fuel")))
	if rail > 0:
		out.append(_sink("rail", "rail", "", "Railway", {"Fuel": rail}, not p.rail_cold))
	return out


# ================================================================== the forecast
## What p's stores will hold of a good when the running costs fall due: what is there and still to arrive, less
## what people and armies eat first.
static func expected(ppl, p: PlayerState, good: String) -> int:
	if good == "Grain":
		var meals: Dictionary = ppl.food(p)
		return maxi(0, store(p, good) + ppl.coming(p, good)) - int(meals["eaten"])
	var n: int = store(p, good) + ppl.coming(p, good)
	if good == "gold":
		var rules = ppl.rules
		n += rules.law(p, "tariff") * rules.territories_of(p.pid).filter(
				func(t): return ppl.s.TTYPE.get(t, "") in ["Market", "Harbour"]).size()
		for r in ppl.s.trade:
			if r.get("state", "") != "standing" or r.get("cut", false):
				continue
			if r["owner"] == p.pid and (not rules.has_v65_rules() or rules.owner_of(r["to"]) < 0):
				n += int(r.get("pay", 0))
			elif not rules.has_v65_rules() and rules.owner_of(r["to"]) == p.pid:
				n += int(r.get("gain", 0))
	return n


## {good: {"rail", "devs", "units", "need", "short"}} for the next Upkeep, every good.
static func running(ppl, p: PlayerState) -> Dictionary:
	var out := {}
	for g in GOODS:
		out[g] = {"rail": 0, "devs": 0, "units": 0, "need": 0, "short": 0}
	for x in sinks(ppl, p):
		var part: String = PART[x["kind"]]
		for g in x["need"]:
			out[g][part] += x["need"][g]
			out[g]["need"] += x["need"][g]
	for g in GOODS:
		if out[g]["need"] > 0:
			out[g]["short"] = maxi(0, out[g]["need"] - expected(ppl, p, g))
	return out


# ================================================================== lighting
## The things a sink stands for, if they are still there: its building entry, or its units.
static func _light(ppl, p: PlayerState, x: Dictionary, on: bool) -> void:
	var s: GameState = ppl.s
	x["on"] = on
	match x["kind"]:
		"rail":
			p.rail_cold = not on
		"dev":
			var tid: String = x["tid"]
			if s.prebuilt.get(tid, "") == x["name"]:
				if on:
					s.prebuilt_cold.erase(tid)
				else:
					s.prebuilt_cold[tid] = true
			for d in ppl.rules.dev.built(tid):
				if d["id"] == x["name"]:
					d["cold"] = not on
		_:
			for u in _crew(_units_of(ppl, p, x["key"]))["units"]:
				u["cold"] = not on


static func _units_of(ppl, p: PlayerState, key: String) -> Array:
	var id := int(key.get_slice("|", 1))
	var fleet := key.begins_with("fleet|")
	for a in (ppl.s.fleets if fleet else ppl.s.armies):
		if a["id"] == id and a["owner"] == p.pid:
			return a["ships" if fleet else "units"]
	return []


## Is the thing an option named still p's to supply?
static func _stands(ppl, p: PlayerState, x: Dictionary) -> bool:
	match x["kind"]:
		"rail":
			return ppl.rules.rail_count(p.pid) > 0
		"dev":
			return buildings(ppl, p).any(func(b): return b["tid"] == x["tid"] and b["id"] == x["name"])
	return not _crew(_units_of(ppl, p, x["key"]))["units"].is_empty()


## Light these sinks and pay for them all at once.
static func _supply(ppl, p: PlayerState, list: Array) -> void:
	var bag := {}
	for x in list:
		_add(bag, x["need"])
		_light(ppl, p, x, true)
	if not bag.is_empty():
		ppl.rules.pay(p, bag)
	ppl.tally("fuel_burnt", bag.get("Fuel", 0))


## Are these picks an answer to this choice: known keys, none twice?
static func valid_picks(options: Array, picks) -> bool:
	if not picks is Array:
		return false
	var known: Array = options.map(func(x): return x["key"])
	var had := {}
	for k in picks:
		if not k is String or had.has(k) or not known.has(k):
			return false
		had[k] = true
	return true


## The picks that would be paid, taken in order for as long as the stores last.
static func payable(ppl, p: PlayerState, options: Array, picks: Array) -> Array:
	var by_key := {}
	for x in options:
		by_key[x["key"]] = x
	var left := {}
	for g in GOODS:
		left[g] = store(p, g)
	var out: Array = []
	for k in picks:
		if not by_key.has(k) or out.has(k) or not _fits(by_key[k]["need"], left) or not _stands(ppl, p, by_key[k]):
			continue
		for g in by_key[k]["need"]:
			left[g] -= by_key[k]["need"][g]
		out.append(k)
	return out


## The answer to the choice: supply these, in this order.
static func choose(ppl, p: PlayerState, picks: Array, options: Array) -> void:
	var paid := payable(ppl, p, options, picks)
	_supply(ppl, p, options.filter(func(x): return paid.has(x["key"])).map(func(x): return x.duplicate(true)))


# ================================================================== Upkeep
## A choice nobody answered lapses.
static func drop_choices(s: GameState) -> void:
	for p in s.players:
		if p.pending.any(func(c): return c["kind"] == "supply"):
			p.pending = p.pending.filter(func(c): return c["kind"] != "supply")


## A besieged building pays out of what its land makes; of Grain, only what the people there leave.
static func _besieged(ppl, x: Dictionary) -> Dictionary:
	var tid: String = x["tid"]
	var left := {}
	for g in x["need"]:
		left[g] = ppl._local(tid, g)
		if g == "Grain":
			left[g] -= ceili(maxi(0, ppl.count(tid) - ppl.off_land(tid)) / float(ppl.num("per_grain")))
	var sink := _dev_sink(ppl, x)
	var on := _fits(x["need"], left)
	if on:
		for g in x["need"]:
			ppl._spend_local(tid, g, x["need"][g])
	return {"sink": sink, "on": on}


## Every running cost is met, or what goes without is left to its owner to say.
static func upkeep(ppl) -> void:
	var s: GameState = ppl.s
	var rules = ppl.rules
	drop_choices(s)
	for p in s.players:
		var cold_fuel := false
		for a in s.armies + s.fleets:
			if a["owner"] == p.pid:
				for u in a.get("units", a.get("ships", [])):
					if cost(Content.table("UNITS4").get(u["t"], {})).is_empty():
						u["cold"] = false
		var list := sinks(ppl, p)
		var sieged: Array = buildings(ppl, p).filter(func(x): return ppl.besieged(x["tid"]))
		sieged.sort_custom(func(a, b): return [a["from"], a["tid"], a["at"]] < [b["from"], b["tid"], b["at"]])
		for x in sieged:
			var res := _besieged(ppl, x)
			_light(ppl, p, res["sink"], res["on"])
			if res["on"]:
				ppl.tally("fuel_burnt", x["need"].get("Fuel", 0))
			elif x["need"].has("Fuel"):
				cold_fuel = true
		p.rail_cold = false
		var total := {}
		for x in list:
			_add(total, x["need"])
		var short := {}
		for g in total:
			if total[g] > store(p, g):
				short[g] = total[g] - store(p, g)
		var wants := func(x): return x["need"].keys().any(func(g): return short.has(g))
		_supply(ppl, p, list.filter(func(x): return not wants.call(x)))
		if not short.is_empty():
			cold_fuel = cold_fuel or short.has("Fuel")
			var options: Array = list.filter(wants)
			for x in options:
				_light(ppl, p, x, false)
			if not s.owned(p.pid).is_empty():
				ppl.tally("goods_short")
				_ask(ppl, p, options, short)
		if cold_fuel:
			ppl.tally("fuel_short")


## A computer picks at once; a person picks at the start of the next Plan, before anything else.
static func _ask(ppl, p: PlayerState, options: Array, short: Dictionary) -> void:
	var ctx := {"short": short}
	if not p.is_cpu:
		p.pending.push_front({"kind": "supply", "options": options, "ctx": ctx})
		return
	var picks = ppl.rules.decide(p, "supply", options, ctx)
	if not picks is Array:
		picks = options.map(func(x): return x["key"])
	choose(ppl, p, picks, options)
