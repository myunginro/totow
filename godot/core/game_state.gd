## The whole game state: map, nations, armies, fleets, market, the Veil. Plain data, changed only by the rules.
class_name GameState
extends RefCounted

signal event(e: Dictionary)

var world_seed: int              # the map and one's own forecasts
var secret_seed: int             # every roll a player must not foresee; online only the host has it
var seats: int
var rng := RandomNumberGenerator.new()
var W: int
var H: int
var turn: int = 0
var rounds: int = 0      # the last round; set up from V4, shortened by the race
var regions: Dictionary = {}     # name -> Dictionary
var region_names: Array[String] = []
var seas: Dictionary = {}        # name -> Dictionary
var players: Array[PlayerState] = []
var voyages: Array[Dictionary] = []
var armies: Array = []
var fleets: Array = []
var wars: Dictionary = {}        # Hostile pairs, "a|b" (b may be an old kingdom's name) -> {"a", "b", "from", "last", "att", "battles", "score", "why"}
var rel: Dictionary = {}         # "a-b" (players) or "pid|minor" -> 1..10
var minors: Array = []
var minor_info: Dictionary = {}
var epoch: int = 0
var stats: Dictionary = {}
var firsts: Dictionary = {}
var log_lines: Array[String] = []
var log_who: Array = []          # who may read each log line: null all, [pids], or {"to": [pids], "at": place}
var over: bool = false
# territories and terrain
var T: Dictionary = {}           # territory id "<region>#k" -> {geo, k, h (holding), adj: {tid: true}}
var gsize: Dictionary = {}       # region -> territories it has now (lakes take some away)
var orig_size: Dictionary = {}   # region -> territories it was cut into (for hex-side lookups)
var mhex = null                  # MiniHex grid (static after setup)
var settled: Dictionary = {}     # tid -> [pid, round]: who last took it as free land
var veil := -1.0                 # the finite Veil Reserve (-1 = not in use)
var TTYPE: Dictionary = {}       # territory -> its special place: "", "Harbour", "Market", ..., "Capital"
var land_out: Dictionary = {}    # territory -> {good: n} the land gives; rolled in setup, never changed
var cities: Dictionary = {}      # city-state seat territory -> the city's name; static after setup
var road: Dictionary = {}        # mini-hex -> wear (roads come with the world)
var rail: Dictionary = {}        # mini-hex -> wear (rails are built)
var stores: Dictionary = {}      # read by the map
var wprog: Dictionary = {}       # read by the map
var road_links: Dictionary = {}  # Vector2i(hex, hex) -> true: which road hexes join (for drawing)
var rail_links: Dictionary = {}
# rulebook v4 (context/docs/v4_build.md, section 3)
var devs: Dictionary = {}        # territory -> [{"id", "by", "from", "ruin", "cold"}] in build order
var people: Dictionary = {}      # territory -> people living there
var projects: Array = []         # {"id", "pid", "kind", "tid", "region", "what", "into", "cost", "left"}, oldest first
var sieged_spent: Dictionary = {}    # besieged territory -> {key: n} of its own output spent this round
var prebuilt: Dictionary = {}    # territory -> development id that came with the land
var prebuilt_cold: Dictionary = {}  # territory -> true: what came with the land has no running cost met
var occ: Dictionary = {}         # territory -> pid of the occupier
var restless: Dictionary = {}    # territory -> true
var wonders: Dictionary = {}     # territory -> {"name", "found", "restored"}
var trade: Array = []            # trade routes
var treaties: Array = []        # {"id", "kind", "a", "b", "from", "until", "data"}
var offers: Array = []
var payments: Array = []         # held payments: {"from", "to", "what", "left", "why"}
var grievances: Dictionary = {}  # "holder|against" -> {"why", "round": the first round it counts, "until": the last}
var claims: Array = []           # {"army", "pid", "tid"}: claim orders of this round
var occ_since: Dictionary = {}   # territory -> round its occupation began
var next_id: int = 1
var v66: Dictionary = {}         # everything V6.6 adds (context/docs/v66_build.md); {} in other editions
var playback: Array = []         # what the last resolve did, for the map to act out
var route_offers: Dictionary = {}    # region -> destinations, filled only in an online client's view
var ledger_cache: Dictionary = {}    # pid -> ledger, filled only in an online client's view (Dossiers)
var explored: Dictionary = {}    # pid -> {minihex grid key: true} (fog of war memory)
var TT: Dictionary = {}          # territory -> terrain
var elev: Dictionary = {}
var blocked: Dictionary = {}     # "a|b" edges armies cannot cross (mountains without a pass)
var passes: Dictionary = {}
var rivers: Dictionary = {}      # "a|b" edges that are a river
var river_banks: Dictionary = {}
var river_list: Array = []
var lakes: Array = []            # [[tid, ...], ...] territories turned to water
var lake_banks: Dictionary = {}

