std = "luajit+love"
max_line_length = 120
exclude_files = { ".rocks/**", "lib/**", "dist/**", "out/**", "examples/**" }

-- Pure logic must stay testable without LÖVE.
files["src/core/**/*.lua"] = { std = "luajit" }
files["src/config.lua"] = { std = "luajit" }
files["tools/**/*.lua"] = { std = "luajit" }
-- Game modules that make game-check and busted load without LÖVE.
files["src/game/check.lua"] = { std = "luajit" }
files["src/game/platformer/**/*.lua"] = { std = "luajit" }
files["src/game/levels/**/*.lua"] = { std = "luajit" }
files["src/game/art/**/*.lua"] = { std = "luajit" }
files["src/game/anim.lua"] = { std = "luajit" }
files["src/game/fx.lua"] = { std = "luajit" }
files["tests/unit/**/*.lua"] = { std = "luajit+busted" }
