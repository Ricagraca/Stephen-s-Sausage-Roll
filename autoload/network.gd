extends Node
## Owns the network connection. Other code calls host()/join() and listens
## to these signals, so nothing else needs to know about ENet.

signal peer_connected(id: int)
signal peer_disconnected(id: int)
signal connection_failed
## The other player left (either side). A client that loses the host gets this too.
signal session_lost
## Host only: a player asks to do an action. player is 0 (host) or 1 (the friend).
signal action_requested(player: int, action: String)
## Every peer: the host accepted the action, apply it.
signal action_confirmed(player: int, action: String)

const MAX_CLIENTS: int = 1  # Co-op: one host plus one friend.


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(session_lost.emit)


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


## True once host() or join() made a connection; false in single player.
func is_online() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer


## Closes the connection, so is_online() is false and host()/join() start fresh.
func leave() -> void:
	if is_online():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null


## Asks the host (peer 1) to do an action. The host calls this too, so both go one way.
func request_action(action: String) -> void:
	_receive_request.rpc_id(1, action)


## Host only: tells every peer, itself included, to apply an accepted action.
func confirm_action(player: int, action: String) -> void:
	_receive_confirm.rpc(player, action)


# "any_peer" = the client may call it. The player number comes from who sent it, never from
# the message, so a client cannot move the host's Stephen.
@rpc("any_peer", "call_local", "reliable")
func _receive_request(action: String) -> void:
	if not multiplayer.is_server():
		return
	var player: int = 0 if multiplayer.get_remote_sender_id() == 1 else 1
	action_requested.emit(player, action)


@rpc("authority", "call_local", "reliable")
func _receive_confirm(player: int, action: String) -> void:
	action_confirmed.emit(player, action)


func _on_peer_connected(id: int) -> void:
	print("Peer connected: %d (am I server? %s)" % [id, multiplayer.is_server()])
	peer_connected.emit(id)


func _on_peer_disconnected(id: int) -> void:
	print("Peer disconnected: %d" % id)
	peer_disconnected.emit(id)
	# On a client the lost host is reported by server_disconnected instead.
	if multiplayer.is_server():
		session_lost.emit()


func _on_connection_failed() -> void:
	# Without a peer, multiplayer falls back to offline mode for a clean retry.
	multiplayer.multiplayer_peer = null
	connection_failed.emit()
