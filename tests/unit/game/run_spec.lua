local Run = require("src.game.run")

local IDS = { "a", "b", "c" }

describe("run", function()
    it("finds a level's place in the run", function()
        assert.are.equal(2, Run.indexOf(IDS, "b"))
        assert.is_nil(Run.indexOf(IDS, "test"))
    end)

    it("turns seconds of 1/60 steps into whole frames", function()
        local t = 0
        for _ = 1, 600 do
            t = t + 1 / 60
        end
        assert.are.equal(600, Run.frames(t, 60))
    end)

    it("adds the finished levels and the one being played", function()
        local run = Run.new(IDS, 1, true)
        assert.are.same({ 100, 3, 10 }, { run:totals({ frames = 100, motes = 3, total = 10 }) })
        run:finish(120, 4, 10)
        assert.are.same({ 120, 4, 10 }, { run:totals({ frames = 999, motes = 9, total = 9 }) })
        assert.are.equal("b", run:nextId())
        assert.are.equal("b", run:advance())
        assert.are.same({ 120, 4, 10 }, { run:totals() })
        assert.are.same({ 170, 9, 30 }, { run:totals({ frames = 50, motes = 5, total = 20 }) })
    end)

    it("is complete once the last level is finished", function()
        local run = Run.new(IDS, 3, false)
        assert.is_false(run:complete())
        run:finish(10, 1, 2)
        assert.is_true(run:complete())
        assert.is_nil(run:nextId())
    end)

    it("keeps nothing for a level outside the run", function()
        local run = Run.new(IDS, nil, false)
        run:finish(10, 1, 2)
        assert.is_nil(run:nextId())
        assert.are.same({ 5, 1, 2 }, { run:totals({ frames = 5, motes = 1, total = 2 }) })
    end)
end)
