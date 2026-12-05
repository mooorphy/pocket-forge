# Changelog

What changed in the template, milestone by milestone, and what the
handheld taught along the way. Games made from the template are
independent copies; when a lesson here matters for yours, ask Claude to
port it by hand.

## M7: first public version (2026-12-05)

- Published as a GitHub template under the MIT license (`LICENSE`).
- The README says what is tested and how to report: GitHub issues.
- Not run before publishing: a non-platformer game from `/new-game` to
  the handheld, and `/setup` on a fresh Mac since M4. Reports from use
  stand in for it.

## M6: platforms and agents (2026-12-05)

- `AGENTS.md` holds the project rules for every coding agent; Claude Code
  reads it through `CLAUDE.md` (`@AGENTS.md` plus its own notes).
  Upgrading a game made before M6: move its game section from `CLAUDE.md`
  into `AGENTS.md` (ask the agent).
- Codex: reads `AGENTS.md`, finds the skills through `.agents/skills` (a
  link to `.claude/skills`); skills have plain fallbacks where they used
  Claude Code features. Built for, untested.
- Linux (x86_64): `/setup`, `make doctor`, the Makefile and deploy know
  it; LÖVE 11.5 from its AppImage, extracted. `sh tools/linux-check.sh`
  runs the whole check in an Ubuntu container (needs Docker): tested
  headless. Windows through WSL2: built for, untested.
- Lesson: on Linux, luarocks picks the system's Lua 5.1 as the
  interpreter, so luacheck and busted run without LuaJIT's `bit`;
  `make rocks` writes `.rocks/config.lua` naming `luajit`.
- Lesson: LÖVE's AppImage does not start under emulated x86_64 (Docker on
  Apple silicon) until bytes 8 to 10 of its header are zeroed.

## M5: devices (2026-12-05)

- Built for every Linux Anbernic handheld with PortMaster on muOS,
  Knulli, ROCKNIX and ArkOS; tested on the RG35XX SP with muOS only (the
  README's device table).
- The game fills any handheld screen with whole-number scaling and black
  borders; `make shot SCREEN=<w>x<h>|all` shows it as each screen would.
- The bench reports CPU time next to the frame time; its budget (6 ms
  average) is half the frame budget, for the slower RK3326 chip.
- `/setup` and `/deploy` cover each firmware's SSH switch, login and
  where the game shows up.
- `make port` writes PortMaster's own layout; `make zip` builds the
  install zip (copy it into PortMaster's `autoinstall` folder, or share
  it); `make zip-install` puts it there on the handheld.
- Deploy, logs, bench and `make doctor` find the firmware (muOS, Knulli,
  ROCKNIX, ArkOS) and its folders by themselves.
- Lesson: LÖVE 11.5 ships inside PortMaster. A port that lists
  `love_11.5` under `runtime` in `port.json` makes PortMaster look for a
  downloadable runtime and log "Unknown runtime love_11.5.squashfs" on
  install; leave `runtime` empty.
- Lesson: on muOS, PortMaster's install also writes `<title>-pre.png`
  next to the catalogue art; the cover still shows.

## M4: friend journey (2026-11-24)

- Skills for the whole journey: `/setup`, `/new-game`, `/milestone`,
  `/playtest`, `/perf`, `/deploy`.
- `make doctor`: checks the Mac and the handheld, each problem with its
  fix.
- `/new-game` moves the demo to `examples/lumen/` and installs a minimal
  game skeleton; `make run GAME=lumen` still plays the demo,
  `make remove-examples` deletes it.
- Four palette presets (night, dusk, meadow, ember) on one shared role
  set; `make shot SCENE=presets` and `SCENE=palette` draw their sheets.
- `docs/adding-a-genre.md`, this changelog, the README; the template's
  own build history moved to `docs/forge/`.
- Without a handheld, every milestone but the one for the handheld runs
  on the Mac; that one waits until `/setup` and `/deploy` can finish it.
- Next: M5 brings every Linux Anbernic handheld with PortMaster (muOS,
  Knulli, ROCKNIX, ArkOS); today only the RG35XX SP is tested.

## M3: device (2026-11-23)

- PortMaster port from `src/game/meta.lua` (`make port`), the Ports list
  cover from the game (`Game.catalogue`, `make catalogue`).
- `make deploy` over Wi-Fi SSH or to the SD card, `make device-logs`,
  `make device-bench` (each case in its own process on the handheld).
- muOS sleep handling, a startup log on the device, Quit in the demo's
  pause menu.

## M2: Lumen (2026-11-23)

- The demo: a platformer with one creature, three levels, a two-phase
  boss, light map, ambient particles, title, prologue, pause, saves,
  sound effects and music, all generated in code.
- Engine: saves, volume, synthesized music and ambience, sprite kit, UI
  widgets and fades; the reachability check for platformer levels.

## M1: core and contract (2026-11-19)

- The game contract and the tools on it: play with replay recording,
  sims, replays, screenshots, benchmark, `make check` with hooks.

## Device lessons (RG35XX SP, muOS 2606)

- LÖVE 11.5 from PortMaster's `love_11.5` runtime, OpenGL ES 3.2 on the
  Mali-G31; the game starts in about 1.7 s (`Game.load` about 1.6 s,
  roughly ten times the Mac).
- Input arrives twice, as gamepad events and as gptokeyb keys, within a
  millisecond; the engine merges them per frame. Start arrives only as
  the gamepad button.
- muOS sleep keeps the game running at full speed with the screen off:
  the engine polls `/run/muos/recent_wake`, pauses the game and its
  audio, and treats a wall-clock gap as a wake. Audio left running makes
  odd noises after a wake.
- With vsync off, every bench case on the handheld reads about 8.7 ms
  average: that is the floor of presenting a frame, not the game's cost.
- muOS keeps Ports list covers in memory: a new cover shows after a
  reboot.
- Starting a game over SSH does not work (the muOS frontend owns the
  screen); start it from the Ports list.
- The handheld has no `scp`; deploys use rsync.
- macOS blocks local network access per app: SSH fails with "No route to
  host" until the terminal app has the Local Network permission.
