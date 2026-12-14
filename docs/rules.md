# Rules

## Ladders (US-135)
- `U` `D` `L` `R` in level text is a ladder on grass; the letter points at the higher neighbour.
- Stephen changes height by one level only between a ladder's tile and that neighbour.
- The fork can never be inside higher ground, so he climbs up backwards and comes down forwards.
- With the fork to the side, the turn key aimed at the ladder climbs it (up or down) and he keeps his facing.
- A loose sausage cannot be pushed or stabbed while he changes height, or from another height.
- A loose sausage that sank, or lies lower than Stephen, is out of reach: it never blocks him, moves or gets stabbed. He still cannot climb down onto it.
- A sausage on the fork climbs with him. It may hang over lower ground, never enter higher ground,
  and only comes off (backing it into a wall) where both halves have floor under them.

![Ladder demo](ladder-3d.gif)

![Carrying a sausage upstairs](ladder-carry-3d.gif)

## Stabbing (US-90)
- `W` in level text is a wall tile. Neither Stephen nor a sausage may enter it.
- Stepping forward pushes the sausage under the fork. If that push (or a chain of sausages it
  shoves) would end on a wall, nothing is pushed: Stephen still steps and the fork stabs the
  sausage, setting `"stabbed": true` on that sausage in the state.
- Without a wall in the way, pushes behave as before.
- Walking backward or turning the fork into a wall is simply rejected (no stab).
- A turn is also rejected if a wall (or higher ground) is on the corner the fork swings across.
- A stabbed sausage is stuck to the fork: it moves with Stephen forward and backward (never rolls). Walking forward into a wall is blocked; walking backward into one frees the sausage: it stays and comes off the fork. The turn keys sidestep instead of turning while carrying: Stephen keeps facing the sausage, which keeps its direction and slides along (refused if a wall, sausage or water is in the way).

![Stab demo](stab-wall.gif)

The GIF is played on `levels/level_02_wall.txt`: free walking and turning, the stab, sidestepping and carrying the sausage while stuck, then the release against the small wall.

## Grill (US-132)
- Stephen cannot stand on a grill: he touches it, screams and jumps back.
- Loose sausages pushed on the way, by the fork or by his back, stay where they rolled and cook
  where they land. That counts as a turn: it can be undone, and can win or lose the level.
- The sausage on the fork goes with him and comes back unchanged.
- He does not touch it (only screams) if the step would be blocked for another reason, such as
  the fork hitting a wall, would change height, or would stab or drop a sausage.

## Two players (US-123)
- A state may hold `"partner"`: the tile (`Vector2i`) of a second Stephen without a fork. Without it, everything works as before.
- Player 0 is the fork owner (the host) and plays with `Rules.try_move_player(grid, state, 0, action)`, using the usual four actions. The partner's tile is a wall to him: he cannot step onto it, swing the fork over it, and a sausage pushed into him is held and stabbed instead of rolling.
- Player 1 only walks one tile (`"right"`, `"down"`, `"left"`, `"up"`) on free grass at the same height. He cannot enter water, grills, walls, the map edge, the owner, the owner's fork tile or a sausage, and he never pushes or stabs.
- `Rules.grid_for_owner` gives the grid with the partner as a wall; use it with `grill_touch` too.

