-- Level 1, the tutorial. Each stretch teaches one thing, with motes that
-- show the way; mostly on floor row 15 (y = 120).
--   start    walking motes, a one- and a two-tile step up (jump), pits of
--            3 and 5 tiles (down a tile, then two) with motes along the arc
--   canopy   one-way branches up to a mote ledge, back down
--   crawler  fenced between a stub (col 76) and the thorns (cols 91-92):
--            stomp it or hop over; then the lantern (col 98)
--   dash     a 10-tile pit (cols 105-114) only the dash crosses, motes on
--            the dash line
--   cache    from the stump (cols 119-121) only a jump plus dash reaches
--            the high ledge (cols 132-135) with 4 motes; the cache proves
--            it; ground below, so a miss costs nothing
--   duck     a low shade (col 150) over a row of low motes: duck and crawl
--   mixed    a crawler between thorns, a 6-tile pit, another crawler
--   bridge   three 5-tile branches over a 27-tile pit, 3-tile gaps
--   finish   a 9-tile dash pit, then the great lantern on a rise
return {
    id = "edge",
    name = "Edge of the Wood",
    W = 300,
    H = 20,
    build = function(b)
        -- start
        b.ground(0, 17, 16)
        b.start(3, 16)
        b.motes(8, 12, 15, 2)
        b.ground(18, 25, 15)
        b.motes(20, 23, 14, 3)
        b.ground(26, 33, 13)
        b.motes(28, 31, 12, 3)
        b.mote(35, 11)
        b.ground(37, 48, 14)
        b.mote(50, 11)
        b.mote(51, 10)
        b.mote(52, 11)

        -- canopy
        b.ground(54, 104, 15)
        b.plat(58, 61, 12)
        b.plat(63, 66, 9)
        b.plat(69, 72, 6)
        b.motes(69, 72, 5)

        -- crawler, thorns, lantern
        b.block(76, 76, 14, 14)
        b.crawler(84, 15)
        b.motes(82, 86, 11, 2)
        b.hazard(91, 92, 14)
        b.checkpoint(98, 15)

        -- dash pit
        b.motes(107, 113, 10, 2)
        b.ground(115, 189, 15)

        -- dash cache
        b.block(119, 121, 12, 14)
        b.block(132, 135, 9, 9)
        b.cache(132, 8, 135, 8)
        b.motes(132, 135, 8)

        -- duck under the low shade
        b.lowShade(150, 15)
        b.motes(146, 154, 14, 2)

        -- mixed
        b.hazard(170, 170, 14)
        b.crawler(176, 15)
        b.hazard(182, 182, 14)
        b.motes(191, 194, 11, 3)
        b.ground(196, 214, 15)
        b.crawler(204, 15)

        -- branch bridge
        b.plat(218, 222, 13)
        b.mote(220, 12)
        b.plat(226, 230, 12)
        b.mote(228, 11)
        b.plat(234, 238, 13)
        b.mote(236, 12)
        b.ground(242, 255, 15)

        -- finish
        b.motes(258, 262, 10, 2)
        b.ground(265, 299, 15)
        b.ground(280, 299, 13)
        b.goal(290, 13)
        b.block(299, 299, 0, 19)
    end,
}
