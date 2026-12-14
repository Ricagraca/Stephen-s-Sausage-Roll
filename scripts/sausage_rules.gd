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
## On a stack it is the lowest one (US-270), the one standing on the ground.
static func sausage_at(sausages: Array, tile: Vector2i, skip: int = -1) -> int:
	var found: int = -1
	for i in sausages.size():
		if i != skip and tile in sausage_tiles(sausages[i]):
			if found < 0 or sausages[i].get("z", 0) < sausages[found].get("z", 0):
				found = i
	return found


## Ground under a sausage (US-287): the highest of its two tiles. One half on a raised block is
## enough to hold it up, so the other half may hang over lower ground at the same height.
static func ground(grid: Grid, s: Dictionary) -> int:
	var top: int = 0
	for tile: Vector2i in sausage_tiles(s):
		top = maxi(top, grid.get_elevation(tile))
	return top


## True if its two halves lie over ground of different heights: it rests on a block and one
## half overhangs (US-287). Only such a sausage may drop to the floor when it is pushed off.
static func hangs(grid: Grid, s: Dictionary) -> bool:
	var tiles: Array[Vector2i] = sausage_tiles(s)
	return grid.get_elevation(tiles[0]) != grid.get_elevation(tiles[1])


## Height of the floor a sausage lies on (US-270): the ground under it (see ground) plus "z",
## how many levels it lies above that ground, on top of other sausages. "z" is only stored when
## not 0, so states without stacks look exactly as before.
static func base(grid: Grid, s: Dictionary) -> int:
	return ground(grid, s) + s.get("z", 0)


## Index of the sausage covering tile whose floor is at height `level`, or -1.
static func sausage_at_level(
	grid: Grid, sausages: Array, tile: Vector2i, level: int, skip: int = -1
) -> int:
	for i in sausages.size():
		if i != skip and tile in sausage_tiles(sausages[i]) and base(grid, sausages[i]) == level:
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
		# One lying on other sausages (US-270) does not touch the grill.
		if moved and s.get("z", 0) == 0:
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
			if grid.get_tile(tiles[seg]) == Grid.Tile.GRILL and s.get("z", 0) == 0:
				cooked[down][seg] = 1
		s["cooked"] = cooked


## True if pushing sausage `index` one tile along `dir` would put it, or a sausage it shoves
## along, on a wall tile, or roll it sideways into higher ground when `ledges` (US-287).
## Read-only: the sausages are not changed.
## Only sausages at the same height are shoved; a lower one is passed over (US-270).
static func push_hits_wall(
	grid: Grid, sausages: Array, index: int, dir: Vector2i, ledges: bool = true
) -> bool:
	var level: int = base(grid, sausages[index])
	var moved: Dictionary = sausages[index].duplicate()
	moved["pos"] = moved["pos"] + dir
	for tile in sausage_tiles(moved):
		if grid.get_tile(tile) == Grid.Tile.WALL:
			return true
		# US-287: rolled sideways into higher ground, it is held like by a wall, so the fork
		# stabs it. Pushed end-on into higher ground stays refused, as before.
		if ledges and grid.get_elevation(tile) > level and _rolls(sausages[index], dir):
			return true
		var other: int = sausage_at_level(grid, sausages, tile, level, index)
		if other >= 0 and push_hits_wall(grid, sausages, other, dir, ledges):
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
static func drag(grid: Grid, sausages: Array, index: int, dir: Vector2i) -> void:
	var up: int = sausages[index].get("up_side", 0)
	push(grid, sausages, index, dir)
	sausages[index]["up_side"] = up


## Moves sausage `index` one tile along `dir`. End-on = slide; sideways = roll, which also
## flips the side facing up. Nothing blocks a sausage: water and the map edge are allowed
## (it falls and the level is lost, decided elsewhere, #85), so this cannot fail.
## Only sausages at the same height are shoved along (US-270).
static func push(grid: Grid, sausages: Array, index: int, dir: Vector2i) -> void:
	var s: Dictionary = sausages[index]
	var level: int = base(grid, s)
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
		var other: int = sausage_at_level(grid, sausages, tile, level, index)
		if other >= 0:
			push(grid, sausages, other, dir)
	sausages[index] = moved


## True if a push along `dir` rolls sausage `s` (sideways to its length) instead of sliding it.
static func _rolls(s: Dictionary, dir: Vector2i) -> bool:
	var axis: Vector2i = Vector2i.RIGHT if s["horizontal"] else Vector2i.DOWN
	return dir != axis and dir != -axis
