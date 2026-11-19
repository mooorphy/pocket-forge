std = "luajit+love"
max_line_length = 120
exclude_files = { ".rocks/**", "lib/**", "dist/**", "out/**", "examples/**" }

-- Pure logic must stay testable without LÖVE.
files["src/core/**/*.lua"] = { std = "luajit" }
files["src/config.lua"] = { std = "luajit" }
files["tools/**/*.lua"] = { std = "luajit" }
files["tests/unit/**/*.lua"] = { std = "luajit+busted" }
