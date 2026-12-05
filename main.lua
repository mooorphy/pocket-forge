-- In a browser (love.js, `make web`) LÖVE runs without LuaJIT: no `bit`.
if not pcall(require, "bit") then
    package.loaded.bit = require("src.core.purebit")
end

local app = require("src.engine.app")

function love.load(args)
    app.load(args)
end
