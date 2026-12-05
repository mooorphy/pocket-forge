#!/bin/sh
# Device commands for the PortMaster port (docs/forge/milestones/m3.md, m5.md).
# Run by the Makefile after `make package port`:
#   deploy        copy the game folder, its launchers and (on muOS) the
#                 catalogue art to the firmware's places
#   zip-install   copy dist/<id>.zip into PortMaster's autoinstall folder;
#                 PortMaster installs it on its next start
#   device-logs   print the game's log.txt and any bench results
#   device-bench  run Game.bench cases on the device (CASE=all or a name),
#                 one process per case, and compare them with the budget
# TARGET=ssh (default): the handheld over Wi-Fi SSH and rsync; the firmware
#   is found over SSH (src/core/firmware.lua).
# TARGET=sd: the card's games partition mounted on this computer at
#   $SD_MOUNT; the firmware is found from the folders on it.
# Settings come from tools/device.env (copy of tools/device.env.example).
set -eu
export LC_NUMERIC=C # printf with decimal points

cmd="${1:-}"
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
env_file="$here/device.env"
TARGET="${TARGET:-ssh}"
CASE="${CASE:-all}"
LOVE_BIN="${LOVE_BIN:-/Applications/love.app/Contents/MacOS/love}"
LUAJIT="${LUAJIT:-luajit}"
BENCH_WAIT_BASE=120 # seconds until the first result, then per case
BENCH_WAIT_CASE=45

die() {
    echo "$cmd: $*" >&2
    exit 1
}

[ -f "$env_file" ] ||
    die "tools/device.env not found. Copy tools/device.env.example to tools/device.env and fill it in."
# shellcheck disable=SC1090
. "$env_file"
[ -f "$root/dist/port.env" ] || die "dist/port.env missing; run make port (make deploy does it)."
# shellcheck disable=SC1091
. "$root/dist/port.env"

# DEVICE_SD1 is the name before M5.
DEVICE_ROOT="${DEVICE_ROOT:-${DEVICE_SD1:-}}"

need() {
    for var in "$@"; do
        eval "val=\${$var:-}"
        # shellcheck disable=SC2154
        [ -n "$val" ] || die "$var is missing in tools/device.env (see tools/device.env.example)."
    done
}

build_id() {
    cat "$root/dist/build.txt" 2>/dev/null || echo "unknown"
}

firmware() {
    (cd "$root" && "$LUAJIT" tools/firmware.lua "$@")
}

# --- SSH target ---------------------------------------------------------------

ssh_opts() {
    echo "-o BatchMode=yes -o ConnectTimeout=5 -p ${DEVICE_SSH_PORT:-22}"
}

dev() {
    # Commands are composed here on purpose and run on the device.
    # DEVICE_HOST and DEVICE_USER come from device.env.
    # shellcheck disable=SC2046,SC2029,SC2153
    ssh $(ssh_opts) "$DEVICE_USER@$DEVICE_HOST" "$@"
}

ssh_check() {
    need DEVICE_HOST DEVICE_USER
    dev true 2>/dev/null ||
        die "cannot reach $DEVICE_USER@$DEVICE_HOST over SSH. Is the device on and on Wi-Fi, SSH enabled on it, the key installed? On macOS the terminal app also needs the Local Network permission (otherwise the system message is \"No route to host\")."
}

# --- SD target ----------------------------------------------------------------

sd_check() {
    need SD_MOUNT
    [ -d "$SD_MOUNT" ] || die "no card mounted at $SD_MOUNT. Insert the card (or fix SD_MOUNT in tools/device.env)."
}

# macOS: diskutil. Linux: udisksctl (no sudo), else umount. WSL2: the card
# is a Windows drive (SD_MOUNT=/mnt/<letter>), ejected in Windows.
sd_eject() {
    if command -v diskutil >/dev/null 2>&1; then
        diskutil eject "$SD_MOUNT" >/dev/null && echo "card ejected" && return
    elif grep -qi microsoft /proc/version 2>/dev/null; then
        echo "eject the card in Windows (Explorer: right-click the drive > Eject)"
        return
    elif command -v udisksctl >/dev/null 2>&1; then
        src=$(findmnt -n -o SOURCE --target "$SD_MOUNT" 2>/dev/null || true)
        if [ -n "$src" ] && udisksctl unmount -b "$src" >/dev/null 2>&1; then
            echo "card unmounted"
            return
        fi
    elif umount "$SD_MOUNT" 2>/dev/null; then
        echo "card unmounted"
        return
    fi
    echo "could not eject the card at $SD_MOUNT: eject it in the file manager before taking it out"
}

