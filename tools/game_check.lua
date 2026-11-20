-- Runs the game's own content checks: src/game/check.lua returns a function
-- that returns a list of { where = string, reason = string } (empty when all
-- is well). Without the file there is nothing to check. Exits 1 on any
-- problem. Run from the repo root: `make game-check`.
package.path = "./?.lua;./?/init.lua;" .. package.path

-- Simulating thousands of moves makes many side traces; with LuaJIT's
-- default limits it flushes and recompiles them over and over, which made
-- the checks 3 to 5 times slower.
if jit then
    jit.opt.start("maxtrace=8000", "maxside=500", "maxmcode=8192")
end

local PATH = "src/game/check.lua"

local f = io.open(PATH)
if not f then
    print(("game-check: no %s, nothing to check"):format(PATH))
    os.exit(0)
end
f:close()

local check = require("src.game.check")
if type(check) ~= "function" then
    print(("game-check: %s must return a function"):format(PATH))
    os.exit(1)
end

local problems = check()
for _, p in ipairs(problems) do
    print(("FAIL %s: %s"):format(tostring(p.where), tostring(p.reason)))
end
print(("game-check: %d problems"):format(#problems))
os.exit(#problems == 0 and 0 or 1)
