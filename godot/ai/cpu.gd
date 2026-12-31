## The computer's economy: what each card, build and holding is worth, and playing the best of them.
## Everything goes through rules.order(), on the planning snapshot it is given. Weights: data/v4/ai.json.
class_name Cpu
extends RefCounted

const Needs := preload("res://ai/needs.gd")
const Supply := preload("res://core/v4/supply.gd")

## Estate objectives counted from the board, and the events that bring them closer.
const NEED_EVENTS := {"territories": "territory_gained", "regions": "territory_gained", "own_type": "territory_gained",
	"makes": "territory_gained",
	"coast": "territory_gained", "developed": "built", "big_towns": "town_grown", "routes": "route_opened",
	"units": "mustered", "ships": "warship_built", "treaties": "treaty_signed"}


# ================================================================== the turn's view
static func ai(table: String) -> Dictionary:
	return Content.table("AI")[table]


## What the whole turn shares: the nation, its weights, its dice and how things stand.
static func context(rules, p: PlayerState) -> Dictionary:
	var s: GameState = rules.s
	var d: Dictionary = ai("difficulty").get(str(p.personality.get("difficulty", "normal")), ai("difficulty")["normal"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, p.pid, "cpu"])
	var left: int = maxi(1, s.rounds - s.turn + 1)
	var c := {"rules": rules, "s": s, "p": p, "w": ai("weight"), "d": d, "rng": rng, "left": left,
		"horizon": mini(int(d["horizon"]), left), "late": s.stats.has("countdown_from") or left <= 3}
	c["wars"] = rules.wars_of(p.pid)
	c["threat"] = threatened(rules, p)
	c["wary"] = wary(rules, p)
	c["target"] = int(p.memory.get("target", -1))
	Needs.reckon(c)
	return c


## Own territories with a hostile army on or next to them.
static func threatened(rules, p: PlayerState) -> Dictionary:
	var s: GameState = rules.s
	var near := {}
	for a in s.armies:
		if not a["units"].is_empty() and rules.war.hostile(p.pid, a["owner"]):
			near[a["ter"]] = true
			for t in s.T[a["ter"]]["adj"]:
				near[t] = true
	var out := {}
	for tid in rules.territories_of(p.pid):
		if near.has(tid):
			out[tid] = true
	return out


## Own territories next to an army of a nation that is not yet an enemy, but has cause or the upper hand.
static func wary(rules, p: PlayerState) -> Dictionary:
	var s: GameState = rules.s
	var mine := {}
	for tid in rules.territories_of(p.pid):
		mine[tid] = true
	var doubt := {}
	var out := {}
	for a in s.armies:
		var q: int = a["owner"]
		if q < 0 or q == p.pid or a["units"].size() < 2 or rules.war.hostile(p.pid, q):
			continue
		if not doubt.has(q):
			doubt[q] = not rules.dip.non_aggression(q, p.pid) and not rules.war.passes(p.pid, q) \
					and (rules.dip.grievance(q, p.pid) or Brain.power(rules, q) > Brain.power(rules, p.pid) * 1.3)
		if not doubt[q]:
			continue
		for t in [a["ter"]] + s.T[a["ter"]]["adj"].keys():
			if mine.has(t):
				out[t] = true
	return out


static func units_of(c: Dictionary) -> int:
	var n := 0
	for a in c["s"].armies:
		if a["owner"] == c["p"].pid:
			n += a["units"].size()
	return n


static func point(c: Dictionary) -> float:
	var w: Dictionary = c["w"]
	return float(w["point"]) * (float(w["late_points"]) if c["late"] else 1.0)


## Rough Gold value of one more of a resource to this nation: dear when short, next to nothing far above what
## the next rounds can use. "works" is the worth of Works paid every round from now on.
static func price(c: Dictionary, key: String) -> float:
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	var base := float(ai("price").get(key, 1.0))
	if key in ["works", "reputation", "energy"]:
		return base
	var have: float = p.gold if key == "gold" else float(p.stock.get(key, 0.0))
	var due: float = Needs.due(c, key)
	have += Needs.coming(c, key)
	# Fuel with nothing to burn it is barely worth storing
	if key == "Fuel" and due == 0.0:
		return base * float(w["floor"])
	if have - due < float(w["buffer"]):
		return base * float(w["scarce"])
	var surplus: float = have - due * float(w["rounds_kept"]) - float(w["kept"].get(key, 0))
	if surplus <= 0.0:
		return base
	return base * maxf(float(w["floor"]), exp(-surplus / float(w["fade"])))


static func _reputation_points(c: Dictionary, n: int) -> int:
	var best := 0
	for pair in c["rules"].q["score"]["reputation"]:
		if n >= int(pair[0]):
			best = maxi(best, int(pair[1]))
	return best


## What moving reputation by n is worth: the bar itself, the points it scores, and the line below which anyone may
## attack. Those already hated have little left to lose.
static func rep_value(c: Dictionary, n: int) -> float:
	if n == 0:
		return 0.0
	var now: int = c["p"].reputation
	var next := clampi(now + n, 0, int(c["rules"].q["reputation_max"]))
	var line := int(Content.table("DIPLOMACY")["hated"])
	var v := (next - now) * price(c, "reputation") + (_reputation_points(c, next) - _reputation_points(c, now)) * point(c)
	if now > line and next <= line:
		v -= float(c["w"]["hated"])
	elif now <= line and next > line:
		v += float(c["w"]["hated"])
	elif now <= line:
		v *= 0.3
	return v


static func worth(c: Dictionary, bag: Dictionary) -> float:
	var v := 0.0
	for k in bag:
		v += price(c, k) * float(bag[k])
	return v


## What doing something that raises these events is worth to the nation's estates.
static func estates_value(c: Dictionary, events: Array) -> float:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	if rules.est == null:
		return 0.0
	var v := 0.0
	for e in p.estates:
		var d: Dictionary = rules.est.data(e)
		for pair in events:
			var kind: String = pair[0]
			var info: Dictionary = pair[1]
			if rules.est._hears(d["hate"], kind, info) and p.favour[e] > 0:
				v -= float(w["estate_hate"])
			if rules.est._hears(d["like"], kind, info) and p.estate_log[e]["liked"] != c["s"].turn and p.favour[e] < 5:
				v += float(w["estate_like"])
			var id: String = p.objectives[e]["id"]
			if id == "":
				continue
			var need: Dictionary = d["tree"]["nodes"][id]["need"]
			var hit: bool = NEED_EVENTS.get(need["check"], "") == kind
			if need["check"] == "event":
				hit = need["event"] == kind and rules.est._matches(need.get("match", {}), info)
			if hit:
				v += float(w["estate_goal"]) / maxf(1.0, float(need["n"]) / 2.0)
	return v


