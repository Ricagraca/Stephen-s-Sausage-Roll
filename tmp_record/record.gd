extends Node
## Temporary: plays keys in the real 3D view of a level file (args: path, keys).

const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}


func _ready() -> void:
	Rules.ladder_rise = int(OS.get_cmdline_user_args()[2])
	var view: Node3D = load("res://scenes/level_view_3d.tscn").instantiate()
	view.set("level_path", OS.get_cmdline_user_args()[0])
	add_child(view)
	await _wait(2)
	# The level text cannot put the fork on a sausage, so face down towards it.
	var state: Dictionary = view.get("_state")
	state["facing"] = Vector2i.DOWN
	view.get("_stephen").rotation.y = atan2(-state["facing"].y, state["facing"].x)
	await _wait(24)
	for key: String in OS.get_cmdline_user_args()[1]:
		view.call("_apply", KEYS[key])
		await _wait(14)
	print("RECORD pos=%s" % view.get("_state")["pos"])
	await _wait(48)
	get_tree().quit(0)


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
