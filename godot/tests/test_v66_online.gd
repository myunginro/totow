## V6.6 online: a host and four people (one of them the host's own seat) over the in-memory line, no computer players.
## Scripted orders through each client for four rounds; after every order the client agrees with the host's planning
## copy, after every round all agree on what is public, and no view ever holds what its seat may not know. One leaves
## and comes back in mid-round; the table is saved and taken up again.
extends SceneTree

const Server := preload("res://core/net/server.gd")
const Client := preload("res://core/net/client.gd")
const Link := preload("res://core/net/link.gd")
const SAVE := "zz_test_v66_online"
const ROUNDS := 4
const SETUP := {"edition": GameEdition.V66, "seats": 4, "seed": 5000, "secret_seed": 77, "rounds": 8, "world": {"size": 0.5}}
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
var server
var hub_host
var hub
var clients: Array = []
var ends: Array = []
var done := {}
var refused: Array = []
var differ: Array = []          # client against the host's planning copy
var leaks := {}                 # what -> first place seen
var public_differ: Array = []


func _initialize() -> void:
	OS.add_logger(errors)
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print(("ok   " if ok else "FAIL ") + what)


func _count(what: String) -> void:
	done[what] = int(done.get(what, 0)) + 1


func _pump(n := 8) -> void:
	for i in n:
		hub_host.poll(0.05)
		hub.poll(0.05)
		server.tick(0.05)
		for c in clients:
			c.tick(0.05)


func _table(game: Dictionary) -> void:
	server = Server.new(GameEdition.V66)
	server.save_name = SAVE
	if not game.is_empty():
		server.open(game)
	hub_host = Link.LoopHub.new()
	hub = Link.LoopHub.new()


## A new line for seat i's client; what arrives on it is searched for secrets.
func _line(i: int):
	var h = hub_host if i == 0 else hub
	var end = h.client()
	end.received.connect(func(_peer, msg):
		if msg.get("type", "") == "view":
			_search(clients[i].seat, msg["view"]))
	if ends.size() <= i:
		ends.append(end)
	else:
		ends[i] = end
	return end


func _wire() -> void:
	server.add_link(hub_host.server, true)
	server.add_link(hub.server, false)


func _sit() -> void:
	for i in 4:
		var c = Client.new(GameEdition.V66)
		clients.append(c)
		c.refused.connect(func(why): refused.append("seat %d round %d: %s" % [c.seat, c.round_no, why]))
		c.notice.connect(func(t): _count("notice: " + t))
		c.open(_line(i), "P%d" % i)
		_pump()


func _run() -> void:
	var from := Time.get_ticks_msec()
	Content.load_all()
	for back in 4:
		DirAccess.remove_absolute(Server.save_path(SAVE, back, GameEdition.V66))
	_table(SETUP)
	_wire()
	_sit()
	clients[0].say({"type": "start"})
	_pump()
	var real: GameState = server.m.state
	check(server.phase == "planning" and clients.all(func(c): return c.state != null and c.rules.has_v66_rules()),
		"four seats are at a V6.6 table")
	for p: PlayerState in real.players:
		p.deck.append_array(DEALT[p.pid])
		p.gold += 20.0
		for good: String in STORE:
			p.stock[good] = float(p.stock.get(good, 0.0)) + STORE[good]
	server._real_changed()
	_pump()
	for pid in 4:
		_agree(pid, "at the start")
	for round_ in ROUNDS:
		_round(round_ + 1)
		if round_ == 2:
			_resume()
	_reshuffle()
	for what in ["card", "basic", "keep", "march", "contract offer", "contract accepted", "offer to a people", "supply",
			"favour", "project first", "petition", "undo", "dispatch", "reconnect", "resume"]:
		check(done.has(what), "%s (%d)" % [what, int(done.get(what, 0))])
	check(refused.is_empty(), "the host took every order the clients offered (%d refused)" % refused.size())
	for line in refused.slice(0, 8):
		print("     ", line)
	check(differ.is_empty(), "each client agreed with its planning copy after every order (%d differences)" % differ.size())
	for line in differ.slice(0, 8):
		print("     ", line)
	check(public_differ.is_empty(), "all agreed on what is public after each round (%d differences)" % public_differ.size())
	for line in public_differ.slice(0, 8):
		print("     ", line)
	check(leaks.is_empty(), "no view held a rival's secret (%d kinds)" % leaks.size())
	for k in leaks:
		print("     ", k, ": ", leaks[k])
	check(errors.list.is_empty(), "no script or engine error (%d)" % errors.list.size())
	for line in errors.list.slice(0, 8):
		print("     ", line)
	for k in done:
		if k.begins_with("notice: "):
			print("     ", k, " x", done[k])
	for back in 4:
		DirAccess.remove_absolute(Server.save_path(SAVE, back, GameEdition.V66))
	print("%.1f s, %d failures" % [(Time.get_ticks_msec() - from) / 1000.0, fails])
	server = null
	clients = []
	quit(0 if fails == 0 else 1)