# ================================================================== units and developments
## Is the army the plan asks for still short?
static func units_wanted(c: Dictionary) -> int:
	var t: Dictionary = ai("army")
	var want := int(t["units"].get(c["p"].focus, 6))
	if not c["wars"].is_empty() or not c["threat"].is_empty() or not c["wary"].is_empty() or c["target"] >= 0:
		want += int(t["war_bonus"])
	return want - units_of(c)


## What one more regiment of type t is worth, after `raised` others raised with it.
static func unit_value(c: Dictionary, t: String, raised := 0) -> float:
	var w: Dictionary = c["w"]
	var d: Dictionary = c["rules"].war.unit(t)
	var v := float(d.get("power", 1)) * float(w["unit_power"])
	v *= float(w["unit_want"]) if units_wanted(c) > raised else float(w["unit_spare"])
	if not c["threat"].is_empty():
		v *= float(w["unit_threat"])
	return v


## What a Muster of these units is worth. An army that has to be fed for good costs a little on top.
static func muster_value(c: Dictionary, units: Array, tid: String) -> float:
	var v := 0.0
	var land := 0
	for i in units.size():
		var t: String = units[i]
		if c["rules"].war.unit(t).get("sea", false):
			v += ship_value(c, t) / (1.0 + i)
		else:
			v += unit_value(c, t, land) - float(c["w"]["feed"])
			land += 1
	# raised right where the enemy is
	if c["threat"].has(tid):
		v *= float(c["w"]["on_the_spot"])
	return v


static func ship_value(c: Dictionary, t: String) -> float:
	var p: PlayerState = c["p"]
	var have := 0
	for f in c["s"].fleets:
		if f["owner"] == p.pid:
			have += f["ships"].size()
	var d: Dictionary = c["rules"].war.unit(t)
	if int(d.get("carry", 0)) > 0 and needs_transport(c):
		return float(c["w"]["transport"])
	if have >= int(ai("army")["ships"].get(p.focus, 1)) or float(d.get("guns", 0)) <= 0.0:
		return 0.0
	return float(d["guns"]) * float(c["w"]["ship"]) + float(d.get("speed", 0))


## At war with a coast no road leads to, and nothing to carry an army there.
static func needs_transport(c: Dictionary) -> bool:
	var p: PlayerState = c["p"]
	if c["s"].fleets.any(func(f): return f["owner"] == p.pid and f["ships"].any(func(x): return int(c["rules"].war.unit(x["t"]).get("carry", 0)) > 0)):
		return false
	return not preload("res://ai/field.gd").landings(c).is_empty()


## Worth of a development on tid ("" = the card's own slot), finished after `wait` rounds.
static func develop_value(c: Dictionary, r: Dictionary, id: String, tid: String, wait := 0) -> float:
	var w: Dictionary = c["w"]
	var rules = c["rules"]
	var d: Dictionary = rules.dev.data(id)
	var e: Dictionary = d.get("effect", {})
	var rounds := maxf(0.0, c["horizon"] - 1 - wait)
	var full := false
	var newcomer := 0.0
	if tid != "":
		full = rules.ppl.count(tid) >= rules.ppl.capacity(tid)
		# a new building brings a person when there is Grain to spare
		if c["food"]["spare"] > 0:
			newcomer = Needs.person(c)
	# what it takes every round
	var burnt := 0.0
	var starved := false
	var upkeep: Dictionary = Supply.cost(d)
	for k in upkeep:
		burnt += Needs.rate(c, k) * upkeep[k]
		starved = starved or Needs.coming(c, k) + Needs.stored(c, k) < Needs.due(c, k) + upkeep[k]
	var v: float
	if d.has("recipe"):
		var recipe: Dictionary = d["recipe"]
		var batches: int = recipe["batches"]
		for k in recipe["inputs"]:
			var spare := maxf(0.0, Needs.coming(c, k) - Needs.due(c, k))
			batches = mini(batches, floori(spare / float(recipe["inputs"][k])))
		v = (Needs.yearly(c, {"works": batches * int(recipe["works"])}) - Needs.yearly(c, recipe["inputs"]) * batches) * rounds
	elif d.get("family", "") == "military":
		v = arms_value(c, r, e["trains"]) * minf(1.0, rounds / 3.0)
	elif d.get("family", "") != "yield":
		v = float(w["development"]) + (float(w["room"]) * 0.3 if full else 0.0)
		v -= burnt * float(w["output"]) * rounds
		if starved:
			v = minf(v, 0.0) - float(w["cold"])
	elif e.is_empty():
		# Tenements: only room, worth something where people already fill the place
		if not full:
			return 0.0
		var fed: bool = Needs.coming(c, "Grain") > Needs.due(c, "Grain")
		v = float(w["room"]) * (1.0 if fed else 0.2) * minf(1.0, rounds / 3.0) - burnt * float(w["output"]) * rounds
		if starved:
			v = minf(v, 0.0) - float(w["cold"])
	else:
		var out: Dictionary = e.get("out", {}).duplicate()
		var routes: int = rules.active_routes(c["p"]).size()
		for k in e.get("per_route", {}):
			out[k] = out.get(k, 0) + int(e["per_route"][k]) * routes
		var earns := Needs.yearly(c, out) * staffed_share(c, tid, int(d.get("housing", 0)))
		earns -= burnt
		if starved:
			earns = minf(earns, 0.0) - float(w["cold"])      # it would stand cold
		v = float(w["development"]) * 0.5 + earns * float(w["output"]) * rounds
		if e.has("no_hunger") and c["food"]["short"] > 0:
			v += float(w["hunger"])
	v += newcomer + estates_value(c, [["built", {"id": id, "tid": tid, "goods": c["s"].land_out.get(tid, {}).keys(), "family": rules.dev.estate_family(id)}]])
	return v * Needs.in_time(c, wait)


## Worth of letting this region raise these roles: how much stronger than what it can raise, more at war or for a
## kind the nation has none of, little with such a building next door. Nothing if it opens no unit.
static func arms_value(c: Dictionary, r: Dictionary, roles: Array) -> float:
	var w: Dictionary = c["w"]
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var s: GameState = c["s"]
	var had: Array = rules.dev.effects(r, "trains")
	for x in s.projects:
		if x["kind"] == "develop" and x["region"] == r["name"]:
			had.append(rules.dev.data(x["what"]).get("effect", {}).get("trains", []))
	var now := 0.0
	var new := 0.0
	for t in rules.war.roster(p, false):
		var d: Dictionary = rules.war.unit(t)
		if rules.war.why_not_raise(p, r, t) == "":
			now = maxf(now, float(d.get("power", 1)))
		elif d["role"] in roles and not had.any(func(x): return d["role"] in x):
			new = maxf(new, float(d.get("power", 1)))
	if new == 0.0:
		return 0.0
	var v := float(w["arms"]) + float(w["arms_power"]) * maxf(0.0, new - now)
	if not s.armies.any(func(a): return a["owner"] == p.pid and a["units"].any(func(u): return rules.war.unit(u["t"]).get("role", "") in roles)):
		v += float(w["arms_first"])
	if not c["wars"].is_empty() or not c["threat"].is_empty():
		v *= float(w["arms_war"])
	for tid in r["terr"]:
		for u in s.T[tid]["adj"]:
			var home: String = s.T[u]["h"]
			if home != r["name"] and rules.owner_of(u) == p.pid \
					and rules.dev.effects(s.regions[home], "trains").any(func(x): return x.any(func(role): return role in roles)):
				return v * float(w["arms_near"])
	return v


