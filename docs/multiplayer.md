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

## Decisions on the open questions

1. **Fork owner is fixed** (the host). No handover for now.
2. **Undo (#63) is single-player only.** In multiplayer it is disabled, so there is no shared history to sync.
3. **Both Stephens scream on a grill.** Same rule for the one with and without the fork.
4. **Level files get a second start marker** for Stephen 2.

## Follow-up issues

Created from this decision:

- #123 Rules: players list in the state, `has_fork`, collision between Stephens, no pushing without the fork.
- #124 Level format: second start tile; load two Stephens.
- #125 Rendering: second Stephen in a different colour (2D and 3D).
- #126 Undo and restart disabled in multiplayer.
- #65 server-authoritative moves: actions carry a `player_id`.
- #66 show both players and handle disconnect.

## How moves are synced (US-65)

A key press sends only the action name to the host. The host checks it with `Rules.play` and, if
allowed, tells both peers to apply it. Peers never send positions. Undo and restart are off online
(US-126). The friend's keys walk him up, down, left and right.

## In the game (US-66)

An online game plays Level 29 (it has the second start marker). The 2D view draws the friend in blue
without a fork, and each screen's camera follows its own Stephen. If either player leaves, the other
sees a message for 3 seconds and goes back to the lobby. The 3D view also draws him in blue on any
level with a `P`; it has no network play, so there he stands still.
