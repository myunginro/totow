## What one seat may know: the state as plain data with everything secret taken out, and back into a GameState.
## A whitelist. Every script variable of GameState and PlayerState must be named in one of the lists below, or
## t_view fails; a variable in none of them is not sent.
extends RefCounted

const Snapshot := preload("res://core/snapshot.gd")

# ------------------------------------------------------------------ GameState
## Sent as they are.
const PUBLIC := ["world_seed", "seats", "W", "H", "turn", "rounds", "region_names", "wars", "minors", "minor_info", "epoch",
	"firsts", "over", "gsize", "hown", "hclaim", "veil", "TTYPE", "road", "rail", "road_links", "rail_links", "hres",
	"people", "coal", "prebuilt", "occ", "restless", "TT"]
## Sent cut down to what the seat may know (see for_seat). "people" is also named above: it is cut below.
const FILTERED := ["regions", "players", "voyages", "armies", "fleets", "rel", "alliances", "stats", "log_lines", "T",
	"devs", "people", "projects", "sieged_spent", "prebuilt_cold", "wonders", "trade", "treaties", "offers", "payments",
	"grievances", "playback", "explored", "route_offers", "ledger_cache"]
## Never sent.
const SECRET := ["secret_seed", "rng", "next_id", "log_who", "stores", "wprog"]
## Never change after setup: sent once, at the start.
const STATIC := ["mhex", "orig_size", "elev", "blocked", "passes", "rivers", "river_banks", "river_list", "lakes",
	"lake_banks", "seas"]
const MHEX_SKIP := ["om", "flow"]

# ------------------------------------------------------------------ PlayerState
const P_PUBLIC := ["pid", "civ", "is_cpu", "color", "capital", "estates", "renown", "vp", "vp_src", "kept", "relics",
	"wonders", "favour", "patronage", "routes", "networks"]
## One's own only.
const P_OWN := ["focus", "personality", "deck", "hand", "discard", "upgrades", "keep_cards", "policies", "boons",
	"unlocked", "gold", "works", "energy", "stock", "works_penalty", "priority", "harvest", "hunger", "rail_cold",
	"objectives", "estate_log", "peace_rounds", "agents", "dossiers", "pending", "ledger"]
## A fresh Dossier adds these.
const P_DOSSIER := ["hand", "gold", "stock", "works"]
const P_NEVER := ["memory"]

const MASK_UNIT := "Levy"        # what a rival's unit looks like: it can be counted, not told apart
const STATS := ["countdown_from", "winner"]
const STAT_PREFIX := ["honours|", "rebelled|", "burned|", "fled|"]


static func script_vars(o: Object) -> Array:
	return o.get_property_list().filter(func(p): return p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE).map(func(p): return p["name"])


static func _copy(v):
	return v.duplicate(true) if v is Array or v is Dictionary else v


# ------------------------------------------------------------------ statics
static func statics(s: GameState) -> Dictionary:
	var out := {}
	for k in STATIC:
		if k != "mhex":
			out[k] = s.get(k)
	var mh := {}
	for k in script_vars(s.mhex):
		if not k in MHEX_SKIP:
			mh[k] = s.mhex.get(k)
	out["mhex"] = mh
	return out


static func _put(o: Object, k: String, v) -> void:
	var cur = o.get(k)
	if cur is Array and v is Array and cur.is_typed():
		cur = Array([], cur.get_typed_builtin(), cur.get_typed_class_name(), cur.get_typed_script())
		cur.assign(v)
		o.set(k, cur)
	else:
		o.set(k, v)


static func load_statics(s: GameState, st: Dictionary) -> void:
	for k in STATIC:
		if k != "mhex":
			_put(s, k, st[k])
	var mh := MiniHex.new()
	for k in st["mhex"]:
		_put(mh, k, st["mhex"][k])
	s.mhex = mh


# ------------------------------------------------------------------ sight
## The seat's fog over s, without touching its memory. `memory` (grid keys ever seen) grows.
static func sight(s: GameState, pid: int, memory: Dictionary) -> PackedByteArray:
	var kept := s.explored
	var mem: Dictionary = kept.get(pid, {}).duplicate()
	mem.merge(memory)
	s.explored = {pid: mem}
	var fog: PackedByteArray = s.mhex.fog(s, pid)
	memory.merge(s.explored[pid])
	s.explored = kept
	return fog


