## The sea: fleets and their missions, sea battles, coastal batteries, landings, blockades and pirates.
## Fleets are {"id", "owner", "sea", "ships": [{"t","hp"}], "mission", "order"}; pirates are owner -2.
extends RefCounted

const Names := preload("res://ui/names.gd")
const MISSIONS := ["patrol", "escort", "raid"]

var s: GameState
var rules
var war
var mh: MiniHex


func _init(state: GameState, r) -> void:
	s = state
	rules = r
	war = r.war
	mh = state.mhex


# ================================================================== fleets and coasts
func fleet(id: int) -> Dictionary:
	for f in s.fleets:
		if f["id"] == id:
			return f
	return {}


## The seas lapping a territory's mini-hexes.
func seas_of(tid: String) -> Array:
	var coast := {}
	for i in mh.hexes_of.get(tid, []):
		for n in MiniHex.neighbours(mh.keys[i]):
			if mh.index.has(n):
				coast[mh.index[n]] = true
	var out: Array = []
	for sea in mh.sea_of:
		if mh.sea_of[sea].any(func(i): return coast.has(i)):
			out.append(sea)
	out.sort()
	return out


func new_fleet(owner: int, sea: String) -> Dictionary:
	var f := {"id": s.next_id, "owner": owner, "sea": sea, "ships": [], "mission": "patrol", "order": {}}
	s.next_id += 1
	s.fleets.append(f)
	return f


## Put a new ship in the water off a Harbour.
func launch(pid: int, tid: String, t: String) -> void:
	var sea: String = seas_of(tid)[0]
	var home: Dictionary = {}
	for f in s.fleets:
		if f["owner"] == pid and f["sea"] == sea and f["ships"].size() < int(war.num("fleet_cap")):
			home = f
			break
	if home.is_empty():
		home = new_fleet(pid, sea)
	home["ships"].append({"t": t, "hp": 10.0})


func speed(f: Dictionary) -> int:
	var out := 9
	for x in f["ships"]:
		out = mini(out, ceili(int(war.unit(x["t"])["speed"]) * war.vigour(x)))
	return 0 if out == 9 else out + int(f.get("boost", 0))


## The shortest run of seas from `from` to `to`, both ends in; [] if there is none.
func route(from: String, to: String) -> Array:
	var prev := {from: ""}
	var queue: Array = [from]
	while not queue.is_empty():
		var x: String = queue.pop_front()
		if x == to:
			var out: Array = [x]
			while prev[out[0]] != "":
				out.push_front(prev[out[0]])
			return out
		for n in s.seas[x]["adj"]:
			if not prev.has(n):
				prev[n] = x
				queue.append(n)
	return []


func _largest_fleet(pid: int) -> int:
	var best := -1
	var n := 0
	for f in s.fleets:
		if f["owner"] == pid and f["ships"].size() > n:
			best = f["id"]
			n = f["ships"].size()
	return best


func guns(f: Dictionary) -> float:
	var admiral: bool = f["owner"] >= 0 and f["id"] == _largest_fleet(f["owner"]) \
			and war.armies_of(f["owner"]).any(func(a): return Terrain.has_spec(a, "Admiral"))
	var t := 0.0
	for x in f["ships"]:
		var g := float(war.unit(x["t"])["guns"])
		if g > 0.0:
			t += (g + (1.0 if admiral else 0.0)) * war.vigour(x) * float(x["hp"]) / 10.0
	return t


func _hull(f: Dictionary) -> float:
	var t := 0.0
	for x in f["ships"]:
		t += float(war.unit(x["t"])["hull"]) * float(x["hp"]) / 10.0
	return t


func _capacity(f: Dictionary) -> int:
	var n := 0
	for x in f["ships"]:
		n += int(war.unit(x["t"]).get("carry", 0))
	return n


# ================================================================== orders
func set_order(p: PlayerState, kind: String, args: Dictionary) -> bool:
	var f := fleet(int(args.get("fleet", -1)))
	if f.is_empty() or f["owner"] != p.pid or f["ships"].is_empty():
		return false
	match kind:
		"mission":
			if not args.get("mission", "") in MISSIONS:
				return false
			f["mission"] = args["mission"]
		"sail":
			var way := route(f["sea"], String(args.get("to", "")))
			if way.size() < 2 or way.size() - 1 > speed(f):
				return false
			f["order"] = {"to": way[-1], "path": way}
		"embark":
			return _order_embark(p, f, args)
	return true


