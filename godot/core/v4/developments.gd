## Developments: the buildings in each territory's slots, the offer printed on each region card, what they yield and
## what they change when the card is played. Data: data/v4/developments.json.
extends RefCounted

const Names := preload("res://ui/names.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


static func data(id: String) -> Dictionary:
	return Content.table("DEVELOPMENTS").get(id, {})


## Some towns come with a building; then every held region card gets its first offer.
func setup() -> void:
	var table: Dictionary = rules.q["prebuilt"]
	var tids: Array = s.T.keys()
	tids.sort()
	for tid in tids:
		var type: String = s.TTYPE.get(tid, "")
		if table.has(type) and posmod(hash([s.world_seed, tid, "prebuilt"]), 100) < int(float(rules.q["prebuilt_share"]) * 100.0):
			s.prebuilt[tid] = table[type]
	for n in s.region_names:
		if s.regions[n]["owner"] >= 0:
			refill(s.regions[n])


# ================================================================== what stands where
## Is a Mine here a coal mine? Coal and oil country always is; elsewhere the world decides.
func is_coal(tid: String) -> bool:
	if s.regions[s.T[tid]["h"]]["feat"] in ["Coal", "Oil"]:
		return true
	return posmod(hash([s.world_seed, tid, "coal"]), 100) < int(float(Content.table("PEOPLE")["coal_share"]) * 100.0)


## The standing developments of a territory, in build order.
func built(tid: String) -> Array:
	return s.devs.get(tid, []).filter(func(d): return not d["ruin"])


func ruined(tid: String) -> Array:
	return s.devs.get(tid, []).filter(func(d): return d["ruin"])


## The development built last, or {}.
func newest(tid: String) -> Dictionary:
	var out := built(tid)
	return out.back() if not out.is_empty() else {}


## How many developments may be built in a territory.
func slots(tid: String) -> int:
	var by: Dictionary = Content.table("PEOPLE")["slots"]
	if s.TTYPE.get(tid, "") == "Capital":
		return int(by["Capital"])
	return int(by["town" if rules.ppl.is_town(tid) else "land"])


## Does this territory have `id` already, standing or under way?
func _has(tid: String, id: String) -> bool:
	return s.prebuilt.get(tid, "") == id or built(tid).any(func(d): return d["id"] == id) or _planned(tid).any(func(x): return x["what"] == id)


func free_slot(tid: String) -> bool:
	return built(tid).size() + _planned(tid).size() < slots(tid)


## The development projects open on a territory.
func _planned(tid: String) -> Array:
	return s.projects.filter(func(x): return x["kind"] == "develop" and x["tid"] == tid)


## Has an entry stood long enough, for an owner who can use it?
func active(d: Dictionary, tid: String) -> bool:
	return not s.occ.has(tid) and int(d["from"]) <= s.turn and not _dormant(d, tid)


## The developments working in a territory: what came with the land and what was built, has what it needs to run and stands on
## free land. National ones are dormant in foreign hands.
func working(tid: String) -> Array:
	var out: Array = []
	if s.occ.has(tid):
		return out
	if s.prebuilt.has(tid) and not s.prebuilt_cold.has(tid):
		out.append(s.prebuilt[tid])
	for d in built(tid):
		if active(d, tid) and not d.get("cold", false):
			out.append(d["id"])
	return out


func _dormant(d: Dictionary, tid: String) -> bool:
	var owner: int = rules.owner_of(tid)
	return data(d["id"]).get("national", false) and owner >= 0 and s.players[owner].civ != s.players[d["by"]].civ


## Does a development need people: a Yield that gives something?
static func _is_yield(id: String) -> bool:
	var d := data(id)
	var e: Dictionary = d.get("effect", {})
	return d.get("family", "") == "yield" and (e.has("out") or e.has("per_route"))


## The Yields that take staff, in build order (what came with the land first).
func yields(tid: String) -> Array:
	var out: Array = []
	if s.prebuilt.has(tid) and _is_yield(s.prebuilt[tid]):
		out.append(s.prebuilt[tid])
	for d in built(tid):
		if _is_yield(d["id"]) and not _dormant(d, tid):
			out.append(d["id"])
	return out


## The values of effect `key` on a region card: its territories' buildings and its card slots.
func effects(r: Dictionary, key: String) -> Array:
	var ids: Array = []
	for tid in r["terr"]:
		ids.append_array(working(tid))
	if rules.tm.whole(r) and r.get("charter", "") != "":
		ids.append(r["charter"])
	if r.get("extra", "") != "":
		ids.append(r["extra"])
	var out: Array = []
	for id in ids:
		var e: Dictionary = data(id).get("effect", {})
		if e.has(key):
			out.append(e[key])
	return out


func total(r: Dictionary, key: String) -> int:
	var n := 0
	for v in effects(r, key):
		n += int(v)
	return n


## What a territory gives by its type: base output, the small Works of a town, coal in place of ore.
func base_out(tid: String) -> Dictionary:
	var type: String = s.TTYPE.get(tid, "")
	var out := {}
	_add(out, Content.table("TYPES").get(type, {}).get("out", {}))
	if type == "Capital" or rules.ppl.is_town(tid):
		_add(out, {"works": int(Content.table("PEOPLE")["base_works"])})
	if s.coal.has(tid) and type == "Mine" and out.has("Materiel"):
		out["Fuel"] = out["Materiel"]
		out.erase("Materiel")
	return out


## What a territory pays its owner at Upkeep. Restless, occupied and besieged land pays nothing into the nation.
func territory_output(tid: String) -> Dictionary:
	return {} if rules.ppl.besieged(tid) else raw_output(tid)


## Does a Rebellious estate keep this type of land from working?
func struck(tid: String) -> bool:
	var owner: int = rules.owner_of(tid)
	return owner >= 0 and rules.estate_effect(s.players[owner], "strike:" + s.TTYPE.get(tid, "")) > 0


## The same, siege or no siege: base output plus the Yields that are staffed and fuelled.
func raw_output(tid: String) -> Dictionary:
	var out := {}
	if s.restless.has(tid) or s.occ.has(tid) or struck(tid):
		return out
	_add(out, base_out(tid))
	var owner: int = rules.owner_of(tid)
	if s.TTYPE.get(tid, "") == "Foundry" and owner >= 0:
		_add(out, {"Materiel": rules.law(s.players[owner], "foundry_out")})
	var running := working(tid)
	for y in rules.ppl.staffing(tid):
		if not running.has(y["id"]):
			continue
		var e: Dictionary = data(y["id"])["effect"]
		var gives: Dictionary = e.get("out", {}).duplicate()
		if e.has("per_route") and owner >= 0:
			var routes: int = rules.active_routes(s.players[owner]).size()
			for k in e["per_route"]:
				_add(gives, {k: e["per_route"][k] * routes})
		for k in gives:
			_add(out, {k: rules.ppl.share(tid, int(gives[k]), y["housing"], y["staff"])})
	return out


static func _add(into: Dictionary, more: Dictionary) -> void:
	for k in more:
		if more[k] != 0:
			into[k] = into.get(k, 0) + int(more[k])


## The summed output of a region card's territories.
func region_output(r: Dictionary) -> Dictionary:
	var out := {}
	for tid in r["terr"]:
		_add(out, territory_output(tid))
	return out


## Riders that fire when the region card is played.
func on_play(p: PlayerState, r: Dictionary, action: String) -> void:
	rules.gain(p, "gold", total(r, "gold"))
	if total(r, "calm") > 0:
		for tid in r["terr"]:
			s.restless.erase(tid)
	var cards := total(r, "draw")
	if action == "levy":
		cards += total(r, "levy_draw")
	rules.draw(p, cards)


## Buildings already on this card (what came with the land is free and uses no slot).
func count(r: Dictionary) -> int:
	var n := 0
	for tid in r["terr"]:
		n += built(tid).size()
	for slot in ["charter", "extra"]:
		if r.get(slot, "") != "":
			n += 1
	return n


## The price of the next development on this card (projects under way count); a ruined territory rebuilds at half.
func cost(r: Dictionary, tid := "") -> Dictionary:
	var table: Array = Content.table("DEV_COST")
	var open: int = s.projects.filter(func(x): return x["kind"] == "develop" and x["region"] == r["name"]).size()
	var base: Dictionary = table[mini(count(r) + open, table.size() - 1)]
	var off: Array = effects(r, "develop_off")
	var owner := int(r.get("owner", -1))
	var estate: int = rules.est.effect(s.players[owner], "develop_off") if rules.est != null and owner >= 0 else 0
	var ruin: bool = tid != "" and not ruined(tid).is_empty()
	var out := {}
	for k in base:
		var v := int(base[k])
		if ruin:
			v = ceili(v * float(rules.q["ruin_share"]))
		for o in off:
			v -= int(o.get(k, 0))
		if k == "works" and estate != 0:
			v = maxi(1, v - estate)
		if v > 0:
			out[k] = v
	return out


func fits(id: String, tid: String) -> bool:
	var types: Array = data(id).get("types", [])
	return types.has("*") or types.has(s.TTYPE.get(tid, ""))


## Which card slot would take `id` without a territory: "charter", "extra" (the (+) upgrade) or "".
func card_slot(p: PlayerState, r: Dictionary, id: String) -> String:
	var d := data(id)
	var taken: Array = s.projects.filter(func(x): return x["kind"] == "develop" and x["tid"] == "" and x["region"] == r["name"]).map(
		func(x): return x["into"])
	if d.get("types", []).has("charter"):
		if rules.tm.whole(r) and r.get("charter", "") == "" and not taken.has("charter"):
			return "charter"
	if d.get("family", "") == "rider" and r.get("extra", "") == "" and not taken.has("extra") \
			and p.upgrades.get("R:" + String(r["name"]), "") == "plus":
		return "extra"
	return ""


## Why `id` can't go on tid ("" = the card's own slot), or "" if it can. Price is not checked here.
func why_not(p: PlayerState, r: Dictionary, id: String, tid: String) -> String:
	if r.get("owner", -1) != p.pid:
		return "You don't hold this region."
	if not r.get("offer", []).has(id):
		return "Not offered on this card."
	if tid == "":
		return "" if card_slot(p, r, id) != "" else "It needs a free card slot (own the whole region)."
	if not r["terr"].has(tid):
		return "That territory is not yours."
	if s.occ.has(tid):
		return "That territory is occupied."
	if not free_slot(tid):
		return "No free building place there."
	if _has(tid, id):
		return "That territory already has one."
	if not fits(id, tid):
		return "It doesn't suit this territory."
	return ""


## Can p pay for it now, or at least open it as a project?
func can_build(p: PlayerState, r: Dictionary, id: String, tid: String, free := false) -> bool:
	if why_not(p, r, id, tid) != "":
		return false
	return free or rules.ppl.can_pay_at(p, tid, cost(r, tid)) or rules.ppl.may_start(p, tid, cost(r, tid)) == ""


## Build an offered development, or open it as a project when the Works are short. It works from next round.
func build(p: PlayerState, r: Dictionary, id: String, tid: String, free := false) -> bool:
	if not can_build(p, r, id, tid, free):
		return false
	var slot := card_slot(p, r, id) if tid == "" else ""
	var price := cost(r, tid)
	if not free and not rules.ppl.can_pay_at(p, tid, price):
		if not rules.ppl.start(p, {"kind": "develop", "tid": tid, "region": r["name"], "what": id, "into": slot, "cost": price}):
			return false
		r["offer"].erase(id)
		refill(r)
		return true
	if not free:
		rules.ppl.pay_at(p, tid, price)
	_place(p, r, id, tid, slot)
	r["offer"].erase(id)
	refill(r)
	return true


## A development project is complete.
func finish(p: PlayerState, project: Dictionary) -> void:
	var tid: String = project["tid"]
	var r: Dictionary = s.regions[s.T[tid]["h"] if tid != "" else project["region"]]
	_place(p, r, project["what"], tid, project["into"])


func _place(p: PlayerState, r: Dictionary, id: String, tid: String, slot: String) -> void:
	if tid == "":
		r[slot] = id
	else:
		var stands: Array = s.devs.get(tid, [])
		var ruins := ruined(tid)
		if not ruins.is_empty():
			stands.erase(ruins[0])
		stands.append({"id": id, "by": p.pid, "from": s.turn + 1, "ruin": false, "cold": false})
		s.devs[tid] = stands
		# a new building draws a new person, so it starts at least partly working
		if rules.ppl.food(p)["spare"] > 0:
			rules.ppl.add(tid, 1)
	var type: String = s.TTYPE.get(tid, "")
	rules.event("built", p.pid, {"id": id, "tid": tid, "family": estate_family(id), "type": type})
	s.emit("built", {"pid": p.pid, "at": tid if tid != "" else r["name"], "text": "%s builds a %s in %s" % [p.civ, id, Names.place(r["name"])]})


## The family as the estates see it: a military building counts as a Rider.
static func estate_family(id: String) -> String:
	var family: String = data(id).get("family", "")
	return "rider" if family == "military" else family


## Keep the developments on offer: one anchor set by the land, at least one military building while one can be built
## here, the rest drawn by rarity.
func refill(r: Dictionary) -> void:
	if r["owner"] < 0 or r["terr"].is_empty():
		r["offer"] = []
		return
	var p: PlayerState = s.players[r["owner"]]
	var tids: Array = r["terr"].keys()
	tids.sort()
	var offer: Array = r.get("offer", []).filter(func(id): return _offerable(p, r, id, tids))
	r["drawn"] = int(r.get("drawn", 0)) + 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, p.pid, r["name"], r["drawn"], "offer"])
	var anchors := _anchors(p, r, tids)
	var size := int(rules.q["dev_offer"])
	if not offer.any(func(id): return anchors.has(id)) and not anchors.is_empty():
		if offer.size() >= size:
			offer.pop_back()
		offer.push_front(anchors[rng.randi_range(0, anchors.size() - 1)])
	var pool: Array = Content.table("DEVELOPMENTS").keys().filter(func(id): return not offer.has(id) and _offerable(p, r, id, tids))
	pool.sort()
	var weights: Dictionary = Content.table("DEV_RARITY")
	var arms: Array = Content.table("DEVELOPMENTS").keys().filter(func(id): return _arms_here(p, r, id, tids))
	arms.sort()
	if not arms.is_empty() and not offer.any(func(id): return arms.has(id)):
		# one with nowhere left to stand makes way first, else the last that is no anchor
		var out := -1
		for i in offer.size():
			if data(offer[i])["family"] == "military":
				out = i
		if out < 0 and offer.size() >= size:
			for i in offer.size():
				if not anchors.has(offer[i]):
					out = i
		if out >= 0:
			offer.remove_at(out)
		var arm := _draw(rng, weights, arms)
		offer.insert(mini(1, offer.size()), arm)
		pool.erase(arm)
	while offer.size() < size and not pool.is_empty():
		var pick := _draw(rng, weights, pool)
		offer.append(pick)
		pool.erase(pick)
	r["offer"] = offer


