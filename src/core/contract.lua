-- Checks that a game implements the game contract (docs/contract.md).
-- Every mode calls Contract.check once at startup.
local config = require("src.config")
local Buttons = require("src.core.buttons")
local Replay = require("src.core.replay")

local Contract = {}

-- Scene and bench names end up in file names.
local NAME = "^[%w_%-:]+$"

local function checkActions(actions, problems)
    if type(actions) ~= "table" or #actions == 0 then
        problems[#problems + 1] = "Game.actions: missing or empty list of { name, button, ... }"
        return
    end
    if #actions > Replay.MAX_ACTIONS then
        problems[#problems + 1] = ("Game.actions: %d actions, at most %d fit the replay bitmask"):format(
            #actions,
            Replay.MAX_ACTIONS
        )
    end
    local seen = {}
    for i, entry in ipairs(actions) do
        local name = type(entry) == "table" and entry[1]
        if type(name) ~= "string" then
            problems[#problems + 1] = ("Game.actions[%d]: needs a name string first"):format(i)
        elseif seen[name] then
            problems[#problems + 1] = ("Game.actions: %q listed twice"):format(name)
        else
            seen[name] = true
            if #entry < 2 then
                problems[#problems + 1] = ("Game.actions %q: needs at least one button"):format(
                    name
                )
            end
            for j = 2, #entry do
                if not Buttons.KEYS[entry[j]] then
                    problems[#problems + 1] = ("Game.actions %q: unknown button %q (one of %s)"):format(
                        name,
                        tostring(entry[j]),
                        table.concat(Buttons.LIST, ", ")
                    )
                end
            end
        end
    end
end

local function checkList(list, label, fields, problems)
    if type(list) ~= "table" or #list == 0 then
        problems[#problems + 1] = ("Game.%s: missing or empty list"):format(label)
        return
    end
    local seen = {}
    for i, item in ipairs(list) do
        local name = type(item) == "table" and item.name
        if type(name) ~= "string" or not name:match(NAME) then
            problems[#problems + 1] = ("Game.%s[%d]: name must match %s"):format(label, i, NAME)
        elseif seen[name] then
            problems[#problems + 1] = ("Game.%s: %q listed twice"):format(label, name)
        else
            seen[name] = true
            for field, kind in pairs(fields) do
                if item[field] ~= nil and type(item[field]) ~= kind then
                    problems[#problems + 1] = ("Game.%s %q: %s must be a %s"):format(
                        label,
                        name,
                        field,
                        kind
                    )
                end
            end
        end
    end
end

local function hasScene(scenes, name)
    for _, s in ipairs(type(scenes) == "table" and scenes or {}) do
        if type(s) == "table" and s.name == name then
            return true
        end
    end
    return false
end

-- Optional: { box = function() (draws the cover), preview = scene name }.
local function checkCatalogue(cat, scenes, problems)
    if cat == nil then
        return
    end
    if type(cat) ~= "table" or type(cat.box) ~= "function" then
        problems[#problems + 1] = ("Game.catalogue.box: a function drawing the %dx%d cover"):format(
            config.catalogue.coverW,
            config.catalogue.coverH
        )
    end
    if type(cat) ~= "table" or not hasScene(scenes, cat.preview) then
        problems[#problems + 1] = "Game.catalogue.preview: needs a Game.scenes name"
    end
end

-- Returns ok, message listing every problem (one per line).
function Contract.check(game)
    local problems = {}
    if type(game) ~= "table" then
        return false, "src/game must return a table"
    end
    checkActions(game.actions, problems)
    if type(game.new) ~= "function" then
        problems[#problems + 1] = "Game.new(seed, opts): missing"
    end
    if game.load ~= nil and type(game.load) ~= "function" then
        problems[#problems + 1] = "Game.load: must be a function when set"
    end
    checkList(game.scenes, "scenes", {
        seed = "number",
        opts = "table",
        frames = "number",
        input = "function",
    }, problems)
    checkList(game.bench, "bench", {
        seed = "number",
        opts = "table",
        frames = "number",
        drive = "function",
    }, problems)
    for i, case in ipairs(type(game.bench) == "table" and game.bench or {}) do
        if type(case) == "table" and type(case.frames) ~= "number" then
            problems[#problems + 1] = ("Game.bench[%d]: frames missing"):format(i)
        end
    end
    checkCatalogue(game.catalogue, game.scenes, problems)
    return #problems == 0, table.concat(problems, "\n")
end

-- Checks one instance and its first snapshot. Returns ok, message.
function Contract.checkInstance(inst)
    local problems = {}
    for _, method in ipairs({ "step", "snapshot", "draw" }) do
        if type(inst[method]) ~= "function" then
            problems[#problems + 1] = ("instance:%s(): missing"):format(method)
        end
    end
    for _, method in ipairs({ "recordOpts", "interrupt", "wantsQuit" }) do
        if inst[method] ~= nil and type(inst[method]) ~= "function" then
            problems[#problems + 1] = ("instance:%s: must be a function when set"):format(method)
        end
    end
    if type(inst.snapshot) == "function" then
        local snap = inst:snapshot()
        if type(snap) ~= "table" then
            problems[#problems + 1] = "instance:snapshot(): must return a table"
        else
            if type(snap.frame) ~= "number" then
                problems[#problems + 1] = "snapshot.frame: must be a number"
            end
            if type(snap.status) ~= "string" then
                problems[#problems + 1] =
                    'snapshot.status: must be a string ("running" while playing)'
            end
        end
    end
    return #problems == 0, table.concat(problems, "\n")
end

return Contract
