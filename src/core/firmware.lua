-- Which firmware a handheld runs and where a port goes there. Pure:
-- tools/firmware.lua runs Firmware.PROBE on the handheld over SSH (or lists
-- a mounted card) and passes the output in; tools/device.sh and
-- tools/doctor.sh read the result.
--
-- Every firmware keeps the game folder in <root>/ports/<id>/ and
-- PortMaster's autoinstall in <root>/ports/autoinstall/. The layout says
-- where the launchers go:
--   muos  <root>/ROMS/Ports/, plus the catalogue art in <root>/MUOS/info/...
--   es    <root>/ports/ next to the game folder (EmulationStation firmwares)
local Firmware = {}

-- The markers follow PortMaster's device_info.txt, in its order.
Firmware.LIST = {
    { key = "arkos", name = "ArkOS", layout = "es", root = "/roms" },
    { key = "muos", name = "muOS", layout = "muos", root = "/mnt/mmc" },
    { key = "knulli", name = "Knulli", layout = "es", root = "/userdata/roms" },
    { key = "rocknix", name = "ROCKNIX", layout = "es", root = "/storage/roms" },
}

-- POSIX sh for the handheld. Prints key=value lines: marker=<key> for every
-- firmware marker found, roms2=yes for ArkOS's second card, and from the
-- first PortMaster control folder: control, runtime=yes when love_11.5 is
-- installed, and PortMaster's own cfw, version and device names.
Firmware.PROBE = [[
[ -f /usr/share/plymouth/themes/text.plymouth ] &&
    grep -qai arkos /usr/share/plymouth/themes/text.plymouth && echo marker=arkos
[ -d /opt/muos ] && echo marker=muos
command -v knulli-version >/dev/null 2>&1 && echo marker=knulli
grep -qa ROCKNIX /etc/os-release 2>/dev/null && echo marker=rocknix
[ -d /roms2/ports ] && echo roms2=yes
for c in /opt/system/Tools/PortMaster /opt/tools/PortMaster /mnt/mmc/MUOS/PortMaster \
    "${XDG_DATA_HOME:-$HOME/.local/share}/PortMaster" /storage/roms/ports/PortMaster \
    /userdata/roms/ports/PortMaster /roms/ports/PortMaster; do
    [ -f "$c/device_info.txt" ] || continue
    echo "control=$c"
    [ -e "$c/runtimes/love_11.5" ] && echo runtime=yes
    command -v bash >/dev/null 2>&1 && bash -c 'controlfolder="$1"; cd /tmp
        . "$1/device_info.txt" >/dev/null 2>&1
        echo "cfw=$CFW_NAME"; echo "version=$CFW_VERSION"; echo "device=$DEVICE_NAME"' _ "$c"
    break
done
true
]]

local function parse(text)
    local facts = { marker = {} }
    for line in (text or ""):gmatch("[^\n]+") do
        local k, v = line:match("^(%w+)=(.*)$")
        if k == "marker" then
            facts.marker[v] = true
        elseif k then
            facts[k] = v
        end
    end
    return facts
end

local function byKey(key)
    for _, fw in ipairs(Firmware.LIST) do
        if fw.key == key then
            return fw
        end
    end
end

-- The PROBE's output to a table: key, name, version, device, layout, root,
-- control, runtime (boolean). opts.root replaces the firmware's root (the
-- muOS card in the second slot, a non-standard setup). nil and a message
-- when no supported firmware is found.
function Firmware.detect(text, opts)
    opts = opts or {}
    local facts = parse(text)
    local fw
    for _, f in ipairs(Firmware.LIST) do
        if facts.marker[f.key] then
            fw = f
            break
        end
    end
    if not fw and facts.cfw then
        fw = byKey(facts.cfw:lower())
    end
    if not fw then
        local seen = facts.cfw and facts.cfw ~= "" and facts.cfw ~= "Unknown" and facts.cfw
            or "nothing known"
        local names = {}
        for i, f in ipairs(Firmware.LIST) do
            names[i] = f.name
        end
        return nil, ("found %s; pocket-forge supports %s"):format(seen, table.concat(names, ", "))
    end
    local root = fw.root
    if fw.key == "arkos" and facts.roms2 == "yes" then
        root = "/roms2"
    end
    local version = facts.version
    if version == "" or version == "Unknown" then
        version = nil
    end
    return {
        key = fw.key,
        name = fw.name,
        version = version,
        device = facts.device ~= "" and facts.device or nil,
        layout = fw.layout,
        root = opts.root or root,
        control = facts.control,
        runtime = facts.runtime == "yes",
    }
end

-- Folders tools/device.sh looks for on a mounted card, relative to it.
Firmware.CARD_PATHS = { "MUOS", "ROMS", "roms/ports", "ports" }

-- The card's folders (one relative path per line, those of CARD_PATHS that
-- exist) to { name, layout, root } with root relative to the card. A muOS
-- card also has ports/, so MUOS/ decides first; roms/ports is Knulli's
-- share partition (or ROCKNIX's second card), ports/ at the top ArkOS's
-- EASYROMS partition.
function Firmware.card(text)
    local has = {}
    for line in (text or ""):gmatch("[^\n]+") do
        has[line] = true
    end
    if has.MUOS and has.ROMS then
        return { name = "muOS card", layout = "muos", root = "" }
    elseif has["roms/ports"] then
        return { name = "card with roms/ports", layout = "es", root = "roms" }
    elseif has.ports then
        return { name = "card with ports", layout = "es", root = "" }
    end
    return nil,
        "no MUOS/ and ROMS/, roms/ports/ or ports/ folder on the card. Is it the games partition, and has "
            .. "the handheld booted from it once? (ROCKNIX's own partition is ext4, which macOS cannot "
            .. "write: use TARGET=ssh.)"
end

-- Where the launchers go, relative to the root.
function Firmware.scriptsDir(layout)
    return layout == "muos" and "ROMS/Ports" or "ports"
end

local function quote(s)
    return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

-- A detect or card result as shell assignments for tools/device.sh.
function Firmware.shell(fw)
    local lines = {}
    local function set(name, value)
        lines[#lines + 1] = ("%s=%s"):format(name, quote(value or ""))
    end
    set("FW_NAME", fw.name)
    set("FW_VERSION", fw.version)
    set("FW_DEVICE", fw.device)
    set("FW_LAYOUT", fw.layout)
    set("FW_ROOT", fw.root)
    set("FW_SCRIPTS", Firmware.scriptsDir(fw.layout))
    set("FW_CONTROL", fw.control)
    set("FW_RUNTIME", fw.runtime and "yes" or "")
    return table.concat(lines, "\n") .. "\n"
end

return Firmware
