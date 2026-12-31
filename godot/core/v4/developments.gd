## Developments: the buildings in each territory's slots, what they yield, what they change when the card is played,
## and the Develop action (pay, then see plans; a Fort; Rail). Data: data/v4/developments.json.
extends RefCounted

const Names := preload("res://ui/names.gd")

const FORT := "Fort"
const RAIL := "Rail"

var s: GameState
var rules
var drawn_plans: Array = []      # what the order under way drew, for its log entry
var replayed: Array = []         # what the planner drew, when its order is replayed: the same three come up


func _init(state: GameState, r) -> void:
	s = state
	rules = r


static func data(id: String) -> Dictionary:
	return Content.table("DEVELOPMENTS").get(id, {})


## Some towns come with a building.
func setup() -> void:
	var table: Dictionary = rules.q["prebuilt"]
	var tids: Array = s.T.keys()
	tids.sort()
	for tid in tids:
		var type: String = s.TTYPE.get(tid, "")
		if table.has(type) and posmod(hash([s.world_seed, tid, "prebuilt"]), 100) < int(float(rules.q["prebuilt_share"]) * 100.0):
			s.prebuilt[tid] = table[type]


# ================================================================== what stands where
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
	return int(Content.table("PEOPLE")["slots"][rank(tid)])


## What people the land holds and how much may be built on it: "seat", "Capital", "place", "rich" or "land".
func rank(tid: String) -> String:
	if s.cities.has(tid):
		return "seat"
	var place: String = s.TTYPE.get(tid, "")
	if place != "":
		return "Capital" if place == "Capital" else "place"
	var sum := 0
	for g in s.land_out.get(tid, {}):
		sum += int(s.land_out[tid][g])
	return "rich" if sum >= int(Content.table("LAND")["points"]["rich"]) else "land"


## Does the land itself give `good`?
func makes(tid: String, good: String) -> bool:
	return int(s.land_out.get(tid, {}).get(good, 0)) > 0


## The good the land gives most of ("" with none); ties go by the order of LAND "goods".
func main_good(tid: String) -> String:
	return main_of(s, tid)


static func main_of(state, tid: String) -> String:
	var out: Dictionary = state.land_out.get(tid, {})
	var best := ""
	for g in Content.table("LAND")["goods"]:
		if int(out.get(g, 0)) > int(out.get(best, 0)):
			best = g
	return best


## The name the pictures and models of a territory go by: its place, else what it mostly makes.
static func look(state, tid: String) -> String:
	var place: String = state.TTYPE.get(tid, "")
	if place != "":
		return {"Market": "Market Town", "University": "University Town", "Cathedral": "Cathedral Town",
			"Garrison": "Garrison Town"}.get(place, place)
	var ground: String = state.TT.get(tid, "plains")
	var high := ground in ["hills", "mountains"]
	match main_of(state, tid):
		"Grain": return "Pasture" if ground in ["steppe", "hills"] else "Farmland"
		"Materiel": return "Mine" if high else "Foundry"
		"Fuel": return "Mine" if high else "Forest"
		"Luxuries": return "Plantation"
		"works": return "Mill Town"
		"gold": return "Market Town"
	return ""


## Does this territory have `id` already, standing or under way?
func _has(tid: String, id: String) -> bool:
	return s.prebuilt.get(tid, "") == id or built(tid).any(func(d): return d["id"] == id) or _planned(tid).any(func(x): return x["what"] == id)


## Does the holding's Fort stand here? It is a mark on the holding, but it fills a slot.
func forted(tid: String) -> bool:
	var r: Dictionary = s.regions[s.T[tid]["h"]]
	return r.get("fort", "") == tid and r["imps"].has(FORT)


func free_slot(tid: String) -> bool:
	return built(tid).size() + _planned(tid).size() + (1 if forted(tid) else 0) < slots(tid)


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
	# "by" -1: it stood in a city-state before anyone built it
	return data(d["id"]).get("national", false) and owner >= 0 and int(d["by"]) >= 0 and s.players[owner].civ != s.players[d["by"]].civ


