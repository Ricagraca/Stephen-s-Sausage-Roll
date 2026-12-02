class_name Stephen
extends Node2D
## Placeholder Stephen: a circle with a line showing where he faces. Only draws.

## Tile size in pixels; must match LevelView.TILE_SIZE.
const TILE_SIZE: int = 64

var grid_pos: Vector2i = Vector2i.ZERO
## One of Vector2i.UP/DOWN/LEFT/RIGHT.
var facing: Vector2i = Vector2i.RIGHT

# Angle the marker is drawn at. Tweened, so it lags behind `facing` during a turn.
var _angle: float = 0.0
var _tween: Tween


## Turns 90 degrees (dir -1 left, 1 right). Returns false if rejected or still animating.
func try_turn(dir: int) -> bool:
	if _tween != null and _tween.is_running():
		return false
	if not Rules.can_turn(facing, dir):
		return false
	# State changes first; the animation below only catches the picture up.
	facing = Rules.turn(facing, dir)
	_tween = create_tween()
	_tween.tween_method(_set_angle, _angle, _angle + dir * PI / 2.0, 0.12)
	return true


func _set_angle(angle: float) -> void:
	_angle = angle
	queue_redraw()


func _ready() -> void:
	_angle = Vector2(facing).angle()


func _draw() -> void:
	# Node origin is the tile's top-left corner, so the tile centre is half a tile away.
	var centre := Vector2(TILE_SIZE, TILE_SIZE) / 2.0
	draw_circle(centre, TILE_SIZE * 0.3, Color(0.95, 0.8, 0.2))
	draw_line(centre, centre + Vector2.from_angle(_angle) * TILE_SIZE * 0.4, Color.BLACK, 4.0)
