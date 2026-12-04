class_name LevelView3D
extends Node3D
## Draws a Grid as 3D blocks: one box per tile, plus Stephen and his fork.
## Only renders; never changes the grid. Movement and sausages come in later PRs.

## Grid x -> world x, grid y -> world z (Godot 3D uses Y as "up").
const TILE_SIZE: float = 1.0
const GROUND_HEIGHT: float = 0.5
## Extra world height per elevation level (Grid.get_elevation).
const ELEVATION_STEP: float = 0.5

const TILE_COLORS: Dictionary = {
	Grid.Tile.WATER: Color(0.2, 0.4, 0.8),
	Grid.Tile.GRASS: Color(0.3, 0.7, 0.3),
	Grid.Tile.GRILL: Color(0.5, 0.12, 0.1),
	Grid.Tile.WALL: Color(0.45, 0.45, 0.5),
}
## Kenney (CC0) models. Both are about one tile wide; _add_tile squashes them to the tile height.
const WALL_MODEL: PackedScene = preload("res://assets/models/wall.glb")
const GRASS_MODEL: PackedScene = preload("res://assets/models/grass_block.glb")
## Native sizes of those models, measured once, so they can be scaled to exactly 1 x h x 1.
const WALL_MODEL_SIZE: Vector3 = Vector3(1.0, 1.1, 1.0)
const GRASS_MODEL_SIZE: Vector3 = Vector3(1.082, 1.0, 1.082)
const STEPHEN_COLOR: Color = Color(0.95, 0.85, 0.2)
const FORK_COLOR: Color = Color(0.75, 0.75, 0.8)

const SAUSAGE_RADIUS: float = 0.3
## Top of the water blocks (see _ready); a sunk sausage drops until it is below this.
const WATER_HEIGHT: float = 0.1
## Seconds a step or turn takes; input is ignored until it ends (same idea as the 2D view).
const STEP_TIME: float = 0.15

@export var level_path: String = "res://levels/level_01.txt"

var grid: Grid

var _stephen: Node3D
# Stephen's body only; it rises on raised tiles while the fork and sausages stay at ground level.
var _body: Node3D
# One Node3D per sausage, same order as _state["sausages"]; each holds two half-blocks.
var _sausage_nodes: Array[Node3D] = []
# What the rules work on; the blocks only mirror it.
var _state: Dictionary = {}
var _tween: Tween


func _ready() -> void:
	var level: LevelLoader = LevelLoader.parse(FileAccess.get_file_as_string(level_path))
	if level == null:
		push_error("LevelView3D: %s is malformed" % level_path)
		return
	grid = level.grid
	for y: int in grid.height:
		for x: int in grid.width:
			var tile: Grid.Tile = grid.get_tile(Vector2i(x, y))
			# Water sits lower than land so the island reads as raised ground.
			var h: float = 0.1 if tile == Grid.Tile.WATER else GROUND_HEIGHT
			# Raised tiles become taller blocks; the base stays on the floor.
			h += grid.get_elevation(Vector2i(x, y)) * ELEVATION_STEP
			_add_tile(tile, Vector3(x, 0.0, y), h)
	_spawn_stephen()
	_stephen.rotation.y = atan2(-level.facing.y, level.facing.x)
	_place_camera()
	_state = {"pos": grid.stephen_start, "facing": level.facing, "sausages": []}
	for sausage: Dictionary in level.sausages:
		_spawn_sausage(sausage["pos"], sausage["horizontal"])
	SausageRules.cook_initial(grid, _state["sausages"])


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
	_body = Node3D.new()
	_stephen.add_child(_body)
	_body.position.y = grid.get_elevation(grid.stephen_start) * ELEVATION_STEP
	_add_block(Vector3(0, 0.4, 0), Vector3(0.6, 0.8, 0.6), STEPHEN_COLOR, _body)
	_spawn_fork()


## Two half-cylinders so each half can get its own cooking colour. Node tree: node (position,
## yaw) -> roller (flips over when the sausage rolls) -> two halves. Local +x is along it.
func _spawn_sausage(pos: Vector2i, horizontal: bool) -> void:
	var node := Node3D.new()
	add_child(node)
	node.position = _sausage_world(pos, horizontal)
	# Half 0 must sit on the first tile. Yawed by -90 degrees, local +x points down the map
	# (towards the second tile), so both orientations keep half 0 first.
	node.rotation.y = 0.0 if horizontal else -PI / 2.0
	# The roller sits on the sausage's own axis so a flip spins it in place, not around the ground.
	var roller := Node3D.new()
	roller.position.y = SAUSAGE_RADIUS
	node.add_child(roller)
	for x: float in [-0.5, 0.5]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = SAUSAGE_RADIUS
		mesh.bottom_radius = SAUSAGE_RADIUS
		mesh.height = 1.0
		var material := StandardMaterial3D.new()
		material.albedo_color = Sausage.RAW_COLOR
		mesh.material = material
		var half := MeshInstance3D.new()
		half.mesh = mesh
		half.position.x = x
		# A cylinder stands along Y by default; turn it onto its side, along X.
		half.rotation.z = PI / 2.0
		roller.add_child(half)
	_sausage_nodes.append(node)
	_state["sausages"].append({"pos": pos, "horizontal": horizontal})


