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

`src/game/meta.lua` is pure data `{ id, title }`; `conf.lua` reads it for
the save identity and the window title.

## The instance

| Method | Required | Meaning |
|---|---|---|
| `inst:step(input)` | yes | One fixed 1/60 s step. `input` is an `InputState`: `input:down(name)`, `input:pressed(name)`, `input:released(name)`, `input:any()`. Never read keys or buttons directly. |
| `inst:snapshot()` | yes | Plain data (numbers, strings, booleans, nested tables). Must contain `frame` (number) and `status`: `"running"` while the game goes on; any other string (`"won"`, `"lost"`, ...) ends a headless run and a recording. |
| `inst:draw()` | yes | Draws the current state at 213x160 into the active canvas. Never called headless. |
| `inst:recordOpts()` | no | Opts that recreate the current situation from scratch (e.g. the current level). F5 restarts the game with them and starts recording. Default: the launch opts. |

The instance owns its whole flow, menus included: the engine only steps and
draws it. `step` must be deterministic for a given seed, opts and input.
Sound effects may be played from `step`; `src/engine/audio/sfx.lua` is a
no-op in headless modes.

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

## Replays (`make replays`)

F5 in `make run` records the input until F5 again or the end of the run
into `tests/replays/<id>-<timestamp>.lua`: seed, opts, run-length encoded
action bitmasks and `expect`, the final snapshot. A replay passes when the
re-run's final snapshot matches `expect` exactly. Hand-written expects may
list only some keys and may use `{ min = a, max = b }` for a number.
Re-record replays when gameplay changed on purpose.
