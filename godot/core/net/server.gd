## The host's side: the lobby, the real Match, one planning copy a person, the round clock and the saves. It knows
## nothing of sockets: links hand it plain messages and it hands back plain messages (core/net/link.gd).
##
## Planning is the host's: a client asks for each order, the host does it on that seat's planning copy (or, for
## offers, answers and choices, on the real state) and sends back what the seat may see. So the orders resolved are
## the host's own record, an order that drew cards or ran a spy can't be taken back, and a client needs no secret.
##
## From a client: hello, seat, start, order, seal, unseal, pause, timer, computer.
## To a client: welcome, refused, lobby, start, view, status, reply, notice, closing.
extends RefCounted

const Wire := preload("res://core/net/wire.gd")
const View := preload("res://core/net/view.gd")
const Snapshot := preload("res://core/snapshot.gd")
const Commands := preload("res://core/commands.gd")
const PlanAhead := preload("res://core/plan_ahead.gd")

# Hosted snapshots written before the title screen gained an edition selector.
const PRIOR_SAVE_CONTENT := {
	GameEdition.V4: "e5a793b802b6bff7cb83b7cdf22eb86364f9129f77125eb81e9db2bf480fa8d0",
}
const KEEP_SAVES := 3
const RATE := 40.0            # messages a second, a client
const BURST := 160.0
const FLOOD := -400.0         # this far over, the line is cut
const REGION_ACTIONS := ["levy", "muster", "expand", "voyage", "develop", "caravan"]

var phase := "lobby"          # lobby, planning, resolving, over
var setup := {}
var seats: Array = []         # {"kind": human|cpu, "token", "name", "difficulty", "cid", "computer", "host"}
var m: Match = null
var plan := {}                # pid -> Rules: the planning copy
var sealed := {}              # pid -> true
var memory := {}              # pid -> {grid key: true}: what the seat has ever had in sight
var timer := 0                # seconds a round, 0 off
var timer_left := -1.0
var last_clock := 0           # seconds for the last person still planning, 0 off
var last_left := -1.0
var paused := false
var save_name := ""           # "" saves nothing
var waiting := false          # set before resume(): the table waits in the lobby until the host starts it
var edition := GameEdition.DEFAULT
var version := Wire.VERSION
var content := ""
## What was thrown away, for tests and the curious.
var counts := {"ignored": 0, "refused": 0, "flood": 0}
var last_resolve_ms := 0

var _conns := {}              # cid -> {"link", "peer", "seat", "name", "host", "allow"}
var _cids := {}               # [link id, peer] -> cid
var _next_cid := 1
var _dirty := {}              # pid -> true: its view may have changed
var _sent := {}               # pid -> hash of the last view sent
var _ack := {}                # pid -> the number of its last order dealt with
var _plans := {}              # the orders being resolved
var _cpu_queue: Array = []
var _log_done := 0
var _status_sent := ""
var _crypto := Crypto.new()


func _init(game_edition := GameEdition.DEFAULT) -> void:
	edition = GameEdition.normalize(game_edition)
	version = GameEdition.format_for(edition)
	Content.load_all()
	content = Wire.content_hash(GameEdition.normalize(edition))


## Open a new table. `game` is the setup dictionary of Match.from_setup; "timer" and "last_player_clock" (seconds,
## 0 = off) and "secret_seed" (tests) may be given with it.
func open(game: Dictionary) -> void:
	edition = GameEdition.normalize(game.get("edition", edition))
	version = GameEdition.format_for(edition)
	content = Wire.content_hash(edition)
	setup = game.duplicate(true).merged({"edition": edition}, true)
	timer = int(setup.get("timer", 0))
	last_clock = int(setup.get("last_player_clock", 0))
	seats = []
	for i in int(setup.get("seats", 6)):
		seats.append({"kind": "cpu", "token": "", "name": "", "difficulty": setup.get("difficulty", "normal"),
			"cid": 0, "computer": false, "host": false})


func add_link(link, is_host := false) -> void:
	var key: int = link.get_instance_id()
	link.received.connect(func(peer, msg): _receive(_cid(link, key, peer, is_host), msg))
	link.connected.connect(func(peer): _cid(link, key, peer, is_host))
	link.disconnected.connect(func(peer): _gone(_cids.get([key, peer], 0)))


func _cid(link, key: int, peer: int, is_host: bool) -> int:
	if not _cids.has([key, peer]):
		_cids[[key, peer]] = _next_cid
		_conns[_next_cid] = {"link": link, "peer": peer, "seat": -1, "name": "", "host": is_host, "allow": BURST}
		_next_cid += 1
	return _cids[[key, peer]]


