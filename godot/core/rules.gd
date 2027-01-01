## The conductor (rulebook v4): setup, resources, cards and legal plays, the order log, the resolve steps and
## Upkeep. Each system lives in core/v4 and is reached through the variables below; see context/docs/v4_build.md.
## No Node, no rendering: runs headless.
class_name Rules
extends RefCounted

const Names := preload("res://ui/names.gd")
const Industry := preload("res://core/v65/industry.gd")
const PoliticalWorld := preload("res://core/v65/political_world.gd")
const Survey := preload("res://core/v65/survey.gd")
const Engine66 := preload("res://core/v66/engine.gd")
## V4 modules V6.6 goes without
const V66_WITHOUT := ["iss", "est", "morale", "titles", "score", "disp", "settle", "spy"]
const GOODS := ["Grain", "Materiel", "Luxuries", "Fuel"]
const RITE := "Rite: "            # an allied circle's card: "C:Rite: <circle>"
const MODULES := {"dev": "developments", "iss": "issues", "disp": "dispatch", "score": "score", "est": "estates",
	"dip": "diplomacy", "spy": "spies", "trade": "trade", "war": "war", "con": "contest", "won": "wonders",
	"veil": "veil", "king": "kingdoms", "settle": "settle", "ppl": "people",
	"morale": "morale", "titles": "titles"}
const CHOICE_MODULE := {"general": "war", "reward": "est", "dispatch": "disp", "market": "disp", "card": "disp"}
const NO_ENERGY := "Not enough Energy."
const X_CARD := -3                 # an X card's cost before X is chosen (FMCard shows "X")
const WAR_ORDERS := ["march", "hold", "entrench", "raze", "sail", "mission", "embark", "burn", "claim"]
## The resolve step of each order kind; anything else is Home (1).
const STEP_OF := {"march": 5, "hold": 5, "entrench": 5, "raze": 5, "sail": 5, "mission": 5, "embark": 5, "burn": 5, "claim": 5,
	"annex": 4, "arrears": 4}

var s: GameState
var q: Dictionary                # RULES with V4 over it; a game may override settings (setup "rules")
var tm: Territories
var ter: Terrain
var dev
var iss
var disp
var score
var est
var dip
var spy
var trade
var war
var con
var won
var veil
var king
var settle
var ppl
var morale
var titles
var v66                          # the V6.6 facade (core/v66/engine.gd); null in other editions
var cpu_decider: Callable        # (rules, p, kind, options, ctx) -> chosen option (or null)
var planning := false            # true on a planner's snapshot: orders are logged, not yet resolved
var replaying := false
var plan_log: Array = []
var _drawn: Array = []           # cards drawn by the order being logged
var dealt: Array = []            # V6.6: the cards a replayed order drew the first time, to be drawn again
var lost_deal := false           # V6.6: a replayed order could not be done, or not with those cards


func _init(state: GameState) -> void:
	s = state
	Content.load_all()
	q = Content.table("RULES").duplicate(true)
	q.merge(Content.table("V4").duplicate(true), true)
	q["edition"] = GameEdition.UNNAMED
	tm = Territories.new(state, self)
	ter = Terrain.new(state, self)
	for key in MODULES:
		set(key, _load_module(MODULES[key]))


## A system from core/v4, or null while its file is missing or broken.
func _load_module(file: String):
	var path := "res://core/v4/%s.gd" % file
	if not ResourceLoader.exists(path):
		return null
	var script = load(path)
	return script.new(s, self) if script != null and script.can_instantiate() else null


## Call once q["edition"] is set: V6.6 brings its own facade and goes without several V4 modules.
func use_edition() -> void:
	if v66 != null or q.get("edition", GameEdition.UNNAMED) != GameEdition.V66:
		return
	for key: String in V66_WITHOUT:
		if get(key) != null:
			get(key).rules = null
		set(key, null)
	v66 = Engine66.new(s, self)


## Break the rules <-> module reference cycles so a throwaway clone is freed.
func dispose() -> void:
	for key in MODULES:
		if get(key) != null:
			get(key).rules = null
		set(key, null)
	if v66 != null:
		v66.dispose()
		v66 = null
	tm.rules = null
	ter.rules = null
	tm = null
	ter = null


func has_v65_rules() -> bool:
	return q.get("edition", GameEdition.UNNAMED) == GameEdition.V65


func has_v66_rules() -> bool:
	return v66 != null


# ================================================================== setup
func setup(civs_override: Array = [], foci_override: Array = [], human_seats: Array = []) -> void:
	use_edition()
	_setup_world()
	if s.secret_seed != s.world_seed:        # online: nations and plans are dealt from the host's secret
		s.rng.seed = hash([s.secret_seed, "setup"])
	_setup_players(civs_override, foci_override, human_seats)
	if v66 != null:
		_setup66()
		return
	_setup_homes()
	init_hexes()
	ter.assign_land()
	if king != null:
		king.place_cities()  # they give their own land, and roads join their places
	if has_v65_rules():
		PoliticalWorld.apply(s, q.get("political_world", "mixed"))
	ter.build_roads()        # they join the places, so the land comes first
	if s.rounds <= 0:
		s.rounds = 8 if has_v65_rules() else int(q["max_round"])
	s.veil = -1.0
	for key in ["won", "king", "veil", "dev", "ppl", "morale", "est"]:
		var m = get(key)
		if m != null and m.has_method("setup"):
			m.setup()
	if king != null:
		king.furnish_cities()
	for p in s.players:
		_setup_start(p)
	if score != null:
		score.refresh()


## The land, then §16's opening. V4's cities, roads, circles and wonders are not laid: the opening places V6.6's.
func _setup66() -> void:
	for p in s.players:
		p.capital = "P%d Capital" % p.pid
	init_hexes()
	ter.assign_land()
	if s.rounds <= 0:
		s.rounds = 8
	s.veil = -1.0
	v66.setup()
	if king != null:
		king.setup()          # war with an independent people needs their record


## Regions get their land kind (it flavours terrain generation), territories, terrain and empty card slots.
func _setup_world() -> void:
	var rtypes: Dictionary = Content.table("RTYPES")
	var wild_extra: Array = Content.table("WILD_EXTRA")
	var minors := {}
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["kind"] == "capital":
			r["rtype"] = "Residenz"
		elif r["kind"] == "wild":
			r["rtype"] = s.pick(rtypes[r["feat"]] + wild_extra)
		else:
			r["rtype"] = s.pick(rtypes[r["feat"]])
		r.merge({"city": "", "charter": ""}, true)
		if r["kind"] in ["kingdom", "militarist"] and r["npc"] != "":
			minors[r["npc"]] = true
	s.minors = minors.keys()
	s.minors.sort()
	tm.init_territories()
	ter.init_terrain()


func _setup_players(civs_override: Array, foci_override: Array, human_seats: Array) -> void:
	var nations: Array = Content.table("NATIONS").keys()
	nations.sort()
	if v66 != null:          # V6.6 deals its test nations (§16) when there are enough for the table
		var profiles: Array = Data66.table("nations").get("order", [])
		if profiles.size() >= s.seats:
			nations = profiles
	var civs: Array = civs_override.duplicate() if not civs_override.is_empty() else s.sample(nations, s.seats)
	var foci: Array = foci_override.duplicate()
	if foci.is_empty():
		for i in 3:
			foci.append_array(Content.table("FOCI"))
		s.shuffle(foci)
	for i in s.seats:
		var p := PlayerState.new(i, civs[i], foci[i])
		p.is_cpu = not human_seats.has(i)
		p.color = GameState.NATION_COLORS[i % GameState.NATION_COLORS.size()]
		p.gold = float(q["start_gold"])
		p.reputation = int(q["start_reputation"])
		for g in GOODS:
			p.stock[g] = float(q["start_goods"])
		s.players.append(p)


## The capital region and one neighbour each; other unclaimed lordships are wild land.
func _setup_homes() -> void:
	for p in s.players:
		var seat := "P%d" % p.pid
		p.capital = seat + " Capital"
		var cap: Dictionary = s.regions[p.capital]
		cap["owner"] = p.pid
		var near: Array = Array(cap["adj"]).filter(func(n): return s.regions[n]["owner"] == -1 and s.regions[n]["kind"] in ["lordship", "wild"])
		near.sort_custom(func(a, b): return [s.regions[a]["prov"] != seat, a] < [s.regions[b]["prov"] != seat, b])
		if not near.is_empty():
			s.regions[near[0]]["owner"] = p.pid
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["kind"] == "lordship" and r["owner"] == -1:
			r["kind"] = "wild"
			r["npc"] = ""


## Deck, starting army and one round of base Works.
func _setup_start(p: PlayerState) -> void:
	if not has_v65_rules():
		for r in s.owned(p.pid):
			p.deck.append("R:" + String(r["name"]))
	p.deck.append_array(q["basic_cards"])
	if has_v65_rules():
		for c in q["order_focus_cards"].get(p.focus, q["order_focus_cards"]["build"]):
			p.deck.append("C:" + String(c))
	else:
		for c in q["national_cards"].get(p.focus, []):
			p.deck.append("C:" + String(c))
	_shuffle_cards(p.deck, p, "deck")
	var home := capital_territory(p)
	if war != null and home != "":
		for t in q["start_army"]:
			war.add_unit(p.pid, home, t)
	gain(p, "works", int(income(p).get("works", 0)))


# ================================================================== who holds what
## The nation owning a territory, or -1 (wild or an old kingdom's).
func owner_of(tid: String) -> int:
	if not s.T.has(tid):
		return -1
	var o = s.regions.get(s.T[tid]["h"], {}).get("owner")
	return int(o) if o != null else -1


## A territory's holder in words.
func holder_name(tid: String) -> String:
	var h = ter.holder(tid)
	if h == null:
		return "Wild land"
	return s.players[h].civ if h is int else Names.kingdom(h)


func territories_of(pid: int) -> Array:
	var out: Array = []
	for r in s.owned(pid):
		out.append_array(r["terr"].keys())
	return out


## The territory of p's capital, or any of p's once the capital is lost or cut off ("" with no land).
func capital_territory(p: PlayerState) -> String:
	var cap: Dictionary = s.regions.get(p.capital, {})
	var terr: Array = cap["terr"].keys() if cap.get("owner", -1) == p.pid and not cap.get("gone", false) else []
	if terr.is_empty():
		terr = territories_of(p.pid)
	terr.sort()
	for tid in terr:
		if s.TTYPE.get(tid, "") == "Capital" and not s.occ.has(tid) and not ppl.besieged(tid):
			return tid
	for tid in terr:
		if not s.occ.has(tid) and not ppl.besieged(tid):
			return tid
	return ""


## Owned territories with rail.
func rail_count(pid: int) -> int:
	var seen := {}
	if s.mhex != null:
		for i in s.rail:
			var tid: String = s.mhex.tid[i]
			if tid != "" and owner_of(tid) == pid:
				seen[tid] = true
	return seen.size()


