extends SceneTree
## Run: godot --headless --path . -s tests/test_level_29.gd
## Replays the recorded two-player solution of level 29 with Rules.play. Exit code 1 on failure.

## One letter per action: the fork owner's keys, then the partner's four directions.
const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
const PARTNER: Dictionary = {"0": "right", "1": "down", "2": "left", "3": "up"}


func _init() -> void:
	var level := LevelLoader.parse(
		FileAccess.get_file_as_string("res://levels/level_29_two_cooks.txt")
	)
	var path := "res://tests/level_29_solution.txt"
	var solution: String = FileAccess.get_file_as_string(path).strip_edges()
	var state: Dictionary = level.initial_state()
	var ok: bool = level.sausages.size() == 7 and state.has("partner")
	for key: String in solution:
		var player: int = 0 if KEYS.has(key) else 1
		var action: String = KEYS[key] if player == 0 else PARTNER[key]
		var next: Variant = Rules.play(level.grid, state, player, action)
		if next == null or Rules.is_game_over(level.grid, next):
			ok = false
			break
		state = next
	ok = ok and Rules.is_won(state)
	print(("PASS " if ok else "FAIL ") + "level 29: 7 sausages, two players, solution wins")
	quit(0 if ok else 1)