const NATION_COLORS := [Color("#c0392b"), Color("#2f6db5"), Color("#d4a017"), Color("#3f8f3f"),
	Color("#8e44ad"), Color("#16a0a0"), Color("#e67e22"), Color("#d35d9b")]


func load_world(world: Dictionary) -> void:
	world_seed = int(world["seed"])
	secret_seed = world_seed
	seats = int(world["seats"])
	W = int(world["W"])
	H = int(world["H"])
	rng.seed = world_seed
	for r in world["regions"]:
		var d: Dictionary = {
			"name": r["name"], "cell": Vector2i(int(r["cell"][0]), int(r["cell"][1])), "kind": r["kind"],
			"feat": r["feat"], "prov": r["prov"], "npc": r["npc"] if r["npc"] != null else "",
			"seat": r["seat"], "far": r["far"], "island": r["island"], "ruins": r["ruins"],
			"adj": PackedStringArray(r["adj"]), "seas": PackedStringArray(r["seas"]),
			"owner": -1, "level": 1, "imps": [], "enh": [], "rtype": "", "tag": "", "good": "", "rail": false,
			"content": true, "unrest": false, "unrest_t": 0, "restless": false, "conq": -1, "prev": -1, "cut_off": false,
			"garrison": [], "dormant": {}, "want_order": [], "lean": null, "circle": {}, "landmark": "", "druid_ward": false,
		}
		regions[d["name"]] = d
	region_names.assign(regions.keys())
	region_names.sort()
	_assign_titles()
	for s in world["seas"]:
		var cells: Array[Vector2i] = []
		for c in s["cells"]:
			cells.append(Vector2i(int(c[0]), int(c[1])))
		seas[s["name"]] = {"name": s["name"], "adj": PackedStringArray(s["adj"]),
			"regions": PackedStringArray(s["regions"]), "far": s["far"], "cells": cells}
	minor_info = world.get("minors", {}) if world.get("minors") is Dictionary else {}


## Every region gets a display title (ids stay as they are). Own generator: the game's rng is not touched.
func _assign_titles() -> void:
	var f := FileAccess.open("res://data/region_names.json", FileAccess.READ)
	if f == null:
		return
	var pool: Array = JSON.parse_string(f.get_as_text())
	var r := RandomNumberGenerator.new()
	r.seed = hash([world_seed, "titles"])
	for i in mini(region_names.size(), pool.size()):
		var j := r.randi_range(i, pool.size() - 1)
		var t = pool[j]
		pool[j] = pool[i]
		regions[region_names[i]]["title"] = t


func owned(pid: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in region_names:
		if regions[n]["owner"] == pid:
			out.append(regions[n])
	return out


func owned_names(pid: int) -> Array[String]:
	var out: Array[String] = []
	for n in region_names:
		if regions[n]["owner"] == pid:
			out.append(n)
	return out


func stat(key: String, k: float = 1.0) -> void:
	stats[key] = stats.get(key, 0.0) + k


func first(key: String) -> void:
	if not firsts.has(key):
		firsts[key] = turn


func emit(kind: String, data: Dictionary = {}) -> void:
	var e := data.duplicate()
	e["kind"] = kind
	e["turn"] = turn
	if e.has("text"):
		log_lines.append("R%d: %s" % [turn, e["text"]])
		log_who.append(_readers(e))
	event.emit(e)


## Who may read an event's log line. "private": its pid only; "to": these nations; "at" (a territory, hex or
## sea): also whoever has it in sight, which the online host works out after the round.
func _readers(e: Dictionary):
	if not (e.get("private", false) or e.has("to") or e.has("at")):
		return null
	var to: Array = e.get("to", []).duplicate()
	if int(e.get("pid", -1)) >= 0 and not to.has(e["pid"]):
		to.append(e["pid"])
	return {"to": to, "at": e["at"]} if e.has("at") else to


# relations: players 1..10 (start 5), city-states (start 4)
func rkey(a: int, b) -> String:
	if b is int:
		return "%d-%d" % [min(a, b), max(a, b)]
	return "%d|%s" % [a, b]


func get_rel(a: int, b) -> int:
	return int(rel.get(rkey(a, b), 5))


func set_rel(a: int, b, v: int) -> void:
	rel[rkey(a, b)] = clampi(v, 1, 10)


func pick(a: Array):
	return a[rng.randi_range(0, a.size() - 1)]


func sample(a: Array, k: int) -> Array:
	var pool := a.duplicate()
	var out: Array = []
	for i in min(k, pool.size()):
		var j := rng.randi_range(0, pool.size() - 1)
		out.append(pool[j])
		pool.remove_at(j)
	return out


func shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
