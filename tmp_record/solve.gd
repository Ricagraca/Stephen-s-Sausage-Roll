extends SceneTree

const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}


var best: int = 0
var best_keys: String = ""
var states: int = 0


func _done(state: Dictionary) -> int:
	var n: int = 0
	for sa: Dictionary in state["sausages"]:
		for side: Array in sa.get("cooked", SausageRules.new_cooked()):
			for lv: int in side:
				if lv == 1:
					n += 1
	return n


func _solve(text: String) -> String:
	var level := LevelLoader.parse(text)
	if level == null:
		return "BAD"
	var start: Dictionary = level.initial_state()
	var seen: Dictionary = {var_to_str(start): true}
	var frontier: Array = [[start, ""]]
	while not frontier.is_empty() and seen.size() < 400000:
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
					var d: int = _done(s)
					if d > best:
						best = d
						best_keys = item[1] + k
					seen[h] = true
					nxt.append([s, item[1] + k])
		frontier = nxt
	states = seen.size()
	return ""


func _init() -> void:
	var text: String = FileAccess.get_file_as_string("res://levels/level_90_cold_jag_approx.txt")
	var lvl := LevelLoader.parse(text)
	var total: int = lvl.initial_state()["sausages"].size() * 4
	var sol: String = _solve(text)
	print("BASE solved=", sol, " best=", best, "/", total, " states=", states)
	print("BEST_KEYS ", best_keys)
	var parts: PackedStringArray = text.split("\n\n", false, 1)
	var head: PackedStringArray = parts[0].split("\n")
	for y in range(1, head.size()):
		for x in head[y].length():
			var c: String = head[y][x]
			if c in ".#W":
				for n: String in [".", "#", "W"]:
					if n != c:
						var rows: PackedStringArray = head.duplicate()
						rows[y] = rows[y].substr(0, x) + n + rows[y].substr(x + 1)
						var t: String = "\n".join(rows) + "\n\n" + parts[1]
						best = 0
						var r: String = _solve(t)
						if r != "":
							print("MUT ", x, ",", y - 1, " ", c, "->", n, " len=", r.length(), " ", r)
	print("DONE")
	quit(0)
