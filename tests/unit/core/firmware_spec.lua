local Firmware = require("src.core.firmware")

-- Probe output as the four firmwares print it; muOS is the SP's real output.
local PROBES = {
    muos = "marker=muos\ncontrol=/mnt/mmc/MUOS/PortMaster\nruntime=yes\ncfw=muOS\nversion=2606.0_ANDROMEDA\n"
        .. "device=RG35XX-SP\n",
    knulli = "marker=knulli\ncontrol=/userdata/system/.local/share/PortMaster\ncfw=knulli\nversion=20250101\n"
        .. "device=RG40XX-H\n",
    rocknix = "marker=rocknix\ncontrol=/storage/roms/ports/PortMaster\nruntime=yes\ncfw=ROCKNIX\n"
        .. "version=20250301\ndevice=RG353V\n",
    arkos = "marker=arkos\ncontrol=/opt/system/Tools/PortMaster\nruntime=yes\ncfw=ArkOS\nversion=12172024\n"
        .. "device=RG351MP\n",
}

describe("firmware", function()
    it("finds each firmware and its root and layout", function()
        local want = {
            muos = { "muOS", "/mnt/mmc", "muos" },
            knulli = { "Knulli", "/userdata/roms", "es" },
            rocknix = { "ROCKNIX", "/storage/roms", "es" },
            arkos = { "ArkOS", "/roms", "es" },
        }
        for key, w in pairs(want) do
            local fw = assert(Firmware.detect(PROBES[key]), key)
            assert.equals(key, fw.key)
            assert.equals(w[1], fw.name, key)
            assert.equals(w[2], fw.root, key)
            assert.equals(w[3], fw.layout, key)
        end
    end)

    it("takes the version, device, control folder and runtime from the probe", function()
        local fw = Firmware.detect(PROBES.muos)
        assert.equals("2606.0_ANDROMEDA", fw.version)
        assert.equals("RG35XX-SP", fw.device)
        assert.equals("/mnt/mmc/MUOS/PortMaster", fw.control)
        assert.is_true(fw.runtime)
        assert.is_false(Firmware.detect(PROBES.knulli).runtime)
    end)

    it("uses ArkOS's second card and an explicit root", function()
        assert.equals("/roms2", Firmware.detect(PROBES.arkos .. "roms2=yes\n").root)
        assert.equals("/mnt/sdcard", Firmware.detect(PROBES.muos, { root = "/mnt/sdcard" }).root)
    end)

    it("falls back to PortMaster's name without a marker", function()
        local fw =
            Firmware.detect("control=/storage/roms/ports/PortMaster\ncfw=ROCKNIX\nversion=1\n")
        assert.equals("rocknix", fw.key)
    end)

    it("names what it found when nothing is supported", function()
        local fw, problem = Firmware.detect("cfw=Batocera\nversion=41\n")
        assert.is_nil(fw)
        assert.is_truthy(problem:find("Batocera", 1, true))
        assert.is_truthy(problem:find("muOS", 1, true))
        fw, problem = Firmware.detect("")
        assert.is_nil(fw)
        assert.is_truthy(problem:find("nothing known", 1, true))
    end)

    it("leaves out an unknown version and an empty device", function()
        local fw = Firmware.detect("marker=muos\ncfw=muOS\nversion=Unknown\ndevice=\n")
        assert.is_nil(fw.version)
        assert.is_nil(fw.device)
        assert.is_nil(fw.control)
    end)

    it("reads a card's folders, muOS first", function()
        assert.equals("muos", Firmware.card("MUOS\nROMS\nports\n").layout)
        local knulli = Firmware.card("roms/ports\n")
        assert.equals("es", knulli.layout)
        assert.equals("roms", knulli.root)
        assert.equals("", Firmware.card("ports\n").root)
        local fw, problem = Firmware.card("")
        assert.is_nil(fw)
        assert.is_truthy(problem:find("TARGET=ssh", 1, true))
    end)

    it("puts the launchers where each layout's menu looks", function()
        assert.equals("ROMS/Ports", Firmware.scriptsDir("muos"))
        assert.equals("ports", Firmware.scriptsDir("es"))
    end)

    it("writes the result as quoted shell assignments", function()
        local sh = Firmware.shell(Firmware.detect(PROBES.muos, { root = "/mnt/it's" }))
        assert.is_truthy(sh:find("FW_NAME='muOS'\n", 1, true))
        assert.is_truthy(sh:find("FW_ROOT='/mnt/it'\\''s'\n", 1, true))
        assert.is_truthy(sh:find("FW_SCRIPTS='ROMS/Ports'\n", 1, true))
        assert.is_truthy(sh:find("FW_RUNTIME='yes'\n", 1, true))
    end)

    it("probes with plain sh and checks the markers of every firmware", function()
        for _, fw in ipairs(Firmware.LIST) do
            assert.is_truthy(Firmware.PROBE:find(fw.key, 1, true), fw.key)
        end
        local ok = os.execute("sh -n -c " .. ("'%s'"):format(Firmware.PROBE:gsub("'", "'\\''")))
        assert.equals(0, ok)
    end)
end)
