local Flow = require("src.game.flow")
local Game = require("src.game")
local Save = require("src.core.save")
local Buttons = require("src.core.buttons")
local InputState = require("src.core.input_state")
local Volume = require("src.core.volume")
local config = require("src.game.config")

local F = config.flow
local NAMES = Buttons.bind(Game.actions).names

-- A flow with an input driver: step(n, held) steps n frames holding the
-- actions in `held`; press(a) presses and releases an action.
local function start(opts, store)
    store = store or Save.open(nil, nil)
    local flow = Flow.new(opts or {}, store)
    local input = InputState.new(NAMES)
    local d = { flow = flow, store = store }
    function d.step(n, held)
        for _ = 1, n or 1 do
            input:update(held or {})
            flow:step(input)
        end
    end
    function d.press(action)
        d.step(1, { [action] = true })
        d.step(1)
    end
    -- Steps until the scene is `name` with no fade left.
    function d.reach(name, max)
        for _ = 1, max or 600 do
            if flow.scene == name and not flow.fade then
                return
            end
            d.step(1)
        end
        error(("scene %s not reached, at %s"):format(name, flow.scene))
    end
    -- Puts the creature on the great lantern.
    function d.toGoal()
        local w, g = flow.world, flow.world.level.goal
        w.player.x, w.player.y = g.x, g.y + g.h - w.player.h
        w.beastDown = true
        d.step(1)
    end
    return d
end

-- From the title past the prologue (Start skips it) to level 1's card.
local function toCard(d)
    d.press("confirm")
    d.reach("prologue")
    d.press("pause")
    d.reach("card")
end

-- A run from the title into its first level.
local function fromTitle(store)
    local d = start({}, store)
    toCard(d)
    d.press("confirm")
    d.reach("level")
    return d
end

local function winWindow(d)
    d.reach("win")
    d.step(F.winDelay + 1)
end