## Does a development need people: a Yield that gives something?
static func _is_yield(id: String) -> bool:
	var d := data(id)
	var e: Dictionary = d.get("effect", {})
	return d.get("family", "") == "yield" and (e.has("out") or e.has("per_route") or d.has("recipe"))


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


## What the land itself gives.
func base_out(tid: String) -> Dictionary:
	return s.land_out.get(tid, {}).duplicate()


## What a territory pays its owner at Upkeep. Restless, occupied and besieged land pays nothing into the nation.
func territory_output(tid: String) -> Dictionary:
	return {} if rules.ppl.besieged(tid) else raw_output(tid)


## Does a Rebellious estate keep this land from working? By its place or what it mostly makes.
func struck(tid: String) -> bool:
	var owner: int = rules.owner_of(tid)
	if owner < 0:
		return false
	var p: PlayerState = s.players[owner]
	return rules.estate_effect(p, "strike:" + s.TTYPE.get(tid, "")) + rules.estate_effect(p, "strike:" + main_good(tid)) > 0


## The same, siege or no siege: base output plus the Yields that are staffed and fuelled.
func raw_output(tid: String) -> Dictionary:
	var out := {}
	if s.restless.has(tid) or s.occ.has(tid) or struck(tid):
		return out
	_add(out, base_out(tid))
	var owner: int = rules.owner_of(tid)
	if owner >= 0 and main_good(tid) == "Materiel":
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


## Developments already in this holding (a Fort and rail are not counted).
func count(r: Dictionary) -> int:
	var n := 0
	for tid in r["terr"]:
		n += built(tid).size()
	if r.get("charter", "") != "":
		n += 1
	return n


## Plans paid for and not yet built: open projects and unanswered choices.
func _coming(r: Dictionary) -> int:
	var n: int = s.projects.filter(func(x): return x["kind"] == "develop" and x["region"] == r["name"] and not x["what"] in [FORT, RAIL]).size()
	var owner := int(r.get("owner", -1))
	if owner >= 0:
		n += s.players[owner].pending.filter(func(c): return c["kind"] == "plans" and c["ctx"]["region"] == r["name"]).size()
	return n


## What laws, estates and buildings take from every Develop choice here.
func _off(r: Dictionary) -> Dictionary:
	var out := {}
	var owner := int(r.get("owner", -1))
	if owner >= 0:
		var p: PlayerState = s.players[owner]
		var works := 0
		for key in ["build_off", "develop_off"]:
			works += rules.law(p, key) + rules.estate_effect(p, key)
		if works != 0:
			out["works"] = works
	for o in effects(r, "develop_off"):
		for k in o:
			out[k] = int(out.get(k, 0)) + int(o[k])
	return out


func _less(r: Dictionary, price: Dictionary) -> Dictionary:
	var off := _off(r)
	var out := {}
	for k in price:
		var v := int(price[k]) - int(off.get(k, 0))
		if k == "works":
			v = maxi(1, v)
		if v > 0:
			out[k] = v
	return out


## Is every place still free to build on in this holding a ruin?
func _ruins_only(r: Dictionary) -> bool:
	var found := false
	for tid in r["terr"]:
		var free: int = slots(tid) - built(tid).size() - _planned(tid).size() - (1 if forted(tid) else 0)
		if s.occ.has(tid) or free <= 0:
			continue
		if ruined(tid).size() < free:
			return false
		found = true
	return found


## The price of new plans for this holding.
func plan_price(r: Dictionary) -> Dictionary:
	var table: Array = Content.table("DEV_COST")
	var base: Dictionary = table[mini(count(r) + _coming(r), table.size() - 1)]
	if _ruins_only(r):
		var half := {}
		for k in base:
			half[k] = ceili(int(base[k]) * float(rules.q["ruin_share"]))
		base = half
	return _less(r, base)


func fits(id: String, tid: String) -> bool:
	var types: Array = data(id).get("types", [])
	var place: String = s.TTYPE.get(tid, "")
	return types.has("*") or (place != "" and types.has(place)) or types.any(func(g): return makes(tid, g))


