-- src/core is the pure, genre-neutral base: no LÖVE (luacheck enforces
-- that) and no reach into the engine or the game.
describe("core isolation", function()
    it("never requires src.engine or src.game", function()
        local list = assert(io.popen("find src/core -name '*.lua'"))
        local checked = 0
        for path in list:lines() do
            local f = assert(io.open(path))
            local text = f:read("*a")
            f:close()
            checked = checked + 1
            for mod in text:gmatch("require%(%s*[\"']([%w%._]+)[\"']%s*%)") do
                assert.is_nil(mod:match("^src%.engine"), path .. " requires " .. mod)
                assert.is_nil(mod:match("^src%.game"), path .. " requires " .. mod)
            end
        end
        list:close()
        assert.is_true(checked > 5)
    end)
end)
