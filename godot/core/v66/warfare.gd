## V6.6 war (§12): aims, causes, occupation, the enforced settlement, regiments and reserves. Battles, marches and
## generals stay V4 (rules.war); war score is kept by the V4 diplomacy module. Numbers are in data/v66/war.json.
extends RefCounted

const Names := preload("res://ui/names.gd")
const AIM_WORDS := {"annex": "annex", "open": "open the way", "reparations": "reparations",
	"arms": "break their arms", "liberate": "liberate"}

var e


func _init(engine) -> void:
	e = engine


static func num(key: String) -> Variant:
	return Data66.table("war")[key]


static func _unit(id: String) -> Dictionary:
	return Data66.table("war")["units"].get(id, {})


static func _v4(id: String) -> String:
	return String(_unit(id).get("v4", ""))


func setup() -> void:
	for a: Dictionary in e.s.armies:
		if int(a["owner"]) >= 0 and not a.has("reserve"):
			a["reserve"] = false
	for p: PlayerState in e.s.players:
		e.s.v66["nations"][p.pid]["marks"]["units"] = _count(p.pid)


# ================================================================== reading
func _tids(rn: String) -> Array:
	var out: Array = e.s.regions[rn]["terr"].keys()
	out.sort()
	return out


func _owner(rn: String) -> int:
	return int(e.s.regions[rn]["owner"])


func _rn(tid: String) -> String:
	return String(e.s.T[tid]["h"]) if e.s.T.has(tid) else ""


func _mine(pid: int) -> Array:
	return e.s.region_names.filter(func(rn): return _owner(rn) == pid)


func _armies(pid: int) -> Array:
	return e.s.armies.filter(func(a): return a["owner"] == pid and not a["units"].is_empty())


func _army(id: int) -> Dictionary:
	for a: Dictionary in e.s.armies:
		if a["id"] == id:
			return a
	return {}


func _count(pid: int) -> int:
	var n := 0
	for a: Dictionary in _armies(pid):
		n += a["units"].size()
	return n


func _policy(pid: int, id: String) -> bool:
	return e.deck != null and e.deck.policy(pid, id)


func _backs(pid: int, estate: String) -> bool:
	return e.est != null and e.est.backing(pid, estate)


## The other side of a war as the V4 rules name it: a seat, or an independent's name.
func _foe(aim: Dictionary) -> Variant:
	return String(aim["free"]) if aim.has("free") else int(aim["on"])


func _key(by: int, on: Variant) -> String:
	return "%d|%s" % [by, on] if on is String else "%d|%d" % [mini(by, on), maxi(by, on)]


func _warring(by: int, on: Variant) -> bool:
	return e.s.wars.has(_key(by, on))


func war_score(by: int, on: int) -> int:
	return int(e.rules.dip.war_score(by, on))


func _score(by: int, on: int, n: int, why: String) -> void:
	e.rules.dip.add_score(by, on, n, why)


func _name(pid: int) -> String:
	return e.s.players[pid].civ


func _place(rn: String) -> String:
	return Names.place(rn)


# ================================================================== land that changes hands
## Every title V6.6 passes goes through here, so that a loser's claim to have it back is remembered.
func transfer(rn: String, to: int, stage: int, mood: int) -> void:
	var from := _owner(rn)
	if from >= 0 and from != to:
		var marks: Dictionary = e.s.v66["nations"][from]["marks"]
		var lost: Dictionary = marks.get("lost", {})
		lost[rn] = {"stage": int(e.s.v66["regions"][rn]["stage"]), "round": e.s.turn}
		marks["lost"] = lost
	if to >= 0:
		e.s.v66["nations"][to]["marks"].get("lost", {}).erase(rn)
	e.land.give(rn, to, stage, mood)


func _lost(pid: int) -> Dictionary:
	return e.s.v66["nations"][pid]["marks"].get("lost", {})


## Partners by pact or promise: those whose lost land one may fight to give back.
func _allies(pid: int) -> Array:
	var out: Array = []
	for t: Dictionary in e.s.treaties:
		if t["kind"] in ["nap", "guarantee"] and t["b"] is int and (t["a"] == pid or t["b"] == pid):
			out.append(t["b"] if t["a"] == pid else t["a"])
	for g: Variant in e.s.v66["nations"][pid]["mods"].get("guard", []):
		if g is int or g is float:
			out.append(int(g))
	return out


