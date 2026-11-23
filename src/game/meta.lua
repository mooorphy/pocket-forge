-- Pure data read by conf.lua before LÖVE starts (save identity, window
-- title) and by tools/port.lua for the PortMaster port (folder, launcher
-- name, port.json, catalogue text). Rules for each key: src/core/port.lua.
return {
    id = "lumen",
    title = "Lumen",
    desc = "A small platformer in a night forest. A wisp-fox gathers the scattered light, "
        .. "relights the lanterns and wins the light back from the shadow beast.",
    genres = { "platformer" },
}
