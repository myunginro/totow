## Three estates a nation (§10): a stance each, moved only by real events and petitions, and one petition
## at a time whose task is checked against the state. No loyalty points.
extends RefCounted

var e


func _init(engine) -> void:
	e = engine


func _q() -> Dictionary:
	return Data66.table("estates")


func _data(estate: String) -> Dictionary:
	return _q()["estates"][estate]


func _nation(pid: int) -> Dictionary:
	return e.s.v66["nations"][pid]


func setup() -> void:
	for p: PlayerState in e.s.players:
		var n := _nation(p.pid)
		var three: Array = n["estates"]
		if three.size() != 3 or not three.all(func(x): return _q()["estates"].has(x)):
			var profiles: Dictionary = _q()["profiles"]
			three = profiles.get(n["profile"], profiles.get(p.civ, profiles.values()[p.pid % profiles.size()])).duplicate()
			n["estates"] = three
		p.estates = three.duplicate()
		n["stance"] = {}
		n["ignored"] = {}
		for estate: String in three:
			n["stance"][estate] = 0
		n["petition"] = {}
		n["marks"]["met"] = []
		_offer(p, "")


# ------------------------------------------------------------------ stances
## What another part asks before giving an estate's help.
func backing(pid: int, estate: String) -> bool:
	return int(_nation(pid)["stance"].get(estate.capitalize(), 0)) == 1


func opposed(pid: int, estate: String) -> bool:
	var stance: Dictionary = _nation(pid)["stance"]
	var name_ := estate.capitalize()
	if int(stance.get(name_, 0)) != -1:
		return false
	# Emergency Powers silences one of them: the first, in the nation's own order
	if _emergency(pid):
		for other: String in _nation(pid)["estates"]:
			if int(stance.get(other, 0)) == -1:
				return other != name_
	return true


func _emergency(pid: int) -> bool:
	return e.deck != null and e.deck.policy(pid, "emergency")


func _shift(pid: int, estate: String, by: int) -> void:
	var stance: Dictionary = _nation(pid)["stance"]
	stance[estate] = clampi(int(stance.get(estate, 0)) + by, -1, 1)


# ------------------------------------------------------------------ reactions
static func _key(kind: String, data: Dictionary) -> String:
	return "policy:%s" % data.get("id", data.get("policy", "")) if kind == "policy" else kind


## A pure preview: who would nod or frown. An estate answers one kind of event once a round, so that
## three hungry regions are one grievance.
func reaction(pid: int, kind: String, data: Dictionary) -> Array:
	var key := _key(kind, data)
	var felt: Dictionary = _nation(pid)["marks"].get("felt", {})
	var out: Array = []
	for estate: String in _nation(pid)["estates"]:
		if felt.get("turn", -1) == e.s.turn and "%s|%s" % [estate, key] in felt.get("keys", []):
			continue
		var d := _data(estate)
		if d["likes"].has(key):
			out.append([estate, 1, d["likes"][key]])
		elif d["dislikes"].has(key):
			out.append([estate, -1, d["dislikes"][key]])
	return out


func event(pid: int, kind: String, data: Dictionary) -> void:
	if pid < 0 or pid >= e.s.v66["nations"].size():
		return
	var marks: Dictionary = _nation(pid)["marks"]
	if kind == "peace":
		_record_peace(pid, int(data.get("with", -1)))
	_record(marks, kind, data)
	var felt: Dictionary = marks.get("felt", {})
	if felt.get("turn", -1) != e.s.turn:
		felt = {"turn": e.s.turn, "keys": []}
	for r: Array in reaction(pid, kind, data):
		_shift(pid, r[0], r[1])
		felt["keys"].append("%s|%s" % [r[0], _key(kind, data)])
	marks["felt"] = felt


## Deeds that standing and the petitions look back on.
func _record(marks: Dictionary, kind: String, data: Dictionary) -> void:
	match kind:
		"survey":
			marks["surveys"] = int(marks.get("surveys", 0)) + 1
		"wonder":
			var restored: Array = marks.get("restored", [])
			restored.append(String(data.get("tid", "")))
			marks["restored"] = restored
		"circle_sealed":
			var sealed: Array = marks.get("sealed", [])
			sealed.append(String(data.get("tid", "")))
			marks["sealed"] = sealed