# ------------------------------------------------------------------ a round
func _send(pid: int, cmd: Dictionary, what := "") -> bool:
	var c = clients[pid]
	var before := refused.size()
	if not c.send(cmd):
		return false
	_pump()
	if refused.size() > before and refused[-1].ends_with("has no contract place free"):
		refused.pop_back()          # the sender cannot know this of another nation: the host says why
		_count("refused for another's contract places")
		return false
	if refused.size() > before:
		refused[-1] += " " + str(cmd).left(200)
	var ok: bool = refused.size() == before and c.waiting.is_empty()
	if ok and what != "":
		_count(what)
	for q in 4:
		_agree(q, "after %s by seat %d, round %d" % [cmd["type"], pid, server.m.state.turn])
	return ok


func _me(pid: int) -> PlayerState:
	return clients[pid].state.players[pid]


func _nation(pid: int) -> Dictionary:
	return clients[pid].state.v66["nations"][pid]


func _agree(pid: int, when: String) -> void:
	var c = clients[pid]
	if c.cut or not server.plan.has(pid):
		return
	var copy: Rules = server.plan[pid]
	var mine: PlayerState = c.state.players[pid]
	var theirs: PlayerState = copy.s.players[pid]
	for key: String in ["gold", "works", "stock", "hand", "discard", "pending", "upgrades", "policies"]:
		if var_to_str(mine.get(key)) != var_to_str(theirs.get(key)):
			differ.append("seat %d %s %s: %s / host %s" % [pid, key, when, mine.get(key), theirs.get(key)])
	if c.rules.v66.deck.orders_left(mine) != copy.v66.deck.orders_left(theirs):
		differ.append("seat %d orders left %s: %d / host %d" % [pid, when, c.rules.v66.deck.orders_left(mine),
			copy.v66.deck.orders_left(theirs)])
	var home: String = mine.capital
	var a: Dictionary = c.rules.v66.look.region(pid, home)
	var b: Dictionary = copy.v66.look.region(pid, home)
	for key in b:
		if var_to_str(a.get(key)) != var_to_str(b[key]):
			differ.append("seat %d look.region.%s %s: %s / host %s" % [pid, key, when,
				str(a.get(key)).left(160), str(b[key]).left(160)])


func _public(pid: int) -> Dictionary:
	var s: GameState = clients[pid].state
	var out := {"turn": s.turn, "wars": s.wars.keys(), "over": s.over}
	for key: String in ["aims", "trust", "free", "buy", "occupy", "claimed"]:
		out[key] = s.v66[key]
	out["owners"] = s.region_names.map(func(rn): return s.regions[rn]["owner"])
	out["standing"] = s.players.map(func(p): return [p.vp, p.vp_src])
	out["history"] = s.v66["nations"].map(func(n): return [n["history"], n["legacy"]])
	return out


