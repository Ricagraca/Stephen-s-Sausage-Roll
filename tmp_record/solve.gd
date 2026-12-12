extends SceneTree

const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}


func _solve(text: String) -> String:
	var level := LevelLoader.parse(text)
	if level == null:
		return "BAD"
	var start: Dictionary = level.initial_state()
	var seen: Dictionary = {var_to_str(start): true}
	var frontier: Array = [[start, ""]]
	while not frontier.is_empty() and seen.size() < 150000:
		var nxt: Array = []
		for item: Array in frontier:
			for k: String in KEYS:
				var s: Variant = Rules.try_move(level.grid, item[0], KEYS[k])
				if s == null or Rules.is_game_over(level.grid, s):
					continue
				if Rules.is_won(s):
					return item[1] + k
				var h: String = var_to_str(s)
				if not seen.has(h):
					seen[h] = true
					nxt.append([s, item[1] + k])
		frontier = nxt
	return ""


func _init() -> void:
	var base: String = FileAccess.get_file_as_string("res://levels/level_30_frost_ferry.txt")
	var parts: PackedStringArray = base.split("\n\n", false, 1)
	var head: PackedStringArray = parts[0].split("\n")
	print("SANITY 27 ", _solve(FileAccess.get_file_as_string("res://levels/level_27_cold_finger.txt")).length())
	print("SANITY 28 ", _solve(FileAccess.get_file_as_string("res://levels/level_28_cold_trail.txt")).length())
	var variants: Array = []
	for y in range(1, head.size()):
		for x in head[y].length():
			var c: String = head[y][x]
			if c in ".#W":
				for n: String in [".", "#", "W", "R"]:
					if n != c:
						var rows: PackedStringArray = head.duplicate()
						rows[y] = rows[y].substr(0, x) + n + rows[y].substr(x + 1)
						variants.append([rows, "%d,%d %s->%s" % [x, y, c, n]])
	for v: Array in variants:
		var text: String = "\n".join(v[0]) + "\n\n" + parts[1]
		var sol: String = _solve(text)
		if sol.length() >= 1:
			var noladder: String = _solve(text.replace("R", "."))
			print("OK ", v[1], " len=", sol.length(), " noladder=", noladder.length(), " ", sol)
	print("DONE ", variants.size())
	quit(0)
