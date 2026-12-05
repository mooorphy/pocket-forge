#!/bin/sh
# Makes room for a new game, or deletes the reference games. Run from the
# repo root.
#   move     the game in src/game, its tests and its AGENTS.md section go
#            to examples/<id>/ (git mv, so history follows them); the
#            skeleton from .claude/skills/new-game/skeleton/ takes their
#            place, so `make check` stays green. Run by /new-game.
#   remove   deletes examples/ after a question (YES=1 skips it); the
#            files stay in git history. Run by `make remove-examples`.
set -eu

SKELETON=.claude/skills/new-game/skeleton
START='<!-- game:start -->'
END='<!-- game:end -->'
LUAJIT=${LUAJIT:-luajit}

die() {
    printf 'examples: %s\n' "$*" >&2
    exit 1
}

meta() {
    "$LUAJIT" -e "package.path = './?.lua;' .. package.path
        io.write(require('src.game.meta').$1)"
}

has_tracked() {
    [ -n "$(git ls-files -- "$1")" ]
}

# The AGENTS.md lines between the game markers (without them).
game_section() {
    awk -v s="$START" -v e="$END" '$0 == e { on = 0 } on { print } $0 == s { on = 1 }' AGENTS.md
}

placeholder_section() {
    cat <<'EOF'
## Game: not set up yet

`/new-game` writes this section: the pitch, the controls, the structure,
where the spec (`docs/game.md`), the milestones (`docs/milestones/`) and
the progress (`docs/progress.md`, newest on top) live, and the dev opts.
EOF
}

move() {
    [ -z "$(git status --porcelain)" ] || die "the working tree has changes: commit or stash them first"
    [ -f src/game/meta.lua ] || die "no game in src/game"
    [ -d "$SKELETON/src/game" ] || die "no skeleton in $SKELETON"
    if [ "$(grep -cxF "$START" AGENTS.md)" != 1 ] || [ "$(grep -cxF "$END" AGENTS.md)" != 1 ]; then
        die "AGENTS.md needs exactly one '$START' and one '$END' line"
    fi

    id=$(meta id)
    title=$(meta title)
    dest="examples/$id"
    [ ! -e "$dest" ] || die "$dest exists already"

    mkdir -p "$dest/tests"
    git mv src/game "$dest/game"
    for pair in unit:tests/unit/game sim:tests/sim replays:tests/replays; do
        name=${pair%%:*}
        dir=${pair#*:}
        if has_tracked "$dir"; then
            git mv "$dir" "$dest/tests/$name"
        fi
        if [ -d "$dir" ]; then
            rmdir "$dir" 2>/dev/null || true
        fi
    done

    {
        cat <<EOF
# Example: $title

A reference game, moved here from \`src/game/\` by \`tools/examples.sh move\`.
The notes below keep the old paths: \`src/game/\` is now \`$dest/game/\`, the
tests are in \`$dest/tests/\`. Play it with \`make run GAME=$id\`. It is not
packaged, linted or checked; read it for ideas.

EOF
        game_section
    } >"$dest/AGENTS.md"

    tmp=$(mktemp)
    placeholder_section >"$tmp.section"
    awk -v s="$START" -v e="$END" -v f="$tmp.section" '
        $0 == s { print; while ((getline line < f) > 0) print line; skip = 1; next }
        $0 == e { skip = 0 }
        !skip { print }
    ' AGENTS.md >"$tmp"
    mv "$tmp" AGENTS.md
    rm -f "$tmp.section"

    cp -R "$SKELETON/." .
    git add AGENTS.md "$dest/AGENTS.md" src/game tests

    printf 'examples: %s moved to %s/ (play it: make run GAME=%s); the skeleton is in src/game/\n' \
        "$title" "$dest" "$id"
}

remove() {
    [ -d examples ] || {
        echo "examples: nothing to remove"
        return 0
    }
    if [ "${YES:-}" != 1 ]; then
        printf 'Delete examples/ for good? The files stay in git history. [y/N] '
        answer=
        read -r answer || true
        case "$answer" in
            y | Y | yes) ;;
            *)
                echo "examples: kept"
                return 0
                ;;
        esac
    fi
    if has_tracked examples; then
        git rm -r -q -f examples
    fi
    rm -rf examples
    echo "examples: deleted (commit to make it final)"
}

case "${1:-}" in
    move) move ;;
    remove) remove ;;
    *) die "usage: tools/examples.sh move|remove" ;;
esac