func _round(n: int) -> void:
	var turn: int = server.m.state.turn
	for pid in 4:
		_dispatch(pid)
		_play(pid, n)
		_dispatch(pid)
		if n == 2 and pid == 2:
			_reconnect(pid)
	for pid in 4:
		_answers(pid)
	for pid in 4:
		check_seal(pid)
	for i in 40:
		if server.m.state.turn != turn and server.phase == "planning":
			break
		_pump(2)
	_pump()
	check(server.m.state.turn == turn + 1 and clients.all(func(c): return c.state.turn == turn + 1),
		"round %d resolved for all" % n)
	for pid in 4:
		_agree(pid, "at the start of round %d" % server.m.state.turn)
		# the round's report, from the log lines this seat was sent
		var told: String = var_to_str(clients[pid].rules.v66.look.report(pid))
		var whole: String = var_to_str(server.m.rules.v66.look.report(pid))
		if told != whole:
			differ.append("seat %d report of round %d: %s / host %s" % [pid, n, told.left(300), whole.left(300)])
	var first := _public(0)
	for pid in range(1, 4):
		var other := _public(pid)
		for key in first:
			if var_to_str(first[key]) != var_to_str(other[key]):
				public_differ.append("round %d %s: seat 0 %s / seat %d %s" % [n, key, str(first[key]).left(200), pid,
					str(other[key]).left(200)])


func check_seal(pid: int) -> void:
	if not clients[pid].send({"type": "end_turn"}):
		refused.append("seat %d could not seal in round %d" % [pid, server.m.state.turn])
	_pump()


func _play(pid: int, n: int) -> void:
	var c = clients[pid]
	while not _me(pid).pending.is_empty() and _me(pid).pending[0]["kind"] == "general":
		if not _send(pid, {"type": "choice", "index": 0}):
			break
	var petition: Dictionary = _nation(pid).get("petition", {})
	if str(petition.get("state", "")) == "offered":
		_send(pid, {"type": "petition", "yes": true}, "petition")
	_send(pid, {"type": "supply", "order": ["rail", "armies", "plants"]}, "supply")
	_send(pid, {"type": "favour", "rn": _me(pid).capital}, "favour")
	_deals(pid)
	if _me(pid).hand.size() > 3:
		_send(pid, {"type": "keep", "card": _me(pid).hand[0]}, "keep")
	# a Basic Order given, taken back and given again
	if _basic(pid):
		var count: int = _nation(pid)["orders"].size()
		if _send(pid, {"type": "undo", "index": count - 1}):
			if _nation(pid)["orders"].size() == count - 1:
				_count("undo")
		_basic(pid)
	_cards(pid)
	_march(pid, n)


func _basic(pid: int) -> bool:
	var deck = clients[pid].rules.v66.deck
	for what: String in ["labour", "militia", "repair", "scout"]:
		var p := _me(pid)
		var free: Array = p.hand.filter(func(x): return x != _nation(pid)["keep"])
		if deck.orders_left(p) <= 0 or free.is_empty():
			return false
		var at: Array = clients[pid].rules.v66.deck.basic_targets(p, what)
		if at.is_empty() or (what in ["militia", "labour"] and p.works < 2.0):
			continue
		return _send(pid, {"type": "basic", "card": free[-1], "what": what, "at": at[0]}, "basic")
	return false


func _cards(pid: int) -> void:
	var played := 0
	var hand: Array = _me(pid).hand.duplicate()
	var first: Array = DEALT[pid]
	hand.sort_custom(func(a, b): return int(first.has(a)) > int(first.has(b)) or (first.has(a) == first.has(b) and a < b))
	for card: String in hand:
		var p := _me(pid)
		var deck = clients[pid].rules.v66.deck
		if played >= 2 or deck.orders_left(p) <= 0:
			return
		if not p.hand.has(card) or p.hand.size() <= 1 or _nation(pid)["keep"] == card:
			continue
		var at: Array = clients[pid].rules.v66.cards.targets(p, card)
		if at.is_empty():
			continue
		if _send(pid, {"type": "card", "card": card, "at": at[0]}, "card"):
			played += 1
			var mine: Array = clients[pid].state.v66["projects"].filter(func(j): return j["pid"] == pid)
			if not mine.is_empty():
				_send(pid, {"type": "project_first", "id": mine[0]["id"]}, "project first")


