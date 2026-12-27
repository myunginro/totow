## A table for players who type: reads in/<seat>_<n>.txt, answers in out/<seat>_<n>.txt. args: seed, seats, how many people.
extends SceneTree
const Meter := preload("/private/tmp/claude-501/s/017947861862/scratchpad/play_llm/meter.gd")
const D := "/private/tmp/claude-501/s/017947861862/scratchpad/play_llm/"
var Names
var Snap
var m
var real
var ctx := {}          # pid -> {"rules", "cmds", "stale", "menu"}
var ended := {}
var f: FileAccess
var people := 4
var news := {}         # pid -> log line count at the start of last round

func _initialize() -> void:
	load("res://core/content.gd").load_all()
	Names = load("res://ui/names.gd"); Snap = load("res://core/snapshot.gd")
	var a := OS.get_cmdline_user_args()
	people = int(a[2])
	f = FileAccess.open(D + "log/table_%s.jsonl" % a[0], FileAccess.WRITE)
	var kinds := []
	for i in int(a[1]): kinds.append({"kind": "human" if i < people else "cpu", "difficulty": "normal"})
	m = load("res://core/match.gd").from_setup({"seats": int(a[1]), "seed": int(a[0]), "rounds": 14, "world": {"size": "standard"}, "difficulty": "normal", "seat_kinds": kinds})
	real = m.rules
	Names.use(m.state)
	m.state.event.connect(func(e): Meter.line(f, {"t": "event", "e": e}))
	_rows(); _round()
	for p in people: news[p] = 0
	print("table open")

func _rows() -> void:
	for p in m.state.players: Meter.line(f, {"t": "round", "r": Meter.row(m, p)})

func _round() -> void:
	ctx.clear(); ended.clear()
	m.start_round()
	for p in m.state.players: Meter.line(f, {"t": "hand", "round": m.state.turn, "pid": p.pid, "hand": p.hand.duplicate(), "energy": p.energy, "works": p.works, "gold": p.gold, "stock": p.stock.duplicate()})
	for i in people:
		if m.state.owned(i).is_empty(): ended[i] = []

func _process(_d: float) -> bool:
	var dir := DirAccess.open(D + "in")
	for n in dir.get_files():
		if not n.ends_with(".txt"): continue
		var text := FileAccess.get_file_as_string(D + "in/" + n).strip_edges()
		dir.remove(n)
		var pid := int(n.split("_")[0])
		var t0 := Time.get_ticks_msec()
		var ans: String = _answer(pid, text)
		Meter.line(f, {"t": "cmd", "round": real.s.turn, "pid": pid, "cmd": text, "ms": Time.get_ticks_msec() - t0, "answer": ans if ans.length() < 400 else ans.left(120)})
		var o := FileAccess.open(D + "out/" + n + ".tmp", FileAccess.WRITE); o.store_string(ans); o.close()
		DirAccess.rename_absolute(D + "out/" + n + ".tmp", D + "out/" + n)
	OS.delay_msec(40)
	return false

func _use(pid: int) -> void:
	if not ctx.has(pid): ctx[pid] = {"rules": null, "cmds": [], "stale": true, "menu": []}
	var c: Dictionary = ctx[pid]
	if c["stale"]:
		if c["rules"] != null: c["rules"].dispose()
		c["rules"] = Snap.clone_rules(real); c["rules"].planning = true
		c["stale"] = false
		for x in c["cmds"]: c["rules"].order(c["rules"].s.players[pid], x[0], x[1].duplicate(true))
	m._real_rules = real; m.planning_pid = pid; m.rules = c["rules"]; m.state = c["rules"].s

func _leave() -> void:
	m.planning_pid = -1; m.rules = real; m.state = real.s

## An order; "" if done, else the reason.
func _do(pid: int, kind: String, args: Dictionary) -> String:
	args = Commands._whole_numbers(args)
	if not Commands.SHAPES.has(kind): return "no such order"
	if kind in Commands.ANYTIME:
		var before: int = real.s.players[pid].pending.size()
		if not m.act_now(pid, kind, args):
			return m.rules.dip.check(args["offer"].merged({"from": pid}, true)) if kind == "offer" else "refused by the rules (no reason given)"
		if kind == "choice" and real.s.players[pid].pending.size() == before: ctx[pid]["cmds"].append([kind, args])
		for k in ctx:
			if k != pid: ctx[k]["stale"] = true
		return ""
	if not m.rules.order(m.rules.s.players[pid], kind, args): return "refused by the rules (no reason given)"
	ctx[pid]["cmds"].append([kind, args])
	return ""

