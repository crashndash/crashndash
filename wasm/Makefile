# ---------------------------------------------------------------------------
# Crash n Dash – WASM build
#
# Requires Emscripten (emsdk) and Lua 5.1.5 source. Both paths can be
# overridden on the command line or via environment variables:
#
#   make EMSDK=~/emsdk LUA_SRC=~/lua-5.1.5/src
#
# Run "make" from this directory to produce index.html / index.wasm / index.data.
# Serve the output directory with any static HTTP server to play in a browser.
# ---------------------------------------------------------------------------

EMSDK     ?= $(HOME)/emsdk
EMCC      := $(EMSDK)/upstream/emscripten/emcc

LUA_SRC   ?= $(HOME)/lua-5.1.5/src

# All Lua 5.1.5 core object files (excludes the standalone lua.c / luac.c)
LUA_SRCS  := \
	$(LUA_SRC)/lapi.c      \
	$(LUA_SRC)/lauxlib.c   \
	$(LUA_SRC)/lbaselib.c  \
	$(LUA_SRC)/lcode.c     \
	$(LUA_SRC)/ldebug.c    \
	$(LUA_SRC)/ldo.c       \
	$(LUA_SRC)/ldump.c     \
	$(LUA_SRC)/lfunc.c     \
	$(LUA_SRC)/lgc.c       \
	$(LUA_SRC)/linit.c     \
	$(LUA_SRC)/liolib.c    \
	$(LUA_SRC)/llex.c      \
	$(LUA_SRC)/lmathlib.c  \
	$(LUA_SRC)/lmem.c      \
	$(LUA_SRC)/loadlib.c   \
	$(LUA_SRC)/lobject.c   \
	$(LUA_SRC)/lopcodes.c  \
	$(LUA_SRC)/loslib.c    \
	$(LUA_SRC)/lparser.c   \
	$(LUA_SRC)/lstate.c    \
	$(LUA_SRC)/lstring.c   \
	$(LUA_SRC)/lstrlib.c   \
	$(LUA_SRC)/ltable.c    \
	$(LUA_SRC)/ltablib.c   \
	$(LUA_SRC)/ltm.c       \
	$(LUA_SRC)/lundump.c   \
	$(LUA_SRC)/lvm.c       \
	$(LUA_SRC)/ldblib.c    \
	$(LUA_SRC)/lzio.c

GAME_DIR  := $(abspath ..)
WASM_OUT  := $(abspath .)

# ---------------------------------------------------------------------------
# Compiler / linker flags
# ---------------------------------------------------------------------------

CFLAGS := \
	-O2 \
	-I$(LUA_SRC) \
	-DLUA_USE_POSIX

# Emscripten link flags
EM_FLAGS := \
	-s WASM=1 \
	-s INITIAL_MEMORY=134217728 \
	-s ALLOW_MEMORY_GROWTH=1 \
	-s FORCE_FILESYSTEM=1 \
	-s ASSERTIONS=1 \
	-s EXPORTED_RUNTIME_METHODS='["ccall","cwrap"]'

# Game assets preloaded into the virtual filesystem under /game
PRELOAD := \
	--preload-file $(GAME_DIR)/main.lua@/game/main.lua \
	--preload-file $(GAME_DIR)/default.config.lua@/game/default.config.lua \
	--preload-file $(GAME_DIR)/modules@/game/modules \
	--preload-file $(GAME_DIR)/elements@/game/elements \
	--preload-file $(GAME_DIR)/states@/game/states \
	--preload-file $(GAME_DIR)/levels@/game/levels \
	--preload-file $(GAME_DIR)/levels_special@/game/levels_special \
	--preload-file $(GAME_DIR)/platforms@/game/platforms \
	--preload-file $(GAME_DIR)/gfx@/game/gfx \
	--preload-file $(GAME_DIR)/sound@/game/sound \
	--preload-file moai_stubs.lua@/game/moai_stubs.lua \
	--preload-file socket_stub.lua@/game/socket.lua \
	--preload-file socket@/game/socket

SHELL_FILE := --shell-file shell.html

# ---------------------------------------------------------------------------
# Targets
# ---------------------------------------------------------------------------

.PHONY: all clean

all: index.html

index.html: main.c moai_stubs.lua socket_stub.lua shell.html
	$(EMCC) $(CFLAGS) main.c $(LUA_SRCS) \
		$(EM_FLAGS) \
		$(PRELOAD) \
		$(SHELL_FILE) \
		-o index.html

clean:
	rm -f index.html index.js index.wasm index.data