describe("flow", function()
    it("starts at the title without opts and in the level with dev opts", function()
        assert.are.equal("title", start().flow.scene)
        local d = start({ level = "roots" })
        assert.are.equal("level", d.flow.scene)
        assert.are.equal("roots", d.flow.world.levelId)
        assert.are.equal(2, d.flow.run.index)
        assert.is_false(d.flow.run.fromTitle)
    end)

    it("lights the logo letter by letter with a rising chime", function()
        local d = start()
        local chimes = {}
        for _ = 1, F.logo.start + #Flow.LOGO_SOUNDS * F.logo.step + 5 do
            d.step(1)
            for i = 1, d.flow.soundCount do
                chimes[#chimes + 1] = d.flow.sounds[i]
            end
        end
        assert.are.same(Flow.LOGO_SOUNDS, chimes)
        assert.are.equal(0, Flow.logoLit(F.logo.start - 1))
        assert.are.equal(1, Flow.logoLit(F.logo.start))
        assert.are.equal(#Flow.LOGO_SOUNDS, Flow.logoLit(10000))
    end)

    it("goes from the title through the prologue and the card into level 1", function()
        local d = start()
        d.press("confirm")
        assert.is_not_nil(d.flow.fade)
        d.reach("prologue")
        assert.are.same({ "tale", "night" }, { d.flow.song, d.flow.ambience })
        d.reach("card", 2000)
        assert.are.equal("edge", d.flow:runLevel())
        d.step(F.card + 1)
        d.reach("level")
        local s = d.flow:snapshot()
        assert.are.same({ "level", "running", "edge" }, { s.scene, s.status, s.level })
        assert.is_true(d.flow.run.fromTitle)
    end)

    it("tells the prologue panel by panel: A finishes the text, then moves on", function()
        local d = start()
        d.press("confirm")
        d.reach("prologue")
        local p = d.flow.prologue
        assert.are.equal(1, d.flow:snapshot().panel)
        d.press("confirm")
        assert.is_true(p:typedAll())
        assert.are.equal(1, p.panel)
        d.press("confirm")
        d.reach("prologue")
        assert.are.equal(2, p.panel)
        assert.are.equal("shadow", p.kind)
        -- The beast swallows the motes and the lantern it passes.
        local w = d.flow.world
        d.step(400)
        assert.is_false(w.level.checkpoints[1].active)
        local lit = 0
        for _, e in ipairs(w.level.entities) do
            if e.kind == "mote" and not e.taken and e.x > p.beastX then
                lit = lit + 1
            end
        end
        assert.are.equal(0, lit)
        d.reach("prologue")
        assert.are.equal(3, p.panel)
        d.press("pause")
        d.reach("card")
        assert.is_nil(d.flow.prologue)
        assert.are.equal("forest", d.flow.song)
    end)

    it("moves a panel on by itself once its text has stood", function()
        local Prologue = require("src.game.prologue")
        local p = Prologue.new()
        local ticks, frames = 0, 0
        while not p:over() do
            frames = frames + 1
            if p:step() then
                ticks = ticks + 1
            end
        end
        assert.is_true(p:typedAll())
        assert.are.equal(math.ceil(p.length / F.prologue.tickEvery), ticks)
        local typed = p.length * F.prologue.typeFrames
        assert.are.equal(math.max(Prologue.PANELS[1].frames, typed + F.prologue.hold), frames)
    end)

    it("ignores input while a fade runs", function()
        local d = start()
        toCard(d)
        d.press("confirm")
        d.step(F.fade + 2)
        assert.are.equal("level", d.flow.scene)
        d.press("pause")
        assert.are.equal("level", d.flow.scene)
        assert.are.equal(0, d.flow.world.frame)
    end)

    it("pauses and resumes with the world held", function()
        local d = start({ level = "edge" })
        d.step(10, { right = true })
        local s = d.flow:snapshot()
        d.press("pause")
        assert.are.equal("pause", d.flow.scene)
        d.step(60, { right = true })
        local p = d.flow:snapshot()
        assert.are.same({ s.x, s.time }, { p.x, p.time })
        d.press("back")
        assert.are.equal("level", d.flow.scene)
        d.step(10, { right = true })
        assert.is_true(d.flow:snapshot().x > s.x)
    end)

    it("restarts the level from the pause menu", function()
        local d = start({ level = "edge" })
        local x0 = d.flow:snapshot().x
        d.step(40, { right = true })
        d.press("pause")
        d.press("down")
        d.press("down")
        d.press("confirm")
        d.reach("level")
        local s = d.flow:snapshot()
        assert.are.same({ x0, 0 }, { s.x, s.time })
    end)

    it("changes the volume in the pause menu and saves it on leaving", function()
        local d = start({ level = "edge" })
        d.press("pause")
        d.press("down")
        d.press("left")
        d.press("left")
        assert.are.equal(Volume.normalize(nil) - 2, d.flow.volume)
        assert.is_true(d.flow.soundChanged)
        for _ = 1, 10 do
            d.press("right")
        end
        assert.are.equal(Volume.count(), d.flow.volume)
        d.press("confirm")
        assert.are.equal(1, d.flow.volume)
        d.press("back")
        assert.is_true(d.flow.flush)
        assert.are.equal(1, d.store:get("volume"))
    end)

    it("shows credits from pause and returns to it", function()
        local d = start({ level = "edge" })
        d.press("pause")
        for _ = 1, 3 do
            d.press("down")
        end
        d.press("confirm")
        d.reach("credits")
        d.press("back")
        d.reach("pause")
        assert.are.equal(4, d.flow.focus)
    end)

    it("quits from the pause menu once the fade covers the screen", function()
        local d = start({ level = "edge" })
        d.press("pause")
        for _ = 1, #Flow.PAUSE - 1 do
            d.press("down")
        end
        assert.are.equal("quit", Flow.PAUSE[d.flow.focus])
        d.press("confirm")
        assert.is_true(d.flow.flush)
        assert.is_nil(d.flow.quit)
        d.step(60)
        assert.is_true(d.flow.quit)
        assert.are.equal("pause", d.flow.scene)
    end)

    it("goes from a win through the card into the next level", function()
        local d = start({ level = "edge" })
        d.step(30)
        d.toGoal()
        winWindow(d)
        local r = d.flow.run.results[1]
        assert.are.equal(d.flow.world.motes, r.motes)
        d.press("confirm")
        d.reach("card")
        assert.are.equal("roots", d.flow:runLevel())
        d.press("confirm")
        d.reach("level")
        local s = d.flow:snapshot()
        assert.are.equal("roots", s.level)
        assert.are.equal(r.frames, s.run.frames)
        assert.are.equal(2, s.run.index)
    end)

    it("writes records only in a run from the title", function()
        local d = start({ level = "edge" })
        d.toGoal()
        winWindow(d)
        assert.is_true(d.flow.newBest.time)
        assert.is_nil(d.store:get("edge.time"))

        d = fromTitle()
        d.step(5)
        d.toGoal()
        winWindow(d)
        assert.is_true(d.flow.flush)
        assert.are.equal(d.flow.run.results[1].frames, d.store:get("edge.time"))
    end)

    it("ends the run on the final screen with its totals", function()
        local d = start({ level = "grove", checkpoint = 3 })
        d.step(20)
        d.toGoal()
        winWindow(d)
        d.press("confirm")
        d.reach("final")
        local r = d.flow.run.results[3]
        assert.are.same({ frames = r.frames, motes = r.motes, total = r.total }, d.flow.totals)
        d.press("confirm")
        d.reach("credits")
        d.press("confirm")
        d.reach("title")
        assert.is_nil(d.flow.run)
    end)

    it("retries from the level start after a game over", function()
        local d = start({ level = "test", checkpoint = 1 })
        d.step(400, { right = true })
        assert.are.equal("over", d.flow.scene)
        assert.is_false(d.flow.arenaRetry)
        d.step(F.overDelay)
        d.press("confirm")
        d.reach("level")
        local s = d.flow:snapshot()
        assert.are.same({ 3, 1, 0 }, { s.hearts, s.checkpoint, s.motes })
    end)

    it("retries inside the arena from its door with motes and time", function()
        local d = start({ level = "grove", checkpoint = 3 })
        local w = d.flow.world
        w.motes, w.time = 7, 100
        for _, e in ipairs(w.level.entities) do
            if e.kind == "mote" and not e.taken and w.motes > 0 then
                e.taken = true
                break
            end
        end
        w:lose()
        w.beast = w.beast or {}
        d.step(1)
        assert.are.equal("over", d.flow.scene)
        assert.is_true(d.flow.arenaRetry)
        d.step(F.overDelay)
        d.press("confirm")
        d.reach("level")
        local s = d.flow:snapshot()
        assert.are.equal(3, s.checkpoint)
        assert.are.equal(1, s.motes)
        assert.is_true(s.time >= 100)
    end)

    it("goes back to the title from the game over menu", function()
        local d = start({ level = "test", checkpoint = 1 })
        d.step(400, { right = true })
        d.step(F.overDelay)
        d.press("down")
        d.press("confirm")
        d.reach("title")
    end)

    it("toggles mute in every scene with a toast", function()
        local d = start()
        d.press("mute")
        assert.is_true(d.flow.muted)
        assert.is_true(d.flow.flush)
        assert.are.equal(d.flow.frame - 1, d.flow.toastFrame)
        assert.is_true(d.store:get("muted"))
        d.press("confirm")
        d.step(3)
        d.press("mute")
        assert.is_false(d.flow.muted)
    end)

    it("pauses a running level on interrupt only", function()
        local d = start()
        d.flow:interrupt()
        assert.are.equal("title", d.flow.scene)
        d = start({ level = "edge" })
        d.flow:interrupt()
        assert.are.equal("pause", d.flow.scene)
    end)

    it("records from the current level and checkpoint", function()
        local d = start({ level = "roots", checkpoint = 1 })
        assert.are.same({ level = "roots", checkpoint = 1 }, d.flow:recordOpts())
        assert.are.same({}, start().flow:recordOpts())
    end)

    it("asks for the forest song and the level's ambience bed", function()
        local d = start()
        assert.are.same({ "forest", "night" }, { d.flow.song, d.flow.ambience })
        d = start({ level = "roots" })
        assert.are.same({ "forest", "cave" }, { d.flow.song, d.flow.ambience })
        d = start({ level = "grove", boss = 1 })
        assert.are.equal("boss", d.flow.song)
    end)

    it("switches to the boss song at the door and fades it after the last hit", function()
        local d = start({ level = "grove", checkpoint = 3 })
        d.step(120, { right = true })
        assert.is_not_nil(d.flow.world.beast)
        assert.are.equal("boss", d.flow.song)
        local w = d.flow.world
        w.beast.phase, w.beast.hits, w.beast.state = 2, 2, "open"
        w.beast.x, w.beast.y = w.player.x, w.player.y
        w.player.dashT = 0.1
        d.step(1)
        assert.is_nil(d.flow.song)
        assert.are.equal(F.bossFadeOut, d.flow.fadeOut)
    end)

    it("stops the song at a win and a game over", function()
        local d = start({ level = "edge" })
        d.toGoal()
        assert.is_nil(d.flow.song)
        assert.are.equal("night", d.flow.ambience)
        d = start({ level = "test", checkpoint = 1 })
        d.step(400, { right = true })
        assert.is_nil(d.flow.song)
    end)

    it("plays world sounds near the view only", function()
        local d = start({ level = "edge" })
        local w = d.flow.world
        d.flow.soundCount = 0
        w.eventCount = 2
        w.events[1] = { type = "near", x = w.camera.x + 10, y = w.camera.y + 10 }
        w.events[2] = { type = "far", x = w.camera.x + 2000, y = w.camera.y }
        d.flow:worldSounds(w)
        assert.are.equal(1, d.flow.soundCount)
        assert.are.equal("near", d.flow.sounds[1])
    end)
end)
