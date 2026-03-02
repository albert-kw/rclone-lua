/* C shim to expose librclone functions as a Lua 5.3 C module.
 * Build this into a shared object named 'librclone.so' and place it on
 * package.cpath (for example: lua_modules/lib/lua/5.3/librclone.so)
 */

#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>

#include "../../rclone/librclone.h"
#include <stdio.h>
#include <unistd.h>
#include <dlfcn.h>
#ifndef RTLD_DEFAULT
#define RTLD_DEFAULT ((void *) 0)
#endif
#include <limits.h>
#include <stdlib.h>
#include <string.h>

/* forward declaration for dladdr lookup of this module */
int luaopen_librclone(lua_State *L);

// Function pointers for librclone symbols. We look these up at runtime
// with dlsym so the Lua module can be loaded even when librclone doesn't
// export optional helpers.
static void (*rclone_initialize_fn)(void) = NULL;
static void (*rclone_finalize_fn)(void) = NULL;
static struct RcloneRPCResult (*rclone_rpc_fn)(char*, char*) = NULL;
static void (*rclone_free_string_fn)(char*) = NULL;
static struct RcloneRPCResult (*rclone_rcat_file_fn)(char*, char*, char*) = NULL;
static struct RcloneRPCResult (*rclone_rcat_fd_fn)(char*, char*, int) = NULL;

