## The hand, the three orders, the Basic Orders, Dispatch and the policy seats (design §8, §10).
extends RefCounted

const Names := preload("res://ui/names.gd")

const HAND := 5
const LEAST := 8                                  # no card may be removed below this
const FIELDS := ["Industry", "People", "Links", "War", "State", "Discovery"]
const BASIC := {"labour": {}, "militia": {"works": 1}, "repair": {"works": 1}, "scout": {}}

var e
var s: GameState
var rules


func _init(engine) -> void:
	e = engine
	s = e.s
	rules = e.rules


## The shared ten-card decks: the eight starred cards and the nation's two.
func setup() -> void:
	var nations: Dictionary = Data66.table("nations")
	for p: PlayerState in s.players:
		var profile: String = _nation(p.pid).get("profile", "")
		var mine: Dictionary = nations.get("profiles", {}).get(profile if profile != "" else p.civ, {})
		var list: Array = nations.get("start", {}).get("deck", []) + mine.get("cards", [])
		# the opening deals the deck itself; this is for a table it did not lay
		if list.is_empty() or not p.deck.is_empty():
			continue
		p.deck.clear()
		p.hand.clear()
		p.discard.clear()
		p.completed_orders.clear()
		p.upgrades.clear()
		for name: String in list:
			p.deck.append("C:" + name)
		_shuffle(p.deck, [s.turn, "deck", p.pid])
		_nation(p.pid)["marks"].erase("drawn")


# ================================================================== the hand
## The start of a turn: everything but the kept card goes, then draw to five.
func draw_up(p: PlayerState) -> void:
	var n := _nation(p.pid)
	if int(n["marks"].get("drawn", -1)) == s.turn:
		return
	n["marks"]["drawn"] = s.turn
	_reclaim(p)
	var keep_card: String = n.get("keep", "") if not policy(p.pid, "central_control") else ""
	var kept := p.hand.has(keep_card)
	if kept:
		p.hand.erase(keep_card)
	p.discard.append_array(p.hand)
	p.hand.clear()
	if kept:
		p.hand.append(keep_card)
	n["keep"] = ""
	n["orders"] = []
	draw(p, HAND - p.hand.size())


## A card set aside for a project that no longer exists: the land has already given it back.
func _reclaim(p: PlayerState) -> void:
	var building: Array = s.v66["projects"].filter(func(j): return int(j["pid"]) == p.pid).map(func(j): return j.get("card", ""))
	var aside: Array[String] = []
	for c: String in p.completed_orders:
		var i := building.find(c)
		if i >= 0:
			building.remove_at(i)
			aside.append(c)
	p.completed_orders = aside


func draw(p: PlayerState, k: int) -> void:
	for i in k:
		if p.deck.is_empty():
			_reshuffle(p)
			if p.deck.is_empty():
				return
		var card := _next(p)
		p.hand.append(card)
		p.drawn += 1
		if e.rules.planning:
			e.rules._drawn.append(card)


## The top of the draw pile; an order done again is dealt the very cards it was dealt the first time (Rules.dealt).
func _next(p: PlayerState) -> String:
	if e.rules.dealt.is_empty():
		return p.deck.pop_back()
	var want: String = e.rules.dealt.pop_front()
	for pile: Array in [p.deck, p.discard]:
		var i := pile.rfind(want)
		if i >= 0:
			pile.remove_at(i)
			return want
	e.rules.lost_deal = true
	return p.deck.pop_back()


## The discards become the draw pile. What was played or given up this round stays out until a later one, so that
## no order, nor taking one back, changes what comes. The order depends on the round, the seat, how often this nation
## has reshuffled and the card alone.
func _reshuffle(p: PlayerState) -> void:
	var n := _nation(p.pid)
	var aside: Array[String] = []
	for line: Dictionary in n["orders"]:
		var i := p.discard.find(str(line.get("card", "")))
		if i >= 0:
			aside.append(p.discard.pop_at(i))
	if p.discard.is_empty():
		p.discard.assign(aside)
		return
	var count: int = int(n["marks"].get("shuffles", 0)) + 1
	n["marks"]["shuffles"] = count
	var seen := {}
	var keyed: Array = []
	for c: String in p.discard:
		seen[c] = int(seen.get(c, 0)) + 1
		keyed.append([hash([s.secret_seed, s.turn, "reshuffle", p.pid, count, c, seen[c]]), c])
	keyed.sort()
	p.deck.assign(keyed.map(func(x): return x[1]))
	p.discard.assign(aside)


func _shuffle(a: Array, words: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed] + words)
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


