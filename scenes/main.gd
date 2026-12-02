extends Node2D
## Root scene. For now it only listens to the event bus to prove it works.


func _ready() -> void:
	Events.level_completed.connect(_on_level_completed)
	Events.level_reset.connect(_on_level_reset)
	Events.move_made.connect(_on_move_made)


func _on_level_completed() -> void:
	print("Main received: level_completed")


func _on_level_reset() -> void:
	print("Main received: level_reset")


func _on_move_made(direction: Vector2i) -> void:
	print("Main received: move_made ", direction)
