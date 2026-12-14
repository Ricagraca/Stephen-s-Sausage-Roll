extends SceneTree
## Run: godot --headless --path . -s tests/test_ledge_stab.gd
## US-287: a sausage rolled sideways into higher ground is held like by a wall, so the fork stabs
## it; pushed end-on into higher ground it is still refused; and a stabbed sausage comes off the
## fork when Stephen backs away and drags it against a ledge. Exit code 1 on failure.

var _failed := false


func _init() -> void:
	_test_side_stab()
	_test_end_on_refused()
	_test_ledge_release()
	quit(1 if _failed else 0)


## A standing sausage rolled left into the raised tile at (0,1): it stays and gets stabbed.
func _test_side_stab() -> void:
	var g := Grid.from_text("....\n....\n....\n\n0000\n1000\n0000")
	var state := {"pos": Vector2i(3, 2), "facing": Vector2i.LEFT, "sausages": [_sau(1, 1)]}
	var next: Variant = Rules.try_move(g, state, "forward")
	var ok: bool = next != null and next["sausages"][0]["pos"] == Vector2i(1, 1)
	_check(ok and next["sausages"][0].get("stabbed", false), "side push into a ledge stabs")


## The same sausage pushed along its length into the raised tile at (1,0): refused, no stab.
func _test_end_on_refused() -> void:
	var g := Grid.from_text("...\n...\n...\n...\n...\n\n010\n000\n000\n000\n000")
	var state := {"pos": Vector2i(1, 4), "facing": Vector2i.UP, "sausages": [_sau(1, 1)]}
	_check(Rules.try_move(g, state, "forward") == null, "end-on push into a ledge is refused")


## Stabbed through its side, dragged backward against the raised tile at (2,1): it comes off and
## the fork ends outside it.
func _test_ledge_release() -> void:
	var g := Grid.from_text(".....\n.....\n.....\n\n00000\n00100\n00000")
	var sausage := _sau(1, 1)
	sausage["stabbed"] = true
	var state := {"pos": Vector2i(2, 2), "facing": Vector2i.LEFT, "sausages": [sausage]}
	var next: Variant = Rules.try_move(g, state, "backward")
	var ok: bool = next != null and not next["sausages"][0].get("stabbed", false)
	ok = ok and next["sausages"][0]["pos"] == Vector2i(1, 1)
	_check(ok, "dragged against a ledge, it comes off the fork")
	if ok:
		var fork: Vector2i = Rules.fork_tile(next["pos"], next["facing"])
		_check(not fork in SausageRules.sausage_tiles(next["sausages"][0]), "fork ends outside it")


func _sau(x: int, y: int) -> Dictionary:
	return {"pos": Vector2i(x, y), "horizontal": false, "cooked": SausageRules.new_cooked()}


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failed = true
