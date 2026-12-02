extends SceneTree
## Run: godot --headless --path . -s tests/test_rules.gd
## Checks Rules.turn. Exit code 1 on failure.

var _failed := false


func _init() -> void:
	_check(Rules.turn(Vector2i.RIGHT, 1) == Vector2i.DOWN, "right turn: RIGHT -> DOWN")
	_check(Rules.turn(Vector2i.RIGHT, -1) == Vector2i.UP, "left turn: RIGHT -> UP")
	var f := Vector2i.UP
	for i in 4:
		f = Rules.turn(f, 1)
	_check(f == Vector2i.UP, "four right turns return to start")
	quit(1 if _failed else 0)


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failed = true
