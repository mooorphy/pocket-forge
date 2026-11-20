-- Reactive sim bots for the levels in src/game/levels/. They read
-- positions from the snapshot instead of fixed frame numbers, so the sims
-- survive physics tuning.
local engineConfig = require("src.config")
local config = require("src.game.config")

local T = config.T
local VW, VH = engineConfig.VW, engineConfig.VH
local W = config.creatures[config.defaultCreature].w

local bots = {}

local function centre(o, w)
    return o.x + (w or o.w) / 2
end

-- The nearest living enemy in direction dir (1 right, -1 left).
local function nearest(s, dir)
    local best, bestD
    for _, e in ipairs(s.enemies) do
        local d = (centre(e) - centre(s, W)) * dir
        if d > -e.w and (not bestD or d < bestD) then
            best, bestD = e, d
        end
    end
    return best, bestD
end

-- Runs right and jumps off the ledge that ends at tile column edgeTx.
-- opts: edgeTx, dash (true: air dash at the apex), stop(snapshot) -> true
-- releases everything from then on. Human timing: early (jump this many px
-- before the ideal spot), dashAt (frames after the jump for the dash).
function bots.cross(opts)
    local jumpAt = opts.edgeTx * T - W - 2 - (opts.early or 0)
    local jumpFrame, prevY, dashed, stopped
    return function(s, frame, t)
        stopped = stopped or (opts.stop and opts.stop(s))
        if stopped then
            return
        end
        t.down("right")
        if not jumpFrame and s.x >= jumpAt then
            jumpFrame = frame
        end
        if jumpFrame then
            t.down("jump")
            local since = frame - jumpFrame
            local due
            if opts.dashAt then
                due = since >= opts.dashAt
            else
                due = since > 2 and s.y >= prevY
            end
            if opts.dash and not dashed and due then
                t.down("ability")
                dashed = true
            end
        end
        prevY = s.y
    end
end

-- The living enemy closest to the body in either direction.
local function closest(s)
    local best, bestD
    for _, e in ipairs(s.enemies) do
        local d = math.abs(centre(e) - centre(s, W))
        if not bestD or d < bestD then
            best, bestD = e, d
        end
    end
    return best
end

-- Bodies overlap vertically by more than a sliver.
local function level(s, e)
    return s.y + s.h > e.y + 2 and s.y < e.y + e.h - 2
end

-- Runs in direction dir; when the nearest enemy is `trigger` px away it
-- jumps and steers over that enemy's centre to land on it. Stops after the
-- first defeat since it started.
function bots.stomp(dir, trigger)
    local jumped, base = false, nil
    local run = dir > 0 and "right" or "left"
    return function(s, _, t)
        base = base or s.defeated
        if s.defeated > base then
            return
        end
        if not jumped then
            t.down(run)
            local e, d = nearest(s, dir)
            if e and d < trigger then
                t.down("jump")
                jumped = true
            end
            return
        end
        t.down("jump")
        local e = closest(s)
        if e then
            local dx = centre(e) - centre(s, W)
            if dx > 1 then
                t.down("right")
            elseif dx < -1 then
                t.down("left")
            end
        end
    end
end

-- Runs in direction dir, jumps when the nearest enemy is `trigger` px away
-- and dashes once the body is level with it. Stops after the first defeat.
function bots.dashThrough(dir, trigger)
    local run = dir > 0 and "right" or "left"
    local jumped, dashed = false, false
    return function(s, _, t)
        if s.defeated > 0 then
            return
        end
        t.down(run)
        local e, d = nearest(s, dir)
        if not jumped then
            if e and d < trigger then
                t.down("jump")
                jumped = true
            end
            return
        end
        t.down("jump")
        if not dashed and e and level(s, e) then
            t.down("ability")
            dashed = true
        end
    end
end

-- Runs right along a floor too low to jump on (a tunnel) and dashes once
-- the nearest enemy ahead is `trigger` px away. Stops after that defeat.
function bots.tunnelDash(trigger)
    local defeated
    return function(s, _, t)
        defeated = defeated or s.defeated
        if s.defeated > defeated then
            return
        end
        t.down("right")
        local _, d = nearest(s, 1)
        if d and d < trigger then
            t.down("ability")
        end
    end
