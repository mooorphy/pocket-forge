-- Normal game: the game instance runs on the fixed 60 Hz timestep and draws
-- into the internal canvas. The seed comes from --seed or the clock.
-- Debug keys (keyboard only, not mapped on the handheld):
--   F1  overlay: frame time, draw calls, frame, status, recording
--   F5  start recording: restarts the game from inst:recordOpts() (or the
--       launch opts); F5 again or the end of the run writes the replay to
--       tests/replays/<id>-<timestamp>.lua
-- Only play mode enables save storage and renders music loops in the
-- background. Losing window focus and the handheld's sleep and wake call
-- inst:interrupt() (a running recording is written first, since a replay
-- cannot reproduce it).
local config = require("src.config")
local Contract = require("src.core.contract")
local InputState = require("src.core.input_state")
local Replay = require("src.core.replay")
local Sleep = require("src.core.sleep")
local Timestep = require("src.core.timestep")
local Game = require("src.game")
local meta = require("src.game.meta")
local device = require("src.engine.device")
local input = require("src.engine.input")
local storage = require("src.engine.storage")
local sfx = require("src.engine.audio.sfx")
local screen = require("src.engine.render.screen")
local font = require("src.engine.render.font")

local play = {}

local inst, state, raw, timestep, seed, launchOpts
local debug, drawCalls, frameMs = false, 0, 0
local recording -- { opts, masks } while recording
local sleep = Sleep.new()
local marker, pressed, nextPoll = false, false, 0

local function newInstance(opts)
    inst = Game.new(seed, opts)
    state = InputState.new(input.names())
end

local function saveRecording()
    local rec = recording
    recording = nil
    if #rec.masks == 0 then
        return
    end
    local rep = {
        version = 1,
        seed = seed,
        opts = rec.opts,
        frames = #rec.masks,
        input = Replay.encode(rec.masks),
        expect = inst:snapshot(),
    }
    local path = ("%s/%s-%s.lua"):format(config.paths.replays, meta.id, os.date("%Y%m%d-%H%M%S"))
    local f, err = io.open(path, "w")
    if not f then
        print("replay not written: " .. tostring(err))
        return
    end
    f:write(Replay.serialize(rep))
    f:close()
    print(("replay %s (%d frames, status %s)"):format(path, rep.frames, rep.expect.status))
end

local function stepFrame()
    input.sample(raw)
    state:update(raw)
    if recording then
        recording.masks[#recording.masks + 1] = Replay.mask(raw, input.names())
    end
    inst:step(state)
    if recording and inst:snapshot().status ~= "running" then
        saveRecording()
    end
end

function play.load(opts)
    device.start()
    screen.init()
    device.startup()
    if Game.load then
        device.timed("Game.load", Game.load)
    end
    input.init(Game.actions)
    storage.enable()
    raw = {}
    seed = opts.seed or os.time()
    launchOpts = opts.gameOpts
    newInstance(launchOpts)
    local ok, problems = Contract.checkInstance(inst)
    if not ok then
        error("game instance does not implement the contract:\n" .. problems)
    end
    timestep = Timestep.new(config.FPS, config.MAX_STEPS)
end

local function interrupt()
    if recording then
        saveRecording()
    end
    if inst.interrupt then
        inst:interrupt()
    end
end

local function markerExists()
    local f = io.open(config.device.sleepMarker, "r")
    if f then
        f:close()
    end
    return f ~= nil
end

-- Returns true while the handheld sleeps (src/core/sleep.lua): the game
-- stays paused, the audio off, and the loop sleeps between frames.
local function dozing()
    local now = os.time()
    if sleep:woke(now) then
        device.log("wake after a suspend")
        interrupt()
    end
    if now >= nextPoll then
        nextPoll = now + config.device.pollSeconds
        marker = markerExists()
    end
    local was = sleep.dozing
    if sleep:tick(marker, pressed) then
        device.log("sleep")
        interrupt()
        sfx.suspend()
    end
    pressed = false
    if was and not sleep.dozing then
        device.log("wake")
        sfx.resume()
    end
    if sleep.dozing then
        love.timer.sleep(config.device.dozeSleep)
    end
    return sleep.dozing
end

function play.update(dt)
    if dozing() then
        return
    end
    local t = love.timer.getTime()
    timestep:advance(dt, stepFrame)
    frameMs = (love.timer.getTime() - t) * 1000
    sfx.update()
    if inst.wantsQuit and inst:wantsQuit() then
        if recording then
            saveRecording()
        end
        if love.system.getOS() == "Web" then
            -- In a browser (make web) there is no Ports list to go back to,
            -- and love.js would leave a black screen: start the game anew.
            newInstance(launchOpts)
        else
            love.event.quit()
        end
    end
end

function play.focus(hasFocus)
    if not hasFocus then
        interrupt()
    end
end

local function drawOverlay()
    local snap = inst:snapshot()
    local lines = {
        ("fps %d  draws %d"):format(love.timer.getFPS(), drawCalls),
        ("step %.2f ms"):format(frameMs),
        ("frame %d  %s"):format(snap.frame, snap.status),
        ("seed %d"):format(seed),
    }
    if recording then
        lines[#lines + 1] = ("REC %d"):format(#recording.masks)
    end
    local f = font.get("regular")
    local lg = love.graphics
    lg.setFont(f)
    local h = f:getHeight()
    lg.setColor(0, 0, 0, 0.7)
    lg.rectangle("fill", 1, 1, 90, #lines * h + 2)
    lg.setColor(1, 1, 1)
    for i, line in ipairs(lines) do
        lg.print(line, 2, 2 + (i - 1) * h)
    end
end

function play.draw()
    screen.begin()
    inst:draw()
    if debug then
        drawOverlay()
    end
    screen.finish()
    drawCalls = love.graphics.getStats().drawcalls
    device.firstFrame()
end

function play.keypressed(key)
    pressed = true
    if key == config.debug.overlayKey then
        debug = not debug
    elseif key == config.debug.recordKey then
        if recording then
            saveRecording()
        else
            local opts = inst.recordOpts and inst:recordOpts() or launchOpts
            newInstance(opts)
            recording = { opts = opts, masks = {} }
        end
    else
        input.keypressed(key)
    end
end

function play.gamepadpressed(_, button)
    pressed = true
    input.gamepadpressed(button)
end

return play
