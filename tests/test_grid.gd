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
	quit(1 if _failed else 0)


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failed = true
