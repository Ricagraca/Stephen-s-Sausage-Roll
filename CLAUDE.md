# Stephen's Sausage Roll (Godot 4, GDScript)

Two-player co-op puzzle game inspired by Stephen's Sausage Roll. Grid-based, turn-based.
The owner wants to UNDERSTAND every line: keep changes small and explain them.

## Workflow (one US = one branch = one PR)
1. Pick the work: `gh issue list --state open --limit 30 --json number,title`.
   Take the lowest `US-NN` whose "Blocked by" issues are all closed. Do not pick by guess.
2. Before coding, state a plan in at most 8 lines (files, nodes, why). Wait for "go".
3. Branch `us-NN-short-name`. Implement ONLY that issue. No drive-by refactors.
4. Run `bash scripts/check.sh`. Fix failures. Do not paste its full output back.
5. Commit, push, open a PR with `gh pr create` using the PR template. Body has `Closes #<issue>`.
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

## Size limits
- Max ~5 files and ~100 lines of GDScript per PR. If bigger, propose a split first.
- PR review guide: max 40 lines. Explain WHAT each file/function does and WHY, in plain words,
  and name the Godot concept used (signal, autoload, tween, ...). Link to the Godot docs page.

## Architecture rules
- Game rules live in pure scripts (`scripts/rules.gd`, `scripts/grid.gd`): data in, data out.
  They must not use Nodes, scenes, input or rendering. This makes undo, tests and networking easy.
- Scenes only render state and forward input. Network sync comes later and sends actions, not positions.
- Cross-system messages go through the `Events` autoload (signals), not hard node paths.
- Levels are data files in `levels/`.

## GDScript style
- Static typing everywhere (`var x: int`, `func f(a: Vector2i) -> bool`).
- `snake_case` for files, functions, variables; `PascalCase` for classes and scene nodes.
- Signals named in past tense (`level_completed`). Constants `UPPER_SNAKE`.
- Comments explain WHY, not what. Keep functions under ~30 lines.
- Format and lint with gdtoolkit (`gdformat`, `gdlint`); CI enforces it.

## Commands
- Check (format + lint): `bash scripts/check.sh`
- Run game: open in Godot editor (F5). Headless import: `godot --headless --path . --import`
