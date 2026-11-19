local config = require("src.config")
local Music = require("src.core.music")
local Volume = require("src.core.volume")

local RATE = 8000

local function bounded(samples)
    for _, s in ipairs(samples) do
        if s < -1 or s > 1 or s ~= s then
            return false
        end
    end
    return true
end

local song = {
    bpm = 120,
    tracks = {
        { wave = "square", volume = 0.3, duty = 0.25, notes = "A4 - C5 . E5 . G5 -" },
        { wave = "triangle", volume = 0.4, notes = "A2 - - ." },
    },
    drums = { kick = "x . . .", hat = ". x" },
}

describe("music", function()
    it("parses note names to MIDI", function()
        assert.are.equal(69, Music.midi("A4"))
        assert.are.equal(61, Music.midi("C#4"))
        assert.are.equal(70, Music.midi("Bb4"))
        assert.is_nil(Music.midi("H2"))
    end)

    it("renders the loop length, bounded and deterministic", function()
        local a, b = Music.render(song, RATE), Music.render(song, RATE)
        -- 8 sixteenth steps at 120 bpm = 1 s
        assert.are.equal(RATE, #a)
        assert.is_true(bounded(a))
        assert.are.same(a, b)
    end)

    it("renders the same samples in any chunk size", function()
        local whole = Music.render(song, RATE)
        local r = Music.renderer(song, RATE)
        while not r:run(333) do
        end
        assert.are.same(whole, r.samples)
    end)

    it("wraps sounds past the loop end to its start", function()
        local function loudest(samples, from, to)
            local m = 0
            for i = from, to do
                m = math.max(m, math.abs(samples[i]))
            end
            return m
        end
        -- At 240 bpm a step is 500 samples; the 960-sample kick on the last
        -- step runs 460 samples into the next loop.
        local tail = Music.render({ bpm = 240, drums = { kick = ". . . x" } }, RATE)
        assert.is_true(loudest(tail, 1, 400) > 0.01)
        local plain = Music.render({ bpm = 240, drums = { kick = "x . . ." } }, RATE)
        assert.are.equal(0, loudest(plain, 1500, 2000))
    end)

    it("explains bad songs", function()
        local function bad(s, message)
            local ok, err = pcall(Music.render, s, RATE)
            assert.is_false(ok)
            assert.matches(message, err, 1, true)
        end
        bad({ bpm = 100, tracks = { { wave = "square", notes = "A4 Q4" } } }, 'bad note "Q4"')
        bad({ bpm = 100, tracks = { { wave = "square", notes = "- A4" } } }, "'-' without a note")
        bad({ bpm = 100, tracks = { { wave = "organ", notes = "A4" } } }, 'unknown wave "organ"')
        bad({ bpm = 100, drums = { gong = "x" } }, "unknown drum")
        bad({
            bpm = 100,
            tracks = { { wave = "square", notes = "A4 . ." }, { wave = "sine", notes = "A4 ." } },
        }, "do not divide the loop")
    end)
end)

describe("ambience", function()
    local params = {
        seconds = 2,
        seed = 5,
        noise = { volume = 1.5, swells = 2, depth = 0.45 },
        chirps = { count = 4, freq = 3000, pulses = 3, pulse = 0.018, gap = 0.03, volume = 0.05 },
    }

    it("renders a bounded, deterministic loop", function()
        local a = Music.ambience(params, RATE)
        assert.are.equal(2 * RATE, #a)
        assert.is_true(bounded(a))
        assert.are.same(a, Music.ambience(params, RATE))
    end)

    it("joins its end to its start without a jump", function()
        local quiet = { seconds = 2, seed = 5, noise = params.noise }
        local a = Music.ambience(quiet, RATE)
        assert.is_true(math.abs(a[#a] - a[1]) < 0.05)
    end)

    it("renders the same samples in any chunk size", function()
        local r = Music.ambienceRenderer(params, RATE)
        while not r:run(777) do
        end
        assert.are.same(Music.ambience(params, RATE), r.samples)
    end)
end)

describe("volume", function()
    it("cycles through every level and wraps to off", function()
        local n = #config.audio.levels
        assert.are.equal(2, Volume.cycle(1))
        assert.are.equal(1, Volume.cycle(n))
    end)

    it("is silent when muted or off", function()
        assert.are.equal(0, Volume.master(3, true))
        assert.are.equal(0, Volume.master(1, false))
        assert.are.equal(config.audio.levels[3], Volume.master(3, false))
    end)

    it("falls back to the default for levels it does not know", function()
        assert.are.equal(config.audio.defaultLevel, Volume.normalize(99))
        assert.are.equal(config.audio.defaultLevel, Volume.normalize(2.5))
        assert.are.equal(config.audio.defaultLevel, Volume.normalize("3"))
        assert.are.equal(2, Volume.normalize(2))
    end)
end)
