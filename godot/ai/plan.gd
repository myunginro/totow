## The computer's round: which cards, builds and courtings to fit into its Energy and Works together. Works left
## over are lost, except what open projects can take, so only that much of them counts. Anything whose Works are
## short may be opened as a project instead: goods now, labour later.
extends RefCounted

const Needs := preload("res://ai/needs.gd")

## "mouths" and the "run:" entries are not goods: units the Grain can still feed, and how much more of each good
## new units may take at every Upkeep.
const KEYS := ["works", "gold", "Grain", "Materiel", "Luxuries", "Fuel", "mouths",
	"run:gold", "run:Grain", "run:Materiel", "run:Luxuries", "run:Fuel"]


## Plan, carry the plan out, and plan again with what it drew or could not do.
static func turn(c: Dictionary) -> void:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var cache := {}
	var failed := {}
	var cards := true
	# labour of orders that replay after the builds
	var held_works := 0
	for pass_no in 4:
		Needs.reckon(c)
		var groups: Array = []
		if cards:
			groups = _groups(c, cache, failed)
		else:
			_builds(c, groups, failed)
		var best := _best(c, groups)
		if best.is_empty():
			break
		# what brings resources goes first, so the rest can be paid
		# and projects last: this round's Works go to what is paid at once
		best.sort_custom(func(a, b):
			if a["as_project"] != b["as_project"]:
				return b["as_project"]
			return a["brings"] > b["brings"] if a["brings"] != b["brings"] else a["value"] > b["value"])
		var held: Array = p.hand.duplicate()
		var before := failed.size()
		for item in best:
			# Expansion replays after developing and building: a project that would then find the Works it left
			# unspent would be paid outright, and the expansion would fail
			var short: int = int(item["need"][0]) - int(p.works)
			if item["as_project"] and short > 0 and short <= held_works:
				failed[item["id"]] = true
				continue
			var works: float = p.works
			if rules.order(p, item["kind"], item["args"]):
				if item["args"].get("action", "") in ["expand", "voyage"]:
					held_works += int(works - p.works)
				held.erase(item["args"].get("card", ""))
			else:
				failed[item["id"]] = true
		# the hand is worth another look only for cards just drawn, or orders that did not go through;
		# leftover Works may still build
		cards = failed.size() > before or not p.hand.all(func(x): return held.has(x))
	_soak(c, held_works)


# ================================================================== what could be done
## `later` is its worth if opened as a project, when it can be (else below zero).
static func _item(c: Dictionary, kind: String, args: Dictionary, value: float, energy: int, price: Dictionary,
		gives: Dictionary, later := -INF) -> Dictionary:
	var noise := float(c["d"]["noise"])
	var bill := {}
	for k in price:
		if k != "works":
			bill[k] = price[k]
	var paid: float = Cpu.worth(c, bill)
	var luck: float = c["rng"].randf_range(1.0 - noise, 1.0 + noise)
	var v: float = (value - paid) * luck
	var need := PackedFloat32Array()
	var got := PackedFloat32Array()
	var brings := 0.0
	for k in KEYS:
		need.append(float(price.get(k, 0)))
		got.append(float(gives.get(k, 0)))
		brings += float(gives.get(k, 0))
	for t in args.get("arg", {}).get("units", []):
		if not c["rules"].war.unit(t).get("sea", false):
			need[KEYS.find("mouths")] += 1.0
		var upkeep: Dictionary = c["rules"].war.running(t)
		for k in upkeep:
			need[KEYS.find("run:" + k)] += upkeep[k]
	var extra := int(gives.get("energy", 0))
	# Energy first: what it pays for comes after
	brings += extra * 100.0
	return {"kind": kind, "args": args, "id": var_to_str([kind, args]), "value": v, "energy": energy, "need": need,
		"got": got, "brings": brings, "extra": extra, "as_project": false,
		"later": (later - paid) * luck if later > 0.0 else -INF, "card": args.get("card", ""), "eats": [], "stores": 0,
		"austere": false, "musters": args.get("arg", {}).has("units")}


