-- Prints the game's title and controls as JSON for the browser handheld
-- (`make web`, tools/web.sh): per button its keys (src/core/buttons.lua)
-- and the game's actions on it (Game.actions). Run from the repo root.
package.path = "./?.lua;./?/init.lua;" .. package.path

local Buttons = require("src.core.buttons")
local Game = require("src.game")
local meta = require("src.game.meta")

local function str(s)
    return '"'
        .. tostring(s):gsub('[%c"\\]', function(c)
            return ("\\u%04x"):format(c:byte())
        end)
        .. '"'
end

local function list(items)
    local out = {}
    for i, v in ipairs(items) do
        out[i] = str(v)
    end
    return "[" .. table.concat(out, ",") .. "]"
end

local actions = {}
for _, entry in ipairs(Game.actions) do
    for j = 2, #entry do
        local button = entry[j]
        actions[button] = actions[button] or {}
        table.insert(actions[button], entry[1])
    end
end

local buttons = {}
for _, button in ipairs(Buttons.LIST) do
    buttons[#buttons + 1] = ("%s:{%s:%s,%s:%s}"):format(
        str(button),
        str("keys"),
        list(Buttons.KEYS[button]),
        str("actions"),
        list(actions[button] or {})
    )
end

io.write(
    ("{%s:%s,%s:{%s}}\n"):format(
        str("title"),
        str(meta.title),
        str("buttons"),
        table.concat(buttons, ",")
    )
)
