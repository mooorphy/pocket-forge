local Runner = require("src.core.runner")
local Contract = require("src.core.contract")
local dsl = require("src.core.sim_dsl")

-- Minimal game: counts presses of `inc`, ends while `stop` is held.
local function fakeGame()
    local Game = {
        actions = { { "inc", "a" }, { "stop", "start" } },
        scenes = { { name = "only" } },
        bench = { { name = "only", frames = 1 } },
    }
    local Instance = {}
    Instance.__index = Instance
    function Game.new(seed, opts)
        return setmetatable(
            { seed = seed, n = opts.n or 0, frame = 0, status = "running" },
            Instance
        )
    end
    function Instance:step(input)
        self.frame = self.frame + 1
        if input:pressed("inc") then
            self.n = self.n + 1
        end
        if input:down("stop") then
            self.status = "stopped"
        end
    end
    function Instance:snapshot()
        return { frame = self.frame, status = self.status, n = self.n, seed = self.seed }
    end
    function Instance.draw() end
    return Game
end

describe("sim dsl", function()
    it("holds and presses inclusive frame ranges and clears the rest", function()
        local inputAt = dsl.timeline(function(t)
            t.hold("inc", 2, 3)
            t.press("stop", 5)
        end)
        local out = { leftover = true }
        assert.is_falsy(inputAt(1, out).inc)
        assert.is_false(out.leftover)
        assert.is_true(inputAt(2, out).inc)
        assert.is_true(inputAt(3, out).inc)
        assert.is_false(inputAt(4, out).inc)
        assert.is_true(inputAt(5, out).stop)
    end)
end)

describe("runner", function()
    it("passes seed and opts and steps until the status leaves running", function()
        local spec = dsl.scenario({
            seed = 9,
            opts = { n = 10 },
            frames = 100,
            input = function(t)
                t.press("inc", 0)
                t.press("inc", 2)
                t.press("stop", 4)
            end,
        })
        local snap, ok, _, inst = Runner.run(fakeGame(), spec)
        assert.is_true(ok)
        assert.are.same({ frame = 5, status = "stopped", n = 12, seed = 9 }, snap)
        assert.are.equal(12, inst.n)
    end)

    it("stops at the frame limit", function()
        local snap = Runner.run(fakeGame(), dsl.scenario({ frames = 7 }))
        assert.are.equal(7, snap.frame)
        assert.are.equal("running", snap.status)
    end)

    it("reports a failing check with its frame", function()
        local spec = dsl.scenario({
            frames = 10,
            check = function(s)
                if s.frame == 3 then
                    return false, "boom"
                end
            end,
        })
        local _, ok, msg = Runner.run(fakeGame(), spec)
        assert.is_false(ok)
        assert.are.equal("frame 2: boom", msg)
    end)

    it("rejects actions the game does not declare", function()
        local spec = dsl.scenario({
            frames = 3,
            input = function(t)
                t.press("jump", 1)
            end,
        })
        assert.has_error(function()
            Runner.run(fakeGame(), spec)
        end, 'frame 1: unknown action "jump"')
    end)
end)

describe("bot", function()
    it("reacts to the snapshot before each step, on top of the timeline", function()
        local seen = {}
        local spec = dsl.scenario({
            frames = 20,
            input = function(t)
                t.press("inc", 0)
            end,
            -- presses inc on odd frames below 4, then stops
            bot = function(snap, frame, t)
                seen[#seen + 1] = snap.frame == frame
                if snap.n < 4 and frame % 2 == 1 then
                    t.down("inc")
                end
                if snap.n >= 4 then
                    t.down("stop")
                end
            end,
        })
        local snap, ok = Runner.run(fakeGame(), spec)
        assert.is_true(ok)
        assert.are.equal("stopped", snap.status)
        assert.are.equal(4, snap.n)
        for _, matched in ipairs(seen) do
            assert.is_true(matched)
        end
    end)
end)

describe("contract", function()
    it("accepts an optional interrupt and rejects a non-function one", function()
        local game = fakeGame()
        local inst = game.new(1, {})
        inst.interrupt = function() end
        assert.is_true(Contract.checkInstance(inst))
        inst.interrupt = true
        local ok, msg = Contract.checkInstance(inst)
        assert.is_false(ok)
        assert.matches("instance:interrupt: must be a function when set", msg, 1, true)
    end)

    it("checks the optional catalogue's cover and preview scene", function()
        local game = fakeGame()
        game.catalogue = { box = function() end, preview = game.scenes[1].name }
        assert.is_true(Contract.check(game))
        game.catalogue = { box = "cover.png", preview = "missing" }
        local ok, msg = Contract.check(game)
        assert.is_false(ok)
        assert.matches("Game.catalogue.box: a function drawing the", msg, 1, true)
        assert.matches("Game.catalogue.preview: needs a Game.scenes name", msg, 1, true)
    end)

    it("accepts a complete game and instance", function()
        local game = fakeGame()
        assert.is_true(Contract.check(game))
        assert.is_true(Contract.checkInstance(game.new(1, {})))
    end)

    it("lists every problem", function()
        local game = fakeGame()
        game.actions = { { "inc", "a" }, { "inc", "b" }, { "jump", "l1" }, { "noButton" } }
        game.new = nil
        game.scenes = { { name = "bad name" } }
        game.bench = { { name = "b" } }
        local ok, msg = Contract.check(game)
        assert.is_false(ok)
        assert.matches('"inc" listed twice', msg, 1, true)
        assert.matches('unknown button "l1"', msg, 1, true)
        assert.matches('"noButton": needs at least one button', msg, 1, true)
        assert.matches("Game.new(seed, opts): missing", msg, 1, true)
        assert.matches("Game.scenes[1]: name must match", msg, 1, true)
        assert.matches("Game.bench[1]: frames missing", msg, 1, true)
    end)

    it("checks the instance's snapshot fields", function()
        local inst = {
            step = function() end,
            draw = function() end,
            snapshot = function()
                return { frame = "x" }
            end,
        }
        local ok, msg = Contract.checkInstance(inst)
        assert.is_false(ok)
        assert.matches("snapshot.frame: must be a number", msg, 1, true)
        assert.matches("snapshot.status: must be a string", msg, 1, true)
    end)
end)
