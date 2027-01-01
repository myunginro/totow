## Every player action is a Command: a small Dictionary that the rules validate and apply.
## The UI, the network and replays all go through apply(), so a game is its setup plus its command log.
## A command is {"type": order kind, ...that order's args}; see context/docs/v4_build.md, section 7. A "choice" of
## kind "supply" carries "picks", an array of sink keys (section 14).
class_name Commands
extends RefCounted


## Commands that act at once on the real game as well as on the planner's copy.
const ANYTIME := ["offer", "answer", "choice"]


static func apply(m: Match, pid: int, cmd: Dictionary) -> bool:
	if m.state.over or (not ANYTIME.has(cmd.get("type", "")) and m.active().pid != pid):
		return false
	var args := _whole_numbers(cmd) as Dictionary
	var kind: String = args.get("type", "")
	args.erase("type")
	if kind == "end_turn":
		m.next_turn()
		return true
	# only V6.6 has peoples that are dealt with by name
	if kind == "offer" and not m.rules.has_v66_rules() and not args.get("offer", {}).get("to") is int:
		return false
	if ANYTIME.has(kind):
		return m.act_now(pid, kind, args)
	if kind == "undo":
		return m.undo(pid, int(args.get("index", -1)))
	return m.rules.order(m.state.players[pid], kind, args)


# ------------------------------------------------------------------ shapes
## What each order's args may hold, for orders that come from outside: "S" string, "I" int, "B" bool, "C" a hex,
## [shape] a list, {key: shape} a dictionary; a key ending in "!" must be there; "S|I" either.
const _PEACE := {"p!": "S", "tid": "S", "against": "I", "good": "S"}
const _TERM := {"t!": "S", "good": "S", "n": "I", "rounds": "I", "tid": "S", "region": "S", "id": "I", "peace": [_PEACE],
	"price": "I", "rn": "S"}
const _OFFER := {"from": "I", "to!": "S|I", "give": [_TERM], "get": [_TERM], "threat": "S"}
const _ARG := {"units": ["S"], "tid": "S", "tids": ["S"], "target": "S|I", "heading": "S", "id": "S", "region": "S", "unit": "S",
	"issue": "S", "op": "S", "what": "S", "good": "S", "action": "S", "pid": "I", "army": "I", "over": "B", "call": "B",
	"dest": {"to!": "S", "sea!": "B"}}
const _THEN := {"action": "S", "arg": _ARG}
## what a V6.6 card or Basic Order is aimed at
const _AT := {"tid": "S", "rn": "S", "link": "S", "army": "I", "pid": "I", "good": "S", "unit": "S", "what": "S",
	"tids": ["S"], "rns": ["S"], "links": ["S"], "cards": ["S"], "name": "S"}
const SHAPES := {
	"play": {"card!": "S", "action!": "S", "arg": "ARG"},
	"march": {"army!": "I", "hex!": "C", "cover": ["C"], "storm": "B"},
	"emergency_muster": {},
	"hold": {"army!": "I"}, "entrench": {"army!": "I"}, "burn": {"army!": "I"},
	"raze": {"army!": "I", "id": "S"},
	"priority": {"region": "S"}, "homestead": {"tid": "S"}, "exchange": {"give!": "S", "get!": "S"}, "rename": {"army!": "I", "name!": "S"},
	"sail": {"fleet!": "I", "to!": "S"}, "mission": {"fleet!": "I", "mission!": "S"},
	"embark": {"army!": "I", "fleet!": "I", "to!": "S"},
	"claim": {"army!": "I"},
	"arrears": {"kingdom!": "S"}, "annex": {"kingdom!": "S"},
	"court": {"tid!": "S"}, "restore": {"tid!": "S"},
	"choice": {"index!": "I", "picks": ["S"]},
	"offer": {"offer!": _OFFER}, "answer": {"id!": "I", "yes!": "B"},
	# V6.6 (context/docs/v66_build.md); march, hold, entrench, rename, sail, mission, embark, exchange and choice above
	"card": {"card!": "S", "at": _AT}, "basic": {"card!": "S", "what!": "S", "at": _AT},
	"keep": {"card!": "S"}, "field": {"field!": "S"}, "undo": {"index!": "I"},
	"favour": {"rn!": "S"}, "supply": {"order!": ["S"]}, "project_first": {"id!": "S|I"},
	"reserve": {"army!": "I", "on!": "B"}, "aim": {"on!": "I", "aim!": "S", "at": "S"}, "occupy": {"rn!": "S", "how!": "S"},
	"drop_claim": {"rn!": "S"}, "buy": {"good!": "S", "n!": "I", "price": "I"}, "sell": {"to!": "I"},
	"end_contract": {"id!": "S|I", "now": "B"}, "petition": {"yes!": "B"},
}


## The args of an order from outside, cut to the known keys: {"args", "ignored"}, or {} if anything known is of
## the wrong kind or something needed is missing.
static func shaped(kind: String, args: Variant) -> Dictionary:
	if not SHAPES.has(kind) or not args is Dictionary:
		return {}
	var ignored := [0]
	var out = _fit(_whole_numbers(args), SHAPES[kind], ignored)
	return {} if out == null else {"args": out, "ignored": ignored[0]}


static func _fit(v: Variant, shape: Variant, ignored: Array) -> Variant:
	if shape is Array:
		if not v is Array or v.size() > 100:
			return null
		var list: Array = []
		for x in v:
			var y = _fit(x, shape[0], ignored)
			if y == null:
				return null
			list.append(y)
		return list
	if shape is Dictionary:
		if not v is Dictionary:
			return null
		var out := {}
		var known := {}
		for k in shape:
			var name: String = k.trim_suffix("!")
			known[name] = true
			if not v.has(name):
				if k.ends_with("!"):
					return null
				continue
			var y = _fit(v[name], shape[k], ignored)
			if y == null:
				return null
			out[name] = y
		for k in v:
			if not known.has(k):
				ignored[0] += 1
		return out
	match shape:
		"S":
			return v if v is String else null
		"I":
			return v if v is int else null
		"B":
			return v if v is bool else null
		"S|I":
			return v if v is String or v is int else null
		"I|B":
			return v if v is int or v is bool else null
		"C":
			if v is Vector2i or (v is Array and v.size() == 2 and v[0] is int and v[1] is int):
				return v
			return null
		"ARG":
			var arg = _fit(v, _ARG, [0])
			if arg == null:
				return null
			if v.has("then"):
				var then = _fit(v["then"], _THEN, ignored)
				if then == null:
					return null
				arg["then"] = then
			for k in v:
				if k != "then" and not _ARG.has(k):
					ignored[0] += 1
			return arg
	return null


## JSON turns every number into a float; orders want their ids and counts back as ints.
static func _whole_numbers(v):
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _whole_numbers(v[k])
		return out
	if v is Array:
		return v.map(func(x): return _whole_numbers(x))
	if v is float and v == floor(v):
		return int(v)
	return v
