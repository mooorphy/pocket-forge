---
name: setup
description: Makes this computer ready for pocket-forge (macOS with Homebrew; Linux or Windows through WSL2 with the package manager; LÖVE 11.5, the lint and test tree, git identity), then, when the handheld is at hand (muOS, Knulli, ROCKNIX or ArkOS with PortMaster), Wi-Fi, SSH and a first install to its Ports menu. Re-runnable; starts from `make doctor` and fixes only what it reports.
disable-model-invocation: true
---

# /setup

Run this skill only when the person asks for it, never on your own.
The person running this is usually not a programmer. Talk plainly, in the
language they write in, one step at a time. Say what a step does before
running it. When they have to do something themselves (on the handheld,
in System Settings, in the Terminal app), give exactly one instruction,
put any command for the Terminal on the clipboard (`pbcopy` on macOS,
`wl-copy` or `xclip -selection clipboard` on Linux, `clip.exe` on WSL2;
without one, show the command on a line of its own), and wait for them to
say it is done.

Never print secrets. `tools/device.env` is gitignored and may hold the
handheld's address; that is fine to show them, but it never goes into a
tracked file.

## 0. Where are we?

Run `make doctor`. It prints one line per check (`ok` or `FAIL` with a
`fix:` line) for "This computer" and "Handheld", and exits 1 when a check
for this computer fails.

- Everything ok: say so and stop. If the handheld section says "not set up
  yet", offer step 8.