## One group per card in hand, build, court or wonder; at most one item of a group can be done.
static func _groups(c: Dictionary, cache: Dictionary, failed: Dictionary) -> Array:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var out: Array = []
	for card in p.hand:
		if not cache.has(card):
			cache[card] = Cpu.options(c, card)
		var kinds := {}
		for play in cache[card]:
			var check := _check(c, cache, play)
			var why: String = check["why"]
			# short of resources or Energy is for the plan to solve; anything else is not
			if why != "" and not (why.begins_with("You can't pay") or why.begins_with("Can't pay") or why == "Not enough Energy."):
				continue
			var args := {"card": card, "action": play["action"], "arg": play["arg"].duplicate()}
			args["arg"].erase("see")
			var later := -INF
			var works := int(check["price"].get("works", 0))
			if works > 0 and c["slots"] > 0 and _develops(play):
				var rounds := Needs.wait(c, maxi(works, int(p.works) + 1))
				if Needs.in_time(c, rounds) > 0.0:
					later = Cpu.play_value(c, play.merged({"wait": rounds}))
			var item := _item(c, "play", args, Cpu.play_value(c, play), int(check["cost"]), check["price"], Cpu.yields(c, play),
					later)
			# cards whose worth is in what becomes of the Energy left over
			if play["action"] == "card":
				var e: Dictionary = rules.card_effect(p, card.substr(2))
				item["stores"] = int(e.get("store", 0))
				item["austere"] = e.has("austerity")
			if failed.has(item["id"]) or (item["value"] < float(c["w"]["min_value"]) and item["brings"] <= 0.0 \
					and item["stores"] == 0 and not item["austere"]):
				continue
			# the best of each action, the cheapest in Works, and the best that can be paid at once; a court card
			# keeps its best at each price in Energy
			var key: String = play["action"] + (str(item["energy"]) if play["action"] == "card" else "")
			if not kinds.has(key):
				kinds[key] = [item, item, {}]
			else:
				if item["value"] > kinds[key][0]["value"]:
					kinds[key][0] = item
				if item["need"][0] < kinds[key][1]["need"][0]:
					kinds[key][1] = item
			if why == "" and not check["project"] and (kinds[key][2].is_empty() or item["value"] > kinds[key][2]["value"]):
				kinds[key][2] = item
		var items: Array = []
		for key in kinds:
			var had := {}
			for item in kinds[key]:
				if not item.is_empty() and not had.has(item["id"]):
					had[item["id"]] = true
					items.append(item)
		items.sort_custom(func(a, b): return a["value"] + a["brings"] > b["value"] + b["brings"])
		if not items.is_empty():
			out.append(items.slice(0, 6 if card.begins_with("C:") else 5))
	_bend(c, out, failed)
	_courts(c, out, failed)
	_builds(c, out, failed)
	return out


