local Ambient = require("src.game.ambient")
local config = require("src.game.config")
local engineConfig = require("src.config")

local function collect(a, kind, frame, camX, camY)
    local out = {}
    a:each(kind, frame, camX, camY, function(x, y, sprite)
        out[#out + 1] = { x, y, sprite }
    end)
    return out
end

describe("ambient particles", function()
    local m = config.ambient.margin

    it("are the same for the same frame and camera", function()
        for _, kind in ipairs(Ambient.KINDS) do
            local a, b = Ambient.new(), Ambient.new()
            assert.are.same(collect(a, kind, 123, 40, 8), collect(b, kind, 123, 40, 8))
            assert.are.equal(config.ambient[kind].count, #collect(a, kind, 0, 0, 0))
        end
    end)

    it("stay in the field around the camera and hold still in the world", function()
        local a = Ambient.new()
        for _, kind in ipairs(Ambient.KINDS) do
            for _, p in ipairs(collect(a, kind, 500, 900, 300)) do
                assert.is_true(p[1] >= 900 - m and p[1] < 900 + engineConfig.VW + m, kind)
                assert.is_true(p[2] >= 300 - m and p[2] < 300 + engineConfig.VH + m, kind)
            end
        end
        -- Moving the camera a few px moves no firefly that stays in the field.
        local before, after =
            collect(a, "fireflies", 60, 900, 300), collect(a, "fireflies", 60, 903, 300)
        local same = 0
        for i = 1, #before do
            if before[i][1] == after[i][1] and before[i][2] == after[i][2] then
                same = same + 1
            end
        end
        assert.is_true(same >= #before - 1)
    end)

    it("blinks the fireflies", function()
        local a, lit = Ambient.new(), {}
        for frame = 0, config.ambient.fireflies.blink - 1 do
            for _, p in ipairs(collect(a, "fireflies", frame, 0, 0)) do
                lit[p[3]] = true
            end
        end
        assert.is_true(lit[1] and lit[2])
    end)
end)
