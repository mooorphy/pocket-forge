#!/bin/sh
# PreToolUse (Write|Edit|NotebookEdit): block file edits outside the repo.
# Claude's own memory and scratchpad locations stay writable.
set -u

root="${CLAUDE_PROJECT_DIR:-$(pwd)}"
file=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty')
[ -n "$file" ] || exit 0

case "$file" in
    */../* | */..) ;;
    "$root"/*) exit 0 ;;
    "$HOME"/.claude/* | /tmp/claude-* | /private/tmp/claude-*) exit 0 ;;
esac

printf 'Blocked: %s is outside the project (%s). Edit files inside the repo only.\n' \
    "$file" "$root" >&2
exit 2