## Stand the armies to in the first round; after that each moves a step.
func _march(pid: int, n: int) -> void:
	var c = clients[pid]
	for a: Dictionary in c.state.armies.filter(func(x): return x["owner"] == pid and not x["units"].is_empty()):
		if a.has("ready_at"):
			continue          # already standing to
		if a.get("reserve", false):
			_send(pid, {"type": "reserve", "army": a["id"], "on": false}, "stand to")
			continue
		if n < 2:
			continue
		var ter: Terrain = c.rules.ter
		var army: Dictionary = c.state.armies.filter(func(x): return x["id"] == a["id"])[0]
		var field: Dictionary = ter.march_field(army)
		if field.is_empty():
			continue
		for k: Vector2i in field["range"]:
			var mh: MiniHex = c.state.mhex
			var tid: String = mh.tid[mh.index[k]]
			if k != field["from"] and c.rules.owner_of(tid) == pid and not ter.march_path(field, k)["path"].is_empty():
				_send(pid, {"type": "march", "army": army["id"], "hex": k, "cover": ter.cover_default(army, field, k)}, "march")
				break


func _deals(pid: int) -> void:
	# parts are fetched anew each time: every view brings new rules, and the old ones are disposed
	var pol := func(): return clients[pid].rules.v66.pol
	for who: String in clients[pid].state.v66["free"]:
		var f: Dictionary = clients[pid].state.v66["free"][who]
		var x := {"to": who, "give": [{"t": "goods", "good": f["want"], "n": 2}], "get": [], "from": pid}
		var y := {"to": who, "give": [{"t": "guarantee"}], "get": [], "from": pid}
		var ok := false
		for o: Dictionary in [x, y]:
			if pol.call().check_offer(o) == "":
				o.erase("from")
				ok = _send(pid, {"type": "offer", "offer": o}, "offer to a people")
				break
		if ok:
			break
	for k in range(1, 4):
		var to := (pid + k) % 4
		for good: String in STORE:
			var o := {"from": pid, "to": to, "give": [{"t": "contract", "good": good, "n": 1, "price": 1, "rounds": 3}], "get": []}
			if pol.call().check_offer(o) == "":
				o.erase("from")
				_send(pid, {"type": "offer", "offer": o}, "contract offer")
				return


func _answers(pid: int) -> void:
	for o: Dictionary in clients[pid].state.offers.duplicate(true):
		if o["to"] is int and o["to"] == pid and o["state"] == "open":
			var contract: bool = o["give"].any(func(t): return t["t"] == "contract")
			# a deal the rules would now turn down stays where it is
			if clients[pid].rules.v66.pol.check_offer(o, true) == "":
				_send(pid, {"type": "answer", "id": o["id"], "yes": true}, "contract accepted" if contract else "deal accepted")


func _dispatch(pid: int) -> void:
	for i in 4:
		var p := _me(pid)
		var found: Array = p.pending.filter(func(x): return x.get("kind", "") in ["dispatch66", "find66"])
		if found.is_empty():
			return
		var ch: Dictionary = found[0]
		if ch["kind"] == "find66":
			if not _send(pid, {"type": "choice", "index": 0}, "find"):
				return
			continue
		var want: String = ch.get("only", ["take", "improve", "remove", "decline"][(server.m.state.turn + pid) % 4])
		var cmd := {"type": "choice", "index": -1, "picks": []}
		if want == "take" and not ch["options"].is_empty():
			cmd["index"] = 0
		elif want == "improve":
			for card: String in p.all_cards():
				if clients[pid].rules.v66.cards.data(card).has("plus") and p.upgrades.get(card, "") != "plus":
					cmd = {"type": "choice", "index": -2, "picks": ["improve", card]}
					break
		elif want == "remove" and p.deck.size() + p.hand.size() + p.discard.size() > 8:
			cmd = {"type": "choice", "index": -2, "picks": ["remove", p.discard[0] if not p.discard.is_empty() else p.deck[0]]}
		if not _send(pid, cmd, "dispatch"):
			return


