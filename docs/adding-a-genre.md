# Adding a genre

pocket-forge's engine knows no genre. A game of any genre implements the
game contract (`docs/contract.md`) in `src/game/`, and the engine's tools
(play, sims, replays, screenshots, benchmark, port, deploy) work on it
unchanged. This page is for Claude when a pitch needs gameplay the
skeleton does not have; the demo, Lumen (`examples/lumen/`, a
platformer), is the worked example.

## What the engine gives every game

| Need | Where |
|---|---|
| Fixed 60 Hz steps, input as actions (`down`, `pressed`, `released`) | `src/core/timestep.lua`, `input_state.lua`, `src/engine/input.lua` |
| Seeded randomness | `src/core/rng.lua` |
| Colours by role, ramps, the presets | `src/core/palette.lua`, `presets/` |
| Pixel art from code: colour grids, shaded sprites, dithering, one atlas | `src/core/sprite_kit.lua`, `dither.lua`, `src/engine/render/` |
| Text, windows, menus, pips, chips, fades | `src/engine/ui/` |
| Sound effects, music loops, ambience beds | `src/core/synth.lua`, `music.lua`, `src/engine/audio/sfx.lua` |
| Saves (bests, settings) | `src/core/save.lua`, `src/engine/storage.lua` |
| Sims with timelines and bots, replays | `src/core/sim_dsl.lua`, `runner.lua`, `replay.lua` |
| Port, cover, deploy, device logs and bench | `tools/`, `Game.catalogue` |

## What a genre writes

All in `src/game/`; the luacheck rule keeps every file pure except the
drawing ones (`view.lua`, `view/`, `screens.lua`, `cover.lua`).

1. **Genre modules** (`src/game/<genre>/`): the mechanics without this
   game's content: movement and collision, a camera, a level or board
   format with a builder, rules that hold for any level. Pure, unit
   tested.
2. **The world** (`world.lua`): this game's rules on top: what the
   entities are, what a touch means, scoring, win and lose. Its `step`
   reads only the input actions; it emits events (sound names, effects)
   for the instance to play.
3. **Content** (`levels/`, `rounds.lua`, tables in `config.lua`): data
   built with the genre's builder.
4. **The snapshot**: every field a sim, a bot or a check needs (positions,
   scene, score, timers, entity states), plain data.
5. **The view** (`view.lua`, `art/`): art built once in `Game.load` into
   one atlas, static parts in sprite batches, only what is visible drawn.
6. **Checks** (`check.lua`): content rules a sim cannot cover for every
   level (reachable goals, solvable boards, fair spawn tables).
7. **Bots** (`tests/sim/lib/bots.lua`): small functions that read the
   snapshot and hold actions, so sims survive tuning (a fixed timeline
   breaks when a speed changes).
8. **Bench cases**: a `drive` that forces the heavy parts on screen
   (sweep the camera across the busiest level, spawn the most enemies).

## Lumen as the example

`examples/lumen/game/platformer/` is a genre kit without Lumen's content:
`physics.lua` (run, jump with coyote time and buffer, dash, crouch,
riding platforms), `platforms.lua` (moving and crumbling), `level_builder.lua`
(ground, pits, platforms, hazards, entities from code), `camera.lua` (both
axes, dead zone, look-down), `reach.lua` and `reach_graph.lua` (which
floors the physics can reach), `level_check.lua` (goal, checkpoints and
every collectible reachable, no dead ends). Lumen's own rules sit on top
in `world.lua`, its content in `levels/`, its bots in
`examples/lumen/tests/sim/lib/bots.lua`.

A new platformer copies `platformer/` into `src/game/` (rename nothing
inside; its requires are `src.game.platformer.*`) and starts from there.
Lumen's tests show how the kit is tested.

## Sketch: a top-down game

An adventure, a dungeon crawler, a twin-stick style game on the D-pad.

- Genre modules (`src/game/topdown/`): 8-way movement with speed and
  friction; collision against a tile map (slide along walls); a camera on
  both axes with room locks; a room or map format with a builder (walls,
  doors, spawns, pickups); simple enemy behaviours (patrol, chase within a
  radius, keep distance) as data.
- World: health, attack on A with a short cooldown and a hitbox in front,
  knockback, keys and doors, room transitions.
- Snapshot: player position and facing, health, room, enemies (position,
  state), keys.
- Checks: every room reachable from the start through doors and keys
  (a search over rooms), every key reachable before its door, no spawn
  inside a wall.
- Bots: walk a route of room exits; fight the nearest enemy; fetch a key.
- Sims: walls stop movement, a door needs its key, an enemy hit costs
  health, the boss room locks and opens.
- Bench: the busiest room with every enemy awake.

## Sketch: a one-screen game (fishing, puzzles, cards)

The fishing example ("rare fish only bite at dusk") or any single-screen
game built on states and timing.

- Genre modules: a state machine for the round (cast, wait, bite, reel,
  catch or lose); a clock (time of day as frames, so shots are
  reproducible); seeded tables (which fish bites where and when, with
  chances).
- World: casting distance from how long A is held; a bite window in
  frames, harder for rare fish; reeling as a timing or tension meter;
  a catch log; the clock driving light and which fish can bite.
- Snapshot: state, clock, cast distance, tension, current fish, the log.
- Checks: every fish in the tables can bite in some hour and place; the
  chances add up; the rarest fish is catchable within a session's length.
- Bots: cast, wait for the bite, react within the window; one that is
  always late.
- Sims: a late press loses the fish, a dusk session can catch the rare
  fish, the log keeps catches.
- Bench: the busiest moment (dusk sky, water animation, particles).

## Checklist for any genre

- [ ] Genre modules pure, unit tested, no game content inside.
- [ ] Every rule has a sim; reactive parts have bots.
- [ ] Content rules are in `check.lua` when sims cannot cover every level.
- [ ] The snapshot holds everything sims, bots and checks read.
- [ ] Scenes for every state worth a look; bench cases for the heaviest.
- [ ] Tunables in `src/game/config.lua`, text in `src/game/strings.lua`.
- [ ] The `CLAUDE.md` game section names the modules and what they own.