# ================================================================== causes
## A just cause (§12): attacked first, a broken deal, a claim pressed, former land, a disputed claim, or a promise.
func has_cause(by: int, on: int) -> bool:
	if int(e.s.v66["causes"].get("%d|%d" % [by, on], -1)) >= e.s.turn:
		return true
	if _lost(by).keys().any(func(rn): return _owner(rn) == on):
		return true
	for rn: String in e.s.v66["regions"]:
		var claims: Array = e.s.v66["regions"][rn].get("claims", [])
		if claims.has(by) and claims.has(on):
			return true
	for g: Variant in e.s.v66["nations"][by]["mods"].get("guard", []):
		var w: Dictionary = e.s.wars.get(_key(on, g if g is String else int(g)), {})
		if not w.is_empty() and int(w.get("att", -1)) == on:
			return true
	return false


## The door into a war, called by dip.hostile_act. Safe to call again for a war already dealt with.
func on_hostile(by: int, on: Variant, tid := "") -> void:
	if by < 0 or (not on is String and (int(on) < 0 or int(on) == by)):
		return
	var key := _key(by, on)
	var w: Dictionary = e.s.wars.get(key, {})
	if w.get("v66", false):
		w["last"] = e.s.turn
		return
	if w.is_empty():
		w = {"a": by if on is String else mini(by, on), "b": on if on is String else maxi(by, on), "from": e.s.turn,
			"last": e.s.turn, "att": by, "battles": 0, "score": {str(by): 0, str(on): 0}, "why": {str(by): [], str(on): []}}
		e.s.wars[key] = w
	w["v66"] = true
	if on is String:
		if e.pol != null:
			e.pol.attacked(by, on)
		_default_aim(by, on, tid)
		e.s.emit("war", {"pid": by, "text": "%s turns on %s" % [_name(by), Names.kingdom(on)]})
		return
	var foe: int = on
	var cause := has_cause(by, foe)
	var pact: bool = e.s.treaties.any(func(t): return t["kind"] in ["nap", "guarantee"] \
			and t["b"] is int and ((t["a"] == by and t["b"] == foe) or (t["a"] == foe and t["b"] == by)))
	if e.pol != null:
		if pact:
			e.pol.broke(by, foe, "broke a pact")
		elif not cause:
			e.pol.broke(by, foe, "attacked without cause")
		e.pol.cut_off(by, foe)
		# with a cause the witnesses are content, but the two still distrust each other
		e.pol.shift_trust(by, foe, -1 - e.pol.trust(by, foe), "war")
	if not cause:
		for rn: String in _mine(by):
			e.land.mood(rn, -1, "A war without cause")
	e.s.v66["causes"]["%d|%d" % [foe, by]] = int(num("attacked_cause"))
	_default_aim(by, foe, tid)
	e.s.emit("war", {"pid": by, "text": "%s and %s are at war" % [_name(by), _name(foe)]})


# ================================================================== aims
## Aims still being fought for. `on` is a seat, or an independent's name.
func aims_against(by: int, on: Variant) -> Array:
	return e.s.v66["aims"].filter(func(x): return x["by"] == by and not x["done"] and \
			(x.get("free", "") == on if on is String else (x["on"] == on and not x.has("free"))))


func _aim_row(aim: String, at: String, words: String) -> Dictionary:
	return {"aim": aim, "at": at, "words": words}


