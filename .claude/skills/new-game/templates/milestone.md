# Milestone <n>: <name>

Status: planned.

## Goal

<What the person can do and see when this milestone is done, in two or
three sentences.>

## Deliverables

- <Module or content, what it does; pure logic in `src/game/` (no `love`),
  drawing in `view.lua`, `view/`, `screens.lua`, `cover.lua`; tunables in
  `src/game/config.lua`, text in `src/game/strings.lua`.>
- Snapshot fields the sims and bots need: <...>.
- Dev opts to reach the new part quickly (`make run OPTS="..."`): <...>.
  (The seed is not an opt: `make run SEED=n`, `seed` in scenes and sims.)

## Tests

- Unit (`tests/unit/game/`): <rules worth a unit test>.
- Sims (`tests/sim/`): <one per rule: name, what it proves>.
- Shot scenes (`Game.scenes`): <names, what each shows>.
- Bench cases (`Game.bench`): <name, what the sweep drives>.
- Game checks (`src/game/check.lua`): <content rules, or none>.

## Done when

1. `make check` passes.
2. The sims above exist and pass; replays re-recorded if gameplay changed
   on purpose.
3. `make shot` reviewed: <what the screenshots must show>.
4. `make bench` within budget.
5. `docs/progress.md` and the `AGENTS.md` game section updated.

## Check-in

<What the person tries: the `make run` line, what to look for, the
question the agent asks ("does the jump feel right?").>
