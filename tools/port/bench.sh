#!/bin/bash
# PortMaster launcher for the @TITLE@ benchmark. Template: `make port` fills
# in the game's id and title. `make device-bench` writes bench.cfg
# (CASES="a b ...") next to game.love; every case runs in its own process
# (cases run back to back in one process measure slower) and writes
# <ports>/@ID@/out/bench-<case>.json.

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
    controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
    controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
    controlfolder="$XDG_DATA_HOME/PortMaster"
else
    controlfolder="/roms/ports/PortMaster"
fi

# shellcheck disable=SC1091
source "$controlfolder/control.txt"
# shellcheck disable=SC1090
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls
# shellcheck disable=SC2154
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

# shellcheck disable=SC2154
GAMEDIR="/$directory/ports/@ID@"
cd "$GAMEDIR" || exit 1

: >"$GAMEDIR/bench-log.txt" && exec > >(tee "$GAMEDIR/bench-log.txt") 2>&1

CASES=""
# shellcheck disable=SC1091
[ -f "$GAMEDIR/bench.cfg" ] && source "$GAMEDIR/bench.cfg"
if [ -z "$CASES" ]; then
    echo "bench launcher: no bench.cfg; run make device-bench on the Mac first"
    exit 1
fi
mkdir -p "$GAMEDIR/out"
echo "bench launcher: start $(date +%s) cases=$CASES device=${DEVICE_NAME}"

export XDG_DATA_HOME="$GAMEDIR/save"
export POCKET_FORGE_DEVICE=1
export POCKET_FORGE_DEVICE_NAME="$DEVICE_NAME"
export POCKET_FORGE_CFW="$CFW_NAME $CFW_VERSION"

# shellcheck disable=SC1091
source "$controlfolder/runtimes/love_11.5/love.txt"

# gptokeyb only for the Select+Start kill; the bench reads no input.
# shellcheck disable=SC2086
$GPTOKEYB "$LOVE_GPTK" -c "$GAMEDIR/@ID@.gptk" &
pm_platform_helper "$LOVE_BINARY"
for case in $CASES; do
    $LOVE_RUN "$GAMEDIR/game.love" --bench "$case"
done
echo "bench launcher: done $(date +%s)"

pm_finish