func _t(tid: String) -> String: return "%s [%s]" % [Names.territory(m.state, tid), tid.replace(" ", "_")]
func _who(o) -> String: return "nobody" if (o is int and o < 0) or o == null else (m.state.players[o].civ if o is int else Names.kingdom(o))
func _bag(d: Dictionary) -> String:
	var out := []
	for k in d:
		if d[k] != 0: out.append("%s %s" % [d[k], k])
	return ", ".join(out) if not out.is_empty() else "nothing"
func _knows(pid: int, tid: String) -> bool:
	var e: Dictionary = m.state.explored.get(pid, {})
	return m.state.mhex.hexes_of.get(tid, []).any(func(i): return e.has(m.state.mhex.keys[i]))

func _answer(pid: int, text: String) -> String:
	if pid >= people or real.s.over and not text in ["state", "score", "log"]: return "GAME OVER\n" + _final()
	if text.begins_with("force"):
		for i in people:
			if not ended.has(i): _use(i); ended[i] = m.rules.plan_log.duplicate(true); _leave()
		return _maybe_resolve()
	if ended.has(pid) and not real.s.over: return "WAITING: your turn has ended; others are still planning. Use wait."
	_use(pid)
	var out: String = _verb(pid, text)
	if m.planning_pid >= 0: _leave()
	return out

