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
	Grid.Tile.GRASS: Color(0.3, 0.72, 0.25),
	Grid.Tile.GRILL: Color(0.5, 0.12, 0.1),
	Grid.Tile.WALL: Color(0.62, 0.5, 0.38),
}
const WATER_SHADER: Shader = preload("res://assets/shaders/water.gdshader")
const GRILL_SHADER: Shader = preload("res://assets/shaders/grill.gdshader")
const SAUSAGE_SHADER: Shader = preload("res://assets/shaders/sausage.gdshader")
const SHIRT_COLOR: Color = Color(0.9, 0.25, 0.2)
const SKIN_COLOR: Color = Color(0.98, 0.78, 0.6)
const TROUSERS_COLOR: Color = Color(0.2, 0.25, 0.5)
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
	_add_ocean()
	_spawn_stephen()
	_stephen.rotation.y = atan2(-level.facing.y, level.facing.x)
	_place_camera()
	_state = {"pos": grid.stephen_start, "facing": level.facing, "sausages": []}
	for sausage: Dictionary in level.sausages:
		_spawn_sausage(sausage["pos"], sausage["horizontal"])
	SausageRules.cook_initial(grid, _state["sausages"])
	for i: int in _sausage_nodes.size():
		_paint_sausage(_sausage_nodes[i], _state["sausages"][i])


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
	_build_stephen_body()
	_spawn_fork()


## A little chef: legs, round shirt, head with eyes, a tall white hat and an arm to the fork.
## Local +x is the way he faces, so the eyes and arm are on the +x side.
func _build_stephen_body() -> void:
	for z: float in [-0.1, 0.1]:
		_add_block(Vector3(0, 0.12, z), Vector3(0.14, 0.24, 0.14), TROUSERS_COLOR, _body)
	var torso := CapsuleMesh.new()
	torso.radius = 0.22
	torso.height = 0.56
	_add_shape(torso, Vector3(0, 0.46, 0), SHIRT_COLOR)
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.34
	_add_shape(head, Vector3(0, 0.88, 0), SKIN_COLOR)
	var eye := SphereMesh.new()
	eye.radius = 0.035
	eye.height = 0.07
	for z: float in [-0.07, 0.07]:
		_add_shape(eye, Vector3(0.15, 0.92, z), Color(0.1, 0.1, 0.1))
	_add_block(Vector3(0, 1.08, 0), Vector3(0.3, 0.14, 0.3), Color.WHITE, _body)
	var puff := SphereMesh.new()
	puff.radius = 0.2
	puff.height = 0.34
	_add_shape(puff, Vector3(0, 1.24, 0), Color.WHITE)
	_add_block(Vector3(0.25, 0.42, 0), Vector3(0.4, 0.1, 0.1), SHIRT_COLOR, _body)


