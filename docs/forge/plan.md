# Plan

pocket-forge is a public GitHub template repo for making small 2D games with
Claude Code that run on an Anbernic RG35XX SP handheld. It is extracted once
from a private predecessor game (LÖVE 11.5 / Lua platformer) that already runs
on the device. Settled on 2026-11-19.

Predecessor details (source path, file inventory, names that must never appear
here) live in `docs/local/predecessor.md`. That file is excluded from git via
`.git/info/exclude` and never committed.

## Goal

A friend clicks "Use this template", opens Claude Code and runs
`/new-game "a lighthouse keeper keeps ships off the rocks through a stormy night"`
(until 2026-11-24 the example was a fishing game at dusk). A short
grill refines the idea, Claude builds the game milestone by milestone, and the
result runs on an RG35XX SP from the Ports menu. A demo game, **Lumen**, ships
as the worked example.

## Decisions

| # | Topic | Decision |
|---|---|---|
| 1 | Repo model | GitHub template repo, one game per repo. Friend uses "Use this template", opens Claude Code, runs `/new-game`. |
| 2 | Genre scope | Any 2D genre on a genre-neutral shared core. The demo platformer is one example; other genres get new gameplay modules on the same core, guided by a doc on adding a genre. |
| 3 | Audience | Non-coders with a coding agent and a Linux Anbernic handheld (decision 4). Computers: macOS and Linux first-class, Windows through WSL2 best-effort, native Windows unsupported. Agents: Claude Code is the tested path; Codex and Gemini CLI best-effort through the shared skills and `AGENTS.md`, each called supported only after one dry run. The agent does all coding; friends judge by playing. (Changed 2026-11-24: was macOS first-class with Claude Code only; the work is milestone M6. Changed 2026-12-05 with the shrunk M6: macOS tested, Linux tested headless, WSL2 built for and untested; Claude Code tested, Codex built for and untested, Gemini CLI dropped.) |
| 4 | Device scope | Every Linux Anbernic handheld that runs PortMaster ports: the H700 family (RG35XX Plus, H, SP, 2024, RG40XX H and V, RG28XX, RG34XX, RG CubeXX), RK3566 (RG353 series, RG503, RG ARC) and RK3326 (RG351 series), on muOS, Knulli, ROCKNIX and ArkOS. The game stays 213x160, scaled by whole numbers with black borders on any screen; the budget is set by the slowest chip (RK3326); no per-device code paths. Deploy finds the firmware over SSH and uses its ports folder; covers in PortMaster's format plus muOS's catalogue; sleep by wall-clock gap everywhere, muOS's marker on top. Tested on the RG35XX SP (muOS); every other device is "built for, untested" until someone reports it working. Android-only models (RG405M, RG556, RG406V and H, RG Cube, ...) are unsupported: PortMaster ports do not run there. (Changed 2026-11-24: was the SP guaranteed, other H700 devices likely; the work is milestone M5.) |
| 5 | Autonomy | Friend chooses in the grill: (a) milestones with screenshot check-ins (default: build a milestone, `make check`, show screenshots and "try it: make run", ask "next?") or (b) fully autonomous to the end (opt-in, labelled risky). |
| 6 | Grill source | Own self-contained skill in the repo, no plugin dependency. Skills follow the Agent Skills standard (`SKILL.md`): today in `.claude/skills/`; from M6 one copy in `.agents/skills/` (read by Codex and, as an alias, Gemini CLI) with `.claude/skills` pointing there; project instructions in `AGENTS.md` with `CLAUDE.md` and `GEMINI.md` pointing to it; Claude-only features (`AskUserQuestion`, `$ARGUMENTS`, `disable-model-invocation`, hooks) get plain fallbacks the other agents can follow. (Changed 2026-11-24. Changed 2026-12-05: `.claude/skills/` stays the real folder and `.agents/skills` links to it, so Claude Code's tested path is untouched; no `GEMINI.md`.) |
| 7 | Art | Procedural pixel art in Lua from a palette, one atlas, no image files. The grill offers 3-4 palette presets or a custom palette. PNG import is a possible later addition, not now. |
| 8 | Language | Code, comments, docs in English. In-game text in one language per game, asked by the grill, default English. All in-game text in the game's `strings.lua`. The font must cover the chosen language (Silkscreen covers Latin-1). |
| 9 | Core API | A small **game contract** every game implements: `new(seed, opts)`, `step(actions)`, `snapshot()` (for sim asserts), shot scenes, a bench sweep hook. Sim DSL, replay codec, shot mode and bench talk only to this contract, never to game internals. |
| 10 | Demo scope | Lean: one creature with a dash and a crouch, 3 levels 2 to 3 screens high with optional hard routes (moving platforms, crumbling branches, falling hazards), the third ends in a 2-phase boss. Light motes as collectible and score. Lighting and ambient particles. Save, title, pause, win, game over, credits. (Changed 2026-11-19 in M2 phase C: was 2 creatures with one ability each, a select screen and one-screen-high levels.) |
| 11 | Device extras | Always in: sleep/wake handling, gamepad + gptokeyb input merge, PortMaster port, SSH/SD deploy, device logs, device bench, muOS catalogue art. Optional **gift mode** (off by default, the grill asks "is this a gift handheld?"): kiosk settings, boot logo and shutdown screen rendered from the game's palette, card image backup/restore, standby artwork. |
| 12 | Relation to the predecessor | One-time extraction, fresh git history. The predecessor stays private and untouched. Later device lessons are ported by hand when useful. |
| 13 | Demo theme | Night forest whose lights went out. **Wisp-fox**, a cute chibi monster: small, fast, ability = short dash through gaps and enemies, ducks and crawls under low threats. Boss: a shadow beast that swallows light; phase 2 darkens the arena and the motes light the way. (Changed 2026-11-19: the moth-wyrm with its glide was dropped.) |
| 14 | Demo palette | Ink black and deep violet/teal for forest and sky, warm gold/amber for every light source and the motes, one cool accent for the creature. Ships as one of the palette presets. |
| 15 | Hosting, license | Public GitHub repo under the developer's account, marked as template repository. MIT for code; Silkscreen stays SIL OFL 1.1 with its license file. |
| 16 | Setup | `/setup` skill plus `make doctor`. Doctor checks every prerequisite; `/setup` installs Homebrew packages, downloads LÖVE 11.5 to `/Applications/love.app` and clears the quarantine flag, builds `.rocks`, then walks the device part (muOS version, PortMaster, enable SSH, find IP, macOS Local Network permission, first test deploy). Re-runnable. `/new-game` refuses to start until doctor is green. |
| 17 | Demo fate | Layout: `src/core` and `src/engine` (generic), `src/game` (content). `/new-game` moves the demo to `examples/lumen/` as read-only reference (excluded from packaging, lint and check), then builds `src/game` fresh. Friends can remove `examples/` with one command. |
| 18 | Grill tree | Must settle: pitch, core loop, controls on the 7 buttons (D-pad, A, B, X, Y, Start, Select), player character(s), win/lose, structure (levels/rounds/endless), session length (3-15 min), difficulty, palette preset and mood, music/sfx mood, in-game language, title, gift mode, autonomy mode. A feasibility gate steers away from what device or engine can't do (3D, online, huge worlds) and from recreating existing commercial games (names, characters, look). Rounds of max 4 questions, each with a recommended answer so "accept all" works; target 3-5 rounds. |
| 19 | Game docs | The grill writes `docs/game.md` (spec) and `docs/milestones/m<n>.md`; `docs/progress.md` tracks state. `CLAUDE.md` has a fixed engine/hardware part (Lua 5.1, 60 Hz fixed timestep, budgets, input action layer, no `love` in core) and a game part that `/new-game` fills. Hooks stay: format + lint on edit, `make check` on stop, edits outside the repo blocked. |
| 20 | Names | Repo `pocket-forge`, demo game `Lumen`. |
| 21 | Build plan | `~/workspace/pocket-forge`, fresh `git init`, 7 milestones (below; 5 until 2026-11-24), each spec'd in `docs/milestones/` and implemented plan-first with an OK. |
| 22 | Acceptance | Before going public: `/new-game` end to end with two non-platformer prompts (the lighthouse example from the README, from scratch in a fresh template copy, and one top-down idea), both playable on the SP via the Ports menu; `/setup` from zero in a fresh macOS user account; grep/secret scan for predecessor and personal data (word list in `docs/local/predecessor.md`). (Changed 2026-12-05, the developer's decision: only the scan before going public; the `/new-game` and `/setup` runs are dropped, reports from use instead, see `milestones/m7.md`.) |
| 23 | Engine updates | None for now (YAGNI). Template copies are independent; a CHANGELOG records device lessons. An `/update-engine` skill only if actually needed later. |
| 24 | Skills | Six skills in `.claude/skills/`, no prefix, listed in the README as the friend's journey: `/setup`, `/new-game` (grill, spec, milestones, autonomy choice), `/milestone <n>`, `/playtest`, `/perf`, `/deploy`. The predecessor's bootstrap command is dropped. Bench output names come from the contract (the predecessor's perf command read a stale path built from level and character). |
| 25 | Browser | A game also runs in a browser through love.js (LÖVE 11.5 as WebAssembly), as a keyboard preview next to the handheld: `make web`, `make web-run`. love.js is fetched at a pinned commit and checked by SHA-256, not vendored. The engine keeps LuaJIT-only features optional (`bit` falls back to `src/core/purebit.lua`, `ffi` to `setSample`). No persistent saves in the browser. (Added 2026-12-05, `milestones/m8.md`. Changed the same day, `milestones/m9.md`: the game runs inside an own drawn handheld whose buttons carry their keys and take taps, so phones work too; it was keyboard only.) |

## Milestones

Specs in `docs/forge/milestones/` (moved from `docs/milestones/` in M4 so
a friend's game gets that folder).

1. **M1 Core + contract + tools** (`m1.md`). Extract the
   generic core, define the game contract, rebuild sim/replay/shot/bench on
   it, keep the hooks, Makefile, lint, tests, `make check`. A trivial stub
   game proves the contract.
2. **M2 Lumen.** Platformer engine as the demo's gameplay modules (from the
   predecessor's world and level builder, stripped of its content), one
   creature, 3 levels, 2-phase boss, palette, screens, sounds, music, sims,
   replays.
3. **M3 Device.** Port files, launcher, gptokeyb mapping, deploy SSH/SD,
   device logs, device bench, catalogue art, sleep/wake, input merge
   (`m3.md`). Gift mode (decision 11) moved out on
   2026-11-23: later, its own milestone after M7 or dropped.
4. **M4 Friend journey.** `/setup` + `make doctor`, `/new-game` grill,
   `/milestone`, `/playtest`, `/perf`, `/deploy`, README, CLAUDE.md template,
   "adding a genre" doc, palette presets, `examples/` handling (`m4.md`).
5. **M5 Devices** (added 2026-11-24). Every Linux Anbernic handheld with
   PortMaster on muOS, Knulli, ROCKNIX and ArkOS (decision 4): fullscreen
   at any resolution with integer scaling, firmware detection in deploy,
   logs and `make doctor`, PortMaster's cover format, sleep without
   muOS's marker, the budget for the slowest chip, the README's device
   table (`m5.md`). A second firmware on the SP (phase C) was dropped on
   2026-12-05: muOS is the only tested firmware.
6. **M6 Platforms and agents** (added 2026-11-24). Linux first-class and
   Windows through WSL2 (decision 3): `/setup` and `make doctor` per
   system (apt, dnf, pacman; the LÖVE 11.5 AppImage), `LOVE_BIN`
   detection, SD eject and clipboard per system. Codex and Gemini CLI
   (decisions 3 and 6): skills moved to `.agents/skills/` with
   `.claude/skills` pointing there, `AGENTS.md` as the instructions with
   `CLAUDE.md` and `GEMINI.md` pointing to it (`tools/examples.sh` writes
   the game section there), plain fallbacks for Claude-only features, a
   `make check` step where hooks are missing; one dry run per agent.
   Shrunk on 2026-12-05 (`m6.md`): no dry runs; Gemini CLI dropped (its
   docs say Antigravity CLI replaced it); `.claude/skills` stays the real
   folder with `.agents/skills` linking to it; Linux tested headless in a
   container, WSL2 and Codex built for, untested.
7. **M7 Dogfood + publish** (was M5, then M6). Acceptance from decision 22,
   LICENSE and git author, then publish (push only after the developer's
   explicit yes). On 2026-12-05 the acceptance run was dropped (`m7.md`):
   LICENSE, README status, publish; reports from use instead.
8. **M8 Play in a browser** (added 2026-12-05, `m8.md`). `make web` and
   `make web-run` with love.js (decision 25); `bit` and `ffi` optional in
   the engine.
9. **M9 A handheld in the browser** (added 2026-12-05, `m9.md`). The web
   build's page: a drawn handheld with labelled, tappable buttons and a
   controls legend from the game.

## Publishing safety (every milestone)

Git history goes public as is, so every commit must already be clean:
- No predecessor names, characters, slogans, customer data, personal names,
  e-mail addresses, home directory paths or real IP addresses in any
  tracked file or commit message. Example IPs use the documentation range
  (`192.0.2.x`).
- The word list for the scan lives in `docs/local/predecessor.md`; run the
  scan before each commit, not only in M7.
- The git author for this repo must be set to the public identity before the
  first commit (open item, see M1).

## Engine rules (go into `CLAUDE.md` in M1)

- LÖVE 11.5, Lua 5.1/LuaJIT only (no `//`, `<const>`, bitwise operators,
  `utf8`; use `bit`).
- Internal resolution 213x160, integer 3x scale on 640x480.
- Fixed 60 Hz timestep; no randomness without an explicit seed; visual-only
  effects may use a separate RNG.
- Gameplay reads only the input action layer; new actions are appended (the
  order is the replay bitmask).
- `src/core` must not reference `love` (luacheck enforces it).
- Tunables live in config files, never inline; budgets there too.
- One texture atlas, quads, batched primitives, no heavy shaders, no
  per-frame allocations in hot paths. Treat the device CPU as ~10x slower
  than the dev Mac. No per-device code paths.
- Definition of done: `make check` passes; sims added/updated; replays
  re-recorded if physics changed on purpose; `make shot` reviewed when
  visuals change; `docs/progress.md` updated.
- Commit only when the developer asks; never push without an explicit yes.

## Device facts and lessons (reference for M3)

From the predecessor's docs; verify against the device before relying on them.

- LÖVE runtime on device: 11.5.0 from PortMaster `love_11.5`, OpenGL ES 3.2
  on the Mali-G31. Confirmed on the SP only.
- Launcher: standard PortMaster `control.txt`; writes `log.txt`; saves in the
  port folder via `XDG_DATA_HOME`; sets device env vars; skips gptokeyb when
  a `kiosk` marker file exists. A second launcher runs the bench from
  `bench.cfg`.
- Port metadata: `port.json`, `catalogue.txt`. gptokeyb mapping: A=x, B=z,
  X=v, Y=c, Start=return, Select=rshift, D-pad = arrows.
- Catalogue box art 288x384. Boot logo 640x480 24-bit BMP (own encoder; LÖVE
  has no BMP encoder). Shutdown/reboot PNGs go into the muOS theme. muOS ships
  one image per model; changing the theme restores the muOS boot logo.
- Kiosk script: sets `startup=last`, idle_sleep 600, idle_display 0, disables
  the screenshot hotkey, moves `osf.json` and `overlay.json` aside, swaps the
  boot logo. muOS settings via `GET_VAR` / `SET_VAR_DURABLE`.
- Budgets: 12 ms average, 14 ms p95, 40 draw calls. The predecessor measured
  ~9 ms average and 17-21 draws on the SP. Startup 2.6 s, of which 1.96 s is
  sound generation (worth caching or generating lazily).
- Input arrives both as gamepad events (`muOS-Keys`) and as gptokeyb keys
  within ~1 ms; the input layer must merge them per frame. Start arrives only
  as gamepad `start`.
- muOS sleep on the H700 is a userspace sleep: the game keeps running at full
  speed in the dark. Poll `/run/muos/recent_wake`, pause, throttle, pause
  audio. PipeWire makes odd noises after wake if the stream keeps running.
  Monotonic time stops during suspend, so detect wake via wall-clock gaps.
- Never kill `muhotkey` on its own: it silently disables sleep, lid and the
  power button. Use `HOTKEY restart`. Holding power only sleeps.
- macOS Terminal/iTerm needs the Local Network permission, otherwise SSH
  fails with the system message "No route to host".
- The SP has no `scp`; use rsync.
- Remote launch over SSH does not work (the muOS frontend owns the display);
  start games from the Ports menu.
- The SP framebuffer `/dev/fb0` (BGRA) can be read over SSH for checks.
- Scripts use `LOVE_BIN`, not a shell alias.
- Device prerequisite: muOS (tested with 2606) with PortMaster.

## Toolchain a fresh Mac needs (reference for M4)

- LÖVE 11.5 downloaded by hand to `/Applications/love.app`, then
  `xattr -dr com.apple.quarantine /Applications/love.app` (the Homebrew cask
  is disabled).
- Homebrew: `luajit`, `luarocks`, `stylua`, `shellcheck`, `jq` (hooks use
  jq). Homebrew `lua` is 5.5 and breaks luacheck: lint and tests run on
  LuaJIT with luacheck and busted in a gitignored `.rocks/` tree
  (`make rocks`).
- Built into macOS: zip, git, rsync, ssh, diskutil, gzip, shasum.
- Optional (gift mode card checks): `f3`.
