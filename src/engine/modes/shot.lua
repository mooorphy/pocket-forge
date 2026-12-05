-- Renders scenes and saves PNGs at internal resolution and at 3x:
--   all                      every entry of Game.scenes
--   <name>                   one entry of Game.scenes
--   replay:<file>:<frame>    tests/replays/<file>.lua played up to <frame>
--   catalogue                the Ports menu box and preview (Game.catalogue)
--                            into <out>/box/ and <out>/preview/
--   presets                  a sheet per palette preset (presets/palettes/)
--   palette                  the same sheet for the game's own palette
-- --screen <w>x<h>|all saves each shot as that handheld's screen shows it
-- (<name>@<w>x<h>.png, black borders included) instead of 1x and 3x.
-- A scene runs `frames` fixed steps (--frames overrides) with its optional
-- input timeline, then draws once.
local config = require("src.config")
local InputState = require("src.core.input_state")
local dsl = require("src.core.sim_dsl")
local Game = require("src.game")
local meta = require("src.game.meta")
local app = require("src.engine.app")
local input = require("src.engine.input")
local replay = require("src.engine.modes.replay")
local screen = require("src.engine.render.screen")
local presetsSheet = require("src.engine.presets_sheet")

local shot = {}

local DEFAULT_FRAMES = 30
local cover -- the catalogue cover's canvas

local screens -- with --screen: { { w, h }, ... } to compose each shot on

-- Saves the internal canvas at 1x and 3x, or with --screen as each screen
-- shows it (<name>@<w>x<h>.png, borders included).
local function save(path)
    love.graphics.setCanvas()
    if screens then
        for _, s in ipairs(screens) do
            local file = path:gsub("%.png$", ("@%dx%d.png"):format(s[1], s[2]))
            screen.savePng(screen.compose(s[1], s[2]), file)
        end
        return
    end
    screen.savePng(screen.canvas, path)
    screen.savePng(screen.canvas, (path:gsub("%.png$", "@3x.png")), 3)
end

-- "all" (config.screens) or "<w>x<h>" -> list of { w, h }; nil if malformed.
local function parseScreens(arg)
    local names = arg == "all" and config.screens or { arg }
    local list = {}
    for i, name in ipairs(names) do
        local w, h = tostring(name):match("^(%d+)x(%d+)$")
        if not w then
            return nil
        end
        list[i] = { tonumber(w), tonumber(h) }
    end
    return list
end

local function draw(inst, path)
    screen.begin()
    inst:draw()
    save(path)
end

-- Runs a scene's steps and draws it into screen.canvas.
local function drawScene(scene, frames)
    local inst = Game.new(scene.seed or 1, scene.opts or {})
    local state, raw = InputState.new(input.names()), {}
    local inputAt = dsl.timeline(scene.input)
    for frame = 0, (frames or scene.frames or DEFAULT_FRAMES) - 1 do
        state:update(inputAt(frame, raw))
        inst:step(state)
    end
    screen.begin()
    inst:draw()
    love.graphics.setCanvas()
end

local function renderScene(scene, frames, path)
    drawScene(scene, frames)
    save(path)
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

-- Without Game.catalogue the cover is the first scene, centred.
local function defaultCover()
    local c = config.catalogue
    drawScene(Game.scenes[1])
    love.graphics.setCanvas(cover)
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.draw(
        screen.canvas,
        math.floor((c.coverW - config.VW) / 2),
        math.floor((c.coverH - config.VH) / 2)
    )
end

-- The Ports menu art: Game.catalogue.box draws the cover, the preview is
-- a scene at 3x; into <out>/box/<title>.png and <out>/preview/<title>.png.
local function renderCatalogue(out)
    local c = config.catalogue
    local cat = Game.catalogue or { box = defaultCover, preview = Game.scenes[1].name }
    local file = meta.title .. ".png"
    drawScene(findScene(cat.preview))
    screen.savePng(screen.canvas, ("%s/preview/%s"):format(out, file), 3)
    cover = cover or love.graphics.newCanvas(c.coverW, c.coverH)
    love.graphics.setCanvas(cover)
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1)
    cat.box()
    love.graphics.setCanvas()
    screen.savePng(cover, ("%s/box/%s"):format(out, file), c.scale)
    print(("catalogue %s/{box,preview}/%s"):format(out, file))
end

function shot.load(opts)
    if opts.screen then
        screens = parseScreens(opts.screen)
        if not screens then
            print(("bad --screen %q, expected <w>x<h> or all"):format(opts.screen))
            return app.finish(2)
        end
    end
    screen.init()
    if Game.load then
        Game.load()
    end
    input.init(Game.actions)
    if opts.target == "catalogue" then
        renderCatalogue(opts.out or "out/catalogue")
        return app.finish(0)
    end
    if opts.target == "presets" then
        local out = opts.out or "out/shots"
        local n = presetsSheet.render(out, screen.begin, function(path)
            save(path)
            print("shot " .. path)
        end)
        return app.finish(n > 0 and 0 or 1)
    end
    if opts.target == "palette" then
        local path = (opts.out or "out/shots") .. "/palette.png"
        local ok, msg =
            presetsSheet.renderGame(path, require("src.game.palette"), screen.begin, save)
        print(ok and ("shot " .. path) or ("FAIL " .. msg))
        return app.finish(ok and 0 or 1)
    end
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
