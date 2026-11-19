-- Headless runner shared by sim scenarios, replays and tests. Talks only to
-- the game contract (docs/contract.md).
local Buttons = require("src.core.buttons")
local InputState = require("src.core.input_state")

local Runner = {}

-- spec.seed     seed for game.new (default 1)
-- spec.opts     opts for game.new (default {})
-- spec.frames   max frames
-- spec.inputAt  function(frame, out, snapshot) -> raw action table; frame is
--               0-based, snapshot is the one before this step
-- spec.check    optional function(snapshot, frame) -> ok, message; every frame
-- Steps until the snapshot's status leaves "running" or `frames` ran.
-- Returns the final snapshot, ok, message, instance.
function Runner.run(game, spec)
    local names = Buttons.bind(game.actions).names
    local known = {}
    for _, n in ipairs(names) do
        known[n] = true
    end
    local inst = game.new(spec.seed or 1, spec.opts or {})
    local input, raw = InputState.new(names), {}
    local snap = inst:snapshot()
    for frame = 0, spec.frames - 1 do
        if snap.status ~= "running" then
            break
        end
        spec.inputAt(frame, raw, snap)
        for action, held in pairs(raw) do
            if held and not known[action] then
                error(("frame %d: unknown action %q"):format(frame, tostring(action)))
            end
        end
        input:update(raw)
        inst:step(input)
        snap = inst:snapshot()
        if spec.check then
            local ok, msg = spec.check(snap, frame)
            if ok == false then
                return snap, false, ("frame %d: %s"):format(frame, msg or "check failed"), inst
            end
        end
    end
    return snap, true, nil, inst
end

return Runner
