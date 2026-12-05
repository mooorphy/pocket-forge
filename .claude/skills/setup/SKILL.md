---
name: setup
description: Makes this Mac ready for pocket-forge (Homebrew tools, LÖVE 11.5, the lint and test tree, git identity), then, when the RG35XX SP is at hand, Wi-Fi, SSH and a first deploy to its Ports menu. Re-runnable; starts from `make doctor` and fixes only what it reports.
disable-model-invocation: true
---

# /setup

The person running this is usually not a programmer. Talk plainly, in the
language they write in, one step at a time. Say what a step does before
running it. When they have to do something themselves (on the handheld,
in System Settings, in the Terminal app), give exactly one instruction,
put any command for the Terminal on the clipboard with `pbcopy`, and wait
for them to say it is done.

Never print secrets. `tools/device.env` is gitignored and may hold the
handheld's address; that is fine to show them, but it never goes into a
tracked file.

## 0. Where are we?

Run `make doctor`. It prints one line per check (`ok` or `FAIL` with a
`fix:` line) for "This computer" and "Handheld", and exits 1 when a check
for this computer fails.

- Everything ok: say so and stop. If the handheld section says "not set up
  yet", offer step 8.
- Linux: pocket-forge supports Linux best-effort only. Read the `fix:`
  lines out, stop there.
- Otherwise fix the FAIL lines in the order below, skipping what is ok,
  then run `make doctor` again.

## 1. Homebrew

Claude cannot answer the password prompt of Homebrew's installer, so the
person runs it in the Terminal app:

1. Put the official install line on the clipboard:
   `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"`
2. Ask them to open Terminal (Spotlight: "Terminal"), paste, press Return,
   type their Mac password when asked (it shows nothing while typing),
   and wait until it ends.
3. At the end Homebrew prints "Next steps" with two or three commands
   (`echo ... >> ~/.zprofile`, `eval ...`). Ask them to run those too.
4. They quit and reopen the app running Claude Code, then run `/setup`
   again (the new PATH only reaches new terminals).

"Installed but not on PATH" from doctor means step 3 was skipped: the
`fix:` line has the command for `~/.zprofile`.

## 2. Command-line tools

`brew install` with only the missing ones of `luajit luarocks stylua
shellcheck jq`. `zip`, `rsync`, `ssh` and `git` come with macOS; if git is
missing, `xcode-select --install` opens Apple's installer (they click
Install and wait).

## 3. LÖVE 11.5

The Homebrew cask is disabled, so LÖVE comes from its official release.
Pinned file (checked 2026-11-23, 10431117 bytes):

- URL: `https://github.com/love2d/love/releases/download/11.5/love-11.5-macos.zip`
- SHA-256: `6795bb3a1656af6a2fdfe741e150787b481886d3a280327a261a3fdded586913`

1. If `/Applications/love.app` exists but is not 11.5, ask before
   replacing it; move the old one to the Trash
   (`mv /Applications/love.app ~/.Trash/love-old.app`), never delete it.
Run these from the repo root, exactly as written: `.claude/settings.json`
allows these commands verbatim, so a changed path or flag asks the person
for permission.

2. `rm -f out/love-11.5-macos.zip` (never reuse an old download), then
   `curl -fL --create-dirs -o out/love-11.5-macos.zip <URL>` and
   `shasum -a 256 out/love-11.5-macos.zip`. A different hash: stop, run
   `rm -f out/love-11.5-macos.zip`, tell them the file did not match and
   nothing was installed.
3. `ditto -x -k out/love-11.5-macos.zip /Applications/` (keeps the app
   bundle intact).
4. `xattr -dr com.apple.quarantine /Applications/love.app` (otherwise
   macOS refuses to open it).
5. `/Applications/love.app/Contents/MacOS/love --version` must print
   `LOVE 11.5`.
6. `rm -f out/love-11.5-macos.zip`.

"Permission denied" in `/Applications`: their user is not an
administrator. Explain that and stop; an administrator has to install it.

## 4. Lint and test tools

`make rocks` (luacheck and busted for LuaJIT in `.rocks/`; Homebrew's
`lua` is 5.5 and cannot run them).

## 5. Git identity

Commits need a name and an e-mail. Ask for both, and say they become
public if the game is ever published; offer the GitHub "noreply" address
(GitHub > Settings > Emails) as the private choice. Then
`git config --global user.name "<name>"` and
`git config --global user.email "<address>"`.

## 6. Check this computer

`make doctor` again; this computer's section must be all ok. Then
`make check` once (the first run takes a few seconds) and tell them the
computer is ready: `make run` plays the game in `src/game/`.

## 7. Handheld now or later?

Ask whether the RG35XX SP is at hand. Later: stop here and tell them to
run `/setup` again when it is. Without Wi-Fi they can still copy the game
to the SD card (step 10).

## 8. Handheld: muOS, Wi-Fi, SSH

pocket-forge is tested on the RG35XX SP with muOS 2606 and PortMaster.
Other H700 handhelds (RG35XX 2024, Plus, H, 40XX) probably work but are
untested. Menu names below are muOS's; when they see different ones, ask
what their screen shows rather than guessing.

1. muOS with PortMaster: in the main menu, Applications should list
   PortMaster. If the handheld runs a different system, stop: installing
   muOS is outside this skill (muOS's own guide covers it).
2. Wi-Fi: Configuration > Network: connect to the same network as the
   Mac. The network screen shows the handheld's IP address once
   connected; ask them to read it out.
3. SSH: Configuration > Web Services > Secure Shell: on.
4. Copy `tools/device.env.example` to `tools/device.env` and set
   `DEVICE_HOST` to that address (user `root`, port 22, card `/mnt/mmc`
   stay as in the example).
5. Key login, so deploys never ask for a password:
   - No `~/.ssh/id_ed25519.pub` yet: `ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519`
     (ask first; it creates their SSH key).
   - Put `ssh-copy-id root@<address>` on the clipboard; they run it in
     Terminal, type `yes` to trust the handheld, then its root password
     (muOS's default is `root`).
6. `make doctor`. Then by its handheld lines:
   - "No route to host": System Settings > Privacy & Security > Local
     Network: switch on the app running Claude Code (Terminal, iTerm,
     the editor), quit and reopen it, run `/setup` again.
   - "does not answer": handheld awake, same Wi-Fi, SSH on, address right.
   - "no love_11.5 runtime": on the handheld, PortMaster > Options >
     Runtime Manager > love_11.5 > install.

## 9. First deploy over Wi-Fi

`make deploy`. Then on the handheld: the Ports list shows the game (its
title from `src/game/meta.lua`); they start it, play a moment and quit
(pause menu or Select+Start). If the cover image is missing, it shows after
a reboot of the handheld (muOS caches covers). Afterwards
`make device-logs` and look for errors in the log. Done: tell them `/deploy`
does this from now on.

## 10. Without Wi-Fi: the SD card

1. They put the handheld's card (the one with muOS, slot 1) into the Mac.
2. `ls /Volumes`: the card's first partition has `ROMS/` and `MUOS/`.
   Set `SD_MOUNT=/Volumes/<name>` in `tools/device.env` (create it from
   the example if needed).
3. `make deploy TARGET=sd` copies the game and ejects the card. They put
   it back, start the game from the Ports list, and later
   `make device-logs TARGET=sd` with the card in the Mac again.
