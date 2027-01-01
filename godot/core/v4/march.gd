## Movement and battles. Every army steps together one move point at a time, so armies can meet before they reach
## their frontage; then battles are fought where hostile frontages touch, and undefended land meets its garrison.
## Everything is ordered by where armies stand, never by seat or id.
##
## A "u" below is one army on the move: {"a", "shape" (hexes, head first), "path", "cost", "at", "cover",
## "active" (ordered to move), "halted", "caught", "facing", "column", "met", "lost"}.
extends RefCounted

const Names := preload("res://ui/names.gd")
const COVER := ["forest", "jungle", "hills", "mountains"]    # ground that shelters a defender

var s: GameState
var rules
var war
var mh: MiniHex
var ter: Terrain
var _units: Array = []       # every army's u, ordered by starting hex
var _beaten := {}            # territory -> pid who beat an army defending it this round


func _init(state: GameState, r) -> void:
	s = state
	rules = r
	war = r.war
	mh = state.mhex
	ter = r.ter


func resolve() -> void:
	_form_up()
	_stop_at_peace()
	_attacks()
	_walk()
	_settle()
	_invade()
	_battles()
	_territory()
	war.check_occupation()
	_close()


# ================================================================== forming up
func _u(a: Dictionary, shape: Array) -> Dictionary:
	return {"a": a, "shape": shape, "path": [shape[0]], "cost": [0.0], "at": 0, "cover": shape, "active": false,
		"halted": false, "caught": false, "facing": -1, "column": false, "met": [], "lost": false}


func _form_up() -> void:
	var live: Array = s.armies.filter(func(a): return a["owner"] >= 0 and not a["units"].is_empty())
	live.sort_custom(func(a, b): return mh.army_key(a) < mh.army_key(b))
	var taken := {}
	for a in live:
		var at := mh.army_key(a)
		var shape: Array = mh.footprint(a).filter(func(k): return k == at or not taken.has(k))
		shape = MiniHex.joined(at, shape, MiniHex.cover_max(a))
		for k in shape:
			taken[k] = true
		var u := _u(a, shape)
		_stand(a, shape)
		var order: Dictionary = a.get("order", {})
		match order.get("kind", ""):
			"march":
				_route(u, order)
			"entrench":
				a["dug"] = mini(int(a.get("dug", 0)) + 1, int(war.num("entrench_max")))
		u["active"] = u["active"] or a.get("landed", -1) == s.turn
		_units.append(u)


## Take up an ordered march, cut to what the army can still walk (it may have gained slower units since).
func _route(u: Dictionary, order: Dictionary) -> void:
	var a: Dictionary = u["a"]
	if order["path"][0] != u["shape"][0]:
		return
	var mp := ter.army_mp(a)
	var path: Array = [order["path"][0]]
	var cost: Array = [0.0]
	for i in range(1, order["path"].size()):
		var c: float = order["cost"][i]
		if c > mp + 1e-6 and i > 1:
			break
		path.append(order["path"][i])
		cost.append(minf(c, mp))
	u["path"] = path
	u["cost"] = cost
	u["cover"] = order["cover"] if path.size() == order["path"].size() else [path[-1]]
	u["active"] = true
	a["dug"] = 0


func _stand(a: Dictionary, shape: Array) -> void:
	a["hex"] = shape[0]
	a["cover"] = shape.duplicate()
	a["ter"] = mh.tid[mh.index[shape[0]]]
	a["reg"] = s.T[a["ter"]]["h"]


# ------------------------------------------------------------------ borders and hostility
func _tid(k: Vector2i) -> String:
	return mh.tid[mh.index[k]]


func _holder_at(k: Vector2i) -> Variant:
	return ter.holder(_tid(k))


## A Rift is everyone's to fight: going in is no hostile act.
func _rift(tid: String) -> bool:
	var veil: Variant = rules.get("veil")
	return veil != null and veil.is_rift(tid)


## Has a peace signed this round, or a Withdraw, closed hex k to pid coming from `from`? Armies already inside
## can walk out.
func _shut(pid: int, k: Vector2i, from: Vector2i) -> bool:
	if war.barred(pid, _tid(k)) and s.T[_tid(from)]["h"] != s.T[_tid(k)]["h"]:
		return true
	return war.shut_out(pid, _holder_at(k)) and _holder_at(from) != _holder_at(k) and not _rift(_tid(k))


## Marches stop at a border an End War signed this round, or a Withdraw, keeps them behind.
func _stop_at_peace() -> void:
	for u in _units:
		if not u["active"]:
			continue
		var pid: int = u["a"]["owner"]
		var start: Vector2i = u["path"][0]
		for i in range(1, u["path"].size()):
			if _shut(pid, u["path"][i], u["path"][i - 1]):
				u["path"] = u["path"].slice(0, i)
				u["cost"] = u["cost"].slice(0, i)
				u["cover"] = [u["path"][-1]]
				break
		u["cover"] = u["cover"].filter(func(k): return not _shut(pid, k, start))
		if u["cover"].is_empty():
			u["cover"] = [u["path"][-1]]


## A march ordered onto the army of a nation at peace with it attacks it, if that army means to be there too.
func _attacks() -> void:
	for u in _units:
		var a: Dictionary = u["a"]
		if not u["active"] or a["order"].get("kind", "") != "march":
			continue
		for v in _units:
			var b: Dictionary = v["a"]
			if not a["order"].get("attack", []).has(b["id"]) or war.shut_out(a["owner"], b["owner"]):
				continue
			var at: Array = u["cover"].filter(func(k): return v["cover"].has(k))
			if not at.is_empty():
				war.act(a["owner"], b["owner"], "battle", _tid(at[0]))


