class_name Grid
extends RefCounted
## A level as pure data: a rectangle of tile types.
## Rules read and change this; scenes only draw it.

enum Tile { WATER, GRASS, GRILL, WALL }

## One character per tile in level text.
const CHAR_TO_TILE: Dictionary = {"~": Tile.WATER, ".": Tile.GRASS, "#": Tile.GRILL, "W": Tile.WALL}

## Marks Stephen's start in level text.
const START_CHAR: String = "S"

## Ladder characters in level text: the direction from the ladder's tile to the higher ground.
const CHAR_TO_LADDER: Dictionary = {
	"U": Vector2i.UP, "D": Vector2i.DOWN, "L": Vector2i.LEFT, "R": Vector2i.RIGHT
}

var width: int
var height: int
## Where Stephen starts; (-1, -1) means the level has no start marker.
var stephen_start: Vector2i = Vector2i(-1, -1)
# Flat row-by-row array instead of nested arrays: one simple list that is cheap to copy (undo).
var _tiles: Array[int] = []
# Parallel to _tiles (same index); 0 = ground. Named elevation because height means row count.
var _elevation: Array[int] = []
# Sparse: only tiles that have a ladder, as position -> direction.
var _ladders: Dictionary = {}


func _init(w: int, h: int, fill: Tile = Tile.WATER) -> void:
	width = w
	height = h
	_tiles.resize(w * h)
	_tiles.fill(fill)
	_elevation.resize(w * h)
	_elevation.fill(0)


## A copy with one tile changed, so rules can ask "what if" without touching the real grid.
func with_tile(pos: Vector2i, tile: Tile) -> Grid:
	var copy := Grid.new(width, height)
	copy.stephen_start = stephen_start
	copy._tiles = _tiles.duplicate()
	copy._elevation = _elevation.duplicate()
	copy._ladders = _ladders.duplicate()
	copy.set_tile(pos, tile)
	return copy


func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < width and pos.y < height


func get_tile(pos: Vector2i) -> Tile:
	# Callers get a safe answer off the map instead of a crash; WATER is "nothing to stand on".
	if not in_bounds(pos):
		return Tile.WATER
	return _tiles[pos.y * width + pos.x] as Tile


func set_tile(pos: Vector2i, tile: Tile) -> void:
	if not in_bounds(pos):
		push_error("Grid.set_tile: %s is outside the grid" % pos)
		return
	_tiles[pos.y * width + pos.x] = tile


func get_elevation(pos: Vector2i) -> int:
	# Off the map counts as ground level, like get_tile's safe answer.
	if not in_bounds(pos):
		return 0
	return _elevation[pos.y * width + pos.x]


func set_elevation(pos: Vector2i, elevation: int) -> void:
	if not in_bounds(pos):
		push_error("Grid.set_elevation: %s is outside the grid" % pos)
		return
	_elevation[pos.y * width + pos.x] = elevation


## Direction of the ladder on this tile, or Vector2i.ZERO if there is none.
func get_ladder(pos: Vector2i) -> Vector2i:
	return _ladders.get(pos, Vector2i.ZERO)


## Builds a grid from text like "~~~\n~.#\n~~~". Returns null if the text is malformed.
## An optional digit map (0-9) after a blank line sets each tile's elevation.
static func from_text(text: String) -> Grid:
	# Dropping "\r" first makes Windows line endings behave like "\n".
	var blocks: PackedStringArray = text.replace("\r", "").strip_edges().split("\n\n", false, 1)
	var rows: PackedStringArray = _rows(blocks[0])
	var grid := Grid.new(rows[0].length(), rows.size())
	for y: int in rows.size():
		if rows[y].length() != grid.width:
			push_error("Grid.from_text: row %d has a different width" % y)
			return null
		for x: int in grid.width:
			var ch: String = rows[y][x]
			if ch == START_CHAR:
				# The start is not a tile type: the tile under Stephen is plain grass.
				grid.stephen_start = Vector2i(x, y)
				ch = "."
			elif CHAR_TO_LADDER.has(ch):
				# Like the start, a ladder is not a tile type: it stands on grass.
				grid._ladders[Vector2i(x, y)] = CHAR_TO_LADDER[ch]
				ch = "."
			if not CHAR_TO_TILE.has(ch):
				push_error("Grid.from_text: unknown tile '%s'" % ch)
				return null
			grid.set_tile(Vector2i(x, y), CHAR_TO_TILE[ch])
	if blocks.size() > 1 and not grid._read_elevation(_rows(blocks[1])):
		return null
	return grid


static func _rows(block: String) -> PackedStringArray:
	var rows: PackedStringArray = []
	for line: String in block.strip_edges().split("\n"):
		rows.append(line.strip_edges())
	return rows


## Fills elevation from digit rows. Returns false if the size or a character is wrong.
func _read_elevation(rows: PackedStringArray) -> bool:
	if rows.size() != height:
		push_error("Grid.from_text: elevation map must have %d rows" % height)
		return false
	for y: int in height:
		if rows[y].length() != width:
			push_error("Grid.from_text: elevation row %d has a different width" % y)
			return false
		for x: int in width:
			if not rows[y][x].is_valid_int():
				push_error("Grid.from_text: elevation '%s' is not a digit" % rows[y][x])
				return false
			set_elevation(Vector2i(x, y), rows[y][x].to_int())
	return true


## Inverse of from_text, handy for printing and tests.
func to_text() -> String:
	var lines: PackedStringArray = []
	for y: int in height:
		var line := ""
		for x: int in width:
			var pos := Vector2i(x, y)
			if pos == stephen_start:
				line += START_CHAR
			elif _ladders.has(pos):
				line += str(CHAR_TO_LADDER.find_key(_ladders[pos]))
			else:
				line += str(CHAR_TO_TILE.find_key(get_tile(pos)))
		lines.append(line)
	var text := "\n".join(lines)
	# Only write the optional elevation block when some tile is raised.
	if _elevation.any(func(e: int) -> bool: return e != 0):
		var digits: PackedStringArray = []
		for y: int in height:
			var line := ""
			for x: int in width:
				line += str(get_elevation(Vector2i(x, y)))
			digits.append(line)
		text += "\n\n" + "\n".join(digits)
	return text
