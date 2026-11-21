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
                    for _, light in ipairs({ false, true }) do
                        local name = tiles.groundName(open, depth, v, light)
                        assert.is_table(byName[name], name)
                    end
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

    it("makes every theme's back piece screen-wide and taller, the layers seamless", function()
        assert.is_true(backdrop.SKY_H > engineConfig.VH)
        for id, theme in pairs(backdrop.THEMES) do
            local sky = byName[theme.sky]
            assert.are.same({ engineConfig.VW, backdrop.SKY_H }, { sky.w, sky.h }, id)
            local far = byName[theme.far.name]
            assert.are.same(
                { backdrop.LAYER_W, engineConfig.VH - theme.far.y },
                { far.w, far.h },
                id
            )
            for _, layer in ipairs(theme.layers) do
                local function size(piece, h)
                    local g = byName[layer.name .. "_" .. piece]
                    assert.are.same({ backdrop.LAYER_W, h }, { g.w, g.h }, layer.name .. piece)
                end
                size("strip", backdrop.STRIP_H)
                size("top", layer.topH)
                size("bottom", layer.bottomH)
            end
        end
    end)

    it("keeps every light pool at or above the night, so pools only brighten", function()
        local P = require("src.game.palette")
        for name, g in pairs(byName) do
            if name:match("^light_") then
                for i = 1, g.w * g.h do
                    local c = g[i]
                    if c then
                        for k = 1, 3 do
                            assert.is_true(c[k] >= P.night[k], name .. " pixel " .. i)
                        end
                    end
                end
            end
        end
    end)

    it("tiles the trunk strips vertically: the bark streaks repeat", function()
        assert.are.equal(0, backdrop.STRIP_H % 5)
    end)

    it("draws trunks or roots into every row of a strip", function()
        for _, theme in pairs(backdrop.THEMES) do
            for _, layer in ipairs(theme.layers) do
                local g = byName[layer.name .. "_strip"]
                for y = 0, g.h - 1 do
                    local any = false
                    for x = 0, g.w - 1 do
                        any = any or g[y * g.w + x + 1] ~= false
                    end
                    assert.is_true(any, layer.name .. " row " .. y)
                end
            end
        end
    end)

    it("keeps every level's look to a known theme and colour", function()
        local P = require("src.game.palette")
        for _, def in ipairs(require("src.game.levels").list) do
            local look = def.look or {}
            assert.is_truthy(backdrop.THEMES[look.backdrop or "forest"], def.id)
            assert.is_truthy(P[look.night or "night"], def.id)
        end
    end)

    it("has bark for every trunk tile the view can pick", function()
        for _, sides in ipairs({ 0, tiles.LEFT, tiles.RIGHT, tiles.LEFT + tiles.RIGHT }) do
            for v = 1, tiles.BARK_VARIANTS do
                for depth = 1, 2 do
                    for shade = 1, tiles.BARK_SHADES do
                        local name = tiles.barkName(sides, v, depth, shade)
                        assert.is_table(byName[name], name)
                        -- A bottom-open bark tile reads like its sides only.
                        assert.are.equal(
                            name,
                            tiles.barkName(sides + tiles.BOTTOM, v, depth, shade)
                        )
                    end
                    assert.is_table(byName[tiles.barkName(0, v, depth, 2, true)])
                end
            end
        end
    end)

    it("draws every logo letter from rows of one width, lit and dark", function()
        local logo = require("src.game.art.logo")
        for _, ch in ipairs(logo.WORD) do
            local rows = logo.GLYPHS[ch]
            assert.are.equal(logo.H, #rows, ch)
            for i, row in ipairs(rows) do
                assert.are.equal(#rows[1], #row, ("%s row %d"):format(ch, i))
                assert.is_nil(row:find("[^#.]"), ch)
            end
            for _, lit in ipairs({ true, false }) do
                local g = byName[logo.name(ch, lit)]
                assert.are.same({ logo.width(ch), logo.SPRITE_H }, { g.w, g.h })
            end
        end
        assert.is_table(byName.logo_glow)
        assert.is_true(logo.wordWidth() < engineConfig.VW - 40)
    end)
end)