func _war_key(a: int, b) -> String:
	if b is String:
		return "%d|%s" % [a, b]
	return "%d|%d" % [mini(a, int(b)), maxi(a, int(b))]


## Is nation a at war with b (a nation or an old kingdom's name)?
func at_war(a: int, b) -> bool:
	return s.wars.has(_war_key(a, b))


## Everyone p is at war with: nation ids and kingdom names.
func wars_of(pid: int) -> Array:
	var out: Array = []
	for p in s.players:
		if p.pid != pid and at_war(pid, p.pid):
			out.append(p.pid)
	for m in s.minors:
		if at_war(pid, m):
			out.append(m)
	return out


func active_routes(p: PlayerState) -> Array:
	return trade.active(p) if trade != null else []


# ================================================================== resources and events
func _have(p: PlayerState, key: String) -> float:
	match key:
		"gold":
			return p.gold
		"works":
			return p.works
		"energy":
			return p.energy
		"reputation":
			return p.reputation
	return p.stock.get(key, 0.0)


## Every resource change goes through here: never below zero, Reputation at most 10.
func gain(p: PlayerState, key: String, n) -> void:
	match key:
		"gold":
			p.gold = maxf(0.0, p.gold + n)
		"works":
			p.works = maxf(0.0, p.works + n)
			if n > 0:
				ppl.tally("works_made", n)
		"energy":
			if not has_v65_rules():
				p.energy = maxi(0, p.energy + int(n))
		"reputation":
			p.reputation = clampi(p.reputation + int(n), 0, int(q["reputation_max"]))
		_:
			p.stock[key] = maxf(0.0, p.stock.get(key, 0.0) + n)


func can_pay(p: PlayerState, cost: Dictionary) -> bool:
	if cost.get("energy", 0) > 0 and why_no_energy(p, int(cost["energy"])) != "":
		return false
	return cost.keys().all(func(k): return _have(p, k) >= cost[k])


func pay(p: PlayerState, cost: Dictionary) -> bool:
	if not can_pay(p, cost):
		return false
	for k in cost:
		if cost[k] > 0:
			if k == "energy":
				p.energy_spent += int(cost[k])
			gain(p, k, -cost[k])
			event("paid", p.pid, {"key": k, "n": int(cost[k])})
	return true


## Tell the systems that listen (estate likes and objectives, Reputation) what happened to nation pid.
func event(kind: String, pid: int, data: Dictionary = {}) -> void:
	if pid < 0:
		return
	for m in [est, dip, morale, titles]:
		if m != null and m.has_method("on_event"):
			m.on_event(kind, pid, data)
	# V6.6's estates hear what only the V4 modules see happen (battles won). Hunger and kept treaties are reported
	# by the V6.6 parts themselves.
	if v66 != null and v66.est != null and not kind in ["hunger", "treaty_kept"]:
		v66.est.event(pid, kind, data)


## The sum of effect `key` over p's laws.
func law(p: PlayerState, key: String) -> int:
	var n := 0
	for name in p.policies:
		var v = Content.table("CARDS4").get(name, {}).get("effect", {}).get(key, 0)
		n += int(v)
	return n


# ================================================================== restless land and rebellion
## What p's Devoted and Rebellious estates add to `key`; a positive "_off" is a discount.
func estate_effect(p: PlayerState, key: String) -> int:
	return est.effect(p, key) if est != null else 0


func make_restless(tid: String) -> void:
	if s.restless.has(tid):
		return
	s.restless[tid] = true
	event("turned_restless", owner_of(tid), {"tid": tid})


## A rebel territory goes to the first old kingdom bordering it, else it turns wild.
func rebel(tid: String) -> void:
	var old := owner_of(tid)
	if old < 0:
		return
	s.stats["rebelled|" + tid] = s.turn
	var npc := ""
	var near: Array = s.T[tid]["adj"].keys()
	near.sort()
	for u in near:
		var h = ter.holder(u)
		if h is String and not king.is_city(h):        # a city-state never grows
			npc = h
			break
	var p: PlayerState = s.players[old]
	if iss != null:
		var card := "I:Disorder@" + tid
		while p.all_cards().has(card):
			iss.drop(p, card)
	tm.release(tid, npc)
	event("territory_lost", old, {"tid": tid, "how": "rebel"})
	s.emit("rebel", {"pid": old, "text": "%s rebels against %s" % [Names.territory(s, tid), p.civ]})


# ================================================================== deck
func _shuffle_cards(cards: Array, p: PlayerState, why: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, p.pid, why, cards.size()])
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = cards[i]
		cards[i] = cards[j]
		cards[j] = t


## Draw k cards, shuffling the discards in when the deck runs out, at most draw_max a round. While orders replay,
## the planner's draws have already been moved to the hand.
func draw(p: PlayerState, k: int) -> void:
	if replaying:
		return
	for i in k:
		if p.drawn >= int(q["draw_max"]):
			return
		if p.deck.is_empty():
			if p.discard.is_empty():
				return
			p.deck = p.discard.duplicate()
			p.discard.clear()
			_shuffle_cards(p.deck, p, "reshuffle")
		var c: String = p.deck.pop_back()
		p.hand.append(c)
		_drawn.append(c)
		_on_draw(p, c)


## A card counts toward the round's draws; some Issues cost Energy as they arrive.
func _on_draw(p: PlayerState, c: String) -> void:
	p.drawn += 1
	if c.begins_with("I:") and iss != null:
		p.energy = maxi(0, p.energy - int(iss.info(c).get("on_draw", {}).get("energy", 0)))


## Take one copy of a card out of the game.
func remove_card(p: PlayerState, card: String) -> void:
	for pile in [p.deck, p.discard, p.hand, p.completed_orders]:
		var i: int = pile.find(card)
		if i >= 0:
			pile.remove_at(i)
			break
	if not p.all_cards().has(card):
		p.upgrades.erase(card)


## The upgrades a card can take: a card that costs 0 never draws.
func upgrades_for(card: String) -> Array:
	# a land's card takes Draw and nothing else
	if card.begins_with("R:"):
		return ["draw"]
	var d: Dictionary = Content.table("CARDS4").get(card.substr(2), {})
	var out: Array = []
	var energy := int(d.get("energy", 0))
	if energy > 0:
		out.append("draw")
		var draws: bool = d["effect"].has("draw") or d["effect"].has("cycle")
		if not d.get("x", false) and not (draws and energy <= 1):
			out.append("cheaper")
	if d.has("plus"):
		out.append("plus")
	return out


## The round's budget: the base, a fourth Energy an estate has granted, and relics.
func energy_max(p: PlayerState) -> int:
	if has_v65_rules():
		return 0
	var n := int(q["energy"])
	if p.estate_log.values().any(func(e): return e.get("fourth", false)):
		n += 1
	if won != null:
		n += won.effect(p.pid, "energy")
		var every: int = won.effect(p.pid, "energy_every")
		if every > 0 and s.turn % every == 0:
			n += 1
	return n


## Why n Energy can't be spent now, or "".
func why_no_energy(p: PlayerState, n: int) -> String:
	if p.energy < n:
		return NO_ENERGY
	if n > 0 and p.energy_spent + n > int(q["energy_max_spent"]):
		return "No more than %d Energy can be spent in a round." % int(q["energy_max_spent"])
	return ""


func spend_energy(p: PlayerState, n: int) -> void:
	p.energy -= n
	p.energy_spent += n


## The start of a round: refill Energy, with what was kept or owed, and draw up to five.
func start_turn(p: PlayerState) -> void:
	if s.owned(p.pid).is_empty():
		return
	if v66 != null:
		v66.start_turn(p)
		return
	p.energy_spent = 0
	p.drawn = 0
	p.cards_played = 0
	p.energy = 0 if has_v65_rules() else maxi(0, energy_max(p) + p.stored + p.energy_next)
	p.stored = 0
	p.energy_next = 0
	p.held = p.hand.duplicate()
	_general_strike(p)
	var n := int(q["hand"])
	if won != null and not has_v65_rules():
		n += won.effect(p.pid, "draw")       # wonders and relics
	draw(p, maxi(0, n - p.hand.size()))


## Widespread unrest brings a General Strike, one at a time.
func _general_strike(p: PlayerState) -> void:
	if iss == null or p.all_cards().any(func(c): return c.begins_with("I:General Strike")):
		return
	if territories_of(p.pid).filter(func(t): return s.restless.has(t)).size() >= int(q["strike_restless"]):
		iss.add(p, "General Strike")


## Discard the hand and keep what Energy may be kept. Issues stay, as do cards whose order failed and a card a
## Botanic Archive holds.
func end_turn(p: PlayerState) -> void:
	var keep: Array[String] = []
	var all: bool = not has_v65_rules() and won != null and won.effect(p.pid, "retain_hand") > 0
	for c in p.hand:
		var held: bool = all or c.begins_with("I:") or p.keep_cards.has(c)
		if not held and c.begins_with("R:") and dev != null:
			var r: Dictionary = s.regions.get(c.substr(2), {})
			held = not r.is_empty() and dev.total(r, "retain") > 0
		if held:
			keep.append(c)
		elif fleeting(c):
			remove_card_gone(p, c)
		else:
			discard_card(p, c)
	p.keep_cards.clear()
	p.discard.append_array(p.completed_orders)
	p.completed_orders.clear()
	p.hand = keep
	var carry: bool = won != null and won.effect(p.pid, "energy_keep") > 0
	p.stored = maxi(0, p.energy if carry else mini(p.energy, int(p.boons.get("store", 0))))
	if p.boons.has("austerity") and not p.boons.has("mustered"):
		p.energy_next += 1
	for key in ["store", "austerity", "mustered", "emergency_muster"]:
		p.boons.erase(key)


static func fleeting(card: String) -> bool:
	return card.begins_with("C:") and Content.table("CARDS4").get(card.substr(2), {}).get("fleeting", false)


## A Fleeting card that didn't wait: out of the game (the caller takes it from the hand), and its upgrade with it.
func remove_card_gone(p: PlayerState, card: String) -> void:
	if not p.deck.has(card) and not p.discard.has(card) and p.hand.count(card) <= 1:
		p.upgrades.erase(card)


## Put a card that wasn't played in the discards (the caller takes it from the hand); some pay as they go.
func discard_card(p: PlayerState, card: String) -> void:
	if card.begins_with("C:"):
		var e := card_effect(p, card.substr(2))
		if has_v65_rules():
			p.completed_orders.append(card)
			return
		var pays: Dictionary = e.get("when_discarded", {})
		for k in pays:
			gain(p, k, pays[k])
	p.discard.append(card)


## A court card's effect, its (+) version once upgraded.
func card_effect(p: PlayerState, name: String) -> Dictionary:
	var d: Dictionary = Content.table("CARDS4").get(name, {})
	if p.upgrades.get("C:" + name, "") == "plus" and d.has("plus"):
		return d["plus"]["effect"]
	return d.get("effect", {})