## Requisition and Cabinet Reshuffle discard other cards, so they are priced after the rest of the hand: an item
## `eats` the cards it discards and the search gives up whatever they would have done.
static func _bend(c: Dictionary, out: Array, failed: Dictionary) -> void:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var best := {}
	for group in out:
		var card: String = group[0]["card"]
		best[card] = maxf(float(best.get(card, 0.0)), _top(group))
	var done := {}
	for card in p.hand:
		if done.has(card) or not card.begins_with("C:") or card.begins_with("C:" + rules.RITE):
			continue
		done[card] = true
		var e: Dictionary = rules.card_effect(p, card.substr(2))
		if not e.has("refund") and not e.has("cycle"):
			continue
		var rest: Array = p.hand.filter(func(x): return not x.begins_with("I:"))
		rest.erase(card)
		var items: Array = []
		if e.has("refund"):
			# the dearest cards nobody would miss
			var seen := {}
			var gone: Array = []
			for other in rest:
				if not seen.has(other) and rules.card_cost(p, other, "") > 0:
					seen[other] = true
					gone.append(other)
			gone.sort_custom(func(a, b): return rules.card_cost(p, a, "") * 10.0 - float(best.get(a, 0.0)) \
					> rules.card_cost(p, b, "") * 10.0 - float(best.get(b, 0.0)))
			for other in gone.slice(0, 3):
				var args := {"card": card, "action": "card", "arg": {"discard": other}}
				var check: Dictionary = rules.check_play(p, card, "card", args["arg"])
				if check["why"] == "":
					var value: float = Needs.worth_in(c, e.get("gain", {})) + _discard_pays(c, other)
					var item := _item(c, "play", args, value, int(check["cost"]), check["price"],
							{"energy": rules.card_cost(p, other, "")})
					item["eats"] = [other]
					items.append(item)
		else:
			var gone: Array = rest.filter(func(x): return float(best.get(x, 0.0)) < float(c["w"]["cycle_keep"]))
			gone = gone.slice(0, maxi(0, int(rules.q["draw_max"]) - p.drawn))
			if gone.is_empty():
				continue
			var args := {"card": card, "action": "card", "arg": {"discards": gone}}
			var check: Dictionary = rules.check_play(p, card, "card", args["arg"])
			if check["why"] == "":
				var value := gone.size() * float(c["w"]["cycle"])
				for other in gone:
					value += _discard_pays(c, other)
				var item := _item(c, "play", args, value, int(check["cost"]), check["price"], {})
				item["eats"] = gone
				items.append(item)
		items = items.filter(func(x): return not failed.has(x["id"]))
		if not items.is_empty():
			out.append(items)


## What a card pays for being thrown away.
static func _discard_pays(c: Dictionary, card: String) -> float:
	if not card.begins_with("C:"):
		return 0.0
	return Needs.worth_in(c, c["rules"].card_effect(c["p"], card.substr(2)).get("when_discarded", {}))


## May this play be opened as a project?
static func _develops(play: Dictionary) -> bool:
	return play["action"] == "develop" or (play["action"] == "card" and play["arg"].has("region"))


## rules.check_play, asked once a turn where the answer is the same for every target: settlers' and ships'
## routes are slow to trace.
static func _check(c: Dictionary, cache: Dictionary, play: Dictionary) -> Dictionary:
	var action: String = play["action"]
	if not action in ["expand", "voyage"]:
		return c["rules"].check_play(c["p"], play["card"], action, play["arg"])
	var key: String = play["card"] + "|" + action
	if not cache.has(key):
		cache[key] = c["rules"].check_play(c["p"], play["card"], action, play["arg"])
	return cache[key]


static func _courts(c: Dictionary, out: Array, failed: Dictionary) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var magic: Dictionary = Content.table("MAGIC")
	if rules.veil == null or not rules.veil.can_use_magic(p) or rules.veil.allied_circles(p).size() >= int(magic["max_allied"]):
		return
	for tid in rules.veil.circles():
		var circle: Dictionary = s.T[tid]["circle"]
		if rules.owner_of(tid) != p.pid or not circle["found"] or int(circle["favour"].get(p.pid, 0)) >= int(magic["allied_at"]):
			continue
		var demand: Dictionary = Content.table("CIRCLES4")[circle["name"]]["demand"]
		var value := float(c["w"]["court"])
		var price := {}
		for k in demand:
			if k == "disorder":
				value -= float(Cpu.ai("issue")["Disorder"])
			elif k == "unit":
				value -= float(c["w"]["unit_free"])
			elif k == "reputation":
				value -= Cpu.price(c, k) * float(demand[k])
			else:
				price[k] = demand[k]
		var item := _item(c, "court", {"tid": tid}, value, int(magic["court_energy"]), price, {})
		if not failed.has(item["id"]) and item["value"] > 0.0:
			out.append([item])


