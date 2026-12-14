class_name RideRules
extends RefCounted
## Standing on a sausage ("@ride" levels, docs/rules.md): mounting it, walking, turning and
## rolling on it, stepping off, and ladders climbed from it. Pure: data in, data out, like Rules.
## While he stands on one, state["on"] is that sausage's index.


## Step down onto a loose sausage whose top is at or below his feet (docs/rules.md,
## "Standing on a sausage"). He drops onto it if it is lower. Sets "on". `dir` is 1 for a
## forward step, -1 for a backward one (US-287: backing onto it keeps the fork behind clear).
static func mount(grid: Grid, state: Dictionary, dir: int = 1) -> Variant:
	var ahead: Vector2i = Rules.step(state["pos"], state["facing"], dir)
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
	if i < 0 or sausages[i].get("stabbed", false) or Rules.is_sunk(grid, sausages[i]):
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
static func push_level(grid: Grid, state: Dictionary) -> int:
	if state.has("on"):
		return SausageRules.base(grid, state["sausages"][state["on"]])
	return grid.get_elevation(state["pos"])


## The height of Stephen's feet and fork: one level above the sausage he stands on.
static func _feet(grid: Grid, state: Dictionary) -> int:
	return push_level(grid, state) + (1 if state.has("on") else 0)


## True if the fork of `state` has room: not in solid ground at Stephen's real height (one level
## above his tile while he is on a sausage) and not inside another sausage at that height.
static func _stands_clear(grid: Grid, state: Dictionary) -> bool:
	var level: int = _feet(grid, state)
	var fork: Vector2i = Rules.fork_tile(state["pos"], state["facing"])
	var on: int = state.get("on", -1)
	var in_other: bool = _fork_hits(grid, state["sausages"], fork, level, on)
	# He cannot stand where another sausage lies at his height: walking along a sausage onto a
	# half that a second one lies on would be climbing it.
	var inside: bool = _fork_hits(grid, state["sausages"], state["pos"], level, on)
	return not Rules.blocks_fork(grid, level, fork) and not in_other and not inside


## True if a fork held at height `level` hits a sausage on `tile` (other than `on`, the one he
## stands on). A sausage lying lower is under the fork, like one below his feet (US-269).
static func _fork_hits(grid: Grid, sausages: Array, tile: Vector2i, level: int, on: int) -> bool:
	for i: int in sausages.size():
		if i != on and tile in SausageRules.sausage_tiles(sausages[i]):
			if SausageRules.base(grid, sausages[i]) >= level:
				return true
	return false


## One step while standing on a sausage: turn, roll it (across), or walk on it / off it (along).
static func move(grid: Grid, state: Dictionary, action: String) -> Variant:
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
	var rolled: Variant = _roll(grid, state, press)
	if rolled == null and _roll_blocked(grid, state, press):
		# US-287: the sausage cannot roll, so it holds still and he walks across it: onto the
		# next sausage (top at or below his feet) or ground level with him.
		return _step_off(grid, state.duplicate(true), press)
	return rolled


## True if the sausage he stands on cannot roll against `press`: a wall (or, sideways, higher
## ground) stops it, or the rolled sausages would have to climb (US-287).
static func _roll_blocked(grid: Grid, state: Dictionary, press: Vector2i) -> bool:
	if SausageRules.push_hits_wall(grid, state["sausages"], state["on"], -press):
		return true
	var after: Array = state["sausages"].duplicate(true)
	SausageRules.push(grid, after, state["on"], -press)
	return _climbs(grid, state["sausages"], after)


## US-271: standing on a sausage that lies on a ladder's tile, the turn key aimed at the ladder
## climbs it: he goes up onto the ground it leads to, one level above his feet, and keeps his
## facing. The sausage stays. Only from a sausage can such a two-level wall be climbed.
static func _ladder_up(grid: Grid, state: Dictionary, dir: int) -> Variant:
	var side: Vector2i = state["pos"] + Rules.turn(state["facing"], dir)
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
static func ladder_down(grid: Grid, state: Dictionary, dir: int) -> Variant:
	var side: Vector2i = state["pos"] + Rules.turn(state["facing"], dir)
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
	var facing: Vector2i = Rules.turn(state["facing"], dir)
	var level: int = _feet(grid, state)
	var next: Dictionary = state.duplicate(true)
	var corner: Vector2i = state["pos"] + state["facing"] + facing
	# US-287: like on the ground, the swinging fork pushes a sausage lying at its height: on
	# the corner towards the new facing, on the new fork tile in the turn direction.
	for pair: Array in [[corner, facing], [state["pos"] + facing, Rules.turn(facing, dir)]]:
		var tile: Vector2i = pair[0]
		if Rules.blocks_fork(grid, level, tile):
			return null
		var hit: int = SausageRules.sausage_at_level(
			grid, next["sausages"], tile, level, next["on"]
		)
		if hit >= 0:
			if SausageRules.push_hits_wall(grid, next["sausages"], hit, pair[1]):
				return null
			SausageRules.push(grid, next["sausages"], hit, pair[1])
		if _fork_hits(grid, next["sausages"], tile, level, next["on"]):
			return null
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
	if _climbs(grid, state["sausages"], next["sausages"]):
		return null
	# US-287: check his room only after the sausages lying on the rolled ones were carried
	# along, or he would collide with where they were.
	var settled: Dictionary = next.duplicate(true)
	StackRules.stack(grid, state["sausages"], settled["sausages"], [])
	return next if _stands_clear(grid, settled) else null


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


## True if any sausage that moved ends on a different elevation than it started on.
## The one on the fork is skipped: Stephen holds it up (see Rules._bad_carry).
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