## How much of a new Yield would be worked, now and a little later: 0 to 1.
static func staffed_share(c: Dictionary, tid: String, housing: int) -> float:
	var rules = c["rules"]
	if housing <= 0:
		return 1.0
	var ahead := 0
	for y in rules.ppl.staffing(tid):
		ahead += y["housing"]
	var spare: int = 1 if c["food"]["spare"] > 0 else 0
	var now: int = rules.ppl.count(tid) + spare
	var later := float(now)
	if Needs.coming(c, "Grain") > Needs.due(c, "Grain") or spare > 0:
		var g: Dictionary = c["growth"]
		later += c["horizon"] * 0.5 * minf(1.0, float(g["limit"]) / maxi(1, g["roomy"]))
	later = minf(later, rules.ppl.capacity(tid) + housing)
	var taken: int = rules.ppl.base_capacity(tid) + ahead
	var share := 0.0
	for n in [now, roundi(later)]:
		var staff := clampi(n - taken, 0, housing)
		share += 1.0 if staff >= housing else (0.5 if staff * 2 >= housing else 0.0)
	return share / 2.0


# ================================================================== cards
## Worth of playing one card one way, before its price. `play` is {card, action, arg}.
static func play_value(c: Dictionary, play: Dictionary) -> float:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	var card: String = play["card"]
	var arg: Dictionary = play["arg"]
	match play["action"]:
		"resolve":
			var k: String = rules.iss.parts(card)[0]
			return float(ai("issue").get(k, 4.0)) + estates_value(c, [["issue_resolved", {"name": k}]])
		"card":
			var name := card.substr(2)
			return rite_value(c, name, arg) if name.begins_with(rules.RITE) else court_value(c, name, arg, play.get("wait", 0))
	var r: Dictionary = s.regions[card.substr(2)]
	var rider: float = rules.dev.total(r, "gold") * price(c, "gold") + rules.dev.total(r, "draw") * float(w["card"])
	match play["action"]:
		"levy":
			var times := 2 if rules.dev.total(r, "levy_twice") > 0 else 1
			var out := without_works(rules.dev.region_output(r))
			for k in out:
				out[k] *= times
			return rider + Needs.worth_in(c, out)
		"muster":
			var units: Array = arg["units"]
			return rider + muster_value(c, units, arg.get("tid", "")) + estates_value(c, [["mustered", {"unit": units[0]}]])
		"expand":
			var v := 0.0
			for tid in arg.get("tids", []):
				v += land_value(c, tid) * (float(w["explore"]) if p.focus == "explore" else 1.0)
			return rider + v * minf(1.0, c["left"] / 3.0) + estates_value(c, [["territory_gained", {}]]) * 0.4
		"voyage":
			if c["left"] <= 2 or s.voyages.any(func(x): return x.get("pid", x.get("owner", -1)) == p.pid):
				return 0.0
			return rider + float(w["voyage"]) * (float(w["explore"]) if p.focus == "explore" else 1.0)
		"develop":
			return rider + develop_choice_value(c, r, arg.get("what", ""), arg.get("tid", ""), play.get("wait", 0))
		"caravan":
			return rider + route_value(c, arg)
	return 0.0


## What a free territory is worth: what it yields while the game lasts, a new person, a region card if the region
## is new to us, and more if a rival could get it first.
static func land_value(c: Dictionary, tid: String) -> float:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	var v := float(w["land"]) + Needs.person(c) + point(c) / float(rules.q["score"]["realm_per"])
	v += Needs.yearly(c, rules.dev.base_out(tid)) * clampf(c["horizon"] - 1.0, 0.0, float(w["land_rounds"]))
	if not rules.has_v65_rules() and rules.tm.holding_of(s.T[tid]["geo"], p.pid).is_empty():
		v += float(w["new_region"])
	if s.T[tid]["adj"].keys().any(func(u): return rules.owner_of(u) >= 0 and rules.owner_of(u) != p.pid):
		v += float(w["contested"])
	return v


## Mark the best neighbouring land for the homesteaders.
static func homestead(c: Dictionary) -> void:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var best := ""
	var top := -INF
	for tid in rules.settle.frontier(p):
		var v := land_value(c, tid)
		if v > top:
			top = v
			best = tid
	if best != "" and best != p.homestead:
		rules.order(p, "homestead", {"tid": best})


## Trade a heap for something we are short of.
static func exchange(c: Dictionary) -> void:
	var rules = c["rules"]
	var rich := ""
	var most := float(c["w"]["exchange_above"])
	for k in ["gold", "Grain", "Materiel", "Fuel", "Luxuries"]:
		var spare := Needs.spendable(c, k)
		if spare > most:
			most = spare
			rich = k
	if rich == "":
		return
	var want := ""
	var worst := 0.0
	for k in ["Grain", "Materiel", "Fuel", "gold"]:
		var have := Needs.stored(c, k) + Needs.coming(c, k)
		var lack: float = Needs.due(c, k) - have
		if k in ["Materiel", "Fuel"]:          # plans and units ask for them
			lack = maxf(lack, 2.0 - have)
		if k != rich and lack > worst:
			worst = lack
			want = k
	if want != "" and rules.order(c["p"], "exchange", {"give": rich, "get": want}):
		Needs.reckon(c)


## `arg` carries the destination's printed terms: income, rounds there, risk, rumour.
static func route_value(c: Dictionary, arg: Dictionary) -> float:
	var w: Dictionary = c["w"]
	var see: Dictionary = arg["see"]
	var paying: int = mini(int(Content.table("ROUTES")["life"]), c["left"] - int(see["rounds"]))
	paying = mini(paying, int(c["d"]["horizon"]) + 2)
	if paying <= 0:
		return 0.0
	var v: float = float(w["route_base"]) + float(see["income"]) * paying * float(w["route"]) \
			+ float(w["route_people"]) * c["rules"].ppl.count(see["to"])
	if see["owner"] is int:
		var rules = c["rules"]
		if rules.active_routes(c["p"]).size() < int(rules.q["score"]["route_max"]):
			v += point(c)
	if see["risk"] != "clear":
		v *= float(w["route_risk"])
	return v + estates_value(c, [["route_opened", {"to": see["to"], "sea": see["sea"]}]])


