extends Node
## LAN multiplayer over ENet on the local Wi-Fi hotspot. No internet, no accounts.
## Host opens a room with a 4-digit code; guests either pick a discovered room or type
## the host's IP and code by hand when the hotspot blocks broadcast.

signal state_changed(state: String)
signal room_found(code: String, ip: String, room_name: String)
signal roster_changed(players: Dictionary)

enum State { OFFLINE, HOSTING, JOINING, CONNECTED }

const BASE_PORT := 42000
const DISCOVERY_PORT := 4242
const MAX_PLAYERS := 4

var state: State = State.OFFLINE
var room_code := ""
var room_name := ""
var players: Dictionary = {}

var _peer: ENetMultiplayerPeer
var _udp: PacketPeerUDP
var _beacon_t := 0.0

func is_available() -> bool:
	return true

func note() -> String:
	match state:
		State.HOSTING: return "Hosting room %s on port %d. Others join with this code." % [room_code, port_for(room_code)]
		State.CONNECTED: return "Connected. %d player(s) in the room." % maxi(players.size(), 1)
		State.JOINING: return "Connecting..."
		_: return "Offline. Host a room or join one on the same Wi-Fi."

func port_for(code: String) -> int:
	return BASE_PORT + int(code)

func make_code() -> String:
	return "%04d" % (1000 + randi() % 9000)

func host_room(name: String = "LightKhel") -> bool:
	leave()
	room_code = make_code()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lan-code="):
			room_code = a.substr(11)
	room_name = name
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(port_for(room_code), MAX_PLAYERS - 1)
	if err != OK:
		room_code = ""
		_peer = null
		state = State.OFFLINE
		state_changed.emit("offline")
		return false
	multiplayer.multiplayer_peer = _peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	players = {1: ProfileManager.player_name()}
	state = State.HOSTING
	_open_beacon()
	state_changed.emit("hosting")
	roster_changed.emit(players)
	return true

func join_ip(ip: String, code: String) -> bool:
	leave()
	if ip.strip_edges() == "" or code.strip_edges().length() != 4:
		return false
	room_code = code.strip_edges()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(ip.strip_edges(), port_for(room_code))
	if err != OK:
		_peer = null
		state = State.OFFLINE
		state_changed.emit("offline")
		return false
	multiplayer.multiplayer_peer = _peer
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	state = State.JOINING
	state_changed.emit("joining")
	return true

func leave() -> void:
	if _peer != null:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = null
	if _udp != null:
		_udp.close()
		_udp = null
	state = State.OFFLINE
	players.clear()
	state_changed.emit("offline")

func _open_beacon() -> void:
	_udp = PacketPeerUDP.new()
	_udp.set_broadcast_enabled(true)
	if _udp.bind(DISCOVERY_PORT) != OK:
		_udp.close()
		_udp = null

func start_discovery() -> void:
	if _udp == null:
		_udp = PacketPeerUDP.new()
		_udp.set_broadcast_enabled(true)
		if _udp.bind(DISCOVERY_PORT) != OK:
			_udp.close()
			_udp = null

func _process(delta: float) -> void:
	if _udp == null:
		return
	if state == State.HOSTING:
		_beacon_t -= delta
		if _beacon_t <= 0.0:
			_beacon_t = 1.0
			var msg := "LK|%s|%s" % [room_code, room_name]
			_udp.set_dest_address("255.255.255.255", DISCOVERY_PORT)
			_udp.put_packet(msg.to_utf8_buffer())
	elif state == State.OFFLINE or state == State.JOINING:
		while _udp.get_available_packet_count() > 0:
			var pkt := _udp.get_packet()
			var txt := pkt.get_string_from_utf8()
			var parts := txt.split("|")
			if parts.size() >= 3 and parts[0] == "LK":
				room_found.emit(parts[1], _udp.get_packet_ip(), parts[2])

func _on_peer_connected(id: int) -> void:
	print("LAN_TEST peer_connected id=%d players=%d" % [id, players.size() + 1])
	players[id] = "Player %d" % id
	state = State.CONNECTED
	state_changed.emit("connected")
	roster_changed.emit(players)

func _on_peer_disconnected(id: int) -> void:
	players.erase(id)
	roster_changed.emit(players)

func _on_connected() -> void:
	print("LAN_TEST client_connected state=connected")
	state = State.CONNECTED
	state_changed.emit("connected")

func _on_connection_failed() -> void:
	state = State.OFFLINE
	state_changed.emit("offline")