func _send(cid: int, msg: Dictionary) -> void:
	if _conns.has(cid):
		_conns[cid]["link"].send(_conns[cid]["peer"], msg)


func _broadcast(msg: Dictionary) -> void:
	for cid in _conns:
		if _conns[cid]["seat"] >= 0:
			_send(cid, msg)


func _gone(cid: int) -> void:
	if not _conns.has(cid):
		return
	var c: Dictionary = _conns[cid]
	_conns.erase(cid)
	for key in _cids.keys():
		if _cids[key] == cid:
			_cids.erase(key)
	var i: int = c["seat"]
	if i < 0 or seats[i]["cid"] != cid:
		return
	seats[i]["cid"] = 0
	if phase == "lobby" and m == null and not c["host"]:
		seats[i].merge({"kind": "cpu", "token": "", "name": ""}, true)
	_send_lobby()
	_send_status(true)


# ------------------------------------------------------------------ messages
func _receive(cid: int, msg: Dictionary) -> void:
	var c: Dictionary = _conns.get(cid, {})
	if c.is_empty():
		return
	c["allow"] -= 1.0
	if c["allow"] < 0.0 and not c["host"]:
		counts["flood"] += 1
		if c["allow"] < FLOOD:
			c["link"].drop(c["peer"])
		return
	if not Wire.plain(msg) or not msg.get("type") is String:
		counts["ignored"] += 1
		return
	if msg["type"] == "hello":
		_hello(cid, msg)
		return
	var pid: int = c["seat"]
	if pid < 0:
		counts["ignored"] += 1
		return
	match msg["type"]:
		"order":
			_order(cid, pid, msg)
		"seal":
			if _current(msg):
				_seal(cid, pid)
		"unseal":
			if _current(msg) and phase == "planning" and sealed.erase(pid):
				_send_status(true)
		"seat":
			if phase == "lobby" and m == null and msg.get("seat") is int and msg.get("kind") is String:
				_take_seat(cid, msg["seat"], msg["kind"], str(msg.get("difficulty", "normal")))
			else:
				counts["ignored"] += 1
		"start":
			if c["host"] and phase == "lobby":
				start()
			else:
				counts["ignored"] += 1
		"pause":
			if c["host"] and msg.get("on") is bool:
				paused = msg["on"]
				_send_status(true)
			else:
				counts["ignored"] += 1
		"timer":
			if c["host"] and msg.get("seconds") is int and msg["seconds"] >= 0 and msg["seconds"] <= 7 * 86400:
				timer = msg["seconds"]
				timer_left = float(timer) if timer > 0 else -1.0
				_send_status(true)
			else:
				counts["ignored"] += 1
		"computer":
			# the host may hand any person's seat to the computer; a player may take their own back
			if msg.get("seat") is int and msg.get("on") is bool and (c["host"] or (msg["seat"] == pid and not msg["on"])):
				var why := set_computer(msg["seat"], msg["on"])
				if why != "":
					_send(cid, {"type": "notice", "kind": "refused", "text": why})
			else:
				counts["ignored"] += 1
		_:
			counts["ignored"] += 1


## Was this said about the round now being planned? A seal that was slow on the way must not seal the next one.
func _current(msg: Dictionary) -> bool:
	return m != null and msg.get("round") is int and msg["round"] == m.state.turn


func _refuse(cid: int, why: String) -> void:
	counts["refused"] += 1
	_send(cid, {"type": "refused", "why": why})