static void ensure_syms(void) {
    if (rclone_rpc_fn != NULL || rclone_initialize_fn != NULL) return;

    /* 1) Try to find symbols in already loaded objects */
    rclone_initialize_fn = (void(*)(void))dlsym(RTLD_DEFAULT, "RcloneInitialize");
    rclone_finalize_fn = (void(*)(void))dlsym(RTLD_DEFAULT, "RcloneFinalize");
    rclone_rpc_fn = (struct RcloneRPCResult (*)(char*, char*))dlsym(RTLD_DEFAULT, "RcloneRPC");
    rclone_free_string_fn = (void(*)(char*))dlsym(RTLD_DEFAULT, "RcloneFreeString");
    rclone_rcat_file_fn = (struct RcloneRPCResult (*)(char*, char*, char*))dlsym(RTLD_DEFAULT, "RcloneRcatFromFile");
    rclone_rcat_fd_fn = (struct RcloneRPCResult (*)(char*, char*, int))dlsym(RTLD_DEFAULT, "RcloneRcatFromFD");
    if (rclone_rpc_fn != NULL) return; /* core symbols available */

    /* 2) Try RCLONE_LIB_PATH env var if provided */
    const char *env = getenv("RCLONE_LIB_PATH");
    void *h = NULL;
    if (env != NULL && *env != '\0') {
        h = dlopen(env, RTLD_NOW | RTLD_GLOBAL);
        if (h != NULL) {
            rclone_initialize_fn = (void(*)(void))dlsym(RTLD_DEFAULT, "RcloneInitialize");
            rclone_finalize_fn = (void(*)(void))dlsym(RTLD_DEFAULT, "RcloneFinalize");
            rclone_rpc_fn = (struct RcloneRPCResult (*)(char*, char*))dlsym(RTLD_DEFAULT, "RcloneRPC");
            rclone_free_string_fn = (void(*)(char*))dlsym(RTLD_DEFAULT, "RcloneFreeString");
            rclone_rcat_file_fn = (struct RcloneRPCResult (*)(char*, char*, char*))dlsym(RTLD_DEFAULT, "RcloneRcatFromFile");
            rclone_rcat_fd_fn = (struct RcloneRPCResult (*)(char*, char*, int))dlsym(RTLD_DEFAULT, "RcloneRcatFromFD");
            if (rclone_rpc_fn != NULL) return;
        }
    }

    /* 3) Try to find a bundled native librclone next to this module via dladdr(luaopen_librclone)
       Prefer a side-by-side file named 'librclone_native.so' (avoids colliding with the Lua module)
       and also accept 'librclone.so' as a fallback. We search the module directory and its parent.

       Note: when packaging with LuaRocks we will install the native shared object into
       lib/lua/5.3/librclone_native.so (or librclone.so if you prefer). The prepack script
       populates lib/ so dladdr-based lookup should find the side-by-side native library. */
    {
        Dl_info info;
        if (dladdr((void*)luaopen_librclone, &info) != 0 && info.dli_fname != NULL) {
            char pathbuf[PATH_MAX];
            strncpy(pathbuf, info.dli_fname, sizeof(pathbuf) - 1);
            pathbuf[sizeof(pathbuf) - 1] = '\0';
            char *p = strrchr(pathbuf, '/');
            if (p) {
                *p = '\0'; /* module directory */
                char candidate1[PATH_MAX];
                char candidate2[PATH_MAX];
                char candidate3[PATH_MAX];
                snprintf(candidate1, sizeof(candidate1), "%s/librclone_native.so", pathbuf);
                snprintf(candidate2, sizeof(candidate2), "%s/librclone.so", pathbuf);
                /* parent directory */
                char parent[PATH_MAX];
                strncpy(parent, pathbuf, sizeof(parent) - 1);
                parent[sizeof(parent) - 1] = '\0';
                char *q = strrchr(parent, '/');
                if (q) { *q = '\0'; snprintf(candidate3, sizeof(candidate3), "%s/librclone_native.so", parent); }
                else { candidate3[0] = '\0'; }

                const char *cands[] = { candidate1, candidate3, candidate2, NULL };
                for (const char **cp = cands; *cp; ++cp) {
                    if ((*cp)[0] && access(*cp, R_OK) == 0) {
                        h = dlopen(*cp, RTLD_NOW | RTLD_GLOBAL);
                        if (h != NULL) {
                            rclone_initialize_fn = (void(*)(void))dlsym(RTLD_DEFAULT, "RcloneInitialize");
                            rclone_finalize_fn = (void(*)(void))dlsym(RTLD_DEFAULT, "RcloneFinalize");
                            rclone_rpc_fn = (struct RcloneRPCResult (*)(char*, char*))dlsym(RTLD_DEFAULT, "RcloneRPC");
                            rclone_free_string_fn = (void(*)(char*))dlsym(RTLD_DEFAULT, "RcloneFreeString");
                            rclone_rcat_file_fn = (struct RcloneRPCResult (*)(char*, char*, char*))dlsym(RTLD_DEFAULT, "RcloneRcatFromFile");
                            rclone_rcat_fd_fn = (struct RcloneRPCResult (*)(char*, char*, int))dlsym(RTLD_DEFAULT, "RcloneRcatFromFD");
                            if (rclone_rpc_fn != NULL) return;
                        }
                    }
                }
            }
        }
    }

    /* 4) Fallback: try to dlopen the default names (native preferred) */
    h = dlopen("librclone_native.so", RTLD_NOW | RTLD_GLOBAL);
    if (h == NULL) h = dlopen("librclone.so", RTLD_NOW | RTLD_GLOBAL);
    if (h != NULL) {
        rclone_initialize_fn = (void(*)(void))dlsym(RTLD_DEFAULT, "RcloneInitialize");
        rclone_finalize_fn = (void(*)(void))dlsym(RTLD_DEFAULT, "RcloneFinalize");
        rclone_rpc_fn = (struct RcloneRPCResult (*)(char*, char*))dlsym(RTLD_DEFAULT, "RcloneRPC");
        rclone_free_string_fn = (void(*)(char*))dlsym(RTLD_DEFAULT, "RcloneFreeString");
        rclone_rcat_file_fn = (struct RcloneRPCResult (*)(char*, char*, char*))dlsym(RTLD_DEFAULT, "RcloneRcatFromFile");
        rclone_rcat_fd_fn = (struct RcloneRPCResult (*)(char*, char*, int))dlsym(RTLD_DEFAULT, "RcloneRcatFromFD");
    }
}

static int l_initialize(lua_State *L) {
    ensure_syms();
    if (!rclone_initialize_fn) return luaL_error(L, "librclone: RcloneInitialize not available");
    rclone_initialize_fn();
    lua_pushboolean(L, 1);
    return 1;
}

static int l_finalize(lua_State *L) {
    ensure_syms();
    if (!rclone_finalize_fn) return luaL_error(L, "librclone: RcloneFinalize not available");
    rclone_finalize_fn();
    lua_pushboolean(L, 1);
    return 1;
}