## Is this place in sight? A territory, a region, a sea, or a mini-hex (grid key).
static func in_sight(s: GameState, fog: PackedByteArray, at) -> bool:
	var mh: MiniHex = s.mhex
	if at is Vector2i:
		return mh.index.has(at) and fog[mh.index[at]] == 2
	if not at is String:
		return false
	if s.T.has(at):
		return mh.hexes_of.get(at, []).any(func(i): return fog[i] == 2)
	if s.regions.has(at):
		return s.regions[at]["terr"].keys().any(func(t): return in_sight(s, fog, t))
	return mh.sea_of.get(at, []).any(func(i): return fog[i] == 2)


static func _team(s: GameState, pid: int) -> Dictionary:
	var team := {pid: true}
	for t in s.treaties:
		if t["kind"] == "Defensive Alliance" and (t["a"] == pid or t["b"] == pid):
			team[t["a"]] = true
			team[t["b"]] = true
	return team


static func fresh_dossiers(s: GameState, pid: int) -> Dictionary:
	var out := {}
	var d: Dictionary = s.players[pid].dossiers
	for q in d:
		if int(d[q]) >= s.turn - 1 and q != pid:
			out[q] = true
	return out


# ------------------------------------------------------------------ the view
## The view of seat pid. `rules` belongs to s; `memory` is what this seat has ever seen; `log_lines` and `log_who`
## are the game's (a planning copy keeps none).
static func for_seat(s: GameState, pid: int, rules: Rules, memory: Dictionary, log_lines: Array, log_who: Array) -> Dictionary:
	var fog := sight(s, pid, memory)
	var team := _team(s, pid)
	var dossier := fresh_dossiers(s, pid)
	var me: PlayerState = s.players[pid]
	var seen := {}
	for tid in s.T:
		var o: int = rules.owner_of(tid)
		if team.has(o) or in_sight(s, fog, tid):
			seen[tid] = true
	var seen_regions := {}
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if team.has(r["owner"]) or r["terr"].keys().any(func(t): return seen.has(t)):
			seen_regions[n] = true
	var out := {}
	for k in PUBLIC:
		if not k in FILTERED:
			out[k] = _copy(s.get(k))

	var regions := {}
	for n in s.regions:
		var r: Dictionary = s.regions[n].duplicate(true)
		r["want_order"] = []
		r["drawn"] = 0
		if not seen_regions.has(n):
			r["offer"] = []
		regions[n] = r
	out["regions"] = regions
	var T := {}
	for tid in s.T:
		var t: Dictionary = s.T[tid].duplicate(true)
		if t.has("circle"):
			if not t["circle"]["found"]:
				t.erase("circle")
			else:
				var favour := {}
				for q in t["circle"]["favour"]:
					if q == pid or int(t["circle"]["favour"][q]) >= int(Content.table("V4").get("allied_at", 3)):
						favour[q] = t["circle"]["favour"][q]
				t["circle"]["favour"] = favour
		T[tid] = t
	out["T"] = T

	var people := {}
	for tid in s.people:
		if seen.has(tid):
			people[tid] = s.people[tid]
	out["people"] = people
	var devs := {}
	var cold := {}
	var spent := {}
	for tid in seen:
		if s.devs.has(tid):
			devs[tid] = s.devs[tid].duplicate(true)
		if s.prebuilt_cold.has(tid):
			cold[tid] = s.prebuilt_cold[tid]
		if s.sieged_spent.has(tid):
			spent[tid] = s.sieged_spent[tid].duplicate(true)
	out["devs"] = devs
	out["prebuilt_cold"] = cold
	out["sieged_spent"] = spent
	out["projects"] = s.projects.filter(func(x): return x["pid"] == pid or seen.has(x["tid"]) or (x["tid"] == "" and seen_regions.has(x["region"]))).map(_copy)
	var wonders := {}
	for tid in s.wonders:
		if s.wonders[tid]["found"]:
			wonders[tid] = s.wonders[tid].duplicate(true)
	out["wonders"] = wonders

	out["armies"] = _armies(s, pid, fog, team, seen)
	var fleets: Array = []
	for f in s.fleets:
		if f["owner"] == pid:
			fleets.append(f.duplicate(true))
		elif team.has(f["owner"]) or in_sight(s, fog, f.get("sea", "")):
			var g: Dictionary = f.duplicate(true)
			g["order"] = {}
			if not team.has(f["owner"]):
				g.erase("boost")
				if f["owner"] >= 0 and not rules.at_war(pid, f["owner"]):
					g["mission"] = "patrol"
				var ship := _mask_ship()
				g["ships"] = f["ships"].map(func(_x): return {"t": ship, "hp": 10.0})
			fleets.append(g)
	out["fleets"] = fleets
	out["voyages"] = s.voyages.filter(func(v): return v.get("pid", -1) == pid).map(_copy)

	out["trade"] = s.trade.filter(func(r):
		if r["owner"] == pid or r.get("captor", -1) == pid or team.has(rules.owner_of(r["to"])) or team.has(rules.owner_of(r["from"])):
			return true
		return r["path"].any(func(c): return in_sight(s, fog, Vector2i(int(c[0]), int(c[1]))))).map(_copy)

	var treaties: Array = []
	for t in s.treaties:
		if t["public"] or t["a"] == pid or t["b"] == pid or dossier.has(t["a"]) or dossier.has(t["b"]):
			treaties.append(t.duplicate(true))
		elif t["kind"] in ["Embargo", "Embargoed"] and int(t["data"].get("against", -1)) == pid:
			# a secret embargo on us shows only as ships turned away: who will not deal with us, and nothing else
			for q in ([t["a"], t["b"]] if t["kind"] == "Embargo" else [t["a"]]):
				treaties.append({"id": -1, "kind": "Embargoed", "a": q, "b": q, "from": t["from"], "until": t["until"],
					"public": false, "surety": {}, "data": {"against": pid}})
	out["treaties"] = treaties
	var offers: Array = []
	for o in s.offers:
		if o["from"] == pid or o["to"] == pid:
			offers.append(o.duplicate(true))
		elif dossier.has(o["from"]) and o["round"] == s.turn:      # a Dossier: to whom they wrote, not what
			offers.append({"id": -1, "from": o["from"], "to": o["to"], "round": o["round"], "state": "seen",
				"give": {}, "get": {}, "treaty": {}, "surety": {}})
	out["offers"] = offers
	out["payments"] = s.payments.filter(func(x): return x["from"] == pid or x["to"] == pid).map(_copy)
	var grievances := {}
	for key in s.grievances:
		var ab: PackedStringArray = key.split("|")
		if int(ab[0]) == pid or int(ab[1]) == pid:
			grievances[key] = s.grievances[key].duplicate(true)
	out["grievances"] = grievances
	var rel := {}
	for key in s.rel:
		var ab: PackedStringArray = key.split("|" if "|" in key else "-")
		if int(ab[0]) == pid or (not "|" in key and int(ab[1]) == pid):
			rel[key] = s.rel[key]
	out["rel"] = rel
	var alliances := {}
	for key in s.alliances:
		if str(pid) in key.split("|"):
			alliances[key] = _copy(s.alliances[key])
	out["alliances"] = alliances
	var stats := {}
	for key in s.stats:
		if key in STATS or STAT_PREFIX.any(func(x): return key.begins_with(x)) or key == "ops|%d" % pid \
				or (key.begins_with("incited|") and int(s.stats[key]) == pid):
			stats[key] = s.stats[key]
	out["stats"] = stats
	out["playback"] = _playback(s, pid, fog, out["armies"], fleets)
	var mem := {}
	mem[pid] = memory.duplicate()
	out["explored"] = mem

	# worked out by the host, who has what these need
	var routes := {}
	if rules.trade != null:
		for r in s.owned(pid):
			if me.hand.has("R:" + String(r["name"])):
				routes[r["name"]] = rules.trade.destinations(me, r)
	out["route_offers"] = routes
	var ledgers := {}
	for q in dossier:
		ledgers[q] = rules.ledger(s.players[q])
	out["ledger_cache"] = ledgers

	var players: Array = []
	for p in s.players:
		players.append(_player(s, p, pid, dossier))
	var lines: Array = []
	for i in log_lines.size():
		var who = log_who[i] if i < log_who.size() else null
		if who == null or pid in (who["to"] if who is Dictionary else who):
			lines.append(log_lines[i])
	return {"state": out, "players": players, "log": lines}


