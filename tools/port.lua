-- Writes the PortMaster port for the game in src/game/meta.lua in
-- PortMaster's own layout (the install zip's), plus muOS's catalogue
-- extras and the files tools/device.sh and `make zip` read. Run from the
-- repo root: `make port` (out dir dist/port).
--   <out>/<title>.sh, <title> Bench.sh             launchers
--   <out>/<id>/{<id>.gptk, port.json, gameinfo.xml}  game folder (`make catalogue`
--                                                    adds cover.png and screenshot.png,
--                                                    deploy and `make zip` game.love)
--   <out>/muos/MUOS/info/catalogue/External - Ports/text/<title>.txt (box/ and
--   preview/ are created empty for `make catalogue`), relative to muOS's root
--   <out>/../port.env                               PORT_ID, PORT_TITLE
--   <out>/../zip.list                               the zip's top-level entries
package.path = "./?.lua;./?/init.lua;" .. package.path

local config = require("src.config")
local Port = require("src.core.port")
local meta = require("src.game.meta")

local out = arg[1] or "dist/port"
local dist = out:gsub("/[^/]+$", "")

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

local data = out .. "/" .. meta.id
local catalogue = out .. "/muos/MUOS/info/catalogue/External - Ports"
mkdir(data)
mkdir(catalogue .. "/text")
mkdir(catalogue .. "/box") -- filled by `make catalogue`
mkdir(catalogue .. "/preview")

for template, name in pairs({
    ["launcher.sh"] = Port.launcherName(meta),
    ["bench.sh"] = Port.benchName(meta),
}) do
    local path = out .. "/" .. name
    write(path, Port.launcher(read("tools/port/" .. template), meta))
    assert(os.execute("chmod +x " .. quote(path)) == 0)
end
write(data .. "/" .. meta.id .. ".gptk", Port.gptk())
write(data .. "/port.json", Port.json(meta, config.port.porter))
write(data .. "/gameinfo.xml", Port.gameinfo(meta, config.port.porter))
write(catalogue .. "/text/" .. meta.title .. ".txt", meta.desc .. "\n")
write(dist .. "/port.env", Port.env(meta))
write(dist .. "/zip.list", table.concat(Port.zipItems(meta), "\n") .. "\n")

print(("port: %s (%s) in %s"):format(meta.title, meta.id, out))
