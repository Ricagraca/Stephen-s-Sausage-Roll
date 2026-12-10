extends SceneTree
## Temporary: breadth-first search over Rules.try_move. Args: limit, then level paths.

const ACTIONS: Array[String] = ["forward", "backward", "turn_left", "turn_right"]
const KEY: Dictionary = {"forward": "w", "backward": "s", "turn_left": "q", "turn_right": "e"}


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var limit: int = int(args[0])
	for i: int in range(1, args.size()):
		_solve(args[i], limit, true)
	quit(0)


func _solve(path: String, limit: int, ride: bool) -> void:
	var text: String = FileAccess.get_file_as_string(path)
	if not ride:
		text = text.replace("@ride\n", "")
	var level := LevelLoader.parse(text)
	if level == null:
		print("BAD %s" % path)
		return
	var start: Dictionary = level.initial_state()
	var seen: Dictionary = {var_to_str(start): true}
	var queue: Array = [[start, ""]]
	var head: int = 0
	while head < queue.size() and seen.size() < limit:
		var item: Array = queue[head]
		head += 1
		for a: String in ACTIONS:
			var n: Variant = Rules.try_move(level.grid, item[0], a)
			if n == null or Rules.is_game_over(level.grid, n):
				continue
			var k: String = var_to_str(n)
			if seen.has(k):
				continue
			seen[k] = true
			var keys: String = item[1] + KEY[a]
			if Rules.is_won(n):
				print("SOLVED ride=%s %s len=%d %s keys=%s" % [ride, path, keys.length(), _flags(level, start, keys), keys])
				return
			queue.append([n, keys])
	var why: String = "LIMIT" if seen.size() >= limit else "EXHAUSTED"
	print("UNSOLVED ride=%s %s %s states=%d" % [ride, path, why, seen.size()])


## Replays the keys and names the mechanics the solution used.
func _flags(level: LevelLoader, start: Dictionary, keys: String) -> String:
	var rev: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
	var st: Dictionary = start
	var stack: bool = false
	var rides: int = 0
	var top: int = 0
	for k: String in keys:
		st = Rules.try_move(level.grid, st, rev[k])
		if st.has("on"):
			rides += 1
		for s: Dictionary in st["sausages"]:
			stack = stack or s.has("z")
		if not st.has("on"):
			top = maxi(top, level.grid.get_elevation(st["pos"]))
	return "stack=%s rides=%d top=%d" % [stack, rides, top]
