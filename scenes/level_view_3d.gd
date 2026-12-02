class_name LevelView3D
extends Node3D
## Draws a Grid as 3D blocks: one box per tile, plus Stephen and his fork.
## Only renders; never changes the grid. Movement and sausages come in later PRs.

## Grid x -> world x, grid y -> world z (Godot 3D uses Y as "up").
const TILE_SIZE: float = 1.0
const GROUND_HEIGHT: float = 0.5

const TILE_COLORS: Dictionary = {
	Grid.Tile.WATER: Color(0.2, 0.4, 0.8),
	Grid.Tile.GRASS: Color(0.3, 0.7, 0.3),
	Grid.Tile.GRILL: Color(0.5, 0.12, 0.1),
}
const STEPHEN_COLOR: Color = Color(0.95, 0.85, 0.2)
const FORK_COLOR: Color = Color(0.75, 0.75, 0.8)

# Placeholder until levels are loaded from files (#61), same as the 2D view.
const DEMO_LEVEL: String = "~~~~~~~\n~..#..~\n~.###.~\n~S....~\n~~~~~~~"

## Seconds a step or turn takes; input is ignored until it ends (same idea as the 2D view).
const STEP_TIME: float = 0.15

var grid: Grid

var _stephen: Node3D
# What the rules work on; the blocks only mirror it. No sausages in 3D yet.
var _state: Dictionary = {}
var _tween: Tween


func _ready() -> void:
	grid = Grid.from_text(DEMO_LEVEL)
	if grid == null:
		push_error("LevelView3D: demo level text is malformed")
		return
	for y: int in grid.height:
		for x: int in grid.width:
			var tile: Grid.Tile = grid.get_tile(Vector2i(x, y))
			# Water sits lower than land so the island reads as raised ground.
			var h: float = 0.1 if tile == Grid.Tile.WATER else GROUND_HEIGHT
			_add_block(Vector3(x, h / 2.0, y), Vector3(1, h, 1), TILE_COLORS[tile])
	_spawn_stephen()
	_place_camera()
	_state = {"pos": grid.stephen_start, "facing": Vector2i.RIGHT, "sausages": []}


## Centre of a grid cell in world space, at ground level.
func grid_to_world(pos: Vector2i) -> Vector3:
	return Vector3(pos.x, GROUND_HEIGHT, pos.y) * TILE_SIZE


func _spawn_stephen() -> void:
	if grid.stephen_start == Vector2i(-1, -1):
		return
	# One parent node, so moving or rotating it carries body and fork together.
	_stephen = Node3D.new()
	add_child(_stephen)
	_stephen.position = grid_to_world(grid.stephen_start)
	_add_block(Vector3(0, 0.4, 0), Vector3(0.6, 0.8, 0.6), STEPHEN_COLOR, _stephen)
	_spawn_fork()


## Handle, crossbar and three tines, all blocks. Local +x is "forward", so the tines
## poke into the tile ahead of him (x = 1), where the rules say the fork is.
func _spawn_fork() -> void:
	_add_block(Vector3(0.55, 0.4, 0), Vector3(0.5, 0.1, 0.1), FORK_COLOR, _stephen)
	_add_block(Vector3(0.85, 0.4, 0), Vector3(0.1, 0.1, 0.6), FORK_COLOR, _stephen)
	for z: float in [-0.25, 0.0, 0.25]:
		_add_block(Vector3(1.15, 0.4, z), Vector3(0.5, 0.08, 0.08), FORK_COLOR, _stephen)


## Polled every frame so holding W/S keeps walking; _apply ignores calls mid-animation.
func _process(_delta: float) -> void:
	if _stephen == null:
		return
	if Input.is_action_pressed("move_forward"):
		_apply("forward")
	elif Input.is_action_pressed("move_backward"):
		_apply("backward")


func _unhandled_input(event: InputEvent) -> void:
	if _stephen == null:
		return
	if event.is_action_pressed("turn_left"):
		_apply("turn_left")
	elif event.is_action_pressed("turn_right"):
		_apply("turn_right")


## Asks the rules to do an action; if allowed, adopts the new state and animates to it.
func _apply(action: String) -> void:
	if _tween != null and _tween.is_running():
		return
	var dir: int = {"forward": 1, "backward": -1}.get(action, 0)
	if dir != 0 and Rules.steps_onto_grill(grid, _state["pos"], _state["facing"], dir):
		Events.stephen_screamed.emit()
		return
	var next: Variant = Rules.try_move(grid, _state, action)
	if next == null:
		return
	_state = next
	var facing: Vector2i = _state["facing"]
	# Grid +y is world +z, which flips the sign of the Y rotation. lerp_angle takes the short way.
	var yaw: float = _stephen.rotation.y
	var target_yaw: float = yaw + angle_difference(yaw, atan2(-facing.y, facing.x))
	_tween = create_tween().set_parallel()
	_tween.tween_property(_stephen, "position", grid_to_world(_state["pos"]), STEP_TIME)
	_tween.tween_property(_stephen, "rotation:y", target_yaw, STEP_TIME)


## Fixed camera high above the map, tilted about 65 degrees and turned slightly sideways,
## like the original game. The whole map stays in view instead of following Stephen.
func _place_camera() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	var centre := Vector3(grid.width / 2.0, 0.0, grid.height / 2.0)
	camera.fov = 45.0
	camera.position = centre + Vector3(3, 12, 5)
	camera.look_at(centre)


func _add_block(pos: Vector3, size: Vector3, color: Color, parent: Node3D = self) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
