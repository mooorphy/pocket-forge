local SpriteKit = require("src.core.sprite_kit")

local DARK, MID, LIGHT, HIGH = { 0.1, 0, 0 }, { 0.2, 0, 0 }, { 0.3, 0, 0 }, { 0.4, 0, 0 }
local INK, TINT, EYE = { 0, 0, 0 }, { 0, 0, 0.5 }, { 1, 1, 1 }

local kit = {
    materials = { body = { DARK, MID, LIGHT, HIGH }, eye = EYE },
    outline = { body = TINT },
    ink = INK,
}

local function at(grid, x, y)
    return grid[y * grid.w + x + 1]
end

describe("sprite kit", function()
    -- A 3x3 block in a 5x5 sprite, with one flat eye pixel in the middle.
    local grid = SpriteKit.render(5, 5, kit, function(a)
        a.rect(1, 1, 3, 3, "body")
        a.set(2, 2, "eye")
    end)

    it("lights the top left and shades the bottom right", function()
        assert.are.equal(HIGH, at(grid, 1, 1))
        assert.are.equal(MID, at(grid, 3, 1))
        assert.are.equal(DARK, at(grid, 3, 3))
        assert.are.equal(EYE, at(grid, 2, 2))
    end)

    it("tints the outline on lit edges and inks the shaded ones", function()
        assert.are.equal(TINT, at(grid, 0, 2))
        assert.are.equal(TINT, at(grid, 2, 0))
        assert.are.equal(INK, at(grid, 4, 2))
        assert.are.equal(INK, at(grid, 2, 4))
        assert.is_false(at(grid, 0, 0))
    end)

    it("falls back to ink without an outline tint and to light without a highlight", function()
        local g = SpriteKit.render(
            4,
            4,
            { materials = { m = { DARK, MID, LIGHT } }, ink = INK },
            function(a)
                a.rect(1, 1, 2, 2, "m")
            end
        )
        assert.are.equal(INK, at(g, 0, 1))
        assert.are.equal(LIGHT, at(g, 1, 1))
    end)

    it("names unknown materials", function()
        assert.has_error(function()
            SpriteKit.render(2, 2, kit, function(a)
                a.set(0, 0, "fur")
            end)
        end, 'sprite: unknown material "fur"')
    end)
end)
