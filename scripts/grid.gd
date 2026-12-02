class_name Grid
extends RefCounted
## A level as pure data: a rectangle of tile types.
## Rules read and change this; scenes only draw it.

enum Tile { WATER, GRASS, GRILL }

## One character per tile in level text.
const CHAR_TO_TILE: Dictionary = {"~": Tile.WATER, ".": Tile.GRASS, "#": Tile.GRILL}

## Marks Stephen's start in level text.
const START_CHAR: String = "S"

var width: int
var height: int
## Where Stephen starts; (-1, -1) means the level has no start marker.
var stephen_start: Vector2i = Vector2i(-1, -1)
# Flat row-by-row array instead of nested arrays: one simple list that is cheap to copy (undo).
var _tiles: Array[int] = []


func _init(w: int, h: int, fill: Tile = Tile.WATER) -> void:
	width = w
	height = h
	_tiles.resize(w * h)
	_tiles.fill(fill)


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


## Builds a grid from text like "~~~\n~.#\n~~~". Returns null if the text is malformed.
static func from_text(text: String) -> Grid:
	var rows: PackedStringArray = []
	# strip_edges also removes Windows "\r" line endings.
	for line: String in text.strip_edges().split("\n"):
		rows.append(line.strip_edges())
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
			if not CHAR_TO_TILE.has(ch):
				push_error("Grid.from_text: unknown tile '%s'" % ch)
				return null
			grid.set_tile(Vector2i(x, y), CHAR_TO_TILE[ch])
	return grid


## Inverse of from_text, handy for printing and tests.
func to_text() -> String:
	var lines: PackedStringArray = []
	for y: int in height:
		var line := ""
		for x: int in width:
			var pos := Vector2i(x, y)
			if pos == stephen_start:
				line += START_CHAR
			else:
				line += str(CHAR_TO_TILE.find_key(get_tile(pos)))
		lines.append(line)
	return "\n".join(lines)
