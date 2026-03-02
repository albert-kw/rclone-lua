# rclone-lua

Lightweight Lua bindings for rclone using the librclone C shared library.

This package provides a small, dependency-light Lua API that calls into
`librclone` (the C shared library built from the rclone project) via LuaJIT FFI
(or a compatible `ffi` module). It exposes a thin wrapper around the rclone
RC (remote control) interface so you can use rclone functionality from any
Lua program.

Key points
- Requires a built `librclone` shared library (see rclone/librclone README).
- Requires LuaJIT (the module uses `ffi`) and a JSON library (`lua-cjson` or `dkjson`).
- Tests skip if `librclone` is not found.

Usage

1. Build librclone from the rclone repo:

   go build --buildmode=c-shared -o librclone.so github.com/rclone/rclone/librclone

2. Place `librclone.so` on `LD_LIBRARY_PATH` (Linux) or set environment
   variable `RCLONE_LIB_PATH` to point to the library file.

3. Install dependencies and rockspec (optional):

   luarocks make rclone-0.1-1.rockspec

4. Example:

   lua examples/quickstart.lua

Notes
- This initial port provides a safe, minimal FFI wrapper and convenience
  helpers to call rclone RC methods. Feature-complete provider-specific
  helpers are left to subsequent iterations; the wrapper supports passing
  remote configuration maps so all backends supported by rclone are usable.
