# Stephen's Sausage Roll (Godot)

Two-player co-op puzzle game inspired by Stephen's Sausage Roll. Built with Godot 4 and GDScript.

## Workflow
Work is tracked as GitHub issues `US-01` to `US-22`, to be done in order (see "Blocked by" in each issue).
One issue = one branch = one small pull request, reviewed before merging.
Details for Claude are in `CLAUDE.md`.

## Local setup
1. Install Godot 4.x (same version as `GODOT_VERSION` in `.github/workflows/ci.yml`).
2. Install the GDScript tools: `pip install "gdtoolkit==4.*"`
3. Check code: `bash scripts/check.sh` (add `--fix` to auto-format)

## CI
Every pull request runs: GDScript format and lint, then a headless Godot import and (later) tests.
Tagging `v*` builds a Windows export (see `.github/workflows/release.yml`).
