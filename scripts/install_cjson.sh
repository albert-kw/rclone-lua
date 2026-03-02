#!/usr/bin/env bash
set -euo pipefail

# Install lua-cjson into the project's local luarocks tree for Lua 5.3
# Adjust LUA_INCDIR/LUA_LIBDIR if your system uses different paths.

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LUA_INCDIR="${LUA_INCDIR:-/usr/include/lua5.3}"
LUA_LIBDIR="${LUA_LIBDIR:-/usr/lib/x86_64-linux-gnu}"

if [ ! -d "$LUA_INCDIR" ]; then
  echo "Lua include dir $LUA_INCDIR not found. Install liblua5.3-dev or set LUA_INCDIR." >&2
  exit 1
fi

pushd "$ROOT_DIR" >/dev/null
luarocks --tree=./lua_modules install lua-cjson LUA_INCDIR="$LUA_INCDIR" LUA_LIBDIR="$LUA_LIBDIR" --server=http://luarocks.org
popd >/dev/null

echo "Installed lua-cjson into ./lua_modules"
