class_name Rules
extends RefCounted
## Pure game rules: data in, data out. No nodes, input or rendering.

## Moves for the partner (the player without a fork), one step along a direction.
const PARTNER_MOVES: Dictionary = {
	"right": Vector2i.RIGHT, "down": Vector2i.DOWN, "left": Vector2i.LEFT, "up": Vector2i.UP
}


## Facing after turning 90 degrees. dir is -1 (left, counter-clockwise on screen) or 1 (right).
static func turn(facing: Vector2i, dir: int) -> Vector2i:
	# y points down on screen, so rotating (x, y) -> (-y, x) is a clockwise (right) turn.
	if dir > 0:
		return Vector2i(-facing.y, facing.x)
	return Vector2i(facing.y, -facing.x)


## Tile the fork occupies: the one directly in front of Stephen.
static func fork_tile(pos: Vector2i, facing: Vector2i) -> Vector2i:
	return pos + facing


## A turn is allowed if the fork is blocked neither on the corner it swings across nor on the
## tile it ends on.
static func can_turn(grid: Grid, pos: Vector2i, facing: Vector2i, dir: int) -> bool:
	var new_facing: Vector2i = turn(facing, dir)
	var swept: Vector2i = pos + facing + new_facing
	return not _is_solid(grid, pos, swept) and _fork_ok(grid, pos, new_facing)


## Tile reached by stepping from pos. dir is 1 (forward) or -1 (backward).
static func step(pos: Vector2i, facing: Vector2i, dir: int) -> Vector2i:
	return pos + facing * dir


## True if the step would put Stephen's feet on a grill (he refuses, and screams).
static func steps_onto_grill(grid: Grid, pos: Vector2i, facing: Vector2i, dir: int) -> bool:
	var target: Vector2i = step(pos, facing, dir)
	return grid.in_bounds(target) and grid.get_tile(target) == Grid.Tile.GRILL


## A step onto a hot grill: Stephen touches it and jumps back, but loose sausages he pushed on
## the way stay where they rolled. Returns the state after that (same pos and facing), or null if
## he cannot even touch it: the step would be blocked anyway, climbs, or would stab or drop a
## sausage. The sausage on the fork comes back with him. action is "forward" or "backward".
static func grill_touch(grid: Grid, state: Dictionary, action: String) -> Variant:
	if state.has("on"):
		return null
	var dir: int = 1 if action == "forward" else -1
	if not steps_onto_grill(grid, state["pos"], state["facing"], dir):
		return null
	var target: Vector2i = step(state["pos"], state["facing"], dir)
	if grid.get_elevation(target) != grid.get_elevation(state["pos"]):
		return null
	var next: Variant = try_move(grid.with_tile(target, Grid.Tile.GRASS), state, action)
	if next == null:
		return null
	var before: Array = state["sausages"]
	var carried: int = SausageRules.stabbed_index(before)
	if SausageRules.stabbed_index(next["sausages"]) != carried:
		return null
	var after: Dictionary = state.duplicate(true)
	for i: int in before.size():
		if i != carried:
			after["sausages"][i] = next["sausages"][i]
			# Cook again below: try_move cooked as if the touched tile were grass.
			var cooked: Array = before[i].get("cooked", SausageRules.new_cooked())
			after["sausages"][i]["cooked"] = cooked.duplicate(true)
	SausageRules.cook(grid, before, after["sausages"])
	return after


## A step is allowed if Stephen stays on the map, off water and off hot grills, and his fork
## is not blocked.
static func can_move(grid: Grid, pos: Vector2i, facing: Vector2i, dir: int) -> bool:
	return _can_stand(grid, pos, step(pos, facing, dir), facing)


## True if Stephen may go from `pos` to the neighbour `target` and then face `facing` there.
static func _can_stand(grid: Grid, pos: Vector2i, target: Vector2i, facing: Vector2i) -> bool:
	if (
		not grid.in_bounds(target)
		or grid.get_tile(target) in [Grid.Tile.WATER, Grid.Tile.GRILL, Grid.Tile.WALL]
	):
		return false
	if (
		grid.get_elevation(target) != grid.get_elevation(pos)
		and not _ladder_joins(grid, pos, target)
	):
		return false
	return _fork_ok(grid, target, facing)


