# pocket-forge

A template for small 2D games (LÖVE 11.5 / Lua) that run on Linux Anbernic
handhelds through PortMaster (tested on the RG35XX SP with muOS). The
coding agent writes all code; the player judges by playing. These are the
project instructions for every agent (Claude Code reads them through
`CLAUDE.md`, Codex directly). The game's spec, milestones and progress
file are named in the game section at the end. The template's own build history (plan, milestones
M1 to M7, progress) is in `docs/forge/`.

## Engine and hardware (fixed)

- LÖVE 11.5, Lua 5.1/LuaJIT only: no `//`, `<const>`, bitwise operators or
  `utf8`. Use the `bit` library for integer math. Keep LuaJIT-only
  features (`ffi`, `jit`) optional: the browser build (`make web`,
  love.js) runs PUC Lua 5.1, where `main.lua` installs
  `src/core/purebit.lua` as `bit` and `sfx.lua` writes samples without
  `ffi`.
- Internal resolution 213x160, scaled by whole numbers with black borders
  (3x on 640x480, 720x480, 720x720, 960x544; 2x on 480x320).
- Fixed 60 Hz timestep everywhere. No randomness without an explicit seed
  (`src/core/rng.lua`); visual-only effects may use a separate RNG.
- Target: the README's device table, every Linux Anbernic handheld with
  PortMaster on muOS, Knulli, ROCKNIX or ArkOS, as a PortMaster port.
  Reference and only tested device: RG35XX SP (Allwinner H700, 4x A53,
  Mali-G31, 1 GB RAM) on muOS; the others are "built for, untested".
  Treat the SP's CPU as ~25x slower than the dev Mac per frame; the CPU
  budget is half the frame budget for the slower RK3326. No per-device
  code paths: the engine scales, `src/core/firmware.lua` finds the
  firmware's folders.
- Buttons: D-pad, A, B, X, Y, Start, Select. Input arrives as gamepad
  events and as gptokeyb keys; `src/engine/input.lua` merges both.
- One texture atlas, quads, batched primitives, no heavy shaders, no
  per-frame allocations in hot paths. Budgets in `src/config.lua`.

## Game contract

Every game implements `docs/contract.md`: `Game.actions`, `Game.new(seed,
opts)`, `inst:step(input)`, `inst:snapshot()`, `inst:draw()`,
`Game.scenes`, `Game.bench`; optional `Game.load`, `inst:recordOpts()`,
`inst:interrupt()` and `src/game/check.lua`. The engine's tools talk only
to this contract.

## Commands

