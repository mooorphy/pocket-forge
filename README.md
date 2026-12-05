<h1 align="center">pocket-forge</h1>

<p align="center">
  <strong>Make your own small 2D game for an Anbernic handheld by talking to Claude Code.</strong><br>
  You describe the game and play it. Claude writes the code, draws the pixel art, composes the music<br>
  and puts the game on your handheld's Ports list.
</p>

<p align="center">
  <img alt="LÖVE 11.5" src="https://img.shields.io/badge/L%C3%96VE-11.5-e74a99">
  <img alt="Lua 5.1 / LuaJIT" src="https://img.shields.io/badge/Lua-5.1%20%2F%20LuaJIT-2c2d72">
  <img alt="PortMaster" src="https://img.shields.io/badge/PortMaster-port-5a9e4b">
  <img alt="Made with Claude Code" src="https://img.shields.io/badge/made%20with-Claude%20Code-d97757">
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-blue">
</p>

<p align="center">
  <img src="docs/images/lumen-title.png" width="400" alt="Lumen's title screen">
  <img src="docs/images/lumen-play.png" width="400" alt="Lumen, level 1">
  <br>
  <em>Lumen, the demo game that ships with the template.</em>
</p>

<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#features">Features</a> ·
  <a href="#supported-handhelds">Supported handhelds</a> ·
  <a href="#commands">Commands</a> ·
  <a href="#faq">FAQ</a>
</p>

