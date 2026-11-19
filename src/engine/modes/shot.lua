-- Renders scenes and saves PNGs at internal resolution and at 3x:
--   all                      every entry of Game.scenes
--   <name>                   one entry of Game.scenes
--   replay:<file>:<frame>    tests/replays/<file>.lua played up to <frame>
-- A scene runs `frames` fixed steps (--frames overrides) with its optional
-- input timeline, then draws once.
local config = require("src.config")
local InputState = require("src.core.input_state")
local dsl = require("src.core.sim_dsl")
local Game = require("src.game")
local app = require("src.engine.app")
local input = require("src.engine.input")
local replay = require("src.engine.modes.replay")
local screen = require("src.engine.render.screen")

local shot = {}

local DEFAULT_FRAMES = 30

local function save(path)
    love.graphics.setCanvas()
    screen.savePng(screen.canvas, path)
    screen.savePng(screen.canvas, (path:gsub("%.png$", "@3x.png")), 3)
end

local function draw(inst, path)
    screen.begin()
    inst:draw()
    save(path)
end

local function renderScene(scene, frames, path)
    local inst = Game.new(scene.seed or 1, scene.opts or {})
    local state, raw = InputState.new(input.names()), {}
    local inputAt = dsl.timeline(scene.input)
    for frame = 0, (frames or scene.frames or DEFAULT_FRAMES) - 1 do
        state:update(inputAt(frame, raw))
        inst:step(state)
    end
    draw(inst, path)
    return true
end

local function renderReplay(name, frame, path)
    local file = ("%s/%s.lua"):format(config.paths.replays, name)
    if not love.filesystem.getInfo(file) then
        return false, "no replay " .. file
    end
    local _, _, _, inst = replay.run(love.filesystem.load(file)(), frame)
    draw(inst, path)
    return true
end

local function findScene(name)
    for _, scene in ipairs(Game.scenes) do
        if scene.name == name then
            return scene
        end
    end
end

local function render(name, frames, path)
    local rname, rframe = name:match("^replay:([%w_%-]+):(%d+)$")
    if rname then
        return renderReplay(rname, tonumber(rframe), path)
    end
    local scene = findScene(name)
    if not scene then
        local names = {}
        for i, s in ipairs(Game.scenes) do
            names[i] = s.name
        end
        return false, ("unknown scene %q, scenes: %s"):format(name, table.concat(names, ", "))
    end
    return renderScene(scene, frames, path)
end

function shot.load(opts)
    screen.init()
    if Game.load then
        Game.load()
    end
    input.init(Game.actions)
    local names = {}
    if opts.target == "all" then
        for i, s in ipairs(Game.scenes) do
            names[i] = s.name
        end
    else
        names[1] = opts.target
    end
    local out = opts.out or "out/shots"
    local failed = 0
    for _, name in ipairs(names) do
        local path = out:match("%.png$") and out or ("%s/%s.png"):format(out, (name:gsub(":", "_")))
        local ok, msg = render(name, opts.frames, path)
        if ok then
            print("shot " .. path)
        else
            failed = failed + 1
            print("FAIL " .. msg)
        end
    end
    app.finish(failed == 0 and 0 or 1)
end

return shot
