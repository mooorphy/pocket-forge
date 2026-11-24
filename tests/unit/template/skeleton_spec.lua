-- The skeleton /new-game installs (.claude/skills/new-game/skeleton/) must
-- start green: it implements the contract, its port identity is valid, its
-- sims pass, its scenes and bench case run, its own unit tests pass. It
-- stands in for src.game here the way GAME=<name> works in play mode.
local GameAlias = require("src.engine.game_alias")
local Contract = require("src.core.contract")
local Port = require("src.core.port")
local Runner = require("src.core.runner")
local dsl = require("src.core.sim_dsl")

local ROOT = ".claude/skills/new-game/skeleton"

local function exists(path)
    local f = io.open(path)
    if f then
        f:close()
    end
    return f ~= nil
end

local function files(dir)
    local list, out = assert(io.popen(("ls %s/*.lua 2>/dev/null"):format(dir))), {}
    for path in list:lines() do
        out[#out + 1] = path
    end
    list:close()
    table.sort(out)
    return out
end

local function forgetGame()
    for name in pairs(package.loaded) do
        if name == "src.game" or name:sub(1, 9) == "src.game." then
            package.loaded[name] = nil
        end
    end
end

-- Installed while the file loads: the skeleton's own specs require its
-- modules at load time.
forgetGame()
local searcher = GameAlias.install(ROOT .. "/src/game", { exists = exists, load = loadfile })
local Game = require("src.game")

describe("game skeleton", function()
    teardown(function()
        GameAlias.uninstall(searcher)
        forgetGame()
    end)

    it("implements the contract", function()
        local ok, problems = Contract.check(Game)
        assert.is_true(ok, problems)
    end)

    it("has a valid port identity", function()
        assert.is_nil(Port.check(require("src.game.meta")))
    end)

    it("passes its sims", function()
        local sims = files(ROOT .. "/tests/sim")
        assert.is_true(#sims > 0)
        for _, path in ipairs(sims) do
            local spec = assert(loadfile(path))()
            local snap, ok, msg = Runner.run(Game, spec)
            if ok and spec.expect then
                ok, msg = spec.expect(snap)
            end
            assert.is_true(ok, path .. ": " .. tostring(msg))
        end
    end)

    it("runs every scene and bench case headless", function()
        for _, scene in ipairs(Game.scenes) do
            local spec = dsl.scenario({
                seed = scene.seed,
                opts = scene.opts,
                frames = scene.frames or 30,
                input = scene.input or function() end,
            })
            local _, ok, msg = Runner.run(Game, spec)
            assert.is_true(ok, scene.name .. ": " .. tostring(msg))
        end
        for _, case in ipairs(Game.bench) do
            local inst = Game.new(case.seed or 1, case.opts or {})
            local input = require("src.core.input_state").new({})
            for frame = 0, 59 do
                if case.drive then
                    case.drive(inst, frame)
                end
                inst:step(input)
            end
            assert.equal("running", inst:snapshot().status)
        end
    end)

    describe("own unit tests", function()
        for _, path in ipairs(files(ROOT .. "/tests/unit/game")) do
            setfenv(assert(loadfile(path)), getfenv(1))()
        end
    end)
end)
