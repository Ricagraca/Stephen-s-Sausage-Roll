class_name LevelLoader
extends RefCounted
## Parses a level text file into game data. Pure: text in, data out.
## Tiles: ~ water, . grass, # grill. Objects drawn on top of grass:
##   S = Stephen, F = the tile his fork points at (gives his facing),
##   <> = a horizontal sausage (left and right half), ^ over v = a vertical one,
##   P = where the second Stephen (the partner, no fork) starts. Optional.
## Lines at the very top that start with @ switch rules on: "@ride" lets Stephen stand on a
## sausage from a ledge (see docs/rules.md). Unknown ones make the level fail to load.

## Sausage first-half characters and whether that sausage lies horizontally.
const SAUSAGE_STARTS: Dictionary = {"<": true, "^": false}
## Every object character becomes plain grass before Grid parses the tiles.
const OBJECT_CHARS: String = "<>^vFP"
const FORK_CHAR: String = "F"
const PARTNER_CHAR: String = "P"
const DIRECTIVE_CHAR: String = "@"

var grid: Grid
## Direction Stephen starts facing, from his position to the F tile.
var facing: Vector2i = Vector2i.RIGHT
## One {pos: Vector2i, horizontal: bool} per sausage, as the rules expect.
var sausages: Array = []
## Where the partner starts, or (-1, -1) in a one-player level.
var partner: Vector2i = Vector2i(-1, -1)
## True if the level has the "@ride" line.
var ride: bool = false


## Returns null if the text is malformed.
static func parse(text: String) -> LevelLoader:
	var level := LevelLoader.new()
	var lines: PackedStringArray = text.replace("\r", "").strip_edges().split("\n")
	var header: int = level._read_directives(lines)
	if header < 0:
		return null
	var map_text: String = "\n".join(lines.slice(header))
	var parts: PackedStringArray = map_text.split("\n\n", false, 1)
	var rows: PackedStringArray = parts[0].split("\n")
	var fork := Vector2i(-1, -1)
	var partners: int = 0
	for y: int in rows.size():
		rows[y] = rows[y].strip_edges()
		for x: int in rows[y].length():
			var ch: String = rows[y][x]
			if SAUSAGE_STARTS.has(ch):
				level.sausages.append({"pos": Vector2i(x, y), "horizontal": SAUSAGE_STARTS[ch]})
			elif ch == FORK_CHAR:
				fork = Vector2i(x, y)
			elif ch == PARTNER_CHAR:
				level.partner = Vector2i(x, y)
				partners += 1
		for ch: String in OBJECT_CHARS:
			rows[y] = rows[y].replace(ch, ".")
	var tiles: String = "\n".join(rows)
	if parts.size() > 1:
		tiles += "\n\n" + parts[1]
	level.grid = Grid.from_text(tiles)
	if level.grid == null or partners > 1:
		push_error("LevelLoader: bad grid or more than one P")
		return null
	if fork != Vector2i(-1, -1) and not level._set_facing(fork):
		return null
	return level


## The state the rules start from: Stephen, the sausages cooked from the start, and the
## optional keys "partner" (Vector2i) and "ride" (true), only present when the level has them.
func initial_state() -> Dictionary:
	var state: Dictionary = {"pos": grid.stephen_start, "facing": facing}
	state["sausages"] = sausages.duplicate(true)
	SausageRules.cook_initial(grid, state["sausages"])
	if partner != Vector2i(-1, -1):
		state["partner"] = partner
	if ride:
		state["ride"] = true
	return state


## Reads the "@..." lines at the top. Returns how many there were, or -1 for an unknown one.
func _read_directives(lines: PackedStringArray) -> int:
	var count: int = 0
	while count < lines.size() and lines[count].strip_edges().begins_with(DIRECTIVE_CHAR):
		if lines[count].strip_edges() != DIRECTIVE_CHAR + "ride":
			push_error("LevelLoader: unknown directive '%s'" % lines[count])
			return -1
		ride = true
		count += 1
	return count


func _set_facing(fork: Vector2i) -> bool:
	var step: Vector2i = fork - grid.stephen_start
	# The fork must touch Stephen: exactly one tile away, not diagonal.
	if grid.stephen_start == Vector2i(-1, -1) or absi(step.x) + absi(step.y) != 1:
		push_error("LevelLoader: F must be right next to S")
		return false
	facing = step
	return true
