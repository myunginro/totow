## Deep copies of the game state, for CPU lookahead and for save files.
class_name Snapshot
extends RefCounted

const STATE_PROPS := ["world_seed", "secret_seed", "seats", "W", "H", "turn", "rounds", "region_names", "voyages", "armies", "fleets", "wars",
	"rel", "minors", "minor_info", "epoch", "stats", "firsts", "over", "regions", "T", "TTYPE", "gsize", "settled",
	"veil", "road", "rail", "road_links", "rail_links", "TT", "stores", "explored",
	"devs", "people", "projects", "sieged_spent", "prebuilt", "prebuilt_cold", "occ", "restless", "wonders", "trade", "treaties", "offers", "payments", "grievances", "claims", "occ_since", "next_id", "playback", "route_offers", "ledger_cache", "v66"]
# never changes after setup: shared, not copied
const STATIC_PROPS := ["mhex", "orig_size", "elev", "blocked", "passes", "rivers", "river_banks", "river_list", "lakes", "lake_banks", "land_out", "cities"]


static func _deep(v):
	if v is Array or v is Dictionary:
		return v.duplicate(true)
	return v


static func clone_state(s: GameState) -> GameState:
	var c := GameState.new()
	for prop in STATE_PROPS:
		c.set(prop, _deep(s.get(prop)))
	c.seas = s.seas.duplicate(true)    # a sea's list of shores changes with its holdings, also on a planner's copy
	for prop in STATIC_PROPS:
		c.set(prop, s.get(prop))
	c.rng.seed = s.rng.seed
	c.rng.state = s.rng.state
	for p in s.players:
		c.players.append(clone_player(p))
	return c


static func clone_player(p: PlayerState) -> PlayerState:
	var c := PlayerState.new(p.pid, p.civ, p.focus)
	for prop in p.get_property_list():
		if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var n: String = prop["name"]
			if n == "memory":
				c.memory = p.memory
			else:
				c.set(n, _deep(p.get(n)))
	return c


static func clone_rules(rules: Rules) -> Rules:
	var r := Rules.new(clone_state(rules.s))
	r.cpu_decider = rules.cpu_decider
	r.q = rules.q.duplicate(true)
	r.use_edition()
	return r
