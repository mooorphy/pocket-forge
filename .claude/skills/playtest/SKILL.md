---
name: playtest
description: Turns what the person noticed while playing (on the Mac or the handheld) into concrete changes - asks a few follow-ups, maps each point to a tunable, content, rule, look or sound change, shows the plan, applies it with a sim for every broken rule, re-checks. Use as /playtest or when someone describes how the game felt.
---

# /playtest

The person judges by playing; they say what felt off in their own words.
The agent finds where it lives and changes it. Talk plainly, in their
language.

## 1. Play

If they have not played yet, give them the line: `make run` (or with the
`OPTS` that reach the part in question, from the `AGENTS.md` game
section), or `/deploy` for the handheld. Tell them about two keys on the
Mac's keyboard (the handheld has neither):

- F5 records a replay: the game restarts the current part and records
  until F5 again or the run ends; it lands in `tests/replays/`. Good for
  "this exact moment went wrong".
- F1 shows frame time and draw calls (stutter, slowness).

Wait until they come back with what they noticed.

## 2. Understand

For each point, the agent needs where (level, screen, moment), what
happened, what they expected, and how often. Ask only what is missing:
one question in plain text, several in one `AskUserQuestion` round (at
most 4, a likely answer first; without that tool, a numbered list with
lettered options). A recording: `make shot
SCENE=replay:<file>:<frame>` shows any frame of it; Read the PNG.
On the handheld: `make device-logs` and look for errors first.

## 3. Map and plan

Each point goes to one of:

| Kind | Where |
|---|---|
| Feel (too fast, floaty, hard, unfair timing) | a tunable in `src/game/config.lua` |
| Content (a gap too wide, a level too long, too many enemies) | `src/game/levels/` or the game's content tables |
| A rule that did not hold (went through a wall, scored twice) | the world's rules, with a sim that reproduces it first |
| Look (cannot see X, hard to read) | `view.lua`, `art/`, the palette, `strings.lua` |
| Sound (too loud, missing, annoying) | `sounds.lua`, `songs.lua` |
| Crash or error | the log line, then the code; a sim or unit test that hits it |

Show the plan as a short list, point by point: "you said ... → I will
...". Small tunable changes may come with the expected effect in numbers
("jump 10% higher"). Apply on their OK.

## 4. Apply and check

- A rule that broke: write the sim that fails first, then fix until it
  passes.
- Tuning that changes gameplay: the sims and bots should still pass;
  when one fails because the game changed on purpose, adjust the sim and
  say so.
- Replays recorded before the fix show the old behaviour: they are a way
  to reproduce, not a regression test. After the fix, delete them or ask
  for a new recording of the fixed moment that ends in a clear state.
- `make check`, `make shot` for the touched scenes (Read them), the
  relevant bench case.
- A new top row in `docs/progress.md` ("Playtest: ...", each point and
  what changed).

## 5. Again

Tell them what to try now (the `make run` line, or `/deploy`), and offer
the commit when they are happy: "Save this state as a commit? It is your
undo point." Message `<Title>: playtest <short topic>`, paths staged by
name, never pushed.
