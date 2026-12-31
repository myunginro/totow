## The Dispatch: the one pick between rounds. Three cards born of the player's situation, and now and then a
## Market. A person answers through p.pending ("dispatch", "market", "card"); a computer at once.
extends RefCounted

const Names := preload("res://ui/names.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


static func card(name: String) -> Dictionary:
	return Content.table("CARDS4").get(name, {})


## The tags that describe p's situation; cards carrying one are offered more often.
func situation(p: PlayerState) -> Array:
	var out: Array = []
	var types: Array = rules.territories_of(p.pid).map(func(t): return s.TTYPE.get(t, ""))
	if not rules.wars_of(p.pid).is_empty():
		out.append("war")
	if types.has("Harbour"):
		out.append("harbour")
	if float(p.stock.get("Grain", 0.0)) < 2.0:
		out.append("grain_short")
	if rules.ppl.fuel(p)["short"] > 0:
		out.append("fuel_short")
	if rules.territories_of(p.pid).any(func(t): return rules.ppl.count(t) >= rules.ppl.capacity(t)):
		out.append("housing_short")
	if _refugees_near(p):
		out.append("refugees")
	out.append("rich" if p.gold >= 8.0 else ("poor" if p.gold < 3.0 else "expand"))
	if rules.territories_of(p.pid).any(func(t): return s.restless.has(t)):
		out.append("restless")
	if p.all_cards().any(func(c): return c.begins_with("I:")):
		out.append("issue")
	if not rules.active_routes(p).is_empty():
		out.append("routes")
	out.append_array(["build", "intrigue"])      # always of some use
	return out


## Has an old kingdom lost land within reach of p's lately?
func _refugees_near(p: PlayerState) -> bool:
	var reach := {}
	for tid in rules.territories_of(p.pid):
		for u in s.T[tid]["adj"]:
			reach[u] = true
			for v in s.T[u]["adj"]:
				reach[v] = true
	var recent := int(rules.q["refugee_rounds"])
	return reach.keys().any(func(t): return s.turn - int(s.stats.get("fled|" + t, -99)) < recent)


func _rng(p: PlayerState, purpose: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, p.pid, purpose])
	return rng


## One court card name, weighted by rarity and by how well it suits p; none of `have`. `action`: 1 an action card,
## 0 any other, -1 either.
func _draw_card(p: PlayerState, rng: RandomNumberGenerator, have: Array, action := -1) -> String:
	var tags := situation(p)
	var pool: Array = Content.table("CARDS4").keys().filter(func(c): return not have.has(c) and not card(c).get("basic", false) \
		and (rules.has_v65_rules() or not card(c).get("v65_only", false)) \
		and (action < 0 or card(c).has("does") == (action == 1)))
	pool.sort()
	var weights: Array = pool.map(func(c):
		var d := card(c)
		var fit: bool = d["tags"].any(func(t): return tags.has(t))
		return float(rules.q["rarity_weight"][d["rarity"]]) * (float(rules.q["tag_weight"]) if fit else 1.0))
	var total := 0.0
	for w in weights:
		total += w
	var x := rng.randf() * total
	for i in pool.size():
		x -= weights[i]
		if x <= 0.0:
			return pool[i]
	return pool.back()


func size(p: PlayerState) -> int:
	var n := int(rules.q["offer_size"])
	for tid in rules.territories_of(p.pid):
		if not s.restless.has(tid) and not s.occ.has(tid):
			n += int(Content.table("LAND")["places"].get(s.TTYPE.get(tid, ""), {}).get("draft", 0))
	return maxi(1, n + rules.estate_effect(p, "dispatch_plus"))


## This round's news: {"card", "text", "news", "rarity"} options, one of which may be {"market", "news"}.
func offer(p: PlayerState) -> void:
	var rng := _rng(p, "dispatch")
	var out: Array = []
	var have: Array = []
	var n := size(p)
	var market: bool = rng.randf() < float(rules.q["market_chance"]) and n > 1
	var context_slot := -1
	var report := Rules.Survey.next_report(p) if rules.has_v65_rules() else ""
	var context_card := ""
	# one of the cards is always an action card, never the place a Market takes
	var doing := rng.randi_range(0, n - (2 if market else 1))
	if report != "":
		context_card = p.surveys[report]["card"]
		context_slot = 1 if doing == 0 and n - int(market) >= 2 else 0
		p.surveys[report]["offered"] = true
	elif rules.has_v65_rules() and n - int(market) >= 2 and not p.all_cards().has("C:Housing Association") \
		and situation(p).has("housing_short") and not Rules.Industry.targets(rules, p, "Workers’ Housing").is_empty():
		context_card = "Housing Association"
		context_slot = 1 if doing == 0 else 0
	for i in n:
		var excluded := have + [context_card] if context_slot >= 0 else have
		var c := context_card if i == context_slot else _draw_card(p, rng, excluded, 1 if i == doing else 0)
		var news: String = card(c)["news"]
		if i == context_slot and report != "":
			news = "The survey of %s brings an offer." % Names.territory(s, report)
		have.append(c)
		out.append({"card": c, "text": card(c)["text"], "news": news, "rarity": card(c)["rarity"]})
	if market:
		var kinds: Array = Content.table("MARKET").keys()
		var k: String = kinds[rng.randi_range(0, kinds.size() - 1)]
		out[n - 1] = {"market": k, "news": Content.table("MARKET")[k]["news"]}
	var pick = rules.decide(p, "dispatch", out, {"module": "disp"})
	if p.is_cpu:
		take(p, pick)