func _verb(pid: int, text: String) -> String:
	var w := text.split(" ", false)
	for i in range(1, w.size()):
		if "#" in w[i] and w[0] != "offer": w[i] = w[i].replace("_", " ")
	var r = m.rules; var s = m.state; var p = s.players[pid]
	if w.is_empty(): return "?"
	match w[0]:
		"state": return _state(pid)
		"hand": return _hand(pid)
		"land": return _land(pid)
		"expand": return _targets(pid)
		"armies": return _armies(pid)
		"rivals": return _rivals(pid)
		"ledger":
			var L: Dictionary = r.ledger(p); var o := []
			for k in L: o.append("%s: %s" % [k, JSON.stringify(L[k])])
			return "\n".join(o)
		"score": return "Your points %s\n%s\ntarget %s, last round %d" % [JSON.stringify(r.score.breakdown(p)), "\n".join(s.players.map(func(x): return "%s %d" % [x.civ, r.score.total(x)])), str(r.q["targets"][str(s.players.size())]), s.rounds] + ("\n" + _final() if s.over else "")
		"estates":
			var o := []
			for x in r.est.view(p) if r.est.has_method("view") else []: o.append(JSON.stringify(Meter.plain(x)))
			return "\n".join(o)
		"log":
			return _news(pid, news[pid] if w.size() < 2 else maxi(0, real.s.log_lines.size() - int(w[1])))
		"do":
			var i := int(w[1]) if w.size() > 1 else -1
			var menu: Array = ctx[pid]["menu"]
			if i < 0 or i >= menu.size(): return "No option %d. Type hand first; numbers change after each play." % i
			var x: Dictionary = menu[i]
			var before := _purse(p)
			var why := _do(pid, "play", {"card": x["card"], "action": x["action"], "arg": x["arg"]})
			if why != "": return "NOT DONE: " + (x["why"] if x.get("why", "") != "" else why)
			return "DONE. Before: %s. Now: %s\n%s" % [before, _purse(p), "A choice waits: type choices." if not p.pending.is_empty() else ""]
		"raise":       # raise <tid> <unit...>
			var tid := w[1]; var arg := {"units": [" ".join(w.slice(2))], "tid": tid}
			if not s.T.has(tid): return "no such territory"
			var card: String = "R:" + s.T[tid]["h"]
			var c: Dictionary = r.check_play(p, card, "muster", arg)
			if c["why"] != "": return "NOT DONE: " + c["why"]
			var b := _purse(p); var why := _do(pid, "play", {"card": card, "action": "muster", "arg": arg})
			return "NOT DONE: " + why if why != "" else "DONE. Before: %s. Now: %s" % [b, _purse(p)]
		"aim":         # aim <region from tid> <target tid>: expand
			if w.size() < 3 or not s.T.has(w[1]): return "aim <a territory of yours in the region whose card you play> <target territory id>"
			var card: String = "R:" + s.T[w[1]]["h"]
			var c: Dictionary = r.check_play(p, card, "expand", {"target": w[2]})
			if c["why"] != "": return "NOT DONE: " + c["why"]
			var b := _purse(p); var why := _do(pid, "play", {"card": card, "action": "expand", "arg": {"target": w[2]}})
			return "NOT DONE: " + why if why != "" else "DONE. Settlers will set out. Before: %s. Now: %s" % [b, _purse(p)]
		"develop":     # develop <tid> <development name>
			if w.size() < 3 or not s.T.has(w[1]): return "develop <tid> <development>"
			var card: String = "R:" + s.T[w[1]]["h"]; var arg := {"id": " ".join(w.slice(2)), "tid": w[1]}
			var c: Dictionary = r.check_play(p, card, "develop", arg)
			if c["why"] != "": return "NOT DONE: " + c["why"]
			var b := _purse(p); var why := _do(pid, "play", {"card": card, "action": "develop", "arg": arg})
			return "NOT DONE: " + why if why != "" else "DONE%s. Before: %s. Now: %s" % [" as a project (Works still owed)" if c["project"] else "", b, _purse(p)]
		"build":       # build fort|rail|road|wilds tid [type]
			if w.size() < 3: return "build fort|rail|road|wilds <tid> [type for wilds]"
			var into := " ".join(w.slice(3))
			var why: String = r.why_no_build(p, w[1], w[2], into)
			if why != "": return "NOT DONE: " + why
			why = _do(pid, "build", {"what": w[1], "tid": w[2], "into": into})
			return "NOT DONE: " + why if why != "" else "DONE. Now: " + _purse(p)
		"march":       # march <army> <tid> [storm]
			var a: Dictionary = r.war.army(int(w[1])) if w.size() > 2 else {}
			if a.is_empty() or a["owner"] != pid: return "march <your army id> <territory id> [storm]"
			var field: Dictionary = r.ter.march_field(a)
			var best = null
			for i in s.mhex.hexes_of.get(w[2], []):
				var k: Vector2i = s.mhex.keys[i]
				if field["range"].has(k) and (best == null or field["cost"][k] < field["cost"][best]): best = k
			if best == null: return "NOT DONE: out of reach this round (or the way is shut). armies lists what is in reach."
			var why := _do(pid, "march", {"army": a["id"], "hex": [best.x, best.y], "storm": w.size() > 3 and w[3] == "storm"})
			if why != "": return "NOT DONE: " + why
			var od: Dictionary = r.war.odds(a, best, a["order"]["cover"])
			var o: int = r.owner_of(w[2])
			return "DONE: will march to %s.%s%s" % [_t(w[2]), " Fight expected: " + JSON.stringify(Meter.plain(od)).left(500) if not od.is_empty() else "", " This is %s's land: a HOSTILE ACT, cost %s" % [_who(o), JSON.stringify(Meter.plain(r.dip.attack_cost(pid, o)))] if o >= 0 and o != pid else ""]
		"order":       # order <army id> hold|entrench|claim|burn|raze
			if w.size() < 3: return "order <army id> hold|entrench|claim|burn|raze"
			var a: Dictionary = r.war.army(int(w[1]))
			if w[2] == "claim" and not a.is_empty():
				var no: String = r.war.claim_check(p, a)
				if no != "": return "NOT DONE: " + no
			var why := _do(pid, w[2], {"army": int(w[1])})
			return "DONE" if why == "" else "NOT DONE: " + why
		"priority":
			var why := _do(pid, "priority", {"region": s.T[w[1]]["h"] if w.size() > 1 and s.T.has(w[1]) else ""})
			return "DONE" if why == "" else "NOT DONE: " + why
		"choices": return _choices(pid)
		"choose":      # choose <index | -1> [picks]
			if p.pending.is_empty(): return "nothing to choose"
			var picks := w.slice(2)
			var a := {"index": int(w[1])}
			if p.pending[0]["kind"] == "supply": a = {"index": 0, "picks": Array(" ".join(picks).split(",", false)).map(func(x): return x.strip_edges())}
			var why := _do(pid, "choice", a)
			return ("DONE. Now: " + _purse(p) + ("\n" + _choices(pid) if not p.pending.is_empty() else "")) if why == "" else "NOT DONE: " + why
		"offer":
			text = _ids(text)      # offer <pid> {"give":[...],"get":[...],"threat":""}
			var j = JSON.parse_string(text.substr(text.find("{"))) if text.contains("{") else null
			if not j is Dictionary: return "offer <seat> {\"give\":[terms],\"get\":[terms],\"threat\":\"\"}"
			var of: Dictionary = {"from": pid, "to": int(w[1]), "give": j.get("give", []), "get": j.get("get", []), "threat": j.get("threat", "")}
			var fit: Dictionary = Commands.shaped("offer", {"offer": of})
			if fit.is_empty(): return "NOT DONE: badly formed terms"
			var why := _do(pid, "offer", fit["args"])
			if why != "": return "NOT DONE: " + why
			var last: Dictionary = real.s.offers.back() if not real.s.offers.is_empty() else {}
			return "SENT. " + JSON.stringify(Meter.plain(last))
		"answer":
			var why := _do(pid, "answer", {"id": int(w[1]), "yes": w.size() > 2 and w[2] == "yes"})
			return "DONE" if why == "" else "NOT DONE: " + why
		"undo":        # everything this round except deals and choices
			ctx[pid]["cmds"] = []; ctx[pid]["stale"] = true; _use(pid)
			return "Orders of this round taken back. " + _purse(m.state.players[pid])
		"diary":
			Meter.line(f, {"t": "diary", "round": s.turn, "pid": pid, "text": text.substr(6)})
			return "noted"
		"end":
			ended[pid] = r.plan_log.duplicate(true)
			var idle := {"energy": p.energy, "works": p.works, "hand": p.hand.duplicate()}
			Meter.line(f, {"t": "end", "round": s.turn, "pid": pid, "left": idle})
			_leave()
			return "TURN ENDED (left over: %d Energy, %d Works). Type wait.\n" % [idle["energy"], int(idle["works"])] + _maybe_resolve()
	return "Unknown command: " + w[0]