# ================================================================== plans
## Can `id` still go on tid ("" = the holding's charter slot)?
func can_stand(p: PlayerState, r: Dictionary, id: String, tid: String) -> bool:
	if r.get("owner", -1) != p.pid or r.get("gone", false) or not _known(p, id):
		return false
	if data(id)["types"].has("charter"):
		return tid == "" and rules.tm.whole(r) and r.get("charter", "") == "" \
			and not s.projects.any(func(x): return x["kind"] == "develop" and x["tid"] == "" and x["region"] == r["name"] and x["into"] == "charter")
	return r["terr"].has(tid) and not s.occ.has(tid) and free_slot(tid) and not _has(tid, id) and fits(id, tid)


## National and estate developments are drawn only once unlocked.
func _known(p: PlayerState, id: String) -> bool:
	var d := data(id)
	return not d.is_empty() and (not (d.get("locked", false) or d.get("national", false)) or p.unlocked.has(id))


## Every development that could be built in this holding now: id -> the places it may stand on.
func possible(p: PlayerState, r: Dictionary) -> Dictionary:
	var out := {}
	var tids: Array = r.get("terr", {}).keys()
	tids.sort()
	var ids: Array = Content.table("DEVELOPMENTS").keys().filter(func(id): return not data(id).get("commission_only", false))
	ids.sort()
	for id in ids:
		var at: Array = ([""] + tids).filter(func(t): return can_stand(p, r, id, t))
		if not at.is_empty():
			out[id] = at
	return out


## The `nth` draw of plans for this holding this round: [{"id", "tids"}]. Seeded, so the planner's copy, the replay and
## the host draw alike.
func plans(p: PlayerState, r: Dictionary, nth: int, see := 0, free := false) -> Array:
	var all := possible(p, r)
	var pool: Array = all.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, p.pid, r["name"], nth, free, "plans"])
	var weights: Dictionary = Content.table("DEV_RARITY")
	var size: int = see if see > 0 else int(rules.q["develop"]["see"])
	var picked: Array = []
	var armed: bool = r["terr"].keys().any(func(t): return (working(t) + _planned(t).map(func(x): return x["what"])).any(
		func(id): return data(id).get("family", "") == "military"))
	var arms: Array = pool.filter(func(id): return data(id)["family"] == "military")
	if not armed and not arms.is_empty():
		picked.append(_draw(rng, weights, arms))
	var national: Array = pool.filter(func(id): return data(id).get("national", false) and not picked.has(id))
	if not national.is_empty() and picked.size() < size and not picked.any(func(id): return data(id).get("national", false)):
		picked.append(national[rng.randi_range(0, national.size() - 1)])
	var rest: Array = pool.filter(func(id): return not picked.has(id))
	while picked.size() < size and not rest.is_empty():
		var id := _draw(rng, weights, rest)
		picked.append(id)
		rest.erase(id)
	return picked.map(func(id): return {"id": id, "tids": all[id]})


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


## Which draw this is, counted apart for paid and free ones: free ones happen on the real game, paid ones on a plan.
func _next(p: PlayerState, r: Dictionary, free: bool) -> int:
	var counts: Dictionary = p.boons.get_or_add("plans", {})
	var key := "%s|%s" % [r["name"], free]
	var had: Array = counts.get(key, [0, 0])
	var n: int = had[1] if had[0] == s.turn else 0
	counts[key] = [s.turn, n + 1]
	return n


# ================================================================== the Develop action
## Territories of the holding that have no rail.
func unrailed(r: Dictionary) -> Array:
	var out: Array = r["terr"].keys().filter(func(t): return not s.mhex.hexes_of.get(t, []).any(func(i): return s.rail.has(i)))
	out.sort()
	return out