## What pid may name against `on` (-1: the independent peoples, whose land can only be annexed).
func aim_targets(pid: int, on: int) -> Array:
	var out: Array = []
	if on < 0:
		for rn: String in e.s.region_names:
			if String(e.s.regions[rn]["npc"]) != "" and _owner(rn) < 0 and e.s.v66["free"].has(e.s.regions[rn]["npc"]):
				out.append(_aim_row("annex", rn, "Annex %s" % _place(rn)))
		return out
	if on == pid or on >= e.s.players.size():
		return out
	var theirs := _mine(on)
	var friends := [pid] + _allies(pid)
	for rn: String in theirs:
		# a capital moves the store and the seat: it is raided, never taken by settlement
		if rn != e.s.players[on].capital:
			out.append(_aim_row("annex", rn, "Annex %s" % _place(rn)))
		if friends.any(func(f): return _lost(f).has(rn)):
			out.append(_aim_row("liberate", rn, "Liberate %s" % _place(rn)))
	var keys: Array = e.s.v66["links"].keys()
	keys.sort()
	for key: String in keys:
		var l: Dictionary = e.s.v66["links"][key]
		if _owner(l["a"]) == on or _owner(l["b"]) == on:
			out.append(_aim_row("open", key, "Open the way from %s to %s" % [_place(l["a"]), _place(l["b"])]))
	for rn: String in theirs:
		for tid: String in _tids(rn):
			var builds: Array = e.s.v66["sites"].get(tid, {}).get("builds", []).map(func(b): return b["id"])
			if builds.has("port"):
				out.append(_aim_row("open", tid, "Open the port at %s" % Names.territory(e.s, tid)))
			if builds.has("fort") or builds.has("arsenal"):
				out.append(_aim_row("arms", tid, "Break their arms at %s" % Names.territory(e.s, tid)))
	out.append(_aim_row("reparations", "", "Reparations"))
	for a: Dictionary in _armies(on):
		if a.get("beaten", {}).has(pid):
			out.append(_aim_row("arms", "army:%d" % a["id"], "Break their beaten army"))
	return out


func set_aim(p: PlayerState, on: int, aim: String, at: String) -> bool:
	if not aim_targets(p.pid, on).any(func(x): return x["aim"] == aim and x["at"] == at):
		return false
	var foe: Variant = on
	if on < 0:
		foe = String(e.s.regions[at]["npc"])
	var held := aims_against(p.pid, foe)
	# once the fighting has begun the aim stands
	if _warring(p.pid, foe) and not held.is_empty():
		return false
	for x: Dictionary in held:
		e.s.v66["aims"].erase(x)
	_add_aim(p.pid, foe, aim, at)
	return true


func _add_aim(by: int, on: Variant, aim: String, at: String) -> Dictionary:
	var x := {"by": by, "on": -1 if on is String else on, "aim": aim, "at": at, "from": e.s.turn, "held": 0, "done": false}
	if on is String:
		x["free"] = on
	if at.begins_with("army:"):
		x["had"] = _army(int(at.get_slice(":", 1))).get("units", []).size()
	e.s.v66["aims"].append(x)
	e.s.emit("aim", {"pid": by, "text": "%s declares its aim: %s" % [_name(by), _aim_text(x)]})
	return x


func _aim_text(x: Dictionary) -> String:
	var at: String = x["at"]
	var where := ""
	if e.s.regions.has(at):
		where = " " + _place(at)
	elif e.s.T.has(at):
		where = " at " + Names.territory(e.s, at)
	elif at.contains("|"):
		where = " from %s to %s" % [_place(at.get_slice("|", 0)), _place(at.get_slice("|", 1))]
	return AIM_WORDS[x["aim"]] + where


## A first hostile order with nothing named: annex what was attacked.
func _default_aim(by: int, on: Variant, tid: String) -> void:
	if not aims_against(by, on).is_empty():
		return
	var theirs: Array = e.s.region_names.filter(func(rn): return String(e.s.regions[rn]["npc"]) == on and _owner(rn) < 0) \
			if on is String else _mine(on)
	var rn := _rn(tid)
	if not theirs.has(rn):
		rn = ""
		for a: Dictionary in _armies(by):
			var there: String = _rn(a["ter"])
			if a.get("order", {}).get("kind", "") == "march" and e.s.mhex.index.has(a["order"]["hex"]):
				there = _rn(e.s.mhex.tid[e.s.mhex.index[a["order"]["hex"]]])
			if theirs.has(there):
				rn = there
				break
	if rn == "":
		var near: Array = theirs.filter(func(t): return e.land.neighbours(t).any(func(u): return _owner(u) == by))
		var pool: Array = near if not near.is_empty() else theirs
		if pool.is_empty():
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([e.s.secret_seed, e.s.turn, "aim", by])
		rn = pool[rng.randi_range(0, pool.size() - 1)]
	var x: Dictionary
	if on is int and rn == e.s.players[on].capital:
		x = _add_aim(by, on, "reparations", "")
	else:
		x = _add_aim(by, on, "annex", rn)
	e.s.emit("aim", {"pid": by, "private": true, "text": "No aim was named, so the war is for this: %s." % _aim_text(x)})