## A peace to be watched for The Settlement. Not for the side that had an aim carried out against it.
func _record_peace(pid: int, other: int) -> void:
	for aim: Dictionary in e.s.v66.get("aims", []):
		if aim.get("done", false) and int(aim.get("by", -1)) == other and int(aim.get("on", -1)) == pid:
			return
	var marks: Dictionary = _nation(pid)["marks"]
	var peaces: Array = marks.get("peaces", [])
	peaces.append({"with": other, "turn": e.s.turn})
	marks["peaces"] = peaces


# ------------------------------------------------------------------ petitions
func _mine(pid: int) -> Array:
	return e.s.v66["regions"].keys().filter(func(rn): return int(e.s.regions.get(rn, {}).get("owner", -1)) == pid)


func _sites(pid: int) -> Array:
	var out: Array = []
	for rn: String in _mine(pid):
		for tid: String in e.s.regions[rn].get("terr", {}):
			if e.s.v66["sites"].has(tid):
				out.append([rn, tid, e.s.v66["sites"][tid]])
	return out


## What the task counts, read from the real state.
func count(pid: int, task: String) -> int:
	var p: PlayerState = e.s.players[pid]
	var n := 0
	match task:
		"plant", "housing":
			var plants: Array = Data66.table("standing")["plants"]
			for row: Array in _sites(pid):
				for b: Dictionary in row[2].get("builds", []):
					if (task == "housing" and b["id"] == "housing"):
						n += 1
					elif task == "plant" and b["id"] in plants:
						n += int(b.get("level", 1))
		"deposit":
			for row: Array in _sites(pid):
				if String(row[2].get("good", "")) != "":
					n += int(row[2].get("level", 0))
		"growth":
			for rn: String in _mine(pid):
				n += int(e.s.v66["regions"][rn].get("people", 0))
		"road":
			for l: Dictionary in e.s.v66["links"].values():
				if l["kind"] in ["road", "rail"] and _touches(pid, l):
					n += 1
		"contract":
			for c: Dictionary in e.s.v66.get("contracts", []):
				if (int(c.get("from", -1)) == pid or int(c.get("to", -1)) == pid) and int(c.get("until", 0)) >= e.s.turn:
					n += 1
		"treasury":
			n = int(p.gold)
		"regiment":
			for a: Dictionary in e.s.armies:
				if int(a["owner"]) == pid:
					n += a["units"].size()
		"claim":
			n = _mine(pid).size()
		"survey":
			n = int(_nation(pid)["marks"].get("surveys", 0))
	return n


func _touches(pid: int, link: Dictionary) -> bool:
	return int(e.s.regions.get(link.get("a", ""), {}).get("owner", -1)) == pid \
			or int(e.s.regions.get(link.get("b", ""), {}).get("owner", -1)) == pid


## In hand, or sure to be drawn in the next two rounds.
func _reachable(p: PlayerState, card: String) -> bool:
	var id := "C:" + card
	if p.hand.has(id) or p.deck.slice(maxi(0, p.deck.size() - 10)).has(id):
		return true
	return p.deck.size() + p.discard.size() <= 10 and p.discard.has(id)


## The card's legal uses now that would count towards the task. Works come anew each round, so they do not
## count against it.
func targets_for(p: PlayerState, task: String) -> Array:
	var card: String = _q()["tasks"][task].get("card", "")
	if e.cards == null or card == "" or not _reachable(p, card):
		return []
	var works: float = p.works
	p.works = maxf(works, float(_q()["works_in_reach"]))
	var out: Array = e.cards.targets(p, "C:" + card)
	p.works = works
	if task == "road":
		out = out.filter(func(at): return _touches(p.pid, e.s.v66["links"].get(at.get("link", ""), {})))
	return out


## The coming Upkeep already adds someone.
func _can_grow(p: PlayerState) -> bool:
	return e.eco != null and not e.eco.forecast(p.pid).get("grow", []).is_empty()


## Buy orders of others that this nation may fill on its own say: a contract it need not ask anyone for.
func open_orders(pid: int) -> Array:
	if e.pol == null:
		return []
	return e.s.v66.get("buy", {}).keys().filter(func(to):
		var o: Dictionary = e.s.v66["buy"][to]
		return int(to) != pid and e.pol.why_contract(pid, int(to), o["good"], int(o["n"]), int(o["price"]),
				int(e.pol.num("contract")["sell_rounds"])) == "")


## Whether this nation could meet the task within the two rounds, by its own doing.
func possible(pid: int, task: String) -> bool:
	var p: PlayerState = e.s.players[pid]
	var t: Dictionary = _q()["tasks"][task]
	if _mine(pid).is_empty():
		return false
	if t.has("card") and targets_for(p, task).is_empty():
		return false
	match task:
		"growth":
			return _can_grow(p)
		"contract":
			return not open_orders(pid).is_empty()
		"treasury":
			return count(pid, "growth") >= 8            # taxes outrun upkeep
	return true


