extends Node
## Owns the network connection. Other code calls host()/join() and listens
## to these signals, so nothing else needs to know about ENet.

signal peer_connected(id: int)
signal peer_disconnected(id: int)
signal connection_failed

const MAX_CLIENTS: int = 1  # Co-op: one host plus one friend.


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(_on_connection_failed)


func host(port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, MAX_CLIENTS)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	print("Hosting on port %d, my id: %d" % [port, multiplayer.get_unique_id()])
	return OK


func join(address: String, port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	print("Joining %s:%d, my id: %d" % [address, port, multiplayer.get_unique_id()])
	return OK


func _on_peer_connected(id: int) -> void:
	print("Peer connected: %d (am I server? %s)" % [id, multiplayer.is_server()])
	peer_connected.emit(id)


func _on_peer_disconnected(id: int) -> void:
	print("Peer disconnected: %d" % id)
	peer_disconnected.emit(id)


func _on_connection_failed() -> void:
	# Without a peer, multiplayer falls back to offline mode for a clean retry.
	multiplayer.multiplayer_peer = null
	connection_failed.emit()
