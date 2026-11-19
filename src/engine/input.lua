-- Keyboard and gamepad to the game's actions (bound through core/buttons).
-- On the handheld the same press can arrive both as a gptokeyb key and as a
-- gamepad button; both feed one action state per frame, so it counts once.
-- Taps shorter than one simulation step are latched for one frame.
local Buttons = require("src.core.buttons")

local input = {}

local binding, keyActions, padActions
local latched = {}

local function reverse(map)
    local r = {}
    for action, list in pairs(map) do
        for _, k in ipairs(list) do
            r[k] = r[k] or {}
            table.insert(r[k], action)
        end
    end
    return r
end

function input.init(actions)
    binding = Buttons.bind(actions)
    keyActions, padActions = reverse(binding.keys), reverse(binding.pads)
    latched = {}
end

function input.names()
    return binding.names
end

function input.keypressed(key)
    for _, a in ipairs(keyActions[key] or {}) do
        latched[a] = true
    end
end

function input.gamepadpressed(button)
    for _, a in ipairs(padActions[button] or {}) do
        latched[a] = true
    end
end

local function padDown(buttons)
    if not love.joystick or #buttons == 0 then
        return false
    end
    for _, js in ipairs(love.joystick.getJoysticks()) do
        if js:isGamepad() and js:isGamepadDown(unpack(buttons)) then
            return true
        end
    end
    return false
end

-- Fills out with the current raw action state and clears the latches.
function input.sample(out)
    for _, a in ipairs(binding.names) do
        out[a] = latched[a]
            or love.keyboard.isDown(unpack(binding.keys[a]))
            or padDown(binding.pads[a])
        latched[a] = false
    end
    return out
end

return input
