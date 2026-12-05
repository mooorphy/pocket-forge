---
name: new-game
description: Turns this pocket-forge repo into a new game from a one-line pitch. Checks the pitch against what the handheld can do, grills the idea in 3 to 5 short rounds, writes docs/game.md and the game's milestones, moves the demo to examples/, installs the skeleton with the chosen palette and fills the AGENTS.md game section. Use as /new-game "<pitch>".
disable-model-invocation: true
---

# /new-game

Pitch: $ARGUMENTS

(In an agent that does not fill in `$ARGUMENTS`, the pitch is what the
person wrote with the skill. Run this skill only when the person asks for
it, never on your own.)

The person is usually not a programmer: they judge the game by playing
it, the agent writes all code. Talk plainly, in the language they write in.
Code, docs and comments stay English; in-game text is the language the
grill settles.

## 1. Preconditions

1. `make doctor`. A FAIL under "This computer": stop and tell them to run
   `/setup` first. Handheld lines do not matter here.
2. `git status --porcelain` must be empty. Otherwise list the changed
   files and ask whether to commit them first (their yes covers that one
   commit) or stop.
3. `examples/` already holds a game, or `src/game/meta.lua` is not
   Lumen's (`id = "lumen"`): a game was set up before. Say which one is in
   `src/game/` and ask whether to move it to `examples/<id>/` and start
   over. No: stop.
4. No pitch: ask for one sentence about the game.

## 2. Feasibility gate

Read `references/feasibility.md` and hold the pitch against it before
asking anything. Parts that cannot work (3D, online play, a recreation
of an existing game, ...) are not refused silently: name each one, say
why in one sentence, and make the nearest workable version the
recommended answer of the first grill round. The rest of the grill builds
on what they choose.

## 2b. Welcome (its own message)

Text in the same response as an `AskUserQuestion` call is not shown, so
the welcome is a response of its own, without any tool call, and ends
the turn. In a few short lines:

- The pitch back in one sentence, and the feasibility result: it fits as
  it is, or what has to change and why (one line each).
- What comes next: 3 to 5 short rounds of up to 4 questions, each with a
  recommended answer marked; then a summary of the game to approve.
  Nothing in the repo changes before that OK.
- How to answer: "go" to start the questions, or "you decide" to take
  every recommendation and go straight to the summary.

Wait for their reply before the first round.

## 3. Grill

`references/grill.md` has the rounds, the questions and how to pick
recommended answers. The rules:

- `AskUserQuestion`, at most 4 questions per round, 3 to 5 rounds.
  Without that tool: the same round as a numbered list, each question
  with lettered options, the recommended one first; they answer with
  e.g. "1a 2b 3a".
- Every question has a recommended option, listed first and marked
  "(Recommended)", fitted to the pitch, never generic. Choosing all
  recommendations must give a good game.
- The dialog is all the person sees of that response: put the context
  each question needs into its text and option descriptions. Context too
  long for that (the preset sheets) goes in a message of its own that
  ends the turn before the round.
- "You decide" or "accept all" (now or in any round): take every
  recommendation from there on, then show the summary (step 4).
- Before the look round, run `make shot SCENE=presets`, Read the four
  `out/shots/presets_<name>@3x.png` sheets, and in a message of its own
  describe each in a line and give the PNGs' full paths so they can look;
  the round follows their reply.

## 4. Spec

Write `docs/game.md` from `templates/game.md`, filled from the answers,
and a milestone plan of 3 to 5 milestones (see `references/grill.md`,
"Milestone cut"). Show both as a short summary (pitch, loop, controls,
structure, look, sound, title, autonomy, one line per milestone) and ask
for an OK. Changes: apply, show again. Only on their OK go on.

## 5. Set up the repo

In this order, after their OK:

1. `sh tools/examples.sh move`: the demo goes to `examples/<id>/`, the
   skeleton into `src/game/` and `tests/`, a placeholder game section into
   `AGENTS.md`.
2. `src/game/meta.lua`: `id` (lower case, digits and `-`, from the
   title), `title`, `desc` (one or two sentences), `genres` (PortMaster
   genres: action, adventure, arcade, casino/card, fps, platformer,
   puzzle, racing, rhythm, rpg, simulation, sports, strategy, visual
   novel, other).
3. `src/game/palette.lua`: Read `presets/palettes/<chosen>.lua` and Write
   it there unchanged. Custom palette: write the preset roles
   (`presets/roles.lua`) with the colours they described, ramps dark to
   light, then `make shot SCENE=palette`, Read the PNG, show it and ask
   before going on.
4. `src/game/strings.lua`: `title` in capitals in the game's language.
5. `docs/milestones/m1.md` to `m<n>.md` from `templates/milestone.md`.
6. `docs/progress.md` from `templates/progress.md`, first row "Spec".
7. The `AGENTS.md` game section (between `<!-- game:start -->` and
   `<!-- game:end -->`) from `templates/game-section.md`.
8. `make check` (in Claude Code the stop hook runs it too) must pass; `make shot`, Read
   `out/shots/title@3x.png`: the title shows in the new palette.

Use Write and Edit for every file (the hooks format and lint what they
write); only the move script and `make` run in the shell.

## 6. Commit offer

Ask: "Save this state as a commit? It is your undo point." On yes, stage
the paths `git status --porcelain` lists, by name, and commit with
`<Title>: spec, milestones and skeleton`. Never push. In autonomous mode
commit without asking.

## 7. Next

- Check-in mode: tell them the game is set up, `make run` shows the
  skeleton, and `/milestone 1` builds the first milestone.
- Autonomous mode: say it starts now and how to stop it (Esc), then
  follow `.claude/skills/milestone/SKILL.md` for milestone 1.
