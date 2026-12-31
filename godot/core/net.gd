## Online play, as the screens see it. The host runs the game (core/net/server.gd) and every player, the host's
## own too, is a client of it (core/net/client.gd); the host's client talks to it over a loopback, the others over
## ENet (core/net/link.gd; Steam's peer can take its place there). See context/docs/multiplayer.md.
## Poll it every frame.
class_name Net
extends RefCounted

const Server := preload("res://core/net/server.gd")
const Client := preload("res://core/net/client.gd")
const Link := preload("res://core/net/link.gd")

signal lobby_changed
signal started(setup: Dictionary)     # the game has begun (or been rejoined): client is a Match
signal changed                        # the view or an order changed: redraw
signal status(text: String)           # for a status line
signal round_status                   # who has sealed or is missing, the clocks, pause
signal notice(text: String)           # refusals, and orders that no longer work

signal join_failed(why: String)       # refused at the door, or no host there
signal removed(why: String)           # turned out again by the host
signal line_lost                      # a game in progress: trying again
signal line_back
signal gave_up                        # could not get back
signal host_left

const DEFAULT_PORT := 24680
const TOKENS := "user://online.cfg"   # the seats one holds, by address

var edition := GameEdition.DEFAULT
var online := false
var is_host := false
var my_name := "Player"
var lobby := {"seats": [], "peers": {}}
var server = null                     # core/net/server.gd, on the host
var client = null                     # core/net/client.gd
var port := DEFAULT_PORT

var _hub = null                       # the host's own line
var _wire = null                      # the ENet line
var _where := ""
var token_file := TOKENS

var connecting := false               # joining, not yet seated
var lost := false                     # the line dropped in a game and is being tried again
var connect_timeout := 8.0
var retry_every := 3.0
var give_up_after := 120.0
var _dial := Callable()               # a new line to the same host
var _waited := 0.0                    # connecting, or lost
var _retry := 0.0
var _ends: Array = []                 # what to do once the lines have been read: Callables


## Host a new table. `save` names the save file ("" = by the date).
func host(at_port: int, setup: Dictionary, name: String = "Host", save := "") -> Error:
	leave()
	var line = _listen(at_port)
	if line == null:
		return ERR_CANT_CREATE
	var s := Server.new(edition)
	s.open(setup)
	s.save_name = save if save != "" else Time.get_datetime_string_from_system().replace(":", "-")
	_serve(s, line, at_port, name, "")
	return OK


## Host a saved table again (a name from saves()). The others join as before and get their seats back. With
## `wait` the table waits in the lobby until start_game().
func resume(at_port: int, save: String, name: String = "Host", wait := false) -> String:
	leave()
	var s := Server.new(edition)
	s.waiting = wait
	var why := s.resume(Server.save_path(save, 0, edition))
	if why != "":
		return why
	var line = _listen(at_port)
	if line == null:
		s.close()
		return port_message(at_port)
	s.save_name = save
	var mine := ""
	for x in s.seats:
		if x["host"]:
			mine = x["token"]
	_serve(s, line, at_port, name, mine)
	return ""


## Is the port free? Looked at first, so that a taken one is a plain answer and not an engine error.
static func _listen(at_port: int):
	var probe := PacketPeerUDP.new()
	var free := probe.bind(at_port) == OK
	probe.close()
	return Link.enet_server(at_port) if free else null


static func port_message(at_port: int) -> String:
	return "Port %d can't be opened: it is probably in use. Try another one." % at_port


## This computer's addresses on the local network (private IPv4), to tell friends.
static func local_addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		var p: PackedStringArray = a.split(".")
		if p.size() != 4 or a.contains(":"):
			continue
		var second := int(p[1])
		if p[0] == "10" or (p[0] == "192" and second == 168) or (p[0] == "172" and second >= 16 and second <= 31):
			out.append(a)
	return out


static func saves(game_edition := GameEdition.DEFAULT) -> Array:
	var out: Array = []
	var d := DirAccess.open(GameEdition.save_dir(game_edition))
	if d != null:
		for f in d.get_files():
			if f.begins_with("online_") and f.ends_with(".save") and not f.trim_suffix(".save").get_extension().is_valid_int():
				out.append(f.trim_prefix("online_").trim_suffix(".save"))
	out.sort()
	return out


func _serve(s, line, at_port: int, name: String, token: String) -> void:
	server = s
	_wire = line
	_hub = Link.LoopHub.new()
	server.add_link(_hub.server, true)
	server.add_link(_wire, false)
	online = true
	is_host = true
	port = at_port
	my_name = name
	_open_client(_hub.client(), name, token)
	status.emit("Hosting on port %d" % at_port)


func join(address: String, at_port: int, name: String = "Player") -> Error:
	return join_line(func(): return Link.enet_client(address, at_port), "%s:%d" % [address, at_port], name, at_port)