func _maybe_resolve() -> String:
	if ended.size() < people: return ""
	_leave()
	for i in people: news[i] = real.s.log_lines.size()
	var plans := {}
	for p in real.s.players:
		plans[p.pid] = [] if real.s.owned(p.pid).is_empty() else (m.cpu_plan(p.pid) if p.is_cpu else ended[p.pid])
		Meter.line(f, {"t": "plan", "round": real.s.turn, "pid": p.pid, "orders": plans[p.pid]})
	for k in ctx:
		if ctx[k]["rules"] != null: ctx[k]["rules"].dispose()
	m.resolve(plans)
	_rows()
	if real.s.over: ctx.clear(); ended.clear(); Meter.line(f, {"t": "over", "final": _final()})
	else: _round()
	return "Round resolved."

func _final() -> String: return "Final: " + ", ".join(real.s.players.map(func(x): return "%s %d" % [x.civ, real.score.total(x)]))
func _purse(p) -> String: return "Energy %d, Works %d, Gold %d, %s" % [p.energy, int(p.works), int(p.gold), ", ".join(p.stock.keys().map(func(k): return "%s %d" % [k, int(p.stock[k])]))]

func _news(pid: int, from: int) -> String:
	var s = real.s; var out := []
	for i in range(from, s.log_lines.size()):
		var who = s.log_who[i]
		if who == null or (who is Array and who.has(pid)) or (who is Dictionary and who["to"].has(pid)): out.append(Names.prose(s.log_lines[i]))
	return "\n".join(out.slice(-60)) if not out.is_empty() else "(nothing)"