## A court card's effect, added up. What it does to the Energy budget is the plan's to weigh (plan.gd).
static func court_value(c: Dictionary, name: String, arg: Dictionary, wait := 0) -> float:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	var e: Dictionary = rules.card_effect(p, name)
	var v: float = Needs.worth_in(c, e.get("gain", {})) + worth(c, e.get("per_route", {})) * rules.active_routes(p).size()
	if e.has("refugees"):
		var room := 0
		for tid in rules.ppl.border_room(p):
			room += rules.ppl.capacity(tid) - rules.ppl.count(tid)
		v += mini(int(e["refugees"]), room) * Needs.person(c)
	# no card is drawn past the round's cap
	var draws: int = mini(int(e.get("draw", 0)), maxi(0, int(rules.q["draw_max"]) - p.drawn))
	v += float(draws) * float(w["card"])
	var restless: int = rules.territories_of(p.pid).filter(func(t): return s.restless.has(t)).size()
	if e.has("law"):
		v += law_value(c, name, arg, restless)
	v += mini(int(e.get("calm", 0)), restless) * float(w["calm"])
	if e.has("cure"):
		v += float(ai("issue").get("Disorder", 6.0))
	for t in e.get("units", []):
		v += maxf(unit_value(c, t), float(w["unit_free"]) * 0.5)
	if e.has("merc"):
		v += unit_value(c, arg.get("unit", "Levy")) * float(e["merc"])
	if e.has("heal"):
		for a in s.armies:
			if a["owner"] == p.pid:
				v += a["units"].filter(func(u): return u["hp"] < 8.0).size() * float(w["heal"])
	if (e.has("edge") or e.has("march")) and (not c["wars"].is_empty() or c["target"] >= 0) and units_of(c) > 0:
		v += float(w["edge"])
	if (e.has("expand_off") or e.has("expand_more")) and c["frontier"] > 0:
		var saved := float(e.get("expand_off", 0)) + float(e.get("expand_more", 0)) * float(w["land"]) / 2.0
		v += saved * (1.5 if p.focus == "explore" else 1.0)
	if e.has("voyage_free_gold") and s.owned(p.pid).any(func(r): return not r["seas"].is_empty()):
		v += 2.0 * price(c, "gold")
	if e.has("reputation"):
		v += rep_value(c, int(e["reputation"]))
	if e.has("survey_land") and c["left"] > 2:
		v += float(w["card"]) + (1.0 if p.focus == "explore" else 0.0)
	if e.has("survey_almanac"):
		v += float(w["relic_power"])
	if e.has("commission"):
		var tid: String = arg["tid"]
		v += develop_value(c, s.regions[s.T[tid]["h"]], e["commission"], tid, wait)
	if e.has("survey"):
		v += develop_choice_value(c, s.regions[arg["region"]], arg.get("what", ""), arg.get("tid", ""), wait)
	if e.has("act"):
		v += act_value(c, e, arg, wait)
	if e.has("reveal_wonder"):
		v += 1.0
	if e.has("relic"):
		v += point(c) + float(w["relic_power"])
	if e.has("issue"):
		v -= float(ai("issue").get(e["issue"], 4.0))
	if e.has("muster_x"):
		var units: Array = arg["units"]
		v += muster_value(c, units, arg.get("tid", "")) + estates_value(c, [["mustered", {"unit": units[0]}]])
	if e.has("works_x"):
		v += works_value(c, int(e["works_x"]) * int(arg["x"]), arg["project"])
	if e.has("ally_energy"):
		# a gift of Energy: only worth making to a friend
		var q: int = arg["pid"]
		v += float(w["ally_energy"]) if Brain.opinion(p, q) >= 0.0 and q != leader(c) and q != c["target"] else -2.0
	var op: String = e.get("op", "")
	if op != "":
		var chance: float = rules.spy.odds(p, op, arg) / 100.0
		v += chance * (op_value(c, op, arg) + estates_value(c, [["operation_won", {"op": op}]]))
		v += (1.0 - chance) * (rep_value(c, int(Content.table("DIPLOMACY")["reputation"]["exposed"])) - float(w["exposed"]) \
				+ estates_value(c, [["intrigue_exposed", {"in": int(arg["pid"])}]]))
	return v


## What an action card does: its region action, and its twist.
static func act_value(c: Dictionary, e: Dictionary, arg: Dictionary, wait := 0) -> float:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	match e["act"]:
		"overproduce":
			var got := without_works(rules.dev.territory_output(arg["tid"]))
			return Needs.worth_in(c, got) * 2.0 - _morale_cost(c, s.regions[s.T[arg["tid"]]["h"]], int(e.get("morale", 0)))
		"monopoly":
			return Needs.worth_in(c, without_works({arg["good"]: mini(rules._makers(p, arg["good"]).size(), int(e["max"]))}))
	var r: Dictionary = s.regions[arg["region"]]
	var card := "R:" + String(r["name"])
	var v := -_morale_cost(c, r, int(e.get("morale", 0)))
	match e["act"]:
		"levy":
			v += play_value(c, {"card": card, "action": "levy", "arg": {}})
		"muster":
			v += muster_value(c, arg["units"], arg.get("tid", "")) + estates_value(c, [["mustered", {"unit": arg["units"][0]}]])
		"expand":
			v += play_value(c, {"card": card, "action": "expand", "arg": arg})
			for i in int(e.get("militia", 0)):
				v += unit_value(c, "Levy")
		"voyage":
			var sail := play_value(c, {"card": card, "action": "voyage", "arg": arg})
			if sail > 0.0:
				v += sail + float(e.get("people", 0)) * Needs.person(c)
		"plans":
			# a wider choice is worth a little more
			v += plans_value(c, r, wait) * (1.0 + 0.1 * maxi(0, int(e.get("see", 3)) - 3))
		"rail":
			v += rail_value(c, r)
		"caravan":
			v += route_value(c, arg)
		"progress":
			var then: Dictionary = arg["then"]
			v += play_value(c, {"card": card, "action": arg["action"], "arg": arg}) \
					+ play_value(c, {"card": card, "action": then["action"], "arg": then.get("arg", {})})
	return v


## What a step of the region's morale is worth: a share of what it gives while the game lasts.
static func _morale_cost(c: Dictionary, r: Dictionary, n: int) -> float:
	if n == 0:
		return 0.0
	var yearly: float = Needs.yearly(c, c["rules"].dev.region_output(r))
	return -n * maxf(0.5, yearly * float(c["w"]["morale_share"]) * minf(3.0, c["left"]))