func _hello(cid: int, msg: Dictionary) -> void:
	var c: Dictionary = _conns[cid]
	if c["seat"] >= 0:
		counts["ignored"] += 1
		return
	if not msg.get("version") is int or msg["version"] != version:
		_refuse(cid, "The host uses %s. Choose the same Game version on the title screen and use the same build." % GameEdition.LABELS[GameEdition.IDS.find(edition)])
		return
	if str(msg.get("content", "")) != content:
		_refuse(cid, "Your cards and rules differ from the host's. Both need the same version of the game.")
		return
	var name := str(msg.get("name", "Player")).strip_edges().left(24)
	var token := str(msg.get("token", "")).left(64)
	var pid := -1
	for i in seats.size():
		# a token in use under another name is a second player on the same computer, not the first one back
		var theirs: bool = token != "" and seats[i]["token"] == token and (seats[i]["cid"] == 0 or seats[i]["name"] == name)
		if seats[i]["kind"] == "human" and (theirs or (c["host"] and seats[i]["host"])):
			pid = i
			break
	if pid < 0 and phase == "lobby" and m != null:
		# a saved game not yet taken up again: the host sees who sits down, so a name will do (an address that
		# changed since would have lost the token)
		for i in seats.size():
			if seats[i]["kind"] == "human" and seats[i]["cid"] == 0 and not seats[i]["host"] and seats[i]["name"] == name:
				pid = i
				token = _crypto.generate_random_bytes(16).hex_encode()
				seats[i]["token"] = token
				break
		if pid < 0:
			_refuse(cid, "No seat in this saved game is kept under your name.")
			return
	if pid < 0:
		if phase != "lobby":
			_refuse(cid, "The game has already begun, and no seat is kept for you.")
			return
		for i in seats.size():
			if seats[i]["kind"] == "cpu" and (i == 0 or not c["host"]):
				pid = i
				break
		if pid < 0:
			_refuse(cid, "The table is full.")
			return
		token = _crypto.generate_random_bytes(16).hex_encode()
		seats[pid].merge({"kind": "human", "token": token, "host": c["host"]}, true)
	var old: int = seats[pid]["cid"]
	if old != 0 and old != cid and _conns.has(old):       # the same player again: the old line goes
		_conns[old]["seat"] = -1
		_conns[old]["link"].drop(_conns[old]["peer"])
	seats[pid]["cid"] = cid
	seats[pid]["name"] = name if name != "" else "Player"
	c["seat"] = pid
	c["name"] = seats[pid]["name"]
	_send(cid, {"type": "welcome", "seat": pid, "token": seats[pid]["token"], "host": c["host"]})
	_send_lobby()
	if phase != "lobby":
		if seats[pid]["computer"] and phase == "planning":
			set_computer(pid, false)
		_ack[pid] = 0
		_sent.erase(pid)
		_send_start(pid)
		_dirty[pid] = true
	_send_status(true)


func _take_seat(cid: int, i: int, kind: String, difficulty: String) -> void:
	if i < 0 or i >= seats.size() or not difficulty.length() < 20:
		counts["ignored"] += 1
		return
	var c: Dictionary = _conns[cid]
	var st: Dictionary = seats[i]
	var from: int = c["seat"]
	if kind == "human" and st["kind"] == "cpu":
		st.merge(seats[from].duplicate(), true)
		st["difficulty"] = difficulty
		seats[from].merge({"kind": "cpu", "token": "", "name": "", "cid": 0, "host": false}, true)
		c["seat"] = i
		_send(cid, {"type": "welcome", "seat": i, "token": st["token"], "host": c["host"]})
	elif kind == "cpu" and (c["host"] or from == i):
		if st["kind"] == "human" and (st["host"] or st["cid"] == cid):
			return                        # one's own seat is left by sitting down elsewhere
		if st["cid"] != 0 and _conns.has(st["cid"]):
			_conns[st["cid"]]["seat"] = -1
			_refuse(st["cid"], "The host has taken back your seat.")
		st.merge({"kind": "cpu", "token": "", "name": "", "cid": 0, "difficulty": difficulty}, true)
	_send_lobby()


func lobby_data() -> Dictionary:
	var shown := setup.duplicate(true)
	shown.erase("secret_seed")
	var list: Array = []
	var peers := {}
	var civs: Array = setup.get("civs", [])
	for i in seats.size():
		var s: Dictionary = seats[i]
		var civ: String = m.state.players[i].civ if m != null else (str(civs[i]) if i < civs.size() else "")
		list.append({"kind": s["kind"], "name": s["name"], "difficulty": s["difficulty"], "peer": s["cid"],
			"computer": s["computer"], "here": s["cid"] != 0, "host": s["host"], "civ": civ})
		if s["cid"] != 0:
			peers[str(s["cid"])] = s["name"]
	return {"seats": list, "peers": peers, "setup": shown, "round": m.state.turn if m != null else 0,
		"resumed": m != null and phase == "lobby", "game": save_name}


func _send_lobby() -> void:
	_broadcast({"type": "lobby", "lobby": lobby_data()})


func status_data() -> Dictionary:
	var missing: Array = []
	var computer: Array = []
	for i in seats.size():
		if seats[i]["kind"] == "human" and seats[i]["cid"] == 0:
			missing.append(i)
		if seats[i]["computer"]:
			computer.append(i)
	var done: Array = sealed.keys()
	done.sort()
	return {"phase": phase, "round": m.state.turn if m != null else 0, "sealed": done, "missing": missing,
		"computer": computer, "paused": paused, "timer": timer,
		"timer_left": int(ceil(timer_left)) if timer > 0 else -1, "last_left": int(ceil(last_left))}


