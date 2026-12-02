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
	_test_move()
	_test_fork()
	quit(1 if _failed else 0)


func _test_move() -> void:
	# Row 0: water, grass, grill, grass.  Row 1 is all grass.
	var g := Grid.from_text("~.#.\n....")
	_check(Rules.can_move(g, Vector2i(1, 0), Vector2i.RIGHT, 1), "forward onto grill")
	_check(not Rules.can_move(g, Vector2i(1, 0), Vector2i.LEFT, 1), "blocked by water")
	_check(not Rules.can_move(g, Vector2i(0, 1), Vector2i.LEFT, 1), "blocked by map edge")
	_check(not Rules.can_move(g, Vector2i(3, 1), Vector2i.DOWN, 1), "blocked by bottom edge")
	_check(Rules.can_move(g, Vector2i(1, 0), Vector2i.LEFT, -1), "backward onto grill side")
	_check(not Rules.can_move(g, Vector2i(1, 0), Vector2i.RIGHT, -1), "backward into water")
	_check(Rules.step(Vector2i(2, 2), Vector2i.UP, -1) == Vector2i(2, 3), "backward = opposite")


func _test_fork() -> void:
	# Row 0: water, grass x3.  Row 1 is all grass.
	var g := Grid.from_text("~...\n....")
	_check(Rules.fork_tile(Vector2i(1, 1), Vector2i.UP) == Vector2i(1, 0), "fork is in front")
	_check(not Rules.can_move(g, Vector2i(2, 0), Vector2i.LEFT, 1), "fork would enter water")
	_check(not Rules.can_move(g, Vector2i(2, 1), Vector2i.RIGHT, 1), "fork would leave map")
	_check(not Rules.can_turn(g, Vector2i(1, 1), Vector2i.RIGHT, -1), "turn swings fork into water")
	_check(Rules.can_turn(g, Vector2i(2, 1), Vector2i.RIGHT, -1), "turn with fork on land")


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failed = true