## Every way an action card could be worth playing.
static func act_options(c: Dictionary, card: String, e: Dictionary) -> Array:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var args: Array = []
	var regions: Array = s.owned(p.pid).duplicate()
	regions.sort_custom(func(a, b): return a["name"] < b["name"])
	match e["act"]:
		"overproduce":
			var lands: Array = rules.territories_of(p.pid).filter(func(t): return not rules.dev.territory_output(t).is_empty())
			lands.sort_custom(func(a, b):
				var x := Needs.worth_in(c, rules.dev.territory_output(a))
				var y := Needs.worth_in(c, rules.dev.territory_output(b))
				return x > y if x != y else a < b)
			args = lands.slice(0, 3).map(func(t): return {"tid": t})
		"monopoly":
			for good in Content.table("LAND")["goods"]:
				if not rules._makers(p, good).is_empty():
					args.append({"good": good})
		"levy":
			args = regions.map(func(r): return {"region": r["name"]})
		"plans", "rail":
			args = regions.map(func(r): return {"region": r["name"], "what": e["act"]})
		"muster":
			var rank := func(r: Dictionary) -> int:
				var n := 0
				for tid in r["terr"]:
					n += rules.ppl.count(tid) + (100 if c["threat"].has(tid) else 0)
				return n
			var by: Array = regions.duplicate()
			by.sort_custom(func(a, b): return rank.call(a) > rank.call(b) if rank.call(a) != rank.call(b) else a["name"] < b["name"])
			rules.war.terms = rules._muster_bonus(e)
			for r in by.slice(0, 2):
				for play in musters(c, card, r, int(e.get("most", 0))):
					args.append(play["arg"].merged({"region": r["name"]}))
			rules.war.terms = {}
		"expand":
			var seen := {}
			for r in regions:
				for tid in rules.settle.targets(p, r):
					if not seen.has(tid):
						seen[tid] = r["name"]
			var open: Array = seen.keys()
			var worth_of := {}
			for tid in open:
				worth_of[tid] = land_value(c, tid)
			open.sort_custom(func(a, b): return [worth_of[a], a] > [worth_of[b], b])
			args = open.slice(0, 3).map(func(t): return {"region": seen[t], "tids": [t]})
		"caravan":
			for r in regions:
				for candidate in rules.trade.destinations(p, r):
					args.append({"region": r["name"], "dest": {"to": candidate["to"], "sea": candidate["sea"]}, "see": candidate})
		"voyage":
			for r in regions:
				for h in rules.settle.headings(p, r):
					args.append({"region": r["name"], "heading": h})
		"progress":
			var by: Array = regions.duplicate()
			by.sort_custom(func(a, b):
				var x := Needs.worth_in(c, rules.dev.region_output(a))
				var y := Needs.worth_in(c, rules.dev.region_output(b))
				return x > y if x != y else a["name"] < b["name"])
			for r in by.slice(0, 2):
				args.append_array(_progress(c, r))
	return args.map(func(a): return {"card": card, "action": "card", "arg": a})


## The best two different things to do in r, from the best of each.
static func _progress(c: Dictionary, r: Dictionary) -> Array:
	var best := {}       # action -> [worth, arg]
	for play in options(c, "R:" + String(r["name"])):
		if play["action"] == "caravan" or (play["action"] == "voyage" and c["left"] <= 2):
			continue
		var v := play_value(c, play)
		if not best.has(play["action"]) or v > best[play["action"]][0]:
			best[play["action"]] = [v, play["arg"]]
	var actions: Array = best.keys()
	actions.sort_custom(func(a, b): return best[a][0] > best[b][0] if best[a][0] != best[b][0] else a < b)
	actions = actions.slice(0, 3)
	var out: Array = []
	for i in actions.size():
		for j in actions.size():
			if i == j:
				continue
			var arg: Dictionary = best[actions[i]][1].duplicate()
			arg.merge({"region": r["name"], "action": actions[i], "then": {"action": actions[j], "arg": best[actions[j]][1]}}, true)
			out.append({"region": r["name"]}.merged(arg))
	return out


## Labour thrown at an open project: what it shortens the wait by, and more for finishing it.
static func works_value(c: Dictionary, works: int, key: Array) -> float:
	for x in c["rules"].ppl.projects(c["p"]):
		if c["rules"].project_key(x) == key:
			var used := mini(works, int(x["left"]))
			return used * price(c, "works") + (float(c["w"]["finish"]) if works >= int(x["left"]) else 0.0)
	return 0.0


static func law_value(c: Dictionary, name: String, arg: Dictionary, restless: int) -> float:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var law := float(c["w"]["law"]) * minf(1.0, c["left"] / 4.0)
	var types: Array = rules.territories_of(p.pid).map(func(t): return s.TTYPE.get(t, ""))
	match name:
		"Embargo":
			return law if rules.at_war(p.pid, int(arg["pid"])) else -law
		"Bureaucracy":
			return law
		"Conscription Act":
			return law if units_wanted(c) > 2 else 0.0
		"Rationing":
			return law * 2.0 if price(c, "Grain") > 1.5 else law * 0.3
		"Poor Laws":
			return law * minf(2.0, restless)
		"Customs Tariff":
			return law * 0.4 * (types.count("Market") + types.count("Harbour"))
		"Nationalize the Foundries":
			return law * 0.6 * rules.territories_of(p.pid).filter(func(t): return rules.dev.main_good(t) == "Materiel").size()
		"Company Charter":
			return law if rules.trade.used(p) >= rules.trade.slots(p) else law * 0.3
	return law


static func op_value(c: Dictionary, op: String, arg: Dictionary) -> float:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var q: int = arg["pid"]
	var foe: bool = rules.at_war(p.pid, q) or q == leader(c) or q == c["target"]
	var k := 1.5 if foe else 0.8
	match op:
		"Dossier":
			return 3.0 if not p.dossiers.has(q) else 0.5
		"Steal":
			return 3.0 * price(c, arg["what"])
		"Sabotage":
			return 7.0 * k
		"Incite":
			return 6.0 * k
		"Propaganda":
			# a cause is worth having against someone one means to fight
			if rules.dip.cause(p.pid, q) != "" or rules.dip.free_to_attack(p.pid, q):
				return 0.0
			return float(c["w"]["propaganda"]) * (1.0 if q == c["target"] else (0.6 if foe and p.focus == "war" else 0.1))
	return 0.0


## The rival ahead on points.
static func leader(c: Dictionary) -> int:
	var best := -1
	var score := -999
	for q in c["s"].players:
		if q.pid != c["p"].pid and q.vp > score:
			best = q.pid
			score = q.vp
	return best


