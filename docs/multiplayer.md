# Multiplayer: how two players play together

Decision for #64.

## Decision

**Simultaneous play.** Two Stephens are in the same level and both players can act at the
same time. There is no turn order. **Only one Stephen holds the fork**; the other one can
only walk and turn.

## Options considered

| Option | For | Against |
|---|---|---|
| 1. Alternating turns | Simplest rules, no conflicts | Players wait for each other; feels like hot-seat, not co-op |
| **2. Simultaneous (chosen)** | Real teamwork, both always busy | Needs a rule for two actions at once |
| 3. Second player controls camera/hints | No extra rules | Second player is a spectator |

## Why

The game is about two people solving the puzzle together. Giving the fork to one
player makes the roles different and forces them to talk: one pushes and cooks, the
other positions and blocks. A single fork also keeps the existing sausage rules
unchanged: only one actor ever pushes or rolls a sausage.

## What this means for the rules

- State gets a list of players instead of one `pos`/`facing`. Each has `has_fork: bool`.
- An action is `(player_id, action_name)`. The host applies actions one by one in the order
  they arrive; each is validated on its own with the pure rules (see #65). "Simultaneous"
  is about input, not about two moves being resolved in the same instant.
- Stephens cannot walk onto each other's tile, and a Stephen without the fork cannot push
  a sausage (it blocks like a wall).
- A Stephen is not a wall for the fork's reach: pushing a sausage into a Stephen is rejected.

## Open questions (to settle in the follow-up issues)

1. Can the fork be handed over (stand next to each other, press a key)? Suggested: yes,
   it makes puzzles more interesting, but start with a fixed owner (the host).
2. Undo (#63) with two players: one shared history means any player can undo the other's
   move. Suggested: shared undo, either player can press it.
3. Grill rule: does the player without the fork also scream on a grill? Suggested: yes,
   same rule for both.
4. Level format: a second start marker for Stephen 2 in the level files.

## Follow-up issues

- Rules: state with a list of players, `has_fork`, collision between Stephens.
- Level format: second start tile; load two Stephens.
- Rendering: second Stephen in a different colour (2D and 3D).
- #65 server-authoritative moves: actions carry a `player_id`.
- #66 show both players and handle disconnect.
