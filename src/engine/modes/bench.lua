-- Runs Game.bench cases with vsync off: every rendered frame steps the
-- instance once and draws it; the case's drive(inst, frame) forces the
-- sweep (camera, positions). After config.bench.warmup frames it records
-- frame times, CPU times (update start to the end of draw, before the
-- present: the GPU's share is only in the frame time) and draw calls,
-- writes out/bench-<case>.json per case and
-- exits 1 when any case is over config.budget. It also reports how long
-- Game.load took (generated art and sounds), without a budget.
-- `--bench list` prints the case names, one per line, and runs nothing.
local config = require("src.config")
local InputState = require("src.core.input_state")
local Game = require("src.game")
local app = require("src.engine.app")
local input = require("src.engine.input")
local screen = require("src.engine.render.screen")

local bench = {}

local queue, case, inst, idle, frame, frameTimes, cpuTimes, maxDraws
local stepStart -- love.timer at the start of this frame's update
local loadMs = 0
local failed = 0

local function percentile(sorted, p)
    return sorted[math.max(1, math.ceil(#sorted * p))]
end

-- Sorted copy, average and p95 of a list of times.
local function stats(times)
    local sorted, sum = {}, 0
    for i, t in ipairs(times) do
        sorted[i] = t
        sum = sum + t
    end
    table.sort(sorted)
    return sorted, sum / #sorted, percentile(sorted, 0.95)
end

local function report()
    local sorted, avg, p95 = stats(frameTimes)
    local _, cpuAvg, cpuP95 = stats(cpuTimes)
    local b = config.budget
    local over = {}
    if avg > b.frameMsAvg then
        over[#over + 1] = ("avg %.2f ms > %.2f"):format(avg, b.frameMsAvg)
    end
    if p95 > b.frameMsP95 then
        over[#over + 1] = ("p95 %.2f ms > %.2f"):format(p95, b.frameMsP95)
    end
    if cpuAvg > b.cpuMsAvg then
        over[#over + 1] = ("cpu avg %.2f ms > %.2f"):format(cpuAvg, b.cpuMsAvg)
    end
    if cpuP95 > b.cpuMsP95 then
        over[#over + 1] = ("cpu p95 %.2f ms > %.2f"):format(cpuP95, b.cpuMsP95)
    end
    if maxDraws > b.drawCallsMax then
        over[#over + 1] = ("draw calls %d > %d"):format(maxDraws, b.drawCallsMax)
    end
    local json = (
        '{"case":"%s","frames":%d,"frameMsAvg":%.3f,"frameMsP95":%.3f,"frameMsMax":%.3f,'
        .. '"drawCallsMax":%d,"cpuMsAvg":%.3f,"cpuMsP95":%.3f,'
        .. '"budget":{"frameMsAvg":%.3f,"frameMsP95":%.3f,"cpuMsAvg":%.3f,"cpuMsP95":%.3f,"drawCallsMax":%d},'
        .. '"loadMs":%.1f,"pass":%s}\n'
    ):format(
        case.name,
        #sorted,
        avg,
        p95,
        sorted[#sorted],
        maxDraws,
        cpuAvg,
        cpuP95,
        b.frameMsAvg,
        b.frameMsP95,
        b.cpuMsAvg,
        b.cpuMsP95,
        b.drawCallsMax,
        loadMs,
        tostring(#over == 0)
    )
    local path = ("out/bench-%s.json"):format(case.name)
    local f = assert(io.open(path, "w"))
    f:write(json)
    f:close()
    print(
        (
            "bench %s: %d frames, avg %.2f ms, p95 %.2f ms, max %.2f ms, "
            .. "cpu avg %.2f p95 %.2f ms, max draws %d -> %s"
        ):format(
            case.name,
            #sorted,
            avg,
            p95,
            sorted[#sorted],
            cpuAvg,
            cpuP95,
            maxDraws,
            path
        )
    )
    if #over > 0 then
        failed = failed + 1
        print("OVER BUDGET: " .. table.concat(over, ", "))
    end
end

local function nextCase()
    case = table.remove(queue, 1)
    if not case then
        return app.finish(failed == 0 and 0 or 1)
    end
    inst = Game.new(case.seed or 1, case.opts or {})
    frame, frameTimes, cpuTimes, maxDraws = 0, {}, {}, 0
end

function bench.load(opts)
    if opts.target == "list" then
        for _, c in ipairs(Game.bench) do
            print(c.name)
        end
        return app.finish(0)
    end
    screen.init()
    if Game.load then
        local t0 = love.timer.getTime()
        Game.load()
        loadMs = (love.timer.getTime() - t0) * 1000
        print(("bench: Game.load %.1f ms"):format(loadMs))
    end
    input.init(Game.actions)
    idle = InputState.new(input.names())
    queue = {}
    for _, c in ipairs(Game.bench) do
        if opts.target == "all" or opts.target == c.name then
            queue[#queue + 1] = c
        end
    end
    if #queue == 0 then
        print(("unknown bench case %q"):format(opts.target))
        return app.finish(2)
    end
    nextCase()
end

function bench.update(dt)
    if not case then
        return
    end
    stepStart = love.timer.getTime()
    frame = frame + 1
    if frame > config.bench.warmup then
        frameTimes[#frameTimes + 1] = dt * 1000
    end
    if case.drive then
        case.drive(inst, frame)
    end
    inst:step(idle)
end

function bench.draw()
    if not case then
        return
    end
    screen.begin()
    inst:draw()
    screen.finish()
    if frame > config.bench.warmup then
        -- Before love.run presents the frame: the CPU's share only.
        cpuTimes[#cpuTimes + 1] = (love.timer.getTime() - stepStart) * 1000
        maxDraws = math.max(maxDraws, love.graphics.getStats().drawcalls)
    end
    if #frameTimes >= case.frames then
        report()
        nextCase()
    end
end

return bench