func orders_left(p: PlayerState) -> int:
	return (4 if policy(p.pid, "central_control") else 3) - _nation(p.pid)["orders"].size()


## The cards in hand that have somewhere to go and can be paid for.
func legal(p: PlayerState) -> Array:
	if e.cards == null:
		return []
	return p.hand.filter(func(c): return not e.cards.targets(p, c).is_empty())


func keep(p: PlayerState, card: String) -> bool:
	if card != "" and (not p.hand.has(card) or policy(p.pid, "central_control")):
		return false
	_nation(p.pid)["keep"] = card
	return true


func set_field(p: PlayerState, field: String) -> bool:
	if not FIELDS.has(field):
		return false
	_nation(p.pid)["field"] = field
	return true


func policy(pid: int, id: String) -> bool:
	return s.players[pid].policies.values().has(id)


# ================================================================== Basic Orders
## The places a Basic Order can go.
func basic_targets(p: PlayerState, what: String) -> Array:
	var out := []
	var regions: Dictionary = s.v66["regions"]
	match what:
		"labour":
			for j: Dictionary in s.v66["projects"]:
				if int(j["pid"]) == p.pid and int(j["left"]) > 0:
					out.append({"what": e.cards.job_ref(j)})
		"militia":
			if e.war != null:
				for rn: String in s.owned_names(p.pid):
					if int(regions.get(rn, {}).get("stage", 0)) >= 2 and s.regions[rn]["terr"].keys().any(func(t): return not s.occ.has(t)):
						out.append({"rn": rn})
		"repair":
			for rn: String in s.owned_names(p.pid):
				for tid: String in s.regions[rn]["terr"]:
					if not s.occ.has(tid) and s.v66["sites"].get(tid, {}).get("builds", []).any(func(b): return b["state"] == "damaged"):
						out.append({"tid": tid})
			for key: String in s.v66["links"]:
				var l: Dictionary = s.v66["links"][key]
				if (int(s.regions[l["a"]]["owner"]) == p.pid or int(s.regions[l["b"]]["owner"]) == p.pid) \
						and (int(l.get("cut", -1)) >= s.turn or int(l.get("stopped", -1)) >= s.turn):
					out.append({"link": key})
		"scout":
			if e.cards != null:
				for rn: String in regions:
					if e.cards._scoutable(p.pid, rn):
						out.append({"rn": rn})
	return out


## Turn any card face down for a weak order.
func basic(p: PlayerState, card: String, what: String, at: Dictionary) -> bool:
	if not BASIC.has(what) or not p.hand.has(card) or orders_left(p) <= 0 or e.cards == null:
		return false
	var found = e.cards._find({"fx": what}, basic_targets(p, what), at)
	var price: Dictionary = BASIC[what]
	if found == null or p.works < float(price.get("works", 0)):
		return false
	match what:
		"labour":
			for j: Dictionary in s.v66["projects"]:
				if int(j["pid"]) == p.pid and e.cards.job_ref(j) == String(found["what"]):
					e.cards.add_works(j, 2)
					break
		"militia":
			if not e.war.raise(p, "Militia", found["rn"]):
				return false
		"repair":
			if found.has("tid"):
				for b: Dictionary in s.v66["sites"][found["tid"]]["builds"]:
					if b["state"] == "damaged":
						b["state"] = "ok"
						b["why"] = ""
						break
			else:
				var l: Dictionary = s.v66["links"][found["link"]]
				l["cut"] = mini(int(l.get("cut", -1)), s.turn - 1)
				l.erase("stopped")
		"scout":
			if not e.rules.planning:      # seen when the round resolves, as the cards that uncover are
				e.cards._reveal(p.pid, found["rn"])
	if price.has("works"):
		e.cards._pay(p, price)
	p.hand.erase(card)
	p.discard.append(card)
	p.cards_played += 1
	var line := {"card": card, "what": what, "at": found.duplicate(true)}
	if what == "scout" and e.rules.planning:
		line["note"] = "What is there is known when the round resolves."
	_nation(p.pid)["orders"].append(line)
	return true


