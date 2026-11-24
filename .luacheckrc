std = "luajit+love"
max_line_length = 120
exclude_files = { ".rocks/**", "lib/**", "dist/**", "out/**", "examples/**" }

-- Pure logic must stay testable without LÖVE.
files["src/core/**/*.lua"] = { std = "luajit" }
files["src/config.lua"] = { std = "luajit" }
files["tools/**/*.lua"] = { std = "luajit" }
files["presets/**/*.lua"] = { std = "luajit" }
files["tests/unit/**/*.lua"] = { std = "luajit+busted" }

-- Any game (and the skeleton /new-game installs): only the drawing files
-- may use LÖVE, everything else stays pure so busted and game-check can
-- load it.
for _, root in ipairs({ "src/game", ".claude/skills/new-game/skeleton/src/game" }) do
    files[root .. "/**/*.lua"] = { std = "luajit" }
    for _, drawing in ipairs({ "/view.lua", "/view/**/*.lua", "/screens.lua", "/cover.lua" }) do
        files[root .. drawing] = { std = "luajit+love" }
    end
end
files[".claude/skills/new-game/skeleton/tests/unit/**/*.lua"] = { std = "luajit+busted" }