## Standing on a sausage (US-257)
Off by default: a level (or test) switches it on with `"ride": true` in the state, so existing levels and their solutions are unchanged.
- **Getting on (US-269):** from above. Stephen steps forward onto a loose sausage whose top is at or below his feet, that is, lying at least one level below his ground (`"on"` = index of that sausage in `"sausages"`). If it is lower he drops down onto it. A sausage on his own level (its top is above his feet) can never be stood on. Refused while carrying a stabbed sausage, or if the fork would land in a sausage at its height or in ground higher than he is.
- **His height:** on the sausage he keeps the height of the ground he came from (the sausage top is level with it), so the fork may lie on that ground.
- **Turning (US-263):** he can turn on top of the sausage, with the same room rules as on the ground at his real height: the corner the fork sweeps and its new tile must be free of walls, higher ground and sausages at the fork's height. The fork may hang over the sausage he stands on, and over any sausage lying lower than his feet (US-269). This is how he faces along it to walk off.
- **Rolling:** `forward` and `backward` across the sausage roll it one tile the OPPOSITE way and carry Stephen with it, so the press means "move relative to the sausage" (as in the original: press opposite to where you want to go). It flips (cooks the other side) and shoves other sausages like a normal push, so with two sausages side by side he rolls both together (US-269). A sausage never changes level, so it cannot be rolled up a ledge. Refused if the sausage would hit a wall, or the fork would land in another sausage at its height or in higher ground.
- **Walking along it:** pressing along the sausage's own axis moves him one tile. Onto its other half he stays on; past the end he steps off onto free grass level with him (never down to the floor the sausage lies on), or onto the next sausage if its top is at or below his feet (US-269). So: roll it, turn to face along it, walk off. He cannot walk onto a half that another sausage lies on: that would be climbing it.
- **Ladders (US-271):** standing on a sausage that lies on a ladder's tile, the turn key aimed at the ladder climbs it, onto ground one level above his feet (two above the floor): only from a sausage can such a wall be climbed. He keeps his facing and the sausage stays. The way back: on that ground, with the fork to the side, the turn key aimed at the ladder climbs down onto the sausage on its tile.

