# Grill

Settle everything `templates/game.md` needs in 3 to 5 rounds of at most
4 questions. Rounds below are the default order; merge or skip what the
pitch already answers (a pitch that names the controls needs no controls
question). Every question: 2 to 4 options, the recommended one first with
"(Recommended)", each option's description says what it means for the
game in one or two sentences. The person can always type their own
answer. From round 2 on, the first question opens with the game so far
in one sentence ("Your game so far: ..."), since the dialog is all they
see.

## Picking the recommended answer

- Fit the pitch's mood and the person's words, not a generic default.
- Prefer the smaller game: fewer mechanics done well, a session of 5 to
  10 minutes, 3 to 5 levels or an endless mode with rising difficulty.
- Prefer what the engine already has: tile maps, a camera on both axes,
  procedural pixel art, synth sound, save of bests and settings, menus.
- Controls: A for the main action and confirm, B for the second action and
  back, Start for pause, D-pad to move. X, Y and Select only when needed.

## Round 1: the game

1. Core loop: what the player does over and over (two to three options
   that read the pitch differently, e.g. for a lighthouse keeper: "sweep
   the beam to guide ships past the rocks" / "steer one ship at a time
   through the bay" / "keep the lamp fuelled between storms").
2. The player character: who or what they play (a creature, a person, a
   vehicle, a cursor), with one trait that shows in play.
3. Structure: levels in order / rounds with a score / endless with rising
   difficulty / a small world with areas.
4. Win and lose: how a run ends well or badly (reach the end, a score, a
   catch list; lives, a timer, a health bar; or no losing, only better
   scores).

Feasibility steers from the gate go into this round first (they replace
one of the questions).

## Round 2: rules and feel

1. Controls on the buttons: a proposed action table as the recommended
   option (action, button, what it does), one alternative layout.
2. Difficulty: relaxed (no lives, forgiving) / balanced / hard (precise,
   few mistakes allowed). Recommended from the mood.
3. Session length: about 3 / 5 to 10 / 15 minutes for a run or a level.
4. The one twist that makes it this game (e.g. "the sea is dark" means
   rocks show only in the beam or a lightning flash, so the player
   remembers them): name it, offer two ways to make it play.

## Round 3: look and sound

Render and Read the preset sheets first (SKILL.md step 3).

1. Palette: always all four presets as options (night / dusk / meadow /
   ember, the best fit first and recommended), one line each on what it
   looks like and how it fits or not; never drop one for a poor fit.
   Custom goes through "Other" (they describe the colours or give hex
   codes).
2. Mood of the art: cute / moody / bright and bold / eerie, with what it
   means for characters and backgrounds.
3. Music: calm / upbeat / tense / none, with tempo and instruments in
   words (e.g. "slow triangle bass and a soft bell, 80 bpm").
4. In-game language: English (Recommended unless they write in another
   Latin-1 language, then that one) and the alternatives.

## Round 4: name and pace

1. Title: three title ideas that fit (short, ASCII-friendly, no existing
   game's name), plus their own via "Other".
2. How to build: with check-ins (Recommended: after each milestone the agent
   shows screenshots, they try `make run`, then say "next") / fully
   autonomous to the end (risky: no chance to steer until the end; the agent
   stops only on repeated failures or a decision the spec does not cover).
3. The milestone plan: the cut below as the recommended option, one
   alternative (fewer, larger milestones).

## Round 5 (only if needed)

Anything still open (a second character, a boss, an unlock, a story
frame). Skip it when the rest is clear.

## Milestone cut

3 to 5 milestones, each ending in something playable. Typical:

1. **Core loop**: the skeleton becomes the game's basic loop with
   placeholder shapes: move, the main action, the twist, win and lose.
   Sims for each rule, a bench case. The person plays it.
2. **Content**: the levels, rounds or areas; enemies or obstacles;
   pickups; the game's checks (`src/game/check.lua`) when content has
   rules a sim cannot cover.
3. **Look and sound**: art from the palette (one atlas), animation,
   particles, sound effects, music.
4. **Flow**: title, pause, win and game over screens, saves of bests and
   settings, credits.
5. **On the handheld**: the cover for the Ports menu (`Game.catalogue`),
   `/deploy`, `/perf` on the device, a full run on the handheld.

Merge 3 and 4 for a small game; split 2 for a larger one. Every milestone
names its sims, its shot scenes and its bench cases.
