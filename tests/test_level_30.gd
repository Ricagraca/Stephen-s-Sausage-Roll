extends SceneTree
## Run: godot --headless --path . -s tests/test_level_30.gd
## Replays a solution of level 30 Frost Ferry (world 3) with the real rules. Exit code 1 on failure.

## One letter per action, the same keys the game uses.
const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
## Solution replayed with Rules.try_move; it must climb nothing but the ladder.
const SOLUTION: String = "qssqqwqwesssssqwsssssesqqewsss"


func _init() -> void:
	var level := LevelLoader.parse(
		FileAccess.get_file_as_string("res://levels/level_30_frost_ferry.txt")
	)
	var state: Dictionary = level.initial_state()
	var ok := true
	for key: String in SOLUTION:
		var next: Variant = Rules.try_move(level.grid, state, KEYS[key])
		if next == null or Rules.is_game_over(level.grid, next):
			ok = false
			break
		state = next
	ok = ok and Rules.is_won(state)
	print(("PASS " if ok else "FAIL ") + "level 30 solution wins")
	quit(0 if ok else 1)