![Stephen rolls a sausage onto a ladder's tile, climbs the two-level wall, and comes back down onto it](ladder-ride-3d.gif)

`docs/ladder_ride_demo.txt`, keys `wssqwsew` (Stephen starts facing down), recorded in the real 3D view (Godot 4.7.2, Actions) with the level height of #266. `_test_ladder_ride` in `tests/test_rules.gd` replays the same keys.
- Not in this version: a sausage on his head.

![Stephen drops two levels onto a sausage, rolls two together, hops onto a third and walks off](ride-hop-3d.gif)

`docs/ride_hop_demo.txt`, keys `wssqwwww` (US-269), recorded in the real 3D view (Godot 4.7.2, Actions) with the one-level-per-sausage height of US-265 (#266). The last test in `_test_ride_hop` replays the same keys.

## Stacked sausages (US-270)
- A sausage may lie on top of other sausages. It then has `"z"`: how many levels it lies above the ground of its tile (`SausageRules.base` = ground + `z`). Without a stack there is no `"z"`, so other states are unchanged.
- **Landing on top:** a sausage pushed off a ledge over a sausage lying one level lower stays at its height, on top of it. Pushed off a ledge onto bare ground: see "Resting on a block" below.
- **Pushing:** a push only shoves sausages at the same height. With a stack, Stephen's fork pushes the bottom one (the one at his height).
- **Carried along:** when a sausage moves, the ones lying on it slide along with it (their up side stays). If a wall, higher ground or a sausage at their height is in the way, they stay where they are.
- **Falling:** after every move each sausage rests on the highest thing under either half (one half is enough). A sausage that was lying on others and has nothing left under it falls down to it.
- A sausage on top never cooks and never sinks: it does not touch the grill or the water.
- Standing on a stack: he can step onto its top when its top is at or below his feet (US-269), and his fork hits a sausage at its height.
- The 3D view draws a sausage with `"z"` that many levels up.
- Not yet: Stephen moving along when the sausage he stands on is carried or falls.

![A sausage is pushed off the ledge onto another; Stephen climbs down and pushes the stack](stack-3d.gif)

`docs/stack_demo.txt`, keys `wewwqwwqww`, recorded in the real 3D view (Godot 4.7.2, Actions) with the one-level-per-sausage height of US-265 (#266). `_test_stack_demo` in `tests/test_rules.gd` replays the same keys.

- Not in this version: a sausage on his head.

## Resting on a block (US-287)
- A sausage rests on the highest of its two tiles (`SausageRules.ground`), so one half on a raised block is enough: the other half hangs over lower ground at the block's height. A level can start like that: put `^`/`v` or `<>` over a raised tile and a lower one in the height map. No new character is needed.
- Stephen pushes it only from the height of the block, like any sausage at that height.
- **Dropping:** pushed so that no half is on the block any more, the sausage falls to the floor (one level or more, no `"z"` kept). This holds for any raised tile, not only walls.
- It cannot be pushed up onto a block: higher ground under either half still refuses the push.
- A sausage lying flat and fully on the floor still never drops; only one that hangs (halves on different heights) may fall.

![Stephen pushes a sausage that rests half on a block; it drops to the floor and rolls onto the grill](block-drop-3d.gif)

`docs/block_demo.txt`, keys `www`, recorded in the real 3D view (Godot 4.8.0, Actions). `_test_sausage_on_block` in `tests/test_rules.gd` checks the same rule.

## A block holds its sausage (US-292)
- A sausage resting on a raised block (US-287) is held by the block, not by the sausage under its overhanging half. Rolling or pushing that lower sausage does not move it; only a sausage lying on top of another one is carried along (US-260).
- `_test_block_holds_sausage` in `tests/test_rules.gd` checks it.

## Pushing from the top of a sausage (US-290)
- Standing on a sausage, Stephen's feet are one level above its floor. If the sausage in the tile in front of him lies at that height (resting on a block, or half on another sausage), the forward key pushes it one tile and he stays where he is on his own sausage.
- It follows the usual push rules: not into a wall or off the map, and it drops to the floor if it no longer rests on the block (US-287).
- A sausage lying on his own floor is not pushed: its top is within reach, so he mounts it as before.
- `_test_push_from_top` in `tests/test_rules.gd` checks this.

## Cold Jag rules (US-287)
Level 30, Cold Jag, needs five changes. They only matter where the old rules refused a move, so
every other level's solution still wins (`tests/level_solutions.txt`).
- **Backing onto a sausage:** with `@ride`, the backward key also steps onto a sausage behind him,
  like the forward key does in front. His fork then stays on the ground ahead, clear of a sausage
  that would block a forward step.
- **Turning on a sausage pushes:** standing on a sausage, the swinging fork pushes a sausage at its
  height, the same way as on the ground (corner towards the new facing, then the new fork tile in
  the turn direction), instead of refusing the turn.
- **Rolling with a rider:** when he rolls the sausage he stands on and a sausage lying on top of
  the rolled ones is carried along, his room is checked after that carry, not before.
- **Walking across a blocked sausage:** if the sausage under him cannot roll (a wall or higher
  ground stops it, or it would have to climb), he walks across it instead: onto the next sausage
  or onto ground level with him.
- **Ledges hold a rolled sausage:** a sausage pushed sideways (rolling) into higher ground is held
  like by a wall, so the fork stabs it. Pushed end-on (through its short end) into higher ground
  it is still refused. Backing away with a stabbed sausage against a ledge slides it off the fork,
  like against a wall; not while he climbs a ladder, or while he holds it up over lower ground.
- The fork is never inside a sausage it has not stabbed: `tests/test_fork_never_inside_sausage.gd`
  walks every level and checks it. `tests/test_ledge_stab.gd` checks the ledge rules.

![Level 30, Cold Jag, solved](level-30-3d.gif)

## Level file extras (US-124)
- `P` on the map is where the second Stephen (the partner, no fork) starts. At most one.
- A line at the very top starting with `@` switches a rule on. Only `@ride` exists (see "Standing on a sausage").
- `LevelLoader.initial_state()` builds the state the rules start from, with `"partner"` and `"ride"` only when the level has them. One-player levels are unchanged.

`docs/ride_demo.txt` is a small level using `P` and `@ride`; the 3D view reads `@ride` from the level file. `_test_ride_demo` in `tests/test_rules.gd` replays the same keys.

![Stephen steps down onto a sausage, rolls it over two grills, turns and walks off](ride_demo-3d.gif)

Keys `ewsseww`: turn the fork towards the sausage on the lower ground, step down onto it, roll it over both grill rows, turn to face along it and walk off onto the far ledge. `@ride` comes from the level file. The partner (`P`) is not drawn yet (#125).
