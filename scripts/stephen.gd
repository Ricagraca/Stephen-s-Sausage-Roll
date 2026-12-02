class_name Stephen
extends Node2D
## Placeholder Stephen: a circle with a line showing where he faces. Only draws.

## Tile size in pixels; must match LevelView.TILE_SIZE.
const TILE_SIZE: int = 64

var grid_pos: Vector2i = Vector2i.ZERO
## One of Vector2i.UP/DOWN/LEFT/RIGHT.
var facing: Vector2i = Vector2i.RIGHT


func _draw() -> void:
	# Node origin is the tile's top-left corner, so the tile centre is half a tile away.
	var centre := Vector2(TILE_SIZE, TILE_SIZE) / 2.0
	draw_circle(centre, TILE_SIZE * 0.3, Color(0.95, 0.8, 0.2))
	draw_line(centre, centre + Vector2(facing) * TILE_SIZE * 0.4, Color.BLACK, 4.0)
