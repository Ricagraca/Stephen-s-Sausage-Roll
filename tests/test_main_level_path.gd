extends Node
## Run: godot --headless --path . res://tests/test_main_level_path.tscn
## A scene, not a -s script, because Main needs the Events autoload.
## Regression: the level picker packs Main into a PackedScene; only @export vars survive that.


func _ready() -> void:
	var main: Main = preload("res://scenes/main.tscn").instantiate()
	main.level_path = "res://levels/level_01.txt"
	var packed := PackedScene.new()
	packed.pack(main)
	var copy: Main = packed.instantiate()
	var ok: bool = copy.level_path == "res://levels/level_01.txt"
	print(("PASS " if ok else "FAIL ") + "level_path survives packing")
	get_tree().quit(0 if ok else 1)
