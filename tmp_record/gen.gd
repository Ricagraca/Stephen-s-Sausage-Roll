extends SceneTree

const KEYS: Dictionary = {"w": "forward", "s": "backward", "q": "turn_left", "e": "turn_right"}
const W: int = 11
const H: int = 9

var rng := RandomNumberGenerator.new()


func _solve(text: String, cap: int) -> String:
	var level := LevelLoader.parse(text)
	if level == null:
		return "BAD"
	var start: Dictionary = level.initial_state()
	var seen: Dictionary = {var_to_str(start): true}
	var frontier: Array = [[start, ""]]
	while not frontier.is_empty() and seen.size() < cap:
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


func _free(t: Array, x: int, y: int, w: int, h: int) -> bool:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if t[yy][xx] != ".":
				return false
	return true


func _put(t: Array, x: int, y: int, ch: String) -> void:
	t[y][x] = ch


func _make() -> String:
	var t: Array = []
	for y in H:
		var row: Array = []
		for x in W:
			row.append("~" if x == 0 or y == 0 or x == W - 1 or y == H - 1 else ".")
		t.append(row)
	var el: Array = []
	for y in H:
		var row2: Array = []
		row2.resize(W)
		row2.fill("0")
		el.append(row2)
	# plateau on the right, one or two levels high
	var pw: int = rng.randi_range(2, 3)
	var py0: int = rng.randi_range(1, 3)
	var py1: int = rng.randi_range(5, 7)
	var lvl: String = str(rng.randi_range(1, 2))
	for y in range(py0, py1 + 1):
		for x in range(W - 1 - pw, W - 1):
			el[y][x] = lvl
	# ladder on the left edge of the plateau
	var ly: int = rng.randi_range(py0, py1)
	_put(t, W - 2 - pw, ly, "R")
	# grills: two 2x1 or 1x2 blocks, at least one on the plateau
	for i in 2:
		var horiz: bool = rng.randf() < 0.5
		var gx: int = rng.randi_range(1, W - 3)
		var gy: int = rng.randi_range(1, H - 3)
		if i == 0:
			gx = rng.randi_range(W - 1 - pw, W - 3)
			gy = rng.randi_range(py0, py1 - 1)
		var gw: int = 2 if horiz else 1
		var gh: int = 1 if horiz else 2
		if _free(t, gx, gy, gw, gh):
			for yy in range(gy, gy + gh):
				for xx in range(gx, gx + gw):
					_put(t, xx, yy, "#")
	# walls
	for i in rng.randi_range(2, 5):
		var wx: int = rng.randi_range(1, W - 2)
		var wy: int = rng.randi_range(1, H - 2)
		if t[wy][wx] == ".":
			_put(t, wx, wy, "W")
	# sausages on the low ground, Stephen
	for i in 2:
		var horiz2: bool = rng.randf() < 0.5
		var sx: int = rng.randi_range(1, W - 4 - pw)
		var sy: int = rng.randi_range(1, H - 3)
		var sw: int = 2 if horiz2 else 1
		var sh: int = 1 if horiz2 else 2
		if _free(t, sx, sy, sw, sh):
			if horiz2:
				_put(t, sx, sy, "<")
				_put(t, sx + 1, sy, ">")
			else:
				_put(t, sx, sy, "^")
				_put(t, sx, sy + 1, "v")
	var placed: int = 0
	for y in H:
		for x in W:
			if t[y][x] in "<>^v":
				placed += 1
	if placed != 4:
		return ""
	var stx: int = rng.randi_range(1, W - 4 - pw)
	var sty: int = rng.randi_range(1, H - 2)
	if t[sty][stx] != ".":
		return ""
	_put(t, stx, sty, "S")
	var lines: PackedStringArray = []
	for y in H:
		lines.append("".join(t[y]))
	var hs: PackedStringArray = []
	for y in H:
		hs.append("".join(el[y]))
	return "@ride\n" + "\n".join(lines) + "\n\n" + "\n".join(hs) + "\n"


func _init() -> void:
	rng.seed = 12345
	var t0: int = Time.get_ticks_msec()
	var tried: int = 0
	var found: int = 0
	while Time.get_ticks_msec() - t0 < 600000 and found < 12:
		var text: String = _make()
		if text == "":
			continue
		tried += 1
		var sol: String = _solve(text, 40000)
		if sol.length() < 25:
			continue
		var noladder: String = _solve(text.replace("R", "."), 40000)
		var noride: String = _solve(text.replace("@ride\n", ""), 40000)
		if noladder != "" or noride != "":
			continue
		found += 1
		print("FOUND len=", sol.length(), " keys=", sol)
		print(text)
	print("DONE tried=", tried, " found=", found)
	quit(0)
