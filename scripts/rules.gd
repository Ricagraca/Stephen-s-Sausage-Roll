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


## True if the step would put Stephen's feet on a grill (he refuses, and screams).
static func steps_onto_grill(grid: Grid, pos: Vector2i, facing: Vector2i, dir: int) -> bool:
	var target: Vector2i = step(pos, facing, dir)
	return grid.in_bounds(target) and grid.get_tile(target) == Grid.Tile.GRILL


## A step is allowed if Stephen and his fork both stay on the map, and Stephen stays off
## water and off hot grills.
static func can_move(grid: Grid, pos: Vector2i, facing: Vector2i, dir: int) -> bool:
	var target: Vector2i = step(pos, facing, dir)
	if not grid.in_bounds(target) or grid.get_tile(target) in [Grid.Tile.WATER, Grid.Tile.GRILL]:
		return false
	# No climbing: Stephen can only step between tiles of the same elevation.
	if grid.get_elevation(target) != grid.get_elevation(pos):
		return false
	return _fork_ok(grid, target, facing)


## Water sits one level below the ground, so the fork may hang over it. Only the map edge
## stops it for now; walls will join this check when they exist.
static func _fork_ok(grid: Grid, pos: Vector2i, facing: Vector2i) -> bool:
	return grid.in_bounds(fork_tile(pos, facing))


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


## Applies one action to a game state and returns the NEW state, or null if not allowed.
## state = {pos: Vector2i, facing: Vector2i, sausages: Array of {pos, horizontal}}.
## action = "forward", "backward", "turn_left" or "turn_right". The input state is never changed,
## which is what makes undo (keep old states) and networking (replay actions) easy.
static func try_move(grid: Grid, state: Dictionary, action: String) -> Variant:
	var next: Variant = _move(grid, state, action)
	if next != null and _climbs(grid, state["sausages"], next["sausages"]):
		return null
	if next != null:
		cook(grid, state["sausages"], next["sausages"])
	return next


## A sausage has 2 sides (up and down), each split into two halves, one per tile.
## Rolling one tile flips it over, so the side that was up now touches the ground.
const SIDES: int = 2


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


## True if any sausage that moved ends on a different elevation than it started on.
## Blocking the push also blocks Stephen, because the whole action is then rejected.
static func _climbs(grid: Grid, before: Array, after: Array) -> bool:
	for i: int in before.size():
		if before[i]["pos"] == after[i]["pos"]:
			continue
		var level: int = grid.get_elevation(before[i]["pos"])
		for tile: Vector2i in sausage_tiles(after[i]):
			if grid.get_elevation(tile) != level:
				return true
	return false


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


## The movement part of try_move, before cooking.
static func _move(grid: Grid, state: Dictionary, action: String) -> Variant:
	var next: Dictionary = state.duplicate(true)
	if action == "turn_left" or action == "turn_right":
		return _try_turn(grid, next, -1 if action == "turn_left" else 1)
	if action == "backward":
		var back: Vector2i = step(state["pos"], state["facing"], -1)
		if not can_move(grid, state["pos"], state["facing"], -1):
			return null
		# Stepping back pushes a sausage behind him away, the same way a forward step does.
		var behind: int = sausage_at(state["sausages"], back)
		if behind >= 0:
			_push(next["sausages"], behind, -state["facing"])
		next["pos"] = back
		return next
	if action != "forward" or not can_move(grid, state["pos"], state["facing"], 1):
		return null
	# Stephen's own body must not step onto a sausage lying under the fork.
	var ahead: Vector2i = step(state["pos"], state["facing"], 1)
	if sausage_at(state["sausages"], ahead) >= 0:
		return null
	# The fork moves one tile forward and pushes whatever is in the tile it moves into.
	var hit: int = sausage_at(state["sausages"], fork_tile(ahead, state["facing"]))
	if hit >= 0:
		_push(next["sausages"], hit, state["facing"])
	next["pos"] = step(state["pos"], state["facing"], 1)
	return next


## Swings the fork (dir -1 left, 1 right) on `next`, a copy of the state, and returns it or null.
## The fork pushes a sausage in the tile it swings into, along the swing's direction of travel,
## so it never ends up lying over a sausage. It also pushes one on the corner tile it sweeps.
static func _try_turn(grid: Grid, next: Dictionary, dir: int) -> Variant:
	if not can_turn(grid, next["pos"], next["facing"], dir):
		return null
	var new_facing: Vector2i = turn(next["facing"], dir)
	# The bar sweeps the corner tile between the old and new fork tile on its way: it pushes
	# a sausage there towards where the fork is heading, before reaching its final tile.
	var corner: int = sausage_at(next["sausages"], next["pos"] + next["facing"] + new_facing)
	if corner >= 0:
		_push(next["sausages"], corner, new_facing)
	var hit: int = sausage_at(next["sausages"], fork_tile(next["pos"], new_facing))
	if hit >= 0:
		_push(next["sausages"], hit, turn(new_facing, dir))
		# A chain could shove a sausage onto Stephen's own tile; that swing is not allowed.
		if sausage_at(next["sausages"], next["pos"]) >= 0:
			return null
	next["facing"] = new_facing
	return next


## Moves sausage `index` one tile along `dir`. End-on = slide; sideways = roll, which also
## flips the side facing up. Nothing blocks a sausage: water and the map edge are allowed
## (it falls and the level is lost, decided elsewhere, #85), so this cannot fail.
static func _push(sausages: Array, index: int, dir: Vector2i) -> void:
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
			_push(sausages, other, dir)
	sausages[index] = moved
