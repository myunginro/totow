## A player's side of an online game. It is a Match, so ui/game.gd can use it as one. It holds only what the host
## sends this seat, and the orders go to the host (core/net/server.gd says why planning happens there). Orders that
## only draw arrows (march and the like) are also done here at once, so that nothing waits on the line.
##
## What the screens use of a Match (ui/game.gd, ui/panels, ui/alert*.gd, ui/app.gd), and what it means here:
##   state          this seat's view of the game, one object kept for the whole game, armies and fleets too
##   rules          Rules over that state: checks, legal plays, ledger, forecast, odds. New with every view
##   planning_pid   this seat while its orders are open, else -1
##   _real_rules    the same as rules (the log panel reads _real_rules.s.log_lines)
##   active()       this seat while it may give orders, else someone else ("Waiting for ...")
##   simultaneous   true          round_mode "ready": the host keeps the clocks
##   human_plans    pid -> true for those who have sealed (the "Ready 2/4" line)
##   humans_waiting()  every nation a person plays: the screen's own last-player clock must not run online
##   plan_seconds, last_player_clock   unused here; see timer_left, last_left
## Never used online: next_turn, act_now, run_cpus, cpu_turn, start_round, finish_round, begin_plan, submit_plan.
extends "res://core/match.gd"

const Wire := preload("res://core/net/wire.gd")
const View := preload("res://core/net/view.gd")

signal changed                      # a new view, or an order done here: redraw
signal started                      # the first view of a game has come
signal lobby_changed
signal status_changed
signal notice(text: String)         # "an order no longer works", a refusal
signal refused(why: String)         # an order was turned down
signal failed(why: String)          # refused at the door, or the line is gone
signal welcomed
signal order_refused(order: Dictionary, why: String)   # one of `waiting`
signal host_left                    # the host closed the table

## The orders that take a card from the hand (V6.6 has "card" and "basic").
const CARD_ORDERS := ["play", "card", "basic"]
## Done here at once as well: they change nothing but the seat's own orders, and need no secret.
const PREDICT := ["march", "hold", "entrench", "sail", "mission", "priority"]

var link
var name := "Player"
var token := ""
var seat := -1
var is_host := false
var lobby := {"seats": [], "peers": {}}
var phase := "lobby"
var sealed: Array = []
var missing: Array = []
var computer: Array = []
var paused := false
var timer := 0                      # seconds a round, 0 off
var timer_left := -1.0
var last_left := -1.0
var version := Wire.VERSION
var content := ""
var game_setup := {}
var views := 0                      # how many have come
var unacked: Array = []             # orders drawn at once and not yet answered: {"n", "kind", "args"}
var waiting: Array = []             # every order sent and not yet answered, the same shape
var round_no := 0                   # the round the host is in, by its last word
var cut := false                    # the line is down (core/net.gd is trying again)
var line_gone := false              # the last `failed` was the line, not a refusal

var _n := 0
var _statics := {}
var _q := {}
var _seal_wish = null               # true or false while a seal or unseal is on its way
var _resuming := false


func _init(edition := GameEdition.DEFAULT) -> void:
	version = GameEdition.format_for(edition)
	Content.load_all()
	content = Wire.content_hash(GameEdition.normalize(edition))


## `l` is a link to the host, which is peer 1 on it.
func open(l, player_name: String, seat_token := "") -> void:
	link = l
	name = player_name
	token = seat_token
	link.connected.connect(func(_peer): say({"type": "hello", "version": version, "content": content, "name": name, "token": token}))
	link.received.connect(func(_peer, msg): _receive(msg))
	var mine: int = l.get_instance_id()       # the lambda must not hold the line it hangs on
	link.disconnected.connect(func(_peer):
		if link != null and link.get_instance_id() == mine:      # not our own hanging up, nor an old line
			line_gone = true
			failed.emit("The line to the host is gone."))


## Take up the same seat on a new line. The state and the screens' hold on it stay.
func reopen(l) -> void:
	var old = link
	link = null
	if old != null:
		old.close()
	line_gone = false
	_resuming = state != null
	open(l, name, token)


func say(msg: Dictionary) -> void:
	if link != null:
		link.send(1, msg)


## Count the clocks down between the host's words.
func tick(delta: float) -> void:
	if phase == "planning" and not paused:
		if timer_left > 0.0:
			timer_left = maxf(0.0, timer_left - delta)
		if last_left > 0.0:
			last_left = maxf(0.0, last_left - delta)


