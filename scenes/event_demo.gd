extends Node
## Temporary demo: emits each event once so we can see Main receive it.
## Delete when real systems start emitting these signals.


func _ready() -> void:
	# Child _ready runs before the parent's, so Main has not connected yet.
	# Wait one frame so the listener is in place before we emit.
	await get_tree().process_frame
	Events.move_made.emit(Vector2i.RIGHT)
	Events.level_reset.emit()
	Events.level_completed.emit()