func _order_embark(p: PlayerState, f: Dictionary, args: Dictionary) -> bool:
	var a: Dictionary = war.army(int(args.get("army", -1)))
	var tid: String = args.get("to", "")
	if a.is_empty() or a["owner"] != p.pid or a["units"].is_empty() or not s.T.has(tid):
		return false
	if _capacity(f) < a["units"].size() or not seas_of(a["ter"]).has(f["sea"]):
		return false
	var best: Array = []
	for sea in seas_of(tid):
		var way := route(f["sea"], sea)
		if not way.is_empty() and way.size() - 1 <= speed(f) and (best.is_empty() or way.size() < best.size()):
			best = way
	if best.is_empty():
		return false
	# one army to a fleet
	for b in war.armies_of(p.pid):
		if b["order"].get("fleet", -1) == f["id"]:
			b["order"] = {}
	a["order"] = {"kind": "embark", "fleet": f["id"], "to": tid}
	f["order"] = {"to": best[-1], "path": best}
	return true


# ================================================================== resolving
func resolve() -> void:
	_raids(_sail())
	_battles()
	_batteries()
	_land()
	for f in s.fleets:
		f["order"] = {}
	_drop_empty()


func _sail() -> Array:
	var sailed: Array = []
	for f in s.fleets:
		var way: Array = f["order"].get("path", [])
		if way.is_empty() or way[0] != f["sea"]:
			continue
		way = _open_water(f["owner"], way)
		if way.size() < 2:
			continue
		f["sea"] = way[-1]
		sailed.append(f)
		s.playback.append({"t": "sail", "fleet": f["id"], "path": way.duplicate()})
	return sailed


## A raiding fleet ordered into a sea goes after the warships and shipping it finds there.
func _raids(sailed: Array) -> void:
	for f in sailed:
		var pid: int = f["owner"]
		if pid < 0 or f["mission"] != "raid" or guns(f) <= 0.0:
			continue
		for g in s.fleets:
			var q: int = g["owner"]
			if q >= 0 and q != pid and g["sea"] == f["sea"] and not g["ships"].is_empty() and not war.passes(pid, q) \
					and not war.passes(q, pid) and not war.shut_out(pid, q):
				war.act(pid, q, "raid")


## The part of a course before the first sea a storm has shut.
func _open_water(pid: int, way: Array) -> Array:
	var veil: Variant = rules.get("veil")
	if veil != null:
		for i in range(1, way.size()):
			if veil.sea_closed(way[i], pid):
				return way.slice(0, i)
	return way


func _drop_empty() -> void:
	s.fleets = s.fleets.filter(func(f): return not f["ships"].is_empty())


func _hunts(f: Dictionary) -> bool:
	return f["owner"] == war.PIRATE or f["mission"] != "escort"


func _foes(a: Dictionary, b: Dictionary) -> bool:
	if a["owner"] == war.PIRATE:
		return b["owner"] != war.PIRATE
	return war.hostile(a["owner"], b["owner"])


## One battle a fleet a round, the strongest first; friends of either side in the sea join it.
func _battles() -> void:
	var seas: Array = s.seas.keys()
	seas.sort()
	for sea in seas:
		var here: Array = s.fleets.filter(func(f): return f["sea"] == sea and not f["ships"].is_empty())
		here.sort_custom(func(a, b): return [-guns(a), -_hull(a), a["ships"].size()] < [-guns(b), -_hull(b), b["ships"].size()])
		var busy := {}
		for a in here:
			for b in here:
				if busy.has(a["id"]) or busy.has(b["id"]) or not _foes(a, b) or not (_hunts(a) or _hunts(b)) or guns(a) + guns(b) <= 0.0:
					continue
				var x: Array = here.filter(func(f): return not busy.has(f["id"]) and not _foes(a, f) and _foes(f, b))
				var y: Array = here.filter(func(f): return not busy.has(f["id"]) and not _foes(b, f) and _foes(f, a))
				for f in x + y:
					busy[f["id"]] = true
				_fight(sea, x, y)


func _strength(camp: Array) -> float:
	var g := 0.0
	var h := 0.0
	for f in camp:
		g += guns(f)
		h += _hull(f)
	return sqrt(g * h)


## A fleet on patrol off its own coast guards it better.
func _edge(sea: String, camp: Array) -> float:
	for f in camp:
		if f["owner"] >= 0 and f["mission"] == "patrol" and s.seas[sea]["regions"] \
				and Array(s.seas[sea]["regions"]).any(func(r): return s.regions[r]["owner"] == f["owner"]):
			return 1.0
	return 0.0


