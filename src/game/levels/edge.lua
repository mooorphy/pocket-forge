-- Level 1, the tutorial: two screens high. The main path runs on floor row
-- 33 (y = 264) and teaches one thing per stretch; the optional canopy on
-- row 17 holds most of the motes and the dash cache. Platforms are mostly
-- dirt islands (blocks three rows deep); thin branches, crumbling or not,
-- only bridge between them. A thin branch below a dirt island ends at
-- least two columns short of it, so a jump meets the island's side, not
-- its underside. Both canopy stretches end above the main path just
-- before a lantern, and nothing that hurts lies under a canopy gap or
-- where a fox running off the canopy lands: a fall costs the route, not a
-- heart.
--   start    walking motes, a one- and a two-tile step up, pits of 3 and 5
--   stack    branch (row 29), dirt step (row 25), branch (row 21) up to
--            canopy A
--   crawler  fenced between a stub (col 76) and the thorns (cols 91-92),
--            a flutter-shade over the thorn jump: stomp them
--   canopy A dirt, a branch bridge, dirt with two thorn pods under a leaf
--            mass, two crumbling branches, a last dirt island; running off
--            it lands at lantern 1 (col 120)
--   dash     a 10-tile pit (cols 126-135), motes on the dash line
--   duck     a low shade (col 142) over a row of low motes
--   lift     a glowing leaf (cols 152-154) lifts from row 32 to canopy B
--   canopy B dirt, a shade over a 7-tile gap, dirt, a branch bridge and
--            dirt with two pods, three crumbling branches, and from the
--            last island (cols 202-205) only a jump plus dash reaches the
--            cache ledge (cols 216-219, row 14); a trunk stub (col 220)
--            sends the way down to the left, before lantern 2
--   ferry    a glowing leaf over a 16-tile pit (cols 170-185), a crawler
--            fenced by the stub at col 212, lantern 2 (col 220)
--   mixed    a crawler between thorns (cols 226, 238), a shade over a
--            6-tile pit (cols 250-255)
--   bridge   branch, dirt island, branch (5 tiles each) over a 27-tile pit,
--            3-tile gaps
--   finish   a 9-tile dash pit, then the great lantern on a rise
return {
    id = "edge",
    name = "Edge of the Wood",
    W = 340,
    H = 40,
    build = function(b)
        -- start
        b.ground(0, 17, 34)
        b.start(3, 34)
        b.motes(8, 12, 33, 2)
        b.ground(18, 25, 33)
        b.mote(22, 32)
        b.ground(26, 33, 31)
        b.mote(30, 30)
        b.ground(37, 48, 32)
        b.ground(54, 125, 33)

        -- stack up to canopy A: branch, dirt step, branch
        b.plat(58, 61, 29)
        b.mote(60, 28)
        b.block(62, 65, 25, 26)
        b.mote(64, 24)
        b.plat(66, 69, 21)
        b.mote(68, 20)

        -- crawler, shade over the thorns
        b.block(76, 76, 32, 32)
        b.crawler(84, 33)
        b.motes(82, 86, 29, 4)
        b.hazard(91, 92, 32)
        b.shade(91, 28)

        -- canopy A
        b.block(72, 79, 17, 19)
        b.plat(80, 83, 17)
        b.block(84, 95, 17, 19)
        b.motes(75, 84, 16, 3)
        b.block(82, 95, 10, 12)
        b.pod(85, 13)
        b.mote(88, 16)
        b.pod(91, 13)
        b.mote(94, 16)
        b.crumble(98, 100, 17)
        b.mote(99, 16)
        b.crumble(103, 105, 17)
        b.mote(104, 16)
        b.block(108, 110, 17, 19)
        b.mote(109, 16)

        b.checkpoint(120, 33)

        -- dash pit, duck, lift
        b.motes(128, 134, 28, 3)
        b.ground(136, 169, 33)
        b.lowShade(142, 33)
        b.motes(139, 145, 32, 3)
        b.leaf(152, 32, 152, 17, 3)

        -- canopy B
        b.block(155, 162, 17, 19)
        b.motes(156, 162, 16, 3)
        b.shade(166, 14)
        b.mote(164, 15)
        b.mote(168, 15)
        b.block(170, 177, 17, 19)
        b.plat(178, 180, 17)
        b.block(181, 186, 17, 19)
        b.block(172, 185, 10, 12)
        b.pod(175, 13)
        b.mote(178, 16)
        b.pod(181, 13)
        b.mote(184, 16)
        b.crumble(189, 191, 17)
        b.mote(190, 16)
        b.crumble(194, 196, 17)
        b.mote(195, 16)
        b.crumble(199, 201, 17)
        b.mote(200, 16)
        b.block(202, 205, 17, 19)
        b.block(216, 219, 14, 15)
        b.block(220, 220, 8, 15)
        b.cache(216, 13, 219, 13)
        b.motes(216, 219, 13)

        -- leaf ferry, crawler, lantern 2
        b.leaf(170, 33, 183, 33, 3)
        b.mote(177, 30)
        b.ground(186, 249, 33)
        b.crawler(196, 33)
        b.block(212, 212, 32, 32)
        b.checkpoint(220, 33)

        -- mixed
        b.hazard(226, 226, 32)
        b.crawler(235, 33)
        b.hazard(238, 238, 32)
        b.shade(252, 29)
        b.ground(256, 264, 33)

        -- branch bridge
        b.plat(268, 272, 31)
        b.mote(270, 30)
        b.block(276, 280, 30, 31)
        b.mote(278, 29)
        b.plat(284, 288, 31)
        b.mote(286, 30)
        b.ground(292, 301, 33)

        -- finish
        b.motes(304, 308, 28, 4)
        b.ground(311, 339, 33)
        b.ground(322, 339, 31)
        b.goal(330, 31)
        b.block(339, 339, 0, 39)
    end,
}