static func _mask_ship() -> String:
	var names: Array = Content.table("UNITS4").keys().filter(func(n): return Content.table("UNITS4")[n].get("sea", false))
	names.sort()
	return names[0] if not names.is_empty() else MASK_UNIT


## Own armies whole; an ally's without its orders; a rival's, if in sight, as so many unknown units on its hexes.
static func _armies(s: GameState, pid: int, fog: PackedByteArray, team: Dictionary, seen: Dictionary) -> Array:
	var out: Array = []
	for a in s.armies:
		var o: int = a["owner"]
		if o == pid:
			out.append(a.duplicate(true))
			continue
		if not team.has(o) and not seen.has(a.get("ter", "")) and not s.mhex.footprint(a).any(func(k): return in_sight(s, fog, k)):
			continue
		var b: Dictionary
		if team.has(o):
			b = a.duplicate(true)
		else:
			b = {}
			for k in ["id", "owner", "reg", "ter", "hex", "cover", "formation", "dug", "siege"]:
				if a.has(k):
					b[k] = _copy(a[k])
			b["units"] = a["units"].map(func(_u): return {"t": MASK_UNIT, "hp": 10.0})
			b["general"] = {}
		b["order"] = {}
		out.append(b)
	return out


## Only what the seat could have watched: its own forces, and others on the hexes it sees.
static func _playback(s: GameState, pid: int, fog: PackedByteArray, armies: Array, fleets: Array) -> Array:
	var own := {}
	var there := {}
	var ships := {}
	for a in armies:
		there[a["id"]] = true
		if a["owner"] == pid:
			own[a["id"]] = true
	for f in fleets:
		ships[f["id"]] = f["owner"]
	var see := func(k) -> bool: return in_sight(s, fog, k)
	var out: Array = []
	for e in s.playback:
		var x: Dictionary = e.duplicate(true)
		match x["t"]:
			"march", "retreat":
				if not own.has(x["army"]):
					x["path"] = x["path"].filter(see)
					x["cover"] = x.get("cover", []).filter(see)
					if not there.has(x["army"]) or x["path"].is_empty():
						continue
					if x["cover"].is_empty():
						x["cover"] = [x["path"][-1]]
			"battle":
				if not (own.has(x["att"]) or own.has(x["def"]) or see.call(x["hex"])):
					continue
			"sail":
				if ships.get(x["fleet"], -9) != pid:
					x["path"] = x["path"].filter(see)
					if not ships.has(x["fleet"]) or x["path"].is_empty():
						continue
			"sea_battle":
				if not see.call(x["sea"]):
					continue
			"burn":
				if not (own.has(x["army"]) or see.call(x["tid"])):
					continue
			"horror":
				if x.has("army") and not (own.has(x["army"]) or see.call(x["hex"])):
					continue
		out.append(x)
	return out


