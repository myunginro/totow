## V6.6 land: regions, sites, stages, claims, room, identity, ownership change and the V4 mirrors (design §2, §7).
## State in s.v66 "regions", "sites", "links"; numbers in data/v66/land.json.
extends RefCounted

const Names := preload("res://ui/names.gd")

var e


func _init(engine) -> void:
	e = engine


static func num(key: String) -> Variant:
	return Data66.table("land")[key]


# ================================================================== reading
func region(rn: String) -> Dictionary:
	return e.s.v66["regions"].get(rn, {})


func site(tid: String) -> Dictionary:
	return e.s.v66["sites"].get(tid, {})


func regions_of(pid: int) -> Array[String]:
	var out: Array[String] = []
	for rn: String in e.s.region_names:
		if int(e.s.regions[rn]["owner"]) == pid:
			out.append(rn)
	return out


## Regions across a border that can be crossed (mountains without a pass part them).
func neighbours(rn: String) -> Array:
	return Array(e.s.regions.get(rn, {}).get("padj", []))


static func key_of(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


func link(a: String, b: String) -> Dictionary:
	return e.s.v66["links"].get(key_of(a, b), {})


func _tids(rn: String) -> Array:
	var out: Array = e.s.regions[rn]["terr"].keys()
	out.sort()
	return out


func _urban(tid: String) -> bool:
	return e.s.TT.get(tid, "") == "urban" or e.s.TTYPE.get(tid, "") == "Capital"


## People the region can hold.
func room(rn: String) -> int:
	var q: Dictionary = num("room")
	var n := 0
	for tid: String in _tids(rn):
		n += int(q["urban" if _urban(tid) else "land"])
		for b: Dictionary in site(tid).get("builds", []):
			if b.get("state", "ok") != "damaged":
				n += int(q["buildings"].get(b["id"], 0))
	return n


## Slots left on a territory: what stands there and what is being built both take one.
func free_slots(tid: String) -> int:
	var st := site(tid)
	if st.is_empty():
		return 0
	var taken: Array = []
	for bd: Dictionary in st["builds"]:
		if _takes_slot(bd["id"]):
			taken.append(bd["id"])
	var n := int(st["slots"]) - taken.size()
	for pr: Dictionary in e.s.v66["projects"]:
		var what := str(pr.get("what", ""))
		# a project for something already standing raises its level
		if str(pr.get("tid", "")) == tid and _takes_slot(what) and not taken.has(what):
			n -= 1
	return maxi(0, n)


## Whether a building takes a slot, as data/v66/economy.json has it.
func _takes_slot(id: String) -> bool:
	return Data66.table("economy").get("buildings", {}).get(id, {}).get("slot", false)


## What the region does most: farmland, coalfield, foundry, port, market, fortress or capital.
func identity(rn: String) -> String:
	var q: Dictionary = num("identity")
	var seat := int(e.s.regions[rn]["owner"])
	if seat >= 0 and e.s.players[seat].capital == rn:
		return "capital"
	var tally := {}
	for tid: String in _tids(rn):
		var st := site(tid)
		for b: Dictionary in st.get("builds", []):
			_count(tally, q["build"].get(b["id"], ""), int(q["weight"]["build"]))
		_count(tally, q["place"].get(e.s.TTYPE.get(tid, ""), ""), int(q["weight"]["place"]))
		if str(st.get("good", "")) != "":
			_count(tally, q["good"].get(st["good"], ""), int(q["weight"]["deposit"]) * maxi(1, int(st["level"])))
	var best: String = q["none"]
	var most := 0
	var kinds: Array = tally.keys()
	kinds.sort()
	for k: String in kinds:
		if tally[k] > most:
			most = tally[k]
			best = k
	return best


func _count(tally: Dictionary, k: String, n: int) -> void:
	if k != "":
		tally[k] = int(tally.get(k, 0)) + n


func is_town(rn: String) -> bool:
	var r := region(rn)
	return int(r.get("stage", 0)) >= 3 and int(r.get("people", 0)) >= int(num("town_people"))


## Owned, and no territory of it occupied.
func secure(rn: String) -> bool:
	if int(e.s.regions[rn]["owner"]) < 0:
		return false
	return not _tids(rn).any(func(t): return e.s.occ.has(t))


## Every territory of it occupied by pid.
func held(rn: String, pid: int) -> bool:
	var tids := _tids(rn)
	return not tids.is_empty() and tids.all(func(t): return int(e.s.occ.get(t, -1)) == pid)


# ================================================================== changing
func add_people(rn: String, n: int) -> void:
	var r := region(rn)
	if not r.is_empty():
		r["people"] = maxi(0, int(r["people"]) + n)


func mood(rn: String, step: int, why: String) -> void:
	var r := region(rn)
	if r.is_empty() or step == 0:
		return
	r["mood"] = clampi(int(r["mood"]) + step, 0, int(num("mood_max")))
	r["why"].append([why, step])


## Hand a whole region to a nation (to_pid -1: back to nobody). Title never changes by the territory.
func give(rn: String, to_pid: int, stage: int, mood_to: int) -> void:
	var s: GameState = e.s
	var reg: Dictionary = s.regions[rn]
	var r := region(rn)
	var old := int(reg["owner"])
	var was_npc := str(reg["npc"])
	reg["owner"] = to_pid
	reg["npc"] = ""
	if was_npc != "":
		reg["kind"] = "wild"
		if not s.region_names.any(func(n): return s.regions[n]["npc"] == was_npc):
			s.v66["free"].erase(was_npc)
			s.minors.erase(was_npc)
	for tid: String in _tids(rn):
		if to_pid >= 0 and int(s.occ.get(tid, -1)) == to_pid:
			s.occ.erase(tid)
			s.occ_since.erase(tid)
	r["stage"] = stage if to_pid >= 0 else 0
	r["mood"] = clampi(mood_to, 0, int(num("mood_max")))
	r["since"] = s.turn if r["stage"] >= 2 else 0
	r["claims"] = []
	r["cut"] = 0
	r["mut"] = 0
	r["hungry"] = 0
	r["why"] = []
	# an occupier who administered it brings it in one Upkeep sooner (§12)
	r["mods"].erase("reformed")
	if to_pid >= 0 and s.v66["occupy"].get(rn, "") == "administer":
		r["mods"]["reformed"] = 1
	s.v66["occupy"].erase(rn)
	if old >= 0 and old != to_pid:
		var n: Dictionary = s.v66["nations"][old]
		if n.get("favoured", "") == rn:
			n["favoured"] = ""
		_drop_projects(old, rn)
		if s.players[old].capital == rn:
			_move_capital(old, rn)
	s.epoch += 1
	if e.est != null and old != to_pid:
		if old >= 0:
			e.est.event(old, "region_lost", {"rn": rn})
		if to_pid >= 0:
			e.est.event(to_pid, "region_gained", {"rn": rn})


## Work under way in a lost region stops; a Program's card goes back to its owner's discard pile.
func _drop_projects(pid: int, rn: String) -> void:
	var left: Array = []
	for pr: Dictionary in e.s.v66["projects"]:
		if int(pr.get("pid", -1)) != pid or str(pr.get("rn", "")) != rn:
			left.append(pr)
		elif pr.get("program", false) and str(pr.get("card", "")) != "":
			e.s.players[pid].discard.append(str(pr["card"]))
	e.s.v66["projects"] = left


## The seat of a nation that lost its capital: its most settled, most peopled region. With none left it stays.
func _move_capital(pid: int, from: String) -> void:
	var s: GameState = e.s
	var best := ""
	var key: Array = []
	for rn in regions_of(pid):
		var k := [int(region(rn)["stage"]), int(region(rn)["people"])]
		if best == "" or k > key:
			best = rn
			key = k
	if best == "":
		return
	for tid: String in _tids(from):
		if s.TTYPE.get(tid, "") == "Capital":
			s.TTYPE[tid] = ""
	var tids := _tids(best)
	var towns: Array = tids.filter(func(t): return s.TT.get(t, "") == "urban")
	var seat: String = (towns if not towns.is_empty() else tids)[0]
	s.TTYPE[seat] = "Capital"
	site(seat)["slots"] = int(num("slots")["capital"])
	s.players[pid].capital = best


# ================================================================== claims
## "Withdraw": give up one's claim on a disputed region, or abandon a region that is only Claimed.
func drop_claim(p: PlayerState, rn: String) -> bool:
	var r := region(rn)
	if r.is_empty():
		return false
	if r["claims"].has(p.pid):
		r["claims"].erase(p.pid)
		if r["claims"].is_empty():
			r["stage"] = 0
		return true
	if int(e.s.regions[rn]["owner"]) != p.pid or int(r["stage"]) != 1 or p.capital == rn:
		return false
	var home: String = p.capital
	add_people(home, int(r["people"]))
	r["people"] = 0
	give(rn, -1, 0, int(num("claim_mood")))
	return true


## After the claims of a round: a lone claim takes the region, two or more leave it disputed and unproductive.
func settle_claims() -> void:
	for rn: String in e.s.region_names:
		var r := region(rn)
		if r.is_empty() or r["claims"].is_empty():
			continue
		if int(e.s.regions[rn]["owner"]) >= 0 or str(e.s.regions[rn]["npc"]) != "":
			r["claims"] = []
		elif r["claims"].size() == 1:
			give(rn, int(r["claims"][0]), 1, int(num("claim_mood")))
		else:
			r["stage"] = 1


# ================================================================== stages
## Each owned region falls or rises by at most one stage (§7). The rounds Mutinous ("mut") and cut off ("cut") are
## counted by the economy.
func stages() -> void:
	var reach := {}
	var fall := int(num("fall_rounds"))
	for rn: String in e.s.region_names:
		var r := region(rn)
		if r.is_empty():
			continue
		var owner := int(e.s.regions[rn]["owner"])
		if owner < 0:
			for pid: int in r["claims"].duplicate():
				if held(rn, pid):
					give(rn, pid, 1, int(num("claim_mood")))
					break
			continue
		var stage := int(r["stage"])
		var mut := int(r["mut"])
		var cut := int(r["cut"])
		var rebel := int(num("rebel_rounds"))
		var seat: bool = e.s.players[owner].capital == rn
		if not seat and mut >= rebel:
			_rebel(rn, owner)
			continue
		if mut == rebel - 1:
			_warn(rn, owner, seat)
		if (seat and mut >= rebel and mut % rebel == 0) or (cut >= fall and cut % fall == 0):
			if stage <= 1:
				add_people(e.s.players[owner].capital, 0 if seat else int(r["people"]))
				if not seat:
					r["people"] = 0
					give(rn, -1, 0, int(r["mood"]))
			else:
				r["stage"] = stage - 1
				r["since"] = e.s.turn if r["stage"] == 2 else 0
			continue
		if stage >= 3 or not stage_need(rn, reach).is_empty():
			continue
		r["stage"] = stage + 1
		if r["stage"] == 2:
			r["since"] = e.s.turn
	e.s.v66["claimed"] = []


## §6: the region leaves its owner and is nobody's land, its people with it. Claims on it are left as they are.
func _rebel(rn: String, owner: int) -> void:
	var claims: Array = region(rn)["claims"].duplicate()
	give(rn, -1, 0, int(region(rn)["mood"]))
	region(rn)["claims"] = claims
	e.s.emit("revolt", {"pid": owner, "text": "%s rises and throws off %s" % [Names.place(rn), e.s.players[owner].civ]})


## A round's notice, while there is still time to act.
func _warn(rn: String, owner: int, seat: bool) -> void:
	var words := "Will lose a stage if still Mutinous" if seat else "Will rebel if still Mutinous"
	region(rn)["why"].append([words, 0])
	e.s.emit("revolt", {"pid": owner, "private": true, "text": "%s: %s at the next Upkeep." % [Names.place(rn), words.to_lower()]})


## Words for what the region still lacks to reach its next stage ([] = it rises at the next Upkeep, or is Integrated).
func stage_need(rn: String, reach_cache := {}) -> Array:
	var r := region(rn)
	var owner := int(e.s.regions[rn]["owner"])
	if owner < 0:
		return ["a settled dispute"] if not r["claims"].is_empty() else ["a claim"]
	var out: Array = []
	var stage := int(r["stage"])
	if stage >= 3:
		return out
	if stage == 1:
		if not reach_cache.has(owner):
			reach_cache[owner] = _reach(owner)
		if not reach_cache[owner].has(rn):
			out.append("a link to your network")
		if int(r["people"]) < int(num("secure_people")):
			out.append("%d people" % int(num("secure_people")))
	elif stage == 2:
		var left: int = _upkeeps_needed(rn, owner) - (e.s.turn - int(r["since"]))
		if left > 0:
			out.append("%d more Upkeep%s Secured" % [left, "" if left == 1 else "s"])
		if int(r["mood"]) < int(num("integrate_mood")):
			out.append("a mood of Steady")
		if not _built(rn):
			out.append("something built there")
	if not _safe(rn, owner):
		out.append("no enemy inside")
	return out


func _upkeeps_needed(rn: String, owner: int) -> int:
	var n := int(num("integrate_upkeeps"))
	var mods: Dictionary = e.s.v66["nations"][owner]["mods"]
	if int(region(rn)["mods"].get("reformed", 0)) > 0 or int(mods.get("reform", 0)) > 0:
		n -= 1
	if e.deck != null and e.deck.has_method("policy") and e.deck.policy(owner, "local_charters"):
		n -= 1
	return maxi(1, n)


func _built(rn: String) -> bool:
	return region(rn)["built"] or _tids(rn).any(func(t): return not site(t).get("builds", []).is_empty())


func _safe(rn: String, owner: int) -> bool:
	if not secure(rn):
		return false
	var war = e.rules.war
	if war == null:
		return true
	return not e.s.armies.any(func(a): return not a["units"].is_empty() and a["owner"] != owner \
			and e.s.T.get(a["ter"], {}).get("h", "") == rn and war.hostile(owner, a["owner"]))


## {rn: true} joined to the nation's store.
func _reach(pid: int) -> Dictionary:
	if e.eco != null and e.eco.has_method("reach"):
		return e.eco.reach(pid)
	var from: String = e.s.players[pid].capital
	var seen := {from: true}
	var front: Array = [from]
	while not front.is_empty():
		var a: String = front.pop_back()
		for b: String in neighbours(a):
			if not seen.has(b) and int(e.s.regions[b]["owner"]) == pid and int(link(a, b).get("cut", 0)) < e.s.turn:
				seen[b] = true
				front.append(b)
	return seen


# ================================================================== mirrors
## Write the V4 fields from s.v66, so that the map models, fog and march work unchanged.
func mirror() -> void:
	if e.s.v66.get("regions", {}).is_empty():
		return
	_mirror_people()
	_mirror_builds()
	_sea_links()
	_mirror_ways()
	e.s.epoch += 1


## A region's people over its territories, most in the Capital and in towns (largest remainders, so sums hold).
func _mirror_people() -> void:
	var q: Dictionary = num("mirror_people")
	e.s.people = {}
	for rn: String in e.s.region_names:
		var tids := _tids(rn)
		if tids.is_empty():
			continue
		var n := int(region(rn).get("people", 0))
		var w: Array = []
		var total := 0
		for tid: String in tids:
			var k: int = int(q["base"]) + int(site(tid).get("level", 0))
			if e.s.TTYPE.get(tid, "") == "Capital":
				k += int(q["capital"])
			elif e.s.TT.get(tid, "") == "urban":
				k += int(q["urban"])
			w.append(k)
			total += k
		var rest := n
		var order: Array = []
		for i in tids.size():
			var share: int = n * w[i] / total
			e.s.people[tids[i]] = share
			rest -= share
			order.append([-(n * w[i] % total), -w[i], tids[i]])
		order.sort()
		for i in rest:
			e.s.people[order[i % order.size()][2]] += 1


func _mirror_builds() -> void:
	var s: GameState = e.s
	var defs: Dictionary = Data66.table("economy").get("buildings", {})
	s.devs = {}
	for rn: String in s.region_names:
		var reg: Dictionary = s.regions[rn]
		var fort := ""
		for tid: String in _tids(rn):
			var st := site(tid)
			var list: Array = []
			for b: Dictionary in st.get("builds", []):
				var model := str(defs.get(b["id"], {}).get("model_dev", ""))
				if model != "":
					list.append({"id": model, "by": int(reg["owner"]), "from": 0, "ruin": b.get("state", "ok") == "damaged",
						"cold": b.get("state", "ok") == "idle"})
				if b["id"] == "port":
					s.TTYPE[tid] = "Harbour"
				elif b["id"] == "market":
					s.TTYPE[tid] = "Market"
				elif b["id"] == "fort" and fort == "":
					fort = tid
			if not list.is_empty():
				s.devs[tid] = list
		reg["imps"].erase("Fort")
		reg["fort"] = fort
		if fort != "":
			reg["imps"].append("Fort")


## Two Ports on one sea are joined by a sea lane.
func _sea_links() -> void:
	var ports: Array = []
	for rn: String in e.s.region_names:
		if _tids(rn).any(func(t): return site(t).get("builds", []).any(func(b): return b["id"] == "port")):
			ports.append(rn)
	for i in ports.size():
		for j in range(i + 1, ports.size()):
			var seas: Array = Array(e.s.regions[ports[i]]["seas"])
			if not Array(e.s.regions[ports[j]]["seas"]).any(func(z): return seas.has(z)):
				continue
			var k := key_of(ports[i], ports[j])
			var l: Dictionary = e.s.v66["links"].get(k, {})
			if l.is_empty():
				l = new_link(ports[i], ports[j], "sea", false)
			elif l["kind"] == "track":
				l["kind"] = "sea"
				_set_cap(k)


func new_link(a: String, b: String, kind: String, river: bool) -> Dictionary:
	var k := key_of(a, b)
	var pair := k.split("|")
	var l := {"a": pair[0], "b": pair[1], "kind": kind, "river": river, "bonus": 0, "cut": 0, "used": 0, "cap": 0,
		"goods": {}, "foreign": 0}
	e.s.v66["links"][k] = l
	_set_cap(k)
	return l


func _set_cap(key: String) -> void:
	if e.eco != null and e.eco.has_method("cap"):
		e.s.v66["links"][key]["cap"] = e.eco.cap(key)


## Road and rail hexes along the built links. Laid again only when the set of built links changes, so that the wear
## of battles stays.
func _mirror_ways() -> void:
	var s: GameState = e.s
	if s.mhex == null:
		return
	var keys: Array = s.v66["links"].keys()
	keys.sort()
	var built: Array = keys.filter(func(k): return s.v66["links"][k]["kind"] in ["road", "rail"])
	var sig := ",".join(built.map(func(k): return k + ":" + s.v66["links"][k]["kind"]))
	if s.v66.get("ways", null) == sig:
		return
	s.v66["ways"] = sig
	var ter = e.rules.ter
	s.road = {}
	s.rail = {}
	s.road_links = {}
	s.rail_links = {}
	ter.roads_changed()
	var ended := {}
	for k: String in built:
		var l: Dictionary = s.v66["links"][k]
		var a: int = ter.hub_of(_hub_tid(l["a"]))
		var b: int = ter.hub_of(_hub_tid(l["b"]))
		if a >= 0 and b >= 0:
			ter.lay_path(ter.hex_path(a, b, 400.0), l["kind"] == "rail")
			ended[l["a"]] = l["kind"] == "rail" or ended.get(l["a"], false)
			ended[l["b"]] = l["kind"] == "rail" or ended.get(l["b"], false)
	# within a joined region the ways reach every territory
	for rn: String in ended:
		var main: int = ter.hub_of(_hub_tid(rn))
		for tid: String in _tids(rn):
			var h: int = ter.hub_of(tid)
			if h >= 0 and h != main:
				ter.lay_path(ter.hex_path(main, h, 60.0), ended[rn])
	ter._prune_triangles(s.road_links)
	ter._prune_triangles(s.rail_links)
	ter.roads_changed()


## The territory a link of this kind really ends in: the Port for a sea lane, else the town the roads run to.
func way_end(rn: String, kind: String) -> String:
	if kind == "sea":
		for tid: String in _tids(rn):
			if site(tid).get("builds", []).any(func(b): return b["id"] == "port"):
				return tid
	return _hub_tid(rn)


## The territory of a region that its ways run to: the Capital, else a town.
func _hub_tid(rn: String) -> String:
	var tids := _tids(rn)
	for tid: String in tids:
		if e.s.TTYPE.get(tid, "") == "Capital":
			return tid
	for tid: String in tids:
		if e.s.TT.get(tid, "") == "urban":
			return tid
	return tids[0] if not tids.is_empty() else ""
