#!/usr/bin/env bash
# Format check + lint for all GDScript files. Used locally and by CI.
# Setup once:  pip install "gdtoolkit==4.5.*"
# Auto-fix formatting:  bash .github/scripts/check.sh --fix
set -euo pipefail

cd "$(dirname "$0")/../.."

mapfile -d '' files < <(find . -name '*.gd' \
  -not -path './addons/*' -not -path './.godot/*' -not -path './build/*' -print0)

if [ "${#files[@]}" -eq 0 ]; then
  echo "No GDScript files yet, nothing to check."
  exit 0
fi

if [ "${1:-}" = "--fix" ]; then
  gdformat "${files[@]}"
else
  gdformat --check "${files[@]}"
fi
gdlint "${files[@]}"
echo "OK: ${#files[@]} file(s) passed format and lint."
