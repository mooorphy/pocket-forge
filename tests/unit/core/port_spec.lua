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
        assert.is_truthy(json:find('"version": 4,', 1, true))
        assert.is_truthy(json:find('"items": ["Say \\"hi\\".sh", "lumen/"]', 1, true))
        assert.is_truthy(json:find('"items_opt": ["Say \\"hi\\" Bench.sh"]', 1, true))
        assert.is_truthy(json:find('"runtime": []', 1, true))
    end)

    -- PortMaster's check_port: at least one top-level script and one folder,
    -- port.json and gameinfo.xml directly inside the folder, no scripts in it.
    it("lays the zip out as PortMaster installs it", function()
        local items = Port.zipItems(META)
        local scripts, dirs = 0, {}
        for _, item in ipairs(items) do
            if item:match("%.sh$") then
                assert.is_nil(item:find("/", 1, true), item)
                scripts = scripts + 1
            else
                assert.is_truthy(item:match("^[^/]+/$"), item)
                dirs[#dirs + 1] = item
            end
        end
        assert.equals(1, scripts)
        assert.same({ "lumen/" }, dirs)
        assert.is_nil(table.concat(items, " "):find("Bench", 1, true))
    end)

    it("writes gameinfo.xml with the launcher, the cover and escaped text", function()
        local meta = {
            id = "lumen",
            title = "Fox & <Lumen>",
            desc = 'A "small" game.',
            genres = { "platformer" },
        }
        local xml = Port.gameinfo(meta, "me")
        assert.is_truthy(xml:find("<path>./Fox &amp; &lt;Lumen&gt;.sh</path>", 1, true))
        assert.is_truthy(xml:find("<name>Fox &amp; &lt;Lumen&gt;</name>", 1, true))
        assert.is_truthy(xml:find("<desc>A &quot;small&quot; game.</desc>", 1, true))
        assert.is_truthy(xml:find("<image>./lumen/cover.png</image>", 1, true))
        assert.is_truthy(xml:find("^<%?xml"))
    end)
end)
