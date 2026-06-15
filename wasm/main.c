/**
 * WASM host for Crash n Dash.
 *
 * Embeds Lua 5.1, preloads the game filesystem via Emscripten's virtual FS,
 * loads MOAI stubs, then runs main.lua. A 60Hz main-loop drives the MOAI
 * coroutine scheduler (exposed as _moai_tick in Lua-land).
 */
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <emscripten.h>
#include "lua.h"
#include "lualib.h"
#include "lauxlib.h"

static lua_State *L = NULL;

static void game_tick(void)
{
    lua_getglobal(L, "_moai_tick");
    if (lua_isfunction(L, -1)) {
        if (lua_pcall(L, 0, 0, 0) != 0) {
            fprintf(stderr, "[tick] %s\n", lua_tostring(L, -1));
            fflush(stderr);
            lua_pop(L, 1);
        }
    } else {
        lua_pop(L, 1);
    }
}

int main(void)
{
    /* Game files are preloaded into /game by Emscripten */
    if (chdir("/game") != 0) {
        fprintf(stderr, "Warning: could not chdir to /game\n");
    }

    L = luaL_newstate();
    luaL_openlibs(L);

    /* Adjust package.path so require "modules/foo" works from /game */
    lua_getglobal(L, "package");
    lua_pushstring(L, "./?.lua;./?/init.lua");
    lua_setfield(L, -2, "path");
    lua_pop(L, 1);

    /* Load MOAI API stubs */
    if (luaL_dofile(L, "moai_stubs.lua") != 0) {
        fprintf(stderr, "[stubs] %s\n", lua_tostring(L, -1));
        lua_pop(L, 1);
    }

    /* Run the game entry point */
    if (luaL_dofile(L, "main.lua") != 0) {
        fprintf(stderr, "[main] %s\n", lua_tostring(L, -1));
        lua_pop(L, 1);
    }

    /* Drive the Lua coroutine scheduler at 60 fps.
       simulate_infinite_loop=0 so main() returns normally;
       Emscripten keeps the Node/browser event loop alive via setInterval. */
    emscripten_set_main_loop(game_tick, 60, 0);

    return 0;
}