## Forts, rail, roads, Wilds and wonders: no Energy, only Works and goods.
static func _builds(c: Dictionary, out: Array, failed: Dictionary) -> void:
	var found: Array = []
	var best := {}
	for item in _sites(c, failed):
		if item["kind"] == "restore":
			found.append(item)
			continue
		var what: String = item["args"]["what"]
		if not best.has(what) or item["value"] > best[what]["value"]:
			best[what] = item
	found.append_array(best.values())
	found.sort_custom(func(a, b): return a["value"] > b["value"])
	for item in found.slice(0, 4):
		out.append([item])


## Every build and restoring worth something. `spare`: labour would else be lost, so a quiet border may be walled.
static func _sites(c: Dictionary, failed: Dictionary, spare := false) -> Array:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var w: Dictionary = c["w"]
	var found: Array = []
	for tid in s.wonders:
		if rules.won.holder(tid) != p.pid or not s.wonders[tid]["found"] or s.wonders[tid]["restored"]:
			continue
		var check: Dictionary = rules.won.check_restore(p, tid)
		if check["why"] != "" and not check["why"].begins_with("You can't pay"):
			continue
		var value := Cpu.point(c) + float(w["restore"])
		var rounds := Needs.wait(c, maxi(int(check["price"].get("works", 0)), int(p.works) + 1))
		var later: float = value * Needs.in_time(c, rounds) if c["slots"] > 0 else -INF
		var item := _item(c, "restore", {"tid": tid}, value, 0, check["price"], {}, later)
		if not failed.has(item["id"]) and item["value"] > 0.0:
			found.append(item)
	var lands: Array = rules.territories_of(p.pid)
	lands.sort()
	var types: Array = lands.map(func(t): return s.TTYPE.get(t, ""))
	var trader: bool = types.has("Market Town") or types.has("Harbour")
	for tid in lands:
		for what in ["fort", "rail", "road", "wilds"]:
			var args := {"what": what, "tid": tid}
			var v := 0.0
			match what:
				"fort":
					if c["threat"].has(tid):
						v = float(w["fort"])
					elif spare and _on_border(c, tid):
						v = float(w["fort_border"])
				"rail":
					v = float(w["rail"]) * (1.5 if p.focus == "build" else 1.0) + Cpu.estates_value(c, [["rail_built", {"tid": tid}]])
					# cold rail is no use, and each one laid burns more
					if Needs.coming(c, "Fuel") <= int(c["fuel"]["need"]):
						continue
				"road":
					if s.mhex.hexes_of.get(tid, []).any(func(i): return s.road.has(i) or s.rail.has(i)):
						continue
					v = float(w["road"])
				"wilds":
					if s.TTYPE.get(tid, "") != "Wilds":
						continue
					var rich := -1.0
					for into in Content.table("TYPES")["Wilds"]["into"].get(s.TT.get(tid, "plains"), []):
						var yearly := Needs.yearly(c, Content.table("TYPES")[into].get("out", {}))
						# a town can wait while the nation wants bread
						if into == "Market Town" and not trader and c["want_grain"] == 0:
							yearly += float(w["market_town"])
						if yearly > rich:
							rich = yearly
							args["into"] = into
					v = float(w["wilds"]) + rich * float(w["output"]) * maxf(0.0, c["horizon"] - 1)
			if v <= 0.0 or rules.why_no_build(p, what, tid, args.get("into", "")) != "":
				continue
			var price: Dictionary = rules.build_cost(p, what)
			var rounds := Needs.wait(c, maxi(int(price.get("works", 0)), int(p.works) + 1))
			var later: float = v * Needs.in_time(c, rounds) if c["slots"] > 0 and what in ["fort", "wilds"] else -INF
			var item := _item(c, "build", args, v, 0, price, {}, later)
			if not failed.has(item["id"]) and item["value"] > 0.0:
				found.append(item)
	return found


