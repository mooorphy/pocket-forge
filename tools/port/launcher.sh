#!/bin/bash
# PortMaster launcher for @TITLE@ (LÖVE 11.5 runtime). Template: `make port`
# fills in the game's id and title from src/game/meta.lua. The game data
# lives in <ports>/@ID@/.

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
# SDL maps the firmware's pad with PortMaster's database (set by get_controls).
# shellcheck disable=SC2154
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

# shellcheck disable=SC2154
GAMEDIR="/$directory/ports/@ID@"
cd "$GAMEDIR" || exit 1

: >"$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1
echo "launcher: start $(date +%s) cfw=${CFW_NAME} ${CFW_VERSION} device=${DEVICE_NAME} arch=${DEVICE_ARCH}"

# Saves next to the game on the SD card; deploys never touch save/.
export XDG_DATA_HOME="$GAMEDIR/save"
mkdir -p "$XDG_DATA_HOME"
export POCKET_FORGE_DEVICE=1
export POCKET_FORGE_DEVICE_NAME="$DEVICE_NAME"
export POCKET_FORGE_CFW="$CFW_NAME $CFW_VERSION"

# shellcheck disable=SC1091
source "$controlfolder/runtimes/love_11.5/love.txt"

# gptokeyb turns the buttons into keys and quits the game on Select+Start.
# shellcheck disable=SC2086
$GPTOKEYB "$LOVE_GPTK" -c "$GAMEDIR/@ID@.gptk" &
pm_platform_helper "$LOVE_BINARY"
$LOVE_RUN "$GAMEDIR/game.love"

pm_finish
