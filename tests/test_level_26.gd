extends SceneTree
## Run: godot --headless --path . -s tests/test_level_26.gd
## Replays a solution of level 26 with the real rules. Exit code 1 on failure.

## One letter per action, the same keys the game uses.
const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
const SOLUTION: String = (
	"ewweewwwwwqwwqqwwewwssqssewqqwqssesqqwwqs" + "ewwqwesqwqweseewweqsssqsqqqwqssqsqqqqsewsq"
)


func _init() -> void:
	var level := LevelLoader.parse(
		FileAccess.get_file_as_string("res://levels/level_26_the_great_tower.txt")
	)
	var state: Dictionary = {
		"pos": level.grid.stephen_start, "facing": level.facing, "sausages": level.sausages
	}
	SausageRules.cook_initial(level.grid, state["sausages"])
	var ok := true
	for key: String in SOLUTION:
		var next: Variant = Rules.try_move(level.grid, state, KEYS[key])
		if next == null or Rules.is_game_over(level.grid, next):
			ok = false
			break
		state = next
	ok = ok and Rules.is_won(state)
	print(("PASS " if ok else "FAIL ") + "level 26 solution wins")
	quit(0 if ok else 1)
