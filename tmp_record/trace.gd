extends SceneTree

const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level := LevelLoader.parse(FileAccess.get_file_as_string("res://levels/" + args[0]))
	var state: Dictionary = level.initial_state()
	var step: int = 0
	for key: String in args[1]:
		var next: Variant = Rules.try_move(level.grid, state, KEYS[key])
		if next == null:
			print("STOP at ", step)
			break
		state = next
		step += 1
		var list: Array = []
		for s: Dictionary in state["sausages"]:
			list.append("%s%s z%d" % [s["pos"], "H" if s["horizontal"] else "V", s.get("z", 0)])
		print(
			"%d %s pos=%s elev=%d on=%s %s"
			% [step, key, state["pos"], level.grid.get_elevation(state["pos"]), str(state.get("on", -1)), list]
		)
	quit(0)
