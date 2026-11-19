#!/bin/sh
# Stop: run `make check` when the working tree has changes.
# Failures exit 2 so Claude keeps working on them; a second stop in a row
# (stop_hook_active) is let through to avoid an endless loop.
set -u

root="${CLAUDE_PROJECT_DIR:-$(pwd)}"
active=$(jq -r '.stop_hook_active // false')
[ "$active" = "true" ] && exit 0

cd "$root" || exit 0
[ -f Makefile ] || exit 0
[ -n "$(git status --porcelain 2>/dev/null)" ] || exit 0

if ! out=$(make check 2>&1); then
    printf 'make check failed:\n%s\n' "$(printf '%s\n' "$out" | tail -n 40)" >&2
    exit 2
fi
exit 0