# ================================================================== Dispatch
## This round's offer, put on p.pending: a card of the chosen field, one for something real, and a wildcard.
func offer(p: PlayerState, flow: Dictionary = {}) -> void:
	if e.cards == null:
		return
	# last round's unanswered offer lapses; a petition's reward (it has "only") waits
	p.pending = p.pending.filter(func(c): return c.get("kind", "") != "dispatch66" or c.has("only"))
	var n := _nation(p.pid)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, "dispatch", p.pid])
	if flow.is_empty() and e.eco != null:
		flow = e.eco.forecast(p.pid)
	var want: int = 4 if e.est != null and e.est.backing(p.pid, "Academy") else 3
	var exhibit: bool = n["mods"].has("exhibit")
	n["mods"].erase("exhibit")
	var out := []
	var taken := {}

	var field: String = "Industry" if exhibit else n.get("field", "Industry")
	var direction := _draft(p, rng, flow, field, taken)
	if direction != "":
		out.append({"card": "C:" + direction, "slot": "direction", "why": "You asked for %s" % field})
		taken[direction] = true
	if not exhibit:
		var cause := _situation(p, rng, flow, taken)
		if not cause.is_empty():
			out.append(cause)
			taken[String(cause["card"]).substr(2)] = true
	while out.size() < want:
		var any := _draft(p, rng, flow, field if exhibit else "", taken)
		if any == "":
			break
		out.append({"card": "C:" + any, "slot": "wildcard", "why": "Usable within two rounds"})
		taken[any] = true
	p.pending.append({"kind": "dispatch66", "options": out, "turn": s.turn})


## One card of the field ("" = any) that p could use soon, weighted by rarity; "" if none.
func _draft(p: PlayerState, rng: RandomNumberGenerator, flow: Dictionary, field: String, taken: Dictionary) -> String:
	var weights: Dictionary = Data66.table("cards").get("weights", {})
	var pool := []
	for name: String in e.cards.names() + e.cards.policy_names():
		var d: Dictionary = e.cards.data(name)
		if not taken.has(name) and not d.get("crisis", false) and (field == "" or d["family"] == field) and _room_for(p, d):
			pool.append([name, float(weights.get(d["rarity"], 1))])
	while not pool.is_empty():
		var total := 0.0
		for row: Array in pool:
			total += row[1]
		var x := rng.randf() * total
		var i := 0
		while i < pool.size() - 1 and x >= pool[i][1]:
			x -= pool[i][1]
			i += 1
		var name: String = pool[i][0]
		if e.cards.usable_soon(p, name, flow):
			return name
		pool.remove_at(i)
	return ""


## Two copies of an Order; one of anything that leaves the deck, and never a second time.
func _room_for(p: PlayerState, d: Dictionary) -> bool:
	var n := p.all_cards().count(d["card"])
	if d["kind"] == "Order":
		return n < 2
	var done: Array = _nation(p.pid)["marks"].get("done", [])
	if d["kind"] == "Policy":
		return n == 0 and not policy(p.pid, d["id"])
	return n == 0 and not done.has(d["name"])


## {"card", "slot", "why"} for a lead or for something that is happening to p, or {}.
func _situation(p: PlayerState, rng: RandomNumberGenerator, flow: Dictionary, taken: Dictionary) -> Dictionary:
	var n := _nation(p.pid)
	for lead: Dictionary in n.get("leads", []):
		var d: Dictionary = e.cards.data(lead["card"])
		if not d.is_empty() and not taken.has(d["name"]) and _room_for(p, d) and e.cards.usable_soon(p, d["name"], flow):
			n["leads"].erase(lead)
			return {"card": d["card"], "slot": "situation", "why": lead["why"]}
	for cause: Array in _causes(p):
		var list: Array = cause[1].duplicate()
		while not list.is_empty():
			var name: String = list.pop_at(rng.randi_range(0, list.size() - 1))
			if not taken.has(name) and _room_for(p, e.cards.data(name)) and e.cards.usable_soon(p, name, flow):
				return {"card": "C:" + name, "slot": "situation", "why": cause[0]}
	return {}


