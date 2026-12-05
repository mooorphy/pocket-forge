#!/bin/sh
# Checks that this machine can build, test and deploy the game: one line
# per check, and on a problem the fix in one sentence. Exits 1 when a
# check for this computer fails; the handheld's checks are only reported
# (a game can be built without it). Run from the repo root: `make doctor`.
# /setup runs it, fixes what it reports and runs it again.
set -u

LOVE_BIN=${LOVE_BIN:-/Applications/love.app/Contents/MacOS/love}
LUAJIT=${LUAJIT:-luajit}
ENV_FILE=tools/device.env
TESTED_MUOS=2606
MIN_FREE_MB=200

fails=0
os=$(uname -s)

ok() {
    printf '  ok    %s\n' "$1"
}

bad() {
    printf '  FAIL  %s\n        fix: %s\n' "$1" "$2"
    fails=$((fails + 1))
}

# A handheld problem: reported like a failure, but not counted.
warn() {
    printf '  FAIL  %s\n        fix: %s\n' "$1" "$2"
}

note() {
    printf '  --    %s\n' "$1"
}

install_hint() {
    if [ "$os" = Darwin ]; then
        echo "brew install $1 (or run /setup)"
        return
    fi
    if [ "$1" = stylua ]; then
        echo "run /setup (stylua comes from its GitHub release)"
        return
    fi
    pkg=$1
    for pm in apt-get dnf pacman; do
        command -v "$pm" >/dev/null 2>&1 || continue
        case "$pm:$1" in
            apt-get:luajit) pkg="luajit libluajit-5.1-dev" ;;
            apt-get:ssh) pkg=openssh-client ;;
            dnf:luajit) pkg="luajit luajit-devel" ;;
            dnf:ssh | pacman:ssh) pkg=openssh ;;
            pacman:luajit) pkg=luajit ;;
        esac
        case "$pm" in
            apt-get) echo "sudo apt-get install $pkg (or run /setup)" ;;
            dnf) echo "sudo dnf install $pkg (or run /setup)" ;;
            pacman) echo "sudo pacman -S $pkg (or run /setup)" ;;
        esac
        return
    done
    echo "install $1 with your package manager (or run /setup)"
}

check_brew() {
    if command -v brew >/dev/null 2>&1; then
        ok "Homebrew"
        return
    fi
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [ -x "$b" ]; then
            bad "Homebrew is installed but not on PATH" \
                "add 'eval \"\$($b shellenv)\"' to ~/.zprofile and open a new terminal"
            return
        fi
    done
    bad "Homebrew is missing" "run /setup (it gives you the install line)"
}

check_tools() {
    for t in "$@"; do
        if command -v "$t" >/dev/null 2>&1; then
            ok "$t"
        else
            bad "$t is missing" "$(install_hint "$t")"
        fi
    done
}

check_love() {
    bin=$LOVE_BIN
    if [ ! -x "$bin" ] && [ "$os" != Darwin ] && command -v love >/dev/null 2>&1; then
        bin=$(command -v love)
        note "using $bin (set LOVE_BIN=$bin for make)"
    fi
    if [ ! -x "$bin" ]; then
        if [ "$os" = Darwin ]; then
            bad "LÖVE 11.5 is missing ($bin)" "run /setup (it downloads LÖVE 11.5 to /Applications/love.app)"
        else
            bad "LÖVE 11.5 is missing" "run /setup (it puts LÖVE 11.5's AppImage into ~/.local/share/love-11.5)"
        fi
        return
    fi
    version=$("$bin" --version 2>/dev/null | head -n 1)
    case "$version" in
        "LOVE 11.5"*) ok "LÖVE 11.5" ;;
        *) bad "LÖVE reports '$version', the handheld runs 11.5" "install LÖVE 11.5 (run /setup)" ;;
    esac
    if [ "$os" = Darwin ]; then
        app=${bin%/Contents/MacOS/love}
        if xattr -p com.apple.quarantine "$app" >/dev/null 2>&1; then
            bad "macOS still quarantines $app" "xattr -dr com.apple.quarantine $app"
        fi
    fi
}

check_rocks() {
    if .rocks/bin/luacheck --version >/dev/null 2>&1 && .rocks/bin/busted --version >/dev/null 2>&1; then
        ok "luacheck and busted in .rocks/"
    else
        bad "luacheck or busted missing in .rocks/" "make rocks"
    fi
}