## Walking over land is nothing; ending a march or a landing on it starts the hostility, and the occupation.
func _invade() -> void:
	for u in _units:
		var a: Dictionary = u["a"]
		var pid: int = a["owner"]
		var tid: String = a["ter"]
		var h: Variant = ter.holder(tid)
		var arrived: bool = u["path"].size() > 1 and u["at"] == u["path"].size() - 1
		if not u["active"] or not (arrived or a.get("landed", -1) == s.turn) or h == null or _rift(tid):
			continue
		if not war.passes(pid, h) and not war.hostile(pid, h) and not war.shut_out(pid, h):
			war.act(pid, h, "occupy", tid)


# ================================================================== walking
func _foes(u: Dictionary, v: Dictionary) -> bool:
	return u["a"]["id"] != v["a"]["id"] and war.hostile(u["a"]["owner"], v["a"]["owner"])


static func _adjacent(k: Vector2i, shape: Array) -> bool:
	return MiniHex.neighbours(k).any(func(n): return shape.has(n))


static func _touching(x: Array, y: Array) -> bool:
	return x.any(func(k): return _adjacent(k, y))


func _walking(u: Dictionary) -> bool:
	return not u["halted"] and u["at"] < u["path"].size() - 1


func _walk() -> void:
	var touched := {}
	for i in _units.size():
		for j in range(i + 1, _units.size()):
			if _foes(_units[i], _units[j]) and _touching(_units[i]["shape"], _units[j]["shape"]):
				touched[Vector2i(i, j)] = true
	var ticks := 0
	for u in _units:
		ticks = maxi(ticks, ceili(u["cost"][-1]))
	for t in range(1, ticks + 1):
		while _step(t, touched):
			pass


## One hex for every army that can still afford it at tick t. False when nobody can.
func _step(t: int, touched: Dictionary) -> bool:
	var next := {}      # unit index -> the shape it steps into
	for i in _units.size():
		var u: Dictionary = _units[i]
		if _walking(u) and float(u["cost"][u["at"] + 1]) <= t + 1e-6:
			next[i] = _shape_at(u, u["at"] + 1)
	if next.is_empty():
		return false
	var stopped := {}
	for i in next:
		var head: Vector2i = next[i][0]
		for j in _units.size():
			var v: Dictionary = _units[j]
			if not _foes(_units[i], v):
				continue
			var there: Array = next.get(j, v["shape"])
			var swap: bool = next.has(j) and v["shape"].has(head) and _units[i]["shape"].has(there[0])
			if there.has(head) or swap:
				stopped[i] = true
				_meet(i, j)
				if next.has(j):
					stopped[j] = true
	for i in next:
		var u: Dictionary = _units[i]
		if stopped.has(i):
			_halt(u)
			continue
		u["at"] += 1
		var from: Vector2i = u["path"][u["at"] - 1]
		u["facing"] = MiniHex.neighbours(from).find(u["path"][u["at"]])
		u["column"] = _column(u["a"], from, u["path"][u["at"]])
		u["shape"] = next[i]
	_trim()
	_contacts(touched)
	return true


## A frontage or a column's tail never shares a hex with the enemy: the other hexes give way.
func _trim() -> void:
	for u in _units:
		if u["shape"].size() < 2:
			continue
		var foe := {}
		for v in _units:
			if _foes(u, v):
				foe[v["shape"][0]] = true
		var keep: Array = u["shape"].filter(func(k): return k == u["shape"][0] or not foe.has(k))
		u["shape"] = [keep[0]] + keep.slice(1)


func _meet(i: int, j: int) -> void:
	if not _units[i]["met"].has(j):
		_units[i]["met"].append(j)
		_units[j]["met"].append(i)


func _halt(u: Dictionary) -> void:
	if _walking(u):
		u["caught"] = not Terrain.has_spec(u["a"], "Drillmaster")
	u["halted"] = true


## A new contact stops a march. An army deploying against one that stands where it was aimed carries on.
func _contacts(touched: Dictionary) -> void:
	var stop: Array = []
	for i in _units.size():
		for j in range(i + 1, _units.size()):
			var u: Dictionary = _units[i]
			var v: Dictionary = _units[j]
			if not _foes(u, v) or touched.has(Vector2i(i, j)) or not _touching(u["shape"], v["shape"]):
				continue
			touched[Vector2i(i, j)] = true
			for pair in [[u, v], [v, u]]:
				var me: Dictionary = pair[0]
				var other: Dictionary = pair[1]
				var intended: bool = not other["active"] and _touching(me["cover"], other["shape"])
				if _walking(me) and not intended:
					stop.append(me)
	for u in stop:
		_halt(u)


func _on_road(a: Vector2i, b: Vector2i) -> bool:
	var i: int = mh.index[a]
	var j: int = mh.index[b]
	return ter.road_step(i, j) or ter.rail_step(i, j)


## A march along a road goes in column, but not into the region of another's Ancient Wall.
func _column(a: Dictionary, from: Vector2i, to: Vector2i) -> bool:
	return _on_road(from, to) and not ter.walled_out(a["owner"], _tid(to))