end

-- Runs right; while an enemy is closer than `margin` px (ahead or still
-- above), it ducks and crawls on underneath.
function bots.crawlUnder(margin)
    return function(s, _, t)
        t.down("right")
        for _, e in ipairs(s.enemies) do
            if e.x + e.w + margin > s.x and e.x < s.x + W + margin then
                t.down("down")
                return
            end
        end
    end
end

-- Runs right through a level along a route, reacting to the snapshot:
--   jumps  list of { tx, dash = bool, early = px, hold = frames }: jump
--          when the body is about to leave tile column tx - 1 (the ledge or
--          wall edge at tx); hold the jump fully (or `hold` frames for a
--          hop), dash at the apex when asked
--   duck   list of { tx0, tx1 }: hold down (crawl) while the body's centre
--          is inside those columns
--   hop    px: a crawler on the same floor this close ahead gets jumped
--          on, steering onto its centre (stomp)
--   stop(snapshot) -> true releases everything
function bots.route(opts)
    local nextJump, jumpFrame, jump, prevY, dashed, stopped, target =
        1, nil, nil, 0, false, false, nil
    local defeated
    return function(s, frame, t)
        stopped = stopped or (opts.stop and opts.stop(s))
        if stopped then
            return
        end
        local cx = centre(s, W)
        local steer = 1
        if target then
            -- Stomping: steer onto the crawler until it is gone or we land.
            local alive = false
            for _, e in ipairs(s.enemies) do
                if e.x == target.x or math.abs(e.x - target.x) < 3 then
                    target, alive = e, true
                end
            end
            if not alive or s.defeated > defeated or frame - jumpFrame > 50 then
                target = nil
            else
                local dx = centre(target) - cx
                steer = dx > 1 and 1 or (dx < -1 and -1 or 0)
                t.down("jump")
            end
        end
        if not target and not jumpFrame and opts.hop then
            for _, e in ipairs(s.enemies) do
                local d = centre(e) - cx
                local sameFloor = math.abs(e.y + e.h - (s.y + s.h)) <= 1
                if e.kind == "crawler" and sameFloor and d > 0 and d < opts.hop then
                    target, jumpFrame, defeated = e, frame, s.defeated
                    t.down("jump")
                end
            end
        end
        local j = opts.jumps and opts.jumps[nextJump]
        if not target and j and not jumpFrame and s.x >= j[1] * T - W - 2 - (j.early or 0) then
            jump, jumpFrame, dashed, nextJump = j, frame, false, nextJump + 1
        end
        if jump and jumpFrame then
            local since = frame - jumpFrame
            -- A hop ends on landing, so the next one can follow right away.
            local landed = jump.hold and since > jump.hold and s.y == prevY
            if since < 30 and not landed then
                if since < (jump.hold or 30) then
                    t.down("jump")
                end
                if jump.dash and not dashed and since > 2 and s.y >= prevY then
                    t.down("ability")
                    dashed = true
                end
            else
                jump, jumpFrame = nil, nil
            end
        elseif not target then
            jumpFrame = nil
        end
        for _, r in ipairs(opts.duck or {}) do
            if cx >= r[1] * T and cx < (r[2] + 1) * T then
                t.down("down")
            end
        end
        if steer > 0 then
            t.down("right")
        elseif steer < 0 then
            t.down("left")
        end
        prevY = s.y
    end
end