static func rite_value(c: Dictionary, name: String, arg: Dictionary) -> float:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	var circle: String = name.trim_prefix(rules.RITE)
	var tid: String = rules.veil.circle_at(circle)
	if tid == "" or int(c["s"].T[tid].get("strain", 0)) >= int(w["strain_limit"]):
		return 0.0
	var v := 0.0
	var effects: Dictionary = Content.table("CIRCLES4")[circle]["rite"]
	for k in effects:
		match k:
			"gain":
				v += Needs.worth_in(c, effects[k])
			"draw":
				v += float(effects[k]) * float(w["card"])
			"army_edge", "fleet_move":
				v += float(w["edge"]) if not c["wars"].is_empty() else 0.0
			"raise":
				v += float(effects[k]) * float(w["unit_free"])
			"calm", "resolve_issue":
				v += float(w["calm"])
			"close_rift":
				v += point(c)
			"wreck", "blight":
				v += 5.0 if not c["wars"].is_empty() else 1.0
			"heal", "see", "reveal_wonder":
				v += 1.0
	return v * float(w["rite"]) - 1.0


static func without_works(bag: Dictionary) -> Dictionary:
	var out := bag.duplicate()
	out.erase("works")
	return out


## Caravans and Merchantmen from this card. Finding the roads is slow, so one land a turn is asked, and its
## answer serves for a few rounds (every order is checked again).
static func caravans(c: Dictionary, card: String) -> Array:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var r: Dictionary = c["s"].regions[card.substr(2)]
	if rules.trade.used(p) >= rules.trade.slots(p) \
			or (rules.trade.origin(p, r, false) == "" and rules.trade.origin(p, r, true) == ""):
		return []
	if c.get("route_card", card) != card:
		return []
	c["route_card"] = card
	var known: Dictionary = p.memory.get_or_add("routes", {})
	if not known.has(card) or c["s"].turn - int(known[card]["turn"]) >= int(c["w"]["route_memory"]):
		var found: Array = []
		for d in rules.trade.destinations(p, r):
			var see: Dictionary = d.duplicate()
			see.erase("path")
			found.append(see)
		known[card] = {"turn": c["s"].turn, "list": found}
	return known[card]["list"].map(func(d): return {"card": card, "action": "caravan",
			"arg": {"dest": {"to": d["to"], "sea": d["sea"]}, "see": d}})


## Resources a play brings in at once.
static func yields(c: Dictionary, play: Dictionary) -> Dictionary:
	var rules = c["rules"]
	var card: String = play["card"]
	if play["action"] == "levy":
		var r: Dictionary = c["s"].regions[card.substr(2)]
		var out: Dictionary = rules.dev.region_output(r).duplicate()
		if rules.dev.total(r, "levy_twice") > 0:
			for k in out:
				out[k] *= 2
		return out
	if play["action"] == "card" and not card.begins_with("C:" + rules.RITE):
		var e: Dictionary = rules.card_effect(c["p"], card.substr(2))
		var arg: Dictionary = play["arg"]
		match e.get("act", ""):
			"overproduce":
				var got: Dictionary = rules.dev.territory_output(arg["tid"]).duplicate()
				for k in got:
					got[k] *= 2
				return got
			"monopoly":
				return {arg["good"]: mini(rules._makers(c["p"], arg["good"]).size(), int(e["max"]))}
			"levy":
				return yields(c, {"card": "R:" + String(arg["region"]), "action": "levy", "arg": {}})
		return e.get("gain", {}).merged({"energy": e.get("energy", 0)})
	return {}


## Every way this card could be worth playing, as {card, action, arg}. Asked once per card a turn: a Market
## Town's trade destinations are slow to work out.
static func options(c: Dictionary, card: String) -> Array:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var out: Array = []
	if card.begins_with("R:"):
		var r: Dictionary = s.regions.get(card.substr(2), {})
		if r.is_empty():
			return out
		out.append({"card": card, "action": "levy", "arg": {}})
		out.append_array(musters(c, card, r))
		# the best three, alone and in pairs
		var open: Array = rules.settle.targets(p, r)
		var worth_of := {}
		for tid in open:
			worth_of[tid] = land_value(c, tid)
		open.sort_custom(func(a, b): return [worth_of[a], a] > [worth_of[b], b])
		open = open.slice(0, 3)
		for i in open.size():
			out.append({"card": card, "action": "expand", "arg": {"tids": [open[i]]}})
			for j in range(i + 1, open.size()):
				out.append({"card": card, "action": "expand", "arg": {"tids": [open[i], open[j]]}})
		for h in rules.settle.headings(p, r):
			out.append({"card": card, "action": "voyage", "arg": {"heading": h}})
		for pair in sites(c, r):
			out.append({"card": card, "action": "develop", "arg": pair})
		out.append_array(caravans(c, card))
		return out
	if card.begins_with("C:" + rules.RITE):
		for target in rite_targets(c, card.substr(2)):
			out.append({"card": card, "action": "card", "arg": {"target": target}})
		return out
	if card.begins_with("C:"):
		var e: Dictionary = rules.card_effect(p, card.substr(2))
		# what is discarded for these depends on the rest of the hand (plan.gd)
		if e.has("refund") or e.has("cycle"):
			return out
		if e.has("op"):
			return spy_options(c, card, e["op"])
		if e.has("muster_x"):
			return mobilise(c, card)
		if e.has("act"):
			return act_options(c, card, e)
		if e.has("works_x"):
			return public_works(c, card, int(e["works_x"]))
	for pair in rules._choices(p, card):
		out.append({"card": card, "action": pair[0], "arg": pair[1]})
	return out


## The most Energy an X card could spend now.
static func _most_x(c: Dictionary) -> int:
	var p: PlayerState = c["p"]
	return mini(p.energy, int(c["rules"].q["energy_max_spent"]) - p.energy_spent)


## General Mobilisation: every X that could be paid, in the regions where men are wanted most.
static func mobilise(c: Dictionary, card: String) -> Array:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var regions: Array = c["s"].owned(p.pid).duplicate()
	var rank := func(r: Dictionary) -> int:
		var n := 0
		for tid in r["terr"]:
			n += rules.ppl.count(tid) + (100 if c["threat"].has(tid) else 0)
		return n
	regions.sort_custom(func(a, b): return rank.call(a) > rank.call(b) if rank.call(a) != rank.call(b) else a["name"] < b["name"])
	var out: Array = []
	var most := _most_x(c)
	for r in regions.slice(0, 2):
		var roster: Array = rules.war.roster(p, false).filter(func(u): return rules.war.why_not_raise(p, r, u) == "")
		for t in _picks(c, roster).slice(0, 2):
			var top := mini(mini(most, Needs.mouths(c)), Needs.supplied(c, t))
			for n in {1: true, mini(top, int(p.works / maxf(1.0, rules.war.unit(t)["works"]))): true, top: true}:
				if n < 1 or n > top:
					continue
				var units: Array = []
				units.resize(n)
				units.fill(t)
				out.append({"card": card, "action": "card", "arg": {"x": n, "region": r["name"], "units": units, "tid": ""}})
	return out


