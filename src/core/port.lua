-- The PortMaster port's files as strings, built from the game's identity
-- (src/game/meta.lua, passed in) and the button mapping. Pure: tools/port.lua
-- writes them to disk.
local Buttons = require("src.core.buttons")

local Port = {}

-- gptokeyb's names for the handheld's buttons.
local GPTK_NAMES = {
    select = "back",
    start = "start",
    a = "a",
    b = "b",
    x = "x",
    y = "y",
    up = "up",
    down = "down",
    left = "left",
    right = "right",
}
local GPTK_ORDER = { "select", "start", "a", "b", "x", "y", "up", "down", "left", "right" }

-- Returns nil when meta has everything the port needs, else a message.
function Port.check(meta)
    local problems = {}
    local function problem(msg)
        problems[#problems + 1] = msg
    end
    if type(meta.id) ~= "string" or not meta.id:match("^[a-z][a-z0-9%-]*$") then
        problem("id: lower-case letters, digits and '-', starting with a letter")
    end
    if type(meta.title) ~= "string" or meta.title == "" or meta.title:find("[/\\\"'@`$]") then
        problem("title: a non-empty string without / \\ \" ' @ ` $ (it names files)")
    end
    if type(meta.desc) ~= "string" or meta.desc == "" then
        problem("desc: a non-empty string")
    end
    if type(meta.genres) ~= "table" or #meta.genres == 0 then
        problem("genres: a non-empty list of strings")
    else
        for _, g in ipairs(meta.genres) do
            if type(g) ~= "string" then
                problem("genres: a non-empty list of strings")
                break
            end
        end
    end
    if #problems > 0 then
        return table.concat(problems, "\n")
    end
end

-- Launcher file names in the Ports menu folder.
function Port.launcherName(meta)
    return meta.title .. ".sh"
end

function Port.benchName(meta)
    return meta.title .. " Bench.sh"
end

-- Fills @ID@ and @TITLE@ in a launcher template.
function Port.launcher(template, meta)
    local out = template
        :gsub("@ID@", (meta.id:gsub("%%", "%%%%")))
        :gsub("@TITLE@", (meta.title:gsub("%%", "%%%%")))
    return out
end

-- The gptokeyb mapping: the first key of every button in Buttons.KEYS.
function Port.gptk()
    local lines = {}
    for _, button in ipairs(GPTK_ORDER) do
        lines[#lines + 1] = ("%s = %s"):format(GPTK_NAMES[button], Buttons.KEYS[button][1])
    end
    return table.concat(lines, "\n") .. "\n"
end

local function jsonString(s)
    return '"'
        .. s:gsub('[%c"\\]', function(c)
            if c == '"' or c == "\\" then
                return "\\" .. c
            end
            return ("\\u%04x"):format(c:byte())
        end)
        .. '"'
end

local function jsonList(list)
    local parts = {}
    for i, v in ipairs(list) do
        parts[i] = jsonString(v)
    end
    return "[" .. table.concat(parts, ", ") .. "]"
end

-- The top-level entries of the install zip, in PortMaster's layout: the
-- launcher and the game folder (port.json, gameinfo.xml, cover.png,
-- screenshot.png, the gptk file and game.love inside). PortMaster refuses
-- a zip without a top-level script or folder and warns about scripts inside
-- the folder; the bench launcher stays out (deploy adds it).
function Port.zipItems(meta)
    return { Port.launcherName(meta), meta.id .. "/" }
end

-- PortMaster's port.json (version 4).
function Port.json(meta, porter)
    local lines = {
        "{",
        '    "version": 4,',
        ('    "name": %s,'):format(jsonString(meta.id .. ".zip")),
        ('    "items": %s,'):format(jsonList(Port.zipItems(meta))),
        ('    "items_opt": %s,'):format(jsonList({ Port.benchName(meta) })),
        '    "attr": {',
        ('        "title": %s,'):format(jsonString(meta.title)),
        ('        "porter": %s,'):format(jsonList({ porter })),
        ('        "desc": %s,'):format(jsonString(meta.desc)),
        '        "inst": "Ready to run.",',
        ('        "genres": %s,'):format(jsonList(meta.genres)),
        '        "image": {},',
        '        "rtr": true,',
        '        "exp": false,',
        -- Empty: love_11.5 ships inside PortMaster (runtimes/love_11.5/);
        -- listed here, PortMaster would look for a downloadable squashfs.
        '        "runtime": [],',
        '        "store": [],',
        '        "availability": "full",',
        '        "reqs": [],',
        '        "arch": ["aarch64"]',
        "    }",
        "}",
    }
    return table.concat(lines, "\n") .. "\n"
end

local XML_ENTITIES =
    { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }

local function xml(s)
    return (s:gsub("[&<>\"']", XML_ENTITIES))
end

-- gameinfo.xml: PortMaster merges it into EmulationStation's gamelist.xml
-- (on muOS into the catalogue: box, preview, text) when it installs the zip.
-- Paths are relative to the ports folder.
function Port.gameinfo(meta, porter)
    local lines = {
        '<?xml version="1.0"?>',
        "<gameList>",
        "    <game>",
        ("        <path>./%s</path>"):format(xml(Port.launcherName(meta))),
        ("        <name>%s</name>"):format(xml(meta.title)),
        ("        <desc>%s</desc>"):format(xml(meta.desc)),
        ("        <developer>%s</developer>"):format(xml(porter)),
        ("        <genre>%s</genre>"):format(xml(meta.genres[1])),
        ("        <image>./%s/cover.png</image>"):format(xml(meta.id)),
        "    </game>",
        "</gameList>",
    }
    return table.concat(lines, "\n") .. "\n"
end

-- Shell variables for tools/device.sh (values single-quoted).
function Port.env(meta)
    return ("PORT_ID='%s'\nPORT_TITLE='%s'\n"):format(meta.id, meta.title)
end

return Port
