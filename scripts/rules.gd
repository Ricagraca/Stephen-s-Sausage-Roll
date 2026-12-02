class_name Rules
extends RefCounted
## Pure game rules: data in, data out. No nodes, input or rendering.


## Facing after turning 90 degrees. dir is -1 (left, counter-clockwise on screen) or 1 (right).
static func turn(facing: Vector2i, dir: int) -> Vector2i:
	# y points down on screen, so rotating (x, y) -> (-y, x) is a clockwise (right) turn.
	if dir > 0:
		return Vector2i(-facing.y, facing.x)
	return Vector2i(facing.y, -facing.x)


## Tile the fork occupies: the one directly in front of Stephen.
static func fork_tile(pos: Vector2i, facing: Vector2i) -> Vector2i:
	return pos + facing


## A turn is allowed if the fork, swung to the new facing, stays on the map.
static func can_turn(grid: Grid, pos: Vector2i, facing: Vector2i, dir: int) -> bool:
	return _fork_ok(grid, pos, turn(facing, dir))


## Tile reached by stepping from pos. dir is 1 (forward) or -1 (backward).
static func step(pos: Vector2i, facing: Vector2i, dir: int) -> Vector2i:
	return pos + facing * dir


## A step is allowed if Stephen and his fork both stay on the map, and Stephen stays out of water.
static func can_move(grid: Grid, pos: Vector2i, facing: Vector2i, dir: int) -> bool:
	var target: Vector2i = step(pos, facing, dir)
	if not grid.in_bounds(target) or grid.get_tile(target) == Grid.Tile.WATER:
		return false
	return _fork_ok(grid, target, facing)


## Water sits one level below the ground, so the fork may hang over it. Only the map edge
## stops it for now; walls will join this check when they exist.
static func _fork_ok(grid: Grid, pos: Vector2i, facing: Vector2i) -> bool:
	return grid.in_bounds(fork_tile(pos, facing))