## Told when something changes; the clients count the seconds down themselves.
func _send_status(force := false) -> void:
	var d := status_data()
	var now := str(d.merged({"timer_left": 0, "last_left": d["last_left"] >= 0}, true))
	if force or now != _status_sent:
		_status_sent = now
		_broadcast({"type": "status", "status": d})


# ------------------------------------------------------------------ the game
## The host is going: tell the guests, so that they don't try to get back.
func goodbye() -> void:
	for cid in _conns:
		if _conns[cid]["seat"] >= 0 and not _conns[cid]["host"]:
			_send(cid, {"type": "closing"})


func start() -> void:
	if m != null:
		_take_up()
		return
	var game := setup.duplicate(true)
	game["seat_kinds"] = seats.map(func(s): return {"kind": s["kind"], "difficulty": s["difficulty"]})
	if not game.has("secret_seed"):
		game["secret_seed"] = _crypto.generate_random_bytes(8).decode_s64(0) & 0x7FFFFFFFFFFFFFFF
	m = Match.from_setup(game)
	m.start_round()
	_log_done = 0
	for pid in seats.size():
		if seats[pid]["kind"] == "human":
			memory[pid] = {}
			_send_start(pid)
	_new_round()


## Go on with a saved game that has been waiting in the lobby.
func _take_up() -> void:
	phase = "over" if m.state.over else "planning"
	timer_left = float(timer) if timer > 0 else -1.0
	for pid in seats.size():
		if seats[pid]["kind"] == "human" and seats[pid]["cid"] != 0:
			_ack[pid] = 0
			_sent.erase(pid)
			_send_start(pid)
			_dirty[pid] = true
	_send_lobby()
	_send_status(true)
	m.plan_ahead()


func _send_start(pid: int) -> void:
	_send(seats[pid]["cid"], {"type": "start", "seat": pid, "statics": View.statics(m.state), "q": m.rules.q,
		"last_player_clock": last_clock, "setup": lobby_data()["setup"]})


func _new_round() -> void:
	phase = "planning"
	sealed = {}
	_drop_plans()
	for pid in seats.size():
		if seats[pid]["kind"] == "human" and not seats[pid]["computer"]:
			plan[pid] = _copy()
		_dirty[pid] = true
	timer_left = float(timer) if timer > 0 else -1.0
	last_left = -1.0
	_settle_log()
	save()
	_send_status(true)


func _copy() -> Rules:
	var r: Rules = Snapshot.clone_rules(m.rules)
	r.planning = true
	return r


func _drop_plans() -> void:
	for pid in plan:
		plan[pid].dispose()
	plan = {}


## Who the round waits for: people with land who play their own seat.
func needed() -> Array:
	if m == null:
		return []
	return range(seats.size()).filter(func(i): return seats[i]["kind"] == "human" and not seats[i]["computer"] and not m.state.owned(i).is_empty())


func _ready_to_resolve() -> bool:
	return not paused and needed().all(func(i): return sealed.has(i))


func _seal(cid: int, pid: int) -> void:
	if phase != "planning" or seats[pid]["computer"]:
		_send(cid, {"type": "notice", "kind": "refused", "text": "The round is resolving." if phase == "resolving" else "Not now."})
		return
	sealed[pid] = true
	_send_status(true)
	if _ready_to_resolve():
		_begin_resolve()


## The drafts count: whatever a seat has ordered so far is what it does.
func _begin_resolve() -> void:
	phase = "resolving"
	last_left = -1.0
	_plans = {}
	_cpu_queue = []
	for pid in plan:
		_plans[pid] = plan[pid].plan_log.duplicate(true)
	for p in m.state.players:
		if m.state.owned(p.pid).is_empty():
			_plans[p.pid] = []
		elif p.is_cpu and _plans.get(p.pid, []).is_empty():
			_cpu_queue.append(p.pid)
		elif not _plans.has(p.pid):
			_plans[p.pid] = []
	_drop_plans()
	_send_status(true)