## Middle of the two tiles the sausage covers.
func _sausage_world(pos: Vector2i, horizontal: bool) -> Vector3:
	var second: Vector2i = pos + (Vector2i.RIGHT if horizontal else Vector2i.DOWN)
	return (grid_to_world(pos) + grid_to_world(second)) / 2.0


## Paints each half from cooked[up_side][half] (0 raw, 1 cooked, 2 burned).
func _paint_sausage(node: Node3D, data: Dictionary) -> void:
	var cooked: Array = data.get("cooked", SausageRules.new_cooked())
	var up: int = data.get("up_side", 0)
	for half: int in 2:
		var mesh: PrimitiveMesh = (node.get_child(0).get_child(half) as MeshInstance3D).mesh
		(mesh.material as StandardMaterial3D).albedo_color = Sausage.LEVEL_COLORS[cooked[up][half]]


## Moves the sausages to match _state; a roll flips the roller over (half a turn).
func _sync_sausages(old_sausages: Array) -> void:
	for i: int in _sausage_nodes.size():
		var data: Dictionary = _state["sausages"][i]
		var old: Dictionary = old_sausages[i]
		var node: Node3D = _sausage_nodes[i]
		var target: Vector3 = _sausage_world(data["pos"], data["horizontal"])
		if Rules.is_sunk(grid, data):
			target.y = WATER_HEIGHT - SAUSAGE_RADIUS * 2.0
		if target != node.position:
			_tween.tween_property(node, "position", target, STEP_TIME)
		if data.get("up_side", 0) == old.get("up_side", 0):
			_paint_sausage(node, data)
			continue
		var roller: Node3D = node.get_child(0)
		var delta: Vector2i = data["pos"] - old["pos"]
		var turn: float = (delta.y if data["horizontal"] else -delta.x) * PI
		_tween.tween_property(roller, "rotation:x", turn, STEP_TIME).as_relative()
		# Repaint at the end: the colour swap happens once the flip has landed.
		_tween.chain().tween_callback(_paint_sausage.bind(node, data))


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
	var old_sausages: Array = _state["sausages"].duplicate(true)
	_state = next
	var facing: Vector2i = _state["facing"]
	# Grid +y is world +z, which flips the sign of the Y rotation. lerp_angle takes the short way.
	var yaw: float = _stephen.rotation.y
	var target_yaw: float = yaw + angle_difference(yaw, atan2(-facing.y, facing.x))
	_tween = create_tween().set_parallel()
	_tween.tween_property(_stephen, "position", grid_to_world(_state["pos"]), STEP_TIME)
	_tween.tween_property(_stephen, "rotation:y", target_yaw, STEP_TIME)
	var lift: float = grid.get_elevation(_state["pos"]) * ELEVATION_STEP
	_tween.tween_property(_body, "position:y", lift, STEP_TIME)
	_sync_sausages(old_sausages)


## Fixed camera high above the map, tilted about 65 degrees and turned slightly sideways,
## like the original game. The whole map stays in view instead of following Stephen.
func _place_camera() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	var centre := Vector3(grid.width / 2.0, 0.0, grid.height / 2.0)
	camera.fov = 45.0
	# Back off in proportion to the map width so bigger levels still fit.
	camera.position = centre + Vector3(3, 12, 5) * maxf(1.0, grid.width / 7.0)
	camera.look_at(centre)


## Walls and grass use real models; water and grill stay boxes but get shiny or glowing materials.
func _add_tile(tile: Grid.Tile, base: Vector3, h: float) -> void:
	var model: PackedScene = null
	var native: Vector3 = Vector3.ONE
	if tile == Grid.Tile.WALL:
		model = WALL_MODEL
		native = WALL_MODEL_SIZE
	elif tile == Grid.Tile.GRASS:
		model = GRASS_MODEL
		native = GRASS_MODEL_SIZE
	if model != null:
		var node: Node3D = model.instantiate()
		node.position = base
		node.scale = Vector3(1.0 / native.x, h / native.y, 1.0 / native.z)
		add_child(node)
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = TILE_COLORS[tile]
	if tile == Grid.Tile.WATER:
		material.roughness = 0.1
		material.metallic_specular = 1.0
	elif tile == Grid.Tile.GRILL:
		# Glowing embers: emission ignores shadows, so the grill looks hot.
		material.emission_enabled = true
		material.emission = Color(1.0, 0.25, 0.05)
		material.emission_energy_multiplier = 0.8
	_add_box(base + Vector3(0, h / 2.0, 0), Vector3(1, h, 1), material, self)


func _add_block(pos: Vector3, size: Vector3, color: Color, parent: Node3D = self) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	_add_box(pos, size, material, parent)


func _add_box(pos: Vector3, size: Vector3, material: Material, parent: Node3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
