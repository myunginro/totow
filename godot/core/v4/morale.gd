## Region morale and ties (rulebook v4: Morale). A holding s.regions[n] carries "morale" 0..4, "zero" (rounds at 0),
## "drift" (round of the last change) and "ties": [{"kind", "with": pid or -1}]. Numbers: MORALE in core.json.
extends RefCounted

const Names := preload("res://ui/names.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


static func num(key: String) -> Variant:
	return Content.table("MORALE")[key]


## Starting morale and each region's ties, from the world seed. Needs homes and circles in place.
func setup() -> void:
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r.get("gone", false):
			continue
		r["morale"] = int(num("start"))
		r["zero"] = 0
		r["drift"] = 0
		r["ties"] = _ties_of(n)


func _ties_of(n: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, "ties", n])
	var r: Dictionary = s.regions[n]
	var weights: Dictionary = num("weights")
	var dist := _distances(n)
	# the nearest nation that is not the region's own
	var near: Array = []
	var best := 999
	for p in s.players:
		if p.pid == r["owner"]:
			continue
		var d := 999
		for m in dist:
			if s.regions[m]["owner"] == p.pid:
				d = mini(d, int(dist[m]))
		if d < best:
			best = d
			near = [p.pid]
		elif d == best and d < 999:
			near.append(p.pid)
	var with: int = -1 if near.is_empty() else near[rng.randi_range(0, near.size() - 1)]
	var fits := {}                                  # kind -> weight
	if with >= 0:
		var close := 2.0 if best <= int(num("near")) else 1.0
		fits["trade"] = float(weights["trade"]) * close
		fits["kin"] = float(weights["kin"]) * close
	var around: Array = dist.keys().filter(func(m): return dist[m] <= 1)
	var capitals: Array = s.players.map(func(p): return p.capital)
	if around.any(func(m): return capitals.has(m)):
		fits["heartland"] = float(weights["heartland"])
	if around.any(func(m): return m != n and s.regions[m]["owner"] != r["owner"]):
		fits["frontier"] = float(weights["frontier"])
	if around.any(func(m): return s.regions[m]["terr"].keys().any(func(t): return s.T[t].has("circle"))):
		fits["faith"] = float(weights["faith"])
	if fits.is_empty():
		fits["frontier"] = 1.0
	var out: Array = []
	for i in 2 if rng.randf() < float(num("two_ties")) else 1:
		if fits.is_empty():
			break
		var sum := 0.0
		for k in fits:
			sum += fits[k]
		var x := rng.randf() * sum
		var kind: String = fits.keys().back()
		for k in fits:
			x -= fits[k]
			if x <= 0.0:
				kind = k
				break
		out.append({"kind": kind, "with": with if kind in ["trade", "kin"] else -1})
		fits.erase(kind)
		# one nation, one tie
		if kind == "trade":
			fits.erase("kin")
		elif kind == "kin":
			fits.erase("trade")
	return out


## Steps from region n to the regions around it.
func _distances(n: String) -> Dictionary:
	var out := {n: 0}
	var open: Array = [n]
	while not open.is_empty():
		var a: String = open.pop_front()
		var r: Dictionary = s.regions[a]
		var adj: Array = r["_adj"].keys() if r.has("_adj") else Array(r["adj"])
		adj.sort()
		for b in adj:
			if not out.has(b) and s.regions.has(b) and not s.regions[b].get("gone", false):
				out[b] = out[a] + 1
				open.append(b)
	return out


# ================================================================== reading
func _holding(region: Variant) -> Dictionary:
	return region if region is Dictionary else s.regions.get(region, {})


func of(region: Variant) -> int:
	return int(_holding(region).get("morale", num("start")))


## The multiplier on a region's output at Upkeep.
func factor(region: Variant) -> float:
	return float(num("factor")[of(region)])


func mood(region: Variant) -> String:
	return num("names")[of(region)]


## The average of p's regions, weighted by their people.
func national(p: PlayerState) -> float:
	var sum := 0.0
	var weight := 0
	var plain := 0.0
	var mine: Array = s.owned(p.pid)
	for r in mine:
		var n := 0
		for tid in r["terr"]:
			n += rules.ppl.count(tid)
		sum += of(r) * n
		weight += n
		plain += of(r)
	if weight > 0:
		return sum / weight
	return float(num("start")) if mine.is_empty() else plain / mine.size()


func low(p: PlayerState) -> bool:
	return national(p) <= float(num("low"))


func ties_text(region: Variant) -> Array:
	var out: Array = []
	for t in _holding(region).get("ties", []):
		var text: String = num("ties")[t["kind"]]
		if int(t["with"]) >= 0:
			text = text % Names.short(s.players[int(t["with"])].civ)
		out.append(text)
	return out


