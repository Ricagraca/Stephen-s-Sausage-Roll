extends Node
## Temporary: plays keys in the real 3D view with the sausage ride switched on.

const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}


func _ready() -> void:
	var view: Node3D = load("res://scenes/level_view_3d.tscn").instantiate()
	view.set("level_path", "res://levels/" + OS.get_cmdline_user_args()[0])
	add_child(view)
	await _wait(2)
	# The level text cannot put the fork on a sausage, so face the sausage and switch it on.
	var state: Dictionary = view.get("_state")
	state["facing"] = Vector2i.UP
	state["ride"] = true
	view.get("_stephen").rotation.y = atan2(-state["facing"].y, state["facing"].x)
	await _wait(24)
	for key: String in OS.get_cmdline_user_args()[1]:
		view.call("_apply", KEYS[key])
		await _wait(14)
	var won: bool = Rules.is_won(view.get("_state"))
	print("RECORD won=%s" % won)
	await _wait(48)
	get_tree().quit(0 if won else 1)


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