## Join over whatever `dial` returns (a new link each time it is asked). Tests pass a loopback; Steam will pass its own.
func join_line(dial: Callable, where: String, name: String = "Player", at_port: int = DEFAULT_PORT) -> Error:
	leave()
	var line = dial.call()
	if line == null:
		return ERR_CANT_CONNECT
	_dial = dial
	_wire = line
	online = true
	is_host = false
	connecting = true
	_waited = 0.0
	port = at_port
	my_name = name
	_where = where
	var cf := ConfigFile.new()
	cf.load(token_file)
	var original: Variant = cf.get_value("tokens", _where + "|" + name, cf.get_value("tokens", _where, ""))
	_open_client(line, name, str(cf.get_value("tokens", _seat_key(), original)))
	status.emit("Connecting to %s" % _where)
	return OK


func _seat_key() -> String:
	return "%s|%s|%s" % [edition, _where, my_name]


func _open_client(line, name: String, token: String) -> void:
	client = Client.new(server.edition if is_host else edition)
	client.lobby_changed.connect(func():
		lobby = client.lobby
		lobby_changed.emit())
	client.welcomed.connect(func():
		connecting = false
		if lost:
			lost = false
			line_back.emit()
		if not is_host:
			var cf := ConfigFile.new()
			cf.load(token_file)
			cf.set_value("tokens", _seat_key(), client.token)
			cf.save(token_file)
			status.emit("At the table, seat %d" % (client.seat + 1)))
	client.started.connect(func(): started.emit(client.game_setup))
	client.changed.connect(func(): changed.emit())
	client.status_changed.connect(func(): round_status.emit())
	client.notice.connect(func(t):
		notice.emit(t)
		status.emit(t))
	client.failed.connect(func(why):
		status.emit(why)
		notice.emit(why)
		var c = client
		_ends.append(func():
			if client == c:
				_failed(c, why)))
	client.host_left.connect(func():
		var c = client
		_ends.append(func():
			if client == c:
				_hang_up()
				host_left.emit()))
	client.open(line, name, token)


## The client's line is gone, or the host turned it away.
func _failed(c, why: String) -> void:
	var playing: bool = c.state != null
	if connecting:
		leave()
		join_failed.emit("Can't reach the host." if c.line_gone else why)
	elif not c.line_gone:
		if playing:
			_hang_up()
		else:
			leave()
		removed.emit(why)
	elif playing and not is_host:
		if not lost:
			lost = true
			_waited = 0.0
			_retry = 0.0
			c.line_cut()
			line_lost.emit()
	else:
		leave()
		join_failed.emit(why)


## Stop talking, but keep the client: the game screen still shows its state.
func _hang_up() -> void:
	lost = false
	connecting = false
	if client != null:
		client.line_cut()
		client.close()
	if _wire != null:
		_wire.close()
	_wire = null


func leave() -> void:
	connecting = false
	lost = false
	_ends = []
	if is_host and server != null and _wire != null:
		server.goodbye()
		_wire.poll(0.0)
	if client != null:
		client.close()
	if _wire != null:
		_wire.close()
	if server != null:
		server.close()
	server = null
	client = null
	_wire = null
	_hub = null
	online = false
	is_host = false
	lobby = {"seats": [], "peers": {}}


func poll(delta: float) -> void:
	if not online:
		return
	if is_host:
		_hub.poll(delta)
		if _wire != null:
			_wire.poll(delta)
		if server != null:
			server.tick(delta)
	elif _wire != null:
		_wire.poll(delta)
	while not _ends.is_empty():
		_ends.pop_front().call()
	if client != null:
		client.tick(delta)
	if connecting:
		_waited += delta
		if _waited >= connect_timeout:
			leave()
			join_failed.emit("Can't reach the host. Check the address and port, and that the host has opened the table.")
	elif lost:
		_waited += delta
		_retry -= delta
		if _waited >= give_up_after:
			_hang_up()
			gave_up.emit()
		elif _retry <= 0.0:
			_retry = retry_every
			if _wire != null:
				_wire.close()
			_wire = _dial.call()
			if _wire != null:
				client.reopen(_wire)


func my_seats() -> Array:
	return [client.seat] if client != null and client.seat >= 0 else []


# ------------------------------------------------------------------ what a screen can ask for
func request_seat(seat: int, kind: String, difficulty: String = "normal") -> void:
	if client != null:
		client.say({"type": "seat", "seat": seat, "kind": kind, "difficulty": difficulty})


func start_game() -> void:
	if is_host and client != null:
		client.say({"type": "start"})


func unseal() -> void:
	if client != null:
		client.unseal()


func pause(on: bool) -> void:
	if client != null:
		client.say({"type": "pause", "on": on})


func set_timer(seconds: int) -> void:
	if client != null:
		client.say({"type": "timer", "seconds": seconds})


## The host gives a seat to the computer or back; a player may take their own back.
func set_computer(seat: int, on: bool) -> void:
	if client != null:
		client.say({"type": "computer", "seat": seat, "on": on})