| Command | What it does |
|---|---|
| `make run [OPTS="k=v ..."] [SEED=n] [GAME=name]` | Play. F1 debug overlay, F5 toggles replay recording. `GAME=lumen` plays `examples/lumen/` (also for `make shot`) |
| `make fmt` / `make fmt-check` | Format all Lua with stylua / fail if unformatted |
| `make lint` | luacheck (`src/core/` may not use `love`) |
| `make test` | busted unit tests in `tests/unit/` (LuaJIT, no LÖVE) |
| `make game-check` | The game's content checks (`src/game/check.lua`, LuaJIT) |
| `make sim` | Headless sim scenarios in `tests/sim/` |
| `make replays` | Re-run recorded replays in `tests/replays/` |
| `make shot [SCENE=…] [FRAMES=…]` | Screenshots to `out/shots/` (default: all `Game.scenes`; also `replay:<file>:<frame>`) |
| `make bench [CASE=…]` | Benchmark `Game.bench` cases, writes `out/bench-<case>.json`, fails over budget |
| `make sounds` | The game's sounds and music loops (`loop_*`) as WAV to `out/sounds/` |
| `make check` | fmt-check, lint, shellcheck, test, game-check, sim, replays (run by the Stop hook) |
| `make package` | `dist/game.love` with `build.txt` |
| `make port` | PortMaster port from `src/game/meta.lua` to `dist/port/` (PortMaster's layout, muOS extras in `muos/`) |
| `make catalogue` | Cover and preview (`Game.catalogue`): muOS catalogue art, `cover.png` and `screenshot.png` |
| `make zip` | PortMaster install zip `dist/<id>.zip` (any firmware's `autoinstall`, the file to share) |
| `make deploy [TARGET=ssh\|sd]` | package, port, copy to the handheld over SSH or to the mounted card (`tools/device.env`); finds the firmware |
| `make zip-install [TARGET=…]` | the zip into `<root>/ports/autoinstall/`; PortMaster installs it on its next start |
| `make device-logs [TARGET=…]` | the game's `log.txt` from the handheld (with `sd` also bench results) |
| `make device-bench [CASE=…] [TARGET=…]` | bench cases on the handheld, one process each; start "<title> Bench" from the Ports menu; results in `out/device-bench-<case>.json` |
| `make rocks` | Rebuild the local luacheck/busted tree `.rocks/` |
| `make remove-examples [YES=1]` | Delete `examples/` after a confirmation (they stay in git history) |
| `make doctor` | Check this computer (fails on a problem) and the handheld (reported only), each problem with its fix; `/setup` fixes them |
| `make shot SCENE=presets` | One sheet per palette preset to `out/shots/presets_<name>.png` |
| `make web` | The game in a browser: `dist/web/` with love.js (pinned, SHA-256 checked, cached in `out/lovejs/`) inside the drawn handheld (`tools/web/`, labels from `controls.json`) and an `.htaccess` with the headers it needs; `BACK=<url>` adds a "Back" link to the embedding page |
| `make web-run` | `make web`, then serves `dist/web/` at `http://127.0.0.1:8000/` with those headers (`tools/web_serve.py`) |

Toolchain: Homebrew `lua` is 5.5 and breaks luacheck, so lint and tests run
on LuaJIT with luacheck and busted in the gitignored `.rocks/` tree. The
Makefile uses `LOVE_BIN=/Applications/love.app/Contents/MacOS/love`
(override via env).

## Layout

- `main.lua`, `conf.lua`: entry; `conf.lua` reads `src/game/meta.lua` and
  disables window, graphics and audio for `--sim` and `--replay`.
- `src/config.lua`: engine tunables (resolution, FPS, budgets, audio and
  volume levels, save slots, debug keys).
- `src/core/`: pure Lua, no `love`, never requires `src.engine` or
  `src.game`: timestep, rng, input state, buttons (gptokeyb mapping),
  replay codec, runner, sim DSL (timeline and bots), contract check,
  palette (preset format with UI roles), synth, music (songs and ambience,
  incremental), WAV, save (two-slot key/value), volume, sprite kit
  (material sprites to a colour grid), purebit (LuaJIT's `bit` in pure
  Lua, for the browser).
- `src/engine/`: LÖVE-facing and generic: `app` (args, mode dispatch),
  `input`, `storage` (save files, play mode only), `modes/` (play, sim,
  replay, shot, bench), `render/` (screen, atlas, pixel, font),
  `audio/sfx` (effects at load, loops rendered in the background in the
  given order, loop fades), `ui/` (widgets in the palette's UI roles,
  pips, dithered fade).
- `src/game/`: the game. `init.lua` implements the contract; `config.lua`
  holds every game tunable; `palette.lua`, `strings.lua` (all in-game
  text), `sounds.lua` (synth presets per event), `songs.lua` (music
  loops and ambience beds in render order). Only the drawing files may use
  `love` (luacheck: `view.lua`, `view/`, `screens.lua`, `cover.lua`);
  everything else stays pure so busted can test it.
- `tests/unit/core/` (engine), `tests/unit/template/` (the game skeleton),
  `tests/unit/game/`, `tests/sim/`, `tests/replays/`.
- `examples/<name>/`: reference games, not packaged, linted or checked;
  `examples/<name>/game/` stands in for `src/game/` with `GAME=<name>`
  (`src/engine/game_alias.lua`). `tools/examples.sh` moves the demo there
  and installs the skeleton (`move`) or deletes `examples/` (`remove`).
- `.claude/skills/new-game/skeleton/`: the smallest game on the contract,
  copied into the repo by `tools/examples.sh move`; linted and run headless
  by `tests/unit/template/`.
- `presets/`: palette presets (`palettes/<name>.lua`, complete
  `palette.lua` files that `/new-game` copies) on the shared role set in
  `roles.lua`; `src/engine/presets_sheet.lua` draws their sheets.
  `tests/unit/template/presets_spec.lua` keeps them complete and readable.
- `.claude/skills/<name>/SKILL.md`: the friend's journey (below);
  `new-game/` also holds the feasibility gate, the grill, the doc
  templates and the skeleton. `tools/doctor.sh` is `make doctor`.
  `docs/adding-a-genre.md`: how a game of a new genre is built on the
  contract. `README.md` (for the friend), `CHANGELOG.md` (changes and
  device lessons; add lessons there).
- `docs/forge/`: the template's own plan, milestone specs and progress.
- `tools/`: LuaJIT CLI tools (sound export, game check, port, firmware
  probe), `device.sh` (deploy, zip install, logs, bench on the detected
  firmware: `src/core/firmware.lua`; settings in the gitignored
  `tools/device.env`, template `device.env.example`), `port/launcher.sh`
  (PortMaster launcher template), `web.sh` and `web_serve.py` (`make web`,
  `make web-run`), `web/` (the browser handheld: page, styles, script;
  the screen sizes to whole scales, taps send the buttons' keys) and
  `web_controls.lua` (title, keys and the game's actions per button as
  `controls.json`). `src/engine/device.lua` logs startup facts on the handheld
  (`POCKET_FORGE_DEVICE=1` from the launcher). `assets/fonts/`: Silkscreen
  with its license.

## Rules

- Gameplay reads only the action layer (`InputState`), never raw keys or
  buttons. New actions are appended to `Game.actions` (the order is the
  replay bitmask).
- `src/core/` must not reference `love` (luacheck enforces it) and must not
  require `src.engine` or `src.game` (a unit test enforces it).
- Engine tunables live in `src/config.lua`, game tunables in
  `src/game/config.lua`; no magic numbers in logic.
- The seed is `Game.new`'s first argument (`make run SEED=n`, `seed` in
  scenes, sims and bench cases); games add no seed opt of their own.
- In-game text lives in `src/game/strings.lua`.
- Sound and saves go through `src/engine/audio/sfx.lua` and
  `src/engine/storage.lua`, which do nothing outside play mode. Gameplay
  and the snapshot never depend on saved data (sims, replays and shots run
  without it).
- Anything that animates on screen (blink, bob, fade) is driven by the
  game's frame counter, never `love.timer`, so shots are reproducible.
- Vendored libraries go to `lib/` with their license; assets and their
  licenses are listed in `CREDITS.md`.
- Publishing safety: this repo becomes public with its history. Never put
  personal names, e-mail addresses, home directory paths, real IPs or
  content from other projects into tracked files or commit messages.

## Definition of done (every change)

1. `make check` passes.
2. Relevant sim scenarios added or updated; replays re-recorded if gameplay
   changed on purpose.
3. If visuals changed: `make shot`, open the PNGs and review them.
4. The progress file named in the game section updated.

## Workflow

- After editing Lua files, run `make fmt` and `make lint`; before you
  finish a turn with changes in the tree, run `make check` and fix what
  it reports. Edit only files inside the repo. (In Claude Code, hooks in
  `.claude/settings.json` do all of this automatically.)
- Commit only when the developer asks, or when they accept a skill's
  commit offer at the end of `/new-game` or a milestone (autonomous mode
  commits each finished milestone). Stage paths by name; never push
  without an explicit yes.

## Friend journey (skills)

The person making the game is usually not a programmer: they play and
say what they think, the agent does the rest. The skills live in
`.claude/skills/` (`.agents/skills` links there for Codex); Claude Code
starts one with `/<name>`, Codex with `$<name>`. In order:
`/setup` (Mac and handheld ready; re-runnable), `/new-game "<pitch>"`
(feasibility gate, grill, spec and milestones, the demo to `examples/`),
`/milestone <n>` (build, test, check-in or autonomous), `/playtest`
(feedback to changes), `/perf` (bench against the handheld's budget),
`/deploy` (onto the Ports list, log back). Follow a skill's steps when
the person asks for what it covers, even without the slash command.

<!-- game:start -->
## Game: Lumen (the demo)

The template ships with Lumen in `src/game/`; `/new-game` moves it to
`examples/lumen/` (`tools/examples.sh move`). While the template itself
is being built, its plan is `docs/forge/plan.md`, the milestone specs are
in `docs/forge/milestones/` and progress goes to `docs/forge/progress.md`
(newest on top).

A small platformer in a night forest (spec: `docs/forge/milestones/m2.md`). One
creature, the wisp-fox, a cute chibi monster: A jumps, the D-pad runs, B
is an air dash that defeats enemies, Down ducks (Left/Right crawls). Motes
are the score, lanterns are checkpoints, the great lantern ends a level;
thorns, pits, crawlers, flutter-shades and falling thorn pods cost
hearts. Glowing leaves move on a path and carry the fox; crumbling
branches fall 0.4 s after a landing and regrow.

Phase E state: `make run` starts at the title; the run plays level 1
(`src/game/levels/edge.lua`: two screens high, a main path on row 33 and
an optional canopy on row 17, two lanterns, layout in the file header),
2 and 3 with cards, pause, win, game over (Retry inside the boss arena
starts at its door, motes and time kept), final screen and credits
(`flow.lua` pure, `screens.lua` draws; `run.lua`, `records.lua` for the
save). Dev opts start straight in a level without a card:
`make run OPTS="checkpoint=1"` starts at
a checkpoint, `OPTS="at=147"` on the topmost floor of a tile column,
`OPTS="at=84 row=30"` on the first floor at or below row 30 (the main path
under the canopy), `OPTS="level=roots"` in level 2 (Hollow Roots,
`levels/roots.lua`: underground, carved from solid earth, main path down
from row 14 to 38 and back up, two optional galleries, layout in the
file header), `OPTS="level=grove"` in level 3 (Heart Grove,
`levels/grove.lua`: three screens high, a climb, a crossing over trunk
tops (`b.trunk`: bark below the top), two crown routes, a descent, the
boss arena at the end;
`OPTS="level=grove boss=1"` starts inside the arena with the fight on,
`boss=2` in the dark phase, `hits=2` with hits already landed),
`OPTS="level=test"` in the development level
(`levels/test.lua`, mechanics lab for most sims), `OPTS="level=climb"` in
the vertical development level (`levels/climb.lua`, 2.5 screens high, for
the camera and the vertical backdrop).

- `src/game/flow.lua`: the scene machine (pure): title (level 1 in
  `World:demoStep`, panning, the logo lighting letter by letter),
  prologue (`prologue.lua`: four typed panels over its own level 1
  world, A on, Start skips), card, level, pause, win, over, final,
  credits; dithered fades with input held; it asks the instance for
  sounds, the `song` and `ambience` loops, volume, mute and save flushes.
  `run.lua` (levels in order, totals in whole frames), `records.lua`
  (bests per level and run, volume, mute; written only in a run from the
  title). `screens.lua` draws the scenes. Snapshot `scene`, `run`; its
  `frame` is the flow's. Unit tests drive the flow in `flow_spec`
  (headless runs stop at a level's end).
- Sound: `sounds.lua` (`presets` per `World.EVENTS` entry and flow sound,
  `silent`; a unit test checks coverage; presets may have `layers`),
  `songs.lua` (night bed, forest song, cave bed, boss song); `make
  sounds` writes them all as WAV.
- `src/game/platformer/`: genre modules without Lumen content (physics with
  dash, crouch and riding platform entities `L.plats`, `platforms.lua`
  for movers and crumblers, level builder, reach and reachability graph,
  level check, camera on both axes with dead zone and look-down). Pure.
  The world moves platforms before the physics step; the level check
  paints them as one-way tiles along their whole path.
- `src/game/levels/`: level definitions, `entities.lua` (Lumen's builder
  helpers), `init.lua` (registry, build). Pure.
- `src/game/art/`: generated art as colour grids (palette roles, the
  `logo` wordmark from hand-drawn glyph rows, tiles,
  backdrop, glows, props and particles, creature and enemy poses via
  `pose.lua`, `sheet` for the one atlas). Pure.
- `src/game/boss.lua`: the shadow beast's state machine (pure): phase 1
  charges and dazes, phase 2 lunges out of the dark along
  `config.boss.patterns`, each naming the arena's spot groups it misses
  (`b.arena(..., spots)`; motes mark them, a unit test proves it). The
  world creates it when the arena door (`L.arena`) shuts behind the fox,
  locks the camera, decides what a touch means (`Boss.open`,
  `Boss.harmful`), holds still on hits and wins the level once the beast
  is gone; the view darkens the light map through the `DARK` ramp and
  draws the fuse line along the coming lunge's path, the glint, the
  lunge and the dissolve over the darkness.
- `src/game/cover.lua`: the Ports menu cover (`Game.catalogue.box`,
  `make catalogue`): wordmark, looming beast, fox and lantern at 2x,
  motes, its own light map.
- `src/game/world.lua`: Lumen's rules; `anim.lua`: the creature's frame
  from physics and events, `fx.lua`: event particles with their own seeded
  RNG, both updated in `step` (pure); `ambient.lua`: fireflies, spores
  and falling leaves as a pure function of frame and camera (own seed);
  `view.lua`: drawing from the atlas (static tile batches in 64-column
  chunks, only the visible ones drawn), a level's `look` (backdrop theme
  `forest` or `roots`, night colour, falling leaves, `lightEarth` for
  the lighter cave ground tiles)
  and the light map (a canvas of the look's night with LAMP/COLD/GLADE pools
  drawn in "lighten", multiplied over the scene before the HUD; pools in
  `art/light.lua`, radii in `config.light`); `check.lua`: every
  level passes the level check; `config.lua`: creatures are data (a list
  with one entry), `config.anim` the animation timing.
- Sims in `tests/sim/` use reactive bots (`tests/sim/lib/bots.lua`) that
  read positions from the snapshot, so they survive physics tuning;
  `bots.route` runs a level along jump columns (`hold` for hops), duck
  ranges and stomps; `bots.ride` (leaves), `bots.waitPods`,
  `bots.pitShade` and `bots.waitThen` cover the challenge entities
  (snapshot `plats`, `pods`); `bots.chain` runs bots one after another
  (level 1's sims `edge_main_a/b/c` and `edge_canopy_a/b`, level 2's
  `roots_main_a/b/c` and `roots_gallery_a/b`); `bots.tunnelDash` dashes
  through an enemy in a tunnel, `bots.ride` ducks with `duck`;
  `bots.bossLedge` (phase 1 from a ledge) and `bots.bossDark` (phase 2
  from the safe spots) fight the beast, the arena's layout for them is in
  `tests/sim/lib/arena.lua` (`boss_full` runs the whole fight).
  The test level's lanterns 5 to 9 are the challenge lab: leaf ferry and
  lift, crumbling bridge, pods, enemy combos, low-shade corridor.
  `make game-check` proves reachability on a graph of simulated moves
  (`platformer/reach_graph.lua`): goal, checkpoints, every mote, no dead
  ends, `b.cache` regions only with the dash. Moves are sampled, so a
  mote it calls unreachable may still be reachable by hand: move it or
  prove it with a sim. It takes about 0.7 s for four levels: targets are
  indexed by column, `tools/game_check.lua` raises LuaJIT's trace limits,
  the no-dash cache graph only simulates moves near caches.
<!-- game:end -->