check_git() {
    if ! command -v git >/dev/null 2>&1; then
        if [ "$os" = Darwin ]; then
            bad "git is missing" "xcode-select --install"
        else
            bad "git is missing" "$(install_hint git)"
        fi
    elif [ -z "$(git config user.name 2>/dev/null)" ]; then
        bad "git has no user name for commits" "git config --global user.name \"<your name>\" (or run /setup)"
    elif [ -z "$(git config user.email 2>/dev/null)" ]; then
        bad "git has no e-mail for commits (it would make one up from this computer's name)" \
            "git config --global user.email <address> (or run /setup)"
    else
        ok "git"
    fi
}

dev() {
    # shellcheck disable=SC2029
    ssh -o BatchMode=yes -o ConnectTimeout=3 -p "${DEVICE_SSH_PORT:-22}" "$DEVICE_USER@$DEVICE_HOST" "$@"
}

check_device() {
    if [ ! -f "$ENV_FILE" ]; then
        note "not set up yet: /setup walks you through it when the handheld is at hand"
        return
    fi
    # shellcheck disable=SC1090
    . "./$ENV_FILE"
    device_root=${DEVICE_ROOT:-${DEVICE_SD1:-}}
    if [ -z "${DEVICE_HOST:-}" ] || [ -z "${DEVICE_USER:-}" ]; then
        warn "DEVICE_HOST or DEVICE_USER is empty in $ENV_FILE" "fill them in (see tools/device.env.example)"
        return
    fi
    if ! err=$(dev true 2>&1); then
        case "$err" in
            *"No route to host"*)
                warn "SSH to the handheld: No route to host" \
                    "allow your terminal app in System Settings > Privacy & Security > Local Network" ;;
            *)
                warn "SSH to the handheld does not answer" \
                    "turn it on, check Wi-Fi, that SSH is enabled on it and the address in $ENV_FILE (/setup helps)" ;;
        esac
        return
    fi
    ok "SSH to the handheld"
    if ! command -v "$LUAJIT" >/dev/null 2>&1; then
        note "firmware not checked: needs luajit (see above)"
        return
    fi
    facts=$(dev "$("$LUAJIT" tools/firmware.lua probe)" 2>/dev/null)
    if ! vars=$(printf '%s\n' "$facts" | "$LUAJIT" tools/firmware.lua detect "$device_root" 2>&1); then
        warn "firmware: $vars" "pocket-forge runs on muOS, Knulli, ROCKNIX and ArkOS with PortMaster"
        return
    fi
    eval "$vars"
    label="$FW_NAME${FW_VERSION:+ $FW_VERSION}${FW_DEVICE:+ on $FW_DEVICE}"
    case "$FW_NAME $FW_VERSION" in
        "muOS $TESTED_MUOS"*) ok "$label" ;;
        muOS*) ok "$label (tested with muOS $TESTED_MUOS)" ;;
        *) ok "$label (built for, not yet tested)" ;;
    esac
    ok "ports folder $FW_ROOT/ports"
    if [ -z "$FW_CONTROL" ]; then
        warn "PortMaster not found" "install PortMaster on the handheld (portmaster.games has the steps per firmware)"
    elif [ "$FW_RUNTIME" = yes ]; then
        ok "PortMaster runtime love_11.5"
    else
        warn "PortMaster has no love_11.5 runtime" \
            "on the handheld: PortMaster > Options > Runtime Manager > install love_11.5"
    fi
    free=$(dev "df -k '$FW_ROOT' | tail -n 1" 2>/dev/null | awk '{ print int($4 / 1024) }')
    if [ -n "$free" ] && [ "$free" -ge "$MIN_FREE_MB" ]; then
        ok "$free MB free on the card"
    else
        warn "only ${free:-?} MB free on the card" "free up space on the SD card"
    fi
}

echo "This computer:"
case "$os" in
    Darwin)
        ok "macOS $(sw_vers -productVersion)"
        check_brew
        ;;
    Linux)
        if grep -qi microsoft /proc/version 2>/dev/null; then
            ok "Windows through WSL2 (built for, untested)"
        else
            ok "Linux (tested headless: build and tests)"
        fi
        ;;
    *) bad "unsupported system $os" "use macOS, Linux, or Windows through WSL2" ;;
esac
check_tools luajit luarocks stylua shellcheck jq zip rsync ssh
check_love
check_rocks
check_git

echo "Handheld:"
check_device

if [ "$fails" -eq 0 ]; then
    echo "doctor: this computer is ready"
    exit 0
fi
echo "doctor: $fails problem(s) on this computer; /setup fixes them"
exit 1