## True if the lower of two neighbouring tiles has a ladder up to the other, one level higher.
static func _ladder_joins(grid: Grid, a: Vector2i, b: Vector2i) -> bool:
	var rise: int = grid.get_elevation(b) - grid.get_elevation(a)
	var low: Vector2i = a if rise > 0 else b
	var high: Vector2i = b if rise > 0 else a
	return absi(rise) == 1 and grid.get_ladder(low) == high - low


## Water sits one level below the ground, so the fork may hang over it, and everything
## outside the map counts as water (see Grid.get_tile). Walls and higher ground block the fork:
## it can never be inside them, so Stephen cannot step or turn so that his fork lands there.
## This is why he climbs a ladder backwards and comes down it forwards.
static func _fork_ok(grid: Grid, pos: Vector2i, facing: Vector2i) -> bool:
	return not _is_solid(grid, pos, fork_tile(pos, facing))


## True if the fork of a Stephen standing on `pos` cannot be over `tile`.
static func _is_solid(grid: Grid, pos: Vector2i, tile: Vector2i) -> bool:
	return _blocks_fork(grid, grid.get_elevation(pos), tile)


## Same, for a fork held at height `level` (higher than his tile while he stands on a sausage).
static func _blocks_fork(grid: Grid, level: int, tile: Vector2i) -> bool:
	return grid.get_elevation(tile) > level or grid.get_tile(tile) == Grid.Tile.WALL


## True if any sausage is lost: a half reached burned level 2 on any side, or both of its
## tiles are water (it sank). One tile on land is safe, so it may hang over the edge.
## Reads state["sausages"][i]["cooked"] (see SausageRules.new_cooked); missing means raw.
static func is_game_over(grid: Grid, state: Dictionary) -> bool:
	for s: Dictionary in state["sausages"]:
		for side: Array in s.get("cooked", SausageRules.new_cooked()):
			if 2 in side:
				return true
		if is_sunk(grid, s):
			return true
	return false


## True when both tiles of one sausage are water (it falls in). Shared by the rules and the
## views, so the 3D view can sink exactly the sausages that lose the game.
static func is_sunk(grid: Grid, sausage: Dictionary) -> bool:
	if sausage.get("z", 0) != 0:
		return false  # Lying on other sausages (US-270), not in the water.
	for tile: Vector2i in SausageRules.sausage_tiles(sausage):
		if grid.get_tile(tile) != Grid.Tile.WATER:
			return false
	return true


## The grid as the fork owner sees it: the partner's tile is a wall. So the owner cannot walk
## onto him, and a sausage pushed into him is held in place and stabbed (see try_move).
## Without state["partner"] it is the grid itself. Use it for grill_touch too.
static func grid_for_owner(grid: Grid, state: Dictionary) -> Grid:
	if not state.has("partner"):
		return grid
	return grid.with_tile(state["partner"], Grid.Tile.WALL)


## try_move for two players. player 0 is the fork owner (the host) and plays as in try_move,
## with the partner as a wall. player 1 is the partner: he has no fork, so he only walks one
## tile (action "right", "down", "left" or "up") and never pushes or stabs. Returns the new
## state or null. state["partner"] is the partner's tile (Vector2i); the input is not changed.
static func try_move_player(grid: Grid, state: Dictionary, player: int, action: String) -> Variant:
	if player == 0:
		return try_move(grid_for_owner(grid, state), state, action)
	if player != 1 or not state.has("partner") or not PARTNER_MOVES.has(action):
		return null
	var target: Vector2i = state["partner"] + PARTNER_MOVES[action]
	if (
		not grid.in_bounds(target)
		or grid.get_tile(target) != Grid.Tile.GRASS
		or grid.get_elevation(target) != grid.get_elevation(state["partner"])
		or target == state["pos"]
		or target == fork_tile(state["pos"], state["facing"])
		or SausageRules.sausage_at(state["sausages"], target) >= 0
	):
		return null
	var next: Dictionary = state.duplicate(true)
	next["partner"] = target
	return next


## One action of one player, the way the game view plays it: a step of the fork owner onto a
## grill is a grill touch (never a plain step), everything else is try_move_player. player 0 uses
## "forward", "backward", "turn_left", "turn_right"; player 1 uses "right", "down", "left", "up".
## Returns the new state or null. Pure, so tests and networking can replay recorded actions.
static func play(grid: Grid, state: Dictionary, player: int, action: String) -> Variant:
	var steps: bool = action == "forward" or action == "backward"
	var dir: int = 1 if action == "forward" else -1
	if player == 0 and steps and not state.has("on"):
		var owner_grid: Grid = grid_for_owner(grid, state)
		if steps_onto_grill(owner_grid, state["pos"], state["facing"], dir):
			return grill_touch(owner_grid, state, action)
	return try_move_player(grid, state, player, action)