## The computers' orders, then the round. Every plan that is done is taken at once; one still being made is looked
## for next frame; one never begun is made here, one a frame.
func _resolve_step() -> void:
	if not _cpu_queue.is_empty():
		while not _cpu_queue.is_empty():
			var pid: int = _cpu_queue[0]
			var how: int = m.plan_status(pid)
			if how == PlanAhead.RUNNING:
				return
			_cpu_queue.pop_front()
			_plans[pid] = m.cpu_plan(pid)
			if how == PlanAhead.NONE:
				return
		return
	var t := Time.get_ticks_msec()
	m.resolve(_plans)
	_plans = {}
	_settle_log()
	if not m.state.over:
		m.start_round()
		_new_round()
	else:
		phase = "over"
		for pid in seats.size():
			_dirty[pid] = true
		save()
		_send_status(true)
	last_resolve_ms = Time.get_ticks_msec() - t


func tick(delta: float) -> void:
	for cid in _conns:
		_conns[cid]["allow"] = minf(BURST, _conns[cid]["allow"] + RATE * delta)
	match phase:
		"planning":
			if not paused:
				var over := false
				if timer > 0:
					timer_left -= delta
					over = timer_left <= 0.0
				var waiting: Array = needed().filter(func(i): return not sealed.has(i))
				if last_clock > 0 and waiting.size() == 1 and needed().size() > 1 and seats[waiting[0]]["cid"] != 0:
					last_left = (float(last_clock) if last_left < 0.0 else last_left) - delta
					over = over or last_left <= 0.0
				else:
					last_left = -1.0
				if over or _ready_to_resolve():
					_begin_resolve()
				else:
					_send_status()
		"resolving":
			_resolve_step()
	_flush()


func _flush() -> void:
	if m == null:
		return
	for pid in _dirty.keys():
		_dirty.erase(pid)
		var cid: int = seats[pid]["cid"]
		if seats[pid]["kind"] != "human" or cid == 0:
			continue
		var view := view_of(pid)
		var ack: int = _ack.get(pid, 0)
		# nothing new is nothing sent: a deal between others shouldn't even be heard
		var h := [var_to_bytes(view), ack].hash()
		if h == _sent.get(pid, 0):
			continue
		_sent[pid] = h
		_send(cid, {"type": "view", "view": view, "ack": ack, "round": m.state.turn})


func view_of(pid: int) -> Dictionary:
	var src: Rules = plan.get(pid, m.rules)
	if not memory.has(pid):
		memory[pid] = {}
	return View.for_seat(src.s, pid, src, memory[pid], m.state.log_lines, m.state.log_who)


## Log lines that go to whoever saw the place: settle who that is.
func _settle_log() -> void:
	var fogs := {}
	var s := m.state
	for i in range(_log_done, s.log_who.size()):
		var who = s.log_who[i]
		if not who is Dictionary:
			continue
		var to: Array = who["to"].duplicate()
		for pid in seats.size():
			if seats[pid]["kind"] != "human" or to.has(pid):
				continue
			if not fogs.has(pid):
				fogs[pid] = View.sight(s, pid, memory.get(pid, {}).duplicate())
			if View.in_sight(s, fogs[pid], who["at"]):
				to.append(pid)
		s.log_who[i] = to
	_log_done = s.log_who.size()


# ------------------------------------------------------------------ orders
func _order(cid: int, pid: int, msg: Dictionary) -> void:
	var n: int = msg["n"] if msg.get("n") is int else 0
	var why := ""
	_ack[pid] = n
	if phase != "planning":
		why = "The round is resolving." if phase == "resolving" else "Not now."
	elif not _current(msg):
		why = "That round is over."
	elif seats[pid]["computer"] or not plan.has(pid):
		why = "The computer holds your seat."
	elif sealed.has(pid):
		why = "You have ended your turn: press Not ready first."
	elif not msg.get("kind") is String:
		why = "That is no order."
	else:
		var kind: String = msg["kind"]
		var shaped := Commands.shaped(kind, msg.get("args", {}))
		if shaped.is_empty():
			why = "That is no order."
		else:
			counts["ignored"] += shaped["ignored"]
			why = _do(pid, kind, shaped["args"])
	_dirty[pid] = true
	if why != "":
		counts["refused"] += 1
		_send(cid, {"type": "reply", "n": n, "ok": false, "why": why})


