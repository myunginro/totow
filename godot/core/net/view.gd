## What one seat may know: the state as plain data with everything secret taken out, and back into a GameState.
## A whitelist. Every script variable of GameState and PlayerState must be named in one of the lists below, or
## t_view fails; a variable in none of them is not sent.
extends RefCounted

const Snapshot := preload("res://core/snapshot.gd")

# ------------------------------------------------------------------ GameState
## Sent as they are.
const PUBLIC := ["world_seed", "seats", "W", "H", "turn", "rounds", "region_names", "wars", "minors", "minor_info", "epoch",
	"firsts", "over", "gsize", "veil", "TTYPE", "road", "rail", "road_links", "rail_links",
	"people", "prebuilt", "occ", "occ_since", "restless", "TT"]
## Sent cut down to what the seat may know (see for_seat). "people" is also named above: it is cut below.
const FILTERED := ["regions", "players", "voyages", "armies", "fleets", "rel", "stats", "log_lines", "T",
	"devs", "people", "projects", "sieged_spent", "prebuilt_cold", "wonders", "trade", "treaties", "offers", "payments",
	"grievances", "claims", "playback", "explored", "route_offers", "ledger_cache", "v66"]
## Never sent.
const SECRET := ["secret_seed", "rng", "next_id", "log_who", "stores", "wprog", "settled"]
## Never change after setup: sent once, at the start.
const STATIC := ["mhex", "orig_size", "elev", "blocked", "passes", "rivers", "river_banks", "river_list", "lakes",
	"lake_banks", "seas", "land_out", "cities"]
const MHEX_SKIP := ["om", "flow"]

# ------------------------------------------------------------------ PlayerState
const P_PUBLIC := ["pid", "civ", "is_cpu", "color", "capital", "estates", "reputation", "vp", "vp_src", "kept", "relics",
	"wonders", "favour", "patronage", "routes", "networks", "titles", "deeds", "legacy"]
## One's own only.
const P_OWN := ["focus", "personality", "deck", "hand", "discard", "completed_orders", "upgrades", "keep_cards", "policies", "boons",
	"unlocked", "gold", "works", "energy", "energy_spent", "energy_next", "stored", "drawn", "cards_played", "held", "stock", "works_penalty", "priority", "homestead", "exchanged", "harvest", "hunger", "rail_cold",
	"objectives", "estate_log", "peace_rounds", "dossiers", "pending", "ledger", "industry", "surveys", "freight_history", "legacy_progress"]
## A fresh Dossier adds these.
const P_DOSSIER := ["hand", "gold", "stock", "works"]
const P_NEVER := ["memory"]

const MASK_UNIT := "Levy"        # what a rival's unit looks like: it can be counted, not told apart
const STATS := ["countdown_from", "winner", "winners"]
const STAT_PREFIX := ["honours|", "rebelled|", "burned|", "fled|", "battle|"]
const DEALT := "dealt|"           # goods passed in a deal: known to the two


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


## Whose sight pid shares: its own, and that of nations with a border open to it.
static func _team(s: GameState, pid: int, rules: Rules) -> Dictionary:
	var team := {pid: true}
	for q in s.players.size():
		if q != pid and rules.dip.sees(pid, q):
			team[q] = true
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
	var team := _team(s, pid, rules)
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

	out["treaties"] = s.treaties.map(_copy)
	out["offers"] = s.offers.filter(func(o): return o["from"] == pid or o["to"] == pid).map(_copy)
	out["claims"] = s.claims.filter(func(x): return x["pid"] == pid).map(_copy)
	out["payments"] = s.payments.filter(func(x): return x["from"] == pid or x["to"] == pid).map(_copy)
	var grievances := {}
	for key in s.grievances:
		var ab: PackedStringArray = key.split("|")
		# a manufactured grievance is not known to its target before it counts
		if int(ab[0]) == pid or (int(ab[1]) == pid and int(s.grievances[key]["round"]) <= s.turn):
			grievances[key] = s.grievances[key].duplicate(true)
	out["grievances"] = grievances
	var rel := {}
	for key in s.rel:
		var ab: PackedStringArray = key.split("|" if "|" in key else "-")
		if int(ab[0]) == pid or (not "|" in key and int(ab[1]) == pid):
			rel[key] = s.rel[key]
	out["rel"] = rel
	var stats := {}
	for key in s.stats:
		if key in STATS or STAT_PREFIX.any(func(x): return key.begins_with(x)) or key == "ops|%d" % pid \
				or key == "hated_deal|%d" % pid or (key.begins_with(DEALT) and str(pid) in key.split("|").slice(1, 3)):
			stats[key] = s.stats[key]
	if me.hand.has("C:Old Surveyors’ Almanac"):
		stats["almanac_lead"] = s.wonders.values().any(func(w): return not w["found"])
	out["stats"] = stats
	out["v66"] = _v66(s, pid, rules, seen_regions) if rules.has_v66_rules() and not s.v66.is_empty() else {}
	out["playback"] = _playback(s, pid, fog, out["armies"], fleets)
	var mem := {}
	mem[pid] = memory.duplicate()
	out["explored"] = mem

	# worked out by the host, who has what these need
	var routes := {}
	if rules.trade != null and not rules.has_v66_rules():
		for r in s.owned(pid):
			if me.hand.has("R:" + String(r["name"])) or me.hand.has("C:Freight Charter"):
				routes[r["name"]] = rules.trade.destinations(me, r)
	out["route_offers"] = routes
	var ledgers := {}
	for q in ([] if rules.has_v66_rules() else dossier.keys()):
		ledgers[q] = rules.ledger(s.players[q])
	out["ledger_cache"] = ledgers

	var players: Array = []
	for p in s.players:
		players.append(_player(s, p, pid, dossier))
	var lines: Array = []
	var readers: Array = []          # all, or this seat alone: who else got a private line is not said
	var before: Array = [0]          # how many of the first n lines were sent
	for i in log_lines.size():
		var who = log_who[i] if i < log_who.size() else null
		if who == null or pid in (who["to"] if who is Dictionary else who):
			lines.append(log_lines[i])
			readers.append(null if who == null else [pid])
		before.append(lines.size())
	if rules.has_v66_rules():
		_count_log(out["v66"], pid, before)
	return {"state": out, "players": players, "log": lines, "log_who": readers}