## The one source of a region card's price in Energy; "" = its cheapest action.
func region_cost(p: PlayerState, r: Dictionary, action: String = "") -> int:
	var prices: Dictionary = q["region_energy"]
	var cost := int(prices.get(action, prices.values().min()))
	var draws: bool = p.upgrades.get("R:" + String(r.get("name", "")), "") == "draw"
	if not r.is_empty():
		if r["terr"].keys().any(func(t): return s.restless.has(t)):
			cost += int(q["restless_energy"])
			if dev != null:
				cost -= dev.total(r, "cheaper")
		if dev != null:
			draws = draws or dev.total(r, "draw") > 0 or (action in ["", "levy"] and dev.total(r, "levy_draw") > 0)
	return _discounted(p, "R:" + String(r.get("name", "")), cost, draws)


## Upgrades and laws take from a card's cost; one that draws never comes to nothing.
func _discounted(p: PlayerState, card: String, cost: int, draws: bool) -> int:
	if p.upgrades.get(card, "") == "cheaper":
		cost -= 1
	if p.held.has(card):
		cost -= law(p, "held_off")
	return maxi(1 if draws else 0, cost)


## Energy to play this card for this action. `arg` sets the X of an X card ({"x": n}), pays in goods
## ({"pay": "goods"}) or names a second action ({"then": {...}}).
func card_cost(p: PlayerState, card: String, action: String, arg: Dictionary = {}) -> int:
	if has_v65_rules():
		return 0
	if action == "resolve":
		return iss.price(p, card)["energy"] if iss != null else 1
	if card.begins_with("I:"):
		return iss.price(p, card)["energy"] if iss != null else 1
	if card.begins_with("R:"):
		var r: Dictionary = s.regions.get(card.substr(2), {})
		var cost := region_cost(p, r, action)
		var then: String = arg.get("then", {}).get("action", "")
		if then != "" and dev != null and not r.is_empty() and dev.total(r, "two_actions") > 0:
			cost = maxi(cost, region_cost(p, r, then))
		return cost
	var d: Dictionary = Content.table("CARDS4").get(card.substr(2), {})
	if d.get("unplayable", false):
		return 0
	var cost := int(d.get("energy", 1))
	if d.get("x", false):
		if int(arg.get("x", 0)) < 1:
			return X_CARD
		cost = int(arg["x"])
	elif arg.get("pay", "") == "goods" and d.has("or"):
		cost = int(d["or"]["energy"])
	var e := card_effect(p, card.substr(2))
	return _discounted(p, card, cost, e.has("draw") or e.has("cycle") or p.upgrades.get(card, "") == "draw")


## What a pending Expand or voyage from r gets from riders and cards.
func expand_bonus(p: PlayerState, r: Dictionary) -> Dictionary:
	var each := estate_effect(p, "expand_off")
	if dev != null:
		each += dev.total(r, "expand_off")
	return {"each_off": each, "works_off": int(p.boons.get("expand_off", 0)), "tids_more": int(p.boons.get("expand_more", 0))}


## {"cost": energy, "price": {resource: n}, "why": "" or why it can't be played, "project": true when the price can
## only be paid as a project}. play() and legal_plays() agree because both ask this.
func check_play(p: PlayerState, card: String, action: String, arg: Dictionary = {}) -> Dictionary:
	var out := {"cost": card_cost(p, card, action, arg), "price": {}, "why": "", "project": false}
	if not p.hand.has(card):
		out["why"] = "Not in your hand."
		return out
	if action == "resolve":
		if iss == null or not card.begins_with("I:"):
			out["why"] = "Nothing to resolve."
		else:
			out["price"] = iss.price(p, card)["cost"]
	elif card.begins_with("R:") and action != "card" and not has_v65_rules():
		_check_region(p, card.substr(2), action, arg, out)
	elif card.begins_with("C:") and action == "card":
		_check_court(p, card.substr(2), arg, out)
	else:
		out["why"] = "That card can't be used that way."
	# bills: who pays what, where a territory may have to pay for itself
	var bills: Array = out.get("bills", [["", out["price"]]])
	out.erase("bills")
	if out["why"] == "":
		var limit: int = won.effect(p.pid, "card_limit") if won != null else 0
		if out["cost"] == X_CARD:
			out["why"] = "Choose how much Energy to spend."
		elif limit > 0 and p.cards_played >= limit:
			out["why"] = "You may play only %d cards a round." % limit
		elif why_no_energy(p, out["cost"]) != "":
			out["why"] = why_no_energy(p, out["cost"])
		elif not out["project"] and not bills.all(func(b): return ppl.can_pay_at(p, b[0], b[1])):
			out["why"] = "You can't pay: " + _spell(out["price"]) + "."
	return out


## A price for work in tid: paid now, or a project when the Works are short. {"why", "project"}
func _price_or_project(p: PlayerState, tid: String, price: Dictionary) -> Dictionary:
	if ppl.can_pay_at(p, tid, price):
		return {"why": "", "project": false}
	if int(price.get("works", 0)) > ppl.labour(p, tid):
		var why: String = ppl.may_start(p, tid, price)
		return {"why": why, "project": why == ""}
	return {"why": "You can't pay: " + _spell(price) + ".", "project": false}


static func _spell(cost: Dictionary) -> String:
	var parts: Array = []
	for k in cost:
		parts.append("%d %s" % [int(cost[k]), k.capitalize()])
	return ", ".join(parts)


## One of the region actions, as the region card does it or as a card does it: `bonus` is what the card changes.
func _check_region(p: PlayerState, name: String, action: String, arg: Dictionary, out: Dictionary, bonus: Dictionary = {}) -> void:
	var r: Dictionary = s.regions.get(name, {})
	if r.is_empty() or r.get("gone", false) or r["owner"] != p.pid:
		out["why"] = "You no longer hold this region."
		return
	match action:
		"levy":
			pass
		"muster":
			_check_muster(p, r, arg, out, int(bonus.get("most", 0)), bonus)
		"expand":
			var more := _expand_with(p, r, bonus)
			var tids: Array = arg.get("tids", [])
			if settle == null:
				out["why"] = "No free land borders this region."
			else:
				out["why"] = settle.why_not(p, r, tids, more)
				if out["why"] == "":
					var total := 0
					for n in settle.costs(tids, more):
						total += n
					out["price"] = {"works": total}
		"voyage":
			out["price"] = q["voyage"].duplicate()
			if p.boons.has("voyage_free_gold") or bonus.get("no_gold", false):
				out["price"].erase("gold")
			if settle == null or not settle.headings(p, r).has(arg.get("heading", "")):
				out["why"] = "A voyage needs a Harbour and open sea that way."
		"develop":
			_check_develop(p, r, arg, bonus, out)
		"caravan":
			var dest: Dictionary = arg.get("dest", {})
			if trade == null:
				out["why"] = "No caravans yet."
			else:
				out["why"] = trade.check(p, r, dest)
				out["price"] = Content.table("ROUTES")["merchantman" if dest.get("sea", false) else "caravan"].duplicate()
		_:
			out["why"] = "That card can't be used that way."


## What a card adds to the expand bonus. "militia": they come with the land.
func _expand_with(p: PlayerState, r: Dictionary, bonus: Dictionary) -> Dictionary:
	var out := expand_bonus(p, r)
	if bonus.is_empty() or settle == null:
		return out
	out["works_off"] += int(bonus.get("works_off", 0))
	out["tids_more"] = 1 - int(Content.table("EXPAND")["max_tids"])     # a card takes one territory
	if bonus.has("militia"):
		out["militia"] = int(bonus["militia"])
	return out


## Develop on r: {"what": "plans" | "fort" | "rail", "tid" for a Fort}.
func _check_develop(p: PlayerState, r: Dictionary, arg: Dictionary, bonus: Dictionary, out: Dictionary) -> void:
	if dev == null or r.is_empty():
		out["why"] = "Choose a region."
		return
	var tid: String = arg.get("tid", "")
	var c: Dictionary = dev.check(p, r, arg.get("what", ""), tid, bonus)
	out["price"] = c["price"]
	out["why"] = c["why"]
	out["project"] = c["project"]
	out["bills"] = [[tid if arg.get("what", "") == "fort" else "", {}]]


## Muster: {"units": [names], "tid", "army"}; army: -1 a new one, an id to join, none = whichever is at hand. Every unit is paid for and takes one place, ships too.
func _check_muster(p: PlayerState, r: Dictionary, arg: Dictionary, out: Dictionary, most := 0, bonus: Dictionary = {}) -> void:
	if war == null:
		_check_muster_as(p, r, arg, out, most)
		return
	var had: Dictionary = war.terms       # a popup may be drawing under these
	war.terms = bonus
	_check_muster_as(p, r, arg, out, most)
	war.terms = had


func _check_muster_as(p: PlayerState, r: Dictionary, arg: Dictionary, out: Dictionary, most := 0) -> void:
	if war == null:
		out["why"] = "No units to raise."
		return
	var units: Array = arg.get("units", [])
	if units.is_empty():
		out["why"] = "Choose a unit."
		return
	var cap: int = most if most > 0 else ppl.muster_cap(p, r)
	if units.size() > cap:
		out["why"] = "This region can raise %d unit%s at a time." % [cap, "" if cap == 1 else "s"]
		return
	# a besieged territory pays for its own men
	var bills := {}
	var into := int(arg.get("army", 0))
	var sites := {}
	for i in units.size():
		var t: String = units[i]
		if not war.roster(p, war.unit(t).get("sea", false)).has(t):
			out["why"] = "Your nation can't raise that now."
			return
		if i == 0:
			for u in units:
				var lacks: String = war.why_not_raise(p, r, u)
				if lacks != "":
					out["why"] = lacks
					return
			sites = war.muster_sites(p, r, units, arg.get("tid", ""), into)
			if sites["why"] != "":
				out["why"] = sites["why"]
				return
		var tid: String = sites["at"][i]
		var cost: Dictionary = war.muster_cost(r, t, tid)
		var at: String = tid if ppl.besieged(tid) else ""
		var bill: Dictionary = bills.get(at, {})
		for k in cost:
			out["price"][k] = out["price"].get(k, 0) + cost[k]
			bill[k] = bill.get(k, 0) + cost[k]
		bills[at] = bill
	out["bills"] = bills.keys().map(func(at): return [at, bills[at]])
	if out["bills"].all(func(b): return ppl.can_pay_at(p, b[0], b[1])) and not war.can_muster(p, r, units, arg.get("tid", ""), into, most):
		out["why"] = "No room here for that many."


func _rival(p: PlayerState, arg: Dictionary) -> bool:
	var v = arg.get("pid")
	return v != null and int(v) != p.pid and int(v) >= 0 and int(v) < s.seats


