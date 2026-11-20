-- Level 2, Hollow Roots: underground, 2.3 screens high. The level starts
-- solid and is carved out: an earth ceiling over everything, chasms down
-- to the level bottom. The main path goes down from floor row 14 to 30 to
-- 38 and climbs back out to row 22. Two optional galleries run inside the
-- earth above the caverns; their holes only open over solid main-path
-- floor, so a fall from a gallery costs the route, never a heart.
--   entry    floor 14 under a low ceiling, the first one-tile tunnel
--            (cols 20-27) with motes inside
--   shaft    cols 35-44, a drop to floor 30 past two root ledges (rows 26,
--            22) that also climb back up into gallery A
--   cavern 1 floor 30 under the slab (rows 19-22): a crawler between a
--            stub (col 57) and thorns (col 69) with a shade over them, a
--            7-tile pit (cols 82-88) with a shade, two pods hanging from
--            the slab, a crawler in a one-tile tunnel (cols 113-122, floor
--            31) only a dash gets past, lantern 1 (col 132)
--   gallery A floor 19, cols 45-129: a low shade in a corridor two tiles
--            high, a tunnel with motes, two pods, two crumbling roots over
--            slab holes, a hole down to lantern 1
--   hall     cols 136-209 under a high ceiling: a leaf ferry over a 20-tile
--            chasm (cols 142-161) under a low shade (duck while riding), an 11-tile
--            dash pit (cols 176-186) with a shade in the dash line, a low
--            shade in a corridor two tiles high (cols 196-206)
--   step     islands down to floor 38 (rows 33 and 36)
--   deep     floor 38 under the slab (rows 27-30): lantern 2 (col 236), a
--            crawler between thorns 12 apart (cols 246, 258), two shades
--            over a 6-tile pit (cols 270-275), a crumbling bridge over a
--            25-tile chasm (cols 286-310) with pods over its islands
--   gallery B floor 27, cols 238-335: a leaf lift up from lantern 2, a
--            tunnel with motes, a shade over a hole, two pods, two
--            crumbling roots, a low shade in a corridor, and from its end
--            (col 320) only a jump plus dash reaches the cache ledge (cols
--            331-334, row 24) in front of a stub
--   climb    a leaf lift (col 353) to islands (rows 28, 25) and the exit
--            floor (row 22), a crawler, the great lantern (col 392)
return {
    id = "roots",
    W = 400,
    H = 46,
    look = {
        backdrop = "roots",
        night = "nightCave",
        leaves = false,
        lightEarth = true,
        ambience = "cave",
    },
    build = function(b)
        b.block(0, 399, 0, 45)

        -- entry
        b.carve(0, 34, 8, 13)
        b.start(3, 14)
        b.motes(7, 11, 13, 2)
        b.block(20, 27, 8, 12)
        b.motes(21, 25, 13, 2)

        -- shaft and cavern 1
        b.carve(35, 44, 8, 29)
        b.carve(35, 135, 23, 29)
        b.plat(36, 38, 26)
        b.mote(37, 25)
        b.plat(41, 43, 22)
        b.mote(42, 21)
        b.motes(48, 52, 29, 2)
        b.block(57, 57, 29, 29)
        b.crawler(63, 30)
        b.hazard(69, 69, 29)
        b.shade(69, 25)
        b.motes(68, 70, 26, 2)
        b.carve(82, 88, 30, 45)
        b.shade(85, 26)
        b.motes(84, 86, 27, 2)
        b.pod(95, 23)
        b.pod(108, 23)
        b.carve(112, 123, 30, 30)
        b.block(113, 122, 23, 29)
        b.crawler(117, 31)
        b.motes(115, 119, 30, 4)
        b.checkpoint(132, 30)

        -- gallery A
        b.carve(45, 129, 12, 18)
        b.motes(48, 52, 18, 2)
        b.block(58, 68, 12, 16)
        b.lowShade(63, 19)
        b.motes(60, 66, 18, 3)
        b.block(72, 80, 12, 17)
        b.motes(73, 79, 18, 2)
        b.pod(86, 12)
        b.mote(88, 18)
        b.pod(92, 12)
        b.mote(94, 18)
        b.carve(99, 101, 19, 22)
        b.crumble(99, 101, 19)
        b.mote(100, 18)
        b.carve(104, 106, 19, 22)
        b.crumble(104, 106, 19)
        b.mote(105, 18)
        b.motes(110, 122, 18, 4)
        b.carve(126, 129, 19, 22)

        -- hall: leaf ferry, dash pit, low corridor
        b.carve(136, 209, 16, 29)
        b.carve(142, 161, 30, 45)
        b.leaf(142, 30, 159, 30, 3)
        b.lowShade(151, 30)
        b.carve(176, 186, 30, 45)
        b.shade(181, 25)
        b.motes(178, 184, 25, 3)
        b.block(196, 206, 16, 27)
        b.lowShade(201, 30)
        b.motes(198, 204, 29, 3)

        -- step down
        b.carve(210, 226, 16, 45)
        b.block(213, 216, 33, 35)
        b.mote(214, 32)
        b.block(220, 223, 36, 38)
        b.mote(221, 35)

        -- deep cavern
        b.carve(227, 352, 31, 37)
        b.checkpoint(236, 38)
        b.hazard(246, 246, 37)
        b.crawler(255, 38)
        b.motes(249, 255, 34, 3)
        b.hazard(258, 258, 37)
        b.carve(270, 275, 38, 45)
        b.shade(271, 33)
        b.shade(274, 35)
        b.carve(286, 310, 38, 45)
        b.crumble(288, 290, 38)
        b.block(293, 296, 38, 40)
        b.pod(294, 31)
        b.mote(295, 37)
        b.crumble(299, 301, 38)
        b.block(304, 307, 38, 40)
        b.pod(304, 31)
        b.mote(306, 37)

        -- gallery B
        b.carve(238, 335, 20, 26)
        b.carve(240, 243, 27, 30)
        b.leaf(241, 37, 241, 27, 3)
        b.motes(245, 249, 26, 2)
        b.block(251, 256, 20, 25)
        b.motes(252, 255, 26, 3)
        b.carve(261, 265, 27, 30)
        b.shade(263, 23)
        b.pod(270, 20)
        b.mote(271, 26)
        b.pod(275, 20)
        b.mote(276, 26)
        b.carve(278, 280, 27, 30)
        b.crumble(278, 280, 27)
        b.mote(279, 26)
        b.carve(283, 285, 27, 30)
        b.crumble(283, 285, 27)
        b.mote(284, 26)
        b.block(292, 300, 20, 24)
        b.lowShade(296, 27)
        b.motes(293, 299, 26, 3)
        b.motes(315, 319, 26, 2)
        b.carve(321, 330, 27, 30)
        b.block(331, 334, 24, 25)
        b.block(335, 335, 18, 25)
        b.cache(331, 23, 334, 23)
        b.motes(331, 334, 23)

        -- climb out
        b.carve(345, 399, 14, 37)
        b.leaf(353, 37, 353, 28, 3)
        b.block(356, 361, 28, 30)
        b.mote(358, 27)
        b.block(367, 372, 25, 27)
        b.mote(369, 24)
        b.ground(376, 399, 22)
        b.crawler(384, 22)
        b.goal(392, 22)
    end,
}