func _add_shape(mesh: PrimitiveMesh, pos: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	_body.add_child(node)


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
		var material := ShaderMaterial.new()
		material.shader = SAUSAGE_SHADER
		mesh.material = material
		var half := MeshInstance3D.new()
		half.mesh = mesh
		half.position.x = x
		# A cylinder stands along Y by default; turn it onto its side, along X.
		half.rotation.z = PI / 2.0
		roller.add_child(half)
		_add_cap(half, -x, material)
	_sausage_nodes.append(node)
	_state["sausages"].append({"pos": pos, "horizontal": horizontal})


## Rounded end of a sausage half: a squashed sphere sharing the half's material, so
## _paint_sausage colours both at once. side is +-0.5 along the half's own axis.
func _add_cap(half: MeshInstance3D, side: float, material: Material) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = SAUSAGE_RADIUS
	sphere.height = SAUSAGE_RADIUS * 2.0
	sphere.material = material
	var cap := MeshInstance3D.new()
	cap.mesh = sphere
	cap.position.y = side
	cap.scale.y = 0.35
	half.add_child(cap)


## Middle of the two tiles the sausage covers.
func _sausage_world(pos: Vector2i, horizontal: bool) -> Vector3:
	var second: Vector2i = pos + (Vector2i.RIGHT if horizontal else Vector2i.DOWN)
	return (grid_to_world(pos) + grid_to_world(second)) / 2.0


## Paints each half from cooked[side][half] (0 raw, 1 cooked, 2 burned): the up side on top,
## the down side underneath, so cooking is visible before the sausage is rolled over.
func _paint_sausage(node: Node3D, data: Dictionary) -> void:
	var cooked: Array = data.get("cooked", SausageRules.new_cooked())
	var up: int = data.get("up_side", 0)
	var down: int = SausageRules.down_side(up)
	for half: int in 2:
		var mesh: PrimitiveMesh = (node.get_child(0).get_child(half) as MeshInstance3D).mesh
		var material: ShaderMaterial = mesh.material
		material.set_shader_parameter("top_color", Sausage.LEVEL_COLORS[cooked[up][half]])
		material.set_shader_parameter("bottom_color", Sausage.LEVEL_COLORS[cooked[down][half]])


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
		var grill: Vector2i = _state["pos"] + _state["facing"] * dir
		_tween = create_tween()
		_tween.tween_property(_stephen, "position", grid_to_world(grill), STEP_TIME / 2.0)
		_tween.tween_interval(0.2)
		_tween.tween_property(_stephen, "position", grid_to_world(_state["pos"]), STEP_TIME / 2.0)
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


## Water is the ocean (see _add_ocean); grill uses an animated shader;
## grass gets a dirt block with a green top and tufts.
func _add_tile(tile: Grid.Tile, base: Vector3, h: float) -> void:
	if tile == Grid.Tile.WATER:
		return
	if tile == Grid.Tile.GRASS:
		var dirt := StandardMaterial3D.new()
		dirt.albedo_color = Color(0.45, 0.3, 0.18)
		_add_box(base + Vector3(0, h / 2.0, 0), Vector3(1, h, 1), dirt, self)
		# A slightly wider green slab on top, so the dirt shows only on the sides.
		_add_box(base + Vector3(0, h, 0), Vector3(1.0, 0.1, 1.0), _tile_material(tile), self)
		_add_tufts(base + Vector3(0, h + 0.05, 0))
		return
	_add_box(base + Vector3(0, h / 2.0, 0), Vector3(1, h, 1), _tile_material(tile), self)
	if tile == Grid.Tile.GRILL:
		_add_heat_light(base + Vector3(0, h + 0.4, 0))


## One big wavy sea under and around the map. Water tiles draw nothing themselves, so the
## water inside the level is the very same surface as the water outside it.
func _add_ocean() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	# Many small cells: the water shader bends the vertices, so it needs vertices to bend.
	plane.subdivide_width = 256
	plane.subdivide_depth = 256
	var sea := ShaderMaterial.new()
	sea.shader = WATER_SHADER
	plane.material = sea
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(grid.width / 2.0, WATER_HEIGHT - 0.02, grid.height / 2.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _tile_material(tile: Grid.Tile) -> Material:
	var shader: Shader = null
	if tile == Grid.Tile.WATER:
		shader = WATER_SHADER
	elif tile == Grid.Tile.GRILL:
		shader = GRILL_SHADER
	if shader != null:
		var shaded := ShaderMaterial.new()
		shaded.shader = shader
		return shaded
	var material := StandardMaterial3D.new()
	material.albedo_color = TILE_COLORS[tile]
	return material


## A warm light above a grill tile: it tints the sausages and the floor around it orange.
func _add_heat_light(pos: Vector3) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(1.0, 0.4, 0.1)
	light.light_energy = 1.2
	light.omni_range = 2.2
	add_child(light)


## A few blades of grass per tile. Seeded by position so the tufts never change between runs.
func _add_tufts(top: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(top.x), roundi(top.z)))
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = 0.04
	mesh.height = 0.22
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.75, 0.25)
	mesh.material = material
	for i: int in 6:
		var blade := MeshInstance3D.new()
		blade.mesh = mesh
		blade.position = top + Vector3(rng.randf_range(-0.4, 0.4), 0.09, rng.randf_range(-0.4, 0.4))
		blade.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3))
		add_child(blade)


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