> **Early version.** Tested on macOS with Claude Code and an RG35XX SP
> running muOS; everything else is built for but untested (see the tables
> below). Each part was tested as it was built, but no game other than a
> platformer has gone from `/new-game` to the handheld yet. If something
> breaks, or works on a setup marked untested,
> [open an issue](https://github.com/mooorphy/pocket-forge/issues).

---

## About

pocket-forge is a GitHub template for making small 2D games with
[Claude Code](https://claude.com/claude-code) that run on Anbernic
handhelds as [PortMaster](https://portmaster.games) ports. You do not
need to write code: you pitch an idea, answer a few questions, play each
milestone and say what you think. One game per repository.

It ships with **Lumen**, a small platformer, as the worked example: a
wisp-fox relights the lanterns of a night forest, three levels and a
two-phase boss.

## Features

- **From pitch to handheld**: `/new-game "your idea"` checks the idea
  against what the handheld can do, asks 3 to 5 short rounds of questions
  (each with a recommended answer) and plans the game as milestones.
- **Any 2D genre** on a small, genre-neutral engine: platformers,
  top-down games, puzzles, fishing, cards. A doc explains how new genres
  are added.
- **Everything generated in code**: pixel art from a palette, synthesized
  sound effects and chiptune music. No asset files to find or license.
- **Four palette presets** (night, dusk, meadow, ember) or your own.
- **Check-ins or autonomous**: Claude stops after every milestone with
  screenshots and a line to try it, or builds to the end on its own.
- **Tested by machines too**: every rule has a simulated play-through,
  content rules are checked for every level (Lumen proves each one can be
  finished), every frame is reproducible from a seed, and a benchmark
  keeps the game inside the handheld's budget.
- **One command to the handheld**: over Wi-Fi or onto the SD card, with
  a cover for the Ports list and the log read back.
- **Undo points**: Claude offers a git commit after every milestone and
  never pushes without your yes.

## Quick start

**You need** a computer (see below), a coding agent
([Claude Code](https://claude.com/claude-code) is the tested one) and, to
play on the go, a supported handheld with
[PortMaster](https://portmaster.games). You can start without the
handheld and play on the computer.

| Computer | Status |
|---|---|
| macOS | Tested |
| Linux (x86_64) | Tested headless: build, tests and checks in an Ubuntu container (`sh tools/linux-check.sh`); window, sound and deploy untested |
| Windows through WSL2 | Built for, untested |
| Windows without WSL2 | Not supported |

| Coding agent | Status |
|---|---|
| Claude Code | Tested. Skills start with `/<name>` |
| Codex | Built for, untested: reads `AGENTS.md` and the skills through `.agents/skills`; skills start with `$<name>` |

1. Click **Use this template** on GitHub, clone your copy and open your
   agent in the folder.
2. Set up the computer (and the handheld, when it is at hand):
   ```
   /setup
   ```
3. Play the demo (keyboard: arrows, X jumps, Z dashes, Enter pauses):
   ```
   make run
   ```
4. Start your own game:
   ```
   /new-game "a lighthouse keeper keeps ships off the rocks through a stormy night"
   ```
5. Build it milestone by milestone, play each one and say what you think:
   ```
   /milestone 1
   ```

## The skills

| Skill | What it does |
|---|---|
| `/setup` | Installs what the computer needs (tools, LÖVE 11.5, test tools), then Wi-Fi, SSH and a first install on the handheld. Re-runnable: it only fixes what `make doctor` reports. |
| `/new-game "<pitch>"` | Feasibility check, a short grill, the game's spec and 3 to 5 milestones; moves Lumen to `examples/lumen/` and sets the repo up for your game. |
| `/milestone <n>` | Builds one milestone, tests it, shows screenshots and a line to try it; or, in autonomous mode, goes on to the next. Without a handheld, the last milestone waits for one. |
| `/playtest` | Turns what felt off while playing, in your own words, into concrete changes. |
| `/deploy` | Puts the game on the handheld's Ports list and reads its log afterwards. |
| `/perf` | Measures the game against the handheld's frame budget and fixes what is over. |

## Supported handhelds

Every Linux Anbernic handheld that runs PortMaster ports is the target.
The game always draws at 213x160 and scales by whole numbers, so pixels
stay crisp on every screen.

| Handheld | Chip | Screen | Firmware | Status |
|---|---|---|---|---|
| RG35XX SP | H700 | 640x480 | muOS 2606 | Tested |
| RG35XX SP | H700 | 640x480 | Knulli, ROCKNIX | Built for, untested |
| RG35XX Plus, H, 2024; RG40XX H, V; RG28XX | H700 | 640x480 | muOS, Knulli, ROCKNIX | Built for, untested |
| RG34XX | H700 | 720x480 | muOS, Knulli, ROCKNIX | Built for, untested |
| RG CubeXX | H700 | 720x720 | muOS, Knulli, ROCKNIX | Built for, untested |
| RG353 series, RG ARC | RK3566 | 640x480 | ROCKNIX, ArkOS | Built for, untested |
| RG503 | RK3566 | 960x544 | ROCKNIX, ArkOS | Built for, untested |
| RG351P, M | RK3326 | 480x320 | ArkOS, ROCKNIX | Built for, untested |
| RG351V, MP | RK3326 | 640x480 | ArkOS, ROCKNIX | Built for, untested |
| Android models (RG405M, RG556, RG406V/H, RG Cube, ...) | | | Android | Not supported: PortMaster ports do not run on Android |

"Built for" means the game scales to that screen (`make shot SCREEN=all`
shows each one), deploy, `make doctor` and the install zip find that
firmware's folders, and the budget covers that chip, but nobody has run it
there yet. If you do,
[open an issue](https://github.com/mooorphy/pocket-forge/issues) with how
it went: the row then says "Tested".
3x on 640x480, 720x480, 720x720 and 960x544 (with black borders where the
screen is larger), 2x on 480x320. The computers and agents are listed
under Quick start.

To give your game to a friend, `make zip` builds `dist/<id>.zip`. They
copy it into `ports/autoinstall/` on their card's games partition and
open PortMaster once; it installs the game with its cover.

## Play in a browser

`make web-run` builds your game for the browser and plays it at
`http://127.0.0.1:8000/`: handy to show it to someone before it is on a
card. The game runs inside a drawn handheld; each button shows the key
that stands in for it and lights up when you press it, and a table next
to it lists what the buttons do in your game. On a phone or tablet, tap
the buttons (turn it sideways for a bigger screen). It uses
[love.js](https://github.com/2dengine/love.js), LÖVE 11.5 compiled for
the web (MIT), about 2 MB to download. Saves are gone after a reload,
and Quit starts the game anew (there is no Ports list to go back to).
Tested in Chromium, phones simulated; other browsers and real phones are
built for, untested.

To put it online, `make web` builds `dist/web/` (`make web BACK=/your/page/`
adds a "Back" link to the page you link it from). Upload that folder to a
web server that sends the headers in `dist/web/.htaccess` (Apache reads
the file itself): love.js needs `Cross-Origin-Opener-Policy`,
`Cross-Origin-Embedder-Policy` and, with a Content Security Policy,
`'unsafe-eval'`.

## Commands

You rarely need them directly; the skills run them for you.

| Command | What it does |
|---|---|
| `make run` | Play the game on the computer (`GAME=lumen` plays the demo after `/new-game`) |
| `make doctor` | Check the computer and the handheld, with a fix for each problem |
| `make check` | All tests and checks (Claude runs it after every change) |
| `make shot` | Screenshots of the game's scenes to `out/shots/` |
| `make bench` | Frame times against the handheld's budget |
| `make deploy` | Copy the game to the handheld (`TARGET=sd` for the SD card) |
| `make zip` | The install zip to share; `make zip-install` puts it into PortMaster's autoinstall on the handheld |
| `make device-logs` | The game's log from the handheld |
| `make remove-examples` | Delete `examples/` once you no longer need Lumen |
| `make web-run` | Play the game in a browser; `make web` builds the folder to upload |

## Project structure

```
src/core/       pure Lua engine core (timestep, input, sims, replays, synth, music, saves)
src/engine/     LÖVE side (rendering, audio, play, screenshot and bench modes)
src/game/       your game: it implements the contract in docs/contract.md
presets/        palette presets
examples/       Lumen, after /new-game moved it
tests/          unit tests, sim scenarios, replays
tools/          port, deploy, doctor, sound export
.claude/        the skills, hooks and settings Claude Code uses
.agents/skills  a link to .claude/skills for Codex
AGENTS.md       the rules the agent follows (CLAUDE.md imports it)
docs/           contract, adding a genre, your game's spec and milestones
```

## FAQ

**Do I need to know how to code?**
No. Claude writes all of it; you play, look at screenshots and say what
you think. Reading code is optional.

**What kind of game can I make?**
Small 2D games of any genre that are fun in 3 to 15 minute sessions:
buttons only, one player (or turns), no online play, no 3D. `/new-game`
tells you when an idea goes past that and suggests the nearest version
that works.

**Can I use my own art or music?**
Not yet: art is drawn in code from a palette and sound is synthesized.
You describe the look and the mood and Claude makes them.

**SSH says "No route to host".**
macOS blocks the terminal app from the local network. System Settings >
Privacy & Security > Local Network: switch on the app that runs Claude
Code, then restart it.

**macOS says love.app is damaged or cannot be opened.**
macOS quarantines downloads; `/setup` clears it
(`xattr -dr com.apple.quarantine /Applications/love.app`).

**The cover on the Ports list is old or missing.**
muOS keeps covers in memory; reboot the handheld. On Knulli, ROCKNIX and
ArkOS the cover comes with PortMaster's install: `make zip-install`, then
open PortMaster once.

**The game is not in the Ports list (Knulli).**
Start > Game settings > Update gamelists.

**SSH stopped working after a reboot (ArkOS).**
ArkOS turns SSH off at every reboot: Options > Enable Remote Services.

**`brew` is not found after installing Homebrew.**
Run the "Next steps" lines Homebrew printed, then open a new terminal.

**Something else is off.**
Run `make doctor`, or ask Claude.

## Under the hood

LÖVE 11.5 and Lua 5.1 / LuaJIT, 213x160 pixels scaled by whole numbers
(3x on a 640x480 screen), a fixed 60 steps per second, every run
reproducible from a seed. The budget, measured on the RG35XX SP, is 12 ms
per frame, 40 draw calls and 6 ms of CPU time: half the frame, because the
slowest supported chip (RK3326) is estimated at about twice as slow on the
CPU, with the same class of GPU.
`src/core/` and `src/engine/` know no genre; the game talks to them
through a small contract (`docs/contract.md`), and
`docs/adding-a-genre.md` explains how any 2D genre is built on it.
`AGENTS.md` holds the rules the coding agent follows (Claude Code reads
it through `CLAUDE.md`), `CHANGELOG.md` the changes
and lessons from the handheld, `docs/forge/` how pocket-forge itself was
built.

## License

Code under the MIT license (`LICENSE`). The Silkscreen font by Jason
Kottke is under the SIL Open Font License 1.1; see `CREDITS.md`.
