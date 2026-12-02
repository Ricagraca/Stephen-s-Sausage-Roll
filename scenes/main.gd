extends Node2D
## Root scene. For now it only listens to the event bus to prove it works.

const DEV_PORT: int = 7777


func _ready() -> void:
	Events.level_completed.connect(_on_level_completed)
	Events.level_reset.connect(_on_level_reset)
	Events.move_made.connect(_on_move_made)
	_dev_auto_connect()


# Temporary until the lobby (US-49): the first instance grabs the port and
# hosts; a second instance finds the port taken and joins instead.
func _dev_auto_connect() -> void:
	if Network.host(DEV_PORT) != OK:
		Network.join("127.0.0.1", DEV_PORT)


func _on_level_completed() -> void:
	print("Main received: level_completed")


func _on_level_reset() -> void:
	print("Main received: level_reset")


func _on_move_made(direction: Vector2i) -> void:
	print("Main received: move_made ", direction)
