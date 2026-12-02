class_name LevelLoader
extends RefCounted
## Parses a level text file into game data. Pure: text in, data out.
## Tiles: ~ water, . grass, # grill. Objects drawn on top of grass:
##   S = Stephen, F = the tile his fork points at (gives his facing),
##   <> = a horizontal sausage (left and right half), ^ over v = a vertical one.

## Sausage first-half characters and whether that sausage lies horizontally.
const SAUSAGE_STARTS: Dictionary = {"<": true, "^": false}
## Every object character becomes plain grass before Grid parses the tiles.
const OBJECT_CHARS: String = "<>^vF"
const FORK_CHAR: String = "F"

var grid: Grid
## Direction Stephen starts facing, from his position to the F tile.
var facing: Vector2i = Vector2i.RIGHT
## One {pos: Vector2i, horizontal: bool} per sausage, as the rules expect.
var sausages: Array = []


## Returns null if the text is malformed.
static func parse(text: String) -> LevelLoader:
	var level := LevelLoader.new()
	var parts: PackedStringArray = text.replace("\r", "").strip_edges().split("\n\n", false, 1)
	var rows: PackedStringArray = parts[0].split("\n")
	var fork := Vector2i(-1, -1)
	for y: int in rows.size():
		rows[y] = rows[y].strip_edges()
		for x: int in rows[y].length():
			var ch: String = rows[y][x]
			if SAUSAGE_STARTS.has(ch):
				level.sausages.append({"pos": Vector2i(x, y), "horizontal": SAUSAGE_STARTS[ch]})
			elif ch == FORK_CHAR:
				fork = Vector2i(x, y)
		for ch: String in OBJECT_CHARS:
			rows[y] = rows[y].replace(ch, ".")
	var tiles: String = "\n".join(rows)
	if parts.size() > 1:
		tiles += "\n\n" + parts[1]
	level.grid = Grid.from_text(tiles)
	if level.grid == null:
		return null
	if fork != Vector2i(-1, -1) and not level._set_facing(fork):
		return null
	return level


func _set_facing(fork: Vector2i) -> bool:
	var step: Vector2i = fork - grid.stephen_start
	# The fork must touch Stephen: exactly one tile away, not diagonal.
	if grid.stephen_start == Vector2i(-1, -1) or absi(step.x) + absi(step.y) != 1:
		push_error("LevelLoader: F must be right next to S")
		return false
	facing = step
	return true
