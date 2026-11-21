-- The prologue (pure): four panels told over level 1's world before the
-- first card. Each panel types its text (strings.prologue, pre-wrapped
-- lines) a character every few frames and stays until its time is up and
-- the text has stood for a while. The flow sets up the world for each
-- panel and moves the beast; screens.lua draws from this state.
local config = require("src.game.config")
local strings = require("src.game.strings")

local C = config.flow.prologue

local Prologue = {}
Prologue.__index = Prologue

-- kind: what the picture shows; frames: the least time on screen.
Prologue.PANELS = {
    { kind = "light", frames = 200 },
    { kind = "shadow", frames = 330 },
    { kind = "ember", frames = 260 },
    { kind = "call", frames = 260 },
}

function Prologue.new()
    local self = setmetatable({}, Prologue)
    self:start(1)
    return self
end

function Prologue:start(panel)
    self.panel, self.t, self.typed = panel, 0, 0
    self.kind = Prologue.PANELS[panel].kind
    local n = 0
    for _, line in ipairs(strings.prologue[panel]) do
        n = n + #line
    end
    self.length, self.typedAt = n, nil
end

function Prologue:lines()
    return strings.prologue[self.panel]
end

function Prologue:typedAll()
    return self.typed >= self.length
end

-- Shows the whole text at once (A while it types).
function Prologue:finishTyping()
    self.typed = self.length
    self.typedAt = self.typedAt or self.t
end

-- One frame. Returns true when a typing tick should sound.
function Prologue:step()
    self.t = self.t + 1
    if self:typedAll() or self.t % C.typeFrames ~= 0 then
        return false
    end
    self.typed = self.typed + 1
    if self:typedAll() then
        self.typedAt = self.t
    end
    return self.typed % C.tickEvery == 1
end

-- The panel has had its time and its text has stood for `hold` frames.
function Prologue:over()
    return self.typedAt ~= nil
        and self.t >= Prologue.PANELS[self.panel].frames
        and self.t >= self.typedAt + C.hold
end

function Prologue:last()
    return self.panel == #Prologue.PANELS
end

return Prologue