## Applies one action to a game state and returns the NEW state, or null if not allowed.
## state = {pos: Vector2i, facing: Vector2i, sausages: Array of {pos, horizontal}}.
## A sausage dict may also hold "stabbed": true once the fork has pinned it against a wall.
## action = "forward", "backward", "turn_left" or "turn_right". The input state is never changed,
## which is what makes undo (keep old states) and networking (replay actions) easy.
static func try_move(grid: Grid, state: Dictionary, action: String) -> Variant:
	if state.has("on"):
		return _try_reachable(grid, state, action)
	if state.get("ride", false) and action == "forward":
		var mounted: Variant = _mount(grid, state)
		if mounted != null:
			return mounted
	if state.get("ride", false) and (action == "turn_left" or action == "turn_right"):
		var down: Variant = _ladder_down(grid, state, -1 if action == "turn_left" else 1)
		if down != null:
			return down
	# Loose sausages below Stephen, or sunk, are out of his reach: the rules run without them.
	var level: int = grid.get_elevation(state["pos"])
	var reach: Array = []
	var below: Dictionary = {}  # index in state["sausages"] -> sausage
	for i: int in state["sausages"].size():
		var s: Dictionary = state["sausages"][i]
		var lower: bool = SausageRules.base(grid, s) < level or is_sunk(grid, s)
		if lower and not s.get("stabbed", false):
			below[i] = s
		else:
			reach.append(s)
	var seen: Dictionary = state.duplicate()
	seen["sausages"] = reach
	var next: Variant = _try_reachable(grid, seen, action, below.values())
	if next == null or _lands_on(grid, state, next, below.values()):
		return null
	# Put them back in their old places, untouched, so every sausage keeps its index.
	for i: int in below:
		next["sausages"].insert(i, below[i].duplicate(true))
	return next


## try_move for a state that holds only the sausages Stephen can reach. `below` are the ones
## left out: they never move, but sausages may still lie on them (US-270).
static func _try_reachable(
	grid: Grid, state: Dictionary, action: String, below: Array = []
) -> Variant:
	var next: Variant = _move(grid, state, action)
	if next != null and _wrong_height(grid, state, next):
		return null
	# A push never moves a sausage into a wall; only the fork stabs one (see _move).
	if next != null and _in_wall(grid, next["sausages"]):
		return null
	if next != null and not _stack(grid, state["sausages"], next["sausages"], below):
		return null
	if next != null:
		SausageRules.cook(grid, state["sausages"], next["sausages"])
	return next


## The level is won when every segment of every sausage is exactly cooked (level 1).
## Raw (0) and burnt (2) segments both keep the level unsolved.
static func is_won(state: Dictionary) -> bool:
	for s: Dictionary in state["sausages"]:
		for side: Array in s.get("cooked", SausageRules.new_cooked()):
			for level: int in side:
				if level != 1:
					return false
	return true


## True if Stephen climbed down and he, his fork or the carried sausage would end up inside
## one of the `below` sausages: they were out of reach before the climb, but not after it.
static func _lands_on(grid: Grid, state: Dictionary, next: Dictionary, below: Array) -> bool:
	var level: int = grid.get_elevation(next["pos"])
	if level >= grid.get_elevation(state["pos"]):
		return false
	var tiles: Array[Vector2i] = [next["pos"], fork_tile(next["pos"], next["facing"])]
	var carried: int = SausageRules.stabbed_index(next["sausages"])
	if carried >= 0:
		tiles.append_array(SausageRules.sausage_tiles(next["sausages"][carried]))
	for tile: Vector2i in tiles:
		var hit: int = SausageRules.sausage_at(below, tile)
		# A sunk one lies under the water, so the fork may hang over it.
		if hit >= 0 and not is_sunk(grid, below[hit]):
			if SausageRules.base(grid, below[hit]) == level:
				return true
	return false


