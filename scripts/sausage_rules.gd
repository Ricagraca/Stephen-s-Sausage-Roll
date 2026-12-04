class_name SausageRules
extends RefCounted
## Pure sausage rules: where a sausage lies, how it is pushed and how it cooks.
## Data in, data out. No nodes, input or rendering. Rules calls these from try_move.

## A sausage has 2 sides (up and down), each split into two halves, one per tile.
## Rolling one tile flips it over, so the side that was up now touches the ground.
const SIDES: int = 2


## Both tiles a sausage dict {pos, horizontal} covers; pos is the left/top one.
static func sausage_tiles(s: Dictionary) -> Array[Vector2i]:
	var along: Vector2i = Vector2i.RIGHT if s["horizontal"] else Vector2i.DOWN
	return [s["pos"], s["pos"] + along]


## Index of the sausage covering tile, or -1. `skip` lets a sausage ignore itself.
static func sausage_at(sausages: Array, tile: Vector2i, skip: int = -1) -> int:
	for i in sausages.size():
		if i != skip and tile in sausage_tiles(sausages[i]):
			return i
	return -1


## Fresh cook levels: cooked[side][segment], all raw.
static func new_cooked() -> Array:
	var cooked: Array = []
	for i in SIDES:
		cooked.append([0, 0])
	return cooked


## Side touching the ground: the one opposite the side facing up.
static func down_side(up_side: int) -> int:
	return (up_side + SIDES / 2) % SIDES


## Cooks the down side of every sausage that moved or rolled this turn.
## Each side has two 1x1 segments, one per tile, with their own level: 0 raw, 1 cooked,
## 2 burned. A segment on a grill gains one level, so a second pass over a grill burns it.
## Sausages that did not move are skipped, otherwise turning in place would keep cooking.
## state["cooked"][side][segment] is stored per sausage, so sausages never share levels.
static func cook(grid: Grid, before: Array, after: Array) -> void:
	for i in after.size():
		var s: Dictionary = after[i]
		var cooked: Array = s.get("cooked", new_cooked())
		var old: Dictionary = before[i]
		var moved: bool = s["pos"] != old["pos"] or s.get("up_side", 0) != old.get("up_side", 0)
		if moved:
			var down: int = down_side(s.get("up_side", 0))
			var tiles: Array[Vector2i] = sausage_tiles(s)
			for seg in tiles.size():
				if grid.get_tile(tiles[seg]) == Grid.Tile.GRILL:
					cooked[down][seg] = mini(cooked[down][seg] + 1, 2)
		s["cooked"] = cooked


## Level start: a sausage already lying on a grill has been cooking on its down side, so
## cook that side once. Without this the first roll off a grill would show a raw sausage.
static func cook_initial(grid: Grid, sausages: Array) -> void:
	for s: Dictionary in sausages:
		var cooked: Array = s.get("cooked", new_cooked())
		var down: int = down_side(s.get("up_side", 0))
		var tiles: Array[Vector2i] = sausage_tiles(s)
		for seg in tiles.size():
			if grid.get_tile(tiles[seg]) == Grid.Tile.GRILL:
				cooked[down][seg] = 1
		s["cooked"] = cooked


## True if pushing sausage `index` one tile along `dir` would put it, or a sausage it shoves
## along, on a wall tile. Read-only: the sausages are not changed.
static func push_hits_wall(grid: Grid, sausages: Array, index: int, dir: Vector2i) -> bool:
	var moved: Dictionary = sausages[index].duplicate()
	moved["pos"] = moved["pos"] + dir
	for tile in sausage_tiles(moved):
		if grid.get_tile(tile) == Grid.Tile.WALL:
			return true
		var other: int = sausage_at(sausages, tile, index)
		if other >= 0 and push_hits_wall(grid, sausages, other, dir):
			return true
	return false


## Index of the sausage stabbed on the fork (state key "stabbed"), or -1.
static func stabbed_index(sausages: Array) -> int:
	for i in sausages.size():
		if sausages[i].get("stabbed", false):
			return i
	return -1


## Carries the stabbed sausage one tile along `dir` with the fork. Like push, but it never
## rolls: the fork holds it, so the side facing up stays the same.
static func drag(sausages: Array, index: int, dir: Vector2i) -> void:
	var up: int = sausages[index].get("up_side", 0)
	push(sausages, index, dir)
	sausages[index]["up_side"] = up


## Copy of sausage `s` turned 90 degrees around `center` (dir -1 left, 1 right, as Rules.turn).
## The first half may end up on the second tile, so the cook levels swap to follow their halves.
static func rotate_about(s: Dictionary, center: Vector2i, dir: int) -> Dictionary:
	var tiles: Array[Vector2i] = sausage_tiles(s)
	var a: Vector2i = center + _turn_offset(tiles[0] - center, dir)
	var b: Vector2i = center + _turn_offset(tiles[1] - center, dir)
	var moved: Dictionary = s.duplicate(true)
	moved["horizontal"] = a.y == b.y
	moved["pos"] = Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	if a != moved["pos"]:
		for side: Array in moved.get("cooked", []):
			side.reverse()
	return moved


## Same maths as Rules.turn (y points down); kept here so the two rule files stay independent.
static func _turn_offset(offset: Vector2i, dir: int) -> Vector2i:
	if dir > 0:
		return Vector2i(-offset.y, offset.x)
	return Vector2i(offset.y, -offset.x)


## Moves sausage `index` one tile along `dir`. End-on = slide; sideways = roll, which also
## flips the side facing up. Nothing blocks a sausage: water and the map edge are allowed
## (it falls and the level is lost, decided elsewhere, #85), so this cannot fail.
static func push(sausages: Array, index: int, dir: Vector2i) -> void:
	var s: Dictionary = sausages[index]
	var axis: Vector2i = Vector2i.RIGHT if s["horizontal"] else Vector2i.DOWN
	var rolls: bool = dir != axis and dir != -axis
	var up: int = s.get("up_side", 0)
	# Copy first so extra keys (like "cooked") survive the push.
	var moved: Dictionary = s.duplicate(true)
	moved["pos"] = s["pos"] + dir
	moved["up_side"] = 1 - up if rolls else up
	for tile in sausage_tiles(moved):
		# A sausage in the way gets pushed the same way (it rolls if the push is sideways to it).
		# Recomputed per tile: pushing it away may also have freed the second tile.
		var other: int = sausage_at(sausages, tile, index)
		if other >= 0:
			push(sausages, other, dir)
	sausages[index] = moved