# ------------------------------------------------------------------ Cabinet Reshuffle: cards drawn while planning
## The draw pile is nearly empty, so the discards are shuffled after an earlier order has added to them.
func _reshuffle() -> void:
	var pid := 1
	var card := "C:Cabinet Reshuffle"
	var real: GameState = server.m.state
	var p: PlayerState = real.players[pid]
	p.pending.clear()
	p.gold += 5.0
	p.works += 5.0
	p.discard.append_array(p.deck.slice(1))
	p.deck = p.deck.slice(0, 1)
	p.hand.insert(0, card)          # at the front: a Basic Order takes the last card
	server._real_changed()
	_pump()
	var whole := p.all_cards().size()
	var failed := int(real.stats.get("orders_failed", 0))
	check(_basic(pid), "an order before the reshuffle")
	var given: String = _nation(pid)["orders"][-1]["card"]
	var swap: Array = _me(pid).hand.filter(func(c): return c != card).slice(0, 3)
	var before: Array = _me(pid).hand.duplicate()
	var slots: int = _nation(pid)["orders"].size()
	check(_send(pid, {"type": "card", "card": card, "at": {"cards": swap}}), "Cabinet Reshuffle is played")
	var hand: Array = _me(pid).hand.duplicate()
	var copy: PlayerState = server.plan[pid].s.players[pid]
	check(hand == Array(copy.hand) and hand.size() == before.size() - 1, "the client holds the cards the host dealt (%d)" % hand.size())
	check(_nation(pid)["orders"].size() == slots, "it uses no order, so it has no seal to take back")
	var drawn: Array = server.plan[pid].plan_log[-1].get("drew", [])
	check(drawn.size() == swap.size() and not drawn.has(given) or before.count(given) > 1,
		"what was given up this round is not drawn back (%s)" % str(drawn))
	check(_send(pid, {"type": "undo", "index": slots - 1}), "the earlier order can still be taken back")
	var want := hand.duplicate()
	want.append(given)
	var got: Array = _me(pid).hand.duplicate()
	want.sort()
	got.sort()
	check(got == want, "and the same cards stay dealt: %s" % str(got))
	_cards(pid)
	var turn: int = real.turn
	for q in 4:
		check_seal(q)
	_pump()
	check(server.m.state.turn == turn + 1, "the round with it resolves")
	check(int(server.m.state.stats.get("orders_failed", 0)) == failed, "no order of it failed")
	check(server.m.state.players[pid].all_cards().size() == whole, "no card was lost or doubled (%d, %d)" % [
		server.m.state.players[pid].all_cards().size(), whole])
	for q in 4:
		_agree(q, "after the reshuffle")


# ------------------------------------------------------------------ leaving and coming back
func _reconnect(pid: int) -> void:
	var c = clients[pid]
	var orders: String = var_to_str(_nation(pid)["orders"])
	var held = c.state
	hub.cut(ends[pid].id)
	c.line_cut()
	_pump()
	check(server.status_data()["missing"].has(pid), "the host sees seat %d is gone" % pid)
	c.reopen(_line(pid))
	_pump()
	check(not c.cut and c.state == held and c.can_order(), "seat %d is back, on the same state" % pid)
	check(var_to_str(_nation(pid)["orders"]) == orders, "with its orders of this round (%d)" % _nation(pid)["orders"].size())
	_agree(pid, "after coming back")
	_count("reconnect")


