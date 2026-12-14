extends SceneTree
## Run: godot --headless --path . -s tests/test_fork_never_inside_sausage.gd
## Walks every level (and the docs demo levels) breadth-first with the real rules and checks two
## things in every state it reaches:
## - a stabbed sausage is always on the fork (the fork tile is one of its two tiles);
## - the fork is never inside a loose sausage lying at the fork's own height.
## Each level stops after MAX_STATES states so the test stays fast. Exit code 1 on failure.

const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
const MAX_STATES: int = 4000
const DIRS: Array[String] = ["res://levels/", "res://docs/"]


func _init() -> void:
	var failures: int = 0
	for dir: String in DIRS:
		for file: String in DirAccess.get_files_at(dir):
			if file.ends_with(".txt") and file != "level_solutions.txt":
				failures += _check_level(dir + file)
	print(("PASS " if failures == 0 else "FAIL ") + "fork never inside a loose sausage")
	quit(0 if failures == 0 else 1)


## Explores one level; prints the first bad state with the keys that reach it. Returns 0 or 1.
func _check_level(path: String) -> int:
	var level := LevelLoader.parse(FileAccess.get_file_as_string(path))
	if level == null or level.grid.stephen_start == Vector2i(-1, -1):
		return 0
	var start: Dictionary = level.initial_state()
	var seen: Dictionary = {var_to_str(start): true}
	var queue: Array = [[start, ""]]
	var head: int = 0
	while head < queue.size() and seen.size() < MAX_STATES:
		var state: Dictionary = queue[head][0]
		var keys: String = queue[head][1]
		head += 1
		var problem: String = _fork_problem(level.grid, state)
		if problem != "":
			print("FAIL %s after '%s': %s" % [path, keys, problem])
			return 1
		for key: String in KEYS:
			var next: Variant = Rules.play(level.grid, state, 0, KEYS[key])
			if next == null or Rules.is_game_over(level.grid, next):
				continue
			var id: String = var_to_str(next)
			if not seen.has(id):
				seen[id] = true
				queue.append([next, keys + key])
	return 0


## "" if the fork is fine in `state`, otherwise what is wrong.
func _fork_problem(grid: Grid, state: Dictionary) -> String:
	var fork: Vector2i = Rules.fork_tile(state["pos"], state["facing"])
	var level: int = RideRules.push_level(grid, state) + (1 if state.has("on") else 0)
	var sausages: Array = state["sausages"]
	var stabbed: int = SausageRules.stabbed_index(sausages)
	if stabbed >= 0 and not fork in SausageRules.sausage_tiles(sausages[stabbed]):
		return "sausage %d is stabbed but the fork %s is not in it" % [stabbed, fork]
	for i: int in sausages.size():
		if i == stabbed or i == state.get("on", -1) or Rules.is_sunk(grid, sausages[i]):
			continue
		var inside: bool = fork in SausageRules.sausage_tiles(sausages[i])
		if inside and SausageRules.base(grid, sausages[i]) == level:
			return "fork %s is inside loose sausage %d" % [fork, i]
	return ""
