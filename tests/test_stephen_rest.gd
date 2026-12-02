extends SceneTree
## Run: godot --headless --path . -s tests/test_stephen_rest.gd
## Checks Stephen ends every step exactly on a tile (no input => centred). Exit 1 on failure.


func _initialize() -> void:
	var g := Grid.from_text("...\n...")
	var s: Stephen = load("res://scenes/stephen.tscn").instantiate()
	root.add_child(s)
	var ok := s.is_at_rest()
	ok = ok and s.try_move(g, 1)
	ok = ok and not s.is_at_rest()  # mid-step: allowed to be between tiles
	ok = ok and not s.try_move(g, 1)  # input ignored while tweening
	await create_timer(0.4).timeout
	ok = ok and s.is_at_rest() and s.position == Vector2(64, 0)
	ok = ok and s.try_move(g, -1)
	await create_timer(0.4).timeout
	ok = ok and s.is_at_rest() and s.position == Vector2.ZERO
	print(("PASS" if ok else "FAIL") + " Stephen rests exactly on tiles")
	quit(0 if ok else 1)