## Does the aimer hold everything the aim names, now?
func holds(x: Dictionary) -> bool:
	var by: int = x["by"]
	var at: String = x["at"]
	match x["aim"]:
		"annex":
			if x.has("free") and String(e.s.regions[at]["npc"]) != x["free"]:
				return false
			return (x.has("free") or _owner(at) == x["on"]) and e.land.held(at, by)
		"liberate":
			return _owner(at) == x["on"] and e.land.held(at, by)
		"open":
			if e.s.T.has(at):
				return int(e.s.occ.get(at, -1)) == by
			var l: Dictionary = e.s.v66["links"].get(at, {})
			var ends: Array = [l.get("a", ""), l.get("b", "")].filter(func(rn): return rn != "" and _owner(rn) == x["on"])
			return not ends.is_empty() and ends.all(func(rn): return _tids(rn).any(func(t): return int(e.s.occ.get(t, -1)) == by))
		"reparations":
			var n := 0
			for tid: String in e.s.occ:
				if int(e.s.occ[tid]) == by and _owner(_rn(tid)) == x["on"]:
					n += 1
			return n >= int(num("reparations")["territories"])
		"arms":
			if not at.begins_with("army:"):
				return int(e.s.occ.get(at, -1)) == by
			var a := _army(int(at.get_slice(":", 1)))
			return a.is_empty() or a["units"].is_empty() \
					or (a.get("beaten", {}).has(by) and a["units"].size() <= int(x.get("had", 0)))
	return false


# ================================================================== occupation
func set_occupy(p: PlayerState, rn: String, how: String) -> bool:
	if not how in ["requisition", "administer"] or not e.s.regions.has(rn) or _owner(rn) == p.pid \
			or not _tids(rn).any(func(t): return int(e.s.occ.get(t, -1)) == p.pid):
		return false
	e.s.v66["occupy"][rn] = how
	return true


## A captured Capital or Depot gives up a quarter of the store, once.
func _loot() -> void:
	var tids: Array = e.s.occ.keys()
	tids.sort()
	for tid: String in tids:
		var by := int(e.s.occ[tid])
		var rn := _rn(tid)
		var from := _owner(rn)
		if from < 0 or from == by:
			continue
		var depot: bool = e.s.v66["sites"].get(tid, {}).get("builds", []).any(func(b): return b["id"] == "depot")
		var seat: bool = e.s.TTYPE.get(tid, "") == "Capital" and e.s.players[from].capital == rn
		var mark := "v66_loot|%s|%d" % [tid, by]
		if not (depot or seat) or e.s.stats.has(mark):
			continue
		e.s.stats[mark] = e.s.turn
		var victim: PlayerState = e.s.players[from]
		var got: Array = []
		for good: String in victim.stock.keys():
			var n := int(victim.stock[good]) / int(num("loot_share"))
			if n > 0:
				victim.stock[good] -= n
				e.s.players[by].stock[good] = float(e.s.players[by].stock.get(good, 0.0)) + n
				got.append("%d %s" % [n, "Ore" if good == "Materiel" else good])
		if not got.is_empty():
			e.s.emit("war", {"pid": by, "to": [from], "private": true,
				"text": "%s takes %s from the store of %s" % [_name(by), ", ".join(got), _name(from)]})


# ================================================================== the Upkeep
## Who was beaten this round, for the aim against a beaten army.
func _mark_beaten() -> void:
	for ev: Dictionary in e.s.playback:
		if ev.get("t", "") != "battle":
			continue
		var att := _army(int(ev.get("att", -1)))
		var def := _army(int(ev.get("def", -1)))
		if att.is_empty() or def.is_empty():
			continue
		var winner: Dictionary = att if ev.get("won", false) else def
		var loser: Dictionary = def if ev.get("won", false) else att
		var marks: Dictionary = loser.get("beaten", {})
		marks[int(winner["owner"])] = e.s.turn
		loser["beaten"] = marks
		winner.get("beaten", {}).erase(int(loser["owner"]))


