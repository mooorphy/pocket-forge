-- Sleep and wake on the handheld (pure; play mode feeds it).
--   marker  muOS on the H700 sleeps in userspace: screen and backlight go
--           off, the game keeps running at full speed. muOS writes a marker
--           file (config.device.sleepMarker) when the sleep starts and
--           removes it a few seconds after the wake. While it exists the
--           game dozes: paused, audio off, the loop throttled, until the
--           marker is gone or a button is pressed.
--   gap     a real suspend stops the monotonic clock (LÖVE's dt), so a jump
--           of the wall clock over config.device.wakeGap seconds between
--           two frames counts as a wake.
local config = require("src.config")

local Sleep = {}
Sleep.__index = Sleep

function Sleep.new()
    return setmetatable({ marker = false, dozing = false, wall = nil }, Sleep)
end

-- marker: whether the marker file exists (polled); pressed: whether a
-- button went down since the last call. Returns true when a sleep just
-- started.
function Sleep:tick(marker, pressed)
    local started = marker and not self.marker
    self.marker = marker
    if started then
        self.dozing = true
    elseif not marker or pressed then
        self.dozing = false
    end
    return started
end

-- Called once per rendered frame with the wall clock in seconds. Returns
-- true when the time since the previous frame was a gap.
function Sleep:woke(wallNow)
    local prev = self.wall
    self.wall = wallNow
    return prev ~= nil and wallNow - prev > config.device.wakeGap
end

return Sleep