## True if any sausage that moved ends on a different elevation than it started on.
## The one on the fork is skipped: Stephen holds it up (see _bad_carry).
## Blocking the push also blocks Stephen, because the whole action is then rejected.
static func _climbs(grid: Grid, before: Array, after: Array) -> bool:
	var carried: int = SausageRules.stabbed_index(before)
	for i: int in before.size():
		if i == carried or before[i]["pos"] == after[i]["pos"]:
			continue
		var level: int = grid.get_elevation(before[i]["pos"])
		for tile: Vector2i in SausageRules.sausage_tiles(after[i]):
			if grid.get_elevation(tile) != level:
				return true
	return false


## True if the action touches a loose sausage on another height than Stephen's, or touches
## one while he changes height, or moves the carried one somewhere it cannot be.
static func _wrong_height(grid: Grid, state: Dictionary, next: Dictionary) -> bool:
	var level: int = _level(grid, state)
	var climbing: bool = _level(grid, next) != level
	var carried: int = SausageRules.stabbed_index(state["sausages"])
	# US-290: from the top of a sausage that stays put, his fork reaches one level higher.
	var on: int = state.get("on", -1)
	var from_top: bool = on >= 0 and state["sausages"][on] == next["sausages"][on]
	for i: int in state["sausages"].size():
		var before: Dictionary = state["sausages"][i]
		if i != carried and before != next["sausages"][i]:
			var base: int = SausageRules.base(grid, before)
			if climbing or (base != level and not (from_top and base == level + 1)):
				return true
	return carried >= 0 and _bad_carry(grid, state, next, carried)


## The carried sausage may hang over lower ground but never enter higher ground. It only
## comes off the fork where both halves have floor under them, so it is never left floating.
static func _bad_carry(grid: Grid, state: Dictionary, next: Dictionary, carried: int) -> bool:
	var sausage: Dictionary = next["sausages"][carried]
	var released: bool = not sausage.get("stabbed", false)
	# A released sausage did not move, so it is still at the height Stephen had before.
	var level: int = grid.get_elevation(state["pos"] if released else next["pos"])
	for tile: Vector2i in SausageRules.sausage_tiles(sausage):
		var floor_level: int = grid.get_elevation(tile)
		if floor_level > level or (released and floor_level < level):
			return true
	return false


## US-270: a sausage lying on one that moved goes along with it, unless a wall, higher ground
## or a sausage at its height is in the way (then it stays). Then every sausage settles on
## what is under it. False if a pushed sausage would enter higher ground, or drop off a ledge
## onto bare ground: as before, only a sausage lying on others can fall.
static func _stack(grid: Grid, before: Array, after: Array, below: Array) -> bool:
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


## True if any sausage covers a wall tile.
static func _in_wall(grid: Grid, sausages: Array) -> bool:
	for s: Dictionary in sausages:
		for tile: Vector2i in SausageRules.sausage_tiles(s):
			if grid.get_tile(tile) == Grid.Tile.WALL:
				return true
	return false


## The movement part of try_move, before cooking.
static func _move(grid: Grid, state: Dictionary, action: String) -> Variant:
	if state.has("on"):
		return _ride(grid, state, action)
	var next: Dictionary = state.duplicate(true)
	if action == "turn_left" or action == "turn_right":
		return _try_turn(grid, next, -1 if action == "turn_left" else 1)
	if action == "backward":
		var back: Vector2i = step(state["pos"], state["facing"], -1)
		if not can_move(grid, state["pos"], state["facing"], -1):
			return null
		# Stepping back pushes a sausage behind him away, the same way a forward step does.
		var carried: int = SausageRules.stabbed_index(state["sausages"])
		if (
			carried >= 0
			and SausageRules.push_hits_wall(grid, state["sausages"], carried, -state["facing"])
		):
			# Dragged into a wall: the sausage stays and slides off the fork.
			next["sausages"][carried].erase("stabbed")
		elif carried >= 0:
			SausageRules.drag(grid, next["sausages"], carried, -state["facing"])
		var behind: int = SausageRules.sausage_at(state["sausages"], back)
		if behind >= 0:
			SausageRules.push(grid, next["sausages"], behind, -state["facing"])
		next["pos"] = back
		return next
	if action != "forward" or not can_move(grid, state["pos"], state["facing"], 1):
		return null
	# Stephen's own body must not step onto a sausage lying under the fork, except the one
	# stabbed on it: that one is carried along with the fork instead.
	var ahead: Vector2i = step(state["pos"], state["facing"], 1)
	var carried: int = SausageRules.stabbed_index(state["sausages"])
	var under: int = SausageRules.sausage_at(state["sausages"], ahead)
	if under >= 0 and under != carried:
		return null
	if carried >= 0:
		SausageRules.drag(grid, next["sausages"], carried, state["facing"])
		next["pos"] = ahead
		return next
	# The fork moves one tile forward and pushes whatever is in the tile it moves into.
	var hit: int = SausageRules.sausage_at(state["sausages"], fork_tile(ahead, state["facing"]))
	if hit >= 0 and SausageRules.push_hits_wall(grid, state["sausages"], hit, state["facing"]):
		# Pushed against a wall: the sausage stays put and the fork stabs it instead.
		next["sausages"][hit]["stabbed"] = true
	elif hit >= 0:
		SausageRules.push(grid, next["sausages"], hit, state["facing"])
	next["pos"] = step(state["pos"], state["facing"], 1)
	return next


