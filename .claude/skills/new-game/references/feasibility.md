# Feasibility gate

What a pocket-forge game can be, and what to offer when a pitch goes past
it. Name each problem in one sentence and recommend the nearest version
that works; never just refuse.

## The handheld

- Linux Anbernic handhelds with PortMaster (tested: RG35XX SP). The game
  draws at 213x160 and scales by whole numbers (3x on the usual 640x480
  screen, 2x on the RG351P and M). About 35 characters of text per line,
  14 lines at most.
- CPU many times slower than a Mac (the slowest chip, RK3326, slower
  still), 1 GB RAM, 60 frames per second fixed. Budget per frame: 12 ms
  average, 6 ms of CPU time, 40 draw calls.
- Buttons only: D-pad, A, B, X, Y, Start, Select. No analog stick, touch,
  mouse, keyboard, camera, microphone or motion sensor.
- One player at a time on one handheld. Two people can share it in turns
  (hot seat), not at once.
- No network in the game: no online play, leaderboards, accounts, chat or
  downloads.

## The engine

- 2D only: tiles, sprites, layers, light maps. No 3D models or 3D
  cameras. Pseudo-3D (a raycaster, Mode-7 floors) is not supported.
- Art is drawn in code from a palette (pixel art, shapes, dithering):
  no image files, photos or scanned drawings yet.
- Sound and music are synthesized (square, triangle, saw, sine, noise;
  songs from note patterns): chiptune style. No recorded audio or voice.
- Text uses Silkscreen, a pixel font with Latin-1 only: English, German,
  French, Spanish, Italian, Dutch, Portuguese, Scandinavian languages
  work. Greek, Cyrillic, Chinese, Japanese, Korean, Arabic, Hebrew and
  emoji do not.
- Physics is simple and own-made (platforming, top-down movement,
  bouncing). No physics engine, ragdolls or piles of tumbling objects.
- Saves hold small values (progress, best times, settings), not huge
  worlds. Every playthrough is reproducible from a seed; randomness is
  fine, it is seeded.

## Size and session

- Sessions of 3 to 15 minutes; a whole game that is fun in one to two
  hours at most. Levels: a few dozen screens in total, or rounds, or an
  endless mode.
- Open worlds, crafting trees with hundreds of items, long dialogue
  trees or 40-hour RPGs do not fit: offer a small slice (one island, one
  dungeon, a 20-minute story).

## Originality

- Genres and mechanics are free for anyone: "a game like X" becomes a
  game of X's genre with its own name, world, characters, levels, look
  and music.
- Do not recreate an existing game, even renamed: not its name,
  characters, levels, art style, music or story. Real brands and real
  people stay out too.

## Typical steers

| Pitch says | Offer instead |
|---|---|
| 3D, first person | a top-down or side view of the same idea |
| online, multiplayer, leaderboard | single player with local best scores; or hot-seat turns |
| open world | one handmade area with secrets, or seeded rooms |
| photo-real, hand-drawn art | pixel art in a palette that carries the mood |
| voice acting, recorded music | chiptune music and synth sounds that fit the mood |
| "exactly like <existing game>" | its genre and the feeling they like, own world and characters |
| analog aiming, touch, mouse | 8-way D-pad aiming, a cursor on the D-pad, lock-on |
| a language outside Latin-1 | English or another Latin-1 language for the in-game text |
