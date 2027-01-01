## The Veil (rulebook v4: Magic): the shared Reserve, magic circles, rites, strain, Rifts and Horrors.
## s.veil is the Reserve. A territory s.T[tid] carries its "circle" {"name", "found", "favour": {pid: n}},
## its "strain", its "rift" {"strength", "age", "target"} and any "storm" called from its circle.
extends RefCounted

const Names := preload("res://ui/names.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


func _q() -> Dictionary:
	return Content.table("MAGIC")


## Fill the Reserve and hide the circles in unclaimed land, away from the wonders.
func setup() -> void:
	var q := _q()
	s.veil = float(q["reserve"]) + float(q["reserve_per_player"]) * s.seats
	var rng := _rng(["circles"])
	var names: Array = Content.table("CIRCLES4").keys()
	var pool: Array = s.T.keys().filter(func(t):
		return s.regions[s.T[t]["h"]]["owner"] < 0 and s.mhex.hexes_of.has(t) and not s.wonders.has(t) \
				and s.regions[s.T[t]["h"]]["kind"] != "city")
	pool.sort()
	var taken := {}
	for k in mini(names.size(), roundi(s.seats * float(q["circles_per_player"]))):
		var free: Array = pool.filter(func(t): return not taken.has(s.T[t]["geo"]))
		if free.is_empty():
			break
		var tid: String = free[rng.randi_range(0, free.size() - 1)]
		var n: int = rng.randi_range(0, names.size() - 1)
		s.T[tid]["circle"] = {"name": names[n], "found": false, "favour": {}}
		names.remove_at(n)
		taken[s.T[tid]["geo"]] = true


# ------------------------------------------------------------------ circles
## The territory where a circle stands, or "".
func circle_at(name: String) -> String:
	for tid in s.T:
		if s.T[tid].get("circle", {}).get("name", "") == name:
			return tid
	return ""


## Every territory with a circle.
func circles() -> Array:
	return s.T.keys().filter(func(t): return s.T[t].has("circle"))


## Find every hidden circle some nation can now see. Call after fog lifts.
func scan() -> void:
	for tid in circles():
		var c: Dictionary = s.T[tid]["circle"]
		if c["found"]:
			continue
		for p in s.players:
			var mem: Dictionary = s.explored.get(p.pid, {})
			if rules.owner_of(tid) == p.pid or s.mhex.hexes_of[tid].any(func(i): return mem.has(s.mhex.keys[i])):
				c["found"] = true
				s.emit("circle", {"pid": p.pid, "text": "%s finds the %s in %s" % [p.civ, c["name"], Names.territory(s, tid)]})
				break


func stance(p: PlayerState) -> String:
	return Content.table("STANCES").get(p.civ, "none")


func can_use_magic(p: PlayerState) -> bool:
	return s.veil > 0.0 and _q()["may_cast"].has(stance(p))


## Circles allied to p: it holds their land and has their favour.
func allied_circles(p: PlayerState) -> Array:
	return circles().filter(func(t):
		return rules.owner_of(t) == p.pid and int(s.T[t]["circle"]["favour"].get(p.pid, 0)) >= int(_q()["allied_at"]))


## A circle named by its territory, its own name, or the region holding it.
func _locate(where) -> String:
	if where is Dictionary:
		for tid in where["terr"]:
			if s.T[tid].has("circle"):
				return tid
		return ""
	if s.T.has(where):
		return where if s.T[where].has("circle") else ""
	return circle_at(where)


## What one visit to a circle costs: its Energy and the resources it demands.
func court_cost(name: String) -> Dictionary:
	var demand: Dictionary = Content.table("CIRCLES4")[name]["demand"]
	var cost := {"works": 1} if rules.has_v65_rules() else {"energy": int(_q()["court_energy"])}
	for key in demand:
		if key != "unit" and key != "disorder":
			cost[key] = int(cost.get(key, 0)) + int(demand[key])
	return cost


## Why p can't court the circle here, or "".
func why_court(p: PlayerState, where) -> String:
	var tid := _locate(where)
	if tid == "" or not s.T[tid]["circle"]["found"]:
		return "That circle is not found yet."
	if s.veil <= 0.0:
		return "The Veil has failed."
	if not _q()["may_cast"].has(stance(p)):
		return "Your nation does not court circles."
	if rules.owner_of(tid) != p.pid:
		return "You must own its territory."
	var c: Dictionary = s.T[tid]["circle"]
	if int(c["favour"].get(p.pid, 0)) >= int(_q()["allied_at"]):
		return "Already your ally."
	if allied_circles(p).size() >= int(_q()["max_allied"]):
		return "You already have %d allied circles." % int(_q()["max_allied"])
	var cost := court_cost(c["name"])
	if not rules.can_pay(p, cost):
		var need: Array = cost.keys().map(func(k): return "%d %s" % [cost[k], k.capitalize()])
		return "You need %s." % ", ".join(need)
	if Content.table("CIRCLES4")[c["name"]]["demand"].has("unit") and _spare_army(p).is_empty():
		return "No army can spare a unit."
	return ""


## Meet a circle's demand: 1 favour. At 2 it allies and gives its Rite card.
func court(p: PlayerState, where) -> bool:
	if why_court(p, where) != "":
		return false
	var tid := _locate(where)
	var c: Dictionary = s.T[tid]["circle"]
	var favour := int(c["favour"].get(p.pid, 0))
	var demand: Dictionary = Content.table("CIRCLES4")[c["name"]]["demand"]
	rules.pay(p, court_cost(c["name"]))
	if demand.has("unit"):
		_give_unit(_spare_army(p))
	if demand.has("disorder"):
		if rules.iss != null:
			rules.iss.add(p, "Disorder", tid)
	c["favour"][p.pid] = favour + 1
	if favour + 1 == int(_q()["allied_at"]):
		var card: String = "C:Rite: " + c["name"]
		for x in s.players:
			for pile in [x.deck, x.hand, x.discard]:
				pile.erase(card)
		p.discard.append(card)
		s.emit("circle", {"pid": p.pid, "text": "%s allies with the %s" % [p.civ, c["name"]]})
	return true


func _spare_army(p: PlayerState) -> Dictionary:
	for a in s.armies:
		if a["owner"] == p.pid and a["units"].size() > 1:
			return a
	return {}


## Hand over the army's weakest unit.
func _give_unit(a: Dictionary) -> void:
	var units: Dictionary = Content.table("UNITS4")
	var low: Dictionary = a["units"][0]
	for u in a["units"]:
		if units[u["t"]]["power"] < units[low["t"]]["power"]:
			low = u
	a["units"].erase(low)


# ------------------------------------------------------------------ rites
## Veil a rite spends.
func rite_veil(over: bool) -> int:
	return int(_q()["rite_veil"]) + (int(_q()["over_veil"]) if over else 0)


## Cast an allied circle's rite. The card's Energy is paid by whoever plays it; this spends the Veil.
## target: an army or fleet id, a territory, a sea or an Issue card, as the circle's "target" says.
func rite(p: PlayerState, where, over: bool = false, target = null) -> bool:
	var tid := _locate(where)
	if tid == "" or not can_use_magic(p) or not allied_circles(p).has(tid) or s.veil < rite_veil(over):
		return false
	var limit := int(_q()["rites_per_round"].get(stance(p), 0))
	var key := "rites_%d_%d" % [p.pid, s.turn]
	if limit > 0 and s.stats.get(key, 0.0) >= limit:
		return false
	var name: String = s.T[tid]["circle"]["name"]
	var effects: Dictionary = Content.table("CIRCLES4")[name]["over" if over else "rite"]
	if not effects.keys().all(func(k): return _can(p, tid, k, int(effects[k]) if k != "gain" else 0, target)):
		return false
	for k in effects:
		_do(p, tid, k, effects[k], target)
	s.stat(key)
	rules.event("rite_cast_in", rules.owner_of(tid), {"tid": tid, "by": p.pid})
	s.emit("rite", {"pid": p.pid, "text": "%s casts the rite of the %s" % [p.civ, name]})
	spend(rite_veil(over))
	var strain := int(_q()["over_strain" if over else "strain"]) - int(rules.won.effect(p.pid, "strain_less"))
	add_strain(tid, maxi(0, strain))
	return true


func _army(id, pid: int) -> Dictionary:
	for a in s.armies:
		if (id is int or id is float) and a["id"] == int(id) and a["owner"] == pid:
			return a
	return {}


func _fleet(id, pid: int) -> Dictionary:
	for f in s.fleets:
		if (id is int or id is float) and f["id"] == int(id) and f["owner"] == pid:
			return f
	return {}


## A rival's territory touching the caster's land.
func _rival_next_door(p: PlayerState, tid) -> bool:
	if not (tid is String) or not s.T.has(tid):
		return false
	var o: int = rules.owner_of(tid)
	return o >= 0 and o != p.pid and s.T[tid]["adj"].keys().any(func(u): return rules.owner_of(u) == p.pid)


## Can this part of a rite do anything with this target?
func _can(p: PlayerState, _tid: String, key: String, n: int, target) -> bool:
	match key:
		"army_edge":
			return not _army(target, p.pid).is_empty()
		"fleet_move":
			return not _fleet(target, p.pid).is_empty()
		"storm":
			return target is String and s.seas.has(target)
		"resolve_issue":
			return target is String and target.begins_with("I:") and p.hand.has(target)
		"close_rift":
			return target is String and s.T.has(target) and s.T[target].has("rift") \
				and s.T[target]["rift"]["strength"] <= int(_q()["small_rift"])
		"calm":
			return n > 1 or (target is String and s.restless.has(target) and rules.owner_of(target) == p.pid)
		"wreck":
			return _rival_next_door(p, target) and not rules.dev.built(target).is_empty()
		"blight":
			return _rival_next_door(p, target)
		"see":
			return target is String and s.T.has(target)
		"heal":
			return n > 2 or (target is String and s.T.has(target) and s.T[target].get("strain", 0) > 0 and rules.owner_of(target) == p.pid)
	return true


func _do(p: PlayerState, tid: String, key: String, value, target) -> void:
	match key:
		"gain":
			for k in value:
				rules.gain(p, k, int(value[k]))
			p.harvest += int(value.get("Grain", 0))      # a card's Grain counts toward growth
		"draw":
			rules.draw(p, int(value))
		"army_edge":
			_army(target, p.pid)["edge"] = int(value)
		"fleet_move":
			_fleet(target, p.pid)["boost"] = int(value)
		"storm":
			s.T[tid]["storm"] = {"sea": target, "turn": s.turn, "pid": p.pid}
		"resolve_issue":
			p.hand.erase(target)
			var issue: PackedStringArray = target.substr(2).split("@")
			if issue[0] == "Disorder" and issue.size() > 1:
				s.restless.erase(issue[1])
			rules.event("issue_resolved", p.pid, {"name": issue[0]})
		"close_rift":
			_close(target, [p.pid])
		"calm":
			for t in (s.restless.keys() if int(value) > 1 else [target]):
				if rules.owner_of(t) == p.pid and not s.T[t].has("rift"):
					s.restless.erase(t)
		"raise":
			_raise(p, tid, int(value))
		"wreck":
			rules.dev.wreck(target)
		"blight":
			s.restless[target] = true
		"see":
			_see(p, target)
		"reveal_wonder":
			rules.won.reveal(p, int(value))
		"heal":
			for t in (s.T.keys() if int(value) > 2 else [target]):
				if rules.owner_of(t) == p.pid and s.T[t].has("strain"):
					s.T[t]["strain"] = maxi(0, s.T[t]["strain"] - int(value))


func _raise(p: PlayerState, tid: String, n: int) -> void:
	for _i in n:
		rules.war.add_unit(p.pid, tid, "Levy")


func _see(p: PlayerState, tid: String) -> void:
	var mem: Dictionary = s.explored.get(p.pid, {})
	for t in [tid] + s.T[tid]["adj"].keys():
		for i in s.mhex.hexes_of.get(t, []):
			mem[s.mhex.keys[i]] = true
	s.explored[p.pid] = mem
	scan()
	rules.won.scan()


## Has a storm shut this sea to nation pid this round?
func sea_closed(sea: String, pid: int) -> bool:
	return s.T.values().any(func(t):
		return t.get("storm", {}).get("sea", "") == sea and t["storm"]["turn"] == s.turn and t["storm"]["pid"] != pid)


## Spend from the Reserve. At 0 magic is over: no rites, no strain, and the Rifts close.
func spend(n: int) -> void:
	if s.veil <= 0.0:
		return
	s.veil = maxf(0.0, s.veil - n)
	if s.veil > 0.0:
		return
	for tid in s.T:
		s.T[tid].erase("strain")
		if s.T[tid].has("rift"):
			s.T[tid].erase("rift")
			s.restless.erase(tid)
	s.emit("veil", {"text": "The Veil has failed. No more magic, and the Rifts fall shut"})


# ------------------------------------------------------------------ Rifts and Horrors
func is_rift(tid: String) -> bool:
	return s.T.get(tid, {}).has("rift")


func rifts() -> Array:
	return s.T.keys().filter(func(t): return s.T[t].has("rift"))


func add_strain(tid: String, n: int) -> void:
	if s.veil <= 0.0 or is_rift(tid) or n <= 0:
		return
	s.T[tid]["strain"] = int(s.T[tid].get("strain", 0)) + n
	if s.T[tid]["strain"] >= int(_q()["rift_at"]):
		_tear(tid)


func _tear(tid: String) -> void:
	s.T[tid].erase("strain")
	s.T[tid]["rift"] = {"strength": int(_q()["horror_strength"]), "age": 0, "target": ""}
	_wreck(tid)
	s.emit("rift", {"text": "The Veil tears open in %s. A Horror comes through" % Names.territory(s, tid)})


## Land a Horror has passed over: its newest development in ruins, the territory Restless.
func _wreck(tid: String) -> void:
	rules.dev.wreck(tid)
	s.restless[tid] = true


func _close(tid: String, hunters: Array) -> void:
	s.T[tid].erase("rift")
	s.restless.erase(tid)
	for pid in hunters:
		var p: PlayerState = s.players[pid]
		if rules.owner_of(tid) != pid:
			rules.dip.reputation(p, int(_q()["rift_reputation"]), "closed a Rift")
			p.kept["Rifts"] = int(p.kept.get("Rifts", 0)) + 1
		rules.event("rift_closed", pid, {"tid": tid})
	s.emit("rift", {"text": "The Rift in %s is closed" % Names.territory(s, tid)})


## Armies standing on a territory, in an order that does not depend on who asks.
func _armies_on(tid: String) -> Array:
	var out: Array = s.armies.filter(func(a): return a.get("ter", "") == tid and not a["units"].is_empty())
	out.sort_custom(func(a, b): return a["id"] < b["id"])
	return out


## Every army on the Rift takes a turn at the Horror, each nation helped by those before it. One win closes it.
func _hunt(tid: String) -> void:
	var strength: int = s.T[tid]["rift"]["strength"]
	var hunters: Array = []
	var slain := false
	for a in _armies_on(tid):
		var pid: int = a["owner"]
		var help: int = hunters.size() - (1 if hunters.has(pid) else 0) + int(rules.won.effect(pid, "rift_edge"))
		if not hunters.has(pid):
			hunters.append(pid)
		if not slain:
			slain = rules.war.fight_strength(a, strength, -help)
	if slain:
		_close(tid, hunters)


## The Horror strikes the land it was seen turning toward.
func _strike(tid: String, target: String) -> void:
	_wreck(target)
	for a in _armies_on(target):
		rules.war.fight_strength(a, s.T[tid]["rift"]["strength"], 0)
	s.emit("horror", {"text": "The Horror from %s strikes %s" % [Names.territory(s, tid), Names.territory(s, target)]})
	s.playback.append({"t": "horror", "from": tid, "to": target})


## Each Upkeep: Horrors are hunted, grow, and strike every second round, the target shown a round ahead.
func upkeep() -> void:
	scan()
	for f in s.fleets:
		f.erase("boost")
	for tid in rifts():
		_hunt(tid)
	for tid in rifts():
		var rift: Dictionary = s.T[tid]["rift"]
		rift["age"] += 1
		rift["strength"] += int(_q()["horror_growth"])
		if rift["age"] % int(_q()["strike_every"]) == 0 and rift["target"] != "":
			_strike(tid, rift["target"])
			rift["target"] = ""
		elif (rift["age"] + 1) % int(_q()["strike_every"]) == 0:
			var near: Array = s.T[tid]["adj"].keys().filter(func(u): return not is_rift(u))
			near.sort()
			if not near.is_empty():
				rift["target"] = near[_rng([tid, "strike"]).randi_range(0, near.size() - 1)]
				s.emit("horror", {"text": "The Horror from %s turns toward %s" % [Names.territory(s, tid), Names.territory(s, rift["target"])]})


func _rng(ids: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn] + ids)
	return rng
