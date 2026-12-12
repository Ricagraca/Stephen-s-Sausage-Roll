extends SceneTree


func _init() -> void:
	var path: String = "res://levels/level_30_frost_ferry.txt"
	var level := LevelLoader.parse(FileAccess.get_file_as_string(path))
	var keys: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
	var start: Dictionary = level.initial_state()
	var seen: Dictionary = {var_to_str(start): true}
	var frontier: Array = [[start, ""]]
	var depth: int = 0
	while not frontier.is_empty() and depth < 80 and seen.size() < 3000000:
		var nxt: Array = []
		for item: Array in frontier:
			for k: String in keys:
				var s: Variant = Rules.try_move(level.grid, item[0], keys[k])
				if s == null or Rules.is_game_over(level.grid, s):
					continue
				if Rules.is_won(s):
					print("SOLVED ", item[1] + k, " len=", item[1].length() + 1)
					quit(0)
					return
				var h: String = var_to_str(s)
				if not seen.has(h):
					seen[h] = true
					nxt.append([s, item[1] + k])
		frontier = nxt
		depth += 1
	print("NONE depth=", depth, " states=", seen.size())
	quit(1)
