rclone-lua — Usage

This document explains how to build, install and use the `rclone-lua` library from Lua 5.3 programs.

Prerequisites
- Go 1.25 (required to build `librclone.so`).
- Lua 5.3 and development headers (`liblua5.3-dev`).
- `luarocks` and a C compiler (`gcc`) to build the Lua C module.

Key repository files
- `rclone-lua/scripts/prepack.sh` — builds `librclone.so` and the Lua C shim and places them under `rclone-lua/lib/` for packaging.
- `rclone-lua/rclone-0.1-1.rockspec` — rockspec updated to include the native `.so` when packaging.
- `rclone-lua/c/librclone_lua.c` — the Lua C shim; performs runtime dlopen/dlsym lookup for `librclone`.
- `.github/workflows/ci.yml` — CI job that builds `librclone` and runs `prepack.sh`.

Quick start (development)

1. Ensure Go 1.25 is available on PATH (CI uses `actions/setup-go@v4` with `go-version: '1.25'`).

2. Build the native library and the Lua C module and copy them into the local `lib/` packaging directory:

```bash
# make sure go1.25 is on PATH, then:
PATH=$HOME/.local/go1.25/bin:$PATH ./rclone-lua/scripts/prepack.sh
```

3. Install the rock into a project-local tree (recommended) or system-wide:

```bash
# project-local install
cd rclone-lua
luarocks install --tree=./lua_modules rclone-lua-0.1-1.rockspec

# or system-wide
luarocks make rclone-lua-0.1-1.rockspec
```

Runtime bootstrap (consumer app)

If you installed to a project-local tree, add the local `lua_modules` paths at the top of your script before `require`:

```lua
-- top of main.lua
package.path = "./lua_modules/share/lua/5.3/?.lua;./lua_modules/share/lua/5.3/?/init.lua;" .. package.path
package.cpath = "./lua_modules/lib/lua/5.3/?.so;" .. package.cpath

local rclone = require('rclone')
```

If the installed rock contains the native `librclone.so` (packed via `prepack.sh`/rockspec), the C shim will try to load the native shared object next to the module automatically.

Environment variables
- `RCLONE_LIB_PATH` — full path to a `librclone.so` to use (takes precedence). Example:

```bash
RCLONE_LIB_PATH=/full/path/to/rclone/librclone.so lua5.3 main.lua
```

- `LD_LIBRARY_PATH` — alternate way to make `librclone.so` discoverable by the dynamic loader.

Basic usage examples

Minimal copy/put example (uses native rcat when available):

```lua
package.path = "./lua_modules/share/lua/5.3/?.lua;" .. package.path
package.cpath = "./lua_modules/lib/lua/5.3/?.so;" .. package.cpath

local rclone = require('rclone')

rclone.initialize()
local fs = rclone.make_fs('local', { _root = '.' })

-- Put content or path. If content is a path to an existing file, the native
-- rcat path is preferred when available.
local ok, res_or_err = rclone.api.put(fs, 'dst.txt', 'hello world')
if not ok then error(res_or_err) end

-- List files
local listing, status = rclone.api.list(fs, '')
print('status', status)
for _, item in ipairs(listing) do print(item.Name) end

rclone.finalize()
```

Call RC directly (low-level):

```lua
local rc = require('rclone').rc
local out, status = rc.rpc('core/version', '{}')
print('status', status)
print(out.version)
```

Use native rcat helpers directly (optional):

```lua
-- you can call the native module directly when you need lower-level control
local native_ok, native = pcall(require, 'librclone')
if native_ok and native.has_rcat() then
  local out, status = native.rcat_from_file('local:', 'dest.txt', '/tmp/src.txt')
  print('status', status, out)
end
```

Streaming upload from file descriptor

```lua
local native = require('librclone') -- rclone module also exposes native under rclone.rc._native
local f = io.open('large.bin','rb')
local fd = native.fileno(f)
local out, status = native.rcat_from_fd('local:', 'remote.bin', fd)
f:close()
```

API reference (quick)
- `rclone.initialize()` / `rclone.finalize()` — start/stop the embedded librclone.
- `rclone.rc.rpc(method, input)` — call rclone RC methods. `input` may be a table or JSON string.
- `rclone.api` — high-level helpers: `put`, `stat`, `list`, `copyfile`, `movefile`, `mkdir`, `delete`, `rmdir`, `purge`, `size`, `about`, `hashsum`, etc.
- `rclone.make_fs(name, config)` — create a filesystem config table useful as `srcFs`/`dstFs` params.
- Native C shim (`librclone`): `initialize`, `finalize`, `rpc`, `rcat_from_file`, `rcat_from_fd`, `fileno`, `has_rcat`.

Running the test-suite

Unit & integration tests are in `rclone-lua/tests/`.

Troubleshooting
- "module 'rclone' not found": ensure `package.path`/`package.cpath` point to the `lua_modules` tree or install the rock system-wide.
- "undefined symbol" / loader errors: verify `rclone/librclone.so` was built with Go 1.25, re-run `./rclone-lua/scripts/prepack.sh` and rebuild the Lua C module.
- `lua-cjson` missing: run `./rclone-lua/scripts/install_cjson.sh` or `luarocks --tree=./lua_modules install lua-cjson`.
- Native rcat helpers not available: check `require('librclone').has_rcat()` or `rclone.rc.native_available()`; rebuild `librclone` exposing `RcloneRcatFromFile`/`RcloneRcatFromFD`.

Packaging & distribution notes
- Binary rocks are platform-specific. Use CI (one build per target OS/arch) to produce per-platform `.rock` files.
- The repository contains a CI workflow (`.github/workflows/ci.yml`) that builds `librclone` and runs `prepack.sh`.

Next steps (suggested)
1. Add a small `examples/` directory with `put.lua`, `list.lua`, and `stream_upload.lua` (I can create these if you want).
2. If you publish a rock on luarocks.org, produce binary rocks per target platform (CI can build and attach them).

If you want, I can also add example scripts under `rclone-lua/examples/` and a short README snippet linking to this `USAGE.md`.
