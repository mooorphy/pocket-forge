-- Pure data read by conf.lua before LÖVE starts (save identity, window
-- title) and by tools/port.lua for the PortMaster port (folder, launcher
-- name, port.json, catalogue text). Rules for each key: src/core/port.lua.
-- /new-game fills these from docs/game.md.
return {
    id = "new-game",
    title = "New Game",
    desc = "A small game for Anbernic handhelds, made with pocket-forge.",
    genres = { "other" },
}
