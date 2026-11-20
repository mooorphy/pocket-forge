-- Level 3, Heart Grove: the tallest trees, three screens high. The main
-- path starts on the forest floor (row 54), climbs the first giant trunk
-- to the trunk tops (row 36), crosses from trunk to trunk over chasms that
-- reach the level bottom, comes down again and ends in the boss arena at
-- the base of the heart tree. Two optional crown routes (row 20) run
-- above the crossing; their gaps open only over trunk tops, and each ends
-- where a fall or a run off its end lands on a wide trunk.
--   floor    thorns around a crawler (cols 18, 30), a low shade over low
--            motes (col 38), two pods under a fallen log (cols 45-54)
--   climb    islands up the left of trunk 1 (rows 50, 46, a branch at 42
--            with a crawler, 38), a shade on the trunk top, lantern 1
--            (col 90)
--   crown A  a stack up from trunk 1 (rows 32, 28, 24), dirt with a shade
--            over a gap, dirt under a leaf mass with two pods (they drop
--            while the fox still waits at the gap), crumbling twigs over
--            trunk 2, dirt, a branch, the last island ends over the bough
--            above trunk 3 (col 133)
--   crossing trunks 1 (cols 72-95), 2 (102-117), 3 (132-147), 4 (164-181),
--            5 (193-204), 6 (210-235): a 6-tile chasm under a shade, a leaf
--            ferry over 14 tiles, two pods under the bough on trunk 3, a
--            crumbling bridge to the crawler on trunk 4, an 11-tile dash
--            chasm with a shade in the dash line, a low shade on trunk 5,
--            lantern 2 (col 230)
--   crown B  a leaf lift up from trunk 4 (col 166), a shade over a gap, a
--            low shade and a shade above it, crumbling twigs over trunk 5,
--            and from the last island (cols 205-212) only a jump plus dash
--            reaches the cache ledge (cols 223-226, row 17) left of a stub
--   descent  islands down (rows 40, 44) with a crawler and a shade, a leaf
--            down to the floor, pods under a log, a shade over a pit (cols
--            290-295), a low shade over low motes
--   arena    lantern 3 (col 324, the arena entrance), the door (col 330,
--            rows 51-53), the arena (cols 331-354, both walls in view)
--            with two dirt ledges (cols 333-337 and 348-352, row 50) and an
--            island (cols 340-345, row 46), the great lantern on the floor
--            (col 342); the beast's fight starts once the fox is inside
return {
    id = "grove",
    name = "Heart Grove",
    W = 360,
    H = 60,
    build = function(b)
        -- floor
        b.ground(0, 71, 54)
        b.start(3, 54)
        b.motes(6, 10, 53, 2)
        b.hazard(18, 18, 53)
        b.crawler(27, 54)
        b.hazard(30, 30, 53)
        b.lowShade(38, 54)
        b.motes(36, 40, 53, 2)
        b.block(45, 54, 47, 48)
        b.pod(47, 49)
        b.mote(49, 53)
        b.pod(52, 49)
        b.mote(51, 53)

        -- climb trunk 1
        b.block(60, 64, 50, 52)
        b.mote(62, 49)
        b.block(66, 70, 46, 48)
        b.mote(68, 45)
        b.plat(58, 62, 42)
        b.crawler(60, 42)
        b.block(66, 70, 38, 38)
        b.mote(68, 37)
        b.block(72, 95, 36, 59)
        b.shade(85, 32)
        b.checkpoint(90, 36)

        -- crown A
        b.plat(74, 77, 32)
        b.mote(75, 31)
        b.block(80, 83, 28, 30)
        b.mote(81, 27)
        b.plat(74, 77, 24)
        b.mote(75, 23)
        b.block(80, 91, 20, 22)
        b.motes(82, 90, 19, 2)
        b.shade(93, 16)
        b.mote(93, 17)
        b.block(96, 101, 20, 22)
        b.block(96, 101, 13, 15)
        b.pod(96, 16)
        b.pod(98, 16)
        b.motes(100, 101, 19)
        b.crumble(103, 105, 20)
        b.mote(104, 19)
        b.crumble(107, 109, 20)
        b.mote(108, 19)
        b.block(111, 120, 20, 22)
        b.motes(114, 117, 19, 3)
        b.plat(121, 126, 20)
        b.mote(123, 19)
        b.block(127, 133, 20, 22)
        b.motes(129, 132, 19, 3)

        -- crossing
        b.shade(98, 32)
        b.mote(98, 33)
        b.block(102, 117, 36, 59)
        b.leaf(118, 36, 129, 36, 3)
        b.mote(124, 33)
        b.block(132, 147, 36, 59)
        b.block(132, 140, 28, 30)
        b.pod(134, 31)
        b.pod(138, 31)
        b.crumble(150, 152, 36)
        b.block(155, 158, 36, 38)
        b.mote(156, 35)
        b.crumble(160, 162, 36)
        b.block(164, 181, 36, 59)
        b.crawler(174, 36)
        b.shade(187, 31)
        b.motes(184, 190, 31, 3)
        b.block(193, 204, 36, 59)
        b.lowShade(199, 36)
        b.motes(197, 201, 35, 4)
        b.block(210, 235, 36, 59)
        b.checkpoint(230, 36)

        -- crown B
        b.leaf(166, 35, 166, 20, 3)
        b.block(169, 176, 20, 22)
        b.motes(170, 176, 19, 2)
        b.shade(178, 16)
        b.mote(178, 17)
        b.block(181, 195, 20, 22)
        b.lowShade(186, 20)
        b.shade(191, 16)
        b.motes(183, 192, 19, 3)
        b.crumble(197, 199, 20)
        b.mote(198, 19)
        b.crumble(201, 203, 20)
        b.mote(202, 19)
        b.block(205, 212, 20, 22)
        b.motes(207, 211, 19, 2)
        b.block(223, 226, 17, 18)
        b.block(227, 227, 11, 18)
        b.cache(223, 16, 226, 16)
        b.motes(223, 226, 16)

        -- descent
        b.block(239, 244, 40, 42)
        b.crawler(242, 40)
        b.mote(241, 39)
        b.block(248, 255, 44, 46)
        b.shade(251, 40)
        b.mote(250, 43)
        b.leaf(256, 43, 264, 53, 3)
        b.ground(268, 359, 54)
        b.block(276, 284, 47, 48)
        b.pod(278, 49)
        b.mote(280, 53)
        b.pod(282, 49)
        b.pit(290, 295)
        b.shade(292, 50)
        b.mote(292, 51)
        b.lowShade(306, 54)
        b.motes(304, 308, 53, 2)
        b.checkpoint(324, 54)

        -- arena
        b.block(330, 359, 30, 36)
        b.block(330, 330, 37, 50)
        b.block(355, 359, 37, 53)
        b.block(333, 337, 50, 50)
        b.block(348, 352, 50, 50)
        b.block(340, 345, 46, 46)
        b.arena(331, 354, 54, 330, {
            ledge = { { 335, 50 }, { 350, 50 } },
            island = { { 342, 46 } },
            floor = { { 338, 54 }, { 347, 54 } },
        })
        b.goal(342, 54)
    end,
}
