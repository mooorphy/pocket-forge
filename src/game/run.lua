-- The run (pure): the levels in order and what each finished one brought.
-- Totals are the finished levels plus the level being played, so a
-- restart or a retry from a level's start rolls its share back by itself;
-- times are whole frames, so bests compare exactly.
local Run = {}
Run.__index = Run

-- ids: the run's level ids in order; index: where it starts (nil for a
-- level outside the run, e.g. a development level); fromTitle: a full run
-- started at the title, the only kind that may set records.
function Run.new(ids, index, fromTitle)
    return setmetatable({
        ids = ids,
        index = index,
        fromTitle = fromTitle or false,
        results = {},
    }, Run)
end

-- The run index of a level id, or nil.
function Run.indexOf(ids, id)
    for i, v in ipairs(ids) do
        if v == id then
            return i
        end
    end
    return nil
end

-- Seconds of play (sums of 1/60 steps) to whole frames.
function Run.frames(seconds, fps)
    return math.floor(seconds * fps + 0.5)
end

-- Records the current level as finished.
function Run:finish(frames, motes, moteTotal)
    if self.index then
        self.results[self.index] = { frames = frames, motes = motes, total = moteTotal }
    end
end

-- The next level's id, or nil when the run is over (or outside the run).
function Run:nextId()
    return self.index and self.ids[self.index + 1]
end

function Run:advance()
    self.index = self.index + 1
    return self.ids[self.index]
end

-- Every level of the run finished (the final screen).
function Run:complete()
    return self.index == #self.ids and self.results[self.index] ~= nil
end

-- Frames, motes and mote total of the finished levels before the current
-- one, plus the current level's (its result once finished, else `cur`:
-- { frames, motes, total } of the level being played, may be nil).
function Run:totals(cur)
    local frames, motes, total = 0, 0, 0
    local last = (self.index or 0) - 1
    for i = 1, last do
        local r = self.results[i]
        if r then
            frames, motes, total = frames + r.frames, motes + r.motes, total + r.total
        end
    end
    local r = self.index and self.results[self.index] or cur
    if r then
        frames, motes, total = frames + r.frames, motes + r.motes, total + r.total
    end
    return frames, motes, total
end

return Run
