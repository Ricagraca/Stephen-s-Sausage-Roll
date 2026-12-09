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
	_check(level.partner == Vector2i(-1, -1) and not level.ride, "level 1 has no partner or ride")
	var solo: Dictionary = level.initial_state()
	_check(not solo.has("partner") and not solo.has("ride"), "solo state has no extra keys")
	_test_two_players()
	_check(LevelLoader.parse("~~~\n~S~\n~~F") == null, "diagonal fork is rejected")
	_check(LevelLoader.parse("~~\n~") == null, "uneven rows are rejected")
	quit(1 if _failed else 0)


func _test_two_players() -> void:
	var duo := LevelLoader.parse("@ride\n~~~~~\n~PSF~\n~~~~~")
	_check(duo != null, "partner and @ride parse")
	_check(duo.partner == Vector2i(1, 1), "partner starts at (1,1)")
	_check(duo.ride, "ride is on")
	_check(duo.grid.get_tile(Vector2i(1, 1)) == Grid.Tile.GRASS, "partner tile is grass")
	_check(duo.grid.stephen_start == Vector2i(2, 1), "Stephen is still found")
	var state: Dictionary = duo.initial_state()
	_check(state["partner"] == Vector2i(1, 1) and state["ride"], "state has partner and ride")
	_check(state["facing"] == Vector2i.RIGHT, "state facing comes from F")
	var demo := LevelLoader.parse(FileAccess.get_file_as_string("res://docs/ride_demo.txt"))
	_check(demo != null and demo.ride and demo.partner == Vector2i(3, 4), "demo level loads")
	_check(demo.facing == Vector2i.LEFT and demo.sausages.size() == 1, "demo facing and sausage")
	_check(LevelLoader.parse("~~~~~\n~PSF~\n~P~~~") == null, "two partners are rejected")
	_check(LevelLoader.parse("@fly\n~~~\n~S~") == null, "unknown directive is rejected")
	var with_height := LevelLoader.parse("@ride\n~~~\n~S~\n~~~\n\n000\n010\n000")
	_check(with_height != null and with_height.grid.get_elevation(Vector2i(1, 1)) == 1, "height")


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failed = true
