extends Node

signal sync_status_changed(status: String)
signal peer_turn_received(sender_name: String, turn_num: int)

const DEFAULT_PORT: int = 8910

var is_connected_lan: bool = false
var is_host: bool = false
var peer_count: int = 0
var status_text: String = "Offline / Local"
var _peer: ENetMultiplayerPeer = null

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_ok)
	multiplayer.connection_failed.connect(_on_connected_fail)

func host_room(port: int = DEFAULT_PORT) -> bool:
	disconnect_lan()
	_peer = ENetMultiplayerPeer.new()
	var err: int = _peer.create_server(port, 8)
	if err != OK:
		status_text = "Host failed (port %d busy)" % port
		sync_status_changed.emit(status_text)
		return false
	multiplayer.multiplayer_peer = _peer
	is_connected_lan = true
	is_host = true
	peer_count = 1
	status_text = "Hosting Room on Port %d (1 player)" % port
	sync_status_changed.emit(status_text)
	return true

func join_room(ip: String, port: int = DEFAULT_PORT) -> bool:
	disconnect_lan()
	var clean_ip: String = ip.strip_edges()
	if clean_ip == "":
		clean_ip = "127.0.0.1"
	_peer = ENetMultiplayerPeer.new()
	var err: int = _peer.create_client(clean_ip, port)
	if err != OK:
		status_text = "Failed to connect to %s:%d" % [clean_ip, port]
		sync_status_changed.emit(status_text)
		return false
	multiplayer.multiplayer_peer = _peer
	is_host = false
	status_text = "Connecting to %s:%d..." % [clean_ip, port]
	sync_status_changed.emit(status_text)
	return true

func disconnect_lan() -> void:
	if _peer != null:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = null
	is_connected_lan = false
	is_host = false
	peer_count = 0
	status_text = "Disconnected (Local Save)"
	sync_status_changed.emit(status_text)

func _on_peer_connected(_id: int) -> void:
	peer_count += 1
	status_text = "Connected (%d players in room)" % peer_count
	sync_status_changed.emit(status_text)
	if is_host and GameState.is_in_campaign():
		broadcast_turn_state()

func _on_peer_disconnected(_id: int) -> void:
	peer_count = maxi(1, peer_count - 1)
	status_text = "Peer left (%d players in room)" % peer_count
	sync_status_changed.emit(status_text)

func _on_connected_ok() -> void:
	is_connected_lan = true
	peer_count = 2
	status_text = "Joined Friends Room!"
	sync_status_changed.emit(status_text)

func _on_connected_fail() -> void:
	disconnect_lan()
	status_text = "Connection failed — use Turn Code Sync"
	sync_status_changed.emit(status_text)

func broadcast_turn_state() -> void:
	if not is_connected_lan or not GameState.is_in_campaign():
		return
	var packet: String = export_turn_packet()
	_rpc_receive_turn.rpc(str(GameState.data.get("ruler_name", "Ally")), int(GameState.data.get("turn", 1)), packet)

@rpc("any_peer", "reliable")
func _rpc_receive_turn(sender: String, turn_num: int, packet: String) -> void:
	var ok: bool = import_turn_packet(packet)
	if ok:
		peer_turn_received.emit(sender, turn_num)
		GameState.toast_requested.emit("Synced Turn %d from %s!" % [turn_num, sender])

# === MOBILE-DATA ASYNCHRONOUS TURN-CODE SYNC (BASE64 PACKET) ===
func export_turn_packet() -> String:
	if not GameState.is_in_campaign():
		return ""
	var raw_json: String = JSON.stringify(GameState.data)
	var b64: String = Marshalls.utf8_to_base64(raw_json)
	return "DAWNFALL2:" + b64

func copy_turn_packet_to_clipboard() -> String:
	var pkt: String = export_turn_packet()
	if pkt != "":
		DisplayServer.clipboard_set(pkt)
	return pkt

func import_turn_packet(packet: String) -> bool:
	var txt: String = packet.strip_edges()
	if not txt.begins_with("DAWNFALL2:"):
		return false
	var b64: String = txt.substr(10)
	var decoded: String = Marshalls.base64_to_utf8(b64)
	if decoded == "":
		return false
	var parsed = JSON.parse_string(decoded)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("res") or not parsed.has("kingdom_name"):
		return false
	if GameState.is_in_campaign():
		parsed["slot_key"] = GameState.active_slot
		GameState.data = parsed
		GameState.save_active()
		GameState.season_changed.emit(int(GameState.data.get("season_index", 0)) % 4)
		GameState.state_changed.emit()
		return true
	return false