# --- firmware -----------------------------------------------------------------

# Sets FW_* (src/core/firmware.lua) and base, the root on the target as
# rsync and ssh see it.
locate() {
    case "$TARGET" in
        ssh)
            ssh_check
            probe=$(firmware probe)
            facts=$(dev "$probe") || die "the firmware probe failed on $DEVICE_HOST"
            vars=$(printf '%s\n' "$facts" | firmware detect "$DEVICE_ROOT") || die "no supported firmware on $DEVICE_HOST"
            eval "$vars"
            base="$FW_ROOT"
            ;;
        sd)
            sd_check
            found=$(for p in $(firmware card-paths); do
                if [ -d "$SD_MOUNT/$p" ]; then echo "$p"; fi
            done)
            vars=$(printf '%s\n' "$found" | firmware card) || die "the card at $SD_MOUNT is not a games partition pocket-forge knows"
            eval "$vars"
            base="$SD_MOUNT${FW_ROOT:+/$FW_ROOT}"
            ;;
        *) die "unknown TARGET '$TARGET' (ssh or sd)" ;;
    esac
    echo "$FW_NAME${FW_VERSION:+ $FW_VERSION}${FW_DEVICE:+ on $FW_DEVICE}: $base"
}

# The deploy tree in dist/deploy/, laid out as below the firmware's root.
stage() {
    [ -f "$root/dist/game.love" ] || die "dist/game.love missing; run make package (make deploy does it)."
    cp "$root/dist/game.love" "$root/dist/port/$PORT_ID/"
    tree="$root/dist/deploy"
    rm -rf "$tree"
    mkdir -p "$tree/$FW_SCRIPTS" "$tree/ports"
    cp "$root/dist/port/$PORT_TITLE.sh" "$root/dist/port/$PORT_TITLE Bench.sh" "$tree/$FW_SCRIPTS/"
    cp -R "$root/dist/port/$PORT_ID" "$tree/ports/"
    if [ "$FW_LAYOUT" = muos ]; then
        cp -R "$root/dist/port/muos/." "$tree/"
    fi
}

push() {
    case "$TARGET" in
        ssh)
            rsync -rt -e "ssh $(ssh_opts)" "$root/dist/deploy/" "$DEVICE_USER@$DEVICE_HOST:$base/"
            dev "sync"
            ;;
        sd)
            rsync -rt "$root/dist/deploy/" "$base/"
            sync
            ;;
    esac
}

# --- bench results ------------------------------------------------------------

# Prints one bench JSON (stdin) as a table row; exit status 1 when over budget.
bench_row() {
    sed -E 's/.*"case":"([^"]*)".*"frameMsAvg":([0-9.]+),"frameMsP95":([0-9.]+),"frameMsMax":([0-9.]+),"drawCallsMax":([0-9]+),"cpuMsAvg":([0-9.]+),"cpuMsP95":([0-9.]+).*"loadMs":([0-9.]+),"pass":([a-z]+).*/\1 \2 \3 \4 \5 \6 \7 \8 \9/' |
        {
            read -r name avg p95 max draws cpu cpu95 load pass
            printf '%-14s avg %6.2f  p95 %6.2f  max %6.2f  cpu %5.2f/%5.2f  draws %3d  load %6.0f ms  %s\n' \
                "$name" "$avg" "$p95" "$max" "$cpu" "$cpu95" "$draws" "$load" "$([ "$pass" = true ] && echo ok || echo "OVER BUDGET")"
            [ "$pass" = true ]
        }
}

bench_cases() {
    all=$("$LOVE_BIN" "$root" --bench list) || die "could not list the bench cases with $LOVE_BIN"
    if [ "$CASE" = all ]; then
        echo "$all"
    else
        echo "$all" | grep -qx "$CASE" || die "unknown bench case '$CASE'; cases: $(echo "$all" | tr '\n' ' ')"
        echo "$CASE"
    fi
}

# --- commands -----------------------------------------------------------------

