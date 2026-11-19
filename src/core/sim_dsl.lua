-- Scenario DSL: an input timeline that reads like
--   hold("right", 0, 60); press("dash", 30)
-- Frames are 0-based and inclusive. Used by sim scenarios and shot scenes.
-- A scenario may add a bot that reacts to the game's snapshot.
local dsl = {}

-- build(t) receives t.hold and t.press. Returns inputAt(frame, out).
function dsl.timeline(build)
    local events = {}
    local t = {}
    function t.hold(action, from, to)
        events[#events + 1] = { action = action, from = from, to = to }
    end
    function t.press(action, at)
        t.hold(action, at, at)
    end
    if build then
        build(t)
    end
    return function(frame, out)
        for k in pairs(out) do
            out[k] = false
        end
        for _, e in ipairs(events) do
            if frame >= e.from and frame <= e.to then
                out[e.action] = true
            end
        end
        return out
    end
end

-- Timeline plus bot(snapshot, frame, t): every frame after the timeline,
-- the bot sees the snapshot before the step and holds actions with
-- t.down(action) for this frame, on top of the timeline.
function dsl.withBot(timeline, bot)
    local current
    local t = {}
    function t.down(action)
        current[action] = true
    end
    return function(frame, out, snapshot)
        timeline(frame, out)
        current = out
        bot(snapshot, frame, t)
        return out
    end
end

-- spec: seed, opts, frames, input (timeline builder), optional bot,
-- check(snapshot, frame) and expect(snapshot) -> ok, message.
function dsl.scenario(spec)
    spec.inputAt = dsl.timeline(spec.input)
    if spec.bot then
        spec.inputAt = dsl.withBot(spec.inputAt, spec.bot)
    end
    return spec
end

return dsl
