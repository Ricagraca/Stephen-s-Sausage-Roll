class_name LevelView
extends Node2D
## Draws a Grid as coloured squares. Only renders; never changes the grid.

## Pixels per grid tile. World position = grid position * TILE_SIZE.
const TILE_SIZE: int = 64

const TILE_COLORS: Dictionary = {
	Grid.Tile.WATER: Color(0.2, 0.4, 0.8),
	Grid.Tile.GRASS: Color(0.3, 0.7, 0.3),
	Grid.Tile.GRILL: Color(0.5, 0.12, 0.1),
}

const STEPHEN_SCENE: PackedScene = preload("res://scenes/stephen.tscn")

# Placeholder until levels are loaded from files (#61).
const DEMO_LEVEL: String = "~~~~~~~\n~..#..~\n~.###.~\n~S....~\n~~~~~~~"

var grid: Grid

var _stephen: Stephen

@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	grid = Grid.from_text(DEMO_LEVEL)
	if grid == null:
		push_error("LevelView: demo level text is malformed")
		return
	# Camera2D looks at its own position, so put it at the middle of the level.
	_camera.position = Vector2(grid.width, grid.height) * TILE_SIZE / 2.0
	_spawn_stephen()
	queue_redraw()


## Top-left corner, in world pixels, of the tile at a grid position.
func grid_to_world(pos: Vector2i) -> Vector2:
	return Vector2(pos * TILE_SIZE)


func _spawn_stephen() -> void:
	if grid.stephen_start == Vector2i(-1, -1):
		return
	_stephen = STEPHEN_SCENE.instantiate()
	add_child(_stephen)
	_stephen.grid_pos = grid.stephen_start
	_stephen.position = grid_to_world(grid.stephen_start)


func _unhandled_input(event: InputEvent) -> void:
	if _stephen == null:
		return
	if event.is_action_pressed("turn_left"):
		_stephen.try_turn(grid, -1)
	elif event.is_action_pressed("turn_right"):
		_stephen.try_turn(grid, 1)


## Polled every frame (not via key events) so holding W/S keeps walking: try_move
## rejects calls while a step animates, so he moves again the moment he lands.
func _process(_delta: float) -> void:
	if _stephen == null:
		return
	if Input.is_action_pressed("move_forward"):
		_stephen.try_move(grid, 1)
	elif Input.is_action_pressed("move_backward"):
		_stephen.try_move(grid, -1)


func _draw() -> void:
	if grid == null:
		return
	var size := Vector2(TILE_SIZE, TILE_SIZE)
	for y in grid.height:
		for x in grid.width:
			var pos := Vector2i(x, y)
			draw_rect(Rect2(grid_to_world(pos), size), TILE_COLORS[grid.get_tile(pos)])
