-- Development level for the mechanics, sims and the feel test. Not part of
-- the run. Floor on row 16 (y = 128); each checkpoint starts a section with
-- one job:
--   start  motes at walking height, a one-way branch above them (cols
--          4-8), a plain pit (cols 15-18) to jump
--   cp 1   clean run-up to a wide pit (cols 35-44) the fox dashes across;
--          motes above it reward the crossing
--   cp 2   a one-tile stub (col 51) to jump, behind it a crawler fenced in
--          between the stub and the thorns (col 60)
--   cp 3   flutter-shade behind it (col 66); right of it a tunnel (cols
--          74-81) the fox walks through for a mote cache
--   cp 4   a low shade (col 100) that only ducking gets under
--   cp 5   a glowing leaf ferries across a 16-tile pit (cols 114-129);
--          then a leaf lift (cols 138-140, rows 15 to 7) up to a ledge
--          (cols 141-150, top row 7) with a mote
--   cp 6   a bridge of crumbling branches over a pit (cols 156-169), then
--          a single crumbling branch (cols 174-177, row 12) over the floor
--          with a mote on it
--   cp 7   three thorn pods under a canopy (cols 188-214, bottom row 10)
--   cp 8   a flutter-shade over a 10-tile pit (cols 226-235) to stomp or
--          dash through; a crawler on a branch (cols 240-246, row 12)
--   cp 9   a corridor two tiles high (cols 252-264) with a low shade in
--          it; then the great lantern
return {
    id = "test",
    name = "Test Grove",
    W = 280,
    H = 20,
    build = function(b)
        b.ground(0, 14, 16)
        b.start(2, 16)
        b.motes(6, 12, 15, 3)
        b.plat(4, 8, 12)

        b.ground(19, 34, 16)
        b.checkpoint(21, 16)
        b.motes(37, 41, 11, 2)

        b.ground(45, 113, 16)
        b.checkpoint(48, 16)
        b.block(51, 51, 15, 15)
        b.crawler(55, 16)
        b.hazard(60, 60, 15)
        b.shade(66, 13)

        b.checkpoint(71, 16)
        b.block(74, 81, 12, 14)
        b.motes(75, 79, 15, 2)

        b.checkpoint(88, 16)
        b.lowShade(100, 16)

        b.checkpoint(108, 16)
        b.leaf(114, 16, 127, 16, 3)
        b.mote(121, 13)
        b.ground(130, 155, 16)
        b.leaf(138, 15, 138, 7, 3)
        b.block(141, 150, 7, 15)
        b.mote(145, 6)

        b.checkpoint(152, 16)
        b.crumble(156, 159, 16)
        b.crumble(160, 163, 16)
        b.crumble(164, 167, 16)
        b.crumble(168, 169, 16)
        b.ground(170, 225, 16)
        b.crumble(174, 177, 12)
        b.mote(176, 11)

        b.checkpoint(182, 16)
        b.block(188, 214, 8, 10)
        b.pod(193, 11)
        b.pod(201, 11)
        b.pod(209, 11)

        b.checkpoint(220, 16)
        b.shade(230, 13)
        b.ground(236, 279, 16)
        b.plat(240, 246, 12)
        b.crawler(243, 12)

        b.checkpoint(249, 16)
        b.block(252, 264, 10, 13)
        b.lowShade(258, 16)

        b.goal(270, 16)
        b.block(279, 279, 0, 19)
    end,
}
