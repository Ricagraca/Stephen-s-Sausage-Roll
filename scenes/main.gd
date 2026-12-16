class_name Main
extends Node2D
## Root scene: shows the chosen level and listens to the event bus.

const LEVEL_VIEW_SCENE: PackedScene = preload("res://scenes/level_view.tscn")
const LOBBY_SCENE: String = "res://scenes/lobby.tscn"
## The level an online game plays: it needs a P, or the second player has no Stephen.
const ONLINE_LEVEL: String = "res://levels/level_29_two_cooks.txt"
## How long the "partner left" message stays before going back to the lobby.
const LEAVE_DELAY: float = 3.0

## Level file to play; empty keeps the level view's default. Set before entering the tree.
@export var level_path: String = ""


func _ready() -> void:
	var view: LevelView = LEVEL_VIEW_SCENE.instantiate()
	if level_path != "":
		view.level_path = level_path
	elif Network.is_online():
		view.level_path = ONLINE_LEVEL
	add_child(view)
	Audio.play_background_music()
	Network.session_lost.connect(_on_session_lost)
	Events.level_completed.connect(_on_level_completed)
	Events.level_reset.connect(_on_level_reset)
	Events.move_made.connect(_on_move_made)


## Freezes the game, says why, then returns to the lobby.
func _on_session_lost() -> void:
	if get_tree().paused:
		return
	get_tree().paused = true
	var layer := CanvasLayer.new()
	# Above the level view's own "Game over" / "Level complete!" layer.
	layer.layer = 2
	var label := Label.new()
	label.text = "Your partner left the game"
	label.add_theme_font_size_override("font_size", 48)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(label)
	add_child(layer)
	# A SceneTreeTimer keeps running while the tree is paused.
	await get_tree().create_timer(LEAVE_DELAY).timeout
	get_tree().paused = false
	Network.leave()
	get_tree().change_scene_to_file(LOBBY_SCENE)


func _on_level_completed() -> void:
	print("Main received: level_completed")


func _on_level_reset() -> void:
	print("Main received: level_reset")


func _on_move_made(direction: Vector2i) -> void:
	print("Main received: move_made ", direction)
