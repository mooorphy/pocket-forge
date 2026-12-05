---
name: milestone
description: Builds one milestone of the game from docs/milestones/m<n>.md (default the next one not done), under the definition of done in AGENTS.md, then either stops for a check-in (screenshots, a make run line, one question) or, in autonomous mode, commits and goes on. Use as /milestone <n> or when asked to build the next milestone.
---

# /milestone

Milestone: $ARGUMENTS (empty: the first one `docs/progress.md` does not
list as done). In an agent that does not fill in `$ARGUMENTS`, the
milestone is the number the person named with the skill.

The person judges by playing, the agent writes all code. Talk plainly, in
the language they write in; code and docs stay English.

## 1. Preconditions

1. `make doctor`: a FAIL under "This computer" means `/setup` first.
2. `docs/game.md` and `docs/milestones/m<n>.md` exist; otherwise
   `/new-game` has not run. An earlier milestone not done: say so and ask
   whether to build that one first.
3. `git status --porcelain` empty, or ask whether to commit the changes
   first (one yes, one commit) so this milestone has its own undo point.

## 2. Read

`AGENTS.md` (engine rules and the game section), `docs/game.md`,
`docs/milestones/m<n>.md`, the top of `docs/progress.md`,
`docs/contract.md`. New gameplay a genre needs: `docs/adding-a-genre.md`,
and `examples/lumen/` for working patterns (bots, checks, light, menus,
saves, music). Copy from the example freely; never require it.

## 3. Plan

Write a short "## Plan" into the milestone file (3 to 8 steps, each
ending green) and set its status to "in progress". Ask only when the
spec leaves a decision open that changes what the person will see or
feel; then one question (or one `AskUserQuestion` round for several;
without that tool, a numbered list of questions with lettered options),
recommended answer first. In autonomous mode decide with the spec's
spirit and note the decision in the milestone file instead.

## 4. Build

Step by step, each under the definition of done in `AGENTS.md`:

- Pure rules in `src/game/` (no `love`; only `view.lua`, `view/`,
  `screens.lua`, `cover.lua` draw), tunables in `src/game/config.lua`,
  text in `src/game/strings.lua`, sounds in `sounds.lua`, music in
  `songs.lua`. New actions are appended to `Game.actions`, never
  reordered (replays depend on the order).
- Every rule gets a sim in `tests/sim/`; reactive situations get a bot
  that reads the snapshot (`tests/sim/lib/bots.lua`). Unit tests for pure
  modules in `tests/unit/game/`.
- Content rules a sim cannot cover for every level go into
  `src/game/check.lua`.
- `make check` after each step (the stop hook runs it too).
- Replays in `tests/replays/` that fail because gameplay changed on
  purpose: name them and ask whether to delete them or record new ones
  (only the person can record: F5 in `make run`).

## 5. Look, measure, record

1. `make shot` and Read every new or changed scene's `@3x.png`. Fix what
   looks wrong (unreadable text, wrong layer order, colours off the
   palette, things off screen) before anyone sees it.
2. Each bench case on its own: `make bench CASE=<name>` (running all cases
   in one process inflates every case after the first). The desktop is
   about 4x faster than the handheld: a desktop average above 3 ms or p95
   above 3.5 ms is a warning, over budget is a failure. Fix or run
   `/perf`.
3. Update the milestone file (status done, a "Built" list with every
   deviation from the plan and why), a new top row in `docs/progress.md`,
   and the `AGENTS.md` game section (state line, modules, dev opts, sims).

## 5b. The handheld milestone without a handheld

The milestone that puts the game on the handheld (cover, deploy, a run
and a bench on the device) needs the handheld. `make doctor`'s handheld
section says "not set up yet", or the person says they have none yet:

1. Build everything the Mac can check: the cover (`Game.catalogue`,
   `make catalogue`, Read `dist/port/<id>/cover.png` and
   `screenshot.png`), the port (`make zip`: `dist/<id>.zip` with the
   launcher, `port.json` and `gameinfo.xml` filled), and `/perf` on the
   Mac.
2. In the milestone file, list the device items (deploy, the run on the
   handheld, `make device-bench`) under "Waiting for the handheld" and
   leave the status "waiting for the handheld", not done. Same in
   `docs/progress.md` and the `AGENTS.md` state line.
3. Tell them the game is complete on the Mac, and that when the handheld
   arrives `/setup` (its handheld part) and then `/deploy` finish this
   milestone; the agent then runs the waiting items and closes it.

In autonomous mode do steps 1 and 2 without asking, then end with step
3's message.

## 6. Check-in mode (default)

One message, then wait:

- What is new, in a few plain lines.
- The screenshots worth a look, as full paths to `out/shots/<scene>@3x.png`.
- "Try it:" with the exact `make run OPTS="..."` line that reaches the new
  part, and what to try.
- The milestone's check-in question.

Their feedback: work it in the way `/playtest` does (map each point to a
change, show the plan, apply, test). When they are happy: set the
milestone's status to done (check-in passed) in its file, its row in
`docs/progress.md` (with their verdict in their words and what changed
from the feedback) and the `AGENTS.md` state line, then offer the
commit ("Save this state as a commit? It is your undo point."), message
`<Title>: milestone <n>, <name>`, paths staged by name, never pushed.
Then: "next: `/milestone <n+1>`" or, after the last one, `/deploy` and a
full run on the handheld.

## 7. Autonomous mode

Chosen in the grill (`docs/game.md`, "How it is built"). After each
milestone: commit as above without asking, then the next milestone.
Stop and ask when:

- `make check` fails three times on the same problem;
- a decision changes what the person sees or feels and the spec does not
  cover it;
- a bench case stays over budget after one round of fixes;
- the last milestone is done: then a summary of all milestones, the
  screenshots worth a look, and how to play (`make run`, `/deploy`).

The milestone that puts the game on the handheld needs the person (the
Ports menu, a full run): in autonomous mode stop before it and say what
they do; without a handheld, follow 5b.
