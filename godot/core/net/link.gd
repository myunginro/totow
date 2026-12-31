## How messages travel. A link carries plain Dictionaries between a server and its clients; poll() hands in what
## has arrived. PeerLink runs over any MultiplayerPeer (ENet today, Steam's later) as raw packets: no RPC, no
## relaying, no object decoding. LoopHub is the same inside one process, with delay and dropping for tests.
extends RefCounted

const Wire := preload("res://core/net/wire.gd")


class Link:
	signal received(peer: int, msg: Dictionary)
	signal connected(peer: int)
	signal disconnected(peer: int)

	var max_in := Wire.MAX_FROM_HOST
	var _asm := {}           # peer -> Assembler
	var _msg_id := 0

	func send(peer: int, msg: Dictionary) -> void:
		_msg_id += 1
		for piece in Wire.pack(msg, _msg_id):
			_put(peer, piece)

	func _put(_peer: int, _b: PackedByteArray) -> void:
		pass

	func _take(peer: int, b: PackedByteArray) -> void:
		if not _asm.has(peer):
			_asm[peer] = Wire.Assembler.new(max_in)
		var msg = _asm[peer].add(b)
		if msg != null:
			received.emit(peer, msg)

	func _gone(peer: int) -> void:
		_asm.erase(peer)
		disconnected.emit(peer)

	func poll(_delta: float) -> void:
		pass

	func drop(_peer: int) -> void:
		pass

	func close() -> void:
		pass


class PeerLink extends Link:
	var peer: MultiplayerPeer
	var is_server := false
	var _here := {}
	var _lost := false

	func _init(p: MultiplayerPeer, server: bool) -> void:
		peer = p
		is_server = server
		if server:
			max_in = Wire.MAX_FROM_CLIENT
		peer.peer_connected.connect(_on_connected)
		peer.peer_disconnected.connect(_on_disconnected)

	func _on_connected(id: int) -> void:
		_here[id] = true
		connected.emit(id)

	func _on_disconnected(id: int) -> void:
		if _here.erase(id):
			_gone(id)

	func _put(to: int, b: PackedByteArray) -> void:
		if not _here.has(to):
			return
		# a line can be down before we have been told
		if peer is ENetMultiplayerPeer:
			var p: ENetPacketPeer = (peer as ENetMultiplayerPeer).get_peer(to)
			if p == null or p.get_state() != ENetPacketPeer.STATE_CONNECTED:
				return
		peer.set_target_peer(to)
		peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
		peer.put_packet(b)

	func _down() -> bool:
		if peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
			return false
		if not is_server and not _lost:          # the connection never came up, or is lost
			_lost = true
			_here.clear()
			_gone(1)
		return true

	func poll(_delta: float) -> void:
		if peer == null or _down():
			return
		peer.poll()
		while peer != null and peer.get_available_packet_count() > 0:
			var from := peer.get_packet_peer()
			var b := peer.get_packet()
			if _here.has(from):
				_take(from, b)
		if peer != null:
			_down()

	func drop(id: int) -> void:
		if _here.has(id):
			peer.disconnect_peer(id)

	func close() -> void:
		if peer != null:
			peer.close()
		peer = null
		_here.clear()


## One end of a loopback.
class LoopEnd extends Link:
	var hub
	var id := 0              # the server is 1

	func _put(to: int, b: PackedByteArray) -> void:
		hub.carry(id, to, b)

	func drop(other: int) -> void:
		hub.cut(other if id == 1 else id)

	func close() -> void:
		if id != 1:
			hub.cut(id)


class LoopHub:
	var delay := 0.0
	var now := 0.0
	var server: LoopEnd
	var ends := {}           # id -> LoopEnd
	var _queue: Array = []   # [due, from, to, bytes or "up"/"down"]
	var _next := 2
	var bytes := 0           # carried, for measuring

	func _init(delay_s := 0.0) -> void:
		delay = delay_s
		server = LoopEnd.new()
		server.hub = self
		server.id = 1
		server.max_in = Wire.MAX_FROM_CLIENT

	## A new client end; the server hears of it on a later poll.
	func client() -> LoopEnd:
		var e := LoopEnd.new()
		e.hub = self
		e.id = _next
		_next += 1
		ends[e.id] = e
		_queue.append([now + delay, e.id, 1, "up"])
		_queue.append([now + delay, 1, e.id, "up"])
		return e

	func carry(from: int, to: int, b) -> void:
		if ends.has(from if from != 1 else to):
			bytes += b.size()
			_queue.append([now + delay, from, to, b])

	## The line to this client breaks: what was on its way is lost.
	func cut(id: int) -> void:
		if not ends.has(id):
			return
		var e: LoopEnd = ends[id]
		ends.erase(id)
		_queue = _queue.filter(func(q): return q[1] != id and q[2] != id)
		server._gone(id)
		e._gone(1)

	## Time passes, and what is due arrives.
	func poll(delta: float) -> void:
		now += delta
		while true:
			var i := -1
			for k in _queue.size():
				if _queue[k][0] <= now + 0.000001:
					i = k
					break
			if i < 0:
				return
			var q: Array = _queue[i]
			_queue.remove_at(i)
			var to: LoopEnd = server if q[2] == 1 else ends.get(q[2])
			if to == null:
				continue
			if q[3] is String:
				to.connected.emit(q[1])
			else:
				to._take(q[1], q[3])


static func enet_server(port: int, clients := 16) -> PeerLink:
	var p := ENetMultiplayerPeer.new()
	if p.create_server(port, clients) != OK:
		return null
	return PeerLink.new(p, true)


static func enet_client(address: String, port: int) -> PeerLink:
	var p := ENetMultiplayerPeer.new()
	if p.create_client(address, port) != OK:
		return null
	return PeerLink.new(p, false)
