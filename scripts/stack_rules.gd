class_name StackRules
extends RefCounted
## US-270: sausages lying on other sausages. Pure: data in, data out, like Rules.
## A sausage's "z" key is how many sausages it lies on (no key = on the ground).


## US-270: a sausage lying on one that moved goes along with it, unless a wall, higher ground
## or a sausage at its height is in the way (then it stays). Then every sausage settles on
## what is under it. False if a pushed sausage would enter higher ground, or drop off a ledge
## onto bare ground: as before, only a sausage lying on others can fall.
static func stack(grid: Grid, before: Array, after: Array, below: Array) -> bool:
	var carried: int = SausageRules.stabbed_index(before)
	for i: int in _by_height(grid, before):
		var dir: Vector2i = after[i]["pos"] - before[i]["pos"]
		if dir != Vector2i.ZERO and i != carried:
			_carry_riders(grid, before, after, i, dir)
	for i: int in _by_height(grid, before):
		if i != carried and not _settle(grid, before, after, below, i):
			return false
	return true


## Moves the sausages lying on sausage `i` one tile along `dir`, like i moved. They slide
## (the fork never holds them, but nothing rolls them either), so their up side stays.
static func _carry_riders(grid: Grid, before: Array, after: Array, i: int, dir: Vector2i) -> void:
	var level: int = SausageRules.base(grid, before[i]) + 1
	for j: int in before.size():
		if after[j] != before[j] or SausageRules.base(grid, before[j]) != level:
			continue
		# US-292: one held by a raised block (no "z") does not rest on sausage i, so i, lying
		# under its overhanging half, cannot move it.
		if before[j].get("z", 0) == 0:
			continue
		if not _touches(before[i], before[j]):
			continue
		var one: Array = [after[j].duplicate(true)]
		SausageRules.drag(grid, one, 0, dir)  # Alone in its list, so it shoves nothing.
		_set_base(grid, one[0], level)
		if not _rider_blocked(grid, after, j, one[0], level):
			after[j] = one[0]


## True if sausage `j`, moved to `moved` at height `level`, would hit a wall, higher ground or
## another sausage at that height.
static func _rider_blocked(
	grid: Grid, sausages: Array, j: int, moved: Dictionary, level: int
) -> bool:
	for tile: Vector2i in SausageRules.sausage_tiles(moved):
		if grid.get_tile(tile) == Grid.Tile.WALL or grid.get_elevation(tile) > level:
			return true
		if SausageRules.sausage_at_level(grid, sausages, tile, level, j) >= 0:
			return true
	return false


## Lets sausage `i` rest on the highest thing under either half: ground, or the top of another
## sausage. One half resting is enough, so it may hang over an edge. It keeps the height it
## had before the move unless nothing holds it there; then it falls (only if it was lying on
## sausages, or resting on a block, US-287). False if it would be inside higher ground or a
## ground sausage would drop.
static func _settle(grid: Grid, before: Array, after: Array, below: Array, i: int) -> bool:
	var level: int = SausageRules.base(grid, before[i])
	var rest: int = -1
	for tile: Vector2i in SausageRules.sausage_tiles(after[i]):
		var ground: int = grid.get_elevation(tile)
		if ground > level:
			return false
		rest = maxi(rest, ground)
		for other: Dictionary in after + below:
			if other != after[i] and tile in SausageRules.sausage_tiles(other):
				var top: int = SausageRules.base(grid, other) + 1
				if top <= level:
					rest = maxi(rest, top)
	# A ground sausage never drops, except one resting on a block with a half overhanging (US-287).
	if rest < level and before[i].get("z", 0) == 0 and not SausageRules.hangs(grid, before[i]):
		return false
	_set_base(grid, after[i], rest)
	return true


## Stores the height `level` of sausage `s` as "z" above the ground of its tile (0 = no key).
static func _set_base(grid: Grid, s: Dictionary, level: int) -> void:
	var z: int = level - SausageRules.ground(grid, s)
	if z == 0:
		s.erase("z")
	else:
		s["z"] = z


## True if the two sausages cover a common tile.
static func _touches(a: Dictionary, b: Dictionary) -> bool:
	for tile: Vector2i in SausageRules.sausage_tiles(a):
		if tile in SausageRules.sausage_tiles(b):
			return true
	return false


## Sausage indices from the lowest to the highest, so a stack is handled from the bottom up.
static func _by_height(grid: Grid, sausages: Array) -> Array[int]:
	var order: Array[int] = []
	for i: int in sausages.size():
		var level: int = SausageRules.base(grid, sausages[i])
		var at: int = 0
		while at < order.size() and SausageRules.base(grid, sausages[order[at]]) <= level:
			at += 1
		order.insert(at, i)
	return order