-- Climbs along a list of footholds { tx, top }: steers towards the centre
-- of column tx and, while the foothold is higher, jumps from every floor it
-- stands on once the foothold is within `reach` px across (default 4
-- tiles; full jump, released on the ground so the next one fires). A
-- foothold counts as reached when the body stands on row `top` within a
-- tile of it; then the next one is the target. stop(snapshot) -> true
-- releases everything.
function bots.climb(steps, stop, reach)
    reach = reach or 4 * T
    local i, prevY, held, stopped = 1, nil, false, false
    return function(s, _, t)
        stopped = stopped or (stop and stop(s))
        local step = steps[i]
        if stopped or not step then
            return
        end
        local feet = s.y + s.h
        local grounded = prevY == s.y and feet % T == 0
        prevY = s.y
        local dx = (step[1] + 0.5) * T - centre(s, W)
        if grounded and feet == step[2] * T and math.abs(dx) <= T then
            i = i + 1
            return
        end
        if dx > 2 then
            t.down("right")
        elseif dx < -2 then
            t.down("left")
        end
        local wantJump = feet > step[2] * T
            and not (grounded and held)
            and (held or math.abs(dx) <= reach)
        if wantJump then
            t.down("jump")
        end
        held = wantJump
    end
end

local function steerTo(t, dx)
    if dx > 1 then
        t.down("right")
    elseif dx < -1 then
        t.down("left")
    end
end

