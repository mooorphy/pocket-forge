local Replay = require("src.core.replay")

local NAMES = { "left", "right", "jump" }

describe("replay codec", function()
    it("round-trips masks through run-length encoding", function()
        local masks = { 0, 0, 2, 2, 2, 6, 0 }
        local runs = Replay.encode(masks)
        assert.are.same({ { 2, 0 }, { 3, 2 }, { 1, 6 }, { 1, 0 } }, runs)
        assert.are.same(masks, Replay.decode(runs))
    end)

    it("maps actions to bits in the game's order and back", function()
        local m = Replay.mask({ right = true, jump = true }, NAMES)
        assert.are.equal(6, m)
        local out = Replay.unmask(m, {}, NAMES)
        assert.is_true(out.right and out.jump)
        assert.is_false(out.left)
    end)

    it("serializes to loadable Lua, floats exactly", function()
        local rep = {
            seed = 3,
            opts = { start = { x = 1, y = 2 }, name = "a b" },
            input = { { 3, 1 }, { 2, 0 } },
            expect = { status = "won", frame = 5, x = 0.1 + 0.2, ok = true },
        }
        local loaded = assert(loadstring(Replay.serialize(rep)))()
        assert.are.same(rep, loaded)
    end)

    it("serializes empty tables and non-identifier keys", function()
        local rep = { opts = {}, expect = { ["two words"] = 1 } }
        assert.are.same(rep, assert(loadstring(Replay.serialize(rep)))())
    end)
end)

describe("replay match", function()
    local snap = { frame = 10, status = "won", x = 4.5, pos = { 1, 2 }, extra = true }

    it("accepts an equal snapshot and a subset", function()
        assert.is_true(Replay.match(snap, { frame = 10, status = "won", x = 4.5, pos = { 1, 2 } }))
        assert.is_true(Replay.match(snap, { status = "won" }))
    end)

    it("names the first mismatching key path", function()
        local ok, msg = Replay.match(snap, { status = "won", pos = { 1, 3 } })
        assert.is_false(ok)
        assert.are.equal("snapshot.pos.2: 2, expected 3", msg)
    end)

    it("supports min/max ranges for numbers", function()
        assert.is_true(Replay.match(snap, { frame = { max = 12 }, x = { min = 4, max = 5 } }))
        local ok, msg = Replay.match(snap, { frame = { max = 9 } })
        assert.is_false(ok)
        assert.are.equal("snapshot.frame: 10 > max 9", msg)
    end)

    it("fails on a missing key", function()
        local ok = Replay.match(snap, { score = 3 })
        assert.is_false(ok)
    end)
end)