## The hexes an army takes up after step i: its frontage on the last one, else a column on a road (1 wide, 1 long
## per 3 units) or a block off it (2 wide).
func _shape_at(u: Dictionary, i: int) -> Array:
	var a: Dictionary = u["a"]
	var path: Array = u["path"]
	var head: Vector2i = path[i]
	if i == path.size() - 1:
		return MiniHex.joined(head, u["cover"], MiniHex.cover_max(a))
	var n: int = a["units"].size()
	var out: Array = [head]
	if _column(a, path[i - 1], head):
		for k in range(i - 1, maxi(-1, i - ceili(n / float(war.num("column_units")))), -1):
			out.append(path[k])
		return out
	var ranks: Array = [head] if n <= int(war.num("block_units")) else [head, path[i - 1]]
	for k in ranks:
		if not out.has(k):
			out.append(k)
		if out.size() >= n:
			break
		var side: Array = MiniHex.neighbours(k).filter(func(x): return MiniHex.neighbours(path[i - 1] if k == head else head).has(x) \
				and mh.index.has(x) and mh.water[mh.index[x]] == 0 and ter.passable(a, mh.index[k], mh.index[x]) and not out.has(x))
		side.sort()
		if not side.is_empty():
			out.append(side[0])
	return out


## Where the walk ended, with no two armies on a hex.
func _settle() -> void:
	var taken := {}
	for u in _units:
		if u["at"] == 0:
			for k in u["shape"]:
				taken[k] = true
	for u in _units:
		if u["at"] == 0:
			continue
		var head: Vector2i = u["shape"][0]
		var back: int = u["at"]
		while taken.has(head) and back > 0:
			back -= 1
			head = u["path"][back]
		var shape: Array = u["shape"].filter(func(k): return not taken.has(k)) if head == u["shape"][0] else [head]
		u["shape"] = MiniHex.joined(head, shape, maxi(MiniHex.cover_max(u["a"]), shape.size()))
		for k in u["shape"]:
			taken[k] = true
		_stand(u["a"], u["shape"])
		s.playback.append({"t": "march", "army": u["a"]["id"], "path": u["path"].slice(0, back + 1), "cover": u["shape"].duplicate()})
		_scout(u["a"], u["path"].slice(0, back + 1))


func _scout(a: Dictionary, way: Array) -> void:
	mh.scout(s, a, way)


# ================================================================== battles
func _battles() -> void:
	var links: Array = []
	for i in _units.size():
		links.append([])
	for i in _units.size():
		for j in range(i + 1, _units.size()):
			var u: Dictionary = _units[i]
			var v: Dictionary = _units[j]
			if _foes(u, v) and (u["active"] or v["active"]) and (_touching(u["shape"], v["shape"]) or u["met"].has(j)):
				links[i].append(j)
				links[j].append(i)
	var seen := {}
	var fights: Array = []
	for i in _units.size():
		if seen.has(i) or links[i].is_empty():
			continue
		# split a group of touching armies into its two camps
		var camp := {i: 0}
		var queue: Array = [i]
		var odd := false
		while not queue.is_empty():
			var x: int = queue.pop_front()
			seen[x] = true
			for y in links[x]:
				if not camp.has(y):
					camp[y] = 1 - camp[x]
					queue.append(y)
				elif camp[y] == camp[x]:
					odd = true
		var group: Array = camp.keys()
		group.sort()
		if not odd:
			fights.append([group.filter(func(x): return camp[x] == 0), group.filter(func(x): return camp[x] == 1)])
			continue
		# three nations all at war with each other: they fight in pairs
		var busy := {}
		for x in group:
			for y in links[x]:
				if not busy.has(x) and not busy.has(y):
					fights.append([[x], [y]])
					busy[x] = true
					busy[y] = true
	var routed: Array = []
	for f in fights:
		routed.append_array(_fight(f[0].map(func(x): return _units[x]), f[1].map(func(x): return _units[x])))
	for r in routed:
		_retreat(r)


func _active(camp: Array) -> bool:
	return camp.any(func(u): return u["active"])


## Its hexes touching the enemy, and those one behind, which support at half strength.
func _engaged(u: Dictionary, foes: Array) -> Dictionary:
	var front: Array = u["shape"].filter(func(k): return foes.any(func(v): return _adjacent(k, v["shape"])))
	if front.is_empty() and not foes.is_empty():
		front = [u["shape"][0]]        # they met head on without touching
	var support: Array = u["shape"].filter(func(k): return not front.has(k) and _adjacent(k, front))
	return {"front": front, "support": support}


## Units on each hex of a frontage, spread evenly, the first hexes taking the odd ones.
static func _spread(u: Dictionary) -> Dictionary:
	var n: int = u["a"]["units"].size()
	var k: int = u["shape"].size()
	var out := {}
	for i in k:
		out[u["shape"][i]] = n / k + (1 if i < n % k else 0)
	return out


## A camp's strength and the units taking part, counting only the engaged.
func _weigh(camp: Array, foes: Array, attacking: bool, estimate := false) -> Dictionary:
	var total := 0.0
	var engaged := {}
	for u in camp:
		var a: Dictionary = u["a"]
		if a["units"].is_empty():
			continue
		var power: float = war.strength(a["units"])
		if estimate:
			power = float(war.num("unseen_power")) * a["units"].size()
		elif attacking and Terrain.has_spec(a, "Cavalier"):
			power += a["units"].filter(func(x): return Terrain.has_tag(x["t"], "cavalry")).size()
		var parts := _engaged(u, foes)
		var on := _spread(u)
		var full := 0
		var half := 0
		for k in parts["front"]:
			full += on[k]
		for k in parts["support"]:
			half += on[k]
		total += power / a["units"].size() * (full + float(war.num("support")) * half)
		engaged[a["id"]] = full + half
	return {"strength": total, "engaged": engaged}


## The directions (0..5) from an army's hexes to the enemy hexes touching them.
func _sides(u: Dictionary, foes: Array) -> Array:
	var out := {}
	for k in u["shape"]:
		var n := MiniHex.neighbours(k)
		for d in 6:
			if foes.any(func(v): return v["shape"].has(n[d])):
				out[d] = true
	var dirs: Array = out.keys()
	dirs.sort()
	return dirs