## Do it, or say why not.
func _do(pid: int, kind: String, args: Dictionary) -> String:
	var copy: Rules = plan[pid]
	var p: PlayerState = copy.s.players[pid]
	if p.pid != pid or not _sane(copy, pid, args):
		return "That order names something that isn't there."
	var no := "That order isn't possible now."
	if copy.has_v66_rules():
		match kind:
			"offer":
				var locked := _locked("offer")
				if locked != "":
					return locked
				args["offer"]["from"] = pid
				# the sender cannot count the other side's places: say why
				var why: String = copy.v66.pol.check_offer(args["offer"])
				if why != "":
					return why
			"answer":
				var locked := _locked("answer")
				if locked != "":
					return locked
				for o: Dictionary in m.state.offers:
					if o["id"] == args["id"] and o["to"] is int and o["to"] == pid and args["yes"]:
						var why: String = m.rules.v66.pol.check_offer(o, true)
						if why != "":
							return why
			"undo":
				return _undo(pid, int(args["index"]))
		if Commands.ANYTIME.has(kind):
			return "" if _act(pid, kind, args) else no
		return "" if copy.order(p, kind, args) else no
	match kind:
		"play":
			var card: String = args["card"]
			var action: String = args["action"]
			var arg: Dictionary = args.get("arg", {})
			args["arg"] = arg
			if not p.hand.has(card):
				return "You don't hold that card."
			var fits: bool = (card.begins_with("R:") and action in REGION_ACTIONS) or (card.begins_with("C:") and action == "card") \
				or (card.begins_with("I:") and action == "resolve")
			if not fits or not _sane_play(copy, p, card, action, arg):
				return no
			var why: String = copy.check_play(p, card, action, arg)["why"]
			if why != "":
				return why
		"offer":
			if not args["offer"]["to"] is int:
				return no
			args["offer"]["from"] = pid
			var why: String = _locked("offer")
			if why == "":
				why = copy.dip.check(args["offer"])
			if why != "":
				return why
		"answer":
			var why: String = _locked("answer")
			if why != "":
				return why
		"exchange":
			var why: String = copy.why_no_exchange(p, args["give"], args["get"])
			if why != "":
				return why
		"choice":
			if p.pending.is_empty() or args["index"] < -1:
				return no
	if Commands.ANYTIME.has(kind):
		return "" if _act(pid, kind, args) else no
	return "" if copy.order(p, kind, args) else no


## V6.6: strike out one of the seat's three orders and make its planning copy again. Returns why not, or "".
func _undo(pid: int, index: int) -> String:
	var log: Array = plan[pid].plan_log
	for i in range(log.size() - 1, -1, -1):
		if int(log[i].get("slot", -1)) != index:
			continue
		# cards once seen stay dealt: try it first
		var rest: Array = log.duplicate(true)
		rest.remove_at(i)
		var tried := _copy()
		for e: Dictionary in rest:
			tried.replay(e)
		var lost: bool = tried.lost_deal and not plan[pid].lost_deal
		tried.dispose()
		if lost:
			return "New cards were drawn on the strength of that order: it stays."
		log.remove_at(i)
		_rebuild(pid)
		return ""
	return "That order isn't possible now."


## Offers and answers close before a running clock does.
func _locked(kind: String) -> String:
	var left := INF
	if timer > 0:
		left = timer_left
	if last_left >= 0.0:
		left = minf(left, last_left)
	if left > float(Content.table("DIPLOMACY")[kind + "_lock"]):
		return ""
	return "Too late for a new offer." if kind == "offer" else "Too late to answer."


## Places and nations named in an order must exist.
func _sane(r: Rules, pid: int, v: Variant, key := "") -> bool:
	var s: GameState = r.s
	if v is Dictionary:
		for k in v:
			if not _sane(r, pid, v[k], k):
				return false
		return true
	if v is Array:
		return v.all(func(x): return _sane(r, pid, x, key))
	match key:
		"tid":
			return v == "" or s.T.has(v)
		"region", "rn":
			return v == "" or s.regions.has(v)
		"pid":
			return v >= 0 and v < s.players.size() and v != pid
		"kingdom":
			return s.minor_info.has(v) or s.minors.has(v)
		"against":
			return v >= 0 and v < s.players.size()
		"from":
			return v >= 0 and v < s.players.size()
		"to":
			# a nation in an offer; a sea or a territory in a fleet's orders
			return v >= 0 and v < s.players.size() if v is int else (s.T.has(v) or s.seas.has(v) or s.regions.has(v)
					or (r.has_v66_rules() and s.v66.get("free", {}).has(v)))
	return true


func _sane_play(r: Rules, p: PlayerState, card: String, action: String, arg: Dictionary) -> bool:
	for u in arg.get("units", []):
		if not Content.table("UNITS4").has(u):
			return false
	if arg.has("unit") and not Content.table("UNITS4").has(arg["unit"]):
		return false
	if card.begins_with("R:") and not r.s.regions.has(card.substr(2)):
		return false
	if action == "develop" and not arg.get("what", "") in ["plans", "fort", "rail"]:
		return false
	if action == "muster" and arg.get("units", []).is_empty():
		return false
	if arg.has("then"):
		var then: Dictionary = arg["then"]
		if not then.get("action", action) in REGION_ACTIONS or not _sane_play(r, p, card, then.get("action", action), then.get("arg", {})):
			return false
	return true


