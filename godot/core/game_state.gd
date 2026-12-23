## The whole game state: map, nations, armies, fleets, market, the Veil. Plain data, changed only by the rules.
class_name GameState
extends RefCounted

signal event(e: Dictionary)

var world_seed: int
var seats: int
var rng := RandomNumberGenerator.new()
var W: int
var H: int
var turn: int = 0
var rounds: int = 18
var regions: Dictionary = {}     # name -> Dictionary
var region_names: Array[String] = []
var seas: Dictionary = {}        # name -> Dictionary
var players: Array[PlayerState] = []
var voyages: Array[Dictionary] = []
var armies: Array = []
var fleets: Array = []
var wars: Dictionary = {}
var truces: Dictionary = {}
var rel: Dictionary = {}         # "a-b" (players) or "pid|minor" -> 1..10
var disp: Dictionary = {}        # "region|pid" -> disposition toward pid
var minors: Array = []
var minor_info: Dictionary = {}
var cs_allied: Dictionary = {}   # "pid|minor" -> round allied
var turb: float = 0.0
var turb_log: Array = []
var price: Dictionary = {}
var clearing: Dictionary = {}
var wdeck: Array = []
var wrow: Array = []
var wprog: Dictionary = {}       # wonder -> {pid: progress}
var award_set: Array = []
var pentagramaticon_taken := false
var epoch: int = 0
var stats: Dictionary = {}
var firsts: Dictionary = {}
var log_lines: Array[String] = []
var over: bool = false
# territories and terrain (v0.10); empty when those rules are off
var T: Dictionary = {}           # territory id "<region>#k" -> {geo, k, h (holding), adj: {tid: true}}
var gsize: Dictionary = {}       # region -> territories it has now (lakes take some away)
var orig_size: Dictionary = {}   # region -> territories it was cut into (for hex-side lookups)
var mhex = null                  # MiniHex grid (static after setup)
var hown: Dictionary = {}
var veil := -1.0                 # v3: the finite Veil Reserve (-1 = not in use)        # mini-hex index -> owner pid (claimed hexes)
var TTYPE: Dictionary = {}       # territory -> territory type (Farmland, Mine, Harbour, ...)
var bazaar: Array = []          # v3: four face-up court cards for sale
var alliances: Dictionary = {}   # v3: "a|b" (a<b) -> {"until": round}
var road: Dictionary = {}        # mini-hex -> wear (roads come with the world)
var rail: Dictionary = {}        # mini-hex -> wear (rails are built)
var hclaim: Dictionary = {}      # v3: mini-hex -> [pid, round] when claimed (same-hex settling)
var summit_call: Dictionary = {} # v3: a Summit called for the end of this round: {"measures": [...], "round": n}
var explored: Dictionary = {}    # pid -> {minihex index: true} (fog of war memory)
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
	for s in world["seas"]:
		var cells: Array[Vector2i] = []
		for c in s["cells"]:
			cells.append(Vector2i(int(c[0]), int(c[1])))
		seas[s["name"]] = {"name": s["name"], "adj": PackedStringArray(s["adj"]),
			"regions": PackedStringArray(s["regions"]), "far": s["far"], "cells": cells}
	minor_info = world.get("minors", {}) if world.get("minors") is Dictionary else {}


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
	event.emit(e)


# relations: players 1..10 (start 5), city-states (start 4)
func rkey(a: int, b) -> String:
	if b is int:
		return "%d-%d" % [min(a, b), max(a, b)]
	return "%d|%s" % [a, b]


func get_rel(a: int, b) -> int:
	return int(rel.get(rkey(a, b), 5))


func set_rel(a: int, b, v: int) -> void:
	rel[rkey(a, b)] = clampi(v, 1, 10)


func dget(rn: String, pid: int) -> float:
	return float(disp.get("%s|%d" % [rn, pid], 0.0))


func dadd(rn: String, pid: int, x: float) -> void:
	var k := "%s|%d" % [rn, pid]
	disp[k] = float(disp.get(k, 0.0)) + x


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