func _state(pid: int) -> String:
	var s = m.state; var r = m.rules; var p = s.players[pid]
	var L: Dictionary = r.ledger(p)
	var o := ["=== Round %d of %d (or 2 rounds after someone reaches %s points). You: %s, seat %d, plan: %s" % [s.turn, s.rounds, str(r.q["targets"][str(s.players.size())]), p.civ, pid, p.focus],
		"You have: %s. Reputation %d/10" % [_purse(p), p.reputation],
		"Expected change at Upkeep: " + ", ".join(L.keys().filter(func(k): return L[k].has("sure")).map(func(k): return "%s %+d" % [k, int(L[k]["sure"])])),
		"Points: " + ", ".join(s.players.map(func(x): return "%s (seat %d) %d" % [x.civ, x.pid, r.score.total(x)])),
		"Last round's news:\n" + _news(pid, news[pid])]
	for of in s.offers:
		if of["to"] == pid and of["state"] == "open": o.append("OFFER %d from %s: gives %s, asks %s%s" % [of["id"], _who(of["from"]), JSON.stringify(Meter.plain(of["give"])), JSON.stringify(Meter.plain(of["get"])), " OR WAR" if of.get("threat", "") == "war" else ""])
	if not p.pending.is_empty(): o.append(_choices(pid))
	for x in r.ppl.projects(p): o.append("Project under way: %s in %s, %d Works left" % [x["what"], x["tid"], x["left"]])
	return "\n".join(o)

func _choices(pid: int) -> String:
	var p = m.state.players[pid]
	if p.pending.is_empty(): return "no choice waiting"
	var c: Dictionary = p.pending[0]; var o := ["CHOICE WAITING (%s) %s: choose <number>, or choose -1 to decline%s" % [c["kind"], JSON.stringify(Meter.plain(c["ctx"])).left(200), "; for supply: choose 0 key,key,... of what to run" if c["kind"] == "supply" else ""]]
	for i in c["options"].size():
		var x = c["options"][i]; var extra := ""
		if x is Dictionary and x.has("card"): extra = " :: " + str(Content.table("CARDS4").get(str(x["card"]).trim_prefix("C:"), {}).get("text", ""))
		o.append("  %d: %s%s" % [i, JSON.stringify(Meter.plain(x)), extra])
	return "\n".join(o)

func _hand(pid: int) -> String:
	var r = m.rules; var p = m.state.players[pid]
	var menu := []; var o := ["Your hand (%s):" % _purse(p)]; var seen := {}
	for card in p.hand:
		if seen.has(card): continue
		seen[card] = true
		var d: Dictionary = Describe.card(r, p, card)
		o.append("# %s%s: %s" % [d["name"], " x%d" % p.hand.count(card) if p.hand.count(card) > 1 else "", d["text"]])
		var shut := {}
		for x in r.plays_for(p, card):
			if x["action"] == "expand": continue
			if not x["ok"] :
				shut[x["why"]] = shut.get(x["why"], []) + ["%s %s" % [x["action"], x["arg"].get("id", ", ".join(x["arg"].get("units", [])))]]
				continue
			var say := ""
			if x["action"] == "develop" or x["arg"].has("id"): say = " :: " + str(Content.table("DEVELOPMENTS").get(x["arg"]["id"], {}).get("text", ""))
			o.append("   [%d] %s %s  costs %s%s%s" % [menu.size(), x["action"], JSON.stringify(Meter.plain(x["arg"])) if not x["arg"].is_empty() else "", "%d Energy, %s" % [x["cost"], _bag(x["price"])], " (as a project)" if x["project"] else "", say])
			menu.append(x)
		if card.begins_with("R:"):
			var c: Dictionary = r.check_play(p, card, "expand", {"target": ""})
			o.append("   expand: " + ("%d Energy, %s; type expand to see where, then aim" % [c["cost"], _bag(c["price"])] if c["why"] == "" else "not now: " + c["why"]))
		for why in shut: o.append("   not now (%s): %s" % [why, ", ".join(shut[why]).left(160)])
	ctx[pid]["menu"] = menu
	return "\n".join(o)

func _land(pid: int) -> String:
	var r = m.rules; var s = m.state; var o := []
	for reg in s.owned(pid):
		var card: String = "R:" + reg["name"]
		var where: String = "in hand" if s.players[pid].hand.has(card) else "in deck/discard"
		o.append("## Region %s (card %s), morale %s, develops on offer: %s" % [Names.place(reg["name"]), where, reg.get("morale", "?"), ", ".join(reg.get("offer", []))])
		for tid in r.territories_of(pid):
			if s.T[tid]["h"] != reg["name"]: continue
			o.append("   %s %s, makes %s, people %d/%d, developments %s, free slot %s%s" % [_t(tid), s.TT.get(tid, ""), _bag(r.dev.territory_output(tid)), r.ppl.count(tid), r.ppl.capacity(tid), JSON.stringify(r.dev.built(tid).map(func(d): return d["id"])), r.dev.free_slot(tid), " RESTLESS" if s.restless.has(tid) else ""])
	return "\n".join(o)

