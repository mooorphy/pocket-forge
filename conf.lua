local meta = require("src.game.meta")

local function hasFlag(flag)
    for _, a in ipairs(arg or {}) do
        if a == flag then
            return true
        end
    end
    return false
end

function love.conf(t)
    t.identity = meta.id
    t.version = "11.5"
    t.console = false

    t.window.title = meta.title
    t.window.width = 640
    t.window.height = 480
    t.window.resizable = true
    t.window.minwidth = 213
    t.window.minheight = 160
    t.window.vsync = hasFlag("--bench") and 0 or 1

    -- Headless modes: no window, no graphics, no audio.
    if hasFlag("--sim") or hasFlag("--replay") then
        t.window = false
        t.modules.window = false
        t.modules.graphics = false
        t.modules.audio = false
        t.modules.sound = false
        t.modules.joystick = false
    end
end
