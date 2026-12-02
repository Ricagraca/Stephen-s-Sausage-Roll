extends Control
## Single-player level picker: one button per .txt file found in levels/.

const LEVELS_DIR: String = "res://levels"
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const LOBBY_SCENE: String = "res://scenes/lobby.tscn"

@onready var _list: VBoxContainer = %List


func _ready() -> void:
	# Scanning the folder means a new level file shows up with no code change.
	var files: PackedStringArray = DirAccess.get_files_at(LEVELS_DIR)
	files.sort()
	for file: String in files:
		if file.get_extension() == "txt":
			_add_button(file.get_basename(), LEVELS_DIR + "/" + file)
	_add_button("Back", "")


func _add_button(label: String, path: String) -> void:
	var button := Button.new()
	button.text = label
	if path == "":
		button.pressed.connect(get_tree().change_scene_to_file.bind(LOBBY_SCENE))
	else:
		button.pressed.connect(_start.bind(path))
	_list.add_child(button)


func _start(path: String) -> void:
	# Main is configured before it enters the tree, so its _ready already sees the choice.
	var main: Main = MAIN_SCENE.instantiate()
	main.level_path = path
	var packed := PackedScene.new()
	packed.pack(main)
	get_tree().change_scene_to_packed(packed)