## Forward step down onto a loose sausage whose top is at or below his feet (docs/rules.md,
## "Standing on a sausage"). He drops onto it if it is lower. Sets "on".
static func _mount(grid: Grid, state: Dictionary) -> Variant:
	var ahead: Vector2i = step(state["pos"], state["facing"], 1)
	var i: int = _top_at(grid, state["sausages"], ahead)
	if SausageRules.stabbed_index(state["sausages"]) >= 0:
		return null
	if not _can_ride(grid, state["sausages"], i, grid.get_elevation(state["pos"])):
		return null
	var next: Dictionary = state.duplicate(true)
	next["pos"] = ahead
	next["on"] = i
	return next if _stands_clear(grid, next) else null


## True if Stephen, feet at height `feet`, may step onto sausage `i`: it is loose,
## not sunk, and its top (one level above the floor it lies on) is not above his feet (US-269).
static func _can_ride(grid: Grid, sausages: Array, i: int, feet: int) -> bool:
	if i < 0 or sausages[i].get("stabbed", false) or is_sunk(grid, sausages[i]):
		return false
	return SausageRules.base(grid, sausages[i]) < feet


## Index of the highest sausage covering `tile` (the top of a stack, US-270), or -1.
static func _top_at(grid: Grid, sausages: Array, tile: Vector2i) -> int:
	var found: int = -1
	for i: int in sausages.size():
		if not tile in SausageRules.sausage_tiles(sausages[i]):
			continue
		var level: int = SausageRules.base(grid, sausages[i])
		if found < 0 or level > SausageRules.base(grid, sausages[found]):
			found = i
	return found


## The height Stephen pushes things at: his ground, or the floor of the sausage he is on.
static func _level(grid: Grid, state: Dictionary) -> int:
	if state.has("on"):
		return SausageRules.base(grid, state["sausages"][state["on"]])
	return grid.get_elevation(state["pos"])


## The height of Stephen's feet and fork: one level above the sausage he stands on.
static func _feet(grid: Grid, state: Dictionary) -> int:
	return _level(grid, state) + (1 if state.has("on") else 0)


## True if the fork of `state` has room: not in solid ground at Stephen's real height (one level
## above his tile while he is on a sausage) and not inside another sausage at that height.
static func _stands_clear(grid: Grid, state: Dictionary) -> bool:
	var level: int = _feet(grid, state)
	var fork: Vector2i = fork_tile(state["pos"], state["facing"])
	var on: int = state.get("on", -1)
	var in_other: bool = _fork_hits(grid, state["sausages"], fork, level, on)
	# He cannot stand where another sausage lies at his height: walking along a sausage onto a
	# half that a second one lies on would be climbing it.
	var inside: bool = _fork_hits(grid, state["sausages"], state["pos"], level, on)
	return not _blocks_fork(grid, level, fork) and not in_other and not inside


## True if a fork held at height `level` hits a sausage on `tile` (other than `on`, the one he
## stands on). A sausage lying lower is under the fork, like one below his feet (US-269).
static func _fork_hits(grid: Grid, sausages: Array, tile: Vector2i, level: int, on: int) -> bool:
	for i: int in sausages.size():
		if i != on and tile in SausageRules.sausage_tiles(sausages[i]):
			if SausageRules.base(grid, sausages[i]) >= level:
				return true
	return false