## The edge for hitting army u from the directions it is touched: 1 from two sides, 2 enveloped or from behind.
func flank_edge(u: Dictionary, dirs: Array) -> int:
	if dirs.is_empty():
		return 0
	# the narrowest run of neighbouring directions holding every contact
	var gap := 0
	for i in dirs.size():
		gap = maxi(gap, posmod(dirs[(i + 1) % dirs.size()] - dirs[i] - 1, 6))
	var arc := 1 if dirs.size() == 1 else 6 - gap
	var opposite: bool = dirs.size() == 2 and arc == 4 and posmod(dirs[1] - dirs[0], 6) == 3
	var out := 2 if arc >= 5 or opposite else (1 if arc == 4 else 0)
	if u["caught"]:
		if dirs.has((u["facing"] + 3) % 6):
			return 2
		# a column struck in the side
		if u["column"] and dirs.any(func(d): return posmod(d - u["facing"], 6) in [2, 4]):
			return maxi(out, 1)
	return out


## Every edge of `camp` against `foes`, as [label, value] pairs. With `seen` (pid and its sight) the camp is a
## rival's and only what that player may see counts: not their general, morale, cards or how they landed.
func _edges(camp: Array, foes: Array, seen: Array = []) -> Array:
	var out: Array = []
	var flank := 0
	for v in foes:
		flank = maxi(flank, flank_edge(v, _sides(v, camp)))
	if flank > 0:
		out.append(["Two sides" if flank == 1 else "Enveloped", flank])
	out.append_array(_home_edges(camp))
	var standing := not _active(camp)
	var front: Array = []
	var theirs: Array = []
	for u in camp:
		front.append_array(_engaged(u, foes)["front"])
	for v in foes:
		theirs.append_array(_engaged(v, camp)["front"])
	if standing and _active(foes):
		out.append(["Holding", 1])
	elif not front.is_empty() and not theirs.is_empty() and _height(front) > _height(theirs):
		out.append(["Higher ground", 1])
	if standing:
		var rough: Array = front.filter(func(k): return s.TT[mh.tid[mh.index[k]]] in COVER)
		if rough.size() * 2 > front.size():
			out.append(["Forest or hills", 1])
		var walls := 0
		var dug := 0
		var stalwart := false
		for u in camp:
			var a: Dictionary = u["a"]
			if rules.owner_of(a["ter"]) == a["owner"]:
				walls = maxi(walls, war.walls_left(a["ter"]) if seen.is_empty() else _walls_seen(seen[0], seen[1], a["ter"]))
			dug = maxi(dug, int(a.get("dug", 0)))
			stalwart = stalwart or (seen.is_empty() and Terrain.has_spec(a, "Stalwart"))
		if walls > 0:
			out.append(["Walls", walls])
		if dug > 0:
			out.append(["Entrenched", dug])
		if stalwart:
			out.append(["Stalwart", 1])
		# V6.6 General Staff: armies in supply hold better
		if seen.is_empty() and rules.has_v66_rules() and camp.any(func(u): return _staffed(u["a"])):
			out.append(["General Staff", 1])
	if camp.any(func(u): return u["caught"]):
		out.append(["Caught on the march", -1])
	return out + _own_edges(camp) if seen.is_empty() else out


func _staffed(a: Dictionary) -> bool:
	return a["owner"] >= 0 and s.v66["nations"][a["owner"]]["mods"].has("staff") and rules.v66.war != null \
			and rules.v66.war.in_supply(a)


func _home_edges(camp: Array) -> Array:
	var home := camp.any(func(u): return war.home_ground(u["a"]["owner"], _tid(u["shape"][0])))
	return [["Home ground", 1]] if home else []


## Walls standing against the besiegers pid sees.
func _walls_seen(pid: int, sight: PackedByteArray, tid: String) -> int:
	var done := 0
	for a in s.armies:
		if a.get("siege", {}).get("tid", "") == tid and ter.army_seen(pid, sight, a):
			done = maxi(done, int(a["siege"]["progress"]))
	return maxi(0, war.walls(tid, ter.land_seen(pid, sight, tid)) - done)


## Edges an army carries with it, whoever it fights.
func _own_edges(camp: Array) -> Array:
	var out: Array = []
	var card := 0
	var landed := false
	var spotter := false
	for u in camp:
		var a: Dictionary = u["a"]
		card = maxi(card, int(a.get("edge", 0)))
		landed = landed or (a.get("landed", -1) == s.turn and not a["units"].all(func(x): return Terrain.has_tag(x["t"], "marine")))
		spotter = spotter or a["units"].any(func(x): return Terrain.has_tag(x["t"], "spotter"))
	if card != 0:
		out.append(["Cards", card])
	# V6.6 Siege Train, improved: the extra gun hit is one more step on the odds
	if rules.has_v66_rules():
		var guns := 0
		for u in camp:
			guns = maxi(guns, int(u["a"].get("siege_gun", 0)))
		if guns > 0:
			out.append(["Siege guns", guns])
	var hunger := 0
	for u in camp:
		hunger = mini(hunger, war.morale_edge(u["a"]))
	if hunger != 0:
		out.append(["Hungry", hunger])
	if landed:
		out.append(["Landing", -1])
	if spotter:
		out.append(["Balloons", 1])
	return out


func _height(hexes: Array) -> float:
	var t := 0.0
	for k in hexes:
		t += mh.level[mh.index[k]]
	return t / hexes.size()


static func _total(edges: Array) -> float:
	var t := 0.0
	for e in edges:
		t += e[1]
	return t


