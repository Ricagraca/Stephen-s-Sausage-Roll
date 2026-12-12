extends SceneTree
## Run: godot --headless --path . -s tests/test_level_30.gd
## Level 30 is Cold Jag read from a screenshot of a video, and it is not solved yet.
## This test only replays the best line found so far: it must stay legal and cook 8 of 12 sides.

## One letter per action, the same keys the game uses.
const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
## Best line from a full breadth-first search (207k states, no win exists).
const BEST: String = (
	"wweesewwwqweesqsswwewqqsesssqwwweqsssewwwqweesqssqssqwewwww"
)
const EXPECTED_COOKED: int = 8


func _init() -> void:
	var level := LevelLoader.parse(
		FileAccess.get_file_as_string("res://levels/level_30_cold_jag.txt")
	)
	var state: Dictionary = level.initial_state()
	var ok := true
	for key: String in BEST:
		var next: Variant = Rules.try_move(level.grid, state, KEYS[key])
		if next == null or Rules.is_game_over(level.grid, next):
			ok = false
			break
		state = next
	var cooked: int = 0
	for sausage: Dictionary in state["sausages"]:
		for side: Array in sausage.get("cooked", SausageRules.new_cooked()):
			for seg: int in side:
				cooked += 1 if seg == 1 else 0
	ok = ok and cooked == EXPECTED_COOKED and not Rules.is_won(state)
	print(("PASS " if ok else "FAIL ") + "level 30 best line cooks %d sides" % cooked)
	quit(0 if ok else 1)
