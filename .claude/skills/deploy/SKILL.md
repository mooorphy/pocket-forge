---
name: deploy
description: Puts the game on the handheld's Ports list over Wi-Fi (or onto its SD card in the Mac), builds the install zip to share it, explains how to start it, and reads the game's log from the handheld afterwards.
disable-model-invocation: true
---

# /deploy

Run this skill only when the person asks for it, never on your own. Talk
plainly, in the person's language. The handheld setup lives in
`tools/device.env` (gitignored); never copy its values into tracked files.

## 1. Ready?

- No `tools/device.env`: the handheld is not set up yet. Follow
  `.claude/skills/setup/SKILL.md` from step 7 (the handheld part), then
  come back here.
- `make check` must pass first: a broken game on the handheld is harder
  to read than on the Mac.
- How: over Wi-Fi (default) or the SD card. If they say the card is in
  the Mac, use `TARGET=sd`.
- To give the game to a friend: `make zip` builds `dist/<id>.zip`. The
  friend copies it into `ports/autoinstall/` on their card's games
  partition (on muOS the first partition's `ports/`) and opens
  PortMaster once; it installs the game with its cover.

## 2. Copy

- Wi-Fi: `make deploy`. It builds `dist/game.love`, the port and the
  cover, finds the firmware and copies them over SSH in a few seconds.
- SD card: `make deploy TARGET=sd` copies onto the card at `SD_MOUNT` and
  ejects it; they put the card back into the handheld.
- First time on Knulli, ROCKNIX or ArkOS: `make zip-install` instead, then
  they open PortMaster once. Only PortMaster's install puts the cover into
  EmulationStation's list; later `make deploy` runs update the game.

The first line names the firmware and the folder it found. Failures name
their cause (handheld off or asleep, not on Wi-Fi, SSH off (ArkOS turns it
off at every reboot), the macOS Local Network permission for the terminal
app, card not mounted, a firmware pocket-forge does not know); fix that
with them, or hand over to `/setup` step 8.

## 3. Play

Tell them:

- Start the game from the Ports list on the handheld (starting it from
  the Mac over SSH does not work: the firmware owns the screen).
- muOS: a new or changed cover shows only after a reboot (muOS keeps
  covers in memory). Knulli: a game missing from the list shows after
  Start > Game settings > Update gamelists.
- Quit with the pause menu (if the game has Quit) or Select+Start.

## 4. Log

When they have played: `make device-logs` (`TARGET=sd` with the card in
the Mac again). Read `log.txt`: the startup lines (firmware, device, LÖVE
version, screen and scale, load time, first frame) and any `Error` with
its traceback. Errors: find the cause in the code, reproduce it with a sim
or unit test, fix it, and offer `/deploy` again. Otherwise say it ran
clean and how long it took to start.

On a firmware or handheld other than muOS on the RG35XX SP, the run is a
first report: note the firmware, device, scale and any problem in
`CHANGELOG.md` (lessons) and tell them the README's device table can say
it works there.

A milestone marked "waiting for the handheld" (`docs/progress.md`): after
the first successful deploy, run its waiting items (the run on the
handheld, `make device-bench`) and close it as `/milestone` describes.

Feedback on how it played goes through `/playtest`.