func _targets(pid: int) -> String:
	var r = m.rules; var s = m.state; var p = s.players[pid]; var o := []
	for reg in s.owned(pid):
		var from: String = r.territories_of(pid).filter(func(t): return s.T[t]["h"] == reg["name"])[0]
		o.append("From %s (card %s; use tid %s):" % [Names.place(reg["name"]), "in hand" if p.hand.has("R:" + reg["name"]) else "NOT in hand", from.replace(" ", "_")])
		for t in r.settle.targets(p, reg):
			var rg: Array = r.settle.range_of(p, reg, t)
			var all: int = s.mhex.hexes_of[t].size()
			o.append("   %s %s, makes %s; you hold %d of its %d hexes (need %d to own); would claim %d-%d hexes" % [_t(t), s.TT.get(t, ""), _bag(r.dev.base_out(t)), r.settle._held(t, pid), all, all / 2 + 1, rg[0], rg[1]])
	return "\n".join(o) + "\nThen: aim <from tid> <target tid>"

func _armies(pid: int) -> String:
	var r = m.rules; var s = m.state; var o := []
	for a in r.war.armies_of(pid):
		var field: Dictionary = r.ter.march_field(a); var reach := {}
		for k in field["range"]: reach[s.mhex.tid[s.mhex.index[k]]] = true
		o.append("Army %d in %s: %s, general %s, order %s, claim here: %s\n   in reach: %s" % [a["id"], _t(a["ter"]), ", ".join(a["units"].map(func(u): return u["t"])), str(a.get("general", {}).get("name", "none") if a.get("general") is Dictionary else "none"), a["order"].get("kind", "none"), r.war.claim_check(s.players[pid], a) if r.war.claim_check(s.players[pid], a) != "" else "POSSIBLE",
			"; ".join(reach.keys().map(func(t): return "%s (%s)" % [_t(t), _who(r.ter.holder(t))]))])
	var look: PackedByteArray = r.war.sight(pid)
	for a in s.armies:
		if a["owner"] != pid and not a["units"].is_empty() and r.ter.army_seen(pid, look, a): o.append("Seen: army of %s, %d units, in %s" % [_who(a["owner"]), a["units"].size(), _t(a["ter"])])
	return "\n".join(o)

func _rivals(pid: int) -> String:
	var r = m.rules; var s = m.state; var o := []
	for q in s.players:
		if q.pid == pid: continue
		var known: Array = r.territories_of(q.pid).filter(func(t): return _knows(pid, t))
		o.append("Seat %d %s: %d points, reputation %d, %s, war score you/they %d/%d, bordering you: %s, attack cost %s, cause: %s. Known land: %s" % [q.pid, q.civ, r.score.total(q), q.reputation, "HOSTILE" if r.at_war(pid, q.pid) else "at peace", r.dip.war_score(pid, q.pid), r.dip.war_score(q.pid, pid), r.dip.borders(pid, q.pid), JSON.stringify(Meter.plain(r.dip.attack_cost(pid, q.pid))), r.dip.cause(pid, q.pid), ", ".join(known.map(_t))])
	for t in s.treaties:
		if t["a"] == pid or t["b"] == pid: o.append("Treaty: %s with %s until round %s" % [t["kind"], _who(t["b"] if t["a"] == pid else t["a"]), t["until"]])
	o.append("Offer terms: {\"t\":\"goods\",\"good\":\"gold|Grain|Materiel|Luxuries|Fuel\",\"n\":2,\"rounds\":1} {\"t\":\"nap\",\"rounds\":4} {\"t\":\"border\",\"rounds\":6} {\"t\":\"land\",\"tid\":\"..\"} {\"t\":\"forgive\"} {\"t\":\"end_war\",\"peace\":[{\"p\":\"claim\",\"tid\":\"..\"}|{\"p\":\"reparations\"}|{\"p\":\"honours\"}]} (peace terms go in the list of the side that grants them)")
	return "\n".join(o)

func _ids(x: String) -> String:
	for tid in m.state.T: x = x.replace(tid.replace(" ", "_"), tid)
	return x