func _check_court(p: PlayerState, name: String, arg: Dictionary, out: Dictionary) -> void:
	if name.begins_with(RITE):
		if veil == null or not veil.can_use_magic(p) or s.veil < veil.rite_veil(arg.get("over", false)):
			out["why"] = "The Veil will not answer."
		return
	if not Content.table("CARDS4").has(name) or bool(Content.table("CARDS4")[name].get("v65_only", false)) != has_v65_rules():
		out["why"] = "That card has no effect now."
		return
	var e := card_effect(p, name)
	var d: Dictionary = Content.table("CARDS4")[name]
	out["price"] = e.get("cost", {}).duplicate()
	if arg.get("pay", "") == "goods" and d.has("or"):
		out["price"] = d["or"]["cost"].duplicate()
	if d.get("unplayable", false):
		out["why"] = "It pays when discarded; it can't be played."
	elif e.has("commission"):
		out.merge(Industry.check(self, p, e, arg.get("tid", "")), true)
	elif e.has("survey_land") and not Survey.targets(self, p).has(arg.get("tid", "")):
		out["why"] = "Choose an unsurveyed site on secure land or just beyond your border."
	elif e.has("survey_almanac"):
		out["why"] = Survey.almanac_problem(self, p)
	elif e.has("refund"):
		if not _may_discard(p, "C:" + name, [arg.get("discard", "")]):
			out["why"] = "Choose a card to discard."
	elif e.has("cycle"):
		var out_of: Array = arg.get("discards", [])
		if out_of.is_empty() or not _may_discard(p, "C:" + name, out_of):
			out["why"] = "Choose the cards to discard."
	elif e.has("act"):
		_check_act(p, e, arg, out)
	elif e.has("muster_x"):
		var r: Dictionary = s.regions.get(arg.get("region", ""), {})
		if r.is_empty() or r["owner"] != p.pid:
			out["why"] = "Choose one of your regions."
		else:
			_check_muster(p, r, arg, out, int(arg.get("x", 0)))
	elif e.has("works_x"):
		if _project_of(p, arg.get("project", [])).is_empty():
			out["why"] = "Choose one of your open projects."
	elif e.has("ally_energy"):
		if not _rival(p, arg) or dip == null or not dip.open_border(int(arg["pid"]), p.pid):
			out["why"] = "Choose a nation whose border is open to you."
	elif e.has("op") and spy == null:
		out["why"] = "Your spies are not ready."
	elif (e.has("op") or name == "Embargo") and not _rival(p, arg):
		out["why"] = "Name a rival nation."
	elif e.has("op"):
		out["why"] = spy.check(p, e["op"], arg)
	elif e.has("law") and p.policies.has(name) and name != "Embargo":
		out["why"] = "Already law."
	elif e.has("survey"):
		_check_develop(p, s.regions.get(arg.get("region", ""), {}), arg, {"extra": int(e.get("gain", {}).get("works", 0))}, out)
	elif e.has("refugees") and ppl.border_room(p).is_empty():
		out["why"] = "Nowhere on your border has room."
	elif e.has("march") and (war == null or war.army(int(arg.get("army", -1))).get("owner", -9) != p.pid):
		out["why"] = "Choose one of your armies."
	elif (e.has("units") or e.has("merc")) and (war == null or capital_territory(p) == ""):
		out["why"] = "No place to raise them."
	elif e.has("merc") and not war.roster(p, false).has(arg.get("unit", "")):
		out["why"] = "Choose a unit to hire."
	elif e.has("cure") and _cure_target(p, e["cure"], arg) == "":
		out["why"] = "You have no Issue it answers."


const ACTIONS := ["levy", "muster", "expand", "voyage", "develop", "caravan"]


## An action card: the region action (or its own twist on Levy) in the region or land `arg` names, without its card.
func _check_act(p: PlayerState, e: Dictionary, arg: Dictionary, out: Dictionary) -> void:
	match e["act"]:
		"overproduce":
			var tid: String = arg.get("tid", "")
			if not s.T.has(tid) or owner_of(tid) != p.pid:
				out["why"] = "Choose one of your territories."
			elif dev.territory_output(tid).is_empty():
				out["why"] = "That territory gives nothing now."
			return
		"monopoly":
			if _makers(p, arg.get("good", "")).is_empty():
				out["why"] = "Name a good your land makes."
			return
	var r: Dictionary = s.regions.get(arg.get("region", ""), {})
	if r.is_empty() or r.get("gone", false) or r["owner"] != p.pid:
		out["why"] = "Choose one of your regions."
		return
	match e["act"]:
		"levy":
			pass
		"muster":
			_check_region(p, r["name"], "muster", arg, out, _muster_bonus(e))
		"expand":
			_check_region(p, r["name"], "expand", arg, out, e)
		"caravan":
			_check_region(p, r["name"], "caravan", arg, out)
		"voyage":
			_check_region(p, r["name"], "voyage", arg, out, e)
		"plans":
			_check_develop(p, r, {"what": "plans"}, e, out)
		"rail":
			_check_develop(p, r, {"what": "rail"}, e, out)
		"progress":
			_check_progress(p, r, arg, out)


func _muster_bonus(e: Dictionary) -> Dictionary:
	return {"most": int(e.get("most", 0)), "works_off": int(e.get("works_off", 0)), "any": e.get("any", false)}


## Two different actions: {"region", "action", that action's args, "then": {"action", "arg"}}.
func _check_progress(p: PlayerState, r: Dictionary, arg: Dictionary, out: Dictionary) -> void:
	var first: String = arg.get("action", "")
	var then: Dictionary = arg.get("then", {})
	var second: String = then.get("action", "")
	if not first in ACTIONS or not second in ACTIONS or first == second:
		out["why"] = "Choose two different actions."
		return
	_check_region(p, r["name"], first, arg, out)
	if out["why"] != "":
		return
	var next := {"price": {}, "why": "", "project": false}
	_check_region(p, r["name"], second, then.get("arg", {}), next)
	# what the first brings in may pay for the second
	if next["why"] != "" and not next["why"].begins_with("You can't pay"):
		out["why"] = next["why"]


## p's territories that make `good` this round.
func _makers(p: PlayerState, good: String) -> Array:
	var tids: Array = territories_of(p.pid).filter(func(t): return int(dev.territory_output(t).get(good, 0)) > 0)
	tids.sort()
	return tids


## Can these be discarded from the hand while `playing` is played? Issues never.
func _may_discard(p: PlayerState, playing: String, cards: Array) -> bool:
	var left: Array = p.hand.duplicate()
	left.erase(playing)
	for c in cards:
		var card := String(c)
		if card.begins_with("I:") or not left.has(card):
			return false
		left.erase(card)
	return true


## An open project of p's by [kind, territory, what]: ids differ between a plan and its replay.
func _project_of(p: PlayerState, key: Array) -> Dictionary:
	for x in ppl.projects(p):
		if key == project_key(x) and not (x["tid"] != "" and (s.occ.has(x["tid"]) or ppl.besieged(x["tid"]))):
			return x
	return {}


static func project_key(x: Dictionary) -> Array:
	return [x["kind"], x["tid"], x["what"]]


func _cure_target(p: PlayerState, names: Array, arg: Dictionary) -> String:
	for c in p.all_cards():
		if c.begins_with("I:") and names.has(c.substr(2).split("@")[0]) and (arg.get("issue", c) == c):
			return c
	return ""


## Every way p can use the cards in hand: {card, action, arg, cost, price, ok, why, project}. Slow with Market Towns in
## hand (trade destinations): the interface asks plays_for() about the one card it shows.
func legal_plays(p: PlayerState) -> Array:
	if v66 != null:
		return []          # V6.6: e.deck.legal
	var out: Array = []
	var seen := {}
	for card in p.hand:
		if not seen.has(card):
			seen[card] = true
			out.append_array(plays_for(p, card))
	return out


## Every way p can use one card.
func plays_for(p: PlayerState, card: String) -> Array:
	var out: Array = []
	for pair in _choices(p, card):
		var c := check_play(p, card, pair[0], pair[1])
		out.append({"card": card, "action": pair[0], "arg": pair[1], "cost": c["cost"], "price": c["price"],
			"ok": c["why"] == "", "why": c["why"], "project": c["project"]})
	return out


## The [action, arg] pairs a card could be played with.
func _choices(p: PlayerState, card: String) -> Array:
	if card.begins_with("I:"):
		return [["resolve", {}]]
	if card.begins_with("R:"):
		return _region_choices(p, s.regions.get(card.substr(2), {}))
	var e := card_effect(p, card.substr(2))
	var d: Dictionary = Content.table("CARDS4").get(card.substr(2), {})
	var out: Array = []
	var others: Array = p.hand.filter(func(c): return not c.begins_with("I:") and c != card)
	if e.has("commission"):
		for tid in Industry.targets(self, p, e["commission"]):
			out.append(["card", {"tid": tid}])
	elif e.has("survey_land"):
		for tid in Survey.targets(self, p):
			out.append(["card", {"tid": tid}])
	elif e.has("refund"):
		for c in others:
			out.append(["card", {"discard": c}])
	elif e.has("cycle"):
		for c in others:
			out.append(["card", {"discards": [c]}])
	elif e.has("muster_x") and war != null:
		for r in s.owned(p.pid):
			for t in war.roster(p, false) + war.roster(p, true):
				out.append(["card", {"x": 1, "region": r["name"], "units": [t]}])
	elif e.has("works_x"):
		for x in ppl.projects(p):
			out.append(["card", {"x": 1, "project": project_key(x)}])
	elif e.has("ally_energy"):
		for x in s.players:
			if x.pid != p.pid and dip != null and dip.open_border(x.pid, p.pid):
				out.append(["card", {"pid": x.pid}])
	elif d.has("or"):
		out.append(["card", {}])
		out.append(["card", {"pay": "goods"}])
	elif e.has("op") or card == "C:Embargo":
		for x in s.players:
			if x.pid != p.pid:
				out.append(["card", {"pid": x.pid}])
	elif e.has("march"):
		for a in s.armies:
			if a["owner"] == p.pid:
				out.append(["card", {"army": a["id"]}])
	elif e.has("merc") and war != null:
		for t in war.roster(p, false):
			out.append(["card", {"unit": t}])
	elif e.has("survey"):
		for r in s.owned(p.pid):
			for pair in _develop_choices(p, r):
				out.append(["card", pair.merged({"region": r["name"]})])
	elif e.has("act"):
		for arg in _act_choices(p, e):
			out.append(["card", arg])
	return out if not out.is_empty() else [["card", {}]]


func _develop_choices(p: PlayerState, r: Dictionary) -> Array:
	var out: Array = []
	if dev == null:
		return out
	out.append({"what": "plans"})
	var tids: Array = r["terr"].keys()
	tids.sort()
	if not tids.is_empty():
		var at: Array = tids.filter(func(t): return dev.check(p, r, "fort", t)["why"] == "")
		out.append({"what": "fort", "tid": at[0] if not at.is_empty() else tids[0]})
	out.append({"what": "rail"})
	return out


