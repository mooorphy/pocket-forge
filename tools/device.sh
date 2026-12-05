#!/bin/sh
# Device commands for the PortMaster port (docs/forge/milestones/m3.md). Run by
# the Makefile after `make package port`:
#   deploy        copy dist/game.love and dist/port/ onto the device
#   device-logs   print the game's log.txt and any bench results
#   device-bench  run Game.bench cases on the device (CASE=all or a name),
#                 one process per case, and compare them with the budget
# TARGET=ssh (default): the handheld over Wi-Fi SSH and rsync.
# TARGET=sd: the card's first partition mounted on this Mac at $SD_MOUNT.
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

DEVICE_SD1="${DEVICE_SD1:-/mnt/mmc}"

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

# --- SSH target ---------------------------------------------------------------

ssh_opts() {
    echo "-o BatchMode=yes -o ConnectTimeout=5 -p ${DEVICE_SSH_PORT:-22}"
}

dev() {
    # Commands are composed here on purpose and run on the device.
    # shellcheck disable=SC2046,SC2029
    ssh $(ssh_opts) "$DEVICE_USER@$DEVICE_HOST" "$@"
}

ssh_check() {
    need DEVICE_HOST DEVICE_USER
    dev true 2>/dev/null ||
        die "cannot reach $DEVICE_USER@$DEVICE_HOST over SSH. Is the device on and on Wi-Fi, SSH enabled in muOS, the key installed? On macOS the terminal app also needs the Local Network permission (otherwise the system message is \"No route to host\")."
}

ssh_push() {
    ssh_check
    rsync -rt -e "ssh $(ssh_opts)" "$root/dist/port/" "$DEVICE_USER@$DEVICE_HOST:$DEVICE_SD1/"
    dev "sync"
}

# --- SD target ----------------------------------------------------------------

sd_check() {
    need SD_MOUNT
    [ -d "$SD_MOUNT" ] || die "no card mounted at $SD_MOUNT. Insert the card (or fix SD_MOUNT in tools/device.env)."
    [ -d "$SD_MOUNT/ROMS" ] ||
        die "$SD_MOUNT has no ROMS/ folder. Is this the muOS card's first partition, and has it booted once?"
}

sd_push() {
    sd_check
    rsync -rt "$root/dist/port/" "$SD_MOUNT/"
    sync
}

sd_eject() {
    diskutil eject "$SD_MOUNT" >/dev/null && echo "card ejected"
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

stage() {
    [ -f "$root/dist/game.love" ] || die "dist/game.love missing; run make package (make deploy does it)."
    cp "$root/dist/game.love" "$root/dist/port/ports/$PORT_ID/"
}

deploy() {
    start=$(date +%s)
    stage
    case "$TARGET" in
        ssh)
            ssh_push
            echo "deployed build $(build_id) to $DEVICE_HOST in $(($(date +%s) - start)) s"
            echo "start it from the Ports menu: $PORT_TITLE"
            ;;
        sd)
            sd_push
            echo "copied build $(build_id) to the card at $SD_MOUNT"
            sd_eject
            echo "put the card into the handheld and start it from the Ports menu: $PORT_TITLE"
            ;;
        *) die "unknown TARGET '$TARGET' (ssh or sd)" ;;
    esac
}

device_logs() {
    case "$TARGET" in
        ssh)
            ssh_check
            dev "cat '$DEVICE_SD1/ports/$PORT_ID/log.txt' 2>/dev/null" ||
                die "no log.txt yet: start the game on the device once."
            ;;
        sd)
            sd_check
            gamedir="$SD_MOUNT/ports/$PORT_ID"
            cat "$gamedir/log.txt" 2>/dev/null || die "no log.txt on the card yet: start the game on the device once."
            failed=0
            for f in "$gamedir"/out/bench-*.json; do
                [ -f "$f" ] || continue
                bench_row <"$f" || failed=1
            done
            [ "$failed" = 0 ] || exit 1
            ;;
        *) die "unknown TARGET '$TARGET' (ssh or sd)" ;;
    esac
}

device_bench() {
    cases=$(bench_cases | tr '\n' ' ' | sed 's/ $//')
    stage
    case "$TARGET" in
        ssh)
            ssh_push
            gamedir="$DEVICE_SD1/ports/$PORT_ID"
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
            sd_push
            gamedir="$SD_MOUNT/ports/$PORT_ID"
            printf 'CASES="%s"\n' "$cases" >"$gamedir/bench.cfg"
            rm -f "$gamedir"/out/bench-*.json
            echo "card prepared for: $cases (build $(build_id))"
            sd_eject
            echo "put the card into the handheld, start '$PORT_TITLE Bench' from the Ports menu and wait until it returns,"
            echo "then put the card back into the Mac and run: make device-logs TARGET=sd"
            ;;
        *) die "unknown TARGET '$TARGET' (ssh or sd)" ;;
    esac
}

case "$cmd" in
    deploy) deploy ;;
    device-logs) device_logs ;;
    device-bench) device_bench ;;
    *)
        echo "usage: TARGET=ssh|sd [CASE=all|<case>] $0 deploy|device-logs|device-bench" >&2
        exit 2
        ;;
esac
