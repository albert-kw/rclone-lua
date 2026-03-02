#!/usr/bin/env bash
set -euo pipefail

# Build the native Lua C module for rclone
# Outputs: lua_modules/lib/lua/5.3/librclone.so

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
RCLONE_DIR="${ROOT_DIR}/../rclone"
OUT_DIR="${ROOT_DIR}/lua_modules/lib/lua/5.3"
mkdir -p "$OUT_DIR"

LUAINC="/usr/include/lua5.3"
if [ ! -d "$LUAINC" ]; then
  echo "Warning: Lua include dir $LUAINC not found. Ensure lua5.3 dev headers are installed." >&2
fi

gcc -O2 -fPIC -I"$LUAINC" -I"${RCLONE_DIR}" -shared \
  -o "$OUT_DIR/librclone.so" \
  "${ROOT_DIR}/c/librclone_lua.c" \
  -L"${RCLONE_DIR}" -lrclone -ldl -lpthread \
  -Wl,-rpath,"${RCLONE_DIR}"

echo "Built: $OUT_DIR/librclone.so"