## The args an action card could be played with, a sample: screens and computers build their own.
func _act_choices(p: PlayerState, e: Dictionary) -> Array:
	var out: Array = []
	if e["act"] == "overproduce":
		for t in territories_of(p.pid):
			out.append({"tid": t})
		return out
	if e["act"] == "monopoly":
		for good in Content.table("LAND")["goods"]:
			out.append({"good": good})
		return out
	var mine: Array = s.owned(p.pid).duplicate()
	mine.sort_custom(func(a, b): return a["name"] < b["name"])
	for r in mine:
		var at := {"region": r["name"]}
		match e["act"]:
			"levy":
				out.append(at)
			"plans", "rail":
				out.append(at.merged({"what": e["act"]}))
			"muster":
				if war != null:
					for t in war.roster(p, false) + war.roster(p, true):
						out.append(at.merged({"units": [t]}))
			"expand":
				for t in settle.targets(p, r):
					out.append(at.merged({"tids": [t]}))
			"voyage":
				for h in settle.headings(p, r):
					out.append(at.merged({"heading": h}))
			"caravan":
				for d in trade.destinations(p, r):
					out.append(at.merged({"dest": {"to": d["to"], "sea": d["sea"]}}))
			"progress":
				var pairs := _region_choices(p, r)
				var seen := {}
				for i in pairs.size():
					for j in pairs.size():
						var key: String = pairs[i][0] + "|" + pairs[j][0]
						if pairs[i][0] != pairs[j][0] and not seen.has(key):
							seen[key] = true
							out.append(at.merged({"action": pairs[i][0], "then": {"action": pairs[j][0], "arg": pairs[j][1]}}).merged(pairs[i][1]))
	return out


func _region_choices(p: PlayerState, r: Dictionary) -> Array:
	if r.is_empty():
		return [["levy", {}]]
	var out: Array = [["levy", {}]]
	if war != null:
		for t in war.roster(p, false) + war.roster(p, true):
			out.append(["muster", {"units": [t]}])
	if settle != null:
		var aims: Array = settle.targets(p, r)
		for t in aims:
			out.append(["expand", {"tids": [t]}])
		if aims.is_empty():
			out.append(["expand", {"tids": []}])
		for h in settle.headings(p, r):
			out.append(["voyage", {"heading": h}])
	for pair in _develop_choices(p, r):
		out.append(["develop", pair])
	if trade != null:
		for d in trade.destinations(p, r):
			out.append(["caravan", {"dest": {"to": d["to"], "sea": d["sea"]}}])
	return out


# ================================================================== playing
func _play(p: PlayerState, args: Dictionary) -> bool:
	var card: String = args.get("card", "")
	var action: String = args.get("action", "")
	var arg: Dictionary = args.get("arg", {})
	var c := check_play(p, card, action, arg)
	if c["why"] != "":
		return false
	if action == "resolve":
		if not iss.resolve(p, card):
			return false
		p.cards_played += 1
		p.held.erase(card)
		return true
	p.hand.erase(card)
	spend_energy(p, c["cost"])
	p.cards_played += 1
	if not _perform(p, card, action, arg):
		p.hand.append(card)
		spend_energy(p, -c["cost"])
		p.cards_played -= 1
		return false
	p.held.erase(card)
	_after_play(p, card, action, arg)
	return true


func _perform(p: PlayerState, card: String, action: String, arg: Dictionary) -> bool:
	if action == "card":
		return _court_card(p, card.substr(2), arg)
	var r: Dictionary = s.regions[card.substr(2)]
	match action:
		"levy":
			_levy(p, r)
			return true
		_:
			return _act_region(p, r, action, arg)


## A region action, with what a card changes about it in `bonus`.
func _act_region(p: PlayerState, r: Dictionary, action: String, arg: Dictionary, bonus: Dictionary = {}) -> bool:
	match action:
		"levy":
			_levy(p, r)
			return true
		"muster":
			war.terms = bonus
			var raised: bool = war.muster(p, r, arg["units"], arg.get("tid", ""), int(arg.get("army", 0)), int(bonus.get("most", 0)))
			war.terms = {}
			if raised:
				p.boons["mustered"] = 1
			return raised
		"expand":
			if not settle.expand(p, r, arg.get("tids", []), _expand_with(p, r, bonus)):
				return false
			p.boons.erase("expand_off")
			p.boons.erase("expand_more")
			return true
		"voyage":
			if not settle.voyage(p, r, arg.get("heading", ""), {"no_gold": p.boons.has("voyage_free_gold") or bonus.get("no_gold", false),
					"people": int(bonus.get("people", 0))}):
				return false
			p.boons.erase("voyage_free_gold")
			return true
		"develop":
			return dev.develop(p, r, arg.get("what", ""), arg.get("tid", ""), bonus)
		"caravan":
			return trade.open(p, r, arg.get("dest", {}))
	return false


func _act_card(p: PlayerState, e: Dictionary, arg: Dictionary) -> bool:
	match e["act"]:
		"overproduce":
			var tid: String = arg["tid"]
			var out: Dictionary = dev.territory_output(tid)
			for k in out:
				_earn(p, k, int(out[k]) * 2)
			_card_morale(s.T[tid]["h"], int(e.get("morale", 0)))
			return true
		"monopoly":
			var good: String = arg["good"]
			_earn(p, good, mini(_makers(p, good).size(), int(e["max"])))
			return true
	var r: Dictionary = s.regions[arg["region"]]
	var done := true
	match e["act"]:
		"levy":
			_levy(p, r)
		"muster":
			done = _act_region(p, r, "muster", arg, _muster_bonus(e))
		"expand", "voyage", "caravan":
			done = _act_region(p, r, e["act"], arg, e)
		"plans":
			done = _act_region(p, r, "develop", {"what": "plans"}, e)
		"rail":
			done = _act_region(p, r, "develop", {"what": "rail"}, e)
		"progress":
			done = _act_region(p, r, arg["action"], arg)
			if done:
				var then: Dictionary = arg["then"]
				var next := {"price": {}, "why": "", "project": false}
				_check_region(p, r["name"], then["action"], then.get("arg", {}), next)
				if next["why"] == "" and (next["project"] or can_pay(p, next["price"])):
					_act_region(p, r, then["action"], then.get("arg", {}))
	if done:
		_card_morale(r["name"], int(e.get("morale", 0)))
	return done


func _card_morale(region: String, n: int) -> void:
	if n != 0 and morale != null:
		morale.change(region, n, "a decree")


## Collect the region's output once more (twice with an Assembly Hall).
func _levy(p: PlayerState, r: Dictionary) -> void:
	if dev == null:
		return
	var times := 2 if dev.total(r, "levy_twice") > 0 else 1
	var out: Dictionary = dev.region_output(r)
	for k in out:
		_earn(p, k, out[k] * times)
	if won != null:
		gain(p, "gold", won.effect_in(p.pid, r["geo"], "levy_gold"))


## gain() for what land and cards bring in: its Grain counts toward growth.
func _earn(p: PlayerState, key: String, n: int) -> void:
	if key == "Grain":
		p.harvest += n
	gain(p, key, n)


## The card goes where it belongs, then upgrades, riders and a second action.
func _after_play(p: PlayerState, card: String, action: String, arg: Dictionary) -> void:
	if p.upgrades.get(card, "") == "draw":
		draw(p, 1)
	if card.begins_with("R:"):
		var r: Dictionary = s.regions[card.substr(2)]
		if dev != null:
			dev.on_play(p, r, action)
			_second_action(p, card, r, action, arg.get("then", {}))
		p.discard.append(card)
	else:
		var d: Dictionary = Content.table("CARDS4").get(card.substr(2), {})
		var e := card_effect(p, card.substr(2))
		if has_v65_rules():
			if not e.get("program", false) and not e.has("law") and not e.has("survey_almanac"):
				p.completed_orders.append(card)
		elif d.get("keep", false) or card.begins_with("C:" + RITE):
			p.discard.append(card)


## A Rail Junction lets one card take two different actions.
func _second_action(p: PlayerState, card: String, r: Dictionary, first: String, then: Dictionary) -> void:
	if then.is_empty() or then.get("action", first) == first or dev.total(r, "two_actions") == 0:
		return
	p.hand.append(card)
	var c := check_play(p, card, then["action"], then.get("arg", {}))
	p.hand.erase(card)
	# the second action shares the card's Energy and its place in the round's count
	var limit: int = won.effect(p.pid, "card_limit") if won != null else 0
	var spent_only: bool = c["why"] == why_no_energy(p, c["cost"]) or (limit > 0 and p.cards_played >= limit)
	if c["why"] == "" or (spent_only and (c["project"] or can_pay(p, c["price"]))):
		if _perform(p, card, then["action"], then.get("arg", {})):
			dev.on_play(p, r, then["action"])


func _court_card(p: PlayerState, name: String, arg: Dictionary) -> bool:
	if name.begins_with(RITE):
		return veil.rite(p, name.trim_prefix(RITE), arg.get("over", false), arg.get("target"))
	var e := card_effect(p, name)
	if e.has("commission"):
		return Industry.commission(self, p, name, e, arg["tid"])
	if e.has("survey_land"):
		return Survey.survey(self, p, arg["tid"], e["cost"])
	if e.has("survey_almanac"):
		if not pay(p, e["cost"]):
			return false
		veil.spend(1)
		if not planning:
			won.reveal(p)
		return true
	if e.has("muster_x"):
		if not war.muster(p, s.regions[arg["region"]], arg["units"], arg.get("tid", ""), int(arg.get("army", 0)), int(arg["x"])):
			return false
		p.boons["mustered"] = 1
		return true
	if e.has("survey"):
		# the Survey's own Works arrive before the development is paid for
		for k in e.get("gain", {}):
			_earn(p, k, e["gain"][k])
		return dev.develop(p, s.regions[arg["region"]], arg.get("what", ""), arg.get("tid", ""))
	if e.has("op") and spy.run(p, e["op"], arg) == "":
		return false
	if e.has("act") and not _act_card(p, e, arg):
		return false
	var d: Dictionary = Content.table("CARDS4")[name]
	pay(p, d["or"]["cost"] if arg.get("pay", "") == "goods" and d.has("or") else e.get("cost", {}))
	for k in e.get("gain", {}):
		_earn(p, k, e["gain"][k])
	for k in e.get("per_route", {}):
		_earn(p, k, e["per_route"][k] * active_routes(p).size())
	if e.has("law"):
		p.policies[name] = arg.get("pid", arg.get("tid", true))
		if has_v65_rules():
			var policy := "C:" + name
			while p.all_cards().has(policy):
				remove_card(p, policy)
	_court_land(p, e, arg)
	_court_army(p, e, arg)
	_court_budget(p, e, arg)
	if e.has("reputation"):
		if dip != null:
			dip.reputation(p, int(e["reputation"]), name)
		else:
			gain(p, "reputation", e["reputation"])
	if e.has("issue") and iss != null:
		_card_issue(p, e["issue"])
	gain(p, "energy", e.get("energy", 0))
	draw(p, int(e.get("draw", 0)))
	return true


