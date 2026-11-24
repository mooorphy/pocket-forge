local GameAlias = require("src.engine.game_alias")

describe("game alias", function()
    it("maps the game and its modules into the folder", function()
        assert.same({ "ex/game/init.lua" }, GameAlias.candidates("src.game", "ex/game"))
        assert.same(
            { "ex/game/levels/edge.lua", "ex/game/levels/edge/init.lua" },
            GameAlias.candidates("src.game.levels.edge", "ex/game")
        )
    end)

    it("leaves every other module alone", function()
        assert.is_nil(GameAlias.candidates("src.gamepad", "ex/game"))
        assert.is_nil(GameAlias.candidates("src.engine.app", "ex/game"))
    end)

    it("takes only a plain folder name", function()
        assert.equal("examples/lumen/game", GameAlias.exampleDir("lumen"))
        assert.is_nil(GameAlias.exampleDir("../src"))
        assert.is_nil(GameAlias.exampleDir("a/b"))
    end)

    it("answers requires from the folder until it is taken out", function()
        local files = {
            ["ex/game/init.lua"] = "return { name = 'example' }",
            ["ex/game/meta.lua"] = "return { id = 'ex' }",
        }
        local searcher = GameAlias.install("ex/game", {
            exists = function(path)
                return files[path] ~= nil
            end,
            load = function(path)
                return loadstring(files[path])
            end,
        })
        package.loaded["src.game"], package.loaded["src.game.meta"] = nil, nil
        local ok, game = pcall(require, "src.game")
        local meta = ok and require("src.game.meta")
        GameAlias.uninstall(searcher)
        package.loaded["src.game"], package.loaded["src.game.meta"] = nil, nil
        assert.is_true(ok, tostring(game))
        assert.equal("example", game.name)
        assert.equal("ex", meta.id)
        for _, s in ipairs(package.loaders) do
            assert.is_not.equal(searcher, s)
        end
    end)
end)
