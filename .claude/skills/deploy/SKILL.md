---
name: deploy
description: Puts the game on the RG35XX SP's Ports list over Wi-Fi (or onto its SD card in the Mac), explains how to start it, and reads the game's log from the handheld afterwards.
disable-model-invocation: true
---

# /deploy

Talk plainly, in the person's language. The handheld setup lives in
`tools/device.env` (gitignored); never copy its values into tracked files.

## 1. Ready?

- No `tools/device.env`: the handheld is not set up yet. Follow
  `.claude/skills/setup/SKILL.md` from step 7 (the handheld part), then
  come back here.
- `make check` must pass first: a broken game on the handheld is harder
  to read than on the Mac.
- How: over Wi-Fi (default) or the SD card. If they say the card is in
  the Mac, use `TARGET=sd`.

## 2. Copy

- Wi-Fi: `make deploy`. It builds `dist/game.love`, the port and the
  Ports list cover, and copies them over SSH in a few seconds.
- SD card: `make deploy TARGET=sd` copies onto the card at `SD_MOUNT` and
  ejects it; they put the card back into the handheld.

Failures name their cause (handheld off or asleep, not on Wi-Fi, SSH off,
the macOS Local Network permission for the terminal app, card not
mounted); fix that with them, or hand over to `/setup` step 8.

## 3. Play

Tell them:

- Start the game from the Ports list on the handheld (starting it from
  the Mac over SSH does not work: muOS owns the screen).
- A new or changed cover shows only after a reboot of the handheld (muOS
  keeps covers in memory).
- Quit with the pause menu (if the game has Quit) or Select+Start.

## 4. Log

When they have played: `make device-logs` (`TARGET=sd` with the card in
the Mac again). Read `log.txt`: the startup lines (muOS and LÖVE version,
load time, first frame) and any `Error` with its traceback. Errors: find
the cause in the code, reproduce it with a sim or unit test, fix it, and
offer `/deploy` again. Otherwise say it ran clean and how long it took to
start.

A milestone marked "waiting for the handheld" (`docs/progress.md`): after
the first successful deploy, run its waiting items (the run on the
handheld, `make device-bench`) and close it as `/milestone` describes.

Feedback on how it played goes through `/playtest`.
