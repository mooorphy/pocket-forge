LUAJIT ?= luajit
# macOS: the app in /Applications and Homebrew's LuaJIT. Linux (and WSL2):
# /setup's AppImage link in ~/.local/bin (else love on the PATH) and the
# system's LuaJIT; a luarocks config names it as the interpreter (luarocks
# would pick lua5.1 there) with its headers in include/luajit-2.1.
ifeq ($(shell uname -s),Darwin)
LOVE_BIN ?= /Applications/love.app/Contents/MacOS/love
LUAJIT_DIR ?= $(shell brew --prefix luajit 2>/dev/null)
ROCKS = luarocks --lua-version 5.1 --lua-dir="$(LUAJIT_DIR)"
else
LOVE_BIN ?= $(or $(wildcard $(HOME)/.local/bin/love),$(shell command -v love 2>/dev/null),love)
LUAJIT_DIR ?= /usr
ROCKS = LUAROCKS_CONFIG="$(CURDIR)/$(ROCKS_TREE)/config.lua" luarocks --lua-version 5.1
ROCKS_CONFIG = lua_interpreter = "luajit"\nvariables = { LUA_DIR = "$(LUAJIT_DIR)", \
	LUA_BINDIR = "$(LUAJIT_DIR)/bin", LUA_INCDIR = "$(LUAJIT_DIR)/include/luajit-2.1" }\n
endif
ROCKS_TREE := .rocks
LUACHECK := $(ROCKS_TREE)/bin/luacheck
BUSTED := $(ROCKS_TREE)/bin/busted
LUA_PATHS := main.lua conf.lua src tests tools presets .claude/skills
SHELL_SCRIPTS := $(wildcard .claude/hooks/*.sh tools/*.sh tools/port/*.sh)
MUOS_CATALOGUE := dist/port/muos/MUOS/info/catalogue/External - Ports

SCENE ?= all
CASE ?= all
OPTS ?=
SEED ?=
FRAMES ?=
SCREEN ?=
TARGET ?= ssh
GAME ?=
YES ?=
BACK ?=

.PHONY: run fmt fmt-check lint test game-check sim replays sounds shot bench check package shellcheck rocks \
	port catalogue zip deploy zip-install device-logs device-bench remove-examples doctor web web-run

# OPTS="key=value ..." are passed to the game's new(seed, opts); GAME=<name> plays examples/<name>/.
run:
	POCKET_FORGE_GAME="$(GAME)" "$(LOVE_BIN)" . $(foreach o,$(OPTS),--opt $(o)) $(if $(SEED),--seed $(SEED))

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
	POCKET_FORGE_GAME="$(GAME)" "$(LOVE_BIN)" . --shot "$(SCENE)" --out out/shots $(if $(FRAMES),--frames $(FRAMES)) $(if $(SCREEN),--screen $(SCREEN))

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

# The game in a browser: dist/web/ with love.js (LÖVE 11.5 as WebAssembly) in a handheld
# (tools/web/), for any web server that sends the headers in dist/web/.htaccess.
# BACK=<url> adds a "Back" link to the page that embeds the game.
web: package
	@LUAJIT="$(LUAJIT)" BACK="$(BACK)" sh tools/web.sh

# Plays dist/web/ at http://127.0.0.1:8000/ with those headers.
web-run: web
	python3 tools/web_serve.py dist/web 8000

# The PortMaster port from src/game/meta.lua: dist/port/ (PortMaster's layout plus muos/),
# dist/port.env and dist/zip.list.
port:
	@rm -rf dist/port
	$(LUAJIT) tools/port.lua dist/port

# The cover and preview (Game.catalogue): muOS's catalogue art, and cover.png and
# screenshot.png in the game folder for PortMaster and EmulationStation.
catalogue: port
	"$(LOVE_BIN)" . --shot catalogue --out "$(MUOS_CATALOGUE)"
	@. dist/port.env && \
		cp "$(MUOS_CATALOGUE)/box/$$PORT_TITLE.png" "dist/port/$$PORT_ID/cover.png" && \
		cp "$(MUOS_CATALOGUE)/preview/$$PORT_TITLE.png" "dist/port/$$PORT_ID/screenshot.png"

# PortMaster's install zip, dist/<id>.zip: into PortMaster's autoinstall folder on
# any firmware (make zip-install), or the file to share.
zip: package catalogue
	@. dist/port.env && cp dist/game.love "dist/port/$$PORT_ID/" && rm -f "dist/$$PORT_ID.zip" && \
		(cd dist/port && zip -9 -q -r "../$$PORT_ID.zip" -@ -x '*.DS_Store' < ../zip.list) && \
		echo "dist/$$PORT_ID.zip ($$(du -k "dist/$$PORT_ID.zip" | cut -f1) KB, build $$(cat dist/build.txt))"

# TARGET=ssh (default, Wi-Fi) or TARGET=sd (card mounted on the Mac); settings in tools/device.env.
deploy: package catalogue
	@TARGET="$(TARGET)" LUAJIT="$(LUAJIT)" sh tools/device.sh deploy

# The zip into PortMaster's autoinstall folder; PortMaster installs it on its next start.
zip-install: zip
	@TARGET="$(TARGET)" LUAJIT="$(LUAJIT)" sh tools/device.sh zip-install

device-logs: port
	@TARGET="$(TARGET)" LUAJIT="$(LUAJIT)" sh tools/device.sh device-logs

# Runs CASE (default all) on the device, one process per case; you start "<title> Bench" from the Ports menu.
device-bench: package catalogue
	@TARGET="$(TARGET)" CASE="$(CASE)" LOVE_BIN="$(LOVE_BIN)" LUAJIT="$(LUAJIT)" sh tools/device.sh device-bench

shellcheck:
	shellcheck $(SHELL_SCRIPTS)

rocks:
	$(if $(ROCKS_CONFIG),@mkdir -p $(ROCKS_TREE) && printf '$(ROCKS_CONFIG)' > $(ROCKS_TREE)/config.lua)
	$(ROCKS) --tree $(ROCKS_TREE) install luacheck
	$(ROCKS) --tree $(ROCKS_TREE) install busted

# Checks this computer (and the handheld, when tools/device.env exists); /setup fixes what it finds.
doctor:
	@LOVE_BIN="$(LOVE_BIN)" LUAJIT="$(LUAJIT)" sh tools/doctor.sh

# Deletes examples/ (they stay in git history); YES=1 skips the question.
remove-examples:
	@YES="$(YES)" sh tools/examples.sh remove
