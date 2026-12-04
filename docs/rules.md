# Rules

## Stabbing (US-90)
- `W` in level text is a wall tile. Neither Stephen nor a sausage may enter it.
- Stepping forward pushes the sausage under the fork. If that push (or a chain of sausages it
  shoves) would end on a wall, nothing is pushed: Stephen still steps and the fork stabs the
  sausage, setting `"stabbed": true` on that sausage in the state.
- Without a wall in the way, pushes behave as before.
- Walking backward or turning the fork into a wall is simply rejected (no stab).
- A stabbed flag changes nothing else yet; carrying a stabbed sausage is a later story.

![Stab demo](stab-wall.gif)