# ================================================================== changing
## The only way a region's morale moves.
func change(region_name: String, n: int, why: String) -> void:
	var r: Dictionary = s.regions.get(region_name, {})
	if r.is_empty() or r.get("gone", false):
		return
	var was := of(r)
	var now := clampi(was + n, 0, int(num("max")))
	if now == was:
		return
	r["morale"] = now
	r["drift"] = s.turn
	if now > 0:
		r["zero"] = 0
	if r["owner"] >= 0:
		s.emit("morale", {"pid": r["owner"], "private": true, "at": region_name,
			"text": "%s is %s: %s" % [Names.place(region_name), mood(r), why]})


func _tied(r: Dictionary, kinds: Array, with := -1) -> bool:
	return r.get("ties", []).any(func(t): return kinds.has(t["kind"]) and (with < 0 or int(t["with"]) == with))


## Change every region of pid tied in one of `kinds` (empty = all of them).
func _move(pid: int, kinds: Array, n: int, why: String, with := -1) -> void:
	for r in s.owned(pid):
		if kinds.is_empty() or _tied(r, kinds, with):
			change(r["name"], n, why)


## pid acts against `other` without the excuse its tied regions would want: -1 in each. Kingdoms have no ties.
func tied_act(pid: int, other: Variant, _cause: Variant = null) -> void:
	if other is int:
		_move(pid, ["trade", "kin"], -1, "their ties to " + Names.short(s.players[other].civ), other)


func on_event(kind: String, pid: int, data: Dictionary) -> void:
	match kind:
		"peace_signed":
			_move(pid, [], 1, "the war is over")
		"territory_lost":
			_move(pid, ["heartland"], -1, "land is lost")
		"rite_cast_in":
			_move(pid, ["faith"], -1, "a rite is cast")
		"hunger":
			var hit := {}
			for tid in data.get("tids", []):
				hit[s.T[tid]["h"]] = true
			for n in hit:
				if s.regions[n]["owner"] == pid:
					change(n, -1, "hunger")
		"claimed":
			_cheer(pid, data.get("tid", ""), false, "new land is claimed")
		"battle_won":
			# the battle is the last one written down for the map
			for i in range(s.playback.size() - 1, -1, -1):
				if s.playback[i]["t"] == "battle":
					var mh: MiniHex = s.mhex
					var hex: Variant = s.playback[i]["hex"]
					if mh.index.has(hex):
						_cheer(pid, mh.tid[mh.index[hex]], true, "a victory")
					break


## A victory or a claim at tid: frontier regions near it like both; a victory also cheers those in or next to it.
func _cheer(pid: int, tid: String, battle: bool, why: String) -> void:
	if not s.T.has(tid):
		return
	var dist := _distances(s.T[tid]["h"])
	for r in s.owned(pid):
		var d := int(dist.get(r["name"], 999))
		if (battle and d <= 1) or (d <= int(num("frontier_reach")) and _tied(r, ["frontier"])):
			change(r["name"], 1, why)


# ================================================================== Upkeep
## Occupation, siege and burning; Disorder at 0; the drift back to Steady; War Weariness when morale is Low.
func upkeep() -> void:
	var start := int(num("start"))
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r.get("gone", false) or r["terr"].is_empty():
			continue
		if r["terr"].keys().any(_hurt):
			change(n, -1, "the land suffers")
		elif of(r) != start and s.turn - int(r.get("drift", 0)) >= int(num("drift_rounds")):
			change(n, signi(start - of(r)), "time passes")
		r["zero"] = int(r.get("zero", 0)) + 1 if of(r) == 0 else 0
		if r["zero"] >= int(num("zero_rounds")) and r["owner"] >= 0:
			r["zero"] = 0
			_disorder(s.players[r["owner"]], r)
	for p in s.players:
		if low(p) and not rules.wars_of(p.pid).is_empty() and not s.owned(p.pid).is_empty() and rules.iss != null:
			rules.iss.add(p, "War Weariness")


func _hurt(tid: String) -> bool:
	return s.occ.has(tid) or rules.ppl.besieged(tid) or int(s.stats.get("burned|" + tid, -1)) == s.turn


func _disorder(p: PlayerState, r: Dictionary) -> void:
	var tids: Array = r["terr"].keys().filter(func(t): return not p.all_cards().has("I:Disorder@" + t))
	if tids.is_empty() or rules.iss == null:
		return
	tids.sort_custom(func(a, b): return [rules.ppl.count(b), a] < [rules.ppl.count(a), b])
	rules.iss.add(p, "Disorder", tids[0])
