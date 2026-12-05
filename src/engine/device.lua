-- Startup log on the handheld: the PortMaster launcher sets
-- POCKET_FORGE_DEVICE=1 and tees stdout into log.txt, which
-- `make device-logs` prints. Silent everywhere else.
local config = require("src.config")
local screen = require("src.engine.render.screen")

local device = {}

local startT, firstFrameDone

local function enabled()
    return os.getenv(config.port.deviceEnv) == "1"
end

-- Logs one line to log.txt on the handheld.
function device.log(fmt, ...)
    if enabled() then
        print(("[device] " .. fmt):format(...))
    end
end

local log = device.log

local function buildId()
    local s = love.filesystem.getInfo("build.txt") and love.filesystem.read("build.txt")
    return s and s:match("^%s*(%S+)") or "dev"
end

-- Marks the start of loading; firstFrame() measures from here.
function device.start()
    startT = love.timer.getTime()
end

-- Runs fn and logs how long it took.
function device.timed(label, fn)
    local t = love.timer.getTime()
    local result = fn()
    log("%s %.0f ms", label, (love.timer.getTime() - t) * 1000)
    return result
end

-- Static facts: build, runtime, device, display, input, save directory.
function device.startup()
    if not enabled() then
        return
    end
    local major, minor, revision, codename = love.getVersion()
    log("build %s", buildId())
    log("love %d.%d.%d (%s), os %s", major, minor, revision, codename, love.system.getOS())
    log(
        "device %s, cfw %s",
        os.getenv("POCKET_FORGE_DEVICE_NAME") or "?",
        os.getenv("POCKET_FORGE_CFW") or "?"
    )
    local name, version, vendor, renderer = love.graphics.getRendererInfo()
    log("renderer %s %s / %s / %s", name, version, vendor, renderer)
    local w, h = love.graphics.getDimensions()
    local dw, dh = love.window.getDesktopDimensions()
    local scale, ox, oy = screen.layout(w, h)
    log("window %dx%d, desktop %dx%d, scale %dx, borders %d/%d px", w, h, dw, dh, scale, ox, oy)
    local sticks = love.joystick.getJoysticks()
    log("joysticks %d", #sticks)
    for i, js in ipairs(sticks) do
        log(
            "  %d: %s guid=%s gamepad=%s buttons=%d",
            i,
            js:getName(),
            js:getGUID(),
            tostring(js:isGamepad()),
            js:getButtonCount()
        )
        if js:isGamepad() then
            log("     mapping %s", js:getGamepadMappingString() or "-")
        end
    end
    log("save dir %s", love.filesystem.getSaveDirectory())
end

-- Call after every draw; logs the time to the first frame once.
function device.firstFrame()
    if firstFrameDone or not startT then
        return
    end
    firstFrameDone = true
    log("first frame %.0f ms after load start", (love.timer.getTime() - startT) * 1000)
end

return device
