extends SceneTree

# Headless 2-peer ENetMultiplayerPeer integration test (run Host & Client in parallel).
# Usage: --headless --script res://Game/RiverVillage/TestENet.gd -- host|client

var mode := "host"
var peer: ENetMultiplayerPeer
var elapsed := 0.0
var done := false


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "client":
			mode = "client"

	peer = ENetMultiplayerPeer.new()
	if mode == "host":
		var err := peer.create_server(7778, 8)
		if err != OK:
			push_error("HOST_BIND_FAILED: " + str(err))
			quit(1)
			return
		get_multiplayer().multiplayer_peer = peer
		get_multiplayer().peer_connected.connect(_on_host_peer_connected)
		print("ENET_HOST_LISTENING:7778")
	else:
		var err := peer.create_client("127.0.0.1", 7778)
		if err != OK:
			push_error("CLIENT_CREATE_FAILED: " + str(err))
			quit(1)
			return
		get_multiplayer().multiplayer_peer = peer
		get_multiplayer().connected_to_server.connect(_on_client_connected)
		print("ENET_CLIENT_CONNECTING:7778")


func _on_host_peer_connected(pid: int) -> void:
	print("ENET_HOST_ACCEPTED_PEER:", pid)
	done = true
	quit(0)


func _on_client_connected() -> void:
	print("ENET_CLIENT_CONNECTED_ID:", get_multiplayer().get_unique_id())
	done = true
	quit(0)


func _process(delta: float) -> bool:
	elapsed += delta
	if elapsed > 8.0 and not done:
		push_error("ENET_TIMEOUT_" + mode.to_upper())
		quit(1)
		return true
	return false
