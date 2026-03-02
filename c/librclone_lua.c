/* C shim to expose librclone functions as a Lua 5.3 C module.
 * Build this into a shared object named 'librclone.so' and place it on
 * package.cpath (for example: lua_modules/lib/lua/5.3/librclone.so)
 */

#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>

#include "librclone.h"

static int l_initialize(lua_State *L) {
    RcloneInitialize();
    lua_pushboolean(L, 1);
    return 1;
}

static int l_finalize(lua_State *L) {
    RcloneFinalize();
    lua_pushboolean(L, 1);
    return 1;
}

static int l_rpc(lua_State *L) {
    const char *method = luaL_checkstring(L, 1);
    const char *input = "{}";
    if (lua_gettop(L) >= 2 && !lua_isnil(L, 2)) {
        input = luaL_checkstring(L, 2);
    }
    struct RcloneRPCResult res = RcloneRPC(method, input);
    if (res.Output == NULL) {
        lua_pushnil(L);
    } else {
        lua_pushstring(L, res.Output);
        RcloneFreeString(res.Output);
    }
    lua_pushinteger(L, (lua_Integer)res.Status);
    return 2;
}

int luaopen_librclone(lua_State *L) {
    static const luaL_Reg funcs[] = {
        {"initialize", l_initialize},
        {"finalize", l_finalize},
        {"rpc", l_rpc},
        {NULL, NULL}
    };
#if LUA_VERSION_NUM >= 502
    luaL_newlib(L, funcs);
#else
    luaL_register(L, "librclone", funcs);
#endif
    return 1;
}
