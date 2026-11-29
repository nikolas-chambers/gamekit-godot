extends Node

const PORT: int = 7654

var active := false
var host := false
var remote_transform := Vector3.ZERO
var remote_rotation := 0.0
var remote_seen := false
var remotes: Dictionary = {}

func host_game() -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err: int = peer.create_server(PORT, 4)
	if err != OK:
		return false
	multiplayer.multiplayer_peer = peer
	active = true
	host = true
	remote_seen = false
	return true

func join_game(address: String) -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err: int = peer.create_client(address, PORT)
	if err != OK:
		return false
	multiplayer.multiplayer_peer = peer
	active = true
	host = false
	remote_seen = false
	return true

func leave() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	active = false
	host = false
	remote_seen = false
	remotes.clear()

func local_ip() -> String:
	for address in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10."):
			return address
	return "127.0.0.1"

@rpc("any_peer", "unreliable")
func send_transform(pos: Vector3, rotation_y: float, player_class: String) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	remotes[sender] = {"pos": pos, "rot": rotation_y, "class": player_class}
	if sender == 1:
		remote_transform = pos
		remote_rotation = rotation_y
		remote_seen = true

@rpc("any_peer", "reliable")
func report_kill() -> void:
	if not multiplayer.is_server():
		return
	get_tree().call_group("zone", "remote_kill")

@rpc("authority", "reliable")
func sync_state(kill_count: int, gold_count: int, quest: int) -> void:
	get_tree().call_group("zone", "apply_net_state", kill_count, gold_count, quest)