## Is another nation or kingdom next door?
static func _on_border(c: Dictionary, tid: String) -> bool:
	var rules = c["rules"]
	return c["s"].T[tid]["adj"].keys().any(func(u): return rules.ter.holder(u) != null and rules.owner_of(u) != c["p"].pid)


## Labour nothing has claimed is lost at Upkeep, so build with it, or begin a project that will take it: the best
## such thing, one after another. `held` is labour that orders replayed after the builds still need.
static func _soak(c: Dictionary, held: int) -> void:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var failed := {}
	for n in 12:
		Needs.reckon(c)
		var idle: int = int(p.works) - int(c["open"])
		if idle <= 0:
			return
		var best := {}
		var top := 0.0
		for item in _sites(c, failed, true):
			var works := int(item["need"][0])
			var v: float = item["value"]
			if works > int(p.works):
				# a project: only if it will still be one when the orders are replayed, and finishes in time
				if works <= int(p.works) + held:
					continue
				v = item["later"]
			if v > top and _can_cover(c, item):
				top = v
				best = item
		if best.is_empty() or not rules.order(p, best["kind"], best["args"]):
			if best.is_empty():
				return
			failed[best["id"]] = true


## Are the goods of this build at hand?
static func _can_cover(c: Dictionary, item: Dictionary) -> bool:
	for k in range(1, KEYS.size()):
		if item["need"][k] > 0.0 and item["need"][k] > Needs.spendable(c, KEYS[k]):
			return false
	return true


# ================================================================== choosing
## The set of items worth most that the Energy and the purse can cover.
static func _best(c: Dictionary, groups: Array) -> Array:
	var p: PlayerState = c["p"]
	var have := PackedFloat32Array()
	for k in KEYS:
		if k == "works":
			have.append(p.works)
		elif k == "mouths":
			have.append(Needs.mouths(c))
		elif k.begins_with("run:"):
			have.append(Needs.headroom(c, k.substr(4)))
		else:
			have.append(Needs.spendable(c, k))
	var left := float(c["w"]["project_works"])
	var rules = c["rules"]
	# cards that give Energy are weighed before what they pay for
	groups.sort_custom(func(a, b):
		var x: bool = a.any(func(i): return i["extra"] > 0)
		return x if x != b.any(func(i): return i["extra"] > 0) else _top(a) > _top(b))
	# the most that the groups from i on could still add, in value and in Works
	var more := PackedFloat32Array()
	var works := PackedFloat32Array()
	more.resize(groups.size() + 1)
	works.resize(groups.size() + 1)
	for i in range(groups.size() - 1, -1, -1):
		var gain := 0.0
		for item in groups[i]:
			gain = maxf(gain, item["got"][0] - item["need"][0])
		more[i] = more[i + 1] + maxf(0.0, _top(groups[i]))
		works[i] = works[i + 1] + gain
	# the most that Energy left over could be worth
	var spare := 0.0
	var eating := false
	for group in groups:
		if group.any(func(i): return i["stores"] > 0):
			spare += group[0]["stores"] * float(c["w"]["stored"])
		if group.any(func(i): return i["austere"]):
			spare += Cpu.price(c, "energy") * float(c["w"]["austerity"])
		eating = eating or group.any(func(i): return not i["eats"].is_empty())
	var held := {}
	for card in p.hand:
		held[card] = int(held.get(card, 0)) + 1
	var limit: int = rules.won.effect(p.pid, "card_limit") if rules.won != null else 0
	var st := {"have": have, "start": have.duplicate(), "picked": [], "best": [], "groups": groups, "left": left,
		"more": more, "works": works, "nodes": 0, "demand": float(c["open"]), "slots": int(c["slots"]),
		"score": 0.0001 + minf(have[0], float(c["open"])) * left, "spare": spare, "eating": eating, "held": held,
		"used": {}, "spend": int(rules.q["energy_max_spent"]) - p.energy_spent,
		"cards": limit - p.cards_played if limit > 0 else 99,
		"stored": float(c["w"]["stored"]), "austerity": Cpu.price(c, "energy") * float(c["w"]["austerity"])}
	_search(st, 0, p.energy, 0.0)
	return st["best"].duplicate()


