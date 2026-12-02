class_name Rules
extends RefCounted
## Pure game rules: data in, data out. No nodes, input or rendering.


## Facing after turning 90 degrees. dir is -1 (left, counter-clockwise on screen) or 1 (right).
static func turn(facing: Vector2i, dir: int) -> Vector2i:
	# y points down on screen, so rotating (x, y) -> (-y, x) is a clockwise (right) turn.
	if dir > 0:
		return Vector2i(-facing.y, facing.x)
	return Vector2i(facing.y, -facing.x)


## Whether a turn is allowed. Always true until forks and sausages exist (#55+).
static func can_turn(_facing: Vector2i, _dir: int) -> bool:
	return true


## Tile reached by stepping from pos. dir is 1 (forward) or -1 (backward).
static func step(pos: Vector2i, facing: Vector2i, dir: int) -> Vector2i:
	return pos + facing * dir


## A step is allowed if it stays on the map and does not enter water.
static func can_move(grid: Grid, pos: Vector2i, facing: Vector2i, dir: int) -> bool:
	var target: Vector2i = step(pos, facing, dir)
	return grid.in_bounds(target) and grid.get_tile(target) != Grid.Tile.WATER
