-- Development level for vertical levels and the camera: 2.5 screens high.
-- Not part of the run. Floor on row 46 (y = 368) all the way across, walls
-- on both sides:
--   start   bottom left; a stack of one-way branches (cols 5-9 and 11-15,
--           every 4 rows from 42 up to 18) climbs to the top ledge, a mote
--           on each
--   steps   under the ledge, three ground steps two rows high each (cols
--           22-35): small height changes for the camera's settling
--   cp 1    the lantern on the top ledge (row 14, cols 17-40); a branch
--           above it (row 10) with motes reaches the level top
--   shaft   right of the ledge (cols 41-55) a drop of 32 rows to the floor,
--           motes on the way down; the great lantern at the bottom
return {
    id = "climb",
    name = "Climb",
    W = 60,
    H = 50,
    build = function(b)
        b.ground(0, 59, 46)
        b.block(0, 1, 0, 45)
        b.block(56, 59, 0, 45)
        b.start(4, 46)

        for i = 0, 6 do
            local top = 42 - i * 4
            if i % 2 == 0 then
                b.plat(11, 15, top)
                b.mote(13, top - 1)
            else
                b.plat(5, 9, top)
                b.mote(7, top - 1)
            end
        end

        b.block(22, 24, 44, 45)
        b.block(27, 29, 42, 45)
        b.block(31, 35, 40, 45)
        b.mote(33, 39)

        b.block(17, 40, 14, 15)
        b.block(36, 40, 16, 45)
        b.checkpoint(26, 14)
        b.plat(28, 32, 10)
        b.motes(29, 31, 9, 2)

        b.mote(45, 20)
        b.mote(48, 26)
        b.mote(45, 32)
        b.mote(48, 38)
        b.goal(51, 46)
    end,
}
