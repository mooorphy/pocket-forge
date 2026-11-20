local Synth = require("src.core.synth")
local Wav = require("src.core.wav")

describe("synth", function()
    local params =
        { wave = "noise", freq = 800, attack = 0.01, sustain = 0.02, decay = 0.03, seed = 4 }

    it("renders the envelope length, bounded and deterministic", function()
        local rate = 8000
        local a, b = Synth.render(params, rate), Synth.render(params, rate)
        assert.are.equal(math.floor(0.06 * rate), #a)
        assert.are.same(a, b)
        for _, s in ipairs(a) do
            assert.is_true(s >= -1 and s <= 1)
        end
    end)

    it("mixes layers over the longest one's length, clamped", function()
        local rate = 8000
        local tone = { wave = "square", freq = 200, sustain = 0.05, volume = 1 }
        local mix = Synth.render({ layers = { tone, params }, volume = 2 }, rate)
        assert.are.equal(math.floor(0.06 * rate), #mix)
        assert.are.equal(0.06, Synth.length({ layers = { tone, params } }))
        local loud = false
        for _, s in ipairs(mix) do
            assert.is_true(s >= -1 and s <= 1)
            loud = loud or math.abs(s) == 1
        end
        assert.is_true(loud)
    end)

    it("rejects unknown waves", function()
        assert.has_error(function()
            Synth.render({ wave = "organ", freq = 100, sustain = 0.01 }, 8000)
        end)
    end)
end)

describe("wav", function()
    it("writes a valid 16-bit mono PCM header and data size", function()
        local data = Wav.encode({ 0, 0.5, -0.5, 1 }, 22050)
        assert.are.equal("RIFF", data:sub(1, 4))
        assert.are.equal("WAVE", data:sub(9, 12))
        assert.are.equal("data", data:sub(37, 40))
        assert.are.equal(44 + 4 * 2, #data)
    end)

    it("clamps samples outside [-1, 1]", function()
        assert.are.equal(Wav.encode({ 1 }, 8000), Wav.encode({ 3 }, 8000))
    end)
end)