## A nation's mark of where the last round's report lies is a count of the host's lines: make it a count of its own.
static func _count_log(v: Dictionary, pid: int, before: Array) -> void:
	var nations: Array = v.get("nations", [])
	if pid < nations.size() and nations[pid].get("marks", {}).has("look_log"):
		var marks: Dictionary = nations[pid]["marks"]
		marks["look_log"] = marks["look_log"].map(func(n): return before[mini(int(n), before.size() - 1)])


# ------------------------------------------------------------------ V6.6 (design §14)
## The keys of s.v66 a view holds, each cut below to what the seat may know (context/docs/v66_build.md).
const V66_KEYS := ["regions", "sites", "links", "nations", "projects", "contracts", "buy", "free", "aims", "occupy",
	"trust", "kept", "transit", "causes", "agents", "claimed", "depend"]
## Does pid know region rn from inside: its own, one of its Protectorates', one an Agent works in, or one whose owner
## shares its map?
static func _inside(s: GameState, pid: int, rules: Rules, rn: String) -> bool:
	var r: Dictionary = s.regions.get(rn, {})
	var owner: int = r.get("owner", -1)
	if owner == pid or int(s.v66.get("agents", {}).get("%d|%s" % [pid, rn], -1)) >= s.turn:
		return true
	if owner < 0:
		return int(s.v66.get("free", {}).get(r.get("npc", ""), {}).get("prot", -1)) == pid
	if rules.dip.sees(pid, owner):
		return true
	var pol = rules.v66.pol
	return pol != null and pol.has_method("shares_map") and pol.shares_map(pid, owner)