## Public Works: every X on every open project, no more than finishes it.
static func public_works(c: Dictionary, card: String, each: int) -> Array:
	var rules = c["rules"]
	var out: Array = []
	for x in rules.ppl.projects(c["p"]):
		for n in range(1, mini(_most_x(c), ceili(int(x["left"]) / float(each))) + 1):
			out.append({"card": card, "action": "card", "arg": {"x": n, "project": rules.project_key(x)}})
	return out


## The Develop choices worth asking about: new plans, a Fort where it is wanted, Rail.
static func sites(c: Dictionary, r: Dictionary) -> Array:
	var rules = c["rules"]
	var tids: Array = r["terr"].keys()
	tids.sort()
	var out: Array = []
	if plans_value(c, r) > 0.0:
		out.append({"what": "plans"})
	var best := ""
	var top := 0.0
	for tid in tids:
		var v := fort_value(c, tid)
		if v > top and rules.dev.check(c["p"], r, "fort", tid)["why"] == "":
			top = v
			best = tid
	if best != "":
		out.append({"what": "fort", "tid": best})
	if rail_value(c, r) > 0.0:
		out.append({"what": "rail"})
	return out


## The average worth of what could be drawn for this holding, the rarer drawn less often.
static func plans_value(c: Dictionary, r: Dictionary, wait := 0) -> float:
	var rules = c["rules"]
	var all: Dictionary = rules.dev.possible(c["p"], r)
	var by := {}       # rarity -> worths
	for id in all:
		var top := -INF
		for tid in all[id]:
			top = maxf(top, develop_value(c, r, id, tid, wait))
		by.get_or_add(rules.dev.data(id)["rarity"], []).append(top)
	var weights: Dictionary = Content.table("DEV_RARITY")
	var v := 0.0
	var total := 0.0
	for k in by:
		var share: float = weights.get(k, 0.0)
		for x in by[k]:
			v += x * share / by[k].size()
		total += share
	return v / total if total > 0.0 else 0.0


## Walls are wanted where an enemy stands, and a little on a quiet border.
static func fort_value(c: Dictionary, tid: String) -> float:
	var rules = c["rules"]
	var w: Dictionary = c["w"]
	if c["threat"].has(tid):
		return float(w["fort"])
	var border: bool = c["s"].T[tid]["adj"].keys().any(func(u): return rules.ter.holder(u) != null and rules.owner_of(u) != c["p"].pid)
	return float(w["fort_border"]) if border else 0.0


static func rail_value(c: Dictionary, r: Dictionary) -> float:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var lack: Array = rules.dev.unrailed(r)
	# cold rail is no use, and each one laid burns more
	if lack.is_empty() or Needs.coming(c, "Fuel") <= int(c["fuel"]["need"]):
		return 0.0
	return float(c["w"]["rail"]) * mini(lack.size(), 3) * (1.5 if p.focus == "build" else 1.0) \
			+ estates_value(c, [["rail_built", {"tid": lack[0]}]])


static func develop_choice_value(c: Dictionary, r: Dictionary, what: String, tid: String, wait := 0) -> float:
	match what:
		"plans":
			return plans_value(c, r, wait)
		"fort":
			return fort_value(c, tid)
		"rail":
			return rail_value(c, r)
	return 0.0


## Which of the drawn plans, and where: {"index", "tid"}.
static func plan_pick(rules, p: PlayerState, options: Array, ctx: Dictionary) -> Dictionary:
	var c := context(rules, p)
	var r: Dictionary = rules.s.regions.get(ctx["region"], {})
	var best := {"index": 0, "tid": options[0]["tids"][0]}
	var top := -INF
	for i in options.size():
		for tid in options[i]["tids"]:
			if not rules.dev.can_stand(p, r, options[i]["id"], tid):
				continue
			var v := develop_value(c, r, options[i]["id"], tid)
			if v > top:
				top = v
				best = {"index": i, "tid": tid}
	return best


## The kinds of unit worth asking about: the three strongest buys and the two that give most for their Works.
static func _picks(c: Dictionary, roster: Array) -> Array:
	var rules = c["rules"]
	var worth_of := func(t: String) -> float:
		return ship_value(c, t) if rules.war.unit(t).get("sea", false) else unit_value(c, t)
	var strong: Array = roster.duplicate()
	strong.sort_custom(func(a, b): return worth_of.call(a) > worth_of.call(b))
	var cheap: Array = roster.duplicate()
	cheap.sort_custom(func(a, b): return worth_of.call(a) / maxf(1.0, rules.war.unit(a)["works"]) \
			> worth_of.call(b) / maxf(1.0, rules.war.unit(b)["works"]))
	var out: Array = strong.slice(0, 3)
	for t in cheap.slice(0, 2):
		if not out.has(t):
			out.append(t)
	return out


## Musters from a region card: one unit, as many as this round's Works pay for, half of what there is room and
## food for, and all of it.
static func musters(c: Dictionary, card: String, r: Dictionary, most_of := 0) -> Array:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var cap: int = most_of if most_of > 0 else rules.ppl.muster_cap(p, r)
	var mouths := Needs.mouths(c)
	var held: Array = r["terr"].keys().filter(func(t): return c["threat"].has(t))
	held.sort()
	var out: Array = []
	for sea in [false, true]:
		for t in _picks(c, rules.war.roster(p, sea).filter(func(u): return rules.war.why_not_raise(p, r, u) == "")):
			var most: int = mini(cap, 2 if sea else mouths)
			most = mini(most, Needs.supplied(c, t))
			var sizes := {}
			for n in [1, mini(most, int(p.works / maxf(1.0, rules.war.unit(t)["works"]))), (most + 1) / 2, most]:
				if n >= 1 and n <= most:
					sizes[n] = true
			for n in sizes:
				var units: Array = []
				units.resize(n)
				units.fill(t)
				out.append({"card": card, "action": "muster", "arg": {"units": units, "tid": ""}})
				# a threatened territory may want them on the spot
				if not sea and not held.is_empty():
					out.append({"card": card, "action": "muster", "arg": {"units": units, "tid": held[0]}})
	return out


static func spy_options(c: Dictionary, card: String, op: String) -> Array:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var out: Array = []
	for q in c["s"].players:
		if q.pid == p.pid:
			continue
		var aims: Array = [{}]
		if op == "Steal":
			aims = ["gold", "Grain", "Materiel", "Luxuries"].map(func(g): return {"what": g})
		elif op in ["Sabotage", "Incite"]:
			var lands: Array = rules.territories_of(q.pid)
			if op == "Sabotage":
				lands = lands.filter(func(t): return not rules.dev.built(t).is_empty())
			lands.sort()
			aims = lands.slice(0, 3).map(func(t): return {"tid": t})
		for aim in aims:
			var arg: Dictionary = aim.merged({"pid": q.pid})
			if rules.spy.check(p, op, arg) == "":
				out.append({"card": card, "action": "card", "arg": arg})
	return out


