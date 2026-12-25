## Acts out what the last round did, from GameState.playback: everyone marches at once, then the battles, then the
## beaten fall back. Pieces it is moving are "held": Map3D leaves them alone until it lets go. A click ends it early.
extends Node

signal finished

const Sfx := preload("res://ui/sfx.gd")

const MARCH := 0.42          # seconds a hex, within the limits below
const LEAST := 0.9
const MOST := 3.2
const BATTLE := 1.1
const RETREAT := 0.7

var map
var running := false
var _held := {}              # army id -> true
var _go := 0                 # which run this is, so that an interrupted one stops where it waits


func holds(id) -> bool:
	return _held.has(id)


## `was`: the armies as they were last shown (id -> dictionary), for those the round has destroyed.
func play(events: Array, was: Dictionary, ships: Dictionary) -> void:
	stop()
	_go += 1
	var run := _go
	var marches := {}        # army id -> [event, ...] in order
	var fights: Array = []
	var retreats: Array = []
	var rest: Array = []
	var sails: Array = []
	for e in events:
		match e["t"]:
			"march":
				if not marches.has(e["army"]):
					marches[e["army"]] = []
				marches[e["army"]].append(e)
			"sail":
				sails.append(e)
			"battle", "sea_battle":
				fights.append(e)
			"retreat":
				retreats.append(e)
			"occupy", "horror", "burn":
				rest.append(e)
	var armies := {}
	for a in map.state.armies:
		armies[a["id"]] = a
	for id in was:
		if not armies.has(id):
			armies[id] = was[id]
	fights = fights.filter(func(e): return _seen(_place(e)) or _mine(e, armies))
	for id in marches.keys():
		if not armies.has(id) or not _follows(armies[id], marches[id]):
			marches.erase(id)
	retreats = retreats.filter(func(e): return armies.has(e["army"]) and (marches.has(e["army"]) or _follows(armies[e["army"]], [e])))
	var fleets := ships.duplicate()
	for f in map.state.fleets:
		fleets[f["id"]] = f
	sails = sails.filter(func(e): return fleets.has(e["fleet"]) and (map.viewer < 0 or fleets[e["fleet"]]["owner"] == map.viewer or _sea_seen(e["path"][-1])))
	if marches.is_empty() and sails.is_empty() and fights.is_empty() and retreats.is_empty() and rest.is_empty():
		return
	running = true
	if not marches.is_empty(): Sfx.play("march")
	if not sails.is_empty(): Sfx.play("sail")
	for id in marches:
		_held[id] = true
	for e in retreats:
		_held[e["army"]] = true
	for e in sails:
		_held["f%s" % e["fleet"]] = true
	for e in fights:         # the destroyed stay up until their battle has been fought
		for side in ["att", "def"]:
			if e["t"] == "sea_battle":
				_held["f%s" % e[side]] = true
			elif was.has(e[side]):
				_held[e[side]] = true
	var longest := 0.0
	for id in marches:       # at the strength they set out with; the losses show once the battle is fought
		longest = maxf(longest, _walk(was.get(id, armies[id]), marches[id]))
	for e in sails:
		longest = maxf(longest, 1.8)
		map.sail_piece(fleets[e["fleet"]], e["path"], 1.8)
	for e in retreats:       # one that was struck where it stood
		if not marches.has(e["army"]):
			map.put_piece(_at(armies[e["army"]], [e["path"][0]]))
	if longest > 0.0 and not await _wait(longest, run):
		return
	for e in fights:
		if e["t"] == "sea_battle":
			for side in ["att", "def"]:
				if fleets.has(e[side]):
					map.show_fleet(fleets[e[side]])
		_fight(e, fleets if e["t"] == "sea_battle" else armies)
	if not fights.is_empty(): Sfx.play("battle")
	if not fights.is_empty() and not await _wait(BATTLE, run):
		return
	for a in map.state.armies:
		if _held.has(a["id"]):
			map.count_piece(a)
	for e in retreats:
		if e["cover"].is_empty():
			map.drop_piece(e["army"])
		else:
			map.move_piece(_at(armies[e["army"]], e["cover"]), _keys(e["path"]), RETREAT)
	for e in rest:
		_mark(e)
	if not retreats.is_empty() and not await _wait(RETREAT, run):
		return
	stop()


