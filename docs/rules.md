# Rules

## Ladders (US-135)
- `U` `D` `L` `R` in level text is a ladder on grass; the letter points at the higher neighbour.
- Stephen changes height by one level only between a ladder's tile and that neighbour.
- The fork can never be inside higher ground, so he climbs up backwards and comes down forwards.
- With the fork to the side, the turn key aimed at the ladder climbs it (up or down) and he keeps his facing.
- No sausage can be pushed, stabbed or carried while he changes height, or from another height.

![Ladder demo](ladder-3d.gif)

## Stabbing (US-90)
- `W` in level text is a wall tile. Neither Stephen nor a sausage may enter it.
- Stepping forward pushes the sausage under the fork. If that push (or a chain of sausages it
  shoves) would end on a wall, nothing is pushed: Stephen still steps and the fork stabs the
  sausage, setting `"stabbed": true` on that sausage in the state.
- Without a wall in the way, pushes behave as before.
- Walking backward or turning the fork into a wall is simply rejected (no stab).
- A stabbed sausage is stuck to the fork: it moves with Stephen forward and backward (never rolls). Walking forward into a wall is blocked; walking backward into one frees the sausage: it stays and comes off the fork. The turn keys sidestep instead of turning while carrying: Stephen keeps facing the sausage, which keeps its direction and slides along (refused if a wall, sausage or water is in the way).

![Stab demo](stab-wall.gif)

The GIF is played on `levels/level_02_wall.txt`: free walking and turning, the stab, sidestepping and carrying the sausage while stuck, then the release against the small wall.