## The host shuts the table and takes it up again from the save of the round now begun.
func _resume() -> void:
	var before: GameState = server.m.state
	var tokens: Array = clients.map(func(c): return c.token)
	var was := var_to_str([before.turn, before.v66, before.players.map(func(p): return [p.gold, p.stock, p.hand, p.deck, p.pending])])
	for c in clients:
		c.close()
	_table({})
	var why: String = server.resume(Server.save_path(SAVE, 0, GameEdition.V66))
	check(why == "", "the saved table resumes%s" % ("" if why == "" else ": " + why))
	if why != "":
		quit(1)
		return
	var s: GameState = server.m.state
	check(var_to_str([s.turn, s.v66, s.players.map(func(p): return [p.gold, p.stock, p.hand, p.deck, p.pending])]) == was,
		"with the same game on it")
	check(server.m.rules.has_v66_rules() and server.plan.size() == 4 and server.m.brain == null, "as V6.6, with a copy for each seat")
	_wire()
	for i in 4:
		clients[i].reopen(_line(i))
		_pump()
		check(clients[i].token == tokens[i] and clients[i].seat == i and clients[i].can_order(), "seat %d sits down again" % i)
		_agree(i, "after the resume")
	_count("resume")


# ------------------------------------------------------------------ secrets
func _leak(what: String, where: String) -> void:
	if not leaks.has(what):
		leaks[what] = where


## The view as it came over the line, against what the host knows.
func _search(pid: int, view: Dictionary) -> void:
	var real: GameState = server.m.state
	var st: Dictionary = view["state"]
	var at := "seat %d, round %d" % [pid, real.turn]
	for q in view["players"].size():
		if q == pid:
			continue
		for key: String in ["deck", "hand", "discard", "gold", "stock", "works", "upgrades", "pending", "keep_cards",
				"completed_orders", "ledger", "legacy_progress", "surveys", "industry"]:
			if view["players"][q].has(key):
				_leak("rival " + key, at)
		var n: Dictionary = st["v66"]["nations"][q]
		for key: String in ["orders", "keep", "petition", "marks", "legacy_private", "loans", "report", "leads", "stance",
				"ignored", "favoured", "supply", "field"]:
			if n.has(key) and n[key] and str(n[key]) != "0":
				_leak("rival nation." + key, "%s: %s" % [at, str(n[key]).left(120)])
		if n["mods"].keys().any(func(k): return k != "guard"):
			_leak("rival nation.mods", at)
	for key: String in st["v66"]:
		if not key in ["regions", "sites", "links", "nations", "projects", "contracts", "buy", "free", "aims", "occupy",
				"trust", "kept", "transit", "causes", "agents", "claimed", "depend"]:
			_leak("unfiltered s.v66 key " + key, at)
	for x: Dictionary in st["v66"]["projects"]:
		if x["pid"] != pid and int(real.regions[x["rn"] if x["rn"] != "" else real.T.keys()[0].get_slice("#", 0)]["owner"]) != pid \
				and str(x.get("card", "")) != "":
			_leak("rival project", "%s: %s" % [at, str(x).left(160)])
	for x: Dictionary in st["v66"]["contracts"]:
		if x["from"] != pid and x["to"] != pid:
			_leak("others' contract", at)
	for x: Dictionary in st["offers"]:
		if not (x["from"] is int and x["from"] == pid) and not (x["to"] is int and x["to"] == pid):
			_leak("others' offer", at)
	var text := var_to_str(view)
	for tid: String in real.wonders:
		if not real.wonders[tid]["found"]:
			if st["wonders"].has(tid):
				_leak("hidden Wonder", at)
			var name: String = real.wonders[tid]["name"]
			if text.contains(name):
				_leak("hidden Wonder's name", "%s: ...%s..." % [at, text.substr(maxi(0, text.find(name) - 120), 200)])
	for tid: String in real.T:
		var circle: Dictionary = real.T[tid].get("circle", {})
		if not circle.is_empty() and not circle["found"]:
			if st["T"][tid].has("circle"):
				_leak("hidden Circle", at)
			if text.contains(circle["name"]):
				_leak("hidden Circle's name", "%s: ...%s..." % [at, text.substr(maxi(0, text.find(circle["name"]) - 120), 200)])
