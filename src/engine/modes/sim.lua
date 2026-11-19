-- Headless: runs sim scenarios from tests/sim/ and exits 0 (all pass) or 1.
-- A scenario file returns sim_dsl.scenario{ seed, opts, frames, input,
-- check, expect }.
local config = require("src.config")
local Runner = require("src.core.runner")
local Game = require("src.game")
local app = require("src.engine.app")

local sim = {}

local function scenarioNames(target)
    if target ~= "all" then
        return { target }
    end
    local names = {}
    for _, file in ipairs(love.filesystem.getDirectoryItems(config.paths.sims)) do
        local name = file:match("^(.+)%.lua$")
        if name then
            names[#names + 1] = name
        end
    end
    table.sort(names)
    return names
end

local function runOne(name)
    local spec = love.filesystem.load(("%s/%s.lua"):format(config.paths.sims, name))()
    local snap, ok, msg = Runner.run(Game, spec)
    if ok and spec.expect then
        ok, msg = spec.expect(snap)
    end
    return ok, msg, snap
end

function sim.load(opts)
    local names = scenarioNames(opts.target)
    local failed = 0
    for _, name in ipairs(names) do
        local loaded, ok, msg, snap = pcall(runOne, name)
        if not loaded then
            failed = failed + 1
            print(("FAIL %s: error: %s"):format(name, tostring(ok)))
        elseif ok then
            print(("PASS %s (%d frames, %s)"):format(name, snap.frame, snap.status))
        else
            failed = failed + 1
            print(("FAIL %s: %s"):format(name, msg or "expectation failed"))
        end
    end
    print(("sim: %d scenarios, %d failed"):format(#names, failed))
    app.finish((failed == 0 and #names > 0) and 0 or 1)
end

return sim
