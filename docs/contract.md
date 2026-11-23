# Game contract

Every game in `src/game/` implements this contract. The engine's tools (play
mode, sim scenarios, replays, screenshots, benchmark) talk only to it, never
to game internals, so they work for any genre. `src/core/contract.lua`
checks a game at startup and lists every problem.

## The game table

`src/game/init.lua` returns a table `Game`:

| Member | Required | Meaning |
|---|---|---|
| `Game.actions` | yes | Ordered list of `{ name, button, ... }`. Buttons: `up`, `down`, `left`, `right`, `a`, `b`, `x`, `y`, `start`, `select`. One action may use several buttons, one button may drive several actions. **Append only**: the order is the replay bitmask (max 31 actions). |
| `Game.new(seed, opts)` | yes | Returns an instance. All randomness comes from `seed` (`src/core/rng.lua`). `opts` is game-defined; `make run OPTS="key=value"` passes them in. |
| `Game.load()` | no | Builds LÖVE resources once (atlas, fonts, sounds). Called by play, shot and bench, never by sim or replay. |
| `Game.scenes` | yes | Screenshot scenes, see below. |
| `Game.bench` | yes | Benchmark cases, see below. |
| `Game.catalogue` | no | Ports menu art for `make catalogue`: `{ box = function() ... end, preview = <scene name> }`. `box` draws the game's cover into the current canvas, 144x192 (`config.catalogue`), saved at 2x (288x384, the box area of muOS's 640x480 theme); it may use everything `Game.load` built. The preview is that scene at 3x. Default: the first scene for both, centred in the cover. |

`src/game/meta.lua` is pure data `{ id, title, desc, genres }`; `conf.lua`
reads it for the save identity and the window title, `make port` for the
PortMaster port (data folder `ports/<id>/`, launcher `<title>.sh`,
`port.json`, catalogue text). `src/core/port.lua` checks each key.

## The instance

| Method | Required | Meaning |
|---|---|---|
| `inst:step(input)` | yes | One fixed 1/60 s step. `input` is an `InputState`: `input:down(name)`, `input:pressed(name)`, `input:released(name)`, `input:any()`. Never read keys or buttons directly. |
| `inst:snapshot()` | yes | Plain data (numbers, strings, booleans, nested tables). Must contain `frame` (number) and `status`: `"running"` while the game goes on; any other string (`"won"`, `"lost"`, ...) ends a headless run and a recording. |
| `inst:draw()` | yes | Draws the current state at 213x160 into the active canvas. Never called headless. |
| `inst:recordOpts()` | no | Opts that recreate the current situation from scratch (e.g. the current level). F5 restarts the game with them and starts recording. Default: the launch opts. |
| `inst:wantsQuit()` | no | Play mode asks after every frame; `true` ends the program (on the handheld: back to the Ports menu). A running recording is written first. Sim, replay, shot and bench ignore it. |
| `inst:interrupt()` | no | Play mode calls it when the window loses focus (on the device also after a wake from sleep); the game pauses a running level. A running recording is written first, since a replay cannot reproduce the interruption. |

The instance owns its whole flow, menus included: the engine only steps and
draws it. `step` must be deterministic for a given seed, opts and input.

Side effects from `step` go through engine modules that do nothing outside
play mode:
- `src/engine/audio/sfx.lua`: effects and loops (music, ambience). Loops
  render in the background during the first frames of play mode.
- `src/engine/storage.lua`: the save (`storage.openSave()`, `store:get`,
  `store:set`, `storage.flush(store)`; format in `src/core/save.lua`). In
  sim, replay, shot and bench it reads nothing and writes nothing, so
  **gameplay and the snapshot must never depend on saved data**: use it
  for best times, volume and similar, not for anything a replay would need.

## Scenes (`make shot`)

```lua
Game.scenes = {
    { name = "start", frames = 1 },
    {
        name = "midway",
        seed = 1, -- default 1
        opts = { start = { x = 30, y = 70 } }, -- default {}
        frames = 70, -- steps before the picture; default 30, --frames overrides
        input = function(t) -- optional sim timeline
            t.hold("right", 0, 69)
            t.press("dash", 60)
        end,
    },
}
```

`make shot` renders all of them to `out/shots/<name>.png` and `@3x.png`;
`make shot SCENE=<name>` one. The engine adds `replay:<file>:<frame>`, a
recorded replay played up to a frame.

## Bench cases (`make bench`)

```lua
Game.bench = {
    {
        name = "default",
        frames = 600, -- measured frames after the warm-up
        seed = 1,
        opts = {},
        drive = function(inst, frame) -- optional, before every step
            inst.camX = frame * 2 -- force the sweep through the heavy parts
        end,
    },
}
```

Each case writes `out/bench-<name>.json` and fails when over
`config.budget` (`src/config.lua`). `drive` may poke instance internals: it
is the game's own code.

## Sim scenarios (`make sim`)

`tests/sim/<name>.lua`:

```lua
local dsl = require("src.core.sim_dsl")

return dsl.scenario({
    seed = 1,
    opts = { ... },
    frames = 300, -- upper limit; the run stops when status leaves "running"
    input = function(t)
        t.hold("right", 0, 299) -- frames are 0-based and inclusive
        t.press("dash", 30)
    end,
    bot = function(snapshot, frame, t) -- optional, every frame
        -- sees the snapshot before this step; holds actions on top of input
        if snapshot.enemyX and snapshot.enemyX - snapshot.x < 20 then
            t.down("jump")
        end
    end,
    check = function(snapshot, frame) -- optional, every frame
        if snapshot.x > 100 then
            return false, "went through the wall"
        end
    end,
    expect = function(snapshot) -- optional, at the end
        return snapshot.status == "won", "did not win"
    end,
})
```

A bot reacts to the game (a boss fight, a moving target) where a fixed
timeline would break with every tuning change. It only reads the snapshot,
so whatever it needs must be in it. Shot scenes take no bot: reach a state
through opts instead.

## Game checks (`make game-check`)

Optional `src/game/check.lua`: pure Lua (no LÖVE; luacheck enforces it),
returns a function that returns a list of problems:

```lua
return function()
    return { { where = "level 2, tile 14,9", reason = "gap too wide even with the dash" } }
end
```

`make game-check` runs it with LuaJIT and fails on any problem; it is part
of `make check`. Use it for content rules a test would repeat per piece of
content (every level clearable, every string printable). Without the file
there is nothing to check.

## Replays (`make replays`)

F5 in `make run` records the input until F5 again or the end of the run
into `tests/replays/<id>-<timestamp>.lua`: seed, opts, run-length encoded
action bitmasks and `expect`, the final snapshot. A replay passes when the
re-run's final snapshot matches `expect` exactly. Hand-written expects may
list only some keys and may use `{ min = a, max = b }` for a number.
Re-record replays when gameplay changed on purpose.