## Offers, answers and choices happen at once, on the real state; then every planning copy is made again from it.
func _act(pid: int, kind: String, args: Dictionary) -> bool:
	var copy: Rules = plan[pid]
	var real: PlayerState = m.state.players[pid]
	var mine: PlayerState = copy.s.players[pid]
	if kind == "choice":
		# a choice the real game isn't asking was made by this plan: it is an order like any other
		if real.pending.is_empty() or (not mine.pending.is_empty() and not Match.same_choice(mine.pending[0], real.pending[0])):
			return copy.order(mine, kind, args)
		if real.pending[0]["kind"] == "supply" and not mine.pending.is_empty():
			var kept := m.rules
			m.rules = copy
			m._real_rules = kept
			args = m._agreed_supply(mine, real, args)
			m.rules = kept
	if not m.rules.order(real, kind, args):
		return false
	_real_changed()
	return true


func _real_changed() -> void:
	_settle_log()
	for pid in plan.keys():
		_rebuild(pid)
	for pid in seats.size():
		_dirty[pid] = true
	m.plan_ahead()


## The planning copy again from the real state, with the seat's own orders done over on top.
func _rebuild(pid: int) -> void:
	var log: Array = plan[pid].plan_log
	plan[pid].dispose()
	var r := _copy()
	for e in log:
		if not r.replay(e):
			_send(seats[pid]["cid"], {"type": "notice", "kind": "order_dropped", "order": {"kind": e["kind"], "args": e["args"]},
				"text": "An order no longer works and was struck out: %s." % _describe(r, e)})
	plan[pid] = r


func _describe(r: Rules, e: Dictionary) -> String:
	if e["kind"] == "play":
		return "%s (%s)" % [Describe.card(r, r.s.players[e["pid"]], e["args"]["card"])["name"], e["args"]["action"]]
	if e["kind"] in ["card", "basic"]:
		return String(e["args"].get("card", "")).substr(2)
	return str(e["kind"])


# ------------------------------------------------------------------ the computer in a person's chair
## Hand a person's seat to the computer, or give it back. Returns why not, or "".
func set_computer(pid: int, on: bool) -> String:
	if m == null or pid < 0 or pid >= seats.size() or seats[pid]["kind"] != "human":
		return "There is no such player."
	if phase != "planning":
		return "Wait until the round has resolved."
	if seats[pid]["computer"] == on:
		return ""
	var p: PlayerState = m.state.players[pid]
	seats[pid]["computer"] = on
	p.is_cpu = on
	if on:
		sealed.erase(pid)
		_computer_takes(p)
		if plan.has(pid) and plan[pid].plan_log.is_empty():    # nothing drafted: the computer plans for itself
			plan[pid].dispose()
			plan.erase(pid)
	elif not plan.has(pid):
		plan[pid] = _copy()
	_real_changed()
	_send_lobby()
	_send_status(true)
	return ""


func _computer_takes(p: PlayerState) -> void:
	if m.rules.has_v66_rules():
		return          # no V6.6 computer players yet: the seat sits still
	if m.brain == null:
		m.brain = load(Match.BRAIN)
		m.rules.cpu_decider = Callable(m.brain, "decide")
		for pid in plan:
			plan[pid].cpu_decider = m.rules.cpu_decider
	p.personality = {"difficulty": seats[p.pid]["difficulty"], "public": m.brain.AGENDAS.get(p.focus, "")}
	p.memory.merge({"offered": {}, "fought": -99, "opinion": {}, "target": -1})
	m.brain.round_start(m.rules)
	# what was waiting for a person
	for i in 30:
		if p.pending.is_empty():
			break
		var ch: Dictionary = p.pending[0]
		var pick = m.brain.decide(m.rules, p, ch["kind"], ch["options"], ch["ctx"])
		if ch["kind"] == "supply":
			m.rules.resolve_choice(p, 0, pick if pick is Array else [])
		else:
			m.rules.resolve_choice(p, ch["options"].find(pick))
	for o in m.state.offers.duplicate():
		if o["to"] == p.pid and o["state"] == "open":
			m.rules.dip.cpu_answers(p.pid)
			break


