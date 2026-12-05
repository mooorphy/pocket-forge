#!/bin/sh
# make web: dist/game.love with love.js (LÖVE 11.5 as WebAssembly) as dist/web/,
# a folder any web server can host. love.js comes from a pinned commit into
# out/lovejs/, each file checked against its SHA-256; a mismatch stops the build.
set -eu

LOVEJS_REPO=2dengine/love.js
# Changing the commit: love.js also caches 11.5/love.wasm and lua/*.lua in
# the browser by path and never checks them again, so browsers that played
# before would mix an old love.wasm with the new love.js.
LOVEJS_COMMIT=87c5645cfb7b70a0b58e9ab0d656e0fb4c0960d7
CACHE="out/lovejs/$LOVEJS_COMMIT"
OUT=dist/web

# The headers love.js needs (threads need cross-origin isolation; love.js
# evaluates JavaScript strings, so a CSP must allow 'unsafe-eval').
# tools/web_serve.py sends the same ones.
COOP="same-origin"
COEP="require-corp"
CSP="default-src 'self'; script-src 'self' 'unsafe-eval'; style-src 'self'; img-src 'self' data:; connect-src 'self'; object-src 'none'; base-uri 'self'"

sha256() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | cut -d' ' -f1
    else
        shasum -a 256 "$1" | cut -d' ' -f1
    fi
}

fetch() {
    sum=$1
    path=$2
    file="$CACHE/$path"
    if [ -f "$file" ] && [ "$(sha256 "$file")" = "$sum" ]; then
        return 0
    fi
    mkdir -p "$(dirname "$file")"
    rm -f "$file.part"
    curl -fsSL -o "$file.part" "https://raw.githubusercontent.com/$LOVEJS_REPO/$LOVEJS_COMMIT/$path"
    got=$(sha256 "$file.part")
    if [ "$got" != "$sum" ]; then
        rm -f "$file.part"
        echo "web: $path from love.js does not match its SHA-256 (got $got); not used." >&2
        exit 1
    fi
    mv "$file.part" "$file"
}

while read -r sum path; do
    fetch "$sum" "$path"
done <<EOF
62bed24b72444a53098f1688c80b22fb58535d1a23c2c0e2cfc24a08f87ece79 11.5/love.js
304f195f36d163f3bb2127e7c232fd1fd0791ee2ab61ba003d47096003b53bf1 11.5/love.wasm
ba861c0d17498ee194c5bcf3ee0dd44f8bf7a3486f2e6a561313eb9736170877 11.5/license.txt
f1e55dfdd29902ad0005b67a60bd1ce797c05f5104de132b4f9afbb741f4d43d player.js
14aceedc9ced70de12ecc77b1ba080c3369fe6d08b6645e5fccdaa9115508300 lua/normalize1.lua
e00e50803c0c7199450ae42843798cff7cb41a12339523d815c97abc7bbf7041 lua/normalize2.lua
ce3517c21a15924702e65827260ff09f39792765dcddc4f027870ef25bf47488 license.txt
EOF

# love.js caches packages in the browser (IndexedDB) by file name and never
# checks them again: a hash of the package in the name makes every change a
# new name. The build id alone is not enough: uncommitted builds all share
# "<commit>-dirty".
build=$(cat dist/build.txt)
game="game-$(sha256 dist/game.love | cut -c1-12).love"

rm -rf "$OUT"
mkdir -p "$OUT/11.5" "$OUT/lua" "$OUT/fonts"
for path in 11.5/love.js 11.5/love.wasm 11.5/license.txt player.js lua/normalize1.lua lua/normalize2.lua; do
    cp "$CACHE/$path" "$OUT/$path"
done
cp "$CACHE/license.txt" "$OUT/love.js-license.txt"
cp dist/game.love "$OUT/$game"

# The handheld around the game (tools/web/): its page, the Silkscreen font
# with its license, and the game's title and controls. BACK=<url> (make web
# BACK=...) adds a "Back" link to the page that embeds the game; without
# it the link is left out.
BACK=${BACK:-}
case "$BACK" in
    *[!A-Za-z0-9/:._~?#=%-]*)
        echo "web: BACK=$BACK has characters a link here cannot take; use a plain URL or path." >&2
        exit 1
        ;;
esac
if [ -n "$BACK" ]; then
    sed -e "s/@GAME@/$game/" -e "s|@BACK@|$BACK|" tools/web/index.html >"$OUT/index.html"
else
    sed -e "s/@GAME@/$game/" -e "/data-back/d" tools/web/index.html >"$OUT/index.html"
fi
cp tools/web/shell.css tools/web/shell.js "$OUT/"
cp assets/fonts/Silkscreen-Regular.ttf assets/fonts/OFL.txt "$OUT/fonts/"
"${LUAJIT:-luajit}" tools/web_controls.lua >"$OUT/controls.json"

cat >"$OUT/.htaccess" <<EOF
<IfModule mod_headers.c>
  Header set Cross-Origin-Opener-Policy "$COOP"
  Header set Cross-Origin-Embedder-Policy "$COEP"
  Header set Content-Security-Policy "$CSP"
</IfModule>
<IfModule mod_mime.c>
  AddType application/wasm .wasm
</IfModule>
EOF

echo "dist/web/ ($(du -sk "$OUT" | cut -f1) KB, build $build): make web-run plays it at http://127.0.0.1:8000/"
