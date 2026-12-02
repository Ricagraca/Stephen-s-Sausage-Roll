extends Control
## First screen: host or join a game, then move both players to Main together.

const PORT: int = 7777
const GAME_SCENE: String = "res://scenes/main.tscn"
const SELECT_SCENE: String = "res://scenes/level_select.tscn"

@onready var _address_edit: LineEdit = %AddressEdit
@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton
@onready var _single_button: Button = %SinglePlayerButton
@onready var _status_label: Label = %StatusLabel


func _ready() -> void:
	_host_button.pressed.connect(_on_host_pressed)
	_join_button.pressed.connect(_on_join_pressed)
	_single_button.pressed.connect(get_tree().change_scene_to_file.bind(SELECT_SCENE))
	Network.peer_connected.connect(_on_peer_connected)
	Network.connection_failed.connect(_on_connection_failed)


func _on_host_pressed() -> void:
	if Network.host(PORT) != OK:
		_status_label.text = "Could not host on port %d" % PORT
		return
	_set_buttons_enabled(false)
	_status_label.text = "Waiting for player 2"


func _on_join_pressed() -> void:
	if Network.join(_address_edit.text, PORT) != OK:
		_status_label.text = "Could not join"
		return
	_set_buttons_enabled(false)
	_status_label.text = "Connecting..."


# The client also gets peer_connected (for the host), so only the host acts:
# one side decides when the game starts, the other just follows.
func _on_peer_connected(_id: int) -> void:
	if multiplayer.is_server():
		start_game.rpc()


func _on_connection_failed() -> void:
	_set_buttons_enabled(true)
	_status_label.text = "Could not connect"


# "authority" = only the host may call it; "call_local" = it also runs on the host.
@rpc("authority", "call_local", "reliable")
func start_game() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _set_buttons_enabled(enabled: bool) -> void:
	_host_button.disabled = not enabled
	_join_button.disabled = not enabled