static func rite_targets(c: Dictionary, name: String) -> Array:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var circle: String = name.trim_prefix(rules.RITE)
	var mine: Array = rules.territories_of(p.pid)
	var effects: Dictionary = Content.table("CIRCLES4")[circle]["rite"]
	var kind := str(Content.table("CIRCLES4")[circle].get("target", ""))
	if effects.has("fleet_move"):
		kind = "fleet"
	elif effects.has("army_edge"):
		kind = "army"
	match kind:
		"army":
			return rules.war.armies_of(p.pid).map(func(a): return a["id"])
		"fleet":
			return s.fleets.filter(func(f): return f["owner"] == p.pid).map(func(f): return f["id"])
		"sea":
			return s.seas.keys().slice(0, 3)
		"issue":
			return p.hand.filter(func(x): return x.begins_with("I:"))
		"territory":
			var out: Array = mine.filter(func(t): return s.restless.has(t) or s.T[t].get("strain", 0) > 0)
			for t in mine:
				for u in s.T[t]["adj"]:
					var o: int = rules.owner_of(u)
					if o >= 0 and o != p.pid and rules.at_war(p.pid, o) and not out.has(u):
						out.append(u)
			return out.slice(0, 5)
	return [null]


# ================================================================== holdings
## Send new people where buildings stand idle and there is most room, away from any enemy.
static func priority(c: Dictionary) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var names: Array = s.owned(p.pid).map(func(r): return String(r["name"]))
	names.sort()
	var best := ""
	var top := 0
	for name in names:
		var v := 0
		for tid in s.regions[name]["terr"]:
			if s.occ.has(tid) or s.restless.has(tid) or c["threat"].has(tid) or rules.ppl.besieged(tid):
				continue
			var room: int = maxi(0, rules.ppl.capacity(tid) - rules.ppl.count(tid))
			var idle := 0
			for y in rules.ppl.staffing(tid):
				idle += y["housing"] - y["staff"]
			v += room + 2 * mini(idle, room)
		if v > top:
			top = v
			best = name
	if best != "" and best != p.priority:
		rules.order(p, "priority", {"region": best})



## Kingdoms to pay or annex.
static func holdings(c: Dictionary) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var paid := false
	for k in s.minors.duplicate():
		if rules.king.why_annex(p, k) == "":
			if p.gold >= rules.king.annex_cost(k):
				rules.order(p, "annex", {"kingdom": k})
		elif not paid and s.get_rel(p.pid, k) < int(Content.table("KINGDOMS")["annex_at"]) and rules.king.why_arrears(p, k) == "":
			# a city is worth 2 points: one that already leans our way is worth courting from anywhere
			var courting: bool = rules.king.is_city(k) and p.gold >= float(c["w"]["court_city_gold"]) \
					and (rules.king.patron(k) == p.pid or s.get_rel(p.pid, k) >= int(Content.table("KINGDOMS")["patron_at"]) - 1)
			if courting or ((p.focus in ["trade", "explore"] or rep_value(c, 1) > 4.0) and p.gold > 12.0 and borders(rules, p, k)):
				paid = rules.order(p, "arrears", {"kingdom": k})


## Does any of p's land touch this holder's (a nation or a kingdom)?
static func borders(rules, p: PlayerState, other: Variant) -> bool:
	for tid in rules.territories_of(p.pid):
		for u in rules.s.T[tid]["adj"]:
			var h: Variant = rules.ter.holder(u)
			if typeof(h) == typeof(other) and h == other:
				return true
	return false


# ================================================================== choices
## Decisions the rules put to a computer outside its turn. Also asked during setup.
static func decide(rules, p: PlayerState, kind: String, choices: Array, ctx: Dictionary) -> Variant:
	var shop = load("res://ai/shop.gd")
	match kind:
		"supply":
			return supply(rules, p, choices, ctx)
		"dispatch":
			return shop.dispatch(rules, p, choices)
		"market":
			return shop.ware(rules, p, choices)
		"card":
			return shop.target(rules, p, choices, str(ctx.get("then", "")))
		"plans":
			return plan_pick(rules, p, choices, ctx)
	return choices[0]


# ================================================================== running costs
## A shortage: the sinks to supply, those worth most for each scarce good they take first. The stores skip what
## they can no longer pay; what is worth nothing this round is left out.
static func supply(rules, p: PlayerState, options: Array, ctx: Dictionary) -> Array:
	var c := context(rules, p)
	var short: Dictionary = ctx.get("short", {})
	var ranked: Array = []
	for x in options:
		var v := supply_value(c, x)
		if v <= 0.0:
			continue
		var scarce := 0
		for k in x["need"]:
			if short.has(k):
				scarce += int(x["need"][k])
		ranked.append([v / maxi(1, scarce), x["key"]])
	ranked.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	return ranked.map(func(r): return r[1])


## What one round of running this sink is worth.
static func supply_value(c: Dictionary, x: Dictionary) -> float:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	var war: float = float(w["supply_war"]) if not c["wars"].is_empty() or not c["threat"].is_empty() else 1.0
	match x["kind"]:
		"rail":
			return (float(w["road"]) + units_of(c) * float(w["supply_rail"])) * war
		"dev":
			var tid: String = x["tid"]
			var e: Dictionary = rules.dev.data(x["name"]).get("effect", {})
			var out: Dictionary = e.get("out", {}).duplicate()
			var routes: int = rules.active_routes(p).size()
			for k in e.get("per_route", {}):
				out[k] = out.get(k, 0) + int(e["per_route"][k]) * routes
			for y in rules.ppl.staffing(tid):
				if y["id"] == x["name"]:
					for k in out:
						out[k] = rules.ppl.share(tid, int(out[k]), y["housing"], y["staff"])
			var v := Needs.yearly(c, out)
			# what it does besides its output
			if e.keys().any(func(k): return k != "out" and k != "per_route"):
				v += float(w["development"])
			return v
	var power := 0.0
	var fleet: bool = x["kind"] == "fleet"
	var id := int(String(x["key"]).get_slice("|", 1))
	for a in (c["s"].fleets if fleet else c["s"].armies):
		if a["id"] != id:
			continue
		for u in a["ships" if fleet else "units"]:
			var d: Dictionary = rules.war.unit(u["t"])
			if not rules.war.running(u["t"]).is_empty():
				power += maxf(1.0, maxf(float(d.get("power", 0)), float(d.get("guns", 0))))
	return power * float(w["supply_power"]) * war