## One battle. Returns the beaten armies, which retreat once every battle has been rolled.
func _fight(x: Array, y: Array) -> Array:
	# the attacker is the side that moved; in a meeting, the one first on the map
	var att := y if _active(y) and not _active(x) else x
	var def := x if att == y else y
	_hostile_acts(att, def)
	var wa := _weigh(att, def, _active(att))
	var wd := _weigh(def, att, _active(def))
	var ea := _edges(att, def)
	var ed := _edges(def, att)
	var con = rules.con
	var chance: float = con.odds(wa["strength"], wd["strength"], _total(ea), _total(ed))
	var hexes: Array = []
	for u in att + def:
		hexes.append_array(_engaged(u, def if att.has(u) else att)["front"])
	hexes.sort()
	var res: Dictionary = con.roll(chance, ["battle", hexes[0]])
	var winners := att if res["won"] else def
	var losers := def if res["won"] else att
	var engaged: Dictionary = wa["engaged"].merged(wd["engaged"])
	var had := {}
	var walled := {}      # nations fighting behind standing walls
	for u in att + def:
		var a: Dictionary = u["a"]
		had[a["owner"]] = int(had.get(a["owner"], 0)) + a["units"].size()
		if not _active([u]) and war.home_ground(a["owner"], a["ter"]) and war.walls_left(a["ter"]) > 0:
			walled[a["owner"]] = true
	var losses := {}
	var routed: Array = []
	var splits: Array = []
	var sides := {"att": att.map(_side), "def": def.map(_side)}      # as they stood, for the battle's popup
	for u in losers:
		var through := _breakthrough(u, winners)
		var share: float = float(war.num("loser_loss")) + float(war.num("loser_loss_margin")) * res["margin"]
		losses[u["a"]["id"]] = war.lose(u["a"]["units"], maxi(1, roundi(engaged.get(u["a"]["id"], 0) * share)))
		if not through.is_empty():
			splits.append([u, through])
		routed.append(u)
	for u in winners:
		losses[u["a"]["id"]] = war.lose(u["a"]["units"], roundi(engaged.get(u["a"]["id"], 0) * float(war.num("winner_loss")) * (1.0 - res["margin"])))
	_count_lost(sides["att"], att)
	_count_lost(sides["def"], def)
	s.playback.append({"t": "battle", "hex": hexes[0], "att": att[0]["a"]["id"], "def": def[0]["a"]["id"], "odds": chance,
		"won": res["won"], "losses": losses, "tid": _tid(hexes[0]), "sides": sides,
		"edges": {"att": ea.duplicate(true), "def": ed.duplicate(true)}})
	for u in winners:
		u["lost"] = u["a"]["units"].is_empty()
	for u in losers:
		u["lost"] = true
		var tid: String = u["a"]["ter"]
		for w in winners:
			if war.hostile(w["a"]["owner"], ter.holder(tid)):
				_beaten[tid] = w["a"]["owner"]
	for sp in splits:
		routed.append_array(_split(sp[0], sp[1]))
	_battlefield(hexes)
	ter.wear(hexes)
	_honours(winners, losers, hexes[0], had, losses, walled)
	for u in winners + losers:
		if u["a"]["units"].is_empty():
			s.armies.erase(u["a"])
	return routed.filter(func(u): return not u["a"]["units"].is_empty())


## One army as it goes into a battle: plain copies only, since a destroyed army is erased.
func _side(u: Dictionary) -> Dictionary:
	var a: Dictionary = u["a"]
	var g: Dictionary = a.get("general", {})
	var units: Array = a["units"].map(func(x): return x["t"])
	return {"id": a["id"], "owner": a["owner"], "name": str(g.get("name", g.get("spec", ""))), "units": units,
		"n": units.size(), "lost": 0, "lost_units": [], "gone": false}


## What each of them lost, read off what it has left.
func _count_lost(entries: Array, camp: Array) -> void:
	for i in entries.size():
		var x: Dictionary = entries[i]
		var left: Array = camp[i]["a"]["units"].map(func(v): return v["t"])
		x["lost"] = x["n"] - left.size()
		x["gone"] = left.is_empty()
		for t in x["units"]:
			if left.has(t):
				left.erase(t)
			else:
				x["lost_units"].append(t)


## V6.6 remembers where battles were fought (Salvage).
func _battlefield(hexes: Array) -> void:
	if rules.has_v66_rules():
		for k in hexes:
			s.stats["battle|" + _tid(k)] = s.turn


## The side that moved attacks. Where both moved, the one in the other's land does, and in the open both do.
func _hostile_acts(att: Array, def: Array) -> void:
	var meeting := _active(att) and _active(def)
	for u in att:
		for v in def:
			var p: int = u["a"]["owner"]
			var q: int = v["a"]["owner"]
			var tid: String = v["a"]["ter"]
			var h: Variant = ter.holder(tid)
			if not war.hostile(p, q):
				continue
			if not meeting or (h is int and h == q):
				war.act(p, q, "battle", tid)
			elif h is int and h == p:
				war.act(q, p, "battle", tid)
			else:
				war.act(p, q, "battle", tid)
				war.act(q, p, "battle", tid)


## A thin hex overrun: the parts of the frontage it held together, or [] if it holds.
func _breakthrough(u: Dictionary, winners: Array) -> Array:
	var on := _spread(u)
	for k in _engaged(u, winners)["front"]:
		if on[k] != 1:
			continue
		var rest: Array = u["shape"].duplicate()
		rest.erase(k)
		var parts: Array = []
		while not rest.is_empty():
			var part := MiniHex.joined(rest[0], rest, rest.size())
			parts.append(part)
			rest = rest.filter(func(h): return not part.has(h))
		if parts.size() > 1:
			parts.sort_custom(func(p, q): return p.size() > q.size())
			return parts
	return []


