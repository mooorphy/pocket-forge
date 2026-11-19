-- Headless: re-runs recorded replays in tests/replays/ and checks that the
-- final snapshot matches the recorded one. Exits 0 when all pass (or there
-- are none yet), 1 otherwise.
local config = require("src.config")
local Buttons = require("src.core.buttons")
local Replay = require("src.core.replay")
local Runner = require("src.core.runner")
local Game = require("src.game")
local app = require("src.engine.app")

local replay = {}

local function replayFiles(target)
    if target ~= "all" then
        return { target }
    end
    local files = {}
    for _, file in ipairs(love.filesystem.getDirectoryItems(config.paths.replays)) do
        if file:match("%.lua$") then
            files[#files + 1] = config.paths.replays .. "/" .. file
        end
    end
    table.sort(files)
    return files
end

-- Runs a replay table (up to `frames` if given); returns Runner.run's
-- snapshot, ok, message, instance.
function replay.run(rep, frames)
    local names = Buttons.bind(Game.actions).names
    local masks = Replay.decode(rep.input)
    return Runner.run(Game, {
        seed = rep.seed,
        opts = rep.opts,
        frames = math.min(frames or #masks, #masks),
        inputAt = function(frame, out)
            return Replay.unmask(masks[frame + 1], out, names)
        end,
    })
end

local function runOne(path)
    local rep = love.filesystem.load(path)()
    return Replay.match(replay.run(rep), rep.expect)
end

function replay.load(opts)
    local files = replayFiles(opts.target)
    local failed = 0
    for _, path in ipairs(files) do
        local loaded, ok, msg = pcall(runOne, path)
        if loaded and ok then
            print("PASS " .. path)
        else
            failed = failed + 1
            print(("FAIL %s: %s"):format(path, loaded and msg or ("error: " .. tostring(ok))))
        end
    end
    print(("replays: %d run, %d failed"):format(#files, failed))
    app.finish(failed == 0 and 0 or 1)
end

return replay
