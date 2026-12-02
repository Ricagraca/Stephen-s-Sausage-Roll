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