## An army is cut off when no way leads back to its network: through its own land, land it holds some of, land
## nobody owns, or land that lets it through.
func in_supply(a: Dictionary) -> bool:
	var pid := int(a["owner"])
	var rn := _rn(a["ter"])
	if rn == "" or pid < 0:
		return false
	var reach: Dictionary = e.eco.reach(pid) if e.eco != null else {}
	var been := {rn: true}
	var queue: Array = [rn]
	while not queue.is_empty():
		var at: String = queue.pop_back()
		if reach.has(at) or (e.eco == null and _owner(at) == pid):
			return true
		for n: String in e.land.neighbours(at):
			if been.has(n):
				continue
			been[n] = true
			if reach.has(n) or _owner(n) < 0 or _owner(n) == pid or _tids(n).any(func(t): return int(e.s.occ.get(t, -1)) == pid) \
					or (e.pol != null and e.pol.may_cross(pid, n)):
				queue.append(n)
	return false


## §17: the first step of the Upkeep. Sieges, plunder, war score, and aims held long enough are enforced.
func settlement() -> void:
	_mark_beaten()
	var war = e.rules.war
	if war != null:
		war.seen.clear()
		# walls fall at the V4 pace; V6.6 has no starving people out, so every siege counts as already starved
		for a: Dictionary in e.s.armies.duplicate():
			if a.has("siege"):
				a["siege"]["progress"] = int(a["siege"]["progress"]) + int(a.get("siege_train", 0))
				war._siege_round(a, {a["siege"]["tid"]: true})
		war.check_occupation()
	_loot()
	for tid: String in e.s.occ:
		var from := _owner(_rn(tid))
		if from >= 0 and from != int(e.s.occ[tid]):
			_score(int(e.s.occ[tid]), from, 1, "land occupied")
	for a: Dictionary in e.s.armies:
		if a["owner"] < 0 or a["units"].is_empty() or a.get("reserve", false) or in_supply(a):
			continue
		for p: PlayerState in e.s.players:
			if p.pid != a["owner"] and _warring(p.pid, int(a["owner"])):
				_score(p.pid, int(a["owner"]), 1, "their army is cut off")
	for x: Dictionary in e.s.v66["aims"]:
		if not x["done"]:
			x["held"] = int(x["held"]) + 1 if _warring(x["by"], _foe(x)) and holds(x) else 0
	# if both sides have earned it at once, the hidden seat order says whose terms end the war
	for pid: int in e.seat_order():
		for x: Dictionary in e.s.v66["aims"].duplicate():
			if x["by"] != pid or x["done"] or int(x["held"]) < int(num("enforce_upkeeps")) or not e.s.v66["aims"].has(x):
				continue
			if not x.has("free") and war_score(pid, x["on"]) - war_score(x["on"], pid) < int(num("enforce_lead")):
				continue
			enforce(x)
	for rn: String in e.s.v66["occupy"].keys():
		if not _tids(rn).any(func(t): return e.s.occ.has(t)):
			e.s.v66["occupy"].erase(rn)


## Carry out an aim: the winner takes what it named, the score is spent and the war ends.
func enforce(x: Dictionary) -> void:
	var by: int = x["by"]
	var on: Variant = _foe(x)
	var at: String = x["at"]
	x["done"] = true
	e.s.emit("peace", {"pid": by, "text": "%s enforces its aim: %s" % [_name(by), _aim_text(x)]})
	match x["aim"]:
		"annex":
			var mood := int(num("annex_mood")) - (1 if e.s.v66["occupy"].get(at, "") == "requisition" else 0)
			transfer(at, by, 1, mood)
		"liberate":
			var friends := [by] + _allies(by)
			for f: int in friends:
				if _lost(f).has(at):
					var stage := int(_lost(f)[at]["stage"])
					transfer(at, f, stage, int(num("liberate_mood")))
					break
		"open":
			_open_way(x)
		"reparations":
			x["paying"] = int(num("reparations")["rounds"])
		"arms":
			_disarm(x)
	if not x.has("free"):
		e.rules.dip.spend_score(by, x["on"], war_score(by, x["on"]), "spent on the settlement")
	end_war(by, on)