## What screens and computers ask first: {"price", "why", "project"} of developing r by `what` ("plans", "fort", "rail").
## bonus, from a card or a reward: {"free", "gold": n, "works_only", "no": good, "see": n, "extra": Works the play brings}.
func check(p: PlayerState, r: Dictionary, what: String, tid: String = "", bonus: Dictionary = {}) -> Dictionary:
	var out := {"price": {}, "why": "", "project": false}
	if r.is_empty() or r.get("gone", false) or r.get("owner", -1) != p.pid:
		out["why"] = "You don't hold this region."
		return out
	var prices: Dictionary = rules.q["develop"]
	var here: Array = s.projects.filter(func(x): return x["kind"] == "develop" and x["region"] == r["name"])
	match what:
		"plans":
			out["price"] = plan_price(r)
			if possible(p, r).is_empty():
				out["why"] = "No free building place"
		"fort":
			out["price"] = _less(r, prices["fort"])
			if not r["terr"].has(tid):
				out["why"] = "Choose a territory."
			elif s.occ.has(tid):
				out["why"] = "That territory is occupied."
			elif r["imps"].has(FORT) or here.any(func(x): return x["what"] == FORT):
				out["why"] = "This region already has a Fort."
			elif not free_slot(tid):
				out["why"] = "No free building place there."
		"rail":
			out["price"] = _less(r, prices["rail"])
			var lack := unrailed(r)
			if here.any(func(x): return x["what"] == RAIL):
				out["why"] = "Already under way."
			elif lack.is_empty():
				out["why"] = "All its land has rail."
			elif lack.all(func(t): return s.occ.has(t)):
				out["why"] = "That territory is occupied."
		_:
			out["why"] = "Choose what to develop."
	if bonus.get("works_only", false):
		out["price"] = {"works": out["price"].get("works", 1)}
	if bonus.has("no"):
		out["price"].erase(bonus["no"])
	if bonus.has("gold"):
		out["price"] = {"gold": int(bonus["gold"])}
	if bonus.get("free", false):
		out["price"] = {}
	if out["why"] == "":
		var owed: Dictionary = out["price"].duplicate()
		if int(bonus.get("extra", 0)) > 0 and owed.has("works"):
			owed["works"] = maxi(0, int(owed["works"]) - int(bonus["extra"]))
		out.merge(rules._price_or_project(p, tid if what == "fort" else "", owed), true)
	return out


## Pay, then draw the plans (the choice waits in p.pending), or raise a Fort or lay Rail. A price the Works can't meet
## opens a project: goods now, labour later.
func develop(p: PlayerState, r: Dictionary, what: String, tid: String = "", bonus: Dictionary = {}) -> bool:
	var c := check(p, r, what, tid, bonus)
	if c["why"] != "":
		return false
	var price: Dictionary = c["price"]
	var at: String = tid if what == "fort" else ""
	if what == "plans":
		var free: bool = bonus.get("free", false) or bonus.has("gold")
		var nth := _next(p, r, free)
		var options: Array = replayed.duplicate(true) if not replayed.is_empty() else plans(p, r, nth, int(bonus.get("see", 0)), free)
		if options.is_empty() or not rules.ppl.pay_at(p, "", rules.ppl._goods(price) if c["project"] else price):
			return false
		drawn_plans = options.duplicate(true)
		p.pending.push_front({"kind": "plans", "options": options, "ctx": {"module": "dev", "region": r["name"],
			"price": price, "free": free, "nth": nth, "project": c["project"]}})
		return true
	if c["project"]:
		return rules.ppl.start(p, {"kind": "develop", "tid": at, "region": r["name"], "what": FORT if what == "fort" else RAIL,
			"into": "", "cost": price})
	if not rules.ppl.pay_at(p, at, price):
		return false
	_raise(p, r, FORT if what == "fort" else RAIL, at)
	return true


## A free or bought Develop: the same plans. A computer picks at once.
func grant(p: PlayerState, r: Dictionary, bonus: Dictionary = {"free": true}) -> bool:
	if not develop(p, r, "plans", "", bonus):
		return false
	if p.is_cpu:
		var pick := cpu_pick(p)
		choose_plan(p, pick["index"], pick["picks"])
	return true


## A computer's answer to the oldest plans choice, as the order takes it.
func cpu_pick(p: PlayerState) -> Dictionary:
	var ch: Dictionary = p.pending[0]
	var pick = rules.decide(p, "plans", ch["options"], ch["ctx"])
	if pick is Dictionary and pick.has("index"):
		return {"index": int(pick["index"]), "picks": [pick["tid"]]}
	return {"index": 0, "picks": []}


