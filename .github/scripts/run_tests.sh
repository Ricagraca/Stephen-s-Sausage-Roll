#!/usr/bin/env bash
# Runs every headless test in tests/. Used locally and by CI.
#   - tests/test_*.gd that extend SceneTree run as scripts:  godot -s tests/test_x.gd
#   - tests/*.tscn run as scenes (they need autoloads):       godot res://tests/x.tscn
# A test fails if it exits non-zero, prints FAIL, or Godot prints a script error.
# Godot binary: $GODOT, or "godot" on PATH.
#   GODOT=/path/to/Godot_console.exe bash .github/scripts/run_tests.sh
set -uo pipefail

cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
# A test with a script error may never call quit(); do not let it hang CI.
TIMEOUT_SECONDS=60

failed=()
count=0

run_one() {
  local name="$1"
  shift
  count=$((count + 1))
  local log
  log=$(timeout "$TIMEOUT_SECONDS" "$GODOT" --headless --path . "$@" 2>&1)
  local code=$?
  if [ $code -ne 0 ] || grep -qE "^FAIL|SCRIPT ERROR|Parse Error" <<<"$log"; then
    echo "FAIL $name (exit $code)"
    grep -E "FAIL|ERROR" <<<"$log" | head -20
    failed+=("$name")
  else
    echo "ok   $name"
  fi
}

for file in tests/test_*.gd; do
  # Scripts that extend Node belong to a .tscn and run through that scene below.
  if grep -q "^extends SceneTree" "$file"; then
    run_one "$file" -s "$file"
  fi
done

for scene in tests/*.tscn; do
  [ -e "$scene" ] || continue
  run_one "$scene" "res://$scene"
done

echo
if [ ${#failed[@]} -gt 0 ]; then
  echo "${#failed[@]} of $count test file(s) failed: ${failed[*]}"
  exit 1
fi
echo "OK: $count test file(s) passed."
