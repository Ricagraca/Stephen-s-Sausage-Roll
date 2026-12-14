class_name LevelView3D
extends Node3D
## Draws a Grid as 3D blocks: one box per tile, plus Stephen and his fork.
## Only renders and forwards input; the rules decide every move.

## Grid x -> world x, grid y -> world z (Godot 3D uses Y as "up").
const TILE_SIZE: float = 1.0
const GROUND_HEIGHT: float = 0.5
## Extra world height per elevation level (Grid.get_elevation).
## Equal to a sausage's diameter (2 * SAUSAGE_RADIUS), so standing on a sausage
## looks exactly one level up.
const ELEVATION_STEP: float = 0.6

## Pokemon-style voxel skins for grass and water (made by tools/make_tiles.py). The box under
## each skin keeps the tile height; the skin's flat part is CAP_THICKNESS tall.
const CAP_MESHES: Dictionary = {
	Grid.Tile.WATER: preload("res://assets/models/water.obj"),
	Grid.Tile.GRASS: preload("res://assets/models/grass.obj"),
}
const CAP_THICKNESS: Dictionary = {Grid.Tile.WATER: 1.0 / 16.0, Grid.Tile.GRASS: 3.0 / 16.0}
## Colour of the block under the skin: earth below grass, deep water below the waves.
const BODY_COLORS: Dictionary = {
	Grid.Tile.WATER: Color(0.2, 0.42, 0.75),
	Grid.Tile.GRASS: Color(0.55, 0.38, 0.22),
}
const STEPHEN_COLOR: Color = Color(0.95, 0.85, 0.2)
const FORK_COLOR: Color = Color(0.75, 0.75, 0.8)
## How far a wall sticks up above the floor around it.
const WALL_HEIGHT: float = 0.6
const LADDER_COLOR: Color = Color(0.55, 0.35, 0.15)

const SAUSAGE_RADIUS: float = 0.3
## One tile of voxel sausage, round end at +x. Source: assets/models/sausage.vox.
const SAUSAGE_HALF_MESH: Mesh = preload("res://assets/models/sausage_half.obj")
## Top of the water blocks (see _ready); a sunk sausage drops until it is below this.
const WATER_HEIGHT: float = 0.1
## Seconds a step or turn takes; input is ignored until it ends (same idea as the 2D view).
const STEP_TIME: float = 0.15
## Rings of water drawn outside the map: off the map is water in the rules (Grid.get_tile),
## so the view shows it too, and the camera never sees the void.
const WATER_MARGIN: int = 8

@export var level_path: String = "res://levels/level_01.txt"

var grid: Grid

var _stephen: Node3D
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
	for y: int in range(-WATER_MARGIN, grid.height + WATER_MARGIN):
		for x: int in range(-WATER_MARGIN, grid.width + WATER_MARGIN):
			var tile: Grid.Tile = grid.get_tile(Vector2i(x, y))
			# Water sits lower than land so the island reads as raised ground.
			var h: float = 0.1 if tile == Grid.Tile.WATER else GROUND_HEIGHT
			# Raised tiles become taller blocks; the base stays on the floor.
			h += grid.get_elevation(Vector2i(x, y)) * ELEVATION_STEP
			if tile == Grid.Tile.WALL:
				h += WALL_HEIGHT
			# Raised tiles are also lighter: from above, height alone is hard to see.
			var color: Color = Palette.TILE_COLORS[tile].lightened(
				0.25 * grid.get_elevation(Vector2i(x, y))
			)
			if CAP_MESHES.has(tile):
				_add_capped_tile(Vector3(x, 0, y), h, tile, grid.get_elevation(Vector2i(x, y)))
			else:
				_add_block(Vector3(x, h / 2.0, y), Vector3(1, h, 1), color)
			if grid.get_ladder(Vector2i(x, y)) != Vector2i.ZERO:
				_add_ladder(Vector2i(x, y))
	_spawn_stephen()
	_stephen.rotation.y = atan2(-level.facing.y, level.facing.x)
	_place_camera()
	_state = {"pos": grid.stephen_start, "facing": level.facing, "sausages": []}
	for sausage: Dictionary in level.sausages:
		_spawn_sausage(sausage["pos"], sausage["horizontal"])
	SausageRules.cook_initial(grid, _state["sausages"])
	if level.ride:
		_state["ride"] = true