- Linux or Windows through WSL2 (doctor's first line says which): steps
  L1 to L3 replace steps 1 to 3; then go on with step 4. Linux is tested
  headless (build and tests in a container), WSL2 is built for but
  untested: say so.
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

## L. Linux and WSL2 (instead of steps 1 to 3)

WSL2 first: Windows 11 with WSL2 and Ubuntu installed (`wsl --install` in
an administrator PowerShell, then a reboot; outside this skill), the repo
cloned inside the Linux home (`~/`), not under `/mnt/c` (slow, and the
skills link breaks there). LÖVE's window and sound come through WSLg.

L1. Packages; the person runs the line (it asks for their password):
   - Ubuntu, Debian (tested in the container): `sudo apt-get install make
     git luajit libluajit-5.1-dev luarocks build-essential shellcheck jq
     zip unzip rsync openssh-client curl`
   - Fedora: `sudo dnf install make git luajit luajit-devel luarocks gcc
     ShellCheck jq zip unzip rsync openssh-clients curl`
   - Arch: `sudo pacman -S make git luajit luarocks base-devel shellcheck
     jq zip unzip rsync openssh curl`
   The Fedora and Arch names are untested; on "not found", search the
   package manager for the name and use what it finds.
L2. stylua 2.6.0 from its GitHub release (no package everywhere):
   `stylua-linux-x86_64.zip` (or `stylua-linux-aarch64.zip`) from
   `https://github.com/JohnnyMorganz/StyLua/releases/download/v2.6.0/`,
   unzipped into `~/.local/bin`. `~/.local/bin` must be on the PATH
   (Ubuntu adds it at the next login when it exists).
L3. LÖVE 11.5: the official AppImage, x86_64 only (an ARM Linux computer
   has no LÖVE 11.5 build: stop and say so). Pinned file (checked
   2026-12-05, 5072064 bytes):
   - URL: `https://github.com/love2d/love/releases/download/11.5/love-11.5-x86_64.AppImage`
   - SHA-256: `65a673406431eff7167a15a032bf7a2e4ba50108e091eb7b176465831f9b5e00`

   1. `rm -f out/love-11.5-x86_64.AppImage`, then
      `curl -fL --create-dirs -o out/love-11.5-x86_64.AppImage <URL>` and
      `sha256sum out/love-11.5-x86_64.AppImage`. A different hash: stop,
      delete it, nothing is installed.
   2. Extracted, so it needs no FUSE: `mkdir -p ~/.local/share/love-11.5
      ~/.local/bin`, `chmod +x out/love-11.5-x86_64.AppImage`, then in
      `~/.local/share/love-11.5` run the AppImage with
      `--appimage-extract` (absolute path to the file in `out/`).
   3. `ln -sf ~/.local/share/love-11.5/squashfs-root/AppRun ~/.local/bin/love`;
      `~/.local/bin/love --version` must print `LOVE 11.5`. The Makefile
      finds it there.
   4. `rm -f out/love-11.5-x86_64.AppImage`.

Then step 4: `make rocks` (on Linux it writes `.rocks/config.lua` so
luarocks builds for LuaJIT, not the system's Lua 5.1).

On WSL2 the handheld works over SSH as on any computer. The SD card:
Windows shows it as a drive; `SD_MOUNT=/mnt/<letter>` (if the folder is
empty, `sudo mkdir -p /mnt/<letter> && sudo mount -t drvfs <LETTER>:
/mnt/<letter>`), and it is ejected in Windows.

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

Ask whether the handheld is at hand, which one it is and which system
it runs (the boot screen or the main menu names it). Later: stop here
and tell them to run `/setup` again when it is. Without Wi-Fi they can
still copy the game to the SD card (step 10).

## 8. Handheld: firmware, Wi-Fi, SSH

pocket-forge is tested on the RG35XX SP with muOS 2606 and PortMaster.
Knulli, ROCKNIX and ArkOS are built for but untested (README, Supported
handhelds): say so, and that their report helps. Android firmwares and
other systems: stop, PortMaster ports do not run there; installing a
supported firmware is outside this skill (the firmware's own guide
covers it). Menu names below come from each firmware's docs; when they
see different ones, ask what their screen shows rather than guessing.

| | muOS | Knulli | ROCKNIX | ArkOS |
|---|---|---|---|---|
| PortMaster | Applications > PortMaster | Start > Device Settings > Install Portmaster, then in Ports | ask | ask |
| IP address | Configuration > Network, once connected | Start > Network settings | ask (Start > Network Settings) | Options > Network Info |
| SSH on | Configuration > Web Services > Secure Shell | System Settings > Services > SSH | Network Settings (off by default) | Options > Enable Remote Services; again after every reboot |
| Login | `root` | `root` | `root` | `ark` |
| Password | `root` | `linux` on older builds; ask | changes on every reboot unless one is set; ask what the screen shows | `ark` |

1. PortMaster installed (row PortMaster). Missing: portmaster.games has
   the install per firmware; come back after it.
2. Wi-Fi on the same network as the Mac; ask them to read out the IP
   address (row IP address).
3. SSH on (row SSH on).
4. Copy `tools/device.env.example` to `tools/device.env`, set
   `DEVICE_HOST` to that address and `DEVICE_USER` to the login (row
   Login). The firmware and its folders are found by themselves.
5. Key login, so deploys never ask for a password:
   - No `~/.ssh/id_ed25519.pub` yet: `ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519`
     (ask first; it creates their SSH key).
   - Put `ssh-copy-id <login>@<address>` on the clipboard; they run it in
     Terminal, type `yes` to trust the handheld, then the password (row
     Password).
6. `make doctor`. Then by its handheld lines:
   - "No route to host": System Settings > Privacy & Security > Local
     Network: switch on the app running Claude Code (Terminal, iTerm,
     the editor), quit and reopen it, run `/setup` again.
   - "does not answer": handheld awake, same Wi-Fi, SSH on (ArkOS: after
     every reboot), address right.
   - "firmware: found ...": not one of the four; see the top of this step.
   - "no love_11.5 runtime": on the handheld, PortMaster > Options >
     Runtime Manager > love_11.5 > install.

## 9. First install

Two ways; on muOS take the first, elsewhere the second, because only
PortMaster's install puts the cover into EmulationStation's list.

- `make deploy`: copies the game over SSH. On muOS the Ports list shows
  it right away (a missing cover shows after a reboot: muOS caches
  covers).
- `make zip-install`: puts `dist/<id>.zip` into PortMaster's autoinstall
  folder; they open PortMaster once, it installs the game with its cover.
  Later `make deploy` updates it. If the game is missing on Knulli:
  Start > Game settings > Update gamelists.

They start it from the Ports list, play a moment and quit (pause menu or
Select+Start). Afterwards `make device-logs` and look for errors in the
log. Done: tell them `/deploy` does this from now on.

## 10. Without Wi-Fi: the SD card

1. They put the handheld's card with the games into the Mac.
2. `ls /Volumes`: muOS's first partition has `ROMS/` and `MUOS/`,
   Knulli's games partition `roms/`, ArkOS's games partition `ports/`
   at the top. Set `SD_MOUNT=/Volumes/<name>` in `tools/device.env` (create
   it from the example if needed). ROCKNIX's games partition cannot be
   written by macOS: use Wi-Fi there.
3. `make deploy TARGET=sd` (or `make zip-install TARGET=sd`) copies the
   game and ejects the card. They put it back, start the game from the
   Ports list (or open PortMaster first for the zip), and later
   `make device-logs TARGET=sd` with the card in the Mac again.