## Cards that bend Energy and the draw.
func _court_budget(p: PlayerState, e: Dictionary, arg: Dictionary) -> void:
	if e.has("refund"):
		var gone := String(arg["discard"])
		gain(p, "energy", maxi(0, card_cost(p, gone, "")))
		p.hand.erase(gone)
		discard_card(p, gone)
	if e.has("cycle"):
		for c in arg["discards"]:
			p.hand.erase(c)
			discard_card(p, c)
		draw(p, arg["discards"].size())
	if e.has("austerity"):
		p.boons["austerity"] = 1
	if e.has("store"):
		p.boons["store"] = maxi(int(p.boons.get("store", 0)), int(e["store"]))
	if e.has("works_x"):
		var x := _project_of(p, arg["project"])
		x["left"] -= int(e["works_x"]) * int(arg["x"])
		if x["left"] <= 0:
			s.projects.erase(x)
			ppl._finish(p, x)
	if e.has("ally_energy"):
		s.players[int(arg["pid"])].energy_next += int(e["ally_energy"])


func _court_land(p: PlayerState, e: Dictionary, arg: Dictionary) -> void:
	for key in ["expand_off", "expand_more", "voyage_free_gold"]:
		if e.has(key):
			p.boons[key] = int(e[key])
	if e.has("calm"):
		var tids: Array = territories_of(p.pid).filter(func(t): return s.restless.has(t))
		tids.sort()
		for tid in tids.slice(0, int(e["calm"])):
			s.restless.erase(tid)
	if e.has("cure") and iss != null:
		iss.drop(p, _cure_target(p, e["cure"], arg))
	if e.has("refugees"):
		ppl.settle_refugees(p, int(e["refugees"]))
	if e.has("reveal_wonder") and won != null:
		won.reveal(p, int(e["reveal_wonder"]))
	if e.has("relic") and won != null:
		won.grant_relic(p)


func _court_army(p: PlayerState, e: Dictionary, arg: Dictionary) -> void:
	if war == null:
		return
	if e.has("edge"):
		for a in s.armies:
			if a["owner"] == p.pid:
				a["edge"] = maxi(int(a.get("edge", 0)), int(e["edge"]))
	if e.has("march"):
		war.army(int(arg["army"]))["boost"] = int(e["march"])
	for t in e.get("units", []):
		war.add_unit(p.pid, capital_territory(p), t)
	for i in int(e.get("merc", 0)):
		war.add_unit(p.pid, capital_territory(p), arg["unit"], true)
	if e.has("heal"):
		for a in s.armies:
			if a["owner"] == p.pid:
				for u in a["units"]:
					u["hp"] = 10.0


func _card_issue(p: PlayerState, name: String) -> void:
	var where := ""
	if name == "Disorder":
		var tids := territories_of(p.pid)
		if tids.is_empty():
			return
		tids.sort()
		where = tids[posmod(hash([s.secret_seed, s.turn, p.pid, "card issue"]), tids.size())]
	iss.add(p, name, where)


# ================================================================== orders
## Do one thing a nation asked for. `args` holds plain values only: while planning it is logged as it is, and
## replay() is order() again on the real state.
func order(p: PlayerState, kind: String, args: Dictionary = {}) -> bool:
	if v66 != null:
		return _order66(p, kind, args)
	if settle != null:
		settle.forget()
	# telling an army where to go moves nobody yet, so what is seen stays the same
	var moves: bool = war != null and not kind in ["march", "hold", "entrench", "claim", "rename"]
	if moves:
		war.seen.clear()
	var entry := {"kind": kind, "pid": p.pid, "args": args.duplicate(true)}
	_drawn = []
	var first: int = s.next_id
	var works_before: float = p.works
	# which drawn plans a choice answers, for the replay
	var asked: Array = []
	if kind == "choice" and not p.pending.is_empty() and p.pending[0]["kind"] == "plans":
		asked = _draw_key(p.pending[0])
	if dev != null:
		dev.drawn_plans = []
	var ok := _do(p, kind, args.duplicate(true))
	if p.works != works_before:        # for the Works gauge: what this order took from the round's labour, or added
		var log: Array = p.ledger.get("works", [])
		log.append({"kind": kind, "args": args.duplicate(true), "n": int(p.works - works_before)})
		p.ledger["works"] = log
	if moves:
		war.seen.clear()          # the order itself may have looked before it changed something
	if planning and ok:
		if not _drawn.is_empty():
			entry["drew"] = _drawn.duplicate()
		var made := _made(p.pid, first)
		if not made.is_empty():
			entry["made"] = made
		if dev != null and not dev.drawn_plans.is_empty():
			entry["plans"] = dev.drawn_plans.duplicate(true)
		# a choice answers something this plan set off, so it replays no earlier than what came before it
		if not asked.is_empty():
			# right after the order that drew them
			entry["answers"] = asked
			for e in plan_log:
				if e.has("plans"):
					entry["step"] = step_of(e)
		elif kind == "choice":
			for e in plan_log:
				if not WAR_ORDERS.has(e["kind"]):
					entry["step"] = maxi(int(entry.get("step", 1)), step_of(e))
		plan_log.append(entry)
	# a computer picks its plan at once; a replayed order has the pick after it
	if ok and dev != null and p.is_cpu and not _replaying_entry and kind != "choice" \
			and not p.pending.is_empty() and p.pending[0]["kind"] == "plans":
		order(p, "choice", dev.cpu_pick(p))
	return ok


## V6.6's order(): the facade does it; a planning copy logs it with its resolve step. "slot" is its place among
## the nation's three orders, which is how one is taken back (Match.undo).
func _order66(p: PlayerState, kind: String, args: Dictionary) -> bool:
	var moves: bool = war != null and not kind in ["march", "hold", "entrench", "rename"]
	if moves:
		war.seen.clear()
	_drawn = []
	var first: int = s.next_id
	var slots := _slots66(p.pid)
	var jobs := _jobs66(p.pid)
	var ok: bool
	# a general for a new army is V4's question; everything else chosen is V6.6's
	if kind == "choice" and not p.pending.is_empty() and p.pending[0]["kind"] == "general":
		resolve_choice(p, int(args.get("index", -1)))
		ok = true
	else:
		ok = v66.order(p, kind, args.duplicate(true))
	if moves:
		war.seen.clear()
	if not ok:
		return false
	if planning:
		var entry := {"kind": kind, "pid": p.pid, "args": args.duplicate(true), "step": v66.step_of(kind, args)}
		if not _drawn.is_empty():
			entry["drew"] = _drawn.duplicate()
		var made := _made(p.pid, first)
		if not made.is_empty():
			entry["made"] = made
		if _slots66(p.pid) > slots:
			entry["slot"] = slots
		var started := _jobs66(p.pid).filter(func(id): return not jobs.has(id))
		if not started.is_empty():
			entry["jobs"] = started
		plan_log.append(entry)
	if moves and not replaying:       # a round mirrors once, after its orders
		v66.mirror()
	return true


func _slots66(pid: int) -> int:
	var nations: Array = s.v66.get("nations", [])
	return nations[pid]["orders"].size() if pid < nations.size() else 0


## The ids of a nation's projects, oldest first.
func _jobs66(pid: int) -> Array:
	return s.v66.get("projects", []).filter(func(j): return int(j["pid"]) == pid).map(func(j): return int(j["id"]))


static func _draw_key(ch: Dictionary) -> Array:
	return [ch["ctx"]["region"], ch["ctx"]["nth"], ch["ctx"]["free"]]


func _do(p: PlayerState, kind: String, args: Dictionary) -> bool:
	if WAR_ORDERS.has(kind):
		return war != null and war.set_order(p, kind, args)
	match kind:
		"play":
			return _play(p, args)
		"choice":
			if p.pending.is_empty():
				return false
			if p.pending[0]["kind"] == "plans":
				var at = args.get("picks", [])
				return dev.choose_plan(p, int(args.get("index", -1)), at if at is Array else [], _replaying_entry)
			var picks = args.get("picks", [])
			if p.pending[0]["kind"] == "supply" and not ppl.valid_picks(p.pending[0]["options"], picks):
				return false
			resolve_choice(p, int(args.get("index", -1)), picks if picks is Array else [])
			return true
		"offer":
			return _dealing(func(): return dip != null and dip.propose(p, args.get("offer", {})) > 0)
		"answer":
			return _dealing(func(): return dip != null and dip.answer(p, int(args["id"]), bool(args["yes"])))
		"rename":
			return war != null and war.rename_general(p, int(args["army"]), String(args["name"]))
		"homestead":
			return not has_v65_rules() and _set_homestead(p, args.get("tid", ""))
		"emergency_muster":
			var quote := emergency_quote(p)
			if quote["why"] != "":
				return false
			if not _act_region(p, s.regions[p.capital], "muster", quote["arg"], {"most": 1}):
				return false
			p.boons["emergency_muster"] = true
			return true
		"exchange":
			return _exchange(p, String(args.get("give", "")), String(args.get("get", "")))
		"priority":
			return _set_priority(p, args.get("region", ""))
		"annex":
			return king != null and king.annex(p, args["kingdom"])
		"arrears":
			return king != null and king.pay_arrears(p, args["kingdom"])
		"court":
			return veil != null and veil.court(p, args.get("tid", ""))
		"restore":
			return won != null and won.restore(p, args["tid"])
	return false


## Basic recruitment remains available when the Commission is in the draw pile.
func emergency_quote(p: PlayerState) -> Dictionary:
	var arg := {"units": ["Levy"], "tid": capital_territory(p)}
	var out := {"price": {}, "why": "", "arg": arg}
	if not has_v65_rules():
		out["why"] = "This order is only available in V6.5."
	elif p.boons.has("emergency_muster"):
		out["why"] = "Emergency muster has already been used this round."
	else:
		_check_region(p, p.capital, "muster", arg, out, {"most": 1})
		if out["why"] == "" and not out.get("bills", [["", out["price"]]]).all(func(b): return ppl.can_pay_at(p, b[0], b[1])):
			out["why"] = "You can't pay: " + _spell(out["price"]) + "."
	return out


## Run something that moves goods between nations; the Grain it brings in or gives away counts toward growth.
func _dealing(deal: Callable):
	var before: Array = s.players.map(func(p): return int(p.stock.get("Grain", 0.0)))
	var out = deal.call()
	for p in s.players:
		p.harvest += int(p.stock.get("Grain", 0.0)) - before[p.pid]
	return out


## Mark the region where new people should settle first ("" clears it).
func _set_priority(p: PlayerState, region: String) -> bool:
	if region != "" and s.regions.get(region, {}).get("owner", -1) != p.pid:
		return false
	p.priority = region
	return true


## Mark the free land homesteaders should take first ("" clears it).
func _set_homestead(p: PlayerState, tid: String) -> bool:
	if tid != "" and (settle == null or not settle.frontier(p).has(tid)):
		return false
	p.homestead = tid
	return true


## Why p can't trade `give` for `get` at the Exchange, or "".
func why_no_exchange(p: PlayerState, give: String, get: String) -> String:
	if has_v65_rules():
		return "Arrange a goods offer through Nations or ship goods through a trade route."
	var goods: Array = ["gold"] + GOODS
	if not goods.has(give) or not goods.has(get):
		return "The Exchange doesn't deal in that."
	if give == get:
		return "Choose a different good."
	if p.exchanged == s.turn:
		return "Once a round."
	var n := int(q["exchange"]["give"])
	if _have(p, give) < n:
		return "Needs %d %s." % [n, give.capitalize()]
	return ""


