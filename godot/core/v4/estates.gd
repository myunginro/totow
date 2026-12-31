## Estates: favour, likes and hates, objectives with branching rewards, neglect, grievances and patronage.
extends RefCounted

const Names := preload("res://ui/names.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


func _t() -> Dictionary:
	return Content.table("ESTATES")


func data(estate: String) -> Dictionary:
	return Content.table("ESTATES4")[estate]


func setup() -> void:
	for p in s.players:
		for e in p.estates:
			p.favour[e] = int(_t()["start"])
			p.objectives[e] = {"id": data(e)["tree"]["root"], "progress": 0}
			p.estate_log[e] = {"rose": 0, "liked": -1, "done": -1, "fourth": false, "five": false}
			# a homeland that already meets the first objective is asked for one more
			var node: Dictionary = data(e)["tree"]["nodes"][p.objectives[e]["id"]]
			var have := progress(p, p.objectives[e], node["need"])
			if have >= int(node["need"]["n"]):
				p.objectives[e]["n"] = have + 1


## How many an objective asks for, and its text with that number in it.
func goal(obj: Dictionary, node: Dictionary) -> int:
	return int(obj.get("n", node["need"]["n"]))


func goal_text(obj: Dictionary, node: Dictionary) -> String:
	return String(node["text"]).replace(str(int(node["need"]["n"])), str(goal(obj, node)))


# ------------------------------------------------------------------ favour
func mood(p: PlayerState, estate: String) -> String:
	return _t()["moods"][int(p.favour[estate])]


func has_patronage(p: PlayerState, estate: String) -> bool:
	return int(p.favour.get(estate, 0)) == int(_t()["max"])


## The sum of effect `key` over p's Devoted estates (patronage) and Rebellious ones (their penalty).
func effect(p: PlayerState, key: String) -> int:
	var n := 0
	for e in p.estates:
		if has_patronage(p, e):
			n += int(data(e)["patronage"]["effect"].get(key, 0))
		elif int(p.favour.get(e, int(_t()["start"]))) == 0:
			n += int(data(e)["grievance"]["rebellious"].get(key, 0))
	return n


## A rise at the top still counts against neglect. `why`: the event, "goal" or "neglect", for what the estate then says.
func rise(p: PlayerState, e: String, why := "") -> void:
	p.estate_log[e]["why"] = why
	p.estate_log[e]["rose"] = s.turn
	if has_patronage(p, e):
		return
	p.favour[e] += 1
	_mark_patronage(p)
	if has_patronage(p, e) and not _t()["common"].has(e) and not p.estate_log[e]["five"]:
		p.estate_log[e]["five"] = true
		p.kept["Estates"] = int(p.kept.get("Estates", 0)) + int(_t()["own_points"])
		s.emit("estate", {"pid": p.pid, "text": "The %s of %s are Devoted: %d points" % [e, p.civ, _t()["own_points"]]})


func fall(p: PlayerState, e: String, why := "") -> void:
	p.estate_log[e]["why"] = why
	if p.favour[e] <= 0:
		return
	var fickle: bool = rules.won != null and rules.won.effect(p.pid, "favour_fast") > 0      # a relic's price
	var was: int = p.favour[e]
	p.favour[e] = maxi(0, was - (2 if fickle else 1))
	_mark_patronage(p)
	if was > 1 and p.favour[e] <= 1:
		rules.iss.add(p, "Estate Grievance", e)


func _mark_patronage(p: PlayerState) -> void:
	p.patronage = p.estates.filter(func(e): return has_patronage(p, e))


# ------------------------------------------------------------------ likes, hates and progress
func on_event(kind: String, pid: int, info: Dictionary) -> void:
	var p: PlayerState = s.players[pid]
	if kind == "deal_with_hated":
		_hated_deal(p)
	for e in p.estates:
		if not p.favour.has(e):
			return
		var d := data(e)
		if _hears(d["hate"], kind, info):
			fall(p, e, kind)
		if _hears(d["like"], kind, info) and p.estate_log[e]["liked"] != s.turn:
			p.estate_log[e]["liked"] = s.turn
			rise(p, e, kind)
		var obj: Dictionary = p.objectives[e]
		if obj["id"] != "":
			var need: Dictionary = d["tree"]["nodes"][obj["id"]]["need"]
			if need["check"] == "event" and need["event"] == kind and _matches(need.get("match", {}), info):
				obj["progress"] += int(info.get(need["sum"], 0)) if need.has("sum") else 1
	_check_objectives(p)


## A deal with a hated nation that no army backs: the Crown, else the nation's own estate, takes it badly.
func _hated_deal(p: PlayerState) -> void:
	var own: Array = p.estates.filter(func(e): return not _t()["common"].has(e))
	var e: String = "Crown" if p.estates.has("Crown") else ("" if own.is_empty() else own[0])
	if p.favour.has(e) and p.estate_log[e].get("hated", -1) != s.turn:
		p.estate_log[e]["hated"] = s.turn
		fall(p, e, "deal_with_hated")


## Does a like or hate listen to this event?
func _hears(spec: Dictionary, kind: String, info: Dictionary) -> bool:
	var events: Variant = spec["event"]
	var heard: bool = events.has(kind) if events is Array else events == kind
	return heard and _matches(spec.get("match", {}), info) and _matches(spec.get("only", {}).get(kind, {}), info)


func _matches(want: Dictionary, info: Dictionary) -> bool:
	for k in want:
		if k == "min":
			for field in want[k]:
				if int(info.get(field, 0)) < int(want[k][field]):
					return false
		elif k == "every":
			for field in want[k]:
				var n := int(info.get(field, 0))
				if n <= 0 or n % int(want[k][field]) != 0:
					return false
		elif k == "goods":
			if not want[k].any(func(g): return info.get(k, []).has(g)):
				return false
		elif want[k] is Array:
			if not want[k].has(info.get(k)):
				return false
		elif info.get(k) != want[k]:
			return false
	return true


## How far p is with an objective's need.
func progress(p: PlayerState, obj: Dictionary, need: Dictionary) -> int:
	match need["check"]:
		"event":
			return int(obj["progress"])
		"territories":
			return rules.territories_of(p.pid).size()
		"regions":
			return s.owned(p.pid).size()
		"own_type":
			return rules.territories_of(p.pid).filter(func(t): return need["types"].has(s.TTYPE.get(t, ""))).size()
		"makes":
			# what the land and its buildings give a round
			return rules.territories_of(p.pid).reduce(func(n, t): return n + int(rules.dev.raw_output(t).get(need["good"], 0)), 0)
		"developed":
			var goods: Array = need["goods"]
			return rules.territories_of(p.pid).filter(func(t): return _developed(t) and (goods.is_empty() or goods.any(func(g): return rules.dev.makes(t, g)))).size()
		"coast":
			return rules.territories_of(p.pid).filter(_coastal).size()
		"big_towns":
			return rules.territories_of(p.pid).filter(func(t): return not s.occ.has(t) and rules.ppl.count(t) >= int(rules.ppl.num("big_town"))).size()
		"routes":
			return rules.active_routes(p).size()
		"treaties":
			var signed := ["Non-aggression", "Open Border"]
			return s.treaties.filter(func(t): return signed.has(t["kind"]) and (t["a"] == p.pid or t["b"] == p.pid)).size()
		"units":
			return _count(s.armies, p.pid, "units")
		"ships":
			return _count(s.fleets, p.pid, "ships")
		"have":
			var key: String = need["key"]
			return int(p.get(key) if key in ["gold", "reputation"] else p.stock.get(key, 0.0))
	push_error("unknown objective check: " + str(need["check"]))
	return 0


func _count(groups: Array, pid: int, what: String) -> int:
	var n := 0
	for g in groups:
		if g["owner"] == pid:
			n += g[what].size()
	return n


func _developed(tid: String) -> bool:
	return s.prebuilt.has(tid) or not rules.dev.built(tid).is_empty()


func _coastal(tid: String) -> bool:
	if s.regions[s.T[tid]["h"]]["seas"].is_empty():
		return false
	var mh: MiniHex = s.mhex
	for i in mh.hexes_of.get(tid, []):
		for k in MiniHex.neighbours(mh.keys[i]):
			if mh.index.has(k) and mh.water[mh.index[k]] == 1:
				return true
	return false


## Each estate grants at most one objective a round.
func _check_objectives(p: PlayerState) -> void:
	for e in p.estates:
		var obj: Dictionary = p.objectives[e]
		if obj["id"] == "" or p.estate_log[e]["done"] == s.turn:
			continue
		var node: Dictionary = data(e)["tree"]["nodes"][obj["id"]]
		if progress(p, obj, node["need"]) >= goal(obj, node):
			_complete(p, e, node)


func _complete(p: PlayerState, e: String, node: Dictionary) -> void:
	p.estate_log[e]["done"] = s.turn
	# nothing counts toward the next objective until a reward has named it
	p.objectives[e] = {"id": "", "progress": 0}
	s.emit("estate", {"pid": p.pid, "private": true, "text": "%s: objective met for the %s (%s)" % [p.civ, e, node["text"]]})
	rise(p, e, "goal")
	var options := _offers(p, e, node)
	if p.is_cpu:
		_take(p, e, _cpu_pick(options))
	else:
		p.pending.append({"kind": "reward", "options": options, "ctx": {"estate": e}})


# ------------------------------------------------------------------ rewards
## The node's three rewards, one made uncommon at Loyal and one rare at Devoted.
func _offers(p: PlayerState, e: String, node: Dictionary) -> Array:
	var out: Array = node["rewards"].duplicate(true)
	if p.favour[e] >= 4:
		out[2] = _swap(out[2], data(e)["uncommon"])
	if has_patronage(p, e):
		out[1] = _swap(out[1], data(e)["rare"])
	for i in out.size():
		if rules.has_v65_rules():
			out[i] = _order_reward(out[i])
		if not _possible(p, e, out[i]):
			var fallback := {"Materiel": 2} if rules.has_v65_rules() else {"works": 4}
			out[i] = _swap(out[i], {"type": "res", "res": fallback})
		out[i]["text"] = reward_text(out[i])
	return out


## Estate patronage adds paid capabilities to the order deck.
func _order_reward(reward: Dictionary) -> Dictionary:
	match reward["type"]:
		"energy", "develop":
			return _swap(reward, {"type": "card", "card": "Machine Works Program"})
		"card":
			var card: Dictionary = Content.table("CARDS4").get(reward["card"], {})
			var tags: Array = card.get("tags", [])
			var replacement := "Housing Association"
			if tags.has("war"):
				replacement = "Regimental Commission"
			elif tags.has("routes") or tags.has("harbour"):
				replacement = "Freight Charter"
			elif tags.has("expand"):
				replacement = "Survey Expedition"
			elif tags.has("build"):
				replacement = "Watermill Contract"
			return _swap(reward, {"type": "card", "card": replacement})
		"res":
			var goods: Dictionary = reward["res"]
			if goods.has("works"):
				goods["Materiel"] = int(goods.get("Materiel", 0)) + ceili(int(goods["works"]) / 2.0)
				goods.erase("works")
	return reward


## The better reward leads down the same branch as the one it replaces.
func _swap(old: Dictionary, with: Dictionary) -> Dictionary:
	var out := with.duplicate(true)
	out["next"] = old["next"]
	return out


func _possible(p: PlayerState, e: String, reward: Dictionary) -> bool:
	match reward["type"]:
		"energy":
			return p.favour[e] >= int(_t()["fourth_favour"]) and s.turn >= int(_t()["fourth_round"]) and not p.estate_log.values().any(func(l): return l["fourth"])
		"upgrade":
			return not _upgrade_targets(p).is_empty()
		"remove":
			return not _remove_targets(p).is_empty()
		"develop":
			return not _develop_targets(p).is_empty()
		"unlock":
			return not p.unlocked.has(reward["id"])
	return true


func reward_text(reward: Dictionary) -> String:
	match reward["type"]:
		"res":
			var parts: Array = []
			for k in reward["res"]:
				parts.append("%d %s" % [reward["res"][k], {"gold": "Gold", "works": "Works"}.get(k, k)])
			return " and ".join(parts)
		"card":
			return "Card: " + reward["card"]
		"upgrade":
			return "Upgrade a card" if int(reward["n"]) == 1 else "Upgrade %d cards" % reward["n"]
		"remove":
			return "Remove a card from your deck"
		"develop":
			return "A free development"
		"unlock":
			return "New among your plans: " + reward["id"]
	return "+1 Energy every round, for good"


## A computer takes the lasting gains first.
func _cpu_pick(options: Array) -> Dictionary:
	for type in ["energy", "develop", "card", "upgrade", "res", "unlock", "remove"]:
		for o in options:
			if o["type"] == type:
				return o
	return options[0]


## The answer to a pending reward, or to the second pick it asked for.
func choose(p: PlayerState, _kind: String, opt: Variant, ctx: Dictionary) -> void:
	match ctx.get("act", ""):
		"upgrade":
			if opt != null:
				p.upgrades[opt["card"]] = opt["upgrade"]
				_ask_upgrade(p, int(ctx["left"]) - 1)
		"remove":
			if opt != null:
				rules.remove_card(p, opt["card"])
		"develop":
			if opt != null:
				rules.dev.grant(p, s.regions[opt["region"]])
		_:
			var e: String = ctx["estate"]
			if opt == null:
				# declined: nothing is gained, and the estate moves on down its first branch
				p.objectives[e] = {"id": data(e)["tree"]["nodes"][data(e)["tree"]["root"]]["rewards"][0]["next"], "progress": 0}
			else:
				_take(p, e, opt)


func _take(p: PlayerState, e: String, reward: Dictionary) -> void:
	# the next objective is set first, so what the reward does already counts toward it
	p.objectives[e] = {"id": reward["next"], "progress": 0}
	match reward["type"]:
		"res":
			for k in reward["res"]:
				rules.gain(p, k, int(reward["res"][k]))
		"card":
			p.discard.append("C:" + String(reward["card"]))
		"energy":
			p.estate_log[e]["fourth"] = true
			for c in p.pending:      # it comes once a game: another estate that offers it now gives labour instead
				if c["kind"] == "reward":
					for i in c["options"].size():
						if c["options"][i]["type"] == "energy":
							c["options"][i] = _swap(c["options"][i], {"type": "res", "res": {"works": 4}})
							c["options"][i]["text"] = reward_text(c["options"][i])
		"upgrade":
			_ask_upgrade(p, int(reward["n"]))
		"remove":
			_ask(p, "card", _remove_targets(p), {"act": "remove"})
		"develop":
			_ask(p, "reward", _develop_targets(p), {"act": "develop"})
		"unlock":
			_unlock(p, reward["id"])


## A second pick: a person gets it next, a computer takes the first.
func _ask(p: PlayerState, kind: String, options: Array, ctx: Dictionary) -> void:
	if options.is_empty():
		return
	ctx["module"] = "est"
	if p.is_cpu:
		choose(p, kind, options[0], ctx)
	else:
		p.pending.push_front({"kind": kind, "options": options, "ctx": ctx})


func _ask_upgrade(p: PlayerState, left: int) -> void:
	if left > 0:
		_ask(p, "card", _upgrade_targets(p), {"act": "upgrade", "left": left})


func _cards(p: PlayerState) -> Array:
	var out: Array = []
	for c in p.all_cards():
		if not out.has(c) and not c.begins_with("I:"):
			out.append(c)
	out.sort()
	return out


## Region cards first: they stay in the deck, so an upgrade on one lasts.
func _upgrade_targets(p: PlayerState) -> Array:
	var cards := _cards(p)
	cards.reverse()
	var out: Array = []
	for c in cards:
		if not p.upgrades.has(c):
			for u in rules.upgrades_for(c):
				out.append({"card": c, "upgrade": u})
	return out


func _remove_targets(p: PlayerState) -> Array:
	return _cards(p).filter(func(c): return c.begins_with("C:")).map(func(c): return {"card": c})


func _develop_targets(p: PlayerState) -> Array:
	var out: Array = []
	if rules.dev == null:
		return out
	for r in s.owned(p.pid):
		if rules.dev.check(p, r, "plans", "", {"free": true})["why"] == "":
			out.append({"region": r["name"], "text": "New plans for %s" % Names.place(r["name"])})
	return out


## From now on it can be among the plans drawn where it suits.
func _unlock(p: PlayerState, id: String) -> void:
	p.unlocked.append(id)


# ------------------------------------------------------------------ Upkeep
## Standing effects, objectives, then every third round the neglect check and the Rebellious estates' trouble.
func upkeep(p: PlayerState) -> void:
	for k in ["gold", "works", "Grain", "Materiel", "Luxuries", "Fuel"]:
		var n := effect(p, "upkeep_" + k)
		if n != 0:
			rules.gain(p, k, n)
	_check_objectives(p)
	var every := int(_t()["neglect_every"])
	if s.turn % every != 0 or s.turn > int(_t()["neglect_last"]):
		return
	# only the estate left waiting longest loses patience, and one that rebels already never sends a second Grievance
	var waiting: Array = p.estates.filter(func(e): return p.estate_log[e]["rose"] <= s.turn - every and p.favour[e] > 0)
	if not waiting.is_empty():
		waiting.sort_custom(func(a, b): return [p.estate_log[a]["rose"], p.estates.find(a)] < [p.estate_log[b]["rose"], p.estates.find(b)])
		fall(p, waiting[0], "neglect")
	for e in p.estates:
		if p.favour[e] == 0 and not p.all_cards().has("I:Estate Grievance@" + e):
			rules.iss.add(p, "Estate Grievance", e)


# ------------------------------------------------------------------ for the interface
## One entry per estate of p, in the nation's order.
func view(p: PlayerState) -> Array:
	var out: Array = []
	for e in p.estates:
		var d := data(e)
		var obj: Dictionary = p.objectives[e]
		var entry := {"estate": e, "favour": p.favour[e], "mood": mood(p, e), "like": d["like"]["text"], "hate": d["hate"]["text"],
			"patronage": d["patronage"]["text"], "patron": has_patronage(p, e), "penalty": d["grievance"]["rebel_text"],
			"objective": "", "progress": 0, "need": 0, "rewards": []}
		if obj["id"] != "":
			var node: Dictionary = d["tree"]["nodes"][obj["id"]]
			entry["objective"] = goal_text(obj, node)
			entry["need"] = goal(obj, node)
			entry["progress"] = mini(progress(p, obj, node["need"]), entry["need"])
			entry["rewards"] = node["rewards"].map(reward_text)
		out.append(entry)
	return out
