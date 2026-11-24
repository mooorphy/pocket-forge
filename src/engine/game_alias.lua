-- Lets another folder stand in for src/game: `make run GAME=lumen` plays
-- examples/lumen/game without touching the game in src/game. A searcher in
-- front of the others answers every require of `src.game` and
-- `src.game.*` from that folder, so the example keeps its own requires.
-- Pure (no LÖVE): the caller passes how to test for and load a file.
local GameAlias = {}

local PREFIX = "src.game"

-- Module name -> candidate files under dir, or nil when it is not a game
-- module ("src.gamepad" is not one).
function GameAlias.candidates(name, dir)
    if name ~= PREFIX and name:sub(1, #PREFIX + 1) ~= PREFIX .. "." then
        return nil
    end
    local rest = name:sub(#PREFIX + 2):gsub("%.", "/")
    if rest == "" then
        return { dir .. "/init.lua" }
    end
    return { dir .. "/" .. rest .. ".lua", dir .. "/" .. rest .. "/init.lua" }
end

-- "lumen" -> "examples/lumen/game"; nil and a reason for anything that is
-- not a plain folder name.
function GameAlias.exampleDir(name)
    if type(name) ~= "string" or not name:match("^[%w_%-]+$") then
        return nil, ("GAME=%s: expected a folder name in examples/"):format(tostring(name))
    end
    return "examples/" .. name .. "/game"
end

-- fs = { exists = function(path) -> bool, load = function(path) -> chunk } .
-- Returns the searcher so a test can take it out again.
function GameAlias.install(dir, fs)
    local function searcher(name)
        local files = GameAlias.candidates(name, dir)
        if not files then
            return nil
        end
        for _, path in ipairs(files) do
            if fs.exists(path) then
                return assert(fs.load(path))
            end
        end
        return "\n\tno file for " .. name .. " in " .. dir
    end
    table.insert(package.loaders, 2, searcher)
    return searcher
end

function GameAlias.uninstall(searcher)
    for i, s in ipairs(package.loaders) do
        if s == searcher then
            table.remove(package.loaders, i)
            return
        end
    end
end

return GameAlias
