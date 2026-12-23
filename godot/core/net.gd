## Lockstep multiplayer over ENet.
## The host owns the lobby and the order of commands: a client sends a command to the host, the host stamps it with
## a sequence number and broadcasts it, and every peer (host included) applies it to its own copy of the game.
## CPU seats are played locally by every peer: same seed, same commands, same game. After each round the host sends
## a hash of its state; a peer that disagrees asks for the command log and replays it.
class_name Net
extends Node

signal lobby_changed
signal started(setup: Dictionary)
signal command_delivered(seq: int, pid: int, cmd: Dictionary)
signal desync(turn: int)
signal status(text: String)

const DEFAULT_PORT := 24680
var online := false
var is_host := false
var my_name := "Player"
var lobby := {"seats": [], "peers": {}}   # seats: [{kind: human|cpu, peer: id, difficulty}], peers: {id: name}
var seq := 0
var log: Array = []                        # [seq, pid, cmd]
var peer: ENetMultiplayerPeer


func host(port: int, setup: Dictionary, name: String = "Host") -> Error:
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 8)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	online = true
	is_host = true
	my_name = name
	seq = 0
	log.clear()
	lobby = {"setup": setup, "seats": [], "peers": {1: name}}
	for i in int(setup.get("seats", 6)):
		lobby["seats"].append({"kind": "human" if i == 0 else "cpu", "peer": 1 if i == 0 else 0, "difficulty": setup.get("difficulty", "normal")})
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	status.emit("Hosting on port %d" % port)
	lobby_changed.emit()
	return OK


func join(address: String, port: int, name: String = "Player") -> Error:
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	online = true
	is_host = false
	my_name = name
	multiplayer.connected_to_server.connect(func(): rpc_id(1, "hello", my_name))
	multiplayer.server_disconnected.connect(func(): status.emit("Disconnected from host"))
	status.emit("Connecting to %s:%d" % [address, port])
	return OK


func leave() -> void:
	if peer:
		peer.close()
	multiplayer.multiplayer_peer = null
	online = false
	is_host = false


func my_seats() -> Array:
	var me := multiplayer.get_unique_id() if online else 1
	var out: Array = []
	for i in lobby["seats"].size():
		if lobby["seats"][i]["kind"] == "human" and int(lobby["seats"][i]["peer"]) == me:
			out.append(i)
	return out


# ------------------------------------------------------------------ lobby
func _on_peer_connected(id: int) -> void:
	status.emit("Peer %d connected" % id)


func _on_peer_disconnected(id: int) -> void:
	lobby["peers"].erase(id)
	for s in lobby["seats"]:
		if int(s["peer"]) == id:
			s["kind"] = "cpu"
			s["peer"] = 0
	rpc("sync_lobby", lobby)


@rpc("any_peer", "reliable")
func hello(name: String) -> void:
	if not is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	lobby["peers"][id] = name
	for s in lobby["seats"]:            # take the first free CPU seat
		if s["kind"] == "cpu" and int(s["peer"]) == 0:
			s["kind"] = "human"
			s["peer"] = id
			break
	rpc("sync_lobby", lobby)


@rpc("any_peer", "reliable")
func request_seat(seat: int, kind: String, difficulty: String = "normal") -> void:
	if not is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	if id == 0:
		id = 1
	var st: Dictionary = lobby["seats"][seat]
	if kind == "human" and (st["kind"] == "cpu" or int(st["peer"]) == id):
		for s in lobby["seats"]:
			if int(s["peer"]) == id:
				s["kind"] = "cpu"
				s["peer"] = 0
		st["kind"] = "human"
		st["peer"] = id
	elif kind == "cpu" and (id == 1 or int(st["peer"]) == id):
		st["kind"] = "cpu"
		st["peer"] = 0
		st["difficulty"] = difficulty
	rpc("sync_lobby", lobby)


@rpc("authority", "call_local", "reliable")
func sync_lobby(l: Dictionary) -> void:
	lobby = l
	lobby_changed.emit()


func start_game() -> void:
	if not is_host:
		return
	var setup: Dictionary = lobby["setup"].duplicate(true)
	setup["seat_kinds"] = lobby["seats"]
	rpc("begin", setup)


@rpc("authority", "call_local", "reliable")
func begin(setup: Dictionary) -> void:
	seq = 0
	log.clear()
	started.emit(setup)


# ------------------------------------------------------------------ commands
func send(pid: int, cmd: Dictionary) -> void:
	if not online:
		command_delivered.emit(seq, pid, cmd)
		seq += 1
		return
	if is_host:
		_stamp(1, pid, cmd)
	else:
		rpc_id(1, "submit", pid, cmd)


@rpc("any_peer", "reliable")
func submit(pid: int, cmd: Dictionary) -> void:
	if is_host:
		_stamp(multiplayer.get_remote_sender_id(), pid, cmd)


func _stamp(sender: int, pid: int, cmd: Dictionary) -> void:
	var st: Dictionary = lobby["seats"][pid]
	if st["kind"] != "human" or int(st["peer"]) != sender:
		return                                       # you may only act for your own seat
	rpc("deliver", seq, pid, cmd)
	seq += 1


@rpc("authority", "call_local", "reliable")
func deliver(n: int, pid: int, cmd: Dictionary) -> void:
	log.append([n, pid, cmd])
	command_delivered.emit(n, pid, cmd)


func send_hash(turn: int, h: int) -> void:
	if online and is_host:
		rpc("check_hash", turn, h)


@rpc("authority", "reliable")
func check_hash(turn: int, h: int) -> void:
	if App.state_hash() != h and App.current_turn() == turn:
		desync.emit(turn)
		rpc_id(1, "request_log")


@rpc("any_peer", "reliable")
func request_log() -> void:
	if is_host:
		rpc_id(multiplayer.get_remote_sender_id(), "receive_log", log)


@rpc("authority", "reliable")
func receive_log(l: Array) -> void:
	log = l
	App.replay(l)