func _receive(msg: Dictionary) -> void:
	match msg.get("type", ""):
		"welcome":
			cut = false
			seat = msg["seat"]
			token = msg["token"]
			is_host = msg["host"]
			welcomed.emit()
		"refused":
			line_gone = false
			failed.emit(msg["why"])
		"lobby":
			lobby = msg["lobby"]
			lobby_changed.emit()
		"start":
			seat = msg["seat"]
			_statics = msg["statics"]
			_q = msg["q"]
			game_setup = msg["setup"]
			if not _resuming:
				state = null
			_resuming = false
			views = 0
			unacked = []
			waiting = []
			_seal_wish = null
		"view":
			_view(msg)
		"status":
			var d: Dictionary = msg["status"]
			var was := [planning_pid, sealed.has(seat), phase]
			if _seal_wish != null and (d["round"] != round_no or d["phase"] != "planning" or d["sealed"].has(seat) == _seal_wish):
				_seal_wish = null
			round_no = d["round"]
			phase = d["phase"]
			sealed = d["sealed"]
			if _seal_wish != null:
				sealed = sealed.filter(func(x): return x != seat) + ([seat] if _seal_wish else [])
			missing = d["missing"]
			computer = d["computer"]
			paused = d["paused"]
			timer = d["timer"]
			timer_left = d["timer_left"]
			last_left = d["last_left"]
			_planning_changed()
			status_changed.emit()
			# the screen is only rebuilt when its own orders are touched
			if state != null and was != [planning_pid, sealed.has(seat), phase]:
				changed.emit()
		"reply":
			var mine: Array = waiting.filter(func(o): return o["n"] == msg["n"])
			unacked = unacked.filter(func(o): return o["n"] != msg["n"])
			waiting = waiting.filter(func(o): return o["n"] != msg["n"])
			if not msg["ok"]:
				if not mine.is_empty():
					order_refused.emit(mine[0], msg["why"])
				refused.emit(msg["why"])
				notice.emit(msg["why"])
				if state != null:
					changed.emit()
		"notice":
			if msg.get("kind", "") == "refused" and _seal_wish != null:
				_seal_wish = null
				sealed = sealed.filter(func(x): return x != seat)
				_planning_changed()
				status_changed.emit()
				changed.emit()
			notice.emit(msg["text"])
		"closing":
			host_left.emit()


func _view(msg: Dictionary) -> void:
	var first := state == null
	state = View.to_state(msg["view"], _statics, state)
	_new_rules()
	unacked = unacked.filter(func(o): return o["n"] > msg["ack"])
	waiting = waiting.filter(func(o): return o["n"] > msg["ack"])
	for o in unacked:
		_predict(o)
	views += 1
	_planning_changed()
	if first:
		started.emit()
	changed.emit()


func _new_rules() -> void:
	if rules != null:
		rules.dispose()
	rules = Rules.new(state)
	rules.q = _q.duplicate(true)
	rules.use_edition()
	rules.planning = true
	_real_rules = rules


func _predict(o: Dictionary) -> void:
	rules.order(state.players[seat], o["kind"], o["args"].duplicate(true))


func can_order() -> bool:
	return state != null and phase == "planning" and not cut and not state.over and seat >= 0 and not sealed.has(seat) \
		and (round_no == 0 or state.turn == round_no) \
		and not computer.has(seat) and not state.owned(seat).is_empty()


func _planning_changed() -> void:
	planning_pid = seat if can_order() else -1
	human_plans = {}
	for pid in sealed:
		human_plans[pid] = true
	simultaneous = true
	round_mode = "ready"


## A command as the screens give it ({"type": kind, ...args}).
func send(cmd: Dictionary) -> bool:
	var args := cmd.duplicate(true)
	var kind: String = args.get("type", "")
	args.erase("type")
	if kind == "end_turn":
		return seal()
	if not can_order():
		var why := "You have ended your turn: press Not ready first." if sealed.has(seat) else "Not now."
		refused.emit(why)
		notice.emit(why)
		return false
	if not kind in PREDICT and sent_already(kind, args):
		return false
	_n += 1
	say({"type": "order", "n": _n, "kind": kind, "args": args, "round": state.turn})
	var o := {"n": _n, "kind": kind, "args": args}
	waiting.append(o)
	if kind in PREDICT:
		unacked.append(o)
		_predict(o)
	changed.emit()
	return true


## Would this be the same order twice? One answer to a choice at a time, and a card only as often as it is held.
func sent_already(kind: String, args: Dictionary) -> bool:
	if kind == "choice":
		return is_waiting("choice")
	if CARD_ORDERS.has(kind):
		var card: String = args.get("card", "")
		return cards_sent().count(card) >= state.players[seat].hand.count(card)
	return waiting.any(func(o): return o["kind"] == kind and str(o["args"]) == str(args))


func is_waiting(kind: String) -> bool:
	return waiting.any(func(o): return o["kind"] == kind)


## The cards whose play the host has not answered.
func cards_sent() -> Array:
	return waiting.filter(func(o): return CARD_ORDERS.has(o["kind"])).map(func(o): return o["args"].get("card", ""))


func seal() -> bool:
	if not can_order():
		return false
	say({"type": "seal", "round": state.turn})
	_seal_wish = true
	sealed = sealed + [seat]
	_planning_changed()
	changed.emit()
	return true


func unseal() -> void:
	say({"type": "unseal", "round": state.turn if state != null else 0})
	_seal_wish = false
	sealed = sealed.filter(func(x): return x != seat)
	_planning_changed()
	changed.emit()


func active() -> PlayerState:
	if state == null:
		return null
	if can_order():
		return state.players[seat]
	for p in state.players:
		if p.pid != seat and not p.is_cpu and not sealed.has(p.pid):
			return p
	return state.players[0 if seat != 0 else 1]


func humans_waiting() -> Array:
	return [] if state == null else state.players.filter(func(p): return not p.is_cpu).map(func(p): return p.pid)


## The line is down: nothing more can be ordered, and what was on its way is lost.
func line_cut() -> void:
	cut = true
	waiting = []
	unacked = []
	_seal_wish = null
	_planning_changed()


func close() -> void:
	var l = link
	link = null
	if l != null:
		l.close()