## Centre of the top face of a grid cell in world space.
func grid_to_world(pos: Vector2i) -> Vector3:
	var top: float = GROUND_HEIGHT + grid.get_elevation(pos) * ELEVATION_STEP
	return Vector3(pos.x, top, pos.y) * TILE_SIZE


func _spawn_stephen() -> void:
	if grid.stephen_start == Vector2i(-1, -1):
		return
	# One parent node, so moving or rotating it carries body and fork together.
	_stephen = Node3D.new()
	add_child(_stephen)
	_stephen.position = grid_to_world(grid.stephen_start)
	_add_block(Vector3(0, 0.4, 0), Vector3(0.6, 0.8, 0.6), STEPHEN_COLOR, _stephen)
	_spawn_fork()


## Two rails and a few rungs against the side of the higher block next to this tile.
func _add_ladder(pos: Vector2i) -> void:
	var dir: Vector2i = grid.get_ladder(pos)
	var ladder := Node3D.new()
	add_child(ladder)
	ladder.position = grid_to_world(pos) + Vector3(dir.x, 0, dir.y) * 0.45
	# Same yaw rule as Stephen: local +x then points at the wall.
	ladder.rotation.y = atan2(-dir.y, dir.x)
	var rail := Vector3(0.08, ELEVATION_STEP + 0.2, 0.08)
	for z: float in [-0.25, 0.25]:
		_add_block(Vector3(0, rail.y / 2.0, z), rail, LADDER_COLOR, ladder)
	# One rung every 0.2, up to just above the top of the wall.
	for rung: int in int(rail.y / 0.2):
		var height: float = 0.1 + rung * 0.2
		_add_block(Vector3(0, height, 0), Vector3(0.06, 0.05, 0.5), LADDER_COLOR, ladder)


## Two voxel halves so each half can get its own cooking colour. Node tree: node (position,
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
		var half := MeshInstance3D.new()
		half.mesh = SAUSAGE_HALF_MESH
		half.position.x = x
		# The mesh is shared; the colour lives on the node so each half cooks on its own.
		var material := StandardMaterial3D.new()
		material.albedo_color = Palette.RAW_COLOR
		# The mesh's own colours (marks, flecks) tint the cooking colour. The glossy clearcoat
		# on top is what makes it look juicy.
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.3
		material.clearcoat_enabled = true
		material.clearcoat = 1.0
		material.clearcoat_roughness = 0.25
		material.rim_enabled = true
		material.rim = 0.35
		half.material_override = material
		# Turn the first half around so its round end points outwards.
		half.rotation.y = PI if x < 0.0 else 0.0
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
		var part: MeshInstance3D = node.get_child(0).get_child(half)
		(part.material_override as StandardMaterial3D).albedo_color = (
			Palette.COOK_COLORS[cooked[up][half]]
		)


