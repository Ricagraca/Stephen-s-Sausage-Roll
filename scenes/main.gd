class_name Main
extends Node2D
## Root scene: shows the chosen level and listens to the event bus.

const LEVEL_VIEW_SCENE: PackedScene = preload("res://scenes/level_view.tscn")

## Level file to play; empty keeps the level view's default. Set before entering the tree.
var level_path: String = ""


func _ready() -> void:
	# Loop is a property of the imported stream, so set it on a loaded copy.
	var music: AudioStreamMP3 = load("res://audio/music/calm.mp3")
	music.loop = true
	Audio.play_music(music)
	var view: LevelView = LEVEL_VIEW_SCENE.instantiate()
	if level_path != "":
		view.level_path = level_path
	add_child(view)
	Events.level_completed.connect(_on_level_completed)
	Events.level_reset.connect(_on_level_reset)
	Events.move_made.connect(_on_move_made)


func _on_level_completed() -> void:
	print("Main received: level_completed")


func _on_level_reset() -> void:
	print("Main received: level_reset")


func _on_move_made(direction: Vector2i) -> void:
	print("Main received: move_made ", direction)
