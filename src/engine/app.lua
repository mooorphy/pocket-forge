-- Parses command-line args and hands the LÖVE callbacks to one mode:
--   (none) [--seed N] [--opt key=value ...]      normal game
--   --sim <scenario|all>                          headless sim scenarios
--   --replay <file|all>                           headless replay regression
--   --shot <scene|all> [--out dir|file.png] [--frames N] [--screen WxH|all]
--   --bench <case|all>                            benchmark against the budget
-- --opt values become the game's opts (numbers and true/false converted).
local Contract = require("src.core.contract")

local app = {}

local CALLBACKS = { "update", "draw", "keypressed", "gamepadpressed", "resize", "focus" }
local MODES = { sim = true, replay = true, shot = true, bench = true }

local function value(s)
    if s == "true" then
        return true
    elseif s == "false" then
        return false
    end
    return tonumber(s) or s
end

local function parse(args)
    local opts = { mode = "play", gameOpts = {} }
    local i = 1
    while i <= #args do
        local a, nextArg = args[i], args[i + 1]
        local mode = a:match("^%-%-(%a+)$")
        if mode and MODES[mode] then
            opts.mode, opts.target = mode, nextArg
            i = i + 1
        elseif a == "--out" then
            opts.out = nextArg
            i = i + 1
        elseif a == "--screen" then
            opts.screen = nextArg
            i = i + 1
        elseif a == "--frames" then
            opts.frames = tonumber(nextArg)
            i = i + 1
        elseif a == "--seed" then
            opts.seed = tonumber(nextArg)
            i = i + 1
        elseif a == "--opt" then
            local k, v = (nextArg or ""):match("^([%w_]+)=(.*)$")
            if k then
                opts.gameOpts[k] = value(v)
            else
                print(("ignoring --opt %q, expected key=value"):format(tostring(nextArg)))
            end
            i = i + 1
        end
        i = i + 1
    end
    return opts
end

-- Flushes output and quits with an exit code (used by all CLI modes).
function app.finish(code)
    io.stdout:flush()
    love.event.quit(code)
end

function app.load(args)
    io.stdout:setvbuf("no")
    local opts = parse(args or {})
    if opts.mode ~= "play" and not opts.target then
        print(("missing argument for --%s"):format(opts.mode))
        return app.finish(2)
    end
    local ok, problems = Contract.check(require("src.game"))
    if not ok then
        print("src/game does not implement the game contract (docs/contract.md):\n" .. problems)
        return app.finish(2)
    end
    local mode = require("src.engine.modes." .. opts.mode)
    for _, name in ipairs(CALLBACKS) do
        love[name] = mode[name]
    end
    mode.load(opts)
end

return app
