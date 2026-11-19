# Progress

Maintained by Claude Code. Newest entries on top.

| Date | Milestone | Status | Notes |
|---|---|---|---|
| 2026-11-19 | M1: core, contract, tools | done (needs hand test) | Game contract (`docs/contract.md`, validated by `src/core/contract.lua` in every mode): `Game.actions` bound to physical buttons (keys derived from the gptokeyb mapping in `src/core/buttons.lua`), `new(seed, opts)`, `step`, `snapshot` (`frame`, `status`), `draw`, optional `load` and `recordOpts`, `scenes`, `bench`. Core (pure): timestep, rng, input state, buttons, replay codec with exact snapshot matching (subset and min/max for hand-written expects), runner, sim DSL (moved from tests into core), palette builder (moved to core instead of `render/` since it needs no LÖVE), synth, WAV. Engine: app (`--opt key=value`, `--seed`), merged keyboard/gamepad input, play (F1 overlay, F5 recording), sim, replay, shot (+ `replay:<file>:<frame>`), bench (`out/bench-<case>.json`, all cases in one run), screen, atlas, pixel, font, sfx. Stub game in `src/game/` (pure `world.lua`, `view.lua`). 36 unit tests (fake game for runner and contract, core isolation check), 4 sims, 1 hand-written replay. Bench desktop: avg 1.5 ms, p95 2.8 ms, 6 draws. Hooks verified (path guard blocks, lint errors reported). Not tested by hand yet: `make run` with keyboard, F1, F5 recording. |
