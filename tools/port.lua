-- Writes the PortMaster port for the game in src/game/meta.lua as the tree
-- that goes onto the card's first partition, plus port.env for
-- tools/device.sh. Run from the repo root: `make port` (out dir dist/port).
--   <out>/ROMS/Ports/<title>.sh, <title> Bench.sh    launchers (Ports menu)
--   <out>/ports/<id>/{<id>.gptk, port.json}          data folder (game.love added by deploy)
--   <out>/MUOS/info/catalogue/External - Ports/text/<title>.txt (box/ and
--   preview/ are created empty for `make catalogue`)
--   <out>/../port.env                                PORT_ID, PORT_TITLE
package.path = "./?.lua;./?/init.lua;" .. package.path

local config = require("src.config")
local Port = require("src.core.port")
local meta = require("src.game.meta")

local out = arg[1] or "dist/port"

local problem = Port.check(meta)
if problem then
    io.stderr:write("src/game/meta.lua is not ready for the port:\n" .. problem .. "\n")
    os.exit(1)
end

local function quote(s)
    return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function mkdir(dir)
    assert(os.execute("mkdir -p " .. quote(dir)) == 0, "mkdir failed: " .. dir)
end

local function write(path, text)
    local f = assert(io.open(path, "wb"))
    f:write(text)
    f:close()
end

local function read(path)
    local f = assert(io.open(path, "rb"))
    local text = f:read("*a")
    f:close()
    return text
end

local launchers = out .. "/ROMS/Ports"
local data = out .. "/ports/" .. meta.id
local catalogue = out .. "/MUOS/info/catalogue/External - Ports"
local text = catalogue .. "/text"
mkdir(launchers)
mkdir(data)
mkdir(text)
mkdir(catalogue .. "/box") -- filled by `make catalogue`
mkdir(catalogue .. "/preview")

for template, name in pairs({
    ["launcher.sh"] = Port.launcherName(meta),
    ["bench.sh"] = Port.benchName(meta),
}) do
    local path = launchers .. "/" .. name
    write(path, Port.launcher(read("tools/port/" .. template), meta))
    assert(os.execute("chmod +x " .. quote(path)) == 0)
end
write(data .. "/" .. meta.id .. ".gptk", Port.gptk())
write(data .. "/port.json", Port.json(meta, config.port.porter))
write(text .. "/" .. meta.title .. ".txt", meta.desc .. "\n")
write(out:gsub("/[^/]+$", "") .. "/port.env", Port.env(meta))

print(("port: %s (%s) in %s"):format(meta.title, meta.id, out))
