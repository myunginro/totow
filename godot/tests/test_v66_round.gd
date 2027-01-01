## V6.6 from end to end: four people, eight rounds of scripted orders through Commands.apply, no computer players.
## Cards, Basic Orders, a kept card, a contract that delivers, a claim, a finished project, an aim and marches, and a
## Dispatch of each sort; nothing in store ever below nothing, a winner (or a shared one) at the end; then the log is
## played again on a fresh match and the whole state compared.
extends SceneTree

const Commands := preload("res://core/commands.gd")
const Snapshot := preload("res://core/snapshot.gd")
const SETUP := {"edition": GameEdition.V66, "seats": 4, "seed": 5000, "rounds": 8, "world": {"size": 0.5},
	"seat_kinds": [{"kind": "human"}, {"kind": "human"}, {"kind": "human"}, {"kind": "human"}]}
## Put on top of each seat's draw pile before the first hand, the same in both games, so that a claim and a project
## come up whatever the shuffle says.
const DEALT := [["C:Settlement Charter", "C:Charcoal Process"], ["C:Settlement Charter", "C:Port Works"],
	["C:Press a Claim", "C:Raise a Plant"], ["C:Settlement Charter", "C:Garden Towns"]]
const STORE := {"Grain": 8.0, "Materiel": 8.0, "Fuel": 8.0, "Luxuries": 6.0, "Machines": 8.0, "Arms": 6.0}

class Catcher extends Logger:
	var list: Array = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			error_type: int, _traces: Array) -> void:
		if error_type != ERROR_TYPE_WARNING:
			list.append("%s:%d %s %s" % [file, line, code, rationale])


var errors := Catcher.new()
var fails := 0
var m: Match
var log_: Array = []
var negative: Array = []
var done := {}                    # what has happened at least once -> how often
var refused := {}                 # kind -> a command the rules turned down though the script had checked it
var holders := {}                 # region -> owner when the game began
var spots := {}                   # army id -> where it stood when first ordered


func _initialize() -> void:
	OS.add_logger(errors)
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print(("ok   " if ok else "FAIL ") + what)


func _count(what: String) -> void:
	done[what] = int(done.get(what, 0)) + 1


func _fresh() -> Match:
	var out := Match.from_setup(SETUP)
	for p: PlayerState in out.state.players:
		p.deck.append_array(DEALT[p.pid])
		p.gold += 20.0
		for good: String in STORE:
			p.stock[good] = float(p.stock.get(good, 0.0)) + STORE[good]
	out.start_round()
	out.begin_plan(out.humans_waiting()[0])
	return out


func _do(cmd: Dictionary, expected := true) -> bool:
	var pid: int = m.active().pid
	var turn := m.state.turn
	var kept := cmd.duplicate(true)
	if not Commands.apply(m, pid, cmd):
		if expected and not refused.has(cmd["type"]):
			refused[cmd["type"]] = "round %d seat %d: %s" % [turn, pid, cmd]
		return false
	log_.append([pid, kept])
	_stocks("after %s by seat %d, round %d" % [cmd["type"], pid, turn])
	return true


func _stocks(when: String) -> void:
	for p: PlayerState in m.state.players:
		for good: String in p.stock:
			if float(p.stock[good]) < -0.001:
				negative.append("seat %d has %s %s %s" % [p.pid, p.stock[good], good, when])
		if p.gold < -0.001 or p.works < -0.001:
			negative.append("seat %d has %s Gold, %s Works %s" % [p.pid, p.gold, p.works, when])


func _run() -> void:
	var from := Time.get_ticks_msec()
	Content.load_all()
	m = _fresh()
	for rn: String in m.state.region_names:
		holders[rn] = int(m.state.regions[rn]["owner"])
	var kept := {}                # seat -> [round, card]
	var steps := 0
	while not m.state.over and steps < 80:
		steps += 1
		var pid: int = m.active().pid
		var turn: int = m.state.turn
		var p: PlayerState = m.state.players[pid]
		if kept.has(pid) and kept[pid][0] == turn - 1:
			if p.hand.has(kept[pid][1]):
				_count("kept card still in hand")
			kept.erase(pid)
		_answer_general()
		_dispatch(pid)
		_deals(pid)
		if turn == 1 and m.state.players[pid].hand.size() > 4:
			var card: String = m.state.players[pid].hand[0]
			if _do({"type": "keep", "card": card}):
				kept[pid] = [turn, card]
				_count("keep")
		_cards(pid)
		_basics(pid)
		_war(pid)
		_dispatch(pid)            # an expedition's finds
		_do({"type": "end_turn"})
		if m.state.turn != turn:
			_after_round()

	var s := m.state
	check(s.over and s.turn >= 8, "eight rounds were played (round %d, %d turns of play)" % [s.turn, steps])
	for what in ["card", "basic", "keep", "kept card still in hand", "contract delivered", "deal with an independent people", "claim card", "land gained",
			"project started", "project finished", "aim", "march", "army moved", "dispatch take", "dispatch improve",
			"dispatch remove", "dispatch decline"]:
		check(done.has(what), "%s (%d)" % [what, int(done.get(what, 0))])
	check(refused.is_empty(), "every order the rules offered was accepted (%d refused)" % refused.size())
	for k in refused:
		print("     ", refused[k])
	check(negative.is_empty(), "no stock, Gold or Works ever below nothing (%d)" % negative.size())
	for line in negative.slice(0, 5):
		print("     ", line)
	var winners: Array = s.stats.get("winners", [])
	var best: int = s.players.map(func(p): return p.vp).max()
	check(not winners.is_empty() and winners.all(func(w): return s.players[w].vp == best),
		"the winner or the shared winners: %s at %d points" % [", ".join(winners.map(func(w): return s.players[w].civ)), best])
	_replay()
	check(errors.list.is_empty(), "no script or engine error (%d)" % errors.list.size())
	for line in errors.list.slice(0, 8):
		print("     ", line)
	print("%d commands, %.1f s" % [log_.size(), (Time.get_ticks_msec() - from) / 1000.0])
	print("%d failures" % fails)
	quit(0 if fails == 0 else 1)