## What is wrong, worst first: [[words with the place, cards that answer it]].
func _causes(p: PlayerState) -> Array:
	var found := [[], [], [], [], [], [], []]   # by urgency
	var mine: Array = s.owned_names(p.pid)
	for rn: String in mine:
		var r: Dictionary = s.v66["regions"].get(rn, {})
		if r.is_empty():
			continue
		var place := Names.place(rn)
		if s.regions[rn]["terr"].keys().any(func(t): return s.occ.has(t)):
			found[0].append(["Because %s is occupied" % place, ["Partisans", "Raise Regiment", "Field Works"]])
		if int(r.get("hungry", 0)) > 0:
			found[1].append(["Because %s is hungry" % place, ["Relief Trains", "Granary", "Resettlement", "Improve Works"]])
		if int(r.get("mood", 2)) <= 1:
			found[2].append(["Because %s is %s" % [place, "Mutinous" if int(r["mood"]) == 0 else "Sullen"], ["Amnesty", "Harvest Fair", "Garden Towns"]])
		for idle: Array in r.get("idle", []):
			var short: String = idle[2] if idle.size() > 2 else ""
			found[3].append(["Because a plant in %s is idle%s" % [place, "" if short == "" else " (%s)" % short],
				["Charcoal Process", "Fuel-saving Engines", "Improve Works", "Prospectors", "Road Gang", "Salvage"]])
		var left: Dictionary = r.get("left", {})
		for good: String in left:
			if int(left[good]) > 0:
				found[4].append(["Because goods from %s are left behind on a full link" % place, ["Road Gang", "River Barges", "Railway", "Depot", "Transcontinental Line"]])
				break
		if e.land != null and int(r.get("people", 0)) >= int(e.land.room(rn)):
			found[5].append(["Because %s is crowded" % place, ["Housing", "Garden Towns", "Settlement Charter", "Resettlement"]])
	for a: Dictionary in s.armies:
		if a["owner"] == p.pid and a["units"].any(func(u): return float(u["hp"]) < 10.0):
			found[2].append(["Because your army at %s is hurt" % Names.place(String(s.T[a["ter"]]["h"])), ["Field Hospital"]])
	for o: PlayerState in s.players:
		if o.pid != p.pid and rules.war != null and rules.war.hostile(p.pid, o.pid):
			found[1].append(["Because you are at war with %s" % o.civ, ["Raise Regiment", "Gun Batteries", "War Bonds", "Great Congress", "Raiders"]])
	for j: Dictionary in s.v66["projects"]:
		if int(j["pid"]) == p.pid:
			found[5].append(["Because %s is still being built" % j["what"], ["Public Works"]])
	for rn: String in s.v66["regions"]:
		if e.cards._is_free(rn) and e.cards._borders(p.pid, rn):
			found[6].append(["Because %s lies unclaimed beside you" % Names.place(rn), ["Settlement Charter"]])
			break
	var out := []
	for tier: Array in found:
		out.append_array(tier)
	return out


## The first waiting choice of the cards: a Dispatch (index of an option, -2 with picks ["improve"|"remove", card],
## -1 to decline) or the two finds of an expedition.
func choose(p: PlayerState, index: int, picks: Array) -> bool:
	var at := -1
	for i in p.pending.size():
		if p.pending[i].get("kind", "") in ["dispatch66", "find66"]:
			at = i
			break
	if at < 0:
		return false
	var ch: Dictionary = p.pending[at]
	var options: Array = ch["options"]
	if ch["kind"] == "find66":
		if index < 0 or index >= options.size():
			return false
		var find: Dictionary = options[index]
		for k: String in find.get("give", {}):
			if k == "gold":
				p.gold += float(find["give"][k])
			else:
				p.stock[k] = float(p.stock.get(k, 0)) + float(find["give"][k])
		if find.has("lead"):
			_nation(p.pid)["leads"].append({"card": find["lead"], "why": "Found in the ruins of %s" % Names.place(ch["rn"]), "at": ch["rn"]})
	elif ch.has("only") and index != -1:
		# a petition's reward: that one kind of change, and no fee for it
		if index != -2 or picks.size() < 2 or String(picks[0]) != ch["only"] or not _rework(p, String(picks[0]), String(picks[1]), true):
			return false
	elif index >= 0:
		if index >= options.size():
			return false
		p.deck.append(options[index]["card"])            # the top of the draw pile: it comes next round
	elif index == -2:
		if picks.size() < 2 or not _rework(p, String(picks[0]), String(picks[1])):
			return false
	elif index != -1:
		return false
	p.pending.remove_at(at)
	return true


func _rework(p: PlayerState, what: String, card: String, free := false) -> bool:
	if not p.all_cards().has(card):
		return false
	match what:
		"improve":
			var d: Dictionary = e.cards.data(card) if e.cards != null else {}
			if not d.has("plus") or p.upgrades.get(card, "") == "plus":
				return false
			if not free and e.est != null and e.est.opposed(p.pid, "Academy"):
				if p.gold < 1.0:
					return false
				p.gold -= 1.0
			p.upgrades[card] = "plus"
			return true
		"remove":
			# a card set aside under construction is not counted: it will not come back
			if p.deck.size() + p.hand.size() + p.discard.size() <= LEAST:
				return false
			for pile: Array in [p.discard, p.deck, p.hand]:
				var i := pile.find(card)
				if i >= 0:
					pile.remove_at(i)
					if not p.all_cards().has(card):
						p.upgrades.erase(card)
					return true
	return false


func _nation(pid: int) -> Dictionary:
	return s.v66["nations"][pid]
