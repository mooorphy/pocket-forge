-- The handheld's buttons and how they reach LÖVE: as keys from gptokeyb
-- (PortMaster's key mapper) and as SDL gamepad buttons. Games bind actions
-- to buttons only; keys follow from here, so desktop and device behave the
-- same.
local Buttons = {}

Buttons.LIST = { "up", "down", "left", "right", "a", "b", "x", "y", "start", "select" }

-- The first key per button is the port's gptokeyb mapping; the rest are
-- desktop conveniences.
Buttons.KEYS = {
    up = { "up", "w" },
    down = { "down", "s" },
    left = { "left", "a" },
    right = { "right", "d" },
    a = { "x", "space" },
    b = { "z", "backspace", "lshift" },
    x = { "v" },
    y = { "c" },
    start = { "return", "escape" },
    select = { "rshift" },
}

-- SDL gamepad button names.
Buttons.PAD = {
    up = "dpup",
    down = "dpdown",
    left = "dpleft",
    right = "dpright",
    a = "a",
    b = "b",
    x = "x",
    y = "y",
    start = "start",
    select = "back",
}

-- actions: the game's ordered list of { name, button, ... }. Returns
-- { names = ordered action names, keys = name -> keys, pads = name -> pad
-- buttons }. Errors on unknown buttons.
function Buttons.bind(actions)
    local names, keys, pads = {}, {}, {}
    for i, entry in ipairs(actions) do
        local name = entry[1]
        names[i] = name
        keys[name], pads[name] = {}, {}
        for j = 2, #entry do
            local button = entry[j]
            if not Buttons.KEYS[button] then
                error(("action %q: unknown button %q"):format(tostring(name), tostring(button)))
            end
            for _, key in ipairs(Buttons.KEYS[button]) do
                table.insert(keys[name], key)
            end
            table.insert(pads[name], Buttons.PAD[button])
        end
    end
    return { names = names, keys = keys, pads = pads }
end

return Buttons
