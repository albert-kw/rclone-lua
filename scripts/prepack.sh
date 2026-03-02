#!/usr/bin/env bash
set -euo pipefail

# Build librclone.so into lib/ so it can be packaged by luarocks
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
RCLONE_DIR="${ROOT_DIR}/../rclone"
OUT_DIR="${ROOT_DIR}/lib"
mkdir -p "$OUT_DIR"

if command -v go >/dev/null 2>&1; then
  echo "Building librclone.so into $OUT_DIR"
  (cd "$RCLONE_DIR" && go build --buildmode=c-shared -o "$OUT_DIR/librclone.so" github.com/rclone/rclone/librclone)
  echo "Built: $OUT_DIR/librclone.so"

  # Build the Lua C shim (librclone .so) using the repo build helper
  echo "Building Lua C shim via rclone-lua/build.sh"
  (cd "$ROOT_DIR" && ./build.sh)

  # Move the built Lua module into lib/ so luarocks will package it
  LUA_CMOD_SRC="$ROOT_DIR/lua_modules/lib/lua/5.3/librclone.so"
  LUA_CMOD_DEST="$OUT_DIR/lua/5.3/librclone.so"
  mkdir -p "$(dirname "$LUA_CMOD_DEST")"
  if [ -f "$LUA_CMOD_SRC" ]; then
    cp "$LUA_CMOD_SRC" "$LUA_CMOD_DEST"
    echo "Copied Lua C module to $LUA_CMOD_DEST"
  else
    echo "Warning: expected Lua C module at $LUA_CMOD_SRC but not found. Build may have failed." >&2
  fi
else
  echo "Go not found; please build librclone.so manually and place it in $OUT_DIR" >&2
  exit 1
fi

echo "prepack: done"
