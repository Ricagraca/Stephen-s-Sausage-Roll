extends Node
## Run: godot --headless --path . res://tests/test_network_sync.tscn
## US-65: a real host and client over localhost, in one process. Each gets its own branch of
## the tree with its own MultiplayerAPI, and both run the real Network script and rules.

const PORT: int = 7790
const LEVEL: String = "SF.P\n...."

var _grid: Grid
var _states: Array[Dictionary] = []  # 0 = the host's copy, 1 = the client's
var _peers: Array[Node] = []


func _ready() -> void:
	var level: LevelLoader = LevelLoader.parse(LEVEL)
	_grid = level.grid
	for side: String in ["Host", "Client"]:
		_add_peer(side, level.initial_state())
	_peers[0].host(PORT)
	_peers[0].action_requested.connect(_validate)
	_peers[1].join("127.0.0.1", PORT)
	await _peers[0].peer_connected  # The host connects last: it now knows the client.
	# Host steps, client walks down, client is blocked (map edge), host turns.
	for move: Array in [[0, "forward"], [1, "down"], [1, "down"], [0, "turn_left"]]:
		_peers[move[0]].request_action(move[1])
		await get_tree().create_timer(0.2).timeout
	var ok: bool = _states[0] == _states[1]
	ok = ok and _states[0]["pos"] == Vector2i(1, 0) and _states[0]["partner"] == Vector2i(3, 1)
	print(("PASS " if ok else "FAIL ") + "host and client stay in sync: " + str(_states))
	get_tree().quit(0 if ok else 1)


func _add_peer(side: String, state: Dictionary) -> void:
	var branch := Node.new()
	branch.name = side
	add_child(branch)
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), branch.get_path())
	var peer: Node = preload("res://autoload/network.gd").new()
	peer.name = "Network"  # RPCs match nodes by their path below the branch.
	branch.add_child(peer)
	var index: int = _states.size()
	_states.append(state)
	_peers.append(peer)
	peer.action_confirmed.connect(
		func(player: int, action: String) -> void:
			_states[index] = Rules.play(_grid, _states[index], player, action)
	)


func _validate(player: int, action: String) -> void:
	if Rules.play(_grid, _states[0], player, action) != null:
		_peers[0].confirm_action(player, action)
