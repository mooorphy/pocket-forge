#!/bin/sh
# PostToolUse (Write|Edit): format and lint the touched .lua file.
# Lint errors exit 2 so Claude sees them on stderr.
set -u

root="${CLAUDE_PROJECT_DIR:-$(pwd)}"
file=$(jq -r '.tool_input.file_path // empty')

case "$file" in
    "$root"/.rocks/* | "$root"/lib/* | "$root"/dist/* | "$root"/out/* | "$root"/examples/*) exit 0 ;;
    "$root"/*.lua) ;;
    *) exit 0 ;;
esac
[ -f "$file" ] || exit 0

cd "$root" || exit 0
stylua "$file" >/dev/null 2>&1 || true

if ! out=$(.rocks/bin/luacheck --no-color --formatter plain "$file" 2>&1); then
    printf 'luacheck failed for %s:\n%s\n' "${file#"$root"/}" "$out" >&2
    exit 2
fi
exit 0
