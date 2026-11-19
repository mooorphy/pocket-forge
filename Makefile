LOVE_BIN ?= /Applications/love.app/Contents/MacOS/love
LUAJIT ?= luajit
LUAJIT_DIR ?= $(shell brew --prefix luajit 2>/dev/null)
ROCKS_TREE := .rocks
LUACHECK := $(ROCKS_TREE)/bin/luacheck
BUSTED := $(ROCKS_TREE)/bin/busted
LUA_PATHS := main.lua conf.lua src tests tools
SHELL_SCRIPTS := $(wildcard .claude/hooks/*.sh)

SCENE ?= all
CASE ?= all
OPTS ?=
SEED ?=
FRAMES ?=

.PHONY: run fmt fmt-check lint test game-check sim replays sounds shot bench check package shellcheck rocks

# OPTS="key=value ..." are passed to the game's new(seed, opts).
run:
	"$(LOVE_BIN)" . $(foreach o,$(OPTS),--opt $(o)) $(if $(SEED),--seed $(SEED))

fmt:
	stylua $(LUA_PATHS)

fmt-check:
	stylua --check $(LUA_PATHS)

lint:
	$(LUACHECK) $(LUA_PATHS)

test:
	$(BUSTED)

# The game's content checks (src/game/check.lua), pure LuaJIT.
game-check:
	$(LUAJIT) tools/game_check.lua

sim:
	"$(LOVE_BIN)" . --sim all

replays:
	"$(LOVE_BIN)" . --replay all

sounds:
	$(LUAJIT) tools/render_sounds.lua

shot:
	@mkdir -p out/shots
	"$(LOVE_BIN)" . --shot "$(SCENE)" --out out/shots $(if $(FRAMES),--frames $(FRAMES))

bench:
	@mkdir -p out
	"$(LOVE_BIN)" . --bench "$(CASE)"

check: fmt-check lint shellcheck test game-check sim replays

package:
	@mkdir -p dist
	@rm -f dist/game.love dist/build.txt
	@printf '%s%s\n' "$$(git rev-parse --short HEAD 2>/dev/null || echo dev)" "$$(git diff --quiet HEAD -- . ':!dist' 2>/dev/null || echo -dirty)" > dist/build.txt
	zip -9 -q -r dist/game.love main.lua conf.lua src assets $(wildcard lib) -x '*.DS_Store'
	zip -9 -q -j dist/game.love dist/build.txt
	@echo "dist/game.love (build $$(cat dist/build.txt))"

shellcheck:
	shellcheck $(SHELL_SCRIPTS)

rocks:
	luarocks --lua-version 5.1 --lua-dir="$(LUAJIT_DIR)" --tree $(ROCKS_TREE) install luacheck
	luarocks --lua-version 5.1 --lua-dir="$(LUAJIT_DIR)" --tree $(ROCKS_TREE) install busted
