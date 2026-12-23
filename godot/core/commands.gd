## Every player action is a Command: a small Dictionary that the rules validate and apply.
## The UI, the network and replays all go through apply(), so a game is its setup plus its command log.
class_name Commands
extends RefCounted


static func army(m: Match, id: int) -> Dictionary:
	for a in m.state.armies:
		if a["id"] == id:
			return a
	return {}


static func fleet(m: Match, id: int) -> Dictionary:
	for f in m.state.fleets:
		if f["id"] == id:
			return f
	return {}


## Commands a player may send while it is not their turn.
const ANYTIME := ["choice", "export", "priority", "peace", "auto_sell"]


static func apply(m: Match, pid: int, cmd: Dictionary) -> bool:
	var s := m.state
	var rules := m.rules
	if s.over:
		return false
	var p: PlayerState = s.players[pid]
	var t: String = cmd.get("type", "")
	if not ANYTIME.has(t) and m.active().pid != pid:
		return false
	match t:
		"play":
			return rules.order(p, "play", {"card": cmd["card"], "mode": cmd["mode"], "arg": cmd.get("arg"), "region": cmd.get("region", "")})
		"build":
			return rules.order(p, "build", s.regions[cmd["region"]], cmd["what"])
		"move":
			var a := army(m, int(cmd["army"]))
			return not a.is_empty() and a["owner"] == pid and rules.order(p, "move", a, cmd["to"])
		"attack":
			var a2 := army(m, int(cmd["army"]))
			return not a2.is_empty() and a2["owner"] == pid and rules.order(p, "attack", a2, cmd["target"], cmd.get("storm", false), cmd.get("landing", false))
		"raid":
			var a3 := army(m, int(cmd["army"]))
			return not a3.is_empty() and a3["owner"] == pid and rules.order(p, "raid", a3, cmd["target"])
		"sail":
			var f := fleet(m, int(cmd["fleet"]))
			return not f.is_empty() and f["owner"] == pid and rules.order(p, "sail", f, cmd["to"])
		"engage":
			var f2 := fleet(m, int(cmd["fleet"]))
			var tg := fleet(m, int(cmd["target"]))
			return not f2.is_empty() and f2["owner"] == pid and not tg.is_empty() and rules.order(p, "fight", f2, tg)
		"choice":
			if p.pending.is_empty():
				return false
			if m.planning_pid == pid:
				return rules.order(p, "choice", int(cmd["index"]))
			rules.resolve_choice(p, int(cmd["index"]))
			return true
		"bazaar":
			return rules.order(p, "bazaar", String(cmd["card"]))
		"ally":
			return rules.order(p, "ally", int(cmd["target"]))
		"declare":
			return rules.order(p, "declare", int(cmd["target"]))
		"double_time", "formation":
			var a5 := army(m, int(cmd["army"]))
			return not a5.is_empty() and a5["owner"] == pid and rules.order(p, t, a5, cmd.get("form"))
		"summit":
			return rules.order(p, "summit", cmd["stance"])
		"stance":
			return rules.order(p, "stance", String(cmd["key"]), cmd["value"])
		"export":
			rules.econ.set_order(p, cmd["good"], int(cmd["amount"]))
			p.memory["auto_sell"] = false
			return true
		"auto_sell":
			p.memory["auto_sell"] = bool(cmd["on"])
			return true
		"priority":
			p.ledger["order_pref"] = cmd["order"]
			return true
		"peace":
			if not p.memory.has("seek_peace"):
				p.memory["seek_peace"] = {}
			p.memory["seek_peace"][int(cmd["enemy"])] = bool(cmd.get("seek", false))
			if cmd.has("stance"):
				if not p.memory.has("peace_stance"):
					p.memory["peace_stance"] = {}
				p.memory["peace_stance"][int(cmd["enemy"])] = int(cmd["stance"])
			return true
		"court":
			return rules.order(p, "court", s.regions[cmd["region"]])
		"rite":
			return rules.order(p, "rite", s.regions[cmd["region"]])
		"contract":
			return rules.order(p, "contract", s.regions[cmd["region"]])
		"spy":
			return rules.order(p, "spy")
		"renown_cure":
			return rules.order(p, "renown_cure")
		"renown_estate":
			return rules.order(p, "renown_estate", cmd["estate"])
		"callup":
			if p.mob >= 3:
				return false
			rules.callup(p)
			return true
		"fund":
			var amt := int(cmd["amount"])
			if p.gold < 3 * amt or amt <= 0:
				return false
			for w in s.wrow:
				if w[0] == cmd["wonder"]:
					p.gold -= 3 * amt
					rules.econ.fund_wonder(p, w, amt)
					return true
			return false
		"end_turn":
			m.next_turn()
			return true
	return false
