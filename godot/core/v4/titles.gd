## Titles (rulebook v4: Reputation): what the world calls a nation for what it has done. p.titles holds at most two,
## the two earned last; p.deeds keeps the counters. Numbers and texts: TITLES in core.json.
extends RefCounted

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


static func data(title: String) -> Dictionary:
	return Content.table("TITLES")[title]


func has(pid: int, title: String) -> bool:
	return pid >= 0 and pid < s.players.size() and s.players[pid].titles.has(title)


func points(p: PlayerState) -> int:
	var n := 0
	for t in p.titles:
		n += int(data(t).get("points", 0))
	return n


## [how far p is, how far it must be].
func progress(p: PlayerState, title: String) -> Array:
	var d := data(title)
	var need := int(d["need"])
	var have := 0
	match title:
		"Pacifist":
			have = s.turn - int(p.deeds.get("started", 0))
		"Peace Broker":
			have = int(p.deeds.get("ended_wars", 0))
		"Merchant Prince":
			have = int(p.deeds.get("routes_rounds", 0))
		"Militarist":
			have = p.deeds.get("hostile_rounds", []).filter(func(t): return t > s.turn - int(d["window"])).size()
		"Conqueror":
			have = int(p.deeds.get("claimed", 0))
		"Oathbreaker":
			have = 1 if p.deeds.has("broke") and s.turn - int(p.deeds["broke"]) < int(d["window"]) else 0
		"Tyrant":
			have = int(p.deeds.get("burned", 0))
	return [mini(have, need), need]


func effect_text(title: String) -> String:
	if title == "Merchant Prince" and not rules.has_v65_rules():
		return "Routes into you pay +1 Gold"
	return data(title)["text"]


## One entry per title, for the diplomat.
func view(p: PlayerState) -> Array:
	var out: Array = []
	for t in Content.table("TITLES"):
		var at := progress(p, t)
		out.append({"name": t, "text": effect_text(t), "earn": data(t)["earn"], "held": p.titles.has(t),
			"progress": at[0], "need": at[1]})
	return out


func on_event(kind: String, pid: int, info: Dictionary) -> void:
	var p: PlayerState = s.players[pid]
	match kind:
		"hostile":
			_note_hostile(p)
			if info.get("what", "") in ["burn", "raze"]:
				p.deeds["burned"] = int(p.deeds.get("burned", 0)) + 1
			var key: String = rules._war_key(pid, info.get("on"))
			var war: Dictionary = s.wars.get(key, {})
			if war.get("att", -1) == pid and war.get("from", -1) == s.turn:
				p.deeds["started"] = s.turn
		"peace_signed":
			p.deeds["ended_wars"] = int(p.deeds.get("ended_wars", 0)) + 1
		"claimed":
			p.deeds["claimed"] = int(p.deeds.get("claimed", 0)) + 1
		"word_broken":
			p.deeds["broke"] = s.turn


func _note_hostile(p: PlayerState) -> void:
	var at: Array = p.deeds.get("hostile_rounds", []).filter(func(t): return t > s.turn - int(data("Militarist")["window"]))
	if not at.has(s.turn):
		at.append(s.turn)
	p.deeds["hostile_rounds"] = at


## Upkeep: count the round, then see what p is called.
func check(p: PlayerState) -> void:
	if int(p.deeds.get("counted", -1)) != s.turn:
		p.deeds["counted"] = s.turn
		if not rules.wars_of(p.pid).is_empty():
			_note_hostile(p)
		var routes: bool = rules.active_routes(p).size() >= int(data("Merchant Prince")["routes"])
		p.deeds["routes_rounds"] = int(p.deeds.get("routes_rounds", 0)) + 1 if routes else 0
	var order: Array = p.deeds.get("earned", [])
	for t in Content.table("TITLES"):
		var at := progress(p, t)
		if at[0] < at[1]:
			order.erase(t)
		elif not order.has(t):
			order.append(t)
	p.deeds["earned"] = order
	var held: Array = order.slice(maxi(0, order.size() - 2))
	for t in held:
		if not p.titles.has(t):
			s.emit("title", {"pid": p.pid, "text": "%s is now called %s" % [p.civ, t]})
	p.titles = held
