# Stephen's Sausage Roll (Godot)

Two-player co-op puzzle game inspired by Stephen's Sausage Roll. Grid-based and turn-based.
Built with Godot 4 and GDScript.

## Status
Single-player is playable: 26 levels, each with a replay test that solves it with the real rules,
in a 2D view and a 3D view. Two-player rules exist; drawing the partner and network play come next.

| Area | State |
|------|-------|
| Map | Text level format: water, grass, grills, walls, ladders, heights, partner start, `@ride` |
| Stephen | Turns (Q/E), walks (W/S), pushes with his fork, stabs, carries, climbs ladders, rides a sausage |
| Sausages | Slide end-on, roll sideways, chain-push, cook per side and half, burn, sink in water |
| Levels | Levels 1 to 26 with replay tests and 3D GIFs, level picker, undo and restart |
| Two players | Partner rules (walks only, blocks the fork owner); not drawn yet (#125) |
| Skeleton | Global event bus, audio buses, networking (host/join), lobby screen |
| Tests and CI | Headless Godot tests, gdformat and gdlint on every pull request |

Open work is tracked as GitHub issues; each one is a branch and a small pull request.
The precise rules are in [`docs/rules.md`](docs/rules.md).

## Controls
| Key | Action |
|-----|--------|
| Q / E | Turn left / right (sidestep while carrying a sausage) |
| W / S | Walk forward / backward |
| Z | Undo |
| R | Restart the level |

## Mechanics

### Pushing, rolling and cooking
<table>
<tr>
<td align="center"><img src="docs/tests-demo.gif" width="380" alt="Push, roll, chain and fall rules in 2D"><br>2D (also as <a href="docs/tests-demo.mp4">mp4</a>)</td>
<td align="center"><img src="docs/push-roll-3d.gif" width="380" alt="Push, roll, chain and fall rules in 3D"><br>3D</td>
</tr>
</table>

Short clips of the push, roll, chain and fall rules that `tests/` checks, replayed on the real
level views.

![Cooking on grills: both sides cooked wins, a side cooked twice burns](docs/cooking-3d.gif)

- The fork, not Stephen, pushes. A sausage pushed along its length slides; pushed sideways it rolls
  and flips over, so the other side touches the ground.
- A pushed sausage shoves any sausage in its way (chain push).
- Each sausage has two sides, each split into two halves (one per tile). A half resting on a grill
  after a move gains one level: raw, cooked, burned.
- The level is won when every half of every sausage is exactly cooked. A burned half loses.

### Sausages in water
<table>
<tr>
<td align="center"><img src="docs/below-before.gif" width="380" alt="Before: Stephen could still touch a sunk sausage"><br>Before (US-139)</td>
<td align="center"><img src="docs/below-after.gif" width="380" alt="After: the fork passes over a sunk sausage"><br>After (US-139)</td>
</tr>
</table>

![A sausage sinks when both halves are over water](docs/sausage-sinks-3d.gif)

A sausage may hang over the edge with one half on land. When both halves are over water it sinks
and the level is lost. A sunk sausage, or one lying lower than Stephen, is out of reach: it never
blocks him, moves or gets stabbed, and the fork passes over it.

### Touching a grill
<table>
<tr>
<td align="center"><img src="docs/grill-touch.gif" width="380" alt="Stephen touches a grill (2D)"><br>2D</td>
<td align="center"><img src="docs/grill-touch-3d.gif" width="380" alt="Stephen touches a grill (3D)"><br>3D</td>
</tr>
</table>

Walking onto a grill is not allowed, but Stephen still steps onto it for a moment, flashes red,
screams and is thrown back. Sausages he pushes on the way stay where they rolled and cook where they
land, and only then does it count as a turn (it can be undone, won or lost). A sausage on the fork
comes back with him unchanged. If the step is blocked for another reason he only screams.

### Stabbing and carrying (wall test level)
<table>
<tr>
<td align="center"><img src="docs/stab-wall.gif" width="380" alt="Stab against a wall in 2D"><br>2D</td>
<td align="center"><img src="docs/stab-wall-3d.gif" width="380" alt="Stab against a wall in 3D"><br>3D</td>
</tr>
</table>

Play it with `level_02_wall` in the level picker. Pushing a sausage against a wall makes the fork
stab it. While stabbed, the sausage is stuck to the fork: Stephen can walk forward and back, and
the turn keys make him sidestep instead. He always keeps facing the sausage, and neither he nor
the sausage can change direction. If walking back would drag the sausage into a wall, it stays
there and comes off the fork. The fork can never enter a wall, and a turn is refused if a wall is
on the corner the fork swings across.

### Ladders and height
<table>
<tr>
<td align="center"><img src="docs/ladder-3d.gif" width="260" alt="Stephen climbs a ladder in 3D"><br>Climbing</td>
<td align="center"><img src="docs/ladder-carry-3d.gif" width="260" alt="Stephen carries a sausage upstairs"><br>Carrying a sausage upstairs</td>
<td align="center"><img src="docs/ladders-climb-3d.gif" width="260" alt="Ladder walkthrough with captions"><br>Walkthrough: blocked, back up, down, sideways, carry</td>
</tr>
</table>

Stephen cannot climb facing the ladder (the fork is in the way). He climbs with the fork to the
side, or backs up it and walks down forwards. A sausage stuck on the fork can be carried upstairs
and freed against a wall there. Loose sausages cannot be pushed or stabbed from another height.
Try it with `level_03_ladder` and `level_04_carry`.

### Standing on a sausage (`@ride`)
<table>
<tr>
<td align="center"><img src="docs/ride-3d.gif" width="260" alt="Stephen mounts a sausage and rolls it over two grill rows"><br>Rules demo (keys <code>wwsss</code>)</td>
<td align="center"><img src="docs/ride_demo-3d.gif" width="260" alt="The ride demo level played in 3D"><br>From a level file (keys <code>ewss</code>)</td>
<td align="center"><img src="docs/ride-ledge-3d.gif" width="260" alt="Step down from a ledge, roll over the grills, turn and walk off"><br>From a ledge, roll, turn, walk off (keys <code>ewsseww</code>)</td>
</tr>
</table>

Off by default; a level switches it on with an `@ride` line at the top. Stephen gets on by stepping
forward from a ledge down onto a sausage lying one level below (never at his own level). On it,
W/S across the sausage roll it one tile the opposite way and carry him along; it flips and cooks
like a pushed sausage but never rolls up a ledge. He can turn on top of it, then walk along it to
the other half or step off the end onto ground level with him. The newest GIF plays
[`docs/ride_demo.txt`](docs/ride_demo.txt), which also has a partner start `P` (blue).

The ledge mount and turning on top come from #264 (not merged yet); the first two GIFs show the
earlier version.

### Two players
A level may place a second Stephen with `P`. He has no fork and only walks one tile on free grass at
the same height; he never pushes or stabs. To the fork owner he is a wall: a sausage pushed into him
is held and stabbed instead of rolling.

![The partner holds a sausage so the fork can stab it](docs/two-players-3d.gif)

Level 29 ([`levels/level_29_two_cooks.txt`](levels/level_29_two_cooks.txt)) uses every mechanic with two
players: seven sausages in six rooms. Its recorded solution is replayed by `tests/test_level_29.gd`.

![Level 29 played by two players](docs/level-29-3d.gif)

The game view does not draw the partner yet (#125): in this GIF he is drawn by the recording
script, and every move goes through `Rules.try_move_player`.

## Levels

### Level 1 (Infant) solution
<table>
<tr>
<td align="center"><img src="docs/infant-level.gif" width="380" alt="Level 1 Infant solution"><br>2D</td>
<td align="center"><img src="docs/infant-level-3d.gif" width="380" alt="Level 1 Infant solution in 3D"><br>3D</td>
</tr>
</table>

The shortest solution (29 actions, found with a solver that uses the real rules), replayed on the
real level view.

### Levels 2 to 26
Each level has a solution in `tests/level_solutions.txt`, replayed with the real rules by
`tests/test_level_solutions.gd`, and a GIF of that solution in the 3D view.

<table>
<tr><td align="center"><img src="docs/level-02-3d.gif" width="200" alt="Level 2 Southjaunt"><br><b>2. Southjaunt</b></td><td align="center"><img src="docs/level-03-3d.gif" width="200" alt="Level 3 Lachrymose Head"><br><b>3. Lachrymose Head</b></td><td align="center"><img src="docs/level-04-3d.gif" width="200" alt="Level 4 Fiery Jut"><br><b>4. Fiery Jut</b></td><td align="center"><img src="docs/level-05-3d.gif" width="200" alt="Level 5 Maiden's Walk"><br><b>5. Maiden's Walk</b></td></tr>
<tr><td align="center"><img src="docs/level-06-3d.gif" width="200" alt="Level 6 Happy Pool"><br><b>6. Happy Pool</b></td><td align="center"><img src="docs/level-07-3d.gif" width="200" alt="Level 7 Merchant's Elegy"><br><b>7. Merchant's Elegy</b></td><td align="center"><img src="docs/level-08-3d.gif" width="200" alt="Level 8 Seafinger"><br><b>8. Seafinger</b></td><td align="center"><img src="docs/level-09-3d.gif" width="200" alt="Level 9 Comely Hearth"><br><b>9. Comely Hearth</b></td></tr>
<tr><td align="center"><img src="docs/level-10-3d.gif" width="200" alt="Level 10 Little Fire"><br><b>10. Little Fire</b></td><td align="center"><img src="docs/level-11-3d.gif" width="200" alt="Level 11 Eastreach"><br><b>11. Eastreach</b></td><td align="center"><img src="docs/level-12-3d.gif" width="200" alt="Level 12 Bay's Neck"><br><b>12. Bay's Neck</b></td><td align="center"><img src="docs/level-13-3d.gif" width="200" alt="Level 13 Burning Wharf"><br><b>13. Burning Wharf</b></td></tr>
<tr><td align="center"><img src="docs/level-14-3d.gif" width="200" alt="Level 14 Inlet Shore"><br><b>14. Inlet Shore</b></td><td align="center"><img src="docs/level-15-3d.gif" width="200" alt="Level 15 The Clover"><br><b>15. The Clover</b></td><td align="center"><img src="docs/level-16-3d.gif" width="200" alt="Level 16 The Anchorage"><br><b>16. The Anchorage</b></td><td align="center"><img src="docs/level-17-3d.gif" width="200" alt="Level 17 Sad Farm"><br><b>17. Sad Farm</b></td></tr>
<tr><td align="center"><img src="docs/level-18-3d.gif" width="200" alt="Level 18 Emerson Jetty"><br><b>18. Emerson Jetty</b></td><td align="center"><img src="docs/level-19-3d.gif" width="200" alt="Level 19 Cove"><br><b>19. Cove</b></td><td align="center"><img src="docs/level-20-3d.gif" width="200" alt="Level 20 Rough Field"><br><b>20. Rough Field</b></td><td align="center"><img src="docs/level-21-3d.gif" width="200" alt="Level 21 Barrow Set"><br><b>21. Barrow Set</b></td></tr>
<tr><td align="center"><img src="docs/level-22-3d.gif" width="200" alt="Level 22 Fallow Earth"><br><b>22. Fallow Earth</b></td><td align="center"><img src="docs/level-23-3d.gif" width="200" alt="Level 23 Twisty Farm"><br><b>23. Twisty Farm</b></td><td align="center"><img src="docs/level-24-3d.gif" width="200" alt="Level 24 The Paddock"><br><b>24. The Paddock</b></td><td align="center"><img src="docs/level-25-3d.gif" width="200" alt="Level 25 Beautiful Horizon"><br><b>25. Beautiful Horizon</b></td></tr>
<tr><td align="center"><img src="docs/level-26-3d.gif" width="200" alt="Level 26 The Great Tower"><br><b>26. The Great Tower</b></td></tr>
</table>

### Level 31 (Cold Cliff, stand-in map)
This map is **not** the original Cold Cliff; it is our own until the real layout is added.

<img src="docs/level-31-3d.gif" width="380" alt="Level 31 Cold Cliff stand-in solved in 3D">

### Level 32 (Cold Pit, stand-in map)
This map is **not** the original Cold Pit; it is our own until the real layout is added.

<img src="docs/level-32-3d.gif" width="380" alt="Level 32 Cold Pit stand-in solved in 3D">

### Level 33 (Cold Plateau, stand-in map)
This map is **not** the original Cold Plateau; it is our own until the real layout is added.

<img src="docs/level-33-3d.gif" width="380" alt="Level 33 Cold Plateau stand-in solved in 3D">
### Level 34 (Cold Head, stand-in map)
This map is **not** the original Cold Head; it is our own until the real layout is added.

<img src="docs/level-34-3d.gif" width="380" alt="Level 34 Cold Head stand-in solved in 3D">

### Level 35 (Cold Ladder, stand-in map)
This map is **not** the original Cold Ladder; it is our own until the real layout is added.

<img src="docs/level-35-3d.gif" width="380" alt="Level 35 Cold Ladder stand-in solved in 3D">

### Level 36 (Cold Terrace, stand-in map)
This map is **not** the original Cold Terrace; it is our own until the real layout is added.

<img src="docs/level-36-3d.gif" width="380" alt="Level 36 Cold Terrace stand-in solved in 3D">

### Level 37 (Cold Sausage, stand-in map)
This map is **not** the original Cold Sausage; it is our own until the real layout is added.

<img src="docs/level-37-3d.gif" width="380" alt="Level 37 Cold Sausage stand-in solved in 3D">

### Level 38 (Cold Horizon, stand-in map)
This map is **not** the original Cold Horizon; it is our own until the real layout is added.

<img src="docs/level-38-3d.gif" width="380" alt="Level 38 Cold Horizon stand-in solved in 3D">

### Level 39 (Cold Gate, stand-in map)
This map is **not** the original Cold Gate; it is our own until the real layout is added.

<img src="docs/level-39-3d.gif" width="380" alt="Level 39 Cold Gate stand-in solved in 3D">

## 3D view
![Juicy voxel sausage](docs/voxel-3d.gif)

The 3D view draws the same state as the 2D view, with a voxel sausage that shows how each half is cooked.

## Project layout
- `scripts/`: pure game rules (`rules.gd`, `ride_rules.gd`, `stack_rules.gd`, `sausage_rules.gd`,
  `grid.gd`, `level_loader.gd`) and the shared colours (`palette.gd`).
  Data in, data out; no nodes, input or rendering, which keeps undo, tests and networking simple.
- `scenes/`: scenes that only draw state and forward input, each `.tscn` next to its `.gd`
  (`level_view`, `level_view_3d`, `stephen`, `sausage`, `level_select`, `lobby`, `main`).
- `autoload/`: global singletons (`Events` signals, `Audio`, `Network`).
- `levels/`: level data files. `tests/`: headless test scripts. `docs/`: rules and GIFs.

## Level format
```
@ride      optional rule lines at the top
~ water    . grass    # grill    W wall
U D L R    ladder; the letter points at the higher neighbour
S Stephen  F the tile his fork points at (his facing)
<> horizontal sausage    ^ over v vertical sausage
P          where the partner starts (optional)
```
An optional block of digits (0-9) after a blank line gives each tile's height. See `scripts/level_loader.gd`.

## Local setup
1. Install Godot 4.x (same version as `GODOT_VERSION` in `.github/workflows/ci.yml`).
2. Install the GDScript tools: `pip install "gdtoolkit==4.5.*"`
3. Check code: `bash .github/scripts/check.sh` (add `--fix` to auto-format)
4. Run every test: `bash .github/scripts/run_tests.sh` (set `GODOT=/path/to/godot` if it is not on PATH).
   One file: `godot --headless --path . -s tests/test_rules.gd`
5. Play: open the project in the Godot editor and press F5, then pick a level.

## CI
Every pull request runs: GDScript format and lint, then a headless Godot import and tests.
Tagging `v*` builds a Windows export (see `.github/workflows/release.yml`).

## Credits
- **Ricardo Graça**: owner, game design and review.
- **Claude** (Anthropic): AI pair programmer, writes the code with Ricardo through Claude Code.

Inspired by *Stephen's Sausage Roll* by Increpare Games (the game and its rules belong to its authors).
Details for Claude are in `CLAUDE.md`.