## A petition from the next estate that has something this nation can do. `last` waits its turn.
func _offer(p: PlayerState, last: String) -> void:
	var n := _nation(p.pid)
	var three: Array = n["estates"]
	if three.is_empty() or e.s.turn >= int(Data66.table("standing")["rounds"]) - 1:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([e.s.secret_seed, e.s.turn, "petition", p.pid])
	var start := rng.randi_range(0, three.size() - 1) if last == "" else (three.find(last) + 1) % three.size()
	for i in three.size():
		var estate: String = three[(start + i) % three.size()]
		var tasks: Array = _data(estate)["tasks"].filter(func(t): return possible(p.pid, t))
		if tasks.is_empty():
			continue
		var task: String = tasks[rng.randi_range(0, tasks.size() - 1)]
		var t: Dictionary = _q()["tasks"][task]
		var goal := count(p.pid, task) + int(t["add"])
		var reward := _reward(p, estate, rng)
		n["petition"] = {"estate": estate, "task": task, "goal": goal, "until": e.s.turn + int(_q()["open_rounds"]),
			"state": "offered", "words": String(t["words"]) % goal if task == "treasury" else String(t["words"]), "reward": reward}
		e.s.emit("petition", {"pid": p.pid, "text": "The %s petition %s." % [estate, p.civ], "to": [p.pid]})
		return


func _reward(p: PlayerState, estate: String, rng: RandomNumberGenerator) -> Dictionary:
	var owned: Array = p.all_cards()
	var kinds := ["card"]
	if e.cards != null and owned.any(func(c): return not p.upgrades.has(c) and e.cards.data(c).has("plus")):
		kinds.append("improve")
	if owned.size() > 8:
		kinds.append("remove")
	var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	if kind == "card":
		var pool: Array = _data(estate)["cards"]
		var fresh: Array = pool.filter(func(c): return not owned.has("C:" + c))
		if fresh.is_empty():
			fresh = pool
		return {"kind": "card", "card": "C:" + fresh[rng.randi_range(0, fresh.size() - 1)], "words": "a card"}
	return {"kind": kind, "words": "one card improved" if kind == "improve" else "one card removed"}


func answer(p: PlayerState, yes: bool) -> bool:
	var n := _nation(p.pid)
	var petition: Dictionary = n["petition"]
	if petition.is_empty() or petition["state"] != "offered":
		return false
	n["ignored"][petition["estate"]] = 0          # any answer ends a run of silence
	if yes:
		petition["state"] = "accepted"
	else:
		n["petition"] = {}
	return true


func _grant(p: PlayerState, petition: Dictionary) -> void:
	var reward: Dictionary = petition["reward"]
	var why := "The %s keep their promise" % petition["estate"]
	if reward["kind"] == "card":
		_nation(p.pid)["leads"].append({"card": reward["card"], "why": why, "at": {}})
	else:
		p.pending.append({"kind": "dispatch66", "options": [], "only": reward["kind"], "why": why})


## At Upkeep: settle the open petition, end Emergency Powers, and put the next petition.
func tick() -> void:
	for pid: int in e.seat_order():
		var p: PlayerState = e.s.players[pid]
		var n := _nation(pid)
		var was: bool = n["marks"].get("emergency", false)
		if was and not _emergency(pid):
			for estate: String in n["estates"]:
				_shift(pid, estate, -1)
		n["marks"]["emergency"] = _emergency(pid)
		var petition: Dictionary = n["petition"]
		var last := ""
		if not petition.is_empty():
			var estate: String = petition["estate"]
			var done: bool = petition["state"] == "accepted" and count(pid, petition["task"]) >= int(petition["goal"])
			if not done and e.s.turn < int(petition["until"]):
				continue
			if done:
				_shift(pid, estate, 1)
				if not estate in n["marks"]["met"]:
					n["marks"]["met"].append(estate)
				_grant(p, petition)
			elif petition["state"] == "accepted":
				_shift(pid, estate, -1)
			else:
				n["ignored"][estate] = int(n["ignored"].get(estate, 0)) + 1
				if n["ignored"][estate] >= int(_q()["ignored_limit"]):
					n["stance"][estate] = -1
					n["ignored"][estate] = 0
			last = estate
			n["petition"] = {}
		_offer(p, last)