## Build one of the drawn plans; no picks = its first place. It can't be declined. `strict`: a replayed order, which
## is refunded rather than moved when its land is gone.
func choose_plan(p: PlayerState, idx: int, picks: Array = [], strict := false) -> bool:
	if p.pending.is_empty() or p.pending[0]["kind"] != "plans":
		return false
	var ch: Dictionary = p.pending[0]
	var ctx: Dictionary = ch["ctx"]
	var r: Dictionary = s.regions.get(ctx["region"], {})
	var open: Array = ch["options"].map(func(o): return o["tids"].filter(func(t): return can_stand(p, r, o["id"], t)))
	var stuck: bool = open.all(func(x): return x.is_empty())
	if idx < 0 or idx >= ch["options"].size():
		return false
	var want = picks[0] if not picks.is_empty() else null
	if want == null:
		if open[idx].is_empty() and not stuck:
			idx = open.find(open.filter(func(x): return not x.is_empty())[0])
		want = open[idx][0] if not open[idx].is_empty() else null
	if want == null or not open[idx].has(want):
		if not strict and not stuck:
			return false
		p.pending.pop_front()
		var paid: Dictionary = rules.ppl._goods(ctx["price"]) if ctx["project"] else ctx["price"]
		for k in paid:
			rules.gain(p, k, paid[k])
		s.emit("built", {"pid": p.pid, "private": true, "at": ctx["region"], "text": "%s's plans come to nothing" % p.civ})
		return false
	p.pending.pop_front()
	var id: String = ch["options"][idx]["id"]
	if ctx["project"]:
		rules.ppl.open(p, {"kind": "develop", "tid": want, "region": r["name"], "what": id,
			"into": "charter" if want == "" else "", "cost": ctx["price"]})
	else:
		_place(p, r, id, want, "charter" if want == "" else "")
	return true


## A Fort on tid, or Rail over all the holding's land that lacks it.
func _raise(p: PlayerState, r: Dictionary, what: String, tid: String) -> void:
	if what == FORT:
		var h: Dictionary = s.regions[s.T[tid]["h"]]
		if h["imps"].has(FORT):
			return
		h["imps"].append(FORT)
		h["fort"] = tid
	else:
		var laid: Array = unrailed(r).filter(func(t): return not s.occ.has(t))
		for t in laid:
			rules.ter.lay_rail({"terr": {t: true}})
			rules.event("rail_built", p.pid, {"tid": t})
		if not laid.is_empty():
			r["rail"] = true
	s.emit("built", {"pid": p.pid, "at": tid if tid != "" else r["name"],
		"text": "%s %s in %s" % [p.civ, "raises a Fort" if what == FORT else "lays rail", Names.place(r["name"])]})


## A development project is complete.
func finish(p: PlayerState, project: Dictionary) -> void:
	var tid: String = project["tid"]
	var r: Dictionary = s.regions[s.T[tid]["h"] if tid != "" else project["region"]]
	if project["what"] in [FORT, RAIL]:
		_raise(p, r, project["what"], tid)
	elif project.has("program_card"):
		Rules.Industry.install(rules, p, r, project["what"], tid)
		p.upgrades.erase(project["program_card"])
	else:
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
	rules.event("built", p.pid, {"id": id, "tid": tid, "family": estate_family(id), "goods": s.land_out.get(tid, {}).keys()})
	s.emit("built", {"pid": p.pid, "at": tid if tid != "" else r["name"], "text": "%s builds a %s in %s" % [p.civ, id, Names.place(r["name"])]})


## The family as the estates see it: a military building counts as a Rider.
static func estate_family(id: String) -> String:
	var family: String = data(id).get("family", "")
	return "rider" if family == "military" else family


## Ruin one standing development (the newest unless `id` names one) and drop what was being built there.
## Returns the id ruined, or "".
func wreck(tid: String, id := "") -> String:
	for x in _planned(tid):
		rules.ppl.cancel_project(x)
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
