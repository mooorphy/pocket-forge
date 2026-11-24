# <Title>

The game's spec, written by `/new-game` from the grill on <date>. Change it
when a decision changes, and note why in `docs/progress.md`.

## Pitch

<The person's pitch, then the game in two or three sentences.>

## Core loop

<What the player does over and over, step by step.>

## The twist

<The one idea that makes this game this game, and how it plays.>

## Player

<Who or what they play, how it moves, its one trait that shows in play.>

## Controls

The order is the replay bitmask: append new actions, never reorder.

| Action | Button | What it does |
|---|---|---|
| left, right, up, down | D-pad | <...> |
| <action> | A | <...> |
| <action> | B | <...> |
| pause | Start | pause menu |

## Win and lose

<How a run ends well, how it ends badly, what happens then.>

## Structure and length

<Levels / rounds / endless / areas; how many; a run or level takes about
<n> minutes.>

## Difficulty

<Relaxed / balanced / hard, and what that means here (lives, timing
windows, checkpoints).>

## Look

- Palette: <preset> (`presets/palettes/<preset>.lua`, now
  `src/game/palette.lua`) or custom: <description>.
- Mood: <...>. Characters: <...>. Backgrounds: <...>.

## Sound

- Effects: <mood, which events make a sound>.
- Music: <mood, tempo, instruments; or none>.

## Language

In-game text in <language> (all of it in `src/game/strings.lua`;
Silkscreen covers Latin-1).

## Title

<Title> (port id `<id>`).

## How it is built

<Check-ins after every milestone | fully autonomous to the end>.
Milestones: `docs/milestones/m1.md` to `m<n>.md`.

## Steered away

<What the feasibility gate changed and why, or "nothing".>

## Out of scope

<What this game deliberately does not have.>