func _open_way(x: Dictionary) -> void:
	var by: int = x["by"]
	var at: String = x["at"]
	var keys: Array = []
	if e.s.v66["links"].has(at):
		keys = [at]
	else:
		var rn := _rn(at)
		keys = e.s.v66["links"].keys().filter(func(k): return e.s.v66["links"][k]["kind"] == "sea" \
				and (e.s.v66["links"][k]["a"] == rn or e.s.v66["links"][k]["b"] == rn))
	# transit is for the way named: the regions at its ends (or the port's), not all the loser's land
	var ways: Array = [_rn(at)] if e.s.T.has(at) else [e.s.v66["links"][at]["a"], e.s.v66["links"][at]["b"]]
	for rn: String in ways:
		if _owner(rn) == x["on"]:
			e.s.v66["transit"]["%s|%d" % [rn, by]] = 999
	for key: String in keys:
		var l: Dictionary = e.s.v66["links"][key]
		l["bonus"] = int(l["bonus"]) + int(num("open_capacity"))
		if e.eco != null:
			l["cap"] = e.eco.cap(key)


## Two units disbanded, the weakest first, their people sent home, and three rounds shut out of the winner's land.
func _disarm(x: Dictionary) -> void:
	var by: int = x["by"]
	var on: int = x["on"]
	for i in int(num("arms")["disband"]):
		var host := {}
		var at := -1
		var low := INF
		for a: Dictionary in _armies(on):
			for j in a["units"].size():
				var u: Dictionary = a["units"][j]
				var worth: float = e.rules.war.power(u) * float(u["hp"])
				if worth < low:
					low = worth
					host = a
					at = j
		if host.is_empty():
			break
		if host["units"][at]["t"] != _v4("Militia"):
			e.land.add_people(e.s.players[on].capital, 1)
		host["units"].remove_at(at)
		if host["units"].is_empty():
			e.s.armies.erase(host)
	x["until"] = e.s.turn + int(num("arms")["truce_rounds"])
	_shut_out(x)


## The V4 march already turns armies back at a region under a "Withdraw"; it binds only the loser.
func _shut_out(x: Dictionary) -> void:
	for rn: String in _mine(x["by"]):
		if e.rules.dip.barred(x["on"], rn):
			continue
		e.s.treaties.append({"id": e.s.next_id, "kind": "Withdraw", "a": x["on"], "b": x["by"], "from": e.s.turn,
			"until": x["until"], "data": {"giver": x["on"], "region": rn}})
		e.s.next_id += 1


## Peace between two sides: occupations lifted, unfinished aims dropped.
func end_war(a: int, b: Variant) -> void:
	if not _warring(a, b):
		return
	if b is String:
		e.s.wars.erase(_key(a, b))
		for tid: String in e.s.occ.keys():
			if int(e.s.occ[tid]) == a and String(e.s.regions[_rn(tid)]["npc"]) == b:
				e.s.occ.erase(tid)
				e.s.occ_since.erase(tid)
		for army: Dictionary in _armies(a):
			if army.has("siege") and String(e.s.regions[_rn(army["siege"]["tid"])]["npc"]) == b:
				army.erase("siege")
	else:
		e.rules.dip.make_peace(a, int(b))
	for x: Dictionary in e.s.v66["aims"].duplicate():
		if not x["done"] and (aims_against(a, b).has(x) or (b is int and aims_against(b, a).has(x))):
			e.s.v66["aims"].erase(x)
	if e.est != null:
		e.est.event(a, "peace", {"with": b if b is int else -1})
		if b is int:
			e.est.event(b, "peace", {"with": a})


## §17: reserves arrive, hits mend, debts of war are paid, long wars weigh on both sides.
func tick() -> void:
	for a: Dictionary in e.s.armies:
		if a.get("reserve", false) and a.has("ready_at") and int(a["ready_at"]) <= e.s.turn:
			a["reserve"] = false
			a.erase("ready_at")
		# what a card lent for one round
		for k: String in ["boost", "edge", "passage", "siege_train", "siege_gun"]:
			a.erase(k)
	for pid: int in e.seat_order():
		var p: PlayerState = e.s.players[pid]
		_mend(p)
		_conscripts(p)
		if _policy(pid, "professional"):
			for a: Dictionary in _armies(pid):
				if not a.get("reserve", false) and a["units"].all(func(u): return float(u["hp"]) >= 10.0):
					a["edge"] = 1
	_reparations()
	_exhaustion()
	for x: Dictionary in e.s.v66["aims"]:
		if x["done"] and x["aim"] == "arms" and int(x.get("until", -1)) > e.s.turn:
			_shut_out(x)


