-- Development level for the mechanics, sims and the feel test. Not part of
-- the run. Floor on row 16 (y = 128); each checkpoint starts a section with
-- one job:
--   start  motes at walking height, a plain pit (cols 15-18) both jump
--   cp 1   clean run-up to a wide pit (cols 35-44): fox dashes, wyrm
--          glides; motes above it reward the crossing
--   cp 2   a one-tile stub (col 51) to jump, behind it a crawler fenced in
--          between the stub and the thorns (col 60)
--   cp 3   flutter-shade behind it (col 66); right of it a tunnel (cols
--          74-81) whose free row only the fox fits through (mote cache), the
--          wyrm jumps over; then the great lantern
return {
    id = "test",
    name = "Test Grove",
    W = 120,
    H = 20,
    build = function(b)
        b.ground(0, 14, 16)
        b.start(2, 16)
        b.motes(6, 12, 15, 3)

        b.ground(19, 34, 16)
        b.checkpoint(21, 16)
        b.motes(37, 41, 11, 2)

        b.ground(45, 119, 16)
        b.checkpoint(48, 16)
        b.block(51, 51, 15, 15)
        b.crawler(55, 16)
        b.hazard(60, 60, 15)
        b.shade(66, 13)

        b.checkpoint(71, 16)
        b.block(74, 81, 12, 14)
        b.motes(75, 79, 15, 2)

        b.goal(110, 16)
        b.block(119, 119, 0, 19)
    end,
}