func _replay() -> void:
	var first := m
	m = _fresh()
	var missed := 0
	for entry in log_:
		if not Commands.apply(m, entry[0], entry[1].duplicate(true)):
			missed += 1
	check(missed == 0, "the log plays again (%d commands refused the second time)" % missed)
	var differ: Array = []
	for prop: String in Snapshot.STATE_PROPS:
		if prop != "ledger_cache" and var_to_str(first.state.get(prop)) != var_to_str(m.state.get(prop)):
			differ.append(prop)
	for i in first.state.players.size():
		for x: Dictionary in first.state.players[i].get_property_list():
			if x["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and var_to_str(first.state.players[i].get(x["name"])) \
					!= var_to_str(m.state.players[i].get(x["name"])):
				differ.append("player %d %s" % [i, x["name"]])
	if first.state.log_lines != m.state.log_lines:
		differ.append("log_lines")
	check(differ.is_empty(), "and ends in the same state%s" % ("" if differ.is_empty() else ": differs in " + ", ".join(differ)))


func _after_round() -> void:
	var s := m.state
	_stocks("after the Upkeep before round %d" % s.turn)
	for c: Dictionary in s.v66["contracts"]:
		if int(c["sent"]) > 0:
			_count("contract delivered")
	for rn: String in s.region_names:
		var owner := int(s.regions[rn]["owner"])
		if owner >= 0 and holders[rn] < 0:
			_count("land gained")
		holders[rn] = owner
	# a planning copy keeps no log: the real game's
	var real: GameState = m._real_rules.s if m.planning_pid >= 0 else s
	done["project finished"] = real.log_lines.filter(func(l): return l.ends_with("is finished.")).size()
	if done["project finished"] == 0:
		done.erase("project finished")
	for a: Dictionary in s.armies:
		if spots.has(a["id"]) and spots[a["id"]] != [a["ter"], a.get("hex")]:
			_count("army moved")
			spots[a["id"]] = [a["ter"], a.get("hex")]


# ------------------------------------------------------------------ the script, seat by seat
func _answer_general() -> void:
	var p: PlayerState = m.state.players[m.active().pid]
	while not p.pending.is_empty() and p.pending[0]["kind"] == "general":
		if not _do({"type": "choice", "index": 0}):
			return
		p = m.state.players[m.active().pid]


func _dispatch(pid: int) -> void:
	for i in 4:
		var p: PlayerState = m.state.players[pid]
		var found: Array = p.pending.filter(func(c): return c.get("kind", "") in ["dispatch66", "find66"])
		if found.is_empty():
			return
		var ch: Dictionary = found[0]
		if ch["kind"] == "find66":
			if not _do({"type": "choice", "index": 0}):
				return
			_count("find")
			continue
		var want: String = ch.get("only", ["take", "improve", "remove", "decline"][(m.state.turn + pid) % 4])
		var cmd := {"type": "choice", "index": -1, "picks": []}
		if want == "take" and not ch["options"].is_empty():
			cmd["index"] = 0
		elif want == "improve":
			for card: String in p.all_cards():
				if m.rules.v66.cards.data(card).has("plus") and p.upgrades.get(card, "") != "plus":
					cmd = {"type": "choice", "index": -2, "picks": ["improve", card]}
					break
		elif want == "remove" and p.deck.size() + p.hand.size() + p.discard.size() > 8:
			var spare: String = p.discard[0] if not p.discard.is_empty() else p.deck[0]
			cmd = {"type": "choice", "index": -2, "picks": ["remove", spare]}
		if not _do(cmd):
			_do({"type": "choice", "index": -1, "picks": []})
			return
		_count("dispatch " + ("decline" if cmd["index"] == -1 else want))


## Say yes to what was offered, and offer the next seat the diplomat's draft.
func _deals(pid: int) -> void:
	for o: Dictionary in m.state.offers.duplicate(true):
		if o["to"] is int and o["to"] == pid and o["state"] == "open":
			if _do({"type": "answer", "id": o["id"], "yes": true}, false):
				_count("deal accepted")
	for who: String in m.state.v66["free"]:
		var f: Dictionary = m.state.v66["free"][who]
		var x := {"to": who, "give": [{"t": "goods", "good": f["want"], "n": 2}], "get": [], "from": pid}
		if m.rules.v66.pol.check_offer(x) == "":
			x.erase("from")
			if _do({"type": "offer", "offer": x}):
				_count("deal with an independent people")
			break
	for k in range(1, 4):
		var x: Dictionary = m.rules.v66.pol.suggest(pid, (pid + k) % 4)
		if not x.is_empty():
			if _do({"type": "offer", "offer": {"to": x["to"], "give": x["give"], "get": x["get"]}}, false):
				_count("offer")
			return


func _cards(pid: int) -> void:
	var deck = m.rules.v66.deck
	var cards = m.rules.v66.cards
	var hand: Array = m.state.players[pid].hand.duplicate()
	var first: Array = ["C:Settlement Charter", "C:Press a Claim"] + DEALT[pid]
	hand.sort_custom(func(a, b): return int(first.has(a)) > int(first.has(b)) or (first.has(a) == first.has(b) and a < b))
	var played := 0
	for card: String in hand:
		var p: PlayerState = m.state.players[pid]
		if played >= 2 or deck.orders_left(p) <= 0:
			return
		if not p.hand.has(card) or p.hand.size() <= 1 or m.state.v66["nations"][pid]["keep"] == card:
			continue
		var at: Array = cards.targets(p, card)
		if at.is_empty():
			continue
		var before: int = m.state.v66["projects"].size()
		if _do({"type": "card", "card": card, "at": at[0]}):
			played += 1
			_count("card")
			if card in ["C:Settlement Charter", "C:Press a Claim"]:
				_count("claim card")
			if m.state.v66["projects"].size() > before:
				_count("project started")


func _basics(pid: int) -> void:
	var deck = m.rules.v66.deck
	for what: String in ["labour", "militia", "repair", "scout"]:
		var p: PlayerState = m.state.players[pid]
		var free: Array = p.hand.filter(func(c): return c != m.state.v66["nations"][pid]["keep"])
		if deck.orders_left(p) <= 0 or free.is_empty():
			return
		var at: Array = deck.basic_targets(p, what)
		# labour and militia cost something: only where it can be paid, so nothing is refused for want of Works
		if at.is_empty() or (what in ["militia", "labour"] and p.works < 2.0):
			continue
		if _do({"type": "basic", "card": free[-1], "what": what, "at": at[0]}, false):
			_count("basic")
			return


## From round 3 the first two seats go for each other: an aim, and every army a step toward the other's capital.
func _war(pid: int) -> void:
	var s := m.state
	var war = m.rules.v66.war
	var armies: Array = s.armies.filter(func(a): return a["owner"] == pid and not a["units"].is_empty())
	var ter: Terrain = m.rules.ter
	if armies.is_empty() or s.turn < 3 or s.turn > 6:
		return
	var foe := (pid + 1) % 4
	if pid % 2 == 1:
		foe = pid - 1
	if war.aims_against(pid, foe).is_empty():
		var named: Array = war.aim_targets(pid, foe).filter(func(x): return x["aim"] == "reparations")
		if not named.is_empty() and _do({"type": "aim", "on": foe, "aim": named[0]["aim"], "at": named[0]["at"]}):
			_count("aim")
	var goal := _spot(foe)
	for a: Dictionary in armies:
		var field: Dictionary = ter.march_field(a)
		if field.is_empty():
			continue
		var best: Vector2i = field["from"]
		var near := _spot_of(best).distance_to(goal)
		for k: Vector2i in field["range"]:
			var d := _spot_of(k).distance_to(goal)
			if d < near - 0.001 and not ter.march_path(field, k)["path"].is_empty():
				near = d
				best = k
		if best == field["from"]:
			continue
		spots[a["id"]] = [a["ter"], a.get("hex")]
		if _do({"type": "march", "army": a["id"], "hex": best, "cover": ter.cover_default(a, field, best)}, false):
			_count("march")


func _spot_of(k: Vector2i) -> Vector2:
	return Vector2(k.x + 0.5 * k.y, 0.866 * k.y)


func _spot(pid: int) -> Vector2:
	var home: String = m.state.players[pid].capital
	var sum := Vector2.ZERO
	var n := 0
	var mh: MiniHex = m.state.mhex
	for i in mh.keys.size():
		var tid: String = mh.tid[i]
		if m.state.T.has(tid) and m.state.T[tid]["h"] == home:
			sum += _spot_of(mh.keys[i])
			n += 1
	return sum / maxi(n, 1)