## Moves the sausages to match _state; a roll flips the roller over (half a turn).
func _sync_sausages(old_sausages: Array) -> void:
	for i: int in _sausage_nodes.size():
		var data: Dictionary = _state["sausages"][i]
		var old: Dictionary = old_sausages[i]
		var node: Node3D = _sausage_nodes[i]
		var target: Vector3 = _sausage_world(data["pos"], data["horizontal"])
		# On the fork it is at Stephen's height, whatever the floor below it is.
		if data.get("stabbed", false):
			target.y = grid_to_world(_state["pos"]).y
		# Lying on other sausages (US-270): one level up per sausage under it.
		target.y += data.get("z", 0) * ELEVATION_STEP
		if Rules.is_sunk(grid, data):
			target.y = WATER_HEIGHT - SAUSAGE_RADIUS * 2.0
		if target != node.position:
			_tween_to(node, target)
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
	var heading: Vector2i = _state["facing"]
	var riding: bool = _state.has("on")
	if dir != 0 and not riding and Rules.steps_onto_grill(grid, _state["pos"], heading, dir):
		Events.stephen_screamed.emit()
		_touch_grill(action)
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
	_tween.tween_property(_stephen, "rotation:y", target_yaw, STEP_TIME)
	# On a sausage his feet are on top of it: he drops from the ledge onto it.
	var lift := Vector3.ZERO
	if _state.has("on"):
		var z: int = _state["sausages"][_state["on"]].get("z", 0)
		lift.y = SAUSAGE_RADIUS * 2.0 + z * ELEVATION_STEP
	_tween_to(_stephen, grid_to_world(_state["pos"]) + lift)
	_sync_sausages(old_sausages)


## Onto the grill and back. Sausages pushed on the way stay where they rolled.
func _touch_grill(action: String) -> void:
	var after: Variant = Rules.grill_touch(grid, _state, action)
	if after == null:
		return
	var old_sausages: Array = _state["sausages"].duplicate(true)
	_state = after
	var dir: int = 1 if action == "forward" else -1
	var target: Vector2i = Rules.step(_state["pos"], _state["facing"], dir)
	_tween = create_tween().set_parallel()
	_bounce(_stephen, grid_to_world(target) - _stephen.position)
	var carried: int = SausageRules.stabbed_index(_state["sausages"])
	if carried >= 0:
		var moved: Vector2i = target - _state["pos"]
		_bounce(_sausage_nodes[carried], Vector3(moved.x, 0, moved.y) * TILE_SIZE)
	_sync_sausages(old_sausages)


## Slides a node by offset, holds it there for a moment and slides it back.
func _bounce(node: Node3D, offset: Vector3) -> void:
	var home: Vector3 = node.position
	var half: float = STEP_TIME / 2.0
	_tween.tween_property(node, "position", home + offset, half)
	_tween.tween_property(node, "position", home, half).from(home + offset).set_delay(half + 0.2)


## A flat step is one slide. A ladder is two moves: up then across, or across then down.
## The second move uses a delay, so Stephen and a carried sausage can climb side by side.
func _tween_to(node: Node3D, target: Vector3) -> void:
	var from: Vector3 = node.position
	if is_equal_approx(from.y, target.y):
		_tween.tween_property(node, "position", target, STEP_TIME)
		return
	var corner := Vector3(from.x, target.y, from.z)
	if target.y < from.y:
		corner = Vector3(target.x, from.y, target.z)
	_tween.tween_property(node, "position", corner, STEP_TIME)
	_tween.tween_property(node, "position", target, STEP_TIME).set_delay(STEP_TIME)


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


## A plain box up to the skin, then the voxel skin on top. Total height stays `h`.
func _add_capped_tile(base: Vector3, h: float, tile: Grid.Tile, elevation: int) -> void:
	var cap: float = CAP_THICKNESS[tile]
	var body_color: Color = BODY_COLORS[tile].lightened(0.25 * elevation)
	_add_block(base + Vector3(0, (h - cap) / 2.0, 0), Vector3(1, h - cap, 1), body_color)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	# Raised tiles get a brighter skin, same trick as the lightened blocks.
	var brightness: float = 1.0 + 0.2 * elevation
	material.albedo_color = Color(brightness, brightness, brightness)
	material.roughness = 0.8
	var skin := MeshInstance3D.new()
	skin.mesh = CAP_MESHES[tile]
	skin.material_override = material
	skin.position = base + Vector3(0, h - cap, 0)
	add_child(skin)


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
