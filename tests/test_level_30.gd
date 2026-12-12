extends SceneTree
## Run: godot --headless --path . -s tests/test_level_30.gd
## Level 30 is Cold Jag. The line below was found by a search and cooks all three sausages:
## Stephen climbs the ladder, walks over the pair and pushes the third off its block.

## One letter per action, the same keys the game uses.
const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
## Winning line, found by a search over the rules (US-290 push from the top of a sausage).
const SOLUTION: String = "sesessseweqsewewqwwqqwwwwweewwwqqewwwqesqqwwewwweeeeseeeesewweweewqwwewww"


func _init() -> void:
	var level := LevelLoader.parse(
		FileAccess.get_file_as_string("res://levels/level_30_cold_jag.txt")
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
	print(("PASS " if ok else "FAIL ") + "level 30 is solved by the line")
	quit(0 if ok else 1)
