class_name Stephen
extends Node2D
## Placeholder Stephen: a circle with a line showing where he faces. Only draws.

## Tile size in pixels; must match LevelView.TILE_SIZE.
const TILE_SIZE: int = 64

var grid_pos: Vector2i = Vector2i.ZERO
## One of Vector2i.UP/DOWN/LEFT/RIGHT.
var facing: Vector2i = Vector2i.RIGHT
## Set both before add_child. The second player has another colour and no fork.
var body_color: Color = Color(0.95, 0.8, 0.2)
var has_fork: bool = true

# Angle the marker is drawn at. Tweened, so it lags behind `facing` during a turn.
var _angle: float = 0.0
var _tween: Tween


func _ready() -> void:
	_angle = Vector2(facing).angle()
	# Sausages are added after Stephen, so without this they would cover his fork.
	z_index = 1


func _draw() -> void:
	# Node origin is the tile's top-left corner, so the tile centre is half a tile away.
	var centre := Vector2(TILE_SIZE, TILE_SIZE) / 2.0
	draw_circle(centre, TILE_SIZE * 0.3, body_color)
	draw_line(centre, centre + Vector2.from_angle(_angle) * TILE_SIZE * 0.4, Color.BLACK, 4.0)
	if not has_fork:
		return
	# Fork: a bar filling the tile in front, drawn along the (tweened) angle so it swings.
	var dir := Vector2.from_angle(_angle)
	draw_line(centre + dir * TILE_SIZE * 0.5, centre + dir * TILE_SIZE * 1.4, Color.GRAY, 6.0)


## Turns 90 degrees (dir -1 left, 1 right). Returns false if rejected or still animating.
func try_turn(grid: Grid, dir: int) -> bool:
	if _tween != null and _tween.is_running():
		return false
	if not Rules.can_turn(grid, grid_pos, facing, dir):
		return false
	# State changes first; the animation below only catches the picture up.
	facing = Rules.turn(facing, dir)
	_tween = create_tween()
	_tween.tween_method(_set_angle, _angle, _angle + dir * PI / 2.0, 0.12)
	return true


## Steps one tile (dir 1 forward, -1 backward). Returns false if blocked or still animating.
func try_move(grid: Grid, dir: int) -> bool:
	if _tween != null and _tween.is_running():
		return false
	if not Rules.can_move(grid, grid_pos, facing, dir):
		return false
	grid_pos = Rules.step(grid_pos, facing, dir)
	_tween = create_tween()
	_tween.tween_property(self, "position", rest_position(grid_pos), 0.15)
	# Safety net: whatever the tween did, rest exactly on the tile.
	_tween.tween_callback(_snap_to_tile)
	return true


## Flashes red and shakes sideways to show Stephen is hurt.
func scream() -> void:
	_tween = create_tween()
	modulate = Color.RED
	for i in 3:
		_tween.tween_property(self, "position:x", position.x + 6.0, 0.03)
		_tween.tween_property(self, "position:x", position.x - 6.0, 0.03)
	_tween.tween_callback(_snap_to_tile)
	_tween.tween_callback(func() -> void: modulate = Color.WHITE)


## Steps onto a hot grill tile, flashes red, then is thrown back to his own tile.
## Purely visual: grid_pos does not change, so the game state is untouched.
func touch(target: Vector2i) -> void:
	_tween = create_tween()
	_tween.tween_property(self, "position", rest_position(target), 0.08)
	_tween.tween_callback(func() -> void: modulate = Color.RED)
	_tween.tween_interval(0.2)
	_tween.tween_property(self, "position", rest_position(grid_pos), 0.08)
	_tween.tween_callback(func() -> void: modulate = Color.WHITE)


## True while a step or turn animation runs.
func is_busy() -> bool:
	return _tween != null and _tween.is_running()


## Catches the picture up to a state the rules already accepted (no checks here).
func show_state(new_pos: Vector2i, new_facing: Vector2i) -> void:
	_tween = create_tween().set_parallel(true)
	if new_facing != facing:
		# angle_difference takes the short way round and also handles a 180 degree flip
		# (restart/undo), which a fixed quarter turn left pointing 90 degrees off.
		var target: float = _angle + angle_difference(_angle, Vector2(new_facing).angle())
		_tween.tween_method(_set_angle, _angle, target, 0.12)
		facing = new_facing
	if new_pos != grid_pos:
		grid_pos = new_pos
		_tween.tween_property(self, "position", rest_position(new_pos), 0.15)
	# Safety net: whatever the tween did, rest exactly on the tile.
	_tween.chain().tween_callback(_snap_to_tile)


## World position of a tile's top-left corner. Stephen's circle is drawn half a tile
## from this origin, so standing here means his centre is exactly on the tile centre.
static func rest_position(pos: Vector2i) -> Vector2:
	return Vector2(pos * TILE_SIZE)


## True when no animation runs and he stands exactly on his tile.
func is_at_rest() -> bool:
	var busy: bool = _tween != null and _tween.is_running()
	return not busy and position == rest_position(grid_pos)


func _snap_to_tile() -> void:
	position = rest_position(grid_pos)


func _set_angle(angle: float) -> void:
	_angle = angle
	queue_redraw()
