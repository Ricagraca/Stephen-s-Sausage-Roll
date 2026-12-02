class_name Sausage
extends Node2D
## Placeholder sausage: a capsule across two tiles. Only draws; rules come later.

## Tile size in pixels; must match LevelView.TILE_SIZE.
const TILE_SIZE: int = 64
const RAW_COLOR: Color = Color(0.95, 0.6, 0.6)
const COOKED_COLOR: Color = Color(0.55, 0.3, 0.15)
const BURNED_COLOR: Color = Color(0.1, 0.07, 0.05)
## Indexed by cook level: 0 raw, 1 cooked, 2 burned.
const LEVEL_COLORS: Array[Color] = [RAW_COLOR, COOKED_COLOR, BURNED_COLOR]

## First of the two tiles it covers (the left one, or the top one when vertical).
var grid_pos: Vector2i = Vector2i.ZERO
var horizontal: bool = true
## Which of the two sides (0 or 1) faces up; only that side is drawn.
var up_side: int = 0
## Cook level per side and per half: cooked[side][half], 0 raw, 1 cooked, 2 burned.
var cooked: Array = SausageRules.new_cooked()


## Both tiles it covers; later rules use this to test collisions.
func tiles() -> Array[Vector2i]:
	var second: Vector2i = grid_pos + (Vector2i.RIGHT if horizontal else Vector2i.DOWN)
	return [grid_pos, second]


## Slides the picture to a tile the rules already accepted (no checks here).
func show_state(new_pos: Vector2i, new_up_side: int) -> void:
	grid_pos = new_pos
	up_side = new_up_side
	queue_redraw()  # _draw only runs again when asked; the colour may have changed
	create_tween().tween_property(self, "position", Vector2(new_pos * TILE_SIZE), 0.15)


func _draw() -> void:
	var radius: float = TILE_SIZE * 0.35
	var half: float = TILE_SIZE / 2.0
	# Centres of the two end caps: the middle of the first and of the second tile.
	var a := Vector2(half, half)
	var b: Vector2 = a + (Vector2.RIGHT if horizontal else Vector2.DOWN) * TILE_SIZE
	var color_a: Color = LEVEL_COLORS[cooked[up_side][0]]
	var color_b: Color = LEVEL_COLORS[cooked[up_side][1]]
	var mid: Vector2 = (a + b) / 2.0
	# A capsule is a fat line with round ends; each half gets its own colour.
	draw_line(a, mid, color_a, radius * 2.0)
	draw_line(mid, b, color_b, radius * 2.0)
	draw_circle(a, radius, color_a)
	draw_circle(b, radius, color_b)
