# Stephen's Sausage Roll (Godot)

Two-player co-op puzzle game inspired by Stephen's Sausage Roll. Grid-based and turn-based.
Built with Godot 4 and GDScript.

## Status
Early development: the single-player building blocks exist, there is no complete level yet.

| Area | State |
|------|-------|
| Map | Grid data model and text format, tiles rendered as coloured squares |
| Stephen | Placeholder character, turns (Q/E), walks forward/backward (W/S), carries a fork in the tile in front |
| Sausage | Placeholder sausage on two tiles; Stephen can push it along its length |
| Skeleton | Global event bus, audio buses, networking (host/join), lobby screen |
| Tests and CI | Headless Godot tests, gdformat and gdlint on every pull request |

**In review:** sideways pushes roll the sausage, chain pushes, and the fork (not Stephen) does the pushing.

**Next:** grill cooking, level 1 from a data file, win screen, undo/restart, losing in water, then multiplayer.
Open work is tracked as GitHub issues; each one is a branch and a small pull request.

## Demo video
![Test scenarios demo](docs/tests-demo.gif)

7 short clips (also as [mp4](docs/tests-demo.mp4)) of the push, roll,
chain and fall rules that `tests/` checks, replayed on the real level view.

## Level 1 (Infant) solution
![Level 1 Infant solution](docs/infant-level.gif)

The same solution in the 3D view:

![Level 1 Infant solution in 3D](docs/infant-level-3d.gif)

The shortest solution (29 actions, found with a solver that uses the real rules),
replayed on the real level view.

## Touching a grill
![Stephen touches a grill](docs/grill-touch.gif)

Walking into a grill is not allowed, but Stephen still steps onto it for a moment, flashes red and
is thrown back. Sausages he pushes on the way stay rolled, and only then does it count as a turn.

## Stabbing a sausage (wall test level)
![Stab against a wall](docs/stab-wall.gif)

Play it with `level_02_wall` in the level picker. Pushing a sausage against a wall makes the fork
stab it. While stabbed, the sausage is stuck to the fork: Stephen can walk forward and back, and
the turn keys make him sidestep instead. He always keeps facing the sausage, and neither he nor
the sausage can change direction. If walking back would drag the sausage into a wall, it stays
there and comes off the fork. The fork can never enter a wall.

## Controls
| Key | Action |
|-----|--------|
| Q / E | Turn left / right |
| W / S | Walk forward / backward |
| Right-drag | Rotate and tilt the camera (3D) |
| Mouse wheel | Zoom in / out (3D) |
| Middle-click | Reset the camera (3D) |

## Project layout
- `scripts/`: pure game rules (`rules.gd`, `grid.gd`). Data in, data out; no nodes, input or rendering,
  which keeps undo, tests and networking simple.
- `scenes/`: scenes that only draw state and forward input (`level_view`, `lobby`, `main`).
- `autoload/`: global singletons (`Events` signals, `Audio`, `Network`).
- `tests/`: headless test scripts. `levels/`: level data files (empty for now).

## Local setup
1. Install Godot 4.x (same version as `GODOT_VERSION` in `.github/workflows/ci.yml`).
2. Install the GDScript tools: `pip install "gdtoolkit==4.*"`
3. Check code: `bash .github/scripts/check.sh` (add `--fix` to auto-format)
4. Run the tests: `godot --headless --path . -s tests/test_rules.gd` (same for the other files in `tests/`)
5. Play: open the project in the Godot editor and press F5.

## CI
Every pull request runs: GDScript format and lint, then a headless Godot import and tests.
Tagging `v*` builds a Windows export (see `.github/workflows/release.yml`).

## Credits
- **Ricardo Graça**: owner, game design and review.
- **Claude** (Anthropic): AI pair programmer, writes the code with Ricardo through Claude Code.

Inspired by *Stephen's Sausage Roll* by Increpare Games (the game and its rules belong to its authors).
Details for Claude are in `CLAUDE.md`.

## Ladders (3D)

Stephen cannot climb facing the ladder (the fork is in the way). He climbs with the fork to the side, or backs up it and walks down forwards.

![Stephen climbs a ladder in 3D](docs/ladder-3d.gif)

A sausage stuck on the fork can be carried upstairs and freed against a wall there.

![Stephen carries a sausage upstairs](docs/ladder-carry-3d.gif)

## Voxel sausage (3D)

![Juicy voxel sausage](docs/voxel-3d.gif)