func _fight(sea: String, x: Array, y: Array) -> void:
	# the raider comes looking
	if y.any(func(f): return f["mission"] == "raid") and not x.any(func(f): return f["mission"] == "raid"):
		var t := x
		x = y
		y = t
	var con = rules.con
	var chance: float = con.odds(_strength(x), _strength(y), _edge(sea, x), _edge(sea, y))
	var res: Dictionary = con.roll(chance, ["sea", sea, x[0]["ships"].size(), y[0]["ships"].size()])
	var winners := x if res["won"] else y
	var losers := y if res["won"] else x
	var out := 0.0
	var back := 0.0
	for f in winners:
		out += guns(f)
	for f in losers:
		back += guns(f)
	var had := _ships(losers)
	var sides := {"att": x.map(_side), "def": y.map(_side)}      # as they stood, for the battle's popup
	var edges := {"att": _edge_words(sea, x), "def": _edge_words(sea, y)}
	var sunk_l := _damage(losers, out * (1.0 + res["margin"]))
	var sunk_w := _damage(winners, back * 0.5 * (1.0 - res["margin"]))
	var sunk := sunk_l + sunk_w
	for pair in [["att", x], ["def", y]]:
		for i in pair[1].size():
			var e: Dictionary = sides[pair[0]][i]
			e["lost"] = e["ships"] - pair[1][i]["ships"].size()
			e["gone"] = pair[1][i]["ships"].is_empty()
	s.playback.append({"t": "sea_battle", "sea": sea, "att": x[0]["id"], "def": y[0]["id"], "odds": chance, "won": res["won"], "sunk": sunk,
		"sides": sides, "edges": edges})
	var done := {}
	for w in winners:
		for l in losers:
			var p: int = w["owner"]
			var q: int = l["owner"]
			if p < 0 or done.has(p):
				continue
			done[p] = true
			war.act(p, q, "battle")
			war.fought(p, q)
			war.score_battle(p, q, int(had.get(q, 0)), sunk_l, sunk_w)
			rules.event("sea_battle_won", p, {"against": q})
			s.emit("sea_battle", {"pid": p, "at": sea, "to": [q] if q >= 0 else [], "text": "%s wins at sea in %s" % [s.players[p].civ, Names.place(sea)]})
	for f in losers:
		_flee(f)


static func _side(f: Dictionary) -> Dictionary:
	return {"id": f["id"], "owner": f["owner"], "name": "", "ships": f["ships"].size(), "lost": 0, "gone": false}


func _edge_words(sea: String, camp: Array) -> Array:
	var n := _edge(sea, camp)
	return [["Own coast", n]] if n != 0.0 else []


## Ships in a camp, by owner.
func _ships(camp: Array) -> Dictionary:
	var out := {}
	for f in camp:
		out[f["owner"]] = int(out.get(f["owner"], 0)) + f["ships"].size()
	return out


## Sink ships, weakest hull first, until the hits run out. Returns how many went down.
func _damage(camp: Array, hits: float) -> int:
	var ships: Array = []
	for f in camp:
		for x in f["ships"]:
			ships.append([float(war.unit(x["t"])["hull"]) * float(x["hp"]) / 10.0, ships.size(), x, f])
	ships.sort()
	var sunk := 0
	for e in ships:
		if hits <= 0.0:
			break
		if hits >= e[0] - 1e-6:
			hits -= e[0]
			var list: Array = e[3]["ships"]
			list.erase(e[2])
			sunk += 1
		else:
			e[2]["hp"] = float(e[2]["hp"]) - hits / float(war.unit(e[2]["t"])["hull"]) * 10.0
			break
	return sunk


## A beaten fleet runs for a neighbouring sea: one off its own coast if it can.
func _flee(f: Dictionary) -> void:
	var opts: Array = Array(s.seas[f["sea"]]["adj"]).filter(func(sea): return not s.fleets.any(func(g): return g["sea"] == sea and _foes(g, f)))
	if opts.is_empty():
		return
	var mine := func(sea: String) -> int:
		return 0 if Array(s.seas[sea]["regions"]).any(func(r): return s.regions[r]["owner"] == f["owner"]) else 1
	opts.sort_custom(func(a, b): return [mine.call(a), a] < [mine.call(b), b])
	f["sea"] = opts[0]


func _batteries() -> void:
	for tid in s.T:
		var h: Variant = rules.ter.holder(tid)
		if h == null:
			continue
		for id in rules.dev.working(tid):
			var n: int = Content.table("DEVELOPMENTS").get(id, {}).get("effect", {}).get("battery", 0)
			if n <= 0:
				continue
			for sea in seas_of(tid):
				for f in s.fleets:
					if f["sea"] != sea or f["ships"].is_empty() or not war.hostile(f["owner"], h):
						continue
					var rng := RandomNumberGenerator.new()
					rng.seed = hash([s.secret_seed, s.turn, tid, sea, "battery"])
					_damage([f], n * rng.randf_range(0.5, 1.5))