## Let go of every piece; the map puts them where they belong.
func stop() -> void:
	if not running:
		return
	running = false
	_go += 1
	_held.clear()
	map.settle_pieces()
	finished.emit()


func _wait(sec: float, run: int) -> bool:
	await get_tree().create_timer(sec).timeout
	return run == _go and is_inside_tree()


static func _key(v) -> Vector2i:
	return v if v is Vector2i else Vector2i(int(v[0]), int(v[1]))


static func _keys(list: Array) -> Array:
	return list.map(func(v): return _key(v))


func _seen(k: Vector2i) -> bool:
	return k != MiniHex.NO_HEX and map.sight(k) >= 2


## Is this move to be shown: one's own, or one that ends or passes in sight?
func _follows(a: Dictionary, events: Array) -> bool:
	return map.viewer < 0 or a["owner"] == map.viewer or events.any(func(e): return _keys(e["path"]).any(_seen))


func _mine(e: Dictionary, armies: Dictionary) -> bool:
	return e["t"] == "battle" and [e["att"], e["def"]].any(func(id): return armies.has(id) and armies[id]["owner"] == map.viewer)


func _place(e: Dictionary) -> Vector2i:
	if e.has("hex"):
		return _key(e["hex"])
	var c: Vector2 = map._sea_spot(e.get("sea", ""))
	return map.mh.keys[map.mh.index_at(c)] if c != Vector2.INF and map.mh.index_at(c) >= 0 else MiniHex.NO_HEX


func _sea_seen(sea: String) -> bool:
	return _seen(_place({"sea": sea}))


## The army as it stood on these hexes.
static func _at(a: Dictionary, cover: Array) -> Dictionary:
	var b := a.duplicate()
	b["cover"] = _keys(cover)
	b["hex"] = b["cover"][0]
	return b


func _walk(a: Dictionary, events: Array) -> float:
	var way: Array = []
	for e in events:
		for k in _keys(e["path"]):
			if way.is_empty() or way[-1] != k:
				way.append(k)
	var t := clampf(way.size() * MARCH, LEAST, MOST)
	map.put_piece(_at(a, [way[0]]))
	map.move_piece(_at(a, events[-1]["cover"]), way, t)
	return t


func _fight(e: Dictionary, armies: Dictionary) -> void:
	var k := _place(e)
	var i: int = map.mh.index.get(k, -1)
	if i < 0:
		return
	var c: Vector2 = map.mh.centre[i]
	var at := Vector3(c.x, map.height_at(c) + 0.05, c.y)
	map.ping(at, Color("#8c2f23"), 0.6)
	var victor = e["att"] if e["won"] else e["def"]
	var text := "Repelled" if e["t"] == "battle" and not e["won"] else "Victory"
	var col := Color("#1d1912")
	if armies.has(victor):
		var p: PlayerState = map.state.players[armies[victor]["owner"]]
		text = "%s wins" % p.civ
		col = p.color.darkened(0.45)
	map.rise(at + Vector3(0, 0.3, 0), [[FM.icon("s_power"), text]], col)


func _mark(e: Dictionary) -> void:
	var tid: String = e.get("tid", e.get("to", ""))
	if tid == "" or not map.state.T.has(tid):
		return
	var k: Vector2i = map.mh.army_key({"ter": tid})
	if not _seen(k) and map.viewer >= 0:
		return
	var c: Vector2 = map.mh.centre[map.mh.index[k]]
	if e["t"] != "horror": Sfx.play("burn" if e["t"] == "burn" else "siege")
	if e["t"] == "burn":
		map.rise(Vector3(c.x, map.height_at(c) + 0.2, c.y), [[FM.Icons.tex("s_unrest", 96), "Burned"]], Color("#7a1f1f"))
	map.ping(Vector3(c.x, map.height_at(c) + 0.05, c.y), map.state.players[e["by"]].color if e.has("by") else Color("#5b3f86"), 0.9)