# ------------------------------------------------------------------ saves
## The whole real state, secrets and all: it stays on the host.
func save_data() -> Dictionary:
	var s := m.state
	var state := {}
	for k in Snapshot.STATE_PROPS:
		state[k] = s.get(k)
	var players: Array = s.players.map(func(p):
		var o := {}
		for k in View.script_vars(p):
			o[k] = p.get(k)
		return o)
	return {"format": 1, "version": version, "content": content, "setup": setup, "q": m.rules.q, "state": state,
		"statics": View.statics(s), "rng": [s.rng.seed, s.rng.state], "players": players,
		"log": s.log_lines, "log_who": s.log_who, "memory": memory, "timer": timer, "last_clock": last_clock,
		"seats": seats.map(func(x): return x.merged({"cid": 0}, true))}


static func save_path(name: String, back := 0, game_edition := GameEdition.DEFAULT) -> String:
	return "%s/online_%s%s.save" % [GameEdition.save_dir(game_edition), name.validate_filename(), "" if back == 0 else ".%d" % back]


func save() -> void:
	if save_name == "" or m == null:
		return
	DirAccess.make_dir_recursive_absolute(GameEdition.save_dir(edition))
	var raw := var_to_bytes(save_data())
	var tmp := save_path(save_name, 0, edition) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save the game to %s" % tmp)
		return
	f.store_32(raw.size())
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_ZSTD))
	f.close()
	for back in range(KEEP_SAVES - 1, 0, -1):
		var previous := save_path(save_name, back - 1, edition)
		if FileAccess.file_exists(previous):
			DirAccess.rename_absolute(previous, save_path(save_name, back, edition))
	DirAccess.rename_absolute(tmp, save_path(save_name, 0, edition))


## Take a table up again from a save. Returns why not, or "".
func resume(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "There is no saved game there."
	var d = _read(path)
	if not d is Dictionary or d.get("format") != 1:
		return "That save is damaged."
	if GameEdition.saved_edition(d) != edition or d.get("content") not in [content, PRIOR_SAVE_CONTENT.get(edition, content)]:
		return "That game was saved with other cards and rules."
	setup = d["setup"].merged({"edition": edition}, true)
	seats = d["seats"]
	memory = d["memory"]
	timer = d["timer"]
	last_clock = d["last_clock"]
	var s := GameState.new()
	View.load_statics(s, d["statics"])
	for k in d["state"]:
		View._put(s, k, d["state"][k])
	for x in d["players"]:
		var p := PlayerState.new(x["pid"], x["civ"], x["focus"])
		for k in x:
			View._put(p, k, x[k])
		s.players.append(p)
	s.rng.seed = d["rng"][0]
	s.rng.state = d["rng"][1]
	s.log_lines.assign(d["log"])
	s.log_who = d["log_who"]
	m = Match.new()
	m.state = s
	m.rules = Rules.new(s)
	m.rules.q = d["q"].merged({"edition": edition}, true)
	m.rules.use_edition()
	if edition != GameEdition.V66 and s.players.any(func(p): return p.is_cpu):
		m.brain = load(Match.BRAIN)
		m.rules.cpu_decider = Callable(m.brain, "decide")
	m._round_started = true
	_log_done = s.log_who.size()
	phase = "over" if s.over else "planning"
	sealed = {}
	_drop_plans()
	for pid in seats.size():
		if seats[pid]["kind"] == "human" and not seats[pid]["computer"] and not s.over:
			plan[pid] = _copy()
	timer_left = float(timer) if timer > 0 else -1.0
	if waiting:
		phase = "lobby"
	elif not s.over:
		m.plan_ahead()
	return ""


## Who sat where in a saved game, for the list: {"round", "rounds", "seats": [{kind, name, civ, host}]}, or {}.
static func peek(path: String) -> Dictionary:
	var d = _read(path)
	if not d is Dictionary or d.get("format") != 1:
		return {}
	var seats_: Array = []
	for i in d["seats"].size():
		var x: Dictionary = d["seats"][i]
		seats_.append({"kind": x["kind"], "name": x["name"], "host": x["host"], "civ": d["players"][i]["civ"]})
	return {"round": d["state"]["turn"], "rounds": d["state"]["rounds"], "seats": seats_}


static func _read(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 12:
		return null
	var size := f.get_32()
	if size > 64 * 1024 * 1024:
		return null
	var raw := f.get_buffer(f.get_length() - 4).decompress(size, FileAccess.COMPRESSION_ZSTD)
	return bytes_to_var(raw) if raw.size() == size else null


func close() -> void:
	_drop_plans()
	if m != null:
		m.rules.dispose()
		m = null
	_conns = {}
	_cids = {}