## Armies whose transports got through go ashore.
func _land() -> void:
	var going: Array = s.armies.filter(func(a): return a["order"].get("kind", "") == "embark" and not a["units"].is_empty())
	going.sort_custom(func(a, b): return mh.army_key(a) < mh.army_key(b))
	for a in going:
		var f := fleet(int(a["order"]["fleet"]))
		var tid: String = a["order"]["to"]
		var sea: String = f.get("order", {}).get("to", "")
		# a beaten fleet was driven off with the army still aboard
		if f.is_empty() or f["sea"] != sea or _capacity(f) < a["units"].size() or war.shut_out(a["owner"], rules.ter.holder(tid)) \
				or war.barred(a["owner"], tid):
			continue
		var at := _beach(a, tid, sea)
		if at == Terrain.NO_HEX:
			continue
		var from: Vector2i = mh.army_key(a)
		a["hex"] = at
		a["ter"] = tid
		a["reg"] = s.T[tid]["h"]
		a["cover"] = [at]
		a["landed"] = s.turn
		a["dug"] = 0
		a.erase("siege")
		mh.scout(s, a, [at])
		s.playback.append({"t": "march", "army": a["id"], "path": [from, at], "cover": [at]})
		s.emit("war", {"pid": a["owner"], "text": "%s lands at %s" % [s.players[a["owner"]].civ, Names.place(a["reg"])]})


## The free coastal hex of tid on that sea nearest its middle.
func _beach(a: Dictionary, tid: String, sea: String) -> Vector2i:
	var wet := {}
	for i in mh.sea_of.get(sea, []):
		wet[mh.keys[i]] = true
	var taken := {}
	for b in s.armies:
		if b != a and not b["units"].is_empty():
			for k in mh.footprint(b):
				taken[k] = true
	var mid: Vector2 = mh.centre[rules.ter.hub_of(tid)]
	var best := Terrain.NO_HEX
	var near := INF
	for i in mh.hexes_of.get(tid, []):
		var k: Vector2i = mh.keys[i]
		var d: float = mh.centre[i].distance_squared_to(mid)
		if d < near and not taken.has(k) and MiniHex.neighbours(k).any(func(n): return wet.has(n)):
			near = d
			best = k
	return best


# ================================================================== blockades, trade and pirates
## Who has a warship off this Harbour and is at war with its holder; null if nobody.
func blockader(tid: String) -> Variant:
	var h: Variant = rules.ter.holder(tid)
	if h == null or s.TTYPE.get(tid, "") != "Harbour":
		return null
	var seas := seas_of(tid)
	for f in s.fleets:
		if f["owner"] >= 0 and seas.has(f["sea"]) and guns(f) > 0.0 and war.hostile(f["owner"], h):
			return f["owner"]
	return null


## War score for each harbour shut in, and word of the newly blockaded.
func blockade_round() -> void:
	for tid in s.TTYPE:
		var by: Variant = blockader(tid)
		if by == null:
			continue
		var h: Variant = rules.ter.holder(tid)
		war.score(by, h, "blockade")
		var key := "blockade_" + String(tid)
		if int(s.stats.get(key, -9)) != s.turn - 1 and h is int:
			rules.event("harbour_blockaded", h, {"tid": tid, "by": by})
		s.stats[key] = s.turn


## Seas where enemy or pirate guns outmatch what pid has on guard there.
func unsafe_seas(pid: int) -> Dictionary:
	var threat := {}
	var guard := {}
	for f in s.fleets:
		if f["owner"] == pid and f["mission"] != "raid":
			guard[f["sea"]] = guard.get(f["sea"], 0.0) + guns(f)
		elif f["owner"] != pid and war.hostile(pid, f["owner"]):
			threat[f["sea"]] = threat.get(f["sea"], 0.0) + guns(f)
	var out := {}
	for sea in threat:
		if threat[sea] > guard.get(sea, 0.0):
			out[sea] = true
	return out


## Pirates drift from sea to sea, and new bands gather where they have been cleared.
func pirates() -> void:
	_drop_empty()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, "pirates"])
	var bands: Array = s.fleets.filter(func(f): return f["owner"] == war.PIRATE)
	for f in bands:
		var opts: Array = [f["sea"]] + Array(s.seas[f["sea"]]["adj"])
		f["sea"] = opts[rng.randi_range(0, opts.size() - 1)]
	var open: Array = s.seas.keys().filter(func(sea): return mh.sea_of.has(sea) \
			and not Array(s.seas[sea]["regions"]).any(func(r): return s.regions[r]["owner"] >= 0))
	open.sort()
	for i in maxi(1, s.seats / int(war.num("pirate_seats"))) - bands.size():
		if not open.is_empty():
			var f := new_fleet(war.PIRATE, open[rng.randi_range(0, open.size() - 1)])
			f["mission"] = "raid"
			f["ships"].append({"t": "Pirate Brig", "hp": 10.0})