deploy() {
    start=$(date +%s)
    locate
    stage
    push
    case "$TARGET" in
        ssh)
            echo "deployed build $(build_id) to $DEVICE_HOST in $(($(date +%s) - start)) s"
            echo "start it from the Ports menu: $PORT_TITLE"
            ;;
        sd)
            echo "copied build $(build_id) to the card at $SD_MOUNT"
            sd_eject
            echo "put the card into the handheld and start it from the Ports menu: $PORT_TITLE"
            ;;
    esac
}

zip_install() {
    zip="$root/dist/$PORT_ID.zip"
    [ -f "$zip" ] || die "dist/$PORT_ID.zip missing; run make zip (make zip-install does it)."
    locate
    case "$TARGET" in
        ssh)
            dev "mkdir -p '$base/ports/autoinstall'"
            rsync -t -e "ssh $(ssh_opts)" "$zip" "$DEVICE_USER@$DEVICE_HOST:$base/ports/autoinstall/"
            dev "sync"
            echo "dist/$PORT_ID.zip (build $(build_id)) is in $base/ports/autoinstall/"
            echo "open PortMaster on the handheld: it installs the zip, then $PORT_TITLE is in the Ports menu"
            ;;
        sd)
            mkdir -p "$base/ports/autoinstall"
            cp "$zip" "$base/ports/autoinstall/"
            sync
            echo "dist/$PORT_ID.zip (build $(build_id)) is on the card in ports/autoinstall/"
            sd_eject
            echo "put the card into the handheld and open PortMaster: it installs the zip"
            ;;
    esac
}

device_logs() {
    locate
    gamedir="$base/ports/$PORT_ID"
    case "$TARGET" in
        ssh)
            dev "cat '$gamedir/log.txt' 2>/dev/null" ||
                die "no log.txt yet: start the game on the device once."
            ;;
        sd)
            cat "$gamedir/log.txt" 2>/dev/null || die "no log.txt on the card yet: start the game on the device once."
            failed=0
            for f in "$gamedir"/out/bench-*.json; do
                [ -f "$f" ] || continue
                bench_row <"$f" || failed=1
            done
            [ "$failed" = 0 ] || exit 1
            ;;
    esac
}

device_bench() {
    cases=$(bench_cases | tr '\n' ' ' | sed 's/ $//')
    locate
    stage
    push
    gamedir="$base/ports/$PORT_ID"
    case "$TARGET" in
        ssh)
            dev "printf 'CASES=\"%s\"\n' '$cases' > '$gamedir/bench.cfg'; rm -f '$gamedir'/out/bench-*.json"
            echo "build $(build_id) on the device. Start '$PORT_TITLE Bench' from the Ports menu now."
            echo "cases: $cases"
            count=$(echo "$cases" | wc -w | tr -d ' ')
            limit=$((BENCH_WAIT_BASE + BENCH_WAIT_CASE * count))
            waited=0
            mkdir -p "$root/out"
            failed=0
            for c in $cases; do
                while ! dev "test -f '$gamedir/out/bench-$c.json'"; do
                    [ "$waited" -lt "$limit" ] || die "no result for $c after $limit s; see bench-log.txt in $gamedir."
                    sleep 3
                    waited=$((waited + 3))
                done
                sleep 1
                dev "cat '$gamedir/out/bench-$c.json'" >"$root/out/device-bench-$c.json"
                bench_row <"$root/out/device-bench-$c.json" || failed=1
            done
            echo "saved to out/device-bench-<case>.json"
            [ "$failed" = 0 ] || die "over budget (config.budget in src/config.lua)"
            ;;
        sd)
            printf 'CASES="%s"\n' "$cases" >"$gamedir/bench.cfg"
            rm -f "$gamedir"/out/bench-*.json
            echo "card prepared for: $cases (build $(build_id))"
            sd_eject
            echo "put the card into the handheld, start '$PORT_TITLE Bench' from the Ports menu and wait until it returns,"
            echo "then put the card back into this computer and run: make device-logs TARGET=sd"
            ;;
    esac
}

case "$cmd" in
    deploy) deploy ;;
    zip-install) zip_install ;;
    device-logs) device_logs ;;
    device-bench) device_bench ;;
    *)
        echo "usage: TARGET=ssh|sd [CASE=all|<case>] $0 deploy|zip-install|device-logs|device-bench" >&2
        exit 2
        ;;
esac