static func _top(group: Array) -> float:
	var v := -999.0
	for item in group:
		v = maxf(v, item["value"])
	return v


## Nothing the picked set spends may be overdrawn; a store already short of the next meal stays untouched.
static func _affordable(st: Dictionary) -> bool:
	var have: PackedFloat32Array = st["have"]
	for k in have.size():
		if have[k] < -0.001 and (st["start"][k] >= 0.0 or st["picked"].any(func(x): return x["need"][k] > 0.0)):
			return false
	return true


## What unspent Energy is worth to the picked set.
static func _left_over(st: Dictionary, energy: int) -> float:
	var stores := 0
	var austere := false
	var mustered := false
	for item in st["picked"]:
		stores = maxi(stores, item["stores"])
		austere = austere or item["austere"]
		mustered = mustered or item["musters"]
	var v := mini(stores, maxi(0, energy)) * float(st["stored"])
	if austere and not mustered:
		v += float(st["austerity"])
	return v


## May this item still be taken: Energy, the round's spending and card limits, and no card both used and thrown away.
static func _open(st: Dictionary, item: Dictionary, energy: int) -> bool:
	if item["energy"] > energy or item["energy"] > st["spend"] or (item["card"] != "" and st["cards"] <= 0):
		return false
	if st["eating"] and item["card"] != "":
		var used: Dictionary = st["used"]
		var need := {item["card"]: 1}
		for x in item["eats"]:
			need[x] = int(need.get(x, 0)) + 1
		for x in need:
			if int(used.get(x, 0)) + need[x] > int(st["held"].get(x, 0)):
				return false
	return true


static func _take(st: Dictionary, item: Dictionary, n: int) -> void:
	st["spend"] -= item["energy"] * n
	if item["card"] == "":
		return
	st["cards"] -= n
	if st["eating"]:
		var used: Dictionary = st["used"]
		used[item["card"]] = int(used.get(item["card"], 0)) + n
		for x in item["eats"]:
			used[x] = int(used.get(x, 0)) + n


static func _search(st: Dictionary, i: int, energy: int, value: float) -> void:
	st["nodes"] += 1
	if st["nodes"] > 6000 or value + st["more"][i] + st["spare"] + maxf(0.0, st["have"][0] + st["works"][i]) * st["left"] \
			<= st["score"]:
		return
	var groups: Array = st["groups"]
	if i == groups.size():
		var score: float = value + clampf(st["have"][0], 0.0, st["demand"]) * st["left"]
		if st["spare"] > 0.0:
			score += _left_over(st, energy)
		if score > st["score"] and _affordable(st):
			st["score"] = score
			st["best"] = st["picked"].duplicate()
		return
	for item in groups[i]:
		if not _open(st, item, energy):
			continue
		var before: PackedFloat32Array = st["have"].duplicate()
		var have: PackedFloat32Array = st["have"]
		for k in have.size():
			have[k] += item["got"][k] - item["need"][k]
		st["have"] = have
		st["picked"].append(item)
		_take(st, item, 1)
		_search(st, i + 1, energy - item["energy"] + item["extra"], value + item["value"])
		st["picked"].pop_back()
		# the same as a project: its Works are not spent now, and leftovers have somewhere to go
		if item["later"] > 0.0 and st["slots"] > 0:
			var labour: float = item["need"][0]
			have = st["have"]
			have[0] += labour
			st["have"] = have
			var project: Dictionary = item.duplicate()
			project["as_project"] = true
			st["picked"].append(project)
			st["slots"] -= 1
			st["demand"] += labour
			_search(st, i + 1, energy - item["energy"] + item["extra"], value + item["later"])
			st["demand"] -= labour
			st["slots"] += 1
			st["picked"].pop_back()
		_take(st, item, -1)
		st["have"] = before
	_search(st, i + 1, energy, value)