## A military building with a territory of this card to stand in.
func _arms_here(p: PlayerState, r: Dictionary, id: String, tids: Array) -> bool:
	return data(id).get("family", "") == "military" and _offerable(p, r, id, tids) \
		and tids.any(func(t): return fits(id, t) and not s.occ.has(t) and free_slot(t) and not _has(t, id))


func _draw(rng: RandomNumberGenerator, weights: Dictionary, pool: Array) -> String:
	var rarity := _rarity(rng, weights)
	var same: Array = pool.filter(func(id): return data(id)["rarity"] == rarity)
	if same.is_empty():
		same = pool
	return same[rng.randi_range(0, same.size() - 1)]


func _rarity(rng: RandomNumberGenerator, weights: Dictionary) -> String:
	var x := rng.randf()
	for k in ["rare", "uncommon"]:
		if x < float(weights[k]):
			return k
		x -= float(weights[k])
	return "common"


## National and estate developments are offered only once unlocked.
func _offerable(p: PlayerState, r: Dictionary, id: String, tids: Array) -> bool:
	var d := data(id)
	if d.is_empty() or (d.get("locked", false) or d.get("national", false)) and not p.unlocked.has(id):
		return false
	if d["types"].has("charter"):
		return r.get("charter", "") == "" and rules.tm.whole(r)
	return tids.any(func(t): return fits(id, t))


