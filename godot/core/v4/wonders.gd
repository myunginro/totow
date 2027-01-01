## Wonders and relics (rulebook v4: Wonders). s.wonders maps a territory to {"name", "found", "restored"};
## the owner of the territory holds the wonder, and nobody does while it is occupied.
extends RefCounted

const Names := preload("res://ui/names.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


## One wonder per two players, in wild or old-kingdom land away from every start, spread out.
func setup() -> void:
	var q: Dictionary = Content.table("WONDER_RULES")
	var names: Array = Content.table("WONDERS4").keys()
	var rng := _rng(["wonders"])
	var barred := {}
	for tid in s.T:
		if s.regions[s.T[tid]["h"]]["owner"] >= 0:
			for u in s.T[tid]["adj"]:
				barred[s.T[u]["geo"]] = true
			barred[s.T[tid]["geo"]] = true
	var pool: Array = s.T.keys().filter(func(t): return not barred.has(s.T[t]["geo"]) and s.mhex.hexes_of.has(t) \
			and s.regions[s.T[t]["h"]]["kind"] != "city")
	pool.sort()
	s.wonders = {}
	for k in ceili(s.seats / float(q["per_players"])):
		if pool.is_empty():
			break
		var tid: String = pool[rng.randi_range(0, pool.size() - 1)]
		if not s.wonders.is_empty():
			# the farthest of a few random picks: spread out, but not the same corners every game
			for _i in 8:
				var other: String = pool[rng.randi_range(0, pool.size() - 1)]
				if _gap(other) > _gap(tid):
					tid = other
		var n: int = rng.randi_range(0, names.size() - 1)
		s.wonders[tid] = {"name": names[n], "found": false, "restored": false}
		names.remove_at(n)
		pool.erase(tid)


## Distance from a territory to the nearest wonder already placed.
func _gap(tid: String) -> float:
	var at: Vector2 = s.mhex.centre[s.mhex.hexes_of[tid][0]]
	var best := 1e9
	for t in s.wonders:
		best = minf(best, at.distance_to(s.mhex.centre[s.mhex.hexes_of[t][0]]))
	return best


## A nation sees a wonder's territory for the first time: everyone is told.
func find(tid: String, pid: int) -> void:
	if not s.wonders.has(tid) or s.wonders[tid]["found"]:
		return
	s.wonders[tid]["found"] = true
	s.emit("wonder", {"pid": pid, "text": "%s finds %s in %s" % [s.players[pid].civ, s.wonders[tid]["name"], Names.territory(s, tid)]})


## Find every hidden wonder some nation can now see. Call after fog lifts or land changes hands.
func scan() -> void:
	for tid in s.wonders:
		if s.wonders[tid]["found"]:
			continue
		for p in s.players:
			if _seen_by(tid, p.pid):
				find(tid, p.pid)
				break


func _seen_by(tid: String, pid: int) -> bool:
	if rules.owner_of(tid) == pid or s.T[tid]["adj"].keys().any(func(u): return rules.owner_of(u) == pid):
		return true
	var mem: Dictionary = s.explored.get(pid, {})
	return s.mhex.hexes_of[tid].any(func(i): return mem.has(s.mhex.keys[i]))


## Show nation p where up to n hidden wonders lie.
func reveal(p: PlayerState, n: int = 1) -> void:
	var hidden: Array = s.wonders.keys().filter(func(t): return not s.wonders[t]["found"])
	hidden.sort()
	var rng := _rng([p.pid, "reveal"])
	var mem: Dictionary = s.explored.get(p.pid, {})
	for k in mini(n, hidden.size()):
		var tid: String = hidden[rng.randi_range(0, hidden.size() - 1)]
		hidden.erase(tid)
		for i in s.mhex.hexes_of[tid]:
			mem[s.mhex.keys[i]] = true
		s.explored[p.pid] = mem
		find(tid, p.pid)


## Who holds the wonder in this territory, or -1.
func holder(tid: String) -> int:
	if not s.wonders.has(tid) or s.occ.has(tid):
		return -1
	return rules.owner_of(tid)


## {"price", "why", "project"} of restoring the wonder here.
func check_restore(p: PlayerState, tid: String) -> Dictionary:
	var out := {"price": Content.table("WONDER_RULES")["cost"], "why": "", "project": false}
	if not s.wonders.has(tid) or not s.wonders[tid]["found"]:
		out["why"] = "That wonder is not found yet."
	elif rules.owner_of(tid) != p.pid:
		out["why"] = "You must own its territory."
	elif s.occ.has(tid):
		out["why"] = "Its territory is occupied."
	elif s.wonders[tid]["restored"]:
		out["why"] = "Already restored."
	elif s.projects.any(func(x): return x["kind"] == "restore" and x["tid"] == tid):
		out["why"] = "Already being restored."
	elif not rules.ppl.can_pay_at(p, tid, out["price"]):
		if int(out["price"]["works"]) > rules.ppl.labour(p, tid):
			out["why"] = rules.ppl.may_start(p, tid, out["price"])
			out["project"] = out["why"] == ""
		else:
			out["why"] = "You need %d Luxuries and %d Materiel." % [out["price"]["Luxuries"], out["price"]["Materiel"]]
	return out


## Why p can't restore the wonder here, or "".
func why_restore(p: PlayerState, tid: String) -> String:
	return check_restore(p, tid)["why"]


## Restore a held wonder, once: at once, or as a project when the Works are short.
func restore(p: PlayerState, tid: String) -> bool:
	var c := check_restore(p, tid)
	if c["why"] != "":
		return false
	if c["project"]:
		return rules.ppl.start(p, {"kind": "restore", "tid": tid, "region": s.T[tid]["h"], "what": s.wonders[tid]["name"],
			"cost": c["price"]})
	rules.ppl.pay_at(p, tid, c["price"])
	finish(p, tid)
	return true


## The work of a paid restoration.
func finish(p: PlayerState, tid: String) -> void:
	var w: Dictionary = s.wonders[tid]
	w["restored"] = true
	rules.event("restored", p.pid, {"wonder": w["name"]})
	s.emit("wonder", {"pid": p.pid, "text": "%s restores %s" % [p.civ, w["name"]]})
	if _powers(tid).has("relic_on_restore"):
		grant_relic(p)


## 0 not held, 1 held, 2 held and restored.
func power(pid: int, name: String) -> int:
	for tid in s.wonders:
		if s.wonders[tid]["name"] == name and holder(tid) == pid:
			return 2 if s.wonders[tid]["restored"] else 1
	return 0


func _powers(tid: String) -> Dictionary:
	if rules.has_v66_rules():       # V6.6 has its own effects: data/v66/wonders.json
		return {}
	var w: Dictionary = s.wonders[tid]
	return Content.table("WONDERS4")[w["name"]]["restored" if w["restored"] else "held"]


## The strength of an effect across everything the nation holds: its wonders and its relics.
func effect(pid: int, key: String) -> int:
	var total := 0
	for tid in s.wonders:
		if holder(tid) == pid:
			total += int(_powers(tid).get(key, 0))
	for name in s.players[pid].relics:
		total += int(Content.table("RELICS4")[name]["effect"].get(key, 0))
	return total


## A wonder's effect on its own territory, whoever holds it ("bridge", "walls", "no_column_entry", "sight").
func effect_at(tid: String, key: String) -> int:
	if holder(tid) < 0:
		return 0
	return int(_powers(tid).get(key, 0))


## An effect from the nation's wonders in region geo ("levy_gold", "no_column_entry").
func effect_in(pid: int, geo: String, key: String) -> int:
	var total := 0
	for tid in s.wonders:
		if s.T[tid]["geo"] == geo and holder(tid) == pid:
			total += int(_powers(tid).get(key, 0))
	return total


## Hand a nation a relic nobody holds yet; "" when none are left.
func grant_relic(p: PlayerState) -> String:
	var relics: Dictionary = Content.table("RELICS4")
	var fed: bool = p.relics.any(func(n): return _energy_relic(n))
	var pool: Array = relics.keys().filter(func(n): return not s.players.any(func(x): return x.relics.has(n)) \
		and (not rules.has_v65_rules() or (not relics[n]["effect"].is_empty() and not _energy_relic(n) and not relics[n]["effect"].has("retain_hand"))) \
		and not (fed and _energy_relic(n)))
	if pool.is_empty():
		return ""
	var name: String = pool[_rng([p.pid, p.relics.size(), "relic"]).randi_range(0, pool.size() - 1)]
	p.relics.append(name)
	s.emit("relic", {"pid": p.pid, "text": "%s recovers %s" % [p.civ, name]})
	return name


## One that grants Energy: a nation may hold only one.
func _energy_relic(name: String) -> bool:
	var e: Dictionary = Content.table("RELICS4")[name]["effect"]
	return e.has("energy") or e.has("energy_every") or e.has("energy_keep")


## The fixed goods, Gold and labour a nation's wonders and relics pay with its income.
func income(pid: int) -> Dictionary:
	var out := {}
	for key in ["gold", "works", "Grain", "Materiel", "Fuel"]:
		var n := effect(pid, key)
		if n > 0:
			out[key] = n
	return out


## Each Upkeep: the chance boons, Reputation and strain.
func upkeep() -> void:
	scan()
	for p in s.players:
		var rng := _rng([p.pid, "boon"])
		for _i in effect(p.pid, "random_good"):
			var good: String = ["Grain", "Materiel", "Luxuries"][rng.randi_range(0, 2)]
			p.harvest += int(good == "Grain")
			rules.gain(p, good, 1)
		# each source of Reputation keeps its own beat
		var beats: Array = []
		for tid in s.wonders:
			if holder(tid) == p.pid:
				beats.append(int(_powers(tid).get("reputation_every", 0)))
		for name in p.relics:
			beats.append(int(Content.table("RELICS4")[name]["effect"].get("reputation_every", 0)))
		for every in beats:
			if every > 0 and s.turn % every == 0:
				rules.gain(p, "reputation", 1)
	for tid in s.wonders:
		if holder(tid) >= 0 and int(_powers(tid).get("strain", 0)) > 0:
			rules.veil.add_strain(tid, int(_powers(tid)["strain"]))


func _rng(ids: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn] + ids)
	return rng