## Take one of the offered cards, open the Market, or (any other index) skip for Gold.
func take(p: PlayerState, opt: Variant) -> void:
	if opt == null:
		rules.gain(p, "gold", int(rules.q["skip_gold"]))
	elif opt.has("card"):
		p.discard.append("C:" + String(opt["card"]))
	else:
		s.emit("market", {"pid": p.pid, "private": true, "text": "%s visits a Market" % p.civ})
		if p.is_cpu:
			_shop(p, market(p))
		else:
			_open(p, market(p))


## A computer buys from the stall until it declines, answering each choice at once.
func _shop(p: PlayerState, wares: Array) -> void:
	for i in wares.size():
		var w: Variant = rules.decide(p, "market", wares, {"module": "disp"})
		if w == null or w["ware"] == "close" or p.gold < int(w["price"]):
			return
		wares.erase(w)
		if w["ware"] == "card":
			buy(p, w)
			continue
		var options := _targets(p, w)
		var opt: Variant = rules.decide(p, "card", options, {"module": "disp", "then": w["ware"]})
		if opt != null:
			_finish(p, {"then": w["ware"], "price": int(w["price"])}, opt)


## Five random wares plus a card removal, as choice options ending in "close".
func market(p: PlayerState) -> Array:
	var rng := _rng(p, "market")
	var price: Dictionary = rules.q["market_prices"]
	var out: Array = []
	var have: Array = []
	var seen := {}
	while out.size() < int(rules.q["market_wares"]):
		var x := rng.randf()
		var ware := "card" if x < 0.6 else ("upgrade" if x < 0.75 else ("dev" if x < 0.9 else "merc"))
		if ware == "card":
			var c := _draw_card(p, rng, have)
			have.append(c)
			out.append({"ware": "card", "card": c, "price": int(price[card(c)["rarity"]]), "text": card(c)["text"]})
		elif not seen.has(ware):
			seen[ware] = true
			out.append({"ware": ware, "price": int(price[ware])})
	out.append({"ware": "remove", "price": int(price["remove"])})
	out.append({"ware": "close"})
	return out


func _open(p: PlayerState, wares: Array) -> void:
	p.pending.push_front({"kind": "market", "options": wares, "ctx": {"module": "disp", "wares": wares}})


## The answer to any of the Dispatch's choices.
func choose(p: PlayerState, kind: String, opt: Variant, ctx: Dictionary) -> void:
	match kind:
		"dispatch":
			take(p, opt)
		"market":
			if opt == null or opt["ware"] == "close":
				return
			var wares: Array = ctx["wares"]
			if p.gold < int(opt["price"]):
				_open(p, wares)
				return
			# the ware leaves the stall unless the purchase needs a second pick and finds none
			if opt["ware"] == "card" or not _targets(p, opt).is_empty():
				wares.erase(opt)
			_open(p, wares)
			buy(p, opt)
		"card":
			if opt != null:
				_finish(p, ctx, opt)


## Pay for a ware; those that need a target ask for it first and take the Gold then.
func buy(p: PlayerState, ware: Dictionary) -> void:
	if p.gold < int(ware["price"]):
		return
	if ware["ware"] == "card":
		rules.pay(p, {"gold": int(ware["price"])})
		p.discard.append("C:" + String(ware["card"]))
		return
	var options := _targets(p, ware)
	if not options.is_empty():
		options.append(null)          # changed one's mind: nothing is paid
		p.pending.push_front({"kind": "card", "options": options, "ctx": {"module": "disp", "then": ware["ware"], "price": int(ware["price"])}})


func _targets(p: PlayerState, ware: Dictionary) -> Array:
	var out: Array = []
	var owned: Array = []
	for c in p.all_cards():
		if not owned.has(c) and not c.begins_with("I:"):
			owned.append(c)
	owned.sort()
	match ware["ware"]:
		"remove":
			for c in owned:
				if c.begins_with("C:"):
					out.append({"card": c})
		"upgrade":
			for c in owned:
				if not p.upgrades.has(c):
					for u in rules.upgrades_for(c):
						out.append({"card": c, "upgrade": u})
		"dev":
			for r in s.owned(p.pid):
				if rules.dev.check(p, r, "plans", "", {"free": true})["why"] == "":
					out.append({"region": r["name"], "text": "New plans for %s" % Names.place(r["name"])})
		"merc":
			if rules.war != null and rules.capital_territory(p) != "":
				for t in rules.war.roster(p, false):
					out.append({"unit": t})
	return out


func _finish(p: PlayerState, ctx: Dictionary, opt: Dictionary) -> void:
	if p.gold < int(ctx["price"]):
		return
	rules.pay(p, {"gold": int(ctx["price"])})
	match ctx["then"]:
		"remove":
			rules.remove_card(p, opt["card"])
		"upgrade":
			p.upgrades[opt["card"]] = opt["upgrade"]
		"dev":
			rules.dev.grant(p, s.regions[opt["region"]])
		"merc":
			rules.war.add_unit(p.pid, rules.capital_territory(p), opt["unit"], true)