func _anchors(p: PlayerState, r: Dictionary, tids: Array) -> Array:
	var own: Array = p.unlocked.filter(func(id): return data(id).get("national", false) and _offerable(p, r, id, tids))
	if not own.is_empty():
		return own
	var out: Array = []
	for t in tids:
		for id in Content.table("DEV_ANCHORS").get(s.TTYPE.get(t, ""), []):
			if not out.has(id) and _offerable(p, r, id, tids):
				out.append(id)
	return out


## Ruin one standing development (the newest unless `id` names one) and drop what was being built there.
## Returns the id ruined, or "".
func wreck(tid: String, id := "") -> String:
	for x in _planned(tid):
		s.projects.erase(x)
	var stand: Array = built(tid).filter(func(d): return id == "" or d["id"] == id)
	if stand.is_empty():
		return ""
	var d: Dictionary = stand.back()
	d["ruin"] = true
	d["cold"] = false
	return d["id"]


## An occupying army wrecks a building (the newest, or the one named) and loots half its price.
func raze(army: Dictionary, id := "") -> bool:
	var tid: String = army["ter"]
	var pid: int = army["owner"]
	if id == "":
		id = army.get("order", {}).get("id", "")
	if rules.owner_of(tid) == pid or not built(tid).any(func(d): return id == "" or d["id"] == id):
		return false
	var r: Dictionary = s.regions[s.T[tid]["h"]]
	var table: Array = Content.table("DEV_COST")
	var price: Dictionary = table[clampi(count(r) - 1, 0, table.size() - 1)]
	var gone := wreck(tid, id)
	for k in price:
		rules.gain(s.players[pid], k, floori(int(price[k]) * float(rules.q["loot_share"])))
	var owner: int = rules.owner_of(tid)
	if owner >= 0:
		rules.event("razed", owner, {"tid": tid})
	s.emit("razed", {"pid": pid, "at": tid, "text": "%s razes the %s in %s" % [s.players[pid].civ, gone, Names.place(r["name"])]})
	return true