func _exchange(p: PlayerState, give: String, get: String) -> bool:
	if why_no_exchange(p, give, get) != "":
		return false
	_dealing(func():
		pay(p, {give: int(q["exchange"]["give"])})
		gain(p, get, int(q["exchange"]["get"])))
	p.exchanged = s.turn
	return true


## The resolve step of a logged order: 1 Home, 2 Expansion, 3 Intrigue, 4 Diplomacy, 5 Movement, 6 Deliveries.
static func step_of(e: Dictionary) -> int:
	if e.has("step"):
		return e["step"]
	if e["kind"] != "play":
		return STEP_OF.get(e["kind"], 1)
	var args: Dictionary = e["args"]
	var arg: Dictionary = args.get("arg", {})
	var actions: Array = [args["action"], arg.get("then", {}).get("action", "")]
	if args["action"] == "card":
		var does: Dictionary = Content.table("CARDS4").get(args["card"].substr(2), {})
		actions.append_array([arg.get("action", ""), does.get("effect", {}).get("act", "")])
	if actions.has("expand") or actions.has("voyage"):
		return 2
	if args["action"] == "card" and Content.table("CARDS4").get(args["card"].substr(2), {}).get("kind", "") == "intrigue":
		return 3
	return 1


## Replay a logged order on this (real) state. false = the order failed (its target is gone or illegal).
func replay(e: Dictionary) -> bool:
	var pid: int = e["pid"]
	var args: Dictionary = e["args"].duplicate(true)
	if v66 != null:
		return _replay66(e, pid, args)
	for d in [args, args.get("arg", {}), args.get("arg", {}).get("then", {}).get("arg", {})]:
		for k in ["army", "fleet"]:
			if d.has(k):
				d[k] = alias.get("%d|%d" % [pid, int(d[k])], d[k])
	var first: int = s.next_id
	var p: PlayerState = s.players[pid]
	if e.has("answers"):
		var at := -1
		for i in p.pending.size():
			if p.pending[i]["kind"] == "plans" and _draw_key(p.pending[i]) == e["answers"]:
				at = i
		if at < 0:
			return false
		p.pending.push_front(p.pending.pop_at(at))
	if dev != null:
		dev.replayed = e.get("plans", [])
	_replaying_entry = true
	var ok := order(p, e["kind"], args)
	_replaying_entry = false
	if dev != null:
		dev.replayed = []
	var now := _made(pid, first)
	var then: Array = e.get("made", [])
	if ok and now.size() == then.size():
		for i in now.size():
			alias["%d|%d" % [pid, int(then[i])]] = now[i]
	return ok


func _replay66(e: Dictionary, pid: int, args: Dictionary) -> bool:
	var at: Variant = args.get("at")
	for d in [args, at if at is Dictionary else {}]:
		if d.has("army"):
			d["army"] = alias.get("%d|%d" % [pid, int(d["army"])], d["army"])
	# a project, like an army, has another id where the plan is done again
	if e["kind"] == "project_first":
		args["id"] = alias.get("job|%d|%d" % [pid, int(args.get("id", -1))], args.get("id", -1))
	var first: int = s.next_id
	var jobs := _jobs66(pid)
	dealt = e.get("drew", []).duplicate()
	var ok := order(s.players[pid], e["kind"], args)
	if not ok and e.has("drew"):
		lost_deal = true
	dealt = []
	var started := _jobs66(pid).filter(func(id): return not jobs.has(id))
	var planned: Array = e.get("jobs", [])
	if ok and started.size() == planned.size():
		for i in started.size():
			alias["job|%d|%d" % [pid, int(planned[i])]] = started[i]
	var now := _made(pid, first)
	var then: Array = e.get("made", [])
	if ok and now.size() == then.size():
		for i in now.size():
			alias["%d|%d" % [pid, int(then[i])]] = now[i]
	return ok


var _replaying_entry := false


## Armies and fleets formed in a plan have other ids where the plan is replayed: "pid|id in the plan" -> id here.
var alias := {}


func _made(pid: int, first: int) -> Array:
	var out: Array = []
	if s.next_id > first:
		for x in s.armies + s.fleets:
			if x["owner"] == pid and int(x["id"]) >= first:
				out.append(int(x["id"]))
		out.sort()
	return out


# ================================================================== choices
## Route a decision: a computer answers now (returned for the caller to apply), a person gets a pending choice.
func decide(p: PlayerState, kind: String, options: Array, ctx: Dictionary = {}):
	if options.is_empty():
		return null
	if p.is_cpu:
		return cpu_decider.call(self, p, kind, options, ctx) if cpu_decider.is_valid() else options[0]
	p.pending.append({"kind": kind, "options": options, "ctx": ctx})
	return null


## A person's answer to the oldest pending choice; -1 declines. "supply" is answered with `picks`.
func resolve_choice(p: PlayerState, idx: int, picks: Array = []) -> void:
	if p.pending.is_empty():
		return
	if p.pending[0]["kind"] == "plans":       # it can't be declined
		dev.choose_plan(p, maxi(idx, 0), picks)
		return
	var ch: Dictionary = p.pending.pop_front()
	var opt = ch["options"][idx] if idx >= 0 and idx < ch["options"].size() else null
	if ch["kind"] == "supply":
		var none: Array = []
		ppl.choose(p, "supply", none if idx < 0 else picks, {"options": ch["options"], "short": ch["ctx"]["short"]})
		return
	var m = get(ch["ctx"].get("module", CHOICE_MODULE.get(ch["kind"], "disp")))
	if m == null:
		return
	if ch["kind"] == "general":
		m.choose_general(p, ch["ctx"], opt)
	elif m.has_method("choose"):
		m.choose(p, ch["kind"], opt, ch["ctx"])
	elif m.has_method("choose_reward"):
		m.choose_reward(p, ch["ctx"], opt)


# ================================================================== the round
## Move one copy of a card from the deck or discard pile to the hand, if it is there.
func _fetch(p: PlayerState, card: String) -> void:
	for pile in [p.deck, p.discard]:
		var i: int = pile.find(card)
		if i >= 0:
			pile.remove_at(i)
			p.hand.append(card)
			return


## Cards a planner drew must be in the real hand when their orders replay.
func _bring_drawn(plans: Dictionary) -> void:
	for pid in plans:
		for e in plans[pid]:
			for c in e.get("drew", []):
				var p: PlayerState = s.players[pid]
				var had := p.hand.size()
				_fetch(p, c)
				if p.hand.size() > had:
					_on_draw(p, c)


## Resolve every seat's plan together, step by step; then Upkeep and the Dispatch.
func resolve_round(plans: Dictionary) -> void:
	s.playback = []
	alias = {}
	if v66 != null:
		_resolve66(plans)
		return
	ppl.drop_supply_choices()                  # an unanswered one lapses with the Plan
	_bring_drawn(plans)
	var kingdom_land: Array = _kingdom_land()
	var seats: Array = plans.keys()
	seats.sort_custom(func(x, y): return posmod(x - s.turn, s.seats) < posmod(y - s.turn, s.seats))
	replaying = true
	for step in range(1, 7):
		if war != null:                        # within a step only orders change what is seen, and they say so
			war.seen.clear()
			war.keep_sight = true
		_replay_step(plans, seats, step)
		if war != null:
			war.keep_sight = false
		if step == 2 and settle != null:       # every claim on free land is in
			settle.close()
		if step == 1 and iss != null:          # end of Plan: Issues not resolved bite
			for p in s.players:
				iss.penalties(p)
		elif step == 5 and war != null:
			war.resolve_movement()
	replaying = false
	# plans paid for and never chosen: the first, on its first land
	for p in s.players:
		for ch in p.pending.filter(func(c): return c["kind"] == "plans"):
			p.pending.erase(ch)
			p.pending.push_front(ch)
			dev.choose_plan(p, 0, [])
	_scan()
	upkeep()
	# remembered for the Dispatch: land a kingdom has just lost sends refugees
	var held := _kingdom_land()
	for tid in kingdom_land:
		if not held.has(tid):
			s.stats["fled|" + tid] = s.turn
	if not s.over and disp != null:
		for p in s.players:
			if not s.owned(p.pid).is_empty():
				disp.offer(p)
	if score != null:
		score.refresh()


## V6.6's round (§17): deals, orders, claims, marches, then Upkeep and the Dispatch. Seats go in a hidden order.
func _resolve66(plans: Dictionary) -> void:
	var seats: Array = v66.seat_order().filter(func(pid): return plans.has(pid))
	replaying = true
	for step in range(1, 6):
		if war != null:
			war.seen.clear()
			war.keep_sight = true
		for pid: int in seats:
			for e: Dictionary in plans[pid]:
				if step_of(e) != step:
					continue
				s.stat("orders")
				if not replay(e):
					_failed66(s.players[pid], e)
		if war != null:
			war.keep_sight = false
		v66.after_step(step)
		if step == 4:
			v66.mirror()          # the roads, buildings and claims the orders made, before anyone marches
		if step == 5 and war != null:
			war.resolve_movement()
	replaying = false
	_scan()
	upkeep()
	if s.turn >= s.rounds:
		s.over = true
	if not s.over:
		v66.dispatch()


## Nothing was paid for an order that could not be done; its owner is told.
func _failed66(p: PlayerState, e: Dictionary) -> void:
	s.stat("orders_failed")
	s.stat("failed_" + String(e["kind"]))
	var card := String(e["args"].get("card", ""))
	if card != "":
		s.emit("order_failed", {"pid": p.pid, "private": true, "text": "%s could not be carried out." % card.substr(2)})


func _replay_step(plans: Dictionary, seats: Array, step: int) -> void:
	for pid in seats:
		for e in plans[pid]:
			if step_of(e) != step:
				continue
			s.stat("orders")
			# a kept card played twice, after a reshuffle, is back in the piles for its second play
			if e["kind"] == "play" and not s.players[pid].hand.has(e["args"]["card"]):
				_fetch(s.players[pid], e["args"]["card"])
			var ok := replay(e)
			# a card drawn back by the very order that discarded it
			if ok and e["kind"] == "play" and e["args"].get("arg", {}).has("discards"):
				for c in e.get("drew", []):
					if e["args"]["arg"]["discards"].has(c):
						_fetch(s.players[pid], c)
			if not ok:
				s.stat("orders_failed")
				s.stat("failed_" + String(e["kind"]))
				if e["kind"] == "play":         # the card comes back; its Energy is spent all the same
					var a: Dictionary = e["args"]
					var p: PlayerState = s.players[pid]
					p.keep_cards.append(a["card"])
					spend_energy(p, clampi(card_cost(p, a["card"], a["action"], a.get("arg", {})), 0, p.energy))
					var efx := card_effect(p, String(a["card"]).substr(2))
					if has_v65_rules() and not efx.is_empty():
						var arg: Dictionary = a.get("arg", {})
						var check := check_play(p, a["card"], a["action"], arg)
						var reason: String = check["why"] if check["why"] != "" else "The order could not be completed."
						s.emit("order_failed", {"pid": p.pid, "private": true, "at": arg.get("tid", ""),
							"text": "%s returned to hand. %s" % [String(a["card"]).substr(2), reason]})