## Break a beaten army into one army per part; the largest keeps the general. Returns the new ones.
func _split(u: Dictionary, parts: Array) -> Array:
	var a: Dictionary = u["a"]
	var units: Array = a["units"].duplicate()
	var hexes := 0
	for p in parts:
		hexes += p.size()
	var out: Array = []
	for i in range(parts.size() - 1, 0, -1):
		var k := mini(units.size() - 1, maxi(1, roundi(a["units"].size() * parts[i].size() / float(hexes))))
		if k <= 0:
			break
		var b := {"id": s.next_id, "owner": a["owner"], "reg": a["reg"], "ter": a["ter"], "units": units.slice(units.size() - k),
			"general": {"spec": "", "vet": "", "wins": 0}, "order": {}, "dug": 0}
		for key in ["morale", "hungry"]:
			if a.has(key):
				b[key] = a[key]
		units = units.slice(0, units.size() - k)
		s.next_id += 1
		s.armies.append(b)
		_stand(b, parts[i])
		var v := _u(b, parts[i])
		v["lost"] = true
		_units.append(v)
		out.append(v)
	a["units"] = units
	u["shape"] = parts[0]
	_stand(a, parts[0])
	return out


## War score, Reputation, the generals' tallies and what a defeat does at home.
func _honours(winners: Array, losers: Array, hex: Vector2i, had: Dictionary, losses: Dictionary, walled: Dictionary) -> void:
	var pairs := {}
	var lost := {}
	for u in winners + losers:
		var owner: int = u["a"]["owner"]
		lost[owner] = int(lost.get(owner, 0)) + int(losses.get(u["a"]["id"], 0))
	for w in winners:
		for l in losers:
			var p: int = w["a"]["owner"]
			var q: int = l["a"]["owner"]
			if pairs.has(Vector2i(p, q)) or not war.hostile(p, q):
				continue
			pairs[Vector2i(p, q)] = true
			war.fought(p, q)
			war.score_battle(p, q, int(had[q]), int(lost[q]), int(lost[p]), walled.has(q))
			_victory(p, q, hex)
			_defeat(q, p)
		_tally(w["a"])


func _victory(pid: int, against: Variant, hex: Vector2i) -> void:
	rules.event("battle_won", pid, {"against": against, "tid": _tid(hex)})
	var p: PlayerState = s.players[pid]
	var foe: String = Names.kingdom(against) if against is String else s.players[against].civ
	s.emit("battle", {"pid": pid, "at": hex, "to": [] if against is String else [against], "text": "%s beats %s at %s" % [p.civ, foe, Names.territory(s, mh.tid[mh.index[hex]])]})


func _defeat(pid: int, against: int) -> void:
	rules.event("battle_lost", pid, {"against": against})
	var iss: Variant = rules.get("iss")
	if iss != null:
		iss.add(s.players[pid], "War Weariness")


func _tally(a: Dictionary) -> void:
	var g: Dictionary = a["general"]
	g["wins"] = int(g["wins"]) + 1
	if g["wins"] == int(war.num("general_wins")) and g["vet"] == "" and not a["units"].is_empty():
		war.offer_general(a, true)


# ------------------------------------------------------------------ retreat
func _armies_hexes(u: Dictionary) -> Dictionary:
	var all := {}
	var foe := {}
	for a in s.armies:
		if a["id"] == u["a"]["id"] or a["units"].is_empty():
			continue
		for k in mh.footprint(a):
			all[k] = true
			if war.hostile(u["a"]["owner"], a["owner"]):
				foe[k] = true
	return {"all": all, "foe": foe.keys()}


## May the army fall back onto hex k from hex `from`?
func _free(u: Dictionary, from: Vector2i, k: Vector2i, near: Dictionary, any := false) -> bool:
	if not mh.index.has(k) or near["all"].has(k) or near["foe"].has(k) or _adjacent(k, near["foe"]):
		return false
	var i: int = mh.index[from]
	var j: int = mh.index[k]
	if not ter.passable(u["a"], i, j):
		return false
	var pid: int = u["a"]["owner"]
	var h: Variant = ter.holder(mh.tid[j])
	return any or (not war.barred(pid, mh.tid[j]) and (h == null or war.passes(pid, h) or war.hostile(pid, h)))


static func _away(k: Vector2i, foe: Array, from: Vector2) -> float:
	var at := MiniHex._flat(k)
	var d := INF
	for f in foe:
		d = minf(d, at.distance_to(MiniHex._flat(f)))
	if from != Vector2.INF:
		d = minf(d, at.distance_to(from))
	return d