func _mend(p: PlayerState) -> void:
	for a: Dictionary in _armies(p.pid):
		if not in_supply(a):
			continue
		for u: Dictionary in a["units"]:
			if float(u["hp"]) < 10.0 and float(p.stock.get("Arms", 0.0)) >= float(num("arms_per_hit")):
				p.stock["Arms"] -= float(num("arms_per_hit"))
				u["hp"] = minf(10.0, float(u["hp"]) + float(num("hit_hp")))


func _conscripts(p: PlayerState) -> void:
	var marks: Dictionary = e.s.v66["nations"][p.pid]["marks"]
	var n := _count(p.pid)
	if n < int(marks.get("units", n)) and _policy(p.pid, "conscription"):
		e.land.mood(p.capital, -1, "Conscripts lost")
	marks["units"] = n


func _reparations() -> void:
	var t: Dictionary = num("reparations")
	for pid: int in e.seat_order():
		for x: Dictionary in e.s.v66["aims"]:
			if x["by"] != pid or int(x.get("paying", 0)) <= 0:
				continue
			x["paying"] -= 1
			var from: PlayerState = e.s.players[x["on"]]
			var to: PlayerState = e.s.players[pid]
			if from.gold >= float(t["gold"]):
				from.gold -= float(t["gold"])
				to.gold += float(t["gold"])
				continue
			var goods: Array = from.stock.keys()
			goods.sort_custom(func(a, b): return float(from.stock[a]) > float(from.stock[b]))
			if goods.is_empty():
				continue
			var n := mini(int(t["goods"]), int(from.stock[goods[0]]))
			from.stock[goods[0]] -= n
			to.stock[goods[0]] = float(to.stock.get(goods[0], 0.0)) + n


func _exhaustion() -> void:
	var tired := {}
	for w: Dictionary in e.s.wars.values():
		if w["b"] is String or e.s.turn - int(w["from"]) < int(num("exhaustion_after")):
			continue
		tired[int(w["a"])] = true
		tired[int(w["b"])] = true
	for pid: int in e.seat_order():
		if tired.has(pid):
			for rn: String in _mine(pid):
				e.land.mood(rn, -1, "War exhaustion")


# ================================================================== regiments
func ready(a: Dictionary) -> bool:
	return not a.get("reserve", false)


## May this march be ordered? A reserve, or militia alone, stays on its own or open ground.
func may_march(p: PlayerState, args: Dictionary) -> bool:
	var a := _army(int(args.get("army", -1)))
	if a.is_empty() or a["owner"] != p.pid:
		return false
	if ready(a) and a["units"].any(func(u): return u["t"] != _v4("Militia")):
		return true
	var v: Variant = args.get("hex")
	var k: Vector2i = v if v is Vector2i else Vector2i(int(v[0]), int(v[1]))
	if not e.s.mhex.index.has(k):
		return false
	var holder: Variant = e.rules.ter.holder(e.s.mhex.tid[e.s.mhex.index[k]])
	return holder == null or (holder is int and holder == p.pid)


func set_reserve(p: PlayerState, army: int, on: bool) -> bool:
	var a := _army(army)
	if a.is_empty() or a["owner"] != p.pid:
		return false
	if on:
		# nobody stands down in another's land
		var holder: Variant = e.rules.ter.holder(a["ter"])
		if (a.get("reserve", false) and not a.has("ready_at")) or (holder != null and not (holder is int and holder == p.pid)):
			return false
		a["reserve"] = true
		a.erase("ready_at")
		a["order"] = {}
		return true
	if not a.get("reserve", false) or a.has("ready_at"):
		return false
	a["ready_at"] = e.s.turn
	if e.est != null:
		e.est.event(p.pid, "mobilised", {})
	return true


