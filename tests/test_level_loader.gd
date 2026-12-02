extends SceneTree
## Run: godot --headless --path . -s tests/test_level_loader.gd
## Parses level 1 and a few bad inputs. Exit code 1 on failure.

var _failed := false


func _init() -> void:
	var text: String = FileAccess.get_file_as_string("res://levels/level_01.txt")
	var level := LevelLoader.parse(text)
	_check(level != null, "level 1 parses")
	_check(level.grid.width == 7 and level.grid.height == 4, "size is 7x4")
	_check(level.grid.stephen_start == Vector2i(3, 2), "Stephen starts at (3,2)")
	_check(level.facing == Vector2i.LEFT, "Stephen faces left, towards F")
	_check(level.grid.get_tile(Vector2i(2, 2)) == Grid.Tile.GRASS, "fork tile is grass")
	_check(level.grid.get_tile(Vector2i(0, 3)) == Grid.Tile.GRILL, "(0,3) is grill")
	_check(level.sausages.size() == 2, "two sausages")
	_check(level.sausages[0] == {"pos": Vector2i(2, 1), "horizontal": true}, "sausage 1")
	_check(level.sausages[1] == {"pos": Vector2i(4, 1), "horizontal": false}, "sausage 2")
	_check(LevelLoader.parse("~~~\n~S~\n~~F") == null, "diagonal fork is rejected")
	_check(LevelLoader.parse("~~\n~") == null, "uneven rows are rejected")
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failed = true
