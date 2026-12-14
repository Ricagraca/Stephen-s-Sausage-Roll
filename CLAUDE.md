# Stephen's Sausage Roll (Godot 4, GDScript)

Two-player co-op puzzle game inspired by Stephen's Sausage Roll. Grid-based, turn-based.
The owner wants to UNDERSTAND every line: keep changes small and explain them.

## Workflow (one US = one branch = one PR)
1. Pick the work: `gh issue list --state open --limit 30 --json number,title`.
   Take the lowest `US-NN` whose "Blocked by" issues are all closed. Do not pick by guess.
2. Before coding, state a plan in at most 8 lines (files, nodes, why). Wait for "go".
3. Branch `us-NN-short-name`. Implement ONLY that issue. No drive-by refactors.
4. Verify before every push, and report which of these ran (and which could not):
   - `bash .github/scripts/check.sh` (gdformat + gdlint; CI runs the same). If `gdformat` is missing, say so.
   - Headless parse of the whole project: `godot --headless --path . --quit`, no errors.
   - Every test: `GODOT=<godot console exe> bash .github/scripts/run_tests.sh` (CI runs the same).
   - Godot is not on PATH; use `~/Downloads/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64/*_console.exe`.
   - Do not paste full output back.
5. Commit, push, open a PR with `gh pr create` using the PR template. Body has `Closes #<issue>`.
   Commit messages and PR titles are `US-<ID>: description` (e.g. `US-63: Undo and restart`),
   or `NO-STORY: description` when there is no issue (docs, lint, chores).
- A PR that adds or changes a level must include a GIF of the level being completed.
6. Never merge. The owner reviews and merges.

## Token rules (important)
- Do not read `.godot/`, `build/`, `*.import`, images, audio, or large `.tscn` files whole.
  Use Grep first, then Read with offset/limit.
- Do not re-read a file you just wrote or edited. Do not re-explain code already explained.
- Do not paste whole files in chat. Show only the changed lines or a short summary.
- Keep replies short. No recap of steps, no restating the issue.
- Do not explore the whole repo. Read the issue, `docs/` and the few files it names.
- One US per session. After the PR is open, stop and tell the owner to `/clear`.
- Ask one short question when blocked; do not guess and build large things on the guess.

## PR review guide
- Max 40 lines. Explain WHAT each file/function does and WHY, in plain words,
  and name the Godot concept used (signal, autoload, tween, ...). Link to the Godot docs page.

## Architecture rules
- Game rules live in pure scripts (`scripts/rules.gd`, `scripts/grid.gd`): data in, data out.
  They must not use Nodes, scenes, input or rendering. This makes undo, tests and networking easy.
- Scenes only render state and forward input. Network sync comes later and sends actions, not positions.
- Cross-system messages go through the `Events` autoload (signals), not hard node paths.
- Levels are data files in `levels/`.

## Godot conventions (official style guide + best practices)
- Folders: `scripts/` = pure logic only (no Node, no `extends Node*`). A script that extends a Node
  lives next to its `.tscn` in `scenes/` with the same name (`stephen.tscn` + `stephen.gd`).
  Colours shared by the 2D and 3D views live in `scripts/palette.gd` (constants only).
- One concept per file; rules for a thing go in `<thing>_rules.gd`, drawing in the node script.
- File order inside a script: `class_name`, `extends`, doc comment, signals, enums, constants,
  `@export`, public vars, private vars (`_x`), `_ready`/`_process` callbacks, public funcs, private funcs.
- "Call down, signal up": a parent calls methods on its children; a child tells its parent with a
  signal. Siblings never reach for each other by node path; use the `Events` autoload.
- A scene must work alone (press F6 on it). It gets what it needs from its parent, not by `get_node("../..")`.
- Autoloads only for truly global services (`Events`, `Audio`, `Network`). Game state is NOT a global.
- Game state is plain typed data passed in and out of `rules`. Avoid new magic dictionary keys:
  document each key in the doc comment of the function that owns it.
- Commit the `.uid` files Godot creates next to each `.gd` (Godot 4.4+): they keep references
  valid when files are moved or renamed. Never commit `.godot/`.
- Tests: pure rules are tested headless with `-s tests/test_*.gd`; anything needing autoloads is a
  small test scene run with `res://tests/<name>.tscn`. Every bug fix adds a regression test.
  A new one-player level adds one line to `tests/level_solutions.txt`, not a new script.
- Signals/functions/vars: `snake_case`; enum names `PascalCase`, enum values `UPPER_SNAKE`.

## GDScript style
- Static typing everywhere (`var x: int`, `func f(a: Vector2i) -> bool`).
- `snake_case` for files, functions, variables; `PascalCase` for classes and scene nodes.
- Signals named in past tense (`level_completed`). Constants `UPPER_SNAKE`.
- Comments explain WHY, not what. Keep functions under ~30 lines.
- Format and lint with gdtoolkit (`gdformat`, `gdlint`); CI enforces it.

## Commands
- Check (format + lint): `bash .github/scripts/check.sh`
- Tests: `bash .github/scripts/run_tests.sh`
- Run game: open in Godot editor (F5). Headless import: `godot --headless --path . --import`