## One step while standing on a sausage: turn, roll it (across), or walk on it / off it (along).
static func _ride(grid: Grid, state: Dictionary, action: String) -> Variant:
	if action == "turn_left" or action == "turn_right":
		var dir: int = -1 if action == "turn_left" else 1
		var up: Variant = _ladder_up(grid, state, dir)
		return up if up != null else _turn_on(grid, state, dir)
	if action != "forward" and action != "backward":
		return null
	var press: Vector2i = state["facing"] * (1 if action == "forward" else -1)
	var axis: Vector2i = Vector2i.DOWN
	if state["sausages"][state["on"]]["horizontal"]:
		axis = Vector2i.RIGHT
	if press == axis or press == -axis:
		return _walk_on(grid, state.duplicate(true), press)
	return _roll(grid, state, press)


## US-271: standing on a sausage that lies on a ladder's tile, the turn key aimed at the ladder
## climbs it: he goes up onto the ground it leads to, one level above his feet, and keeps his
## facing. The sausage stays. Only from a sausage can such a two-level wall be climbed.
static func _ladder_up(grid: Grid, state: Dictionary, dir: int) -> Variant:
	var side: Vector2i = state["pos"] + turn(state["facing"], dir)
	if grid.get_ladder(state["pos"]) != side - state["pos"]:
		return null
	if grid.get_elevation(side) != _feet(grid, state) + 1:
		return null
	if grid.get_tile(side) != Grid.Tile.GRASS or _top_at(grid, state["sausages"], side) >= 0:
		return null
	var next: Dictionary = state.duplicate(true)
	next.erase("on")
	next["pos"] = side
	return next if _stands_clear(grid, next) else null


## US-271: the way back. With the fork to the side, the turn key aimed at a ladder below him
## climbs down onto the sausage lying on the ladder's tile, if its top is one level below
## his feet. He keeps his facing and stands on it ("on").
static func _ladder_down(grid: Grid, state: Dictionary, dir: int) -> Variant:
	var side: Vector2i = state["pos"] + turn(state["facing"], dir)
	if grid.get_ladder(side) != state["pos"] - side:
		return null
	var i: int = _top_at(grid, state["sausages"], side)
	if i < 0 or SausageRules.stabbed_index(state["sausages"]) >= 0:
		return null
	if not _can_ride(grid, state["sausages"], i, grid.get_elevation(state["pos"])):
		return null
	if SausageRules.base(grid, state["sausages"][i]) + 2 != grid.get_elevation(state["pos"]):
		return null
	var next: Dictionary = state.duplicate(true)
	next["pos"] = side
	next["on"] = i
	return next if _stands_clear(grid, next) else null


## Turns the fork on top of the sausage (that is how he faces along it to walk off). Like on
## the ground it needs room: the corner it sweeps and its new tile, at his real height, must
## be free of walls, higher ground and sausages at his height. It may hang over lower ones.
static func _turn_on(grid: Grid, state: Dictionary, dir: int) -> Variant:
	var facing: Vector2i = turn(state["facing"], dir)
	var level: int = _feet(grid, state)
	for tile: Vector2i in [state["pos"] + state["facing"] + facing, state["pos"] + facing]:
		if _blocks_fork(grid, level, tile):
			return null
		if _fork_hits(grid, state["sausages"], tile, level, state["on"]):
			return null
	var next: Dictionary = state.duplicate(true)
	next["facing"] = facing
	return next


## Sausage and Stephen both move one tile against the key and it flips. Null if the sausage
## would hit a wall or change level (it cannot be rolled up a ledge), or the fork has no room.
static func _roll(grid: Grid, state: Dictionary, press: Vector2i) -> Variant:
	if SausageRules.push_hits_wall(grid, state["sausages"], state["on"], -press):
		return null
	var next: Dictionary = state.duplicate(true)
	SausageRules.push(grid, next["sausages"], state["on"], -press)
	next["pos"] = state["pos"] - press
	if _climbs(grid, state["sausages"], next["sausages"]) or not _stands_clear(grid, next):
		return null
	return next


## Walking along the sausage Stephen stands on: to its other half, or off the end.
static func _walk_on(grid: Grid, next: Dictionary, press: Vector2i) -> Variant:
	var target: Vector2i = next["pos"] + press
	if not target in SausageRules.sausage_tiles(next["sausages"][next["on"]]):
		return _step_off(grid, next, press)
	next["pos"] = target
	return next if _stands_clear(grid, next) else null


