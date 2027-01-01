## Standing (§15): four measures of growth since the opening, ten turning points, and the eight-round ending.
## Read at resolved checkpoints only, so nothing planned in secret moves a score.
extends RefCounted

const MEASURES := ["Industry", "Prosperity", "Commerce", "Dominion"]

var e


func _init(engine) -> void:
	e = engine


func _q() -> Dictionary:
	return Data66.table("standing")


func _nation(pid: int) -> Dictionary:
	return e.s.v66["nations"][pid]


func setup() -> void:
	var s: GameState = e.s
	s.rounds = int(_q()["rounds"])
	for p: PlayerState in s.players:
		var n := _nation(p.pid)
		n["history"] = []
		n["legacy"] = {}
		n["legacy_private"] = _deal_private(p.pid)
		# what was held at the opening: anything else is "gained"
		var marks: Dictionary = n["marks"]
		marks["home"] = _mine(p.pid)
	_publish()


func _deal_private(pid: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([e.s.secret_seed, e.s.turn, "legacy", pid])
	var pool: Array = _q()["private_legacy"].duplicate()
	var out: Array = []
	for i in int(_q()["legacy_private"]):
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


# ------------------------------------------------------------------ the land as the score sees it
func _mine(pid: int) -> Array:
	var out: Array = []
	for rn: String in e.s.v66["regions"]:
		if int(e.s.regions.get(rn, {}).get("owner", -1)) == pid:
			out.append(rn)
	return out


func _tids(rn: String) -> Array:
	return e.s.regions.get(rn, {}).get("terr", {}).keys()


func _taken(tid: String, pid: int) -> bool:
	return int(e.s.occ.get(tid, pid)) != pid


## Every territory in other hands. A single garrison does not take the whole region off its owner's score.
func _overrun(rn: String, pid: int) -> bool:
	var tids := _tids(rn)
	return not tids.is_empty() and tids.all(func(t): return _taken(t, pid))


func _plant_levels(rn: String, pid: int) -> int:
	var n := 0
	for tid: String in _tids(rn):
		if _taken(tid, pid):
			continue
		for b: Dictionary in e.s.v66["sites"].get(tid, {}).get("builds", []):
			if b["id"] in _q()["plants"]:
				# a Second Shift batch is not a further level
				n += mini(int(b.get("ran", 0)), int(b.get("level", 1)))
	return n


func _fed_people(rn: String) -> int:
	var r: Dictionary = e.s.v66["regions"][rn]
	if int(r.get("hungry", 0)) > 0 or int(r.get("mood", 2)) < int(_q()["steady"]):
		return 0
	return int(r.get("people", 0))


func _dominion_of(rn: String, stage: int) -> int:
	var r: Dictionary = e.s.v66["regions"][rn]
	var d: Dictionary = _q()["dominion"]
	if stage <= 0:
		return 0
	var lowered := stage - (1 if int(r.get("cut", 0)) > 0 else 0)
	return int(d["stage"][lowered]) + (int(d["prize"]) if String(r.get("prize", "")) != "" else 0)


## Net goods used between pid and each partner, so that goods sent round in a circle earn nothing,
## plus half of what others carried across pid's land. Contracts keep last Upkeep's counts until the next.
func _commerce(pid: int) -> float:
	var flow := {}                     # "partner|good" -> + bought by pid, - sold by pid
	for c: Dictionary in e.s.v66.get("contracts", []):
		var used := int(c.get("used", 0))
		var from := int(c.get("from", -1))
		var to := int(c.get("to", -1))
		if used == 0 or (from != pid and to != pid):
			continue
		var key := "%d|%s" % [from if to == pid else to, c.get("good", "")]
		flow[key] = int(flow.get(key, 0)) + (used if to == pid else -used)
	var total := 0.0
	for key: String in flow:
		total += absi(int(flow[key]))
	return total + _crossed(pid) * 0.5


## Foreign goods that crossed pid's land last Upkeep. The economy's count if it keeps one, else read back from
## the transit Gold it paid (1 for every two units).
func _crossed(pid: int) -> int:
	var report: Dictionary = _nation(pid).get("report", {})
	if report.has("crossed"):
		return int(report["crossed"])
	var paid := int(report.get("gold", {}).get("transit", 0))
	if paid > 0 and e.deck != null and e.deck.policy(pid, "free_trade"):
		paid -= 1
	return paid * int(Data66.table("economy").get("freight_units_per_gold", 2))


## [Industry, Prosperity, Commerce, Dominion] as the land stands now.
func metrics(pid: int) -> Array:
	var plants := 0
	var fed := 0
	var land := 0
	for rn: String in _mine(pid):
		if _overrun(rn, pid):
			continue
		plants += _plant_levels(rn, pid)
		fed += _fed_people(rn)
		land += _dominion_of(rn, int(e.s.v66["regions"][rn].get("stage", 0)))
	for f: Dictionary in e.s.v66.get("free", {}).values():
		if int(f.get("prot", -1)) == pid:
			land += int(_q()["dominion"]["protectorate"])
	return [plants, fed, _commerce(pid), land]


## 20 at the goal, up to 25 at one and a half times the growth, never below 0.
func points(measure: String, value: float) -> int:
	var m: Dictionary = _q()["measures"][measure]
	var q: Dictionary = _q()["points"]
	var g := (value - float(m["open"])) / (float(m["goal"]) - float(m["open"]))
	if g <= 0.0:
		return 0
	if g <= 1.0:
		return roundi(float(q["goal"]) * g)
	return roundi(minf(float(q["cap"]), float(q["goal"]) + float(q["beyond"]) * (g - 1.0)))


## The mean of the Upkeeps given; [] before the first.
func _mean(rows: Array) -> Array:
	if rows.is_empty():
		return []
	var out := [0.0, 0.0, 0.0, 0.0]
	for row: Array in rows:
		for i in out.size():
			out[i] += float(row[i]) / rows.size()
	return out


func _scored(pid: int, mean: Array) -> Dictionary:
	var out := {}
	for i in MEASURES.size():
		out[MEASURES[i]] = 0 if mean.is_empty() else points(MEASURES[i], mean[i])
	out["Legacy"] = int(_q()["legacy_worth"]) * mini(_nation(pid)["legacy"].size(), int(_q()["legacy_max"]))
	return out


func score(pid: int) -> Dictionary:
	return _scored(pid, _mean(_nation(pid)["history"]))


# ------------------------------------------------------------------ rising
## What the viewer knows of a region: 3 inside, 2 seen. Without the fog's view, only one's own land is known.
func _know(viewer: int, pid: int, rn: String) -> int:
	if viewer == pid:
		return 3
	return int(e.look.know(viewer, rn)) if e.look != null else 0


## The score after the next Upkeep if what `viewer` can see coming arrives. Starts from the public
## record, never from the present state, so that nothing out of sight can move it. viewer -1 = pid itself.
func rising(pid: int, viewer: int = -1) -> Dictionary:
	if viewer < 0:
		viewer = pid
	var history: Array = _nation(pid)["history"]
	var last: Array = history[-1] if not history.is_empty() else _opening()
	var next: Array = last.duplicate()
	var mine := _mine(pid)
	for project: Dictionary in e.s.v66.get("projects", []):
		var arg: Dictionary = project.get("arg", {})
		var what := String(arg.get("build", project.get("what", "")))
		var tid := String(project.get("tid", ""))
		if int(project.get("pid", -1)) == pid and what in _q()["plants"] and e.s.T.has(tid) \
				and _know(viewer, pid, e.s.T[tid]["h"]) >= 2:
			next[0] += 1
	for rn: String in mine:
		if _know(viewer, pid, rn) < 3 or _overrun(rn, pid) or e.land == null:
			continue
		var stage := int(e.s.v66["regions"][rn].get("stage", 0))
		if stage < 3 and e.land.stage_need(rn).is_empty():
			next[3] += _dominion_of(rn, stage + 1) - _dominion_of(rn, stage)
	if viewer == pid:
		# growth and contracts are private
		if e.eco != null:
			next[1] += e.eco.forecast(pid).get("grow", []).size()
		next[2] = maxf(float(next[2]), _promised(pid))
	var out := _scored(pid, _mean([last, next]))
	return out


## Net goods a round that pid's running contracts would move.
func _promised(pid: int) -> float:
	var flow := {}
	for c: Dictionary in e.s.v66.get("contracts", []):
		var from := int(c.get("from", -1))
		var to := int(c.get("to", -1))
		if int(c.get("until", 0)) <= e.s.turn or (from != pid and to != pid):
			continue
		var key := "%d|%s" % [from if to == pid else to, c.get("good", "")]
		flow[key] = int(flow.get(key, 0)) + (1 if to == pid else -1) * int(c.get("n", 0))
	var total := 0.0
	for v in flow.values():
		total += absi(int(v))
	return total


func _opening() -> Array:
	return MEASURES.map(func(m): return float(_q()["measures"][m]["open"]))


## {rn: points}: each region's part of a measure's present score.
func shares(pid: int, measure: String) -> Dictionary:
	var at := MEASURES.find(measure)
	if at < 0 or at == 2:          # Commerce is earned between nations, not by a region
		return {}
	var parts := {}
	var total := 0.0
	for rn: String in _mine(pid):
		if _overrun(rn, pid):
			continue
		var v: int = _plant_levels(rn, pid) if at == 0 else (_fed_people(rn) if at == 1
				else _dominion_of(rn, int(e.s.v66["regions"][rn].get("stage", 0))))
		if v > 0:
			parts[rn] = v
			total += v
	var worth: int = score(pid)[measure]
	for rn: String in parts:
		parts[rn] = float(worth) * parts[rn] / total
	return parts


# ------------------------------------------------------------------ turning points
func legacy_list(pid: int) -> Array:
	var n := _nation(pid)
	var ids: Array = _q()["open_legacy"] + n["legacy_private"]
	var out: Array = []
	for id: String in ids:
		var t: Dictionary = _q()["legacy"][id]
		var done: bool = n["legacy"].has(id)
		out.append({"id": id, "name": t["name"], "text": t["text"], "done": done,
			"progress": "Done in round %d" % n["legacy"][id] if done else _progress(pid, id)})
	return out


func _progress(pid: int, id: String) -> String:
	var marks: Dictionary = _nation(pid)["marks"]
	match id:
		"settlement":
			var best := 0
			for x: Dictionary in marks.get("settling", []):
				best = maxi(best, int(x["kept"]))
			return "Terms kept %d of %d Upkeeps" % [best, int(_q()["settlement_upkeeps"])]
		"ashes":
			return "%d troubled regions to restore" % marks.get("troubled", []).size()
		"line":
			var line := _line(pid)
			return "%d of %d regions on the line, %d of %d goods" % [line[0], int(_q()["great_line"]["regions"]),
				line[1], int(_q()["great_line"]["goods"])]
		"indispensable":
			return "%d of %d nations depend on you" % [_dependants(pid), int(_q()["indispensable"]["nations"])]
		"province":
			return "%d gained regions" % _mine(pid).filter(func(rn): return not rn in marks.get("home", [])).size()
		"lamp":
			return "No Wonder restored"
		"compact":
			return "%d estates satisfied" % marks.get("met", []).size()
		"truce":
			var most := 0
			for v in marks.get("truce", {}).values():
				most = maxi(most, int(v))
			return "%d of %d rounds" % [most, int(_q()["truce_rounds"])]
		"keeper":
			return "Veil at %d" % int(maxf(0.0, e.s.veil))
		"door":
			return "%d of %d people" % [int(marks.get("abroad", 0)), int(_q()["abroad"])]
	return ""


## [regions on the best rail line of Integrated regions, goods moved over it last round]
func _line(pid: int) -> Array:
	var held := {}
	for rn: String in _mine(pid):
		if int(e.s.v66["regions"][rn].get("stage", 0)) >= 3 and not _overrun(rn, pid):
			held[rn] = true
	var rails: Array = []
	for l: Dictionary in e.s.v66.get("links", {}).values():
		if l.get("kind", "") == "rail" and held.has(l["a"]) and held.has(l["b"]):
			rails.append(l)
	var best := [0, 0]
	var seen := {}
	for start: String in held:
		if seen.has(start):
			continue
		var group := {start: true}
		var queue := [start]
		while not queue.is_empty():
			var at: String = queue.pop_back()
			for l: Dictionary in rails:
				var other: String = l["b"] if l["a"] == at else (l["a"] if l["b"] == at else "")
				if other != "" and not group.has(other):
					group[other] = true
					queue.append(other)
		seen.merge(group)
		var goods := 0
		for l: Dictionary in rails:
			if group.has(l["a"]):
				goods += int(l.get("used", 0))
		var need := int(_q()["great_line"]["regions"])
		if [mini(group.size(), need), goods] > [mini(best[0], need), best[1]]:
			best = [group.size(), goods]
	return best


func _dependants(pid: int) -> int:
	var buyers := {}
	var depend: Dictionary = e.s.v66.get("depend", {})
	for key: String in depend:
		var parts := key.split("|")
		if parts.size() == 3 and int(parts[1]) == pid and int(depend[key]) >= int(_q()["indispensable"]["rounds"]):
			buyers[parts[0]] = true
	return buyers.size()


func _at_war(a: int, b: int) -> bool:
	return e.rules.at_war(a, b)


func _pact(a: int, b: int) -> bool:
	for t: Dictionary in e.s.treaties:
		if not String(t.get("kind", "")) in ["nap", "guarantee"] or int(t.get("until", e.s.turn)) < e.s.turn or not t.get("b") is int:
			continue
		if (int(t["a"]) == a and int(t["b"]) == b) or (int(t["a"]) == b and int(t["b"]) == a):
			return true
	return false


## Terms that have to last: a won aim or a peace is watched from the Upkeep it is first seen.
func _settlement(pid: int, marks: Dictionary) -> bool:
	var watched: Array = marks.get("settling", [])
	var known: Dictionary = marks.get("settled_keys", {})
	var fresh: Array = []
	for aim: Dictionary in e.s.v66.get("aims", []):
		if int(aim.get("by", -1)) == pid and aim.get("done", false):
			fresh.append(["%d|%s|%s" % [int(aim.get("on", -1)), aim.get("aim", ""), aim.get("at", "")], int(aim.get("on", -1))])
	for peace: Dictionary in marks.get("peaces", []):
		fresh.append(["peace|%d|%d" % [int(peace["with"]), int(peace["turn"])], int(peace["with"])])
	var met := false
	var still: Array = []
	for x: Dictionary in watched:
		var other := int(x["with"])
		if other >= 0 and _at_war(pid, other):
			continue
		x["kept"] = int(x["kept"]) + 1
		met = met or int(x["kept"]) >= int(_q()["settlement_upkeeps"])
		still.append(x)
	for f: Array in fresh:
		if not known.has(f[0]):
			known[f[0]] = true
			still.append({"with": f[1], "kept": 0})
	marks["settling"] = still
	marks["settled_keys"] = known
	return met


## Occupied land keeps its stage, so freeing it is enough. A Mutinous region must first have lost Integrated,
## or letting it starve for one round and feeding it again would be a turning point.
func _ashes(pid: int, marks: Dictionary) -> bool:
	var troubled: Dictionary = marks.get("troubled", {})
	var met := false
	for rn: String in _mine(pid):
		var r: Dictionary = e.s.v66["regions"][rn]
		var whole: bool = int(r.get("stage", 0)) >= 3
		if _tids(rn).any(func(t): return _taken(t, pid)):
			troubled[rn] = true                  # true: it counts once whole again
		elif int(r.get("mood", 2)) == 0:
			troubled[rn] = troubled.get(rn, false) or not whole
		elif troubled.has(rn):
			if not whole:
				troubled[rn] = true
			elif troubled[rn] and int(r.get("mood", 2)) >= int(_q()["steady"]):
				met = true
	marks["troubled"] = troubled
	return met


func _truce(pid: int, marks: Dictionary) -> bool:
	var fought: Dictionary = marks.get("fought", {})
	var truce: Dictionary = marks.get("truce", {})
	var met := false
	for p: PlayerState in e.s.players:
		if p.pid == pid:
			continue
		var key := str(p.pid)
		if _at_war(pid, p.pid):
			fought[key] = true
			truce[key] = 0
		elif fought.has(key):
			truce[key] = int(truce.get(key, 0)) + 1 if _pact(pid, p.pid) else 0
			met = met or truce[key] >= int(_q()["truce_rounds"])
	marks["fought"] = fought
	marks["truce"] = truce
	return met


func _new_province(pid: int, marks: Dictionary) -> bool:
	for rn: String in _mine(pid):
		if not rn in marks.get("home", []) and int(e.s.v66["regions"][rn].get("stage", 0)) >= 3 and not _overrun(rn, pid):
			return true
	return false


## Restored by pid (the card's event records where) and still held.
func _lamp(pid: int, marks: Dictionary) -> bool:
	for tid: String in marks.get("restored", []):
		if e.s.wonders.get(tid, {}).get("restored", false) and e.rules.owner_of(tid) == pid and not _taken(tid, pid):
			return true
	return false


func _keeper(pid: int, marks: Dictionary) -> bool:
	if e.s.veil < 0.0 or e.s.veil > float(_q()["keeper_veil"]):
		return false
	for tid: String in e.s.T:
		var circle: Dictionary = e.s.T[tid].get("circle", {})
		if not circle.is_empty() and (circle.get("sealed", false) or tid in marks.get("sealed", [])) \
				and e.rules.owner_of(tid) == pid and not _taken(tid, pid):
			return true
	return false


func _compact(marks: Dictionary) -> bool:
	var met: Array = marks.get("met", [])
	return Data66.table("estates").get("rivals", []).any(func(pair): return pair[0] in met and pair[1] in met)


## Every turning point is watched by everyone (the record is cheap and a truce starts before it counts),
## but only the open five and one's own two private ones are awarded.
func _turning_points(pid: int) -> void:
	var n := _nation(pid)
	var marks: Dictionary = n["marks"]
	var line := _line(pid)
	var met := {
		"settlement": _settlement(pid, marks),
		"ashes": _ashes(pid, marks),
		"line": line[0] >= int(_q()["great_line"]["regions"]) and line[1] >= int(_q()["great_line"]["goods"]),
		"indispensable": _dependants(pid) >= int(_q()["indispensable"]["nations"]),
		"province": _new_province(pid, marks),
		"lamp": _lamp(pid, marks),
		"compact": _compact(marks),
		"truce": _truce(pid, marks),
		"keeper": _keeper(pid, marks),
		"door": int(marks.get("abroad", 0)) >= int(_q()["abroad"]),
	}
	for id: String in _q()["open_legacy"] + n["legacy_private"]:
		if met[id] and not n["legacy"].has(id):
			n["legacy"][id] = e.s.turn
			e.s.emit("legacy", {"pid": pid, "text": "%s reaches a turning point: %s." % [e.s.players[pid].civ, _q()["legacy"][id]["name"]]})


# ------------------------------------------------------------------ Upkeep and the ending
func _publish() -> void:
	for p: PlayerState in e.s.players:
		p.vp_src = score(p.pid)
		p.vp = 0
		for v in p.vp_src.values():
			p.vp += int(v)


## Once an Upkeep: take the measures, award turning points, and end the game after the last round.
func close() -> void:
	var s: GameState = e.s
	if s.over or int(s.stats.get("v66_closed", -1)) == s.turn:
		return
	s.stats["v66_closed"] = s.turn
	for p: PlayerState in s.players:
		var history: Array = _nation(p.pid)["history"]
		history.append(metrics(p.pid))
		while history.size() > 2:
			history.pop_front()
		_turning_points(p.pid)
	_publish()
	# the data counts for a game of its own length; a longer one has its final session as many rounds before the end
	if s.turn >= s.rounds - int(_q()["rounds"]) + int(_q()["final_after"]) and s.turn < s.rounds and not s.stats.has("countdown_from"):
		s.stats["countdown_from"] = s.turn
		s.emit("countdown", {"text": "The final session begins. %d rounds remain." % (s.rounds - s.turn)})
	if s.turn >= s.rounds:
		s.over = true
		var highest: int = s.players.map(func(p): return p.vp).max()
		s.stats["winners"] = s.players.filter(func(p): return p.vp == highest).map(func(p): return p.pid)
		s.stats["winner"] = s.stats["winners"][0]
