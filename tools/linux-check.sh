#!/bin/sh
# The headless Linux check (docs/forge/milestones/m6.md): a fresh Ubuntu
# container gets the tools as /setup's Linux section installs them, then
# runs make rocks, make check and make doctor on a copy of this repo.
# x86_64, because LÖVE 11.5's AppImage exists only for it. Needs Docker;
# run from the repo root: sh tools/linux-check.sh
set -eu

IMAGE=ubuntu:24.04
STYLUA_VERSION=2.6.0
LOVE_URL=https://github.com/love2d/love/releases/download/11.5/love-11.5-x86_64.AppImage
LOVE_SHA256=65a673406431eff7167a15a032bf7a2e4ba50108e091eb7b176465831f9b5e00

inside() {
    export DEBIAN_FRONTEND=noninteractive
    echo "== packages"
    apt-get update -qq
    apt-get install -y -qq --no-install-recommends make git luajit libluajit-5.1-dev luarocks \
        build-essential shellcheck jq zip unzip rsync openssh-client curl ca-certificates >/dev/null

    echo "== stylua $STYLUA_VERSION"
    curl -fsSL -o /tmp/stylua.zip \
        "https://github.com/JohnnyMorganz/StyLua/releases/download/v$STYLUA_VERSION/stylua-linux-x86_64.zip"
    unzip -q -o /tmp/stylua.zip -d /usr/local/bin

    echo "== LÖVE 11.5 AppImage"
    mkdir -p "$HOME/.local/share/love-11.5" "$HOME/.local/bin"
    curl -fsSL -o /tmp/love.AppImage "$LOVE_URL"
    echo "$LOVE_SHA256  /tmp/love.AppImage" | sha256sum -c -
    chmod +x /tmp/love.AppImage
    # The AppImage marker in the ELF header (bytes 8 to 10) stops emulated
    # x86_64 (Docker on Apple silicon) from running it; zero it after the
    # hash check. Real x86_64 Linux needs no such step.
    printf '\000\000\000' | dd of=/tmp/love.AppImage bs=1 seek=8 conv=notrunc 2>/dev/null
    (cd "$HOME/.local/share/love-11.5" && /tmp/love.AppImage --appimage-extract >/dev/null)
    ln -sf "$HOME/.local/share/love-11.5/squashfs-root/AppRun" "$HOME/.local/bin/love"
    export PATH="$HOME/.local/bin:$PATH"
    love --version

    echo "== repo copy"
    rsync -a --exclude .git --exclude .rocks --exclude out --exclude dist --exclude tools/device.env /src/ /work/
    cd /work
    git config --global user.name "linux-check"
    git config --global user.email "linux-check@example.invalid"
    git init -q && git add -A && git commit -q -m snapshot

    echo "== make rocks"
    make rocks >/tmp/rocks.log 2>&1 || {
        tail -n 40 /tmp/rocks.log
        exit 1
    }
    echo "== make check"
    make check
    echo "== make doctor"
    make doctor
}

if [ "${1:-}" = inside ]; then
    inside
    exit 0
fi

root=$(cd "$(dirname "$0")/.." && pwd)
command -v docker >/dev/null 2>&1 || {
    echo "linux-check: needs Docker" >&2
    exit 1
}
docker run --rm --platform linux/amd64 -v "$root:/src:ro" "$IMAGE" sh /src/tools/linux-check.sh inside
