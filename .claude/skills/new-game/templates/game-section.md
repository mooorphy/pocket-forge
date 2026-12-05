## Game: <Title>

<The game in two or three sentences: player, core loop, twist.>

State: <spec done, milestone 1 of <total> next | milestone <n> of <total>
done>.

Spec: `docs/game.md`. Milestones: `docs/milestones/`. Progress:
`docs/progress.md` (newest on top). Built <with check-ins after every
milestone | autonomously to the end>; `/milestone <n>` builds the next.
The demo game is in `examples/lumen/` (`make run GAME=lumen`), for
reference only.

Controls: <D-pad ..., A ..., B ..., Start pause>.

Dev opts (`make run OPTS="..."`): `scene=play` starts past the title.
<More as milestones add them.>

Modules in `src/game/`:
- `world.lua`: the rules (pure).
- `view.lua`: drawing.
- <Grows with each milestone: one line per module, what it owns.>

Sims in `tests/sim/`: <what they cover, bots in `tests/sim/lib/` once
there are any>.
