local Port = require("src.core.port")
local meta = require("src.game.meta")

describe("meta", function()
    it("has everything the PortMaster port needs", function()
        assert.is_nil(Port.check(meta))
    end)
end)
