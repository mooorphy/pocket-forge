-- Firmware detection for tools/device.sh and tools/doctor.sh
-- (src/core/firmware.lua). Run from the repo root:
--   luajit tools/firmware.lua probe          the sh script to run on the handheld
--   luajit tools/firmware.lua detect [root]  its output (stdin) to FW_* shell variables
--   luajit tools/firmware.lua card           a card's folders (stdin) to FW_* variables
--   luajit tools/firmware.lua card-paths     the folders to look for on a card
-- detect and card exit 1 with the reason on stderr when nothing fits.
package.path = "./?.lua;./?/init.lua;" .. package.path

local Firmware = require("src.core.firmware")

local cmd = arg[1]

local function finish(fw, problem)
    if not fw then
        io.stderr:write(problem .. "\n")
        os.exit(1)
    end
    io.write(Firmware.shell(fw))
end

if cmd == "probe" then
    io.write(Firmware.PROBE)
elseif cmd == "detect" then
    local root = arg[2]
    finish(Firmware.detect(io.read("*a"), { root = root ~= "" and root or nil }))
elseif cmd == "card" then
    finish(Firmware.card(io.read("*a")))
elseif cmd == "card-paths" then
    io.write(table.concat(Firmware.CARD_PATHS, "\n") .. "\n")
else
    io.stderr:write("usage: luajit tools/firmware.lua probe|detect [root]|card|card-paths\n")
    os.exit(2)
end
