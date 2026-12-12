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


func _solve(text: String, cap: int) -> String:
	best = 0
	best_keys = ""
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
					return "SOLVED " + item[1] + k
				var h: String = var_to_str(s)
				if not seen.has(h):
					seen[h] = true
					var d: int = _done(s)
					if d > best:
						best = d
						best_keys = item[1] + k
					nxt.append([s, item[1] + k])
		frontier = nxt
	states = seen.size()
	return ""


func _text(ped: String, blocks: String, sx: int) -> String:
	var r: Array = []
	var inner: Array = [
		"~~~~WWW~~~~~",
		"~~~~.^^.W..^",
		"~~~~Uvv....v",
		"..##........",
		"..##........",
	]
	if ped == "B":
		inner[0] = "~~~~WWW....."
		inner[0] = "~~~~WWW~~~~."
		inner[1] = "~~~~.^^.W..v"
		inner[2] = "~~~~Uvv....."
		inner[0] = "~~~~WWW~~~~^"
	var row3: String = inner[3]
	row3 = row3.substr(0, sx) + "S" + row3.substr(sx + 1)
	inner[3] = row3
	var cells: Array = [Vector2i(10, 3), Vector2i(11, 3), Vector2i(11, 4)]
	for c: Vector2i in cells:
		if blocks == "W":
			var row: String = inner[c.y]
			inner[c.y] = row.substr(0, c.x) + "W" + row.substr(c.x + 1)
	r.append("~".repeat(14))
	for row: String in inner:
		r.append("~" + row + "~")
	r.append("~".repeat(14))
	var h: Array = []
	for y in r.size():
		h.append("0".repeat(14))
	var raised: Array = [Vector2i(4, 1), Vector2i(11, 1)]
	if ped == "B":
		raised = [Vector2i(4, 1), Vector2i(11, 0), Vector2i(11, 1)]
	if blocks == "E":
		raised.append_array(cells)
	for c: Vector2i in raised:
		var line: String = h[c.y + 1]
		h[c.y + 1] = line.substr(0, c.x + 1) + "1" + line.substr(c.x + 2)
	return "@ride\n" + "\n".join(r) + "\n\n" + "\n".join(h) + "\n"


func _init() -> void:
	for ped: String in ["A", "B"]:
		for blocks: String in ["E", "W", "N"]:
			for sx: int in [5, 6, 7]:
				var t: String = _text(ped, blocks, sx)
				var res: String = _solve(t, 120000)
				print("VAR ", ped, blocks, sx, " -> ", res, " best=", best, " states=", states, " keys=", best_keys)
				if res.begins_with("SOLVED"):
					print(t)
	print("DONE")
	quit(0)