## Off the sausage onto free grass level with him (never down to the floor it lies on), or onto
## the next sausage if its top is at or below his feet (US-269).
static func _step_off(grid: Grid, next: Dictionary, press: Vector2i) -> Variant:
	var target: Vector2i = next["pos"] + press
	var level: int = _feet(grid, next)
	var hit: int = SausageRules.sausage_at(next["sausages"], target)
	if hit >= 0 and hit != next["on"] and SausageRules.base(grid, next["sausages"][hit]) == level:
		return _push_from_top(grid, next, hit, press)
	var other: int = _top_at(grid, next["sausages"], target)
	if other >= 0:
		if not _can_ride(grid, next["sausages"], other, level):
			return null
		next["on"] = other
		next["pos"] = target
		return next if _stands_clear(grid, next) else null
	if grid.get_elevation(target) != level or grid.get_tile(target) != Grid.Tile.GRASS:
		return null
	next.erase("on")
	next["pos"] = target
	return next if _stands_clear(grid, next) else null


## US-290: the sausage in the fork's tile lies at his feet's height (on a block, or on another
## sausage). He stays on his sausage and pushes it one tile along his facing; it may drop.
static func _push_from_top(grid: Grid, next: Dictionary, hit: int, press: Vector2i) -> Variant:
	if SausageRules.push_hits_wall(grid, next["sausages"], hit, press):
		return null
	SausageRules.push(grid, next["sausages"], hit, press)
	return next if _stands_clear(grid, next) else null


## With a sausage stabbed, the turn keys step Stephen sideways instead: he keeps facing the
## sausage, and it keeps its direction and slides along with the fork. Refused if he cannot
## stand there, the spot is taken by a sausage, or the sausage would hit a wall.
static func _strafe(grid: Grid, next: Dictionary, dir: int, carried: int) -> Variant:
	var side: Vector2i = turn(next["facing"], dir)
	var target: Vector2i = next["pos"] + side
	if not _can_stand(grid, next["pos"], target, next["facing"]):
		return null
	if SausageRules.sausage_at(next["sausages"], target) >= 0:
		return null
	SausageRules.drag(grid, next["sausages"], carried, side)
	next["pos"] = target
	return next


## With the fork to the side, a turn key aimed at a ladder climbs it, up or down, keeping the
## facing. Refused if Stephen or his fork would land on a sausage or in something solid.
static func _climb_sideways(grid: Grid, next: Dictionary, target: Vector2i) -> Variant:
	if not _can_stand(grid, next["pos"], target, next["facing"]):
		return null
	for tile: Vector2i in [target, fork_tile(target, next["facing"])]:
		var hit: int = SausageRules.sausage_at(next["sausages"], tile)
		if hit >= 0:
			var at: Vector2i = next["sausages"][hit]["pos"]
			if grid.get_elevation(at) == grid.get_elevation(target):
				return null
	next["pos"] = target
	return next


## Swings the fork (dir -1 left, 1 right) on `next`, a copy of the state, and returns it or null.
## The fork pushes a sausage in the tile it swings into, along the swing's direction of travel,
## so it never ends up lying over a sausage. It also pushes one on the corner tile it sweeps.
static func _try_turn(grid: Grid, next: Dictionary, dir: int) -> Variant:
	var carried: int = SausageRules.stabbed_index(next["sausages"])
	if carried >= 0:
		return _strafe(grid, next, dir, carried)
	var side: Vector2i = next["pos"] + turn(next["facing"], dir)
	if _ladder_joins(grid, next["pos"], side):
		return _climb_sideways(grid, next, side)
	if not can_turn(grid, next["pos"], next["facing"], dir):
		return null
	var new_facing: Vector2i = turn(next["facing"], dir)
	# The bar sweeps the corner tile between the old and new fork tile on its way: it pushes
	# a sausage there towards where the fork is heading, before reaching its final tile.
	var swept: Vector2i = next["pos"] + next["facing"] + new_facing
	var corner: int = SausageRules.sausage_at(next["sausages"], swept)
	if corner >= 0:
		SausageRules.push(grid, next["sausages"], corner, new_facing)
	var hit: int = SausageRules.sausage_at(next["sausages"], fork_tile(next["pos"], new_facing))
	if hit >= 0:
		SausageRules.push(grid, next["sausages"], hit, turn(new_facing, dir))
		# A chain could shove a sausage onto Stephen's own tile; that swing is not allowed.
		if SausageRules.sausage_at(next["sausages"], next["pos"]) >= 0:
			return null
	next["facing"] = new_facing
	return next
