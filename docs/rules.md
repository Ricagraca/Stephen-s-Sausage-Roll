# Rules

## Stabbing (US-90)
- `W` in level text is a wall tile. Neither Stephen nor a sausage may enter it.
- Stepping forward pushes the sausage under the fork. If that push (or a chain of sausages it
  shoves) would end on a wall, nothing is pushed: Stephen still steps and the fork stabs the
  sausage, setting `"stabbed": true` on that sausage in the state.
- Without a wall in the way, pushes behave as before.
- Walking backward or turning the fork into a wall is simply rejected (no stab).
- A stabbed sausage is stuck to the fork: it moves with Stephen forward and backward (never rolls). Walking forward into a wall is blocked; walking backward into one frees the sausage: it stays and comes off the fork. Turning is not allowed while carrying: the sausage cannot change direction.

![Stab demo](stab-wall.gif)

The GIF is played on `levels/level_02_wall.txt`: Stephen walks and turns in all four directions with an empty fork, stabs the sausage against the wall on the right, carries it back and forth, then backs up until the sausage would be dragged into the small wall below his path, so it stays and comes off the fork. The fork itself can never enter a wall: Stephen cannot step or turn so that it would.