## Fall back one hex, the whole frontage if it can, else drawn in on any free neighbour. No free side: surrender.
## It keeps off the land of nations at peace with it, unless that is the only way out.
## `from` is a place to get away from besides the enemy armies (a garrison's town).
func _retreat(u: Dictionary, from := Vector2.INF, any := false) -> void:
	var a: Dictionary = u["a"]
	var near := _armies_hexes(u)
	var best: Array = []
	var score := -INF
	for d in 6:
		var moved: Array = []
		for k in u["shape"]:
			var n: Vector2i = MiniHex.neighbours(k)[d]
			if _free(u, k, n, near, any):
				moved.append(n)
		if moved.size() == u["shape"].size():
			var v := _away(moved[0], near["foe"], from)
			if v > score:
				score = v
				best = moved
	if best.is_empty():
		var allowed := {}
		var at := Terrain.NO_HEX
		for k in u["shape"]:
			for n in MiniHex.neighbours(k):
				if not u["shape"].has(n) and _free(u, k, n, near, any):
					allowed[n] = true
					var v := _away(n, near["foe"], from)
					if v > score:
						score = v
						at = n
		if at != Terrain.NO_HEX:
			best = MiniHex.grow(at, allowed, mini(u["shape"].size(), MiniHex.cover_max(a)))
	a["dug"] = 0
	if best.is_empty() and not any:
		_retreat(u, from, true)
		return
	if best.is_empty():
		s.playback.append({"t": "retreat", "army": a["id"], "path": [u["shape"][0]], "cover": []})
		s.armies.erase(a)
		s.emit("battle", {"pid": a["owner"], "at": u["shape"][0], "text": "%s's army surrenders at %s" % [s.players[a["owner"]].civ, Names.place(a["reg"])]})
		return
	s.playback.append({"t": "retreat", "army": a["id"], "path": [u["shape"][0], best[0]], "cover": best.duplicate()})
	u["shape"] = best
	_stand(a, best)


# ================================================================== land
## Is there an army hostile to pid anywhere in this territory?
func defended(pid: int, tid: String) -> bool:
	return s.armies.any(func(a): return not a["units"].is_empty() and war.hostile(pid, a["owner"]) \
			and mh.footprint(a).any(func(k): return mh.tid[mh.index[k]] == tid))


## What each army standing on foreign or occupied land does to it.
func _territory() -> void:
	var stormed := {}
	for u in _units.duplicate():
		var a: Dictionary = u["a"]
		if u["lost"] or a["units"].is_empty() or not s.armies.has(a):
			continue
		var pid: int = a["owner"]
		var tid: String = a["ter"]
		var h: Variant = ter.holder(tid)
		if a.get("siege", {}).get("tid", tid) != tid:
			a.erase("siege")
		if s.occ.has(tid) and war.passes(pid, h) and war.hostile(pid, s.occ[tid]):
			if not defended(pid, tid):
				s.occ.erase(tid)
				s.occ_since.erase(tid)
			continue
		if not war.hostile(pid, h) or _rift(tid) or s.occ.get(tid, -1) == pid or defended(pid, tid):
			continue
		var walled: bool = war.walls_left(tid) > 0
		var storm: bool = a["order"].get("storm", false)
		if walled and not storm:
			if not a.has("siege"):
				war.act(pid, h, "occupy", tid)
				a["siege"] = {"tid": tid, "progress": 0}
		elif not walled and (_beaten.get(tid, -1) == pid or s.occ.has(tid)):
			war.act(pid, h, "occupy", tid)
			war.conquer(pid, tid)
		elif not stormed.has([pid, tid]):
			stormed[[pid, tid]] = true
			_assault(_units.filter(func(v): return not v["lost"] and s.armies.has(v["a"]) and v["a"]["ter"] == tid \
					and v["a"]["owner"] == pid), pid, tid)
	# an army beaten outside its target keeps no siege there
	for a in s.armies:
		if a.has("siege") and a["siege"]["tid"] != a["ter"]:
			a.erase("siege")


## The garrison's side of an assault: what it fields and every edge it has.
func _garrison_edges(camp: Array, tid: String, known_walls: int = -1) -> Array:
	var out: Array = [["Holding", 1]]
	if s.TT[tid] in COVER:
		out.append(["Forest or hills", 1])
	var walls: int = war.walls_left(tid) if known_walls < 0 else known_walls
	if walls > 0:
		out.append(["Walls", walls])
	if camp.any(func(u): return u["caught"]):
		out.append(["Caught on the march", -1])
	var h: Variant = ter.holder(tid)
	if h is int and war.home_ground(h, tid):
		out.append(["Home ground", 1])
	return out


## Hexes in the territory fight in full, those one behind at half.
func _weigh_assault(camp: Array, tid: String) -> Dictionary:
	var theirs: Array = []
	for i in mh.hexes_of.get(tid, []):
		theirs.append(mh.keys[i])
	var total := 0.0
	var engaged := {}
	for u in camp:
		var a: Dictionary = u["a"]
		var front: Array = u["shape"].filter(func(k): return theirs.has(k))
		var on := _spread(u)
		var n := 0.0
		var count := 0
		for k in u["shape"]:
			if front.has(k):
				n += on[k]
				count += on[k]
			elif _adjacent(k, front):
				n += on[k] * float(war.num("support"))
				count += on[k]
		var power: float = war.strength(a["units"])
		if Terrain.has_spec(a, "Cavalier"):
			power += a["units"].filter(func(x): return Terrain.has_tag(x["t"], "cavalry")).size()
		total += power / a["units"].size() * n
		engaged[a["id"]] = count
	return {"strength": total, "engaged": engaged}


