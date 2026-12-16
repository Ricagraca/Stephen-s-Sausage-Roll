extends Node
## Run: godot --headless --path . res://tests/test_online_view.tscn
## US-66: hosts for real, then checks that the second Stephen is drawn and moves, and that a
## partner who leaves gets a message and both ends of the session are closed.

const PORT: int = 7791

var _failed := false


func _ready() -> void:
	# Not the current scene any more, so the change to the lobby does not free this test.
	get_tree().current_scene = null
	Network.host(PORT)
	var friend: Node = _join_as_friend()
	await Network.peer_connected
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var view: LevelView = main.find_children("*", "LevelView", false, false)[0]
	var partner: Stephen = view._partner
	_check(partner != null and not partner.has_fork, "partner drawn without a fork")
	var start: Vector2i = partner.grid_pos
	_walk_partner(partner)
	_check(partner.grid_pos != start, "friend's key moves the partner")
	_check(view._stephen.has_fork, "host keeps the fork")
	friend.leave()
	await Network.session_lost
	_check(get_tree().paused, "game pauses when the partner leaves")
	await get_tree().create_timer(Main.LEAVE_DELAY + 0.5).timeout
	var scene: Node = get_tree().current_scene
	_check(scene != null and scene.name == "Lobby", "back in the lobby")
	_check(not get_tree().paused and not Network.is_online(), "unpaused and offline")
	get_tree().quit(1 if _failed else 0)


## A second peer in its own branch of the tree, with its own MultiplayerAPI.
func _join_as_friend() -> Node:
	var branch := Node.new()
	branch.name = "Friend"
	add_child(branch)
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), branch.get_path())
	var friend: Node = preload("res://autoload/network.gd").new()
	friend.name = "Network"
	branch.add_child(friend)
	friend.join("127.0.0.1", PORT)
	return friend


## Tries the four keys the host maps to directions until one is not blocked.
func _walk_partner(partner: Stephen) -> void:
	var start: Vector2i = partner.grid_pos
	for key: String in LevelView.PARTNER_KEYS:
		if partner.grid_pos == start:
			Network.action_requested.emit(1, key)


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	_failed = _failed or not ok
