# pocket-forge

Make your own small 2D game for the **Anbernic RG35XX SP** handheld by
talking to Claude Code. You describe the game and play it; Claude writes
all the code, the art (pixel art drawn in code), the sounds and the music,
and puts the game on the handheld's Ports list.

It ships with **Lumen**, a small platformer, as the worked example: a
wisp-fox relights the lanterns of a night forest, three levels and a
boss.

![Lumen's title screen](docs/images/lumen-title.png)
![Lumen, level 1](docs/images/lumen-play.png)

## What you need

- A Mac (macOS). Linux works best-effort; Windows is not supported.
- [Claude Code](https://claude.com/claude-code).
- An Anbernic RG35XX SP with muOS (tested with 2606) and PortMaster. You
  can start without it and play on the Mac first. Other H700 handhelds
  (RG35XX 2024, Plus, H, 40XX) probably work but are untested.

## Your journey

1. On GitHub, click **Use this template** to get your own copy, clone it,
   and open Claude Code in the folder.
2. **`/setup`**: installs what the Mac needs (Homebrew tools, LÖVE 11.5,
   the test tools) and, when the handheld is at hand, sets up Wi-Fi and
   SSH and puts Lumen on it. Run it again any time; it only fixes what is
   missing.
3. Try the demo: `make run` (keyboard: arrows, X jumps, Z dashes, Enter
   pauses).
4. **`/new-game "a fishing game where the rare fish only bite at dusk"`**:
   Claude checks the idea against what the handheld can do, asks a few
   short rounds of questions (each with a recommended answer; "you
   decide" picks them all), writes the game's plan as 3 to 5 milestones,
   and sets the repo up for your game. Lumen moves to `examples/lumen/`.
   You also choose how it is built: with a check-in after every
   milestone, or fully on its own (risky: you cannot steer until the
   end).
5. **`/milestone 1`**, then 2, 3, ...: Claude builds a milestone, tests
   it, shows screenshots and gives you a line to try it. Say what you
   think, then go on.
6. **`/playtest`**: tell Claude what felt off while playing, in your own
   words; it finds where that lives and changes it.
7. **`/deploy`**: your game on the handheld's Ports list.
8. **`/perf`**: checks the game stays smooth on the handheld.

At the end of `/new-game` and each milestone Claude offers to save the
state as a git commit: your undo point. Nothing is ever pushed without
your yes.

## Commands

You rarely need them directly; the skills run them for you.

| Command | What it does |
|---|---|
| `make run` | Play the game on the Mac |
| `make run GAME=lumen` | Play the demo after `/new-game` moved it |
| `make doctor` | Check the Mac and the handheld, with a fix for each problem |
| `make check` | All tests (Claude runs it after every change) |
| `make shot` | Screenshots of the game's scenes to `out/shots/` |
| `make deploy` | Copy the game to the handheld (`TARGET=sd` for the SD card) |
| `make device-logs` | The game's log from the handheld |
| `make remove-examples` | Delete `examples/` once you no longer need Lumen |

## Troubleshooting

- **SSH says "No route to host"**: macOS blocks the terminal app from
  the local network. System Settings > Privacy & Security > Local
  Network: switch on the app that runs Claude Code, then restart it.
- **"love.app is damaged" or cannot be opened**: macOS quarantines
  downloads; `/setup` clears it (`xattr -dr com.apple.quarantine
  /Applications/love.app`).
- **The cover on the Ports list is old or missing**: muOS keeps covers
  in memory; reboot the handheld.
- **`brew` not found after installing Homebrew**: run the "Next steps"
  lines Homebrew printed, then open a new terminal.
- **Anything else**: `make doctor`, or ask Claude.

## Under the hood

- LÖVE 11.5 (Lua), 213x160 pixels scaled 3x, a fixed 60 frames per
  second, every game reproducible from a seed. Budgets for the handheld:
  12 ms per frame, 40 draw calls.
- `src/core/` and `src/engine/` are genre-neutral; the game lives in
  `src/game/` and talks to the engine through a small contract
  (`docs/contract.md`). `docs/adding-a-genre.md` explains how a game of
  any 2D genre is built on it.
- `CLAUDE.md` holds the rules Claude follows; `docs/forge/` is how
  pocket-forge itself was built; `CHANGELOG.md` lists changes and lessons
  learned on the device.

## Credits and license

Code under the MIT license (`LICENSE`). The Silkscreen font is under the
SIL Open Font License 1.1; see `CREDITS.md`.