func _assault(camp: Array, pid: int, tid: String) -> void:
	var h: Variant = ter.holder(tid)
	var wa := _weigh_assault(camp, tid)
	war.act(pid, h, "battle", tid)
	var levy: Array = war.garrison(tid, -1, pid)
	var guard: float = war.strength(levy)
	var walled: bool = war.walls_left(tid) > 0
	var had := 0
	for u in camp:
		had += u["a"]["units"].size()
	var ea := _own_edges(camp) + _home_edges(camp)
	var ed := _garrison_edges(camp, tid)
	var con = rules.con
	var chance: float = con.odds(wa["strength"], guard, _total(ea), _total(ed))
	var res: Dictionary = con.roll(chance, ["garrison", tid])
	var share: float = float(war.num("winner_loss")) * (1.0 - res["margin"]) if res["won"] \
			else float(war.num("loser_loss")) + float(war.num("loser_loss_margin")) * res["margin"]
	var losses := {}
	var hexes: Array = []
	var storming: Array = camp.map(_side)
	for u in camp:
		var k: int = roundi(wa["engaged"][u["a"]["id"]] * share)
		losses[u["a"]["id"]] = war.lose(u["a"]["units"], k if res["won"] else maxi(1, k))
		hexes.append_array(u["shape"].filter(func(x): return mh.tid[mh.index[x]] == tid))
	_count_lost(storming, camp)
	var keeper: Variant = h if h != null else -1
	s.playback.append({"t": "battle", "hex": camp[0]["shape"][0], "att": camp[0]["a"]["id"], "def": -1, "tid": tid,
		"odds": chance, "won": res["won"], "losses": losses,
		"sides": {"att": storming, "def": [{"id": -1, "owner": keeper, "name": "", "units": [], "garrison": guard}]},
		"edges": {"att": ea.duplicate(true), "def": ed.duplicate(true)}})
	_battlefield(hexes)
	ter.wear(hexes)
	for u in camp:
		if u["a"]["units"].is_empty():
			s.armies.erase(u["a"])
	var alive: Array = camp.filter(func(u): return not u["a"]["units"].is_empty())
	var lost := 0
	for id in losses:
		lost += int(losses[id])
	if res["won"]:
		war.fought(pid, h)
		war.score_battle(pid, h, levy.size(), levy.size(), lost, walled)
		_victory(pid, h, camp[0]["shape"][0])
		if h is int:
			_defeat(h, pid)
		for u in alive:
			_tally(u["a"])
		if not alive.is_empty():
			war.conquer(pid, tid)
		return
	rules.event("battle_lost", pid, {"against": h})
	s.emit("battle", {"pid": pid, "at": camp[0]["shape"][0], "to": [h] if h is int else [], "text": "%s is thrown back from %s (%d units lost)" % [s.players[pid].civ, Names.territory(s, tid), lost]})
	var iss: Variant = rules.get("iss")
	if iss != null:
		iss.add(s.players[pid], "War Weariness")
	if h is int:
		war.fought(h, pid)
		war.score_battle(h, pid, had, lost, 0)
		rules.event("battle_won", h, {"against": pid, "tid": tid})
	var town := MiniHex._flat(mh.keys[ter.hub_of(tid)])
	for u in alive:
		u["lost"] = true
		u["a"].erase("siege")
		_retreat(u, town)


# ================================================================== after it all
func _close() -> void:
	for u in _units:
		var a: Dictionary = u["a"]
		if not s.armies.has(a):
			continue
		match a["order"].get("kind", ""):
			"raze":
				if not u["lost"]:
					_raze(a)
			"burn":
				if not u["lost"]:
					war.burn(a)
			"claim":
				if not u["lost"]:
					s.claims.append({"army": a["id"], "pid": a["owner"], "tid": a["ter"]})
			"march":
				# a Sapper leaves a road where the march ended
				if Terrain.has_spec(a, "Sapper") and u["at"] > 0 and a["hex"] == u["path"][u["at"]]:
					ter.lay_path([mh.index[u["path"][u["at"] - 1]], mh.index[a["hex"]]])
					ter.roads_changed()
		a["order"] = {}


func _raze(a: Dictionary) -> void:
	var tid: String = a["ter"]
	var id: String = a["order"].get("id", "")
	if not war.may_raze(a, id):
		return
	var owner: Variant = ter.holder(tid)
	if rules.dev.raze(a):
		war.act(a["owner"], owner, "raze", tid)
		war.score(a["owner"], owner, "raze")


func _sight(pid: int) -> PackedByteArray:
	return war.sight(pid)


# ================================================================== the odds shown while planning
## An army attacking `hex` with this frontage, against what its owner sees. Rivals' units count but are unknown.
## {} when nothing there would fight.
func preview(a: Dictionary, hex: Vector2i, cover: Array) -> Dictionary:
	var pid: int = a["owner"]
	var me := _u(a, cover if not cover.is_empty() else [hex])
	me["active"] = true
	var sight := _sight(pid)
	var foes: Array = []
	for b in s.armies:
		if b["units"].is_empty() or b["owner"] == pid or war.shut_out(pid, b["owner"]):
			continue
		var shape: Array = mh.footprint(b)
		var met: bool = _touching(me["shape"], shape) if war.hostile(pid, b["owner"]) else me["shape"].any(func(k): return shape.has(k))
		if met and shape.any(func(k): return sight[mh.index[k]] == 2):
			foes.append(_u(b, shape))
	var att: float
	var def: float
	var ea: Array
	var ed: Array
	if not foes.is_empty():
		att = _weigh([me], foes, true)["strength"]
		def = _weigh(foes, [me], false, true)["strength"]
		ea = _edges([me], foes)
		ed = _edges(foes, [me], [pid, sight])
	else:
		var tid: String = mh.tid[mh.index[hex]]
		var h: Variant = ter.holder(tid)
		if h == null or war.passes(pid, h) or war.shut_out(pid, h) or _rift(tid) or s.occ.get(tid, -1) == pid:
			return {}
		att = _weigh_assault([me], tid)["strength"]
		def = war.strength(war.garrison(tid, -1 if ter.land_seen(pid, sight, tid) else 0, pid))
		ea = _own_edges([me]) + _home_edges([me])
		ed = _garrison_edges([me], tid, _walls_seen(pid, sight, tid))
	var why: Array = ea.duplicate()
	for e in ed:
		why.append([e[0], -e[1]])
	var con = rules.con
	return {"chance": con.odds(att, def, _total(ea), _total(ed)), "why": why, "att": att, "def": def}
