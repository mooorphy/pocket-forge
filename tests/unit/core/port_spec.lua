local Port = require("src.core.port")
local Buttons = require("src.core.buttons")

local META = { id = "lumen", title = "Lumen", desc = "A small game.", genres = { "platformer" } }

describe("port", function()
    it("accepts a complete identity and names every missing or unsafe key", function()
        assert.is_nil(Port.check(META))
        local problems = Port.check({ id = "Lumen Game", title = "a/b", genres = {} })
        for _, key in ipairs({ "id", "title", "desc", "genres" }) do
            assert.is_truthy(problems:find(key .. ":", 1, true), key)
        end
    end)

    it("fills both launcher templates completely", function()
        for _, template in ipairs({ "launcher.sh", "bench.sh" }) do
            local f = assert(io.open("tools/port/" .. template))
            local text = Port.launcher(f:read("*a"), { id = "lumen", title = "100% Lumen" })
            f:close()
            assert.is_nil(text:find("@%u+@"), template)
            assert.is_truthy(text:find('GAMEDIR="/$directory/ports/lumen"', 1, true), template)
            assert.is_truthy(text:find("100% Lumen", 1, true), template)
        end
    end)

    it("maps every button to its first key for gptokeyb", function()
        local gptk = Port.gptk()
        for _, button in ipairs(Buttons.LIST) do
            local name = button == "select" and "back" or button
            local line = ("\n%s = %s\n"):format(name, Buttons.KEYS[button][1])
            assert.is_truthy(("\n" .. gptk):find(line, 1, true), button)
        end
    end)

    it("writes port.json with escaped strings", function()
        local json = Port.json(
            { id = "lumen", title = 'Say "hi"', desc = "a\\b", genres = { "puzzle" } },
            "me"
        )
        assert.is_truthy(json:find('"title": "Say \\"hi\\""', 1, true))
        assert.is_truthy(json:find('"desc": "a\\\\b"', 1, true))
        assert.is_truthy(json:find('"items": ["Say \\"hi\\".sh", "lumen"]', 1, true))
        assert.is_truthy(json:find('"items_opt": ["Say \\"hi\\" Bench.sh"]', 1, true))
        assert.is_truthy(json:find('"runtime": ["love_11.5"]', 1, true))
    end)
end)
