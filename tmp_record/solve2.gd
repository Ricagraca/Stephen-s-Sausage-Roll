extends SceneTree

const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
const CAP: int = 500000
const W: int = 5


func _done(state: Dictionary) -> int:
	var n: int = 0
	for sa: Dictionary in state["sausages"]:
		for side: Array in sa.get("cooked", SausageRules.new_cooked()):
			for lv: int in side:
				if lv == 1:
					n += 1
	return n


func _init() -> void:
	var text: String = FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])
	var level := LevelLoader.parse(text)
	var start: Dictionary = level.initial_state()
	var seen: Dictionary = {var_to_str(start): true}
	var buckets: Array = []
	for i in 2000:
		buckets.append([])
	buckets[W * 12].append([start, "", 0])
	var cur: int = 0
	var best: int = 0
	var on_plat: int = 0
	var ons: int = 0
	var deep: String = ""
	var deep_st: Dictionary = {}
	var on_ex: String = ""
	var moved: int = 0
	var moved_ex: String = ""
	var spots: Dictionary = {}
	var first: Dictionary = {}
	var ti: int = 0
	for q: int in start["sausages"].size():
		if start["sausages"][q]["pos"].y == 1:
			ti = q
	var third_moved: int = 0
	var third_pos: Dictionary = {}
	var ex: String = ""
	var best_keys: String = ""
	var n: int = 1
	while n < CAP:
		while cur < 2000 and buckets[cur].is_empty():
			cur += 1
		if cur >= 2000:
			break
		var item: Array = buckets[cur].pop_back()
		for k: String in KEYS:
			var s: Variant = Rules.try_move(level.grid, item[0], KEYS[k])
			if s == null or Rules.is_game_over(level.grid, s):
				continue
			if Rules.is_won(s):
				print("SOLVED ", item[1] + k)
				quit(0)
				return
			var h: String = var_to_str(s)
			if seen.has(h):
				continue
			seen[h] = true
			n += 1
			var d: int = _done(s)
			spots[s["pos"]] = true
			if (s["pos"] == Vector2i(12, 4) or s["pos"] == Vector2i(11, 4)) and not s.has("on"):
				if not first.has(s["pos"]):
					first[s["pos"]] = item[1] + k
			if s.has("on"):
				ons += 1
				if (item[1] + k).length() > deep.length():
					deep = item[1] + k
					deep_st = s
				if on_ex == "":
					on_ex = item[1] + k
			if s["sausages"] != start["sausages"] and moved_ex == "":
				moved_ex = item[1] + k
			if s["sausages"] != start["sausages"]:
				moved += 1
			if level.grid.get_elevation(s["pos"]) == 1 and not s.has("on"):
				on_plat += 1
			if s["sausages"][ti]["pos"] != start["sausages"][ti]["pos"]:
				third_moved += 1
				if ex == "":
					ex = item[1] + k
			if d > best:
				best = d
				best_keys = item[1] + k
			var sc: int = item[2] + 1 + W * (12 - d)
			if sc < cur:
				sc = cur
			buckets[mini(sc, 1999)].append([s, item[1] + k, item[2] + 1])
	print("ONS ", ons, " ", on_ex, " MOVED ", moved, " ", moved_ex)
	print("DEEP ", deep, " ", var_to_str(deep_st).replace("\n", " "))
	print("PLAT ", first)
	print("SPOTS ", spots.size(), " ", spots.keys())
	print("DIAG on_h1=", on_plat, " third_moved=", third_moved, " ex=", ex)
	print("BASE best=", best, " states=", n)
	print("BEST_KEYS ", best_keys)
	quit(0)
