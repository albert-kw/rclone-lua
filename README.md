# rclone-lua

Lightweight Lua bindings for rclone using the librclone C shared library.

This package provides a small, dependency-light Lua API that calls into
`librclone` (the C shared library built from the rclone project) via a Lua
C shim. It exposes a thin wrapper around the rclone RC (remote control)
interface so you can use rclone functionality from plain Lua 5.3 programs.

Quick start

- Build rclone's `librclone` shared library (from the rclone repo):

  go build --buildmode=c-shared -o librclone.so github.com/rclone/rclone/librclone

- Build the Lua C shim and place it under the project's `lua_modules` tree:

  ./build.sh

- Install `lua-cjson` into the project's local luarocks tree (Lua 5.3):

  ./scripts/install_cjson.sh

- Run the example or tests:

  lua5.3 examples/quickstart.lua
  lua5.3 tests/test_rc.lua

Notes
- The native `librclone` shared library must be present and accessible. You
  can set `RCLONE_LIB_PATH` to point to the library path if needed, or place
  `librclone.so` in a directory on `LD_LIBRARY_PATH`.
- The library requires `lua-cjson` compiled for Lua 5.3; use the included
  `scripts/install_cjson.sh` to install it into the local `lua_modules`.
- The API supports passing either a remote name string (e.g. "s3:bucket")
  or a config table as the `fs` parameter to rc calls (this allows using
  dynamic per-call configs without writing rclone config files).

Next steps / TODO

1) Add more high-level helpers (copy/sync/upload streaming) and tests.
2) Add CI steps to build rclone's librclone and run the test suite.
3) Improve docs and examples for provider configs and Remote objects.
