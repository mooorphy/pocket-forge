local sheet = require("src.game.art.sheet")
local tiles = require("src.game.art.tiles")
local glow = require("src.game.art.glow")
local backdrop = require("src.game.art.backdrop")
local engineConfig = require("src.config")

describe("art sheet", function()
    local entries = sheet.entries()
    local byName = {}
    for _, e in ipairs(entries) do
        byName[e.name] = e.grid
    end

    it("has unique names and well-formed grids", function()
        local seen = {}
        for _, e in ipairs(entries) do
            assert.is_nil(seen[e.name], "duplicate " .. e.name)
            seen[e.name] = true
            local g = e.grid
            assert.is_true(g.w > 0 and g.h > 0, e.name)
            for i = 1, g.w * g.h do
                local c = g[i]
                assert.is_true(
                    c == false or (type(c) == "table" and #c == 3),
                    e.name .. " pixel " .. i
                )
            end
        end
    end)

    it("fits the atlas width", function()
        for _, e in ipairs(entries) do
            assert.is_true(e.grid.w <= sheet.ATLAS_W, e.name)
        end
    end)

    it("has every tile the view asks for", function()
        for open = 0, 15 do
            local top = bit.band(open, tiles.TOP) > 0
            for depth = top and 0 or 1, top and 0 or tiles.MAX_DEPTH do
                for v = 1, tiles.VARIANTS do
                    assert.is_table(
                        byName[tiles.groundName(open, depth, v)],
                        tiles.groundName(open, depth, v)
                    )
                end
            end
        end
        for _, kind in ipairs({ "l", "m", "r", "s" }) do
            assert.is_table(byName["branch_" .. kind])
        end
        for _, name in ipairs(tiles.DECO) do
            assert.is_table(byName["deco_" .. name])
        end
        for _, name in ipairs(tiles.HANGING) do
            assert.is_table(byName["deco_" .. name])
        end
        for kind in pairs(glow.KINDS) do
            for f = 1, glow.FRAMES do
                assert.is_table(byName[glow.name(kind, f)])
            end
        end
    end)

    it("makes every tile one tile in size", function()
        for name, g in pairs(byName) do
            if
                name:match("^ground_")
                or name:match("^branch_")
                or name:match("^thorn_")
                or name:match("^deco_")
            then
                assert.are.same({ 8, 8 }, { g.w, g.h }, name)
            end
        end
    end)

    it("makes the sky screen-sized and the layers seamless strips", function()
        assert.are.same({ engineConfig.VW, engineConfig.VH }, { byName.sky.w, byName.sky.h })
        for _, layer in ipairs(backdrop.LAYERS) do
            local g = byName[layer.name]
            assert.are.equal(backdrop.LAYER_W, g.w, layer.name)
            assert.are.equal(engineConfig.VH - layer.y, g.h, layer.name)
        end
    end)
end)