## s.v66 cut to what pid may know. Every key stays, with an empty value, so the screens read a view like the real
## state. Standing, wars, aims, trust, independents and buy orders are public.
static func _v66(s: GameState, pid: int, rules: Rules, seen_regions: Dictionary) -> Dictionary:
	var v: Dictionary = {}
	for key: String in V66_KEYS:             # anything else is the host's own (the opening's notes, caches)
		if s.v66.has(key):
			v[key] = _copy(s.v66[key])
	var inside := {}
	for rn: String in s.regions:
		if _inside(s, pid, rules, rn):
			inside[rn] = true
	for rn: String in v.get("regions", {}):
		if inside.has(rn):
			continue
		var r: Dictionary = v["regions"][rn]
		_blank(r, ["why", "short", "net", "left", "idle", "mods", "fair", "hungry", "mut"])
		if not seen_regions.has(rn):
			# remembered ground: the Prize is a named place known since the opening
			_blank(r, ["stage", "since", "people", "claims", "cut", "built"])
			if r.has("mood"):
				r["mood"] = 2
	for tid: String in v.get("sites", {}):
		var rn: String = s.T.get(tid, {}).get("h", "")
		if inside.has(rn):
			continue
		var site: Dictionary = v["sites"][tid]
		_blank(site, ["mods"])
		if not seen_regions.has(rn):
			_blank(site, ["builds"])
			continue
		for b: Dictionary in site.get("builds", []):
			_blank(b, ["why", "ran"])
	for key: String in v.get("links", {}):
		var l: Dictionary = v["links"][key]
		if not inside.has(l.get("a", "")) and not inside.has(l.get("b", "")):
			_blank(l, ["used", "goods", "way", "foreign"])
	var nations: Array = v.get("nations", [])
	for q in nations.size():
		if q == pid:
			continue
		var n: Dictionary = nations[q]
		_blank(n, ["orders", "keep", "field", "stance", "petition", "ignored", "marks", "legacy_private", "loans",
			"supply", "favoured", "report", "leads", "programs"])
		# a guarantee is a promise between nations; the rest of a nation's mods is its own business
		var guard: Variant = n.get("mods", {}).get("guard")
		n["mods"] = {} if guard == null else {"guard": guard}
	# a building site shows where one can see; what is being built does not
	var projects: Array = []
	for x: Dictionary in v.get("projects", []):
		var rn: String = x.get("rn", "")
		if x.get("pid", -1) == pid or inside.has(rn):
			projects.append(x)
		elif seen_regions.has(rn):
			_blank(x, ["card", "what", "arg"])
			projects.append(x)
	v["projects"] = projects
	v["contracts"] = v.get("contracts", []).filter(func(c): return c.get("from", -1) == pid or c.get("to", -1) == pid)
	for key: String in ["transit", "causes", "depend"]:
		var d: Dictionary = v.get(key, {})
		for k: String in d.keys():
			if not str(pid) in k.split("|").slice(0, 2):
				d.erase(k)
	var agents: Dictionary = v.get("agents", {})
	for k: String in agents.keys():
		if not k.begins_with("%d|" % pid):
			agents.erase(k)
	return v


## Empty each of these keys of d, keeping its kind of value.
static func _blank(d: Dictionary, keys: Array) -> void:
	for k: String in keys:
		if d.has(k):
			match typeof(d[k]):
				TYPE_STRING:
					d[k] = ""
				TYPE_DICTIONARY:
					d[k] = {}
				TYPE_ARRAY:
					d[k] = []
				TYPE_BOOL:
					d[k] = false
				TYPE_FLOAT:
					d[k] = 0.0
				_:
					d[k] = 0


static func _mask_ship() -> String:
	var names: Array = Content.table("UNITS4").keys().filter(func(n): return Content.table("UNITS4")[n].get("sea", false))
	names.sort()
	return names[0] if not names.is_empty() else MASK_UNIT


## Own armies whole; another's, if in sight, as so many unknown units on its hexes.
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
				# by owner too: a destroyed army is no longer among one's own
				if not (own.has(x["att"]) or own.has(x["def"]) or fought_in(x, pid) or see.call(x["hex"])):
					continue
				x = battle_seen(x, pid)
			"sail":
				if ships.get(x["fleet"], -9) != pid:
					x["path"] = x["path"].filter(see)
					if not ships.has(x["fleet"]) or x["path"].is_empty():
						continue
			"sea_battle":
				if not (fought_in(x, pid) or see.call(x["sea"])):
					continue
				x = battle_seen(x, pid)
			"burn":
				if not (own.has(x["army"]) or see.call(x["tid"])):
					continue
			"horror":
				if x.has("army") and not (own.has(x["army"]) or see.call(x["hex"])):
					continue
		out.append(x)
	return out


## Did one of pid's armies or fleets take part in this battle?
static func fought_in(event: Dictionary, pid: int) -> bool:
	var sides: Dictionary = event.get("sides", {})
	return (sides.get("att", []) + sides.get("def", [])).any(func(x): return _is_seat(x["owner"], pid))


static func _is_seat(owner: Variant, pid: int) -> bool:
	return not owner is String and int(owner) == pid


## A battle as pid may know it (also for the screens in local play): of a rival's army only how many units it had
## and lost, and no edges but those of pid's own side. A copy; doing it twice changes nothing.
static func battle_seen(event: Dictionary, pid: int) -> Dictionary:
	var out: Dictionary = event.duplicate(true)
	for side in ["att", "def"]:
		var mine := false
		for x: Dictionary in out.get("sides", {}).get(side, []):
			if _is_seat(x["owner"], pid):
				mine = true
				continue
			x["name"] = ""
			if x.has("units"):
				x["units"] = []
				x["lost_units"] = []
		if not mine and out.has("edges"):
			out["edges"][side] = []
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
	# laws lie on the table
	out["policies"] = p.policies.duplicate(true)
	if dossier.has(p.pid):
		for k in P_DOSSIER:
			out[k] = _copy(p.get(k))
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
	s.log_who = view.get("log_who", [])
	return s
