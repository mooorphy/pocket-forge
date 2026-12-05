-- GAME=<name> (make run, make shot): examples/<name>/game stands in for
-- src/game in this process.
local example = os.getenv("POCKET_FORGE_GAME")
if example and example ~= "" then
    local GameAlias = require("src.engine.game_alias")
    local dir = assert(GameAlias.exampleDir(example))
    if not love.filesystem.getInfo(dir .. "/init.lua") then
        error(("GAME=%s: no %s/init.lua"):format(example, dir))
    end
    GameAlias.install(dir, {
        exists = function(path)
            return love.filesystem.getInfo(path, "file") ~= nil
        end,
        load = love.filesystem.load,
    })
end

local meta = require("src.game.meta")

local function hasFlag(flag, value)
    local args = arg or {}
    for i, a in ipairs(args) do
        if a == flag and (value == nil or args[i + 1] == value) then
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

    -- On a handheld (the PortMaster launcher sets POCKET_FORGE_DEVICE) the
    -- window takes the whole screen at its own resolution; the canvas is
    -- scaled by whole numbers with black borders (src/engine/render/screen.lua).
    if os.getenv("POCKET_FORGE_DEVICE") == "1" then
        t.window.fullscreen = true
        t.window.fullscreentype = "desktop"
        t.window.width = 0
        t.window.height = 0
    end

    -- Headless modes: no window, no graphics, no audio.
    if hasFlag("--sim") or hasFlag("--replay") or hasFlag("--bench", "list") then
        t.window = false
        t.modules.window = false
        t.modules.graphics = false
        t.modules.audio = false
        t.modules.sound = false
        t.modules.joystick = false
    end
end
