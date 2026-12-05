---
name: perf
description: Measures every bench case of the game against the handheld's budget (on the Mac, and on the handheld when it is set up), shows one table, names the worst case and, when something is over, finds why and proposes fixes. Use as /perf or when the game stutters or loads slowly.
---

# /perf

Budget (`src/config.lua`, `config.budget`), measured on the RG35XX SP:
average frame 12 ms, p95 14 ms, 40 draw calls, and CPU time (update and
draw up to the present) 6 ms average, 7 ms p95. The CPU budget is half
the frame budget because the slowest supported chip (RK3326, RG351
series) is estimated at about twice as slow on the CPU as the SP's H700;
the GPU is the same class. The Mac is about 4x faster than the handheld
in frame time, so on the Mac an average above 3 ms or a p95 above 3.5 ms
is already a warning.

## 1. Measure on the Mac

1. Case names: `"$LOVE_BIN" . --bench list` (LOVE_BIN as in the
   Makefile, default `/Applications/love.app/Contents/MacOS/love`).
2. Each case in its own process: `make bench CASE=<name>` (in one process
   every case after the first reads about 3.3 ms high).
3. Read `out/bench-<case>.json`: `frameMsAvg`, `frameMsP95`,
   `frameMsMax`, `drawCallsMax`, `cpuMsAvg`, `cpuMsP95`, `pass`. The bench log line also prints
   `Game.load` time.

## 2. Measure on the handheld (when set up)

`make doctor` shows whether the handheld answers. If so, offer
`make device-bench` (all cases, or `CASE=<name>`): it deploys, and the
person starts "<title> Bench" from the Ports list; the results arrive in
`out/device-bench-<case>.json`. On the SP every case reads at least about
8.7 ms average: that is the floor presenting a frame sets with vsync off,
not the game's cost; differences above it are what count, and the CPU
time shows the game's own share. On the SP the CPU time is about 25x
the Mac's (the graphics driver's work counts into the draw). Without the
handheld, say the Mac numbers are an estimate.

## 3. Report

One table: case, avg, p95, max, CPU avg and p95, draws for the Mac (and
the handheld),
each against the budget, the worst case named, `Game.load` time (on the
handheld about ten times the Mac's; above 3 s the start feels slow).
Within budget: say so in one line and stop.

## 4. Over budget: find why

Look in this order and measure after each change:

1. Draw calls: everything from the one atlas, static parts in a
   `SpriteBatch` built once, only visible chunks drawn, no `setColor` or
   canvas switch per sprite, text drawn once per frame per block.
2. Per-frame allocations in hot paths: tables, closures or strings
   created inside `step` or `draw` (snapshot excepted, it runs headless);
   preallocate pools (particles, enemies) and reuse.
3. Work per frame: loops over every entity or tile where only nearby ones
   matter (index by column or cell), repeated lookups, math on every
   pixel in Lua.
4. Load time: art and sounds built in `Game.load`; music loops already
   render in the background; large grids or many sound layers cost
   seconds on the handheld.

Show what was found and the proposed fixes, apply on their OK (in
autonomous mode apply), re-run the case, then `make check`. A new top row
in `docs/progress.md` with the before and after numbers.