static func _player(s: GameState, p: PlayerState, pid: int, dossier: Dictionary) -> Dictionary:
	var out := {}
	for k in P_PUBLIC:
		out[k] = _copy(p.get(k))
	if p.pid == pid:
		for k in P_OWN:
			out[k] = _copy(p.get(k))
		out["deck"].sort()          # what is in the deck, not the order
		return out
	# laws lie on the table; the Watch is hidden
	var laws := p.policies.duplicate(true)
	laws.erase("Watch")
	out["policies"] = laws
	if dossier.has(p.pid):
		for k in P_DOSSIER:
			out[k] = _copy(p.get(k))
	# that we host agents, and how many, but not whose: the count is put on the first other nation
	var first := 0 if pid != 0 else 1
	if p.pid == first:
		var n := 0
		for q in s.players:
			if q.pid != pid:
				n += int(q.agents.get(pid, 0))
		if n > 0:
			out["agents"] = {pid: n}
	return out


# ------------------------------------------------------------------ back into a GameState
## A GameState from a view. Given `into`, it is updated in place: the screens keep their references to the
## state, its players and its armies and fleets.
static func to_state(view: Dictionary, st: Dictionary, into: GameState = null) -> GameState:
	var fresh := into == null
	var s := GameState.new() if fresh else into
	if fresh:
		load_statics(s, st)
	var data: Dictionary = view["state"]
	for k in data:
		if k in ["armies", "fleets"] and not fresh:
			var old := {}
			for a in s.get(k):
				old[a["id"]] = a
			var list: Array = []
			for a in data[k]:
				var d: Dictionary = old.get(a["id"], {})
				d.clear()
				d.merge(a.duplicate(true))
				list.append(d)
			s.set(k, list)
		else:
			_put(s, k, _copy(data[k]))
	for i in view["players"].size():
		var src: Dictionary = view["players"][i]
		if fresh:
			s.players.append(PlayerState.new(i, src["civ"], src.get("focus", "")))
		var p: PlayerState = s.players[i]
		var blank := PlayerState.new(i, src["civ"], "")
		for k in P_PUBLIC + P_OWN:
			_put(p, k, _copy(src[k] if src.has(k) else blank.get(k)))
	s.log_lines.assign(view["log"])
	return s
