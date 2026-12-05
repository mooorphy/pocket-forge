-- tools/examples.sh move, run in a throwaway copy of the repo with its own
-- git: the game and its AGENTS.md section go to examples/<id>/, the
-- placeholder section and the skeleton take their place, CLAUDE.md keeps
-- importing AGENTS.md.
local meta = require("src.game.meta")

local function sh(cmd)
    local ok = os.execute(cmd)
    return ok == 0 or ok == true
end

local function read(path)
    local f = io.open(path, "rb")
    if not f then
        return nil
    end
    local text = f:read("*a")
    f:close()
    return text
end

local function gameHeading(text)
    return text:match("<!%-%- game:start %-%->\n(## [^\n]+)")
end

describe("examples.sh move", function()
    local tmp

    setup(function()
        local p = assert(io.popen("mktemp -d"))
        tmp = p:read("*l")
        p:close()
        local copy =
            "rsync -a --exclude .git --exclude .rocks --exclude out --exclude dist --exclude examples ./ '%s/'"
        local commit = "cd '%s' && git init -q && git add -A && git -c user.name=test "
            .. "-c user.email=test@example.invalid commit -q -m init"
        assert.is_true(sh(copy:format(tmp)))
        assert.is_true(sh(commit:format(tmp)))
    end)

    teardown(function()
        if tmp and tmp:match("^/") then
            os.execute(("rm -rf '%s'"):format(tmp))
        end
    end)

    it("moves the game section from AGENTS.md and leaves the placeholder", function()
        local heading = assert(gameHeading(read("AGENTS.md")), "AGENTS.md has a game section")
        assert.is_true(sh(("cd '%s' && sh tools/examples.sh move >/dev/null"):format(tmp)))

        local agents = read(tmp .. "/AGENTS.md")
        assert.equals("## Game: not set up yet", gameHeading(agents))
        assert.is_nil(agents:find(heading, 1, true))

        local dest = tmp .. "/examples/" .. meta.id
        local moved = assert(read(dest .. "/AGENTS.md"), "examples/<id>/AGENTS.md")
        assert.is_truthy(moved:find(heading, 1, true))
        assert.is_truthy(read(dest .. "/game/meta.lua"))
        assert.is_truthy(read(tmp .. "/src/game/meta.lua"):find('id = "new-game"', 1, true))
        assert.equals("@AGENTS.md", read(tmp .. "/CLAUDE.md"):match("^[^\n]+"))
    end)
end)