-- Rides platform number `plat` (its index in the snapshot's plats): waits
-- in column `wait` until the platform arrives at `board` ({ x, y } px,
-- where it rests at this end), boards it (walking, plus a jump with
-- `hop`), keeps to its middle until it arrives at `leave`, then gets off
-- to the right and walks on to column `to`. With `duck` (px) it ducks
-- while riding whenever an enemy is that close across.
function bots.ride(opts)
    local state, px, py = "wait", nil, nil
    return function(s, _, t)
        local p = s.plats[opts.plat]
        local cx = centre(s, W)
        local function at(pos)
            return p.x == pos.x and p.y == pos.y
        end
        local arrived = at(opts.board) and not (px == opts.board.x and py == opts.board.y)
        px, py = p.x, p.y
        local riding = s.y + s.h == p.y and cx >= p.x and cx <= p.x + p.w
        if state == "wait" then
            local dx = (opts.wait + 0.5) * T - cx
            steerTo(t, dx)
            if arrived and math.abs(dx) <= 2 then
                state = "board"
            end
        elseif state == "board" then
            steerTo(t, centre(p) - cx)
            if opts.hop then
                t.down("jump")
            end
            if riding then
                state = "ride"
            end
        elseif state == "ride" then
            steerTo(t, centre(p) - cx)
            for _, e in ipairs(opts.duck and s.enemies or {}) do
                if math.abs(centre(e) - cx) < opts.duck then
                    t.down("down")
                end
            end
            if at(opts.leave) then
                state = "leave"
            end
        elseif state == "leave" then
            local dx = (opts.to + 0.5) * T - cx
            steerTo(t, dx)
            if math.abs(dx) <= 1 then
                state = "done"
            end
        end
    end
end

-- Runs right but stops while a thorn pod ahead wobbles or drops; walks on
-- once it is gone. stop(snapshot) -> true releases everything.
function bots.waitPods(stop)
    local stopped = false
    return function(s, _, t)
        stopped = stopped or (stop and stop(s))
        if stopped then
            return
        end
        for _, p in ipairs(s.pods) do
            local ahead = p.x + p.w - s.x
            if
                (p.state == "wobble" or p.state == "drop")
                and ahead > -2
                and ahead < config.pod.trigger + 16
            then
                return
            end
        end
        t.down("right")
    end
end

-- Walks to column `wait` and stands there until go(snapshot) says so, then
-- hands over to `bot`.
function bots.waitThen(wait, go, bot)
    local going = false
    return function(s, frame, t)
        if not going then
            local dx = (wait + 0.5) * T - centre(s, W)
            steerTo(t, dx)
            going = math.abs(dx) <= 2 and go(s)
        end
        if going then
            bot(s, frame, t)
        end
    end
end

-- Crosses the pit right of the ledge that ends at tile column edgeTx - 1,
-- past the flying enemy over it, and walks on to column `to`. Waits in
-- column `wait` until go(enemy, snapshot) says the closest enemy (or one
-- the snapshot shows) is in a good place, runs and jumps at the edge. mode
-- "dash": dashes once level with the enemy ahead; mode "stomp": steers
-- onto it, and after the bounce dashes at the apex.
function bots.pitShade(opts)
    local state, prevY, defeated = "wait", nil, nil
    return function(s, _, t)
        local e = closest(s)
        local cx = centre(s, W)
        if state == "wait" then
            local dx = (opts.wait + 0.5) * T - cx
            steerTo(t, dx)
            if math.abs(dx) <= 2 and e and opts.go(e, s) then
                state, defeated = "run", s.defeated
            end
        elseif state == "run" then
            t.down("right")
            if s.x >= opts.edgeTx * T - W - 2 then
                t.down("jump")
                state = "air"
            end
        elseif state == "air" then
            t.down("jump")
            -- In the air the enemy that matters is the one ahead.
            e = nearest(s, 1) or e
            if opts.mode == "dash" then
                t.down("right")
                if e and level(s, e) then
                    t.down("ability")
                    state = "after"
                end
            elseif s.defeated > defeated then
                state = "bounce"
                t.down("right")
            elseif e then
                steerTo(t, centre(e) - cx)
            end
        elseif state == "bounce" then
            t.down("right")
            if s.y >= prevY then
                t.down("ability")
                state = "after"
            end
        elseif cx < (opts.to + 0.5) * T then
            t.down("right")
        end
        prevY = s.y
    end
end

-- Fights the beast's phase 1 from a ledge: waits on the ledge's left end
-- (`ledge` = { x0, x1, top } in tiles), so the beast charges towards the
-- near wall and stands dazed under it; then steps off onto its back. From
-- the floor it goes back up: to column `from`, then a jump up and right.
-- stop(snapshot) -> true releases everything.
function bots.bossLedge(opts)
    local L, jumpFrame, stopped = opts.ledge, nil, false
    local home = L.x0 * T + 1
    return function(s, frame, t)
        stopped = stopped or (opts.stop and opts.stop(s))
        local b = s.boss
        if stopped or not b then
            return
        end
        local cx, feet = centre(s, W), s.y + s.h
        if jumpFrame then
            -- Up onto the ledge: jump and drift right until over it.
            if frame - jumpFrame < 20 then
                t.down("jump")
            end
            if frame - jumpFrame < 14 then
                t.down("right")
            end
            if frame - jumpFrame > 30 then
                jumpFrame = nil
            end
            return
        end
        if feet == L.top * T then
            if b.open and centre(b) < cx then
                steerTo(t, centre(b) - cx)
                t.down("left")
            else
                steerTo(t, home + W / 2 - cx)
            end
        elseif b.open then
            -- Falling or on the floor while it is open: onto its back.
            steerTo(t, centre(b) - cx)
            if feet == opts.floor * T and math.abs(centre(b) - cx) > b.w then
                t.down("jump")
            end
        elseif feet == opts.floor * T then
            local dx = (opts.from + 0.5) * T - cx
            steerTo(t, dx)
            if math.abs(dx) <= 2 then
                jumpFrame = frame
            end
        end
    end
end

-- Fights the beast's phase 2: in the dark it goes to the marked safe spot
-- nearest to where the lunge will end (the far wall of a sweep, the
-- middle for a dive), and once the beast sits open it drops onto it from
-- above or dashes into it on the floor. The arena (tiles): floor row,
-- x0..x1 inside, ledges { x0, x1, top, from (the floor column to jump up
-- from), dir (the jump's direction) }, island { x0, x1, top }; a ledge's
-- inner end faces the island.
function bots.bossDark(opts)
    local seq, prevY
    local isl = opts.island

    local function surfaceAt(x, row)
        if row == opts.floor then
            return "floor"
        end
        local tx = math.floor(x / T)
        if row == isl.top and tx >= isl.x0 and tx <= isl.x1 then
            return "island"
        end
        for i, l in ipairs(opts.ledges) do
            if row == l.top and tx >= l.x0 - 1 and tx <= l.x1 + 1 then
                return i
            end
        end
    end

    local function lungeEnd(b)
        if b.y + b.h < opts.floor * T - 40 then
            return b.x + b.w / 2
        end
        return b.dir > 0 and opts.x1 * T or (opts.x0 + 1) * T
    end

    local function jump(frame, dir, steer, to)
        seq = { f = frame, dir = dir, steer = steer, to = to }
    end

    return function(s, frame, t)
        local b = s.boss
        if not b then
            return
        end
        local cx, feet = centre(s, W), s.y + s.h
        local grounded = prevY == s.y and feet % T == 0
        prevY = s.y
        if seq then
            local since = frame - seq.f
            if since < 20 then
                t.down("jump")
            end
            if since < seq.steer then
                t.down(seq.dir > 0 and "right" or "left")
            elseif seq.to then
                steerTo(t, seq.to - cx)
            end
            if since > 8 and grounded then
                seq = nil
            end
            return
        end
        if b.open then
            local dx = centre(b) - cx
            steerTo(t, dx)
            if feet == opts.floor * T and math.abs(dx) < 30 then
                t.down("ability")
            end
            return
        end
        if not s.safe then
            return
        end
        local goal, best = nil, math.huge
        local endX = lungeEnd(b)
        for _, sp in ipairs(s.safe) do
            local d = math.abs(sp.x - endX)
            if d < best then
                goal, best = sp, d
            end
        end
        local here = grounded and surfaceAt(cx, feet / T)
        local there = surfaceAt(goal.x, goal.y / T)
        if not here or here == there then
            steerTo(t, goal.x - cx)
            return
        end
        if here == "floor" then
            local l = opts.ledges[there]
            if there == "island" then
                l = opts.ledges[goal.x < cx and 1 or 2]
            end
            local dx = (l.from + 0.5) * T - cx
            steerTo(t, dx)
            if math.abs(dx) <= 2 then
                jump(frame, l.dir, 14, (l.x0 + l.x1 + 1) / 2 * T)
            end
        elseif here == "island" then
            steerTo(t, goal.x - cx)
        else
            local l = opts.ledges[here]
            if there == "island" then
                local inner = l.dir > 0 and l.x1 or l.x0
                local dx = (inner + 0.5) * T - cx
                steerTo(t, dx)
                if math.abs(dx) <= 2 then
                    jump(frame, l.dir, 16, (isl.x0 + isl.x1 + 1) / 2 * T)
                end
            else
                steerTo(t, goal.x - cx)
            end
        end
    end
end

-- Runs bots one after another: steps are { bot, done = fn(snapshot) }; a
-- step hands over to the next on the first frame its done says true. The
-- last step needs no done.
function bots.chain(steps)
    local i = 1
    return function(s, frame, t)
        while steps[i].done and steps[i].done(s) do
            i = i + 1
        end
        steps[i][1](s, frame, t)
    end
end

-- The first living enemy of a kind whose centre is within `near` px of
-- column tx's centre, or nil.
function bots.enemyNear(s, kind, tx, near)
    for _, e in ipairs(s.enemies) do
        if e.kind == kind and math.abs(centre(e) - (tx + 0.5) * T) <= near then
            return e
        end
    end
end

-- How many of `indices` are set in `set` (for event flags a sim's check
-- collects, such as pieces that fell or pods that dropped).
function bots.count(set, indices)
    local n = 0
    for _, i in ipairs(indices) do
        n = n + (set[i] and 1 or 0)
    end
    return n
end

-- A check that fails when the body leaves the visible area below the HUD.
function bots.onScreen(s)
    local x, feet = s.x - s.camX, s.y + s.h - s.camY
    if x < 0 or x + W > VW or feet - s.h < config.hudH or feet > VH then
        return false, ("off screen at %d,%d (camera %d,%d)"):format(s.x, s.y, s.camX, s.camY)
    end
end

-- Walks in direction dir until the first hit, then lets go.
function bots.walkUntilHit(dir)
    local run = dir > 0 and "right" or "left"
    return function(s, _, t)
        if s.hearts == config.hearts then
            t.down(run)
        end
    end
end

-- A check that fails as soon as a heart is lost.
function bots.noHits(s)
    if s.hearts < config.hearts then
        return false, ("lost a heart at x %d"):format(s.x)
    end
end

return bots