## What the ready units take at Upkeep. Grain is left in fractions: the nation rounds up once, with its people.
func upkeep_units(pid: int) -> Dictionary:
	var units := 0
	var mouths := 0.0
	var engines := 0
	for a: Dictionary in _armies(pid):
		if a.get("reserve", false):
			continue
		var half: float = 0.5 if Terrain.has_spec(a, "Quartermaster") else 1.0
		units += a["units"].size()
		mouths += a["units"].size() * half
		engines += a["units"].filter(func(u): return u["t"] == _v4("Engine")).size()
	var grain := mouths / float(num("units_per_grain"))
	if _policy(pid, "provisioning"):
		grain *= 0.5
	var gold: int = units / int(num("professional_units_per_gold" if _policy(pid, "professional") else "units_per_gold"))
	if units > 0 and e.est != null and e.est.opposed(pid, "Army"):
		gold += 1
	return {"grain": grain, "gold": gold, "fuel": engines}


func _regulars(pid: int) -> int:
	var n := 0
	for a: Dictionary in _armies(pid):
		n += a["units"].filter(func(u): return u["t"] != _v4("Militia")).size()
	return n


## Raise one unit in region rn (the card has been paid for by the caller). Regulars take a person and need
## Integrated land; militia need Secured. A new regiment waits one Upkeep unless `at_once`.
func raise(p: PlayerState, unit: String, rn: String, at_once := false) -> bool:
	var d := _unit(unit)
	if d.is_empty() or not e.s.v66["regions"].has(rn) or _owner(rn) != p.pid:
		return false
	var r: Dictionary = e.s.v66["regions"][rn]
	var militia: bool = not d["person"]
	var opening: bool = e.s.turn == 0      # the starting army's people are counted outside the twelve
	if unit == "Guards":
		return _promote(p, rn)
	if int(r["stage"]) < (2 if militia else 3):
		return false
	if not militia and not opening and int(r["people"]) < 2:
		return false
	if not militia and _policy(p.pid, "professional") and _regulars(p.pid) >= int(num("professional_max")):
		return false
	var tids: Array = _tids(rn).filter(func(t): return not e.s.occ.has(t))
	tids.sort_custom(func(x, y): return int(e.s.TTYPE.get(x, "") != "Capital") < int(e.s.TTYPE.get(y, "") != "Capital"))
	var now: bool = at_once or militia or _backs(p.pid, "Army")
	var war = e.rules.war
	var host := {}
	for a: Dictionary in _armies(p.pid):
		if _rn(a["ter"]) == rn and a["units"].size() < war.army_cap(a) \
				and (not a.get("reserve", false) if now else a.has("ready_at")):
			host = a
			break
	if host.is_empty():
		for tid: String in tids:
			host = _new_army(p, tid)
			if not host.is_empty():
				host["reserve"] = not now
				if not now:
					host["ready_at"] = e.s.turn
				break
	if host.is_empty():       # no free ground: join whoever is there
		for a: Dictionary in _armies(p.pid):
			if _rn(a["ter"]) == rn and a["units"].size() < war.army_cap(a):
				host = a
				break
	if host.is_empty():
		return false
	host["units"].append({"t": d["v4"], "hp": 10.0})
	if not militia and not opening:
		r["people"] = int(r["people"]) - 1
	return true


## The V4 army with its general, who is one of the V6.6 kinds and is appointed, not chosen from a popup.
func _new_army(p: PlayerState, tid: String) -> Dictionary:
	var had: int = p.pending.size()
	var a: Dictionary = e.rules.war.new_army(p.pid, tid)
	if a.is_empty():
		return a
	p.pending.resize(had)
	var pool: Array = num("generals")
	var spec: String = pool[absi(hash([e.s.secret_seed, p.pid, a["general"]["nth"], "general66"])) % pool.size()]
	a["general"]["spec"] = spec
	a["general"]["name"] = e.rules.war.general_name(p.pid, int(a["general"]["nth"]), spec)
	# General Staff: a person picks from all five
	if not p.is_cpu and e.s.v66["nations"][p.pid]["mods"].has("staff"):
		p.pending.append({"kind": "general", "options": pool.duplicate(), "ctx": {"army": a["id"], "vet": false}})
	return a


func _promote(p: PlayerState, rn: String) -> bool:
	var armies := _armies(p.pid)
	armies.sort_custom(func(x, y): return int(_rn(x["ter"]) != rn) < int(_rn(y["ter"]) != rn))
	for a: Dictionary in armies:
		for u: Dictionary in a["units"]:
			if u["t"] == _v4("Infantry"):
				u["t"] = _v4("Guards")
				return true
	return false
