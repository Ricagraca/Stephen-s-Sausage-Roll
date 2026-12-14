extends SceneTree
## Run: godot --headless --path . -s tests/test_level_solutions.gd
## Replays every solution in tests/level_solutions.txt with the real rules. Exit code 1 on failure.
## A new one-player level needs only one new line in that file, no new script.

const SOLUTIONS_PATH: String = "res://tests/level_solutions.txt"
const LEVELS_DIR: String = "res://levels/"
## One letter per action, the same keys the game uses.
const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}

var _failed := false
var _checked: int = 0


func _init() -> void:
	for line: String in FileAccess.get_file_as_string(SOLUTIONS_PATH).split("\n", false):
		if line.begins_with("#"):
			continue
		var parts: PackedStringArray = line.strip_edges().split(" ", false)
		_check_level(parts[0], parts[1])
	# A missing or empty solutions file must not pass by checking nothing.
	print("%d levels replayed" % _checked)
	quit(1 if _failed or _checked == 0 else 0)


## Plays the keys from the level's start; every move must be allowed and the last one must win.
func _check_level(file: String, solution: String) -> void:
	var level := LevelLoader.parse(FileAccess.get_file_as_string(LEVELS_DIR + file))
	var ok: bool = level != null
	var state: Dictionary = level.initial_state() if ok else {}
	var moves: int = 0
	while ok and moves < solution.length():
		var next: Variant = Rules.try_move(level.grid, state, KEYS[solution[moves]])
		ok = next != null and not Rules.is_game_over(level.grid, next)
		if ok:
			state = next
			moves += 1
	ok = ok and Rules.is_won(state)
	# On failure, the move number tells where the replay went wrong.
	var where: String = "" if ok else " (stopped at move %d)" % moves
	print(("PASS " if ok else "FAIL ") + file + " solution wins" + where)
	_failed = _failed or not ok
	_checked += 1
