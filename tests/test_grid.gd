extends SceneTree
## Run: godot --headless --path . -s tests/test_grid.gd
## Parses a small grid from text, prints it and checks a few tiles. Exit code 1 on failure.

const LEVEL := """
~~~~
~.#~
~~~~
"""

const LEVEL_S := """
~~~
~S~
~~~"""

const LEVEL_E := """
~~~~~
~..#~
~~~~~

00000
00120
00000
"""

var _failed := false


func _init() -> void:
	var grid := Grid.from_text(LEVEL)
	print(grid.to_text())
	_check(grid.width == 4 and grid.height == 3, "size is 4x3")
	_check(grid.get_tile(Vector2i(1, 1)) == Grid.Tile.GRASS, "(1,1) is grass")
	_check(grid.get_tile(Vector2i(2, 1)) == Grid.Tile.GRILL, "(2,1) is grill")
	_check(not grid.in_bounds(Vector2i(4, 0)), "(4,0) is out of bounds")
	grid.set_tile(Vector2i(0, 0), Grid.Tile.GRASS)
	_check(grid.get_tile(Vector2i(0, 0)) == Grid.Tile.GRASS, "set_tile changes a tile")
	_check(Grid.from_text("~~\n~") == null, "uneven rows are rejected")
	var with_start := Grid.from_text(LEVEL_S)
	_check(with_start.stephen_start == Vector2i(1, 1), "S sets stephen_start")
	_check(with_start.get_tile(Vector2i(1, 1)) == Grid.Tile.GRASS, "S tile is grass")
	_check(with_start.to_text() == LEVEL_S.strip_edges(), "S survives to_text")
	var raised := Grid.from_text(LEVEL_E)
	_check(raised.get_elevation(Vector2i(2, 1)) == 1, "(2,1) has elevation 1")
	_check(raised.get_elevation(Vector2i(3, 1)) == 2, "(3,1) has elevation 2")
	_check(raised.get_elevation(Vector2i(-1, 0)) == 0, "off the map is ground")
	_check(raised.to_text() == LEVEL_E.strip_edges(), "elevation survives to_text")
	_check(grid.get_elevation(Vector2i(1, 1)) == 0, "no elevation block means all 0")
	_check(Grid.from_text("~~\n~~\n\n00") == null, "wrong elevation size is rejected")
	var ladder := Grid.from_text(".R.\n\n001")
	_check(ladder.get_ladder(Vector2i(1, 0)) == Vector2i.RIGHT, "R is a ladder up to the right")
	_check(ladder.get_tile(Vector2i(1, 0)) == Grid.Tile.GRASS, "a ladder stands on grass")
	_check(ladder.to_text() == ".R.\n\n001", "ladder survives to_text")
	quit(1 if _failed else 0)


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failed = true