func _kingdom_land() -> Array:
	return s.T.keys().filter(func(t): return ter.holder(t) is String)


## Anything now seen for the first time: wonders and circles.
func _scan() -> void:
	for m in [won, veil]:
		if m != null:
			m.scan()


# ================================================================== Upkeep
## Base output and Yields of everything p owns, with what its wonders and relics pay. Each region's output is
## multiplied by its morale; the nation's total of each good is rounded once.
func income(p: PlayerState) -> Dictionary:
	var out := {}
	if dev == null or v66 != null:          # V6.6 forecasts with e.eco
		return out
	var sum := {}
	for r in s.owned(p.pid):
		var part: Dictionary = dev.region_output(r)
		var f: float = morale.factor(r) if morale != null else 1.0
		for k in part:
			sum[k] = sum.get(k, 0.0) + part[k] * (f if part[k] > 0 else 1.0)
	for k in sum:
		out[k] = roundi(sum[k])
	if won != null:
		var extra: Dictionary = won.income(p.pid)
		for k in extra:
			out[k] = out.get(k, 0) + extra[k]
	return out


## What morale adds to (or takes from) income(), for the ledger.
func morale_share(p: PlayerState) -> Dictionary:
	var plain := {}
	for r in s.owned(p.pid):
		var part: Dictionary = dev.region_output(r)
		for k in part:
			plain[k] = plain.get(k, 0) + part[k]
	if won != null:
		var extra: Dictionary = won.income(p.pid)
		for k in extra:
			plain[k] = plain.get(k, 0) + extra[k]
	var inc := income(p)
	var out := {}
	for k in inc:
		if inc[k] != plain.get(k, 0):
			out[k] = inc[k] - plain.get(k, 0)
	return out


## Grain the armies eat and Gold the realm costs at the next Upkeep.
func upkeep_costs(p: PlayerState) -> Dictionary:
	var grain := 0
	var mercs := 0
	if war != null:
		grain = maxi(0, war.grain_need(p) - law(p, "grain_off"))
		for a in s.armies:
			if a["owner"] == p.pid:
				mercs += a["units"].filter(func(u): return u.get("merc", false)).size()
	var land: int = maxi(0, territories_of(p.pid).size() - int(q["free_territories"])) / int(q["territories_per_gold"])
	return {"Grain": grain, "land": land, "mercs": mercs * int(q["merc_wage"]), "supply": war.supply_of(p.pid) if war != null else 0}


func upkeep() -> void:
	if v66 != null:
		v66.upkeep()
		return
	for p in s.players:
		end_turn(p)
	ppl.upkeep_projects()
	var v65 := has_v65_rules()
	if v65:
		Industry.open_for_upkeep(s)
	for p in s.players:
		_collect(p)
	if trade != null and not v65:
		trade.upkeep()
	if dip != null:
		_dealing(func(): dip.upkeep())
	if trade != null and v65:
		trade.upkeep()                                 # scheduled terms precede V6.5 spot trade
	ppl.upkeep_food()
	ppl.upkeep_goods()
	for p in s.players:
		if v65:
			Industry.run(self, p)
		if not s.owned(p.pid).is_empty():
			_pay_gold(p)
	for m in [war, settle, won, veil, king]:
		if m != null and m.has_method("upkeep"):
			m.upkeep()
	if morale != null:
		morale.upkeep()
	for p in s.players:
		p.peace_rounds = p.peace_rounds + 1 if wars_of(p.pid).is_empty() else 0
		if p.peace_rounds > 0:
			event("upkeep_peace", p.pid, {"rounds": p.peace_rounds})
		event("upkeep", p.pid, {})
		if est != null:
			est.upkeep(p)
	s.sieged_spent.clear()
	ppl.settle_new()
	if titles != null:
		for p in s.players:
			titles.check(p)
	if score != null:
		score.check_race()
	if s.over:
		ppl.drop_supply_choices()


## Income; its Works are next round's labour.
func _collect(p: PlayerState) -> void:
	var inc := income(p)
	if inc.has("works"):
		inc["works"] = maxi(0, inc["works"] - p.works_penalty)
	p.works_penalty = 0
	for k in inc:
		_earn(p, k, inc[k])
	gain(p, "gold", law(p, "tariff") * territories_of(p.pid).filter(func(t): return s.TTYPE.get(t, "") in ["Market", "Harbour"]).size())


## Gold upkeep: what can't be paid becomes Debt, and unpaid mercenaries desert.
func _pay_gold(p: PlayerState) -> void:
	var cost := upkeep_costs(p)
	var gold: int = cost["land"] + cost["mercs"] + cost["supply"]
	# running costs still waiting for their owner's pick come before land and wages
	var held := 0
	for ch in p.pending:
		if ch["kind"] == "supply":
			for x in ch["options"]:
				held += int(x["need"].get("gold", 0))
	var paid := mini(gold, maxi(0, int(p.gold) - held))
	pay(p, {"gold": paid})
	var short := gold - paid
	if short <= 0:
		return
	if iss != null:
		for i in ceili(short / float(q["debt_per"])):
			iss.add(p, "Debt Due")
	if cost["mercs"] > 0:
		_desert(p, short)


func _desert(p: PlayerState, n: int) -> void:
	for a in s.armies:
		if a["owner"] != p.pid:
			continue
		for u in a["units"].duplicate():
			if n > 0 and u.get("merc", false):
				a["units"].erase(u)
				n -= 1


# ================================================================== the ledger
static func _line(out: Dictionary, key: String, label: String, n) -> void:
	if n == 0:
		return
	if not out.has(key):
		out[key] = {"sure": 0, "lines": []}
	out[key]["sure"] += int(n)
	out[key]["lines"].append([label, int(n)])


## The expected change of each resource at the next Upkeep: {key: {"sure": n, "lines": [[label, n]]}}, and
## "labour": {"have", "projects", "wasted"} for this round's Works.
func ledger(p: PlayerState) -> Dictionary:
	if s.ledger_cache.has(p.pid):            # an online client's Dossier: the host's figures
		return s.ledger_cache[p.pid].duplicate(true)
	var out := {}
	for k in ["works", "gold"] + GOODS:
		out[k] = {"sure": 0, "lines": []}
	var by_type := {}
	var base := {}
	for tid in territories_of(p.pid):
		if s.restless.has(tid) or s.occ.has(tid) or ppl.besieged(tid) or dev.struck(tid):
			continue
		var place: String = s.TTYPE.get(tid, "")
		var type: String = place if place != "" else "Land"
		var y: Dictionary = dev.base_out(tid)
		for k in y:
			by_type[[k, type]] = by_type.get([k, type], 0) + int(y[k])
			base[k] = base.get(k, 0) + int(y[k])
	for key in by_type:
		_line(out, key[0], key[1], by_type[key])
	var inc := income(p)
	var wonders: Dictionary = won.income(p.pid) if won != null else {}
	var mood := morale_share(p)
	for k in out:
		_line(out, k, "Wonders and relics", wonders.get(k, 0))
		_line(out, k, "Developments", inc.get(k, 0) - base.get(k, 0) - wonders.get(k, 0) - mood.get(k, 0))
		_line(out, k, "Morale", mood.get(k, 0))
	_ledger_deals(p, out)
	var meals: Dictionary = ppl.food(p)
	_line(out, "Grain", "People", -meals["people"])
	_line(out, "Grain", "Armies", -meals["armies"])
	var run: Dictionary = ppl.running(p)
	for k in run:
		_line(out, k, "Rail", -run[k]["rail"])
		_line(out, k, "Industry", -run[k]["devs"])
		_line(out, k, "Units", -run[k]["units"])
	var cost := upkeep_costs(p)
	_line(out, "gold", "Wide realm", -cost["land"])
	_line(out, "gold", "Mercenaries", -cost["mercs"])
	_line(out, "gold", "Army supply", -cost["supply"])
	for card in p.hand:
		if card.begins_with("I:") and iss != null:
			var pen: Dictionary = iss.info(card).get("penalty", {})
			var name: String = card.substr(2).split("@")[0]
			for k in pen.get("lose", {}):
				_line(out, k, name, -int(pen["lose"][k]))
			_line(out, "works", name, -int(pen.get("works", 0)))
	var owed := 0
	for x in ppl.projects(p):
		if not ppl.project_blocked(x) and (x["tid"] == "" or not ppl.besieged(x["tid"])):
			owed += int(x["left"])
	var have := int(p.works)
	out["labour"] = {"have": have, "projects": mini(have, owed), "wasted": have - mini(have, owed)}
	return out


func _ledger_deals(p: PlayerState, out: Dictionary) -> void:
	for route in s.trade:
		if route.get("state", "") != "standing" or route.get("cut", false):
			continue
		if route["owner"] == p.pid and (not has_v65_rules() or owner_of(route["to"]) < 0):
			_line(out, "gold", "Trade routes", int(route.get("pay", 0)))
		elif not has_v65_rules() and owner_of(route["to"]) == p.pid:
			_line(out, "gold", "Routes to you", int(route.get("gain", 0)))
	for pay_ in s.payments:
		for k in pay_["what"]:
			if pay_["to"] == p.pid:
				_line(out, k, "Owed to you", int(pay_["what"][k]))
			elif pay_["from"] == p.pid:
				_line(out, k, "You owe", -int(pay_["what"][k]))
	_line(out, "gold", "Customs Tariff", law(p, "tariff") * territories_of(p.pid).filter(func(t): return s.TTYPE.get(t, "") in ["Market", "Harbour"]).size())


# ================================================================== mini-hexes
## The map as small hexes. A territory belongs to whoever its holding belongs to.
func init_hexes() -> void:
	var om := OrganicMap.new()
	om.minihex = float(q.get("minihex", 0.19))
	om.build(s, s.world_seed)
	var mh := MiniHex.new()
	mh.build(om, s, om.minihex)
	mh.om = null                       # keep only the grid (the sample grid is large)
	s.mhex = mh
	sync_hexes()


## Rules changed who holds a territory: newly settled land gets its first person.
func sync_hexes() -> void:
	if v66 != null:
		return          # s.people is a mirror of the regions'
	if ppl != null and not s.people.is_empty():
		ppl.settle_new()


## A whole holding changes hands, card and all. Single territories go through tm.take_territory().
func take_region(p: PlayerState, name: String) -> void:
	var r: Dictionary = s.regions[name]
	var old: int = r["owner"]
	if old >= 0:
		var po: PlayerState = s.players[old]
		for pile in [po.deck, po.hand, po.discard]:
			pile.erase("R:" + name)
	r["owner"] = p.pid
	if not has_v65_rules() and v66 == null:
		p.deck.append("R:" + name)        # on top of the deck: it comes to hand next round
	s.epoch += 1