static int l_rpc(lua_State *L) {
    ensure_syms();
    if (!rclone_rpc_fn) return luaL_error(L, "librclone: RcloneRPC not available");
    const char *method = luaL_checkstring(L, 1);
    const char *input = "{}";
    if (lua_gettop(L) >= 2 && !lua_isnil(L, 2)) {
        input = luaL_checkstring(L, 2);
    }
    struct RcloneRPCResult res = rclone_rpc_fn((char*)method, (char*)input);
    if (res.Output == NULL) {
        lua_pushnil(L);
    } else {
        lua_pushstring(L, res.Output);
        if (rclone_free_string_fn) rclone_free_string_fn(res.Output); else free(res.Output);
    }
    lua_pushinteger(L, (lua_Integer)res.Status);
    return 2;
}

static int l_rcat_from_file(lua_State *L) {
    ensure_syms();
    if (!rclone_rcat_file_fn) {
        lua_pushnil(L);
        lua_pushinteger(L, 501); // Not Implemented
        return 2;
    }
    const char *dstFs = luaL_checkstring(L, 1);
    const char *dstRemote = luaL_checkstring(L, 2);
    const char *srcPath = luaL_checkstring(L, 3);
    struct RcloneRPCResult res = rclone_rcat_file_fn((char*)dstFs, (char*)dstRemote, (char*)srcPath);
    if (res.Output == NULL) {
        lua_pushnil(L);
    } else {
        lua_pushstring(L, res.Output);
        if (rclone_free_string_fn) rclone_free_string_fn(res.Output); else free(res.Output);
    }
    lua_pushinteger(L, (lua_Integer)res.Status);
    return 2;
}

static int l_rcat_from_fd(lua_State *L) {
    ensure_syms();
    if (!rclone_rcat_fd_fn) {
        lua_pushnil(L);
        lua_pushinteger(L, 501);
        return 2;
    }
    const char *dstFs = luaL_checkstring(L, 1);
    const char *dstRemote = luaL_checkstring(L, 2);
    int fd = luaL_checkinteger(L, 3);
    struct RcloneRPCResult res = rclone_rcat_fd_fn((char*)dstFs, (char*)dstRemote, fd);
    if (res.Output == NULL) {
        lua_pushnil(L);
    } else {
        lua_pushstring(L, res.Output);
        if (rclone_free_string_fn) rclone_free_string_fn(res.Output); else free(res.Output);
    }
    lua_pushinteger(L, (lua_Integer)res.Status);
    return 2;
}

// Return file descriptor for a Lua file handle (io.*). This uses the internal
// luaL_Stream structure provided by lauxlib to obtain the FILE* and then
// calls fileno(3). Note: this exposes the underlying descriptor; the caller
// must be careful about ownership / closing semantics.
static int l_fileno(lua_State *L) {
    luaL_Stream *p = (luaL_Stream *)luaL_checkudata(L, 1, LUA_FILEHANDLE);
    if (p == NULL || p->f == NULL) {
        return luaL_error(L, "invalid file handle");
    }
    int fd = fileno(p->f);
    lua_pushinteger(L, (lua_Integer)fd);
    return 1;
}

// Helper: does the underlying librclone export the Rcat helpers?
static int l_has_rcat(lua_State *L) {
    void *sym1 = dlsym(RTLD_DEFAULT, "RcloneRcatFromFile");
    void *sym2 = dlsym(RTLD_DEFAULT, "RcloneRcatFromFD");
    lua_pushboolean(L, (sym1 != NULL) || (sym2 != NULL));
    return 1;
}

int luaopen_librclone(lua_State *L) {
    static const luaL_Reg funcs[] = {
        {"initialize", l_initialize},
        {"finalize", l_finalize},
        {"rpc", l_rpc},
        {"rcat_from_file", l_rcat_from_file},
        {"rcat_from_fd", l_rcat_from_fd},
        {"fileno", l_fileno},
        {"has_rcat", l_has_rcat},
        {NULL, NULL}
    };
#if LUA_VERSION_NUM >= 502
    luaL_newlib(L, funcs);
#else
    luaL_register(L, "librclone", funcs);
#endif
    return 1;
}
