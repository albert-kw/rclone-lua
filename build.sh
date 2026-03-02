#!/usr/bin/env bash
set -euo pipefail

# Build the native Lua C module for rclone
# Outputs: lua_modules/lib/lua/5.3/librclone.so

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
RCLONE_DIR="${RCLONE_DIR:-${ROOT_DIR}/../rclone}"
OUT_DIR="${ROOT_DIR}/lua_modules/lib/lua/5.3"
mkdir -p "$OUT_DIR"

LUAINC="/usr/include/lua5.3"
if [ ! -d "$LUAINC" ]; then
  echo "Warning: Lua include dir $LUAINC not found. Ensure lua5.3 dev headers are installed." >&2
fi

mkdir -p "$RCLONE_DIR"
# If librclone.so is not present, try to build it from the rclone module
if [ ! -f "$RCLONE_DIR/librclone.so" ]; then
  echo "librclone.so not found in $RCLONE_DIR"
  if command -v go >/dev/null 2>&1; then
    echo "Attempting to build librclone into $RCLONE_DIR"
    (cd "$ROOT_DIR" && go build --buildmode=c-shared -o "$RCLONE_DIR/librclone.so" github.com/rclone/rclone/librclone)
  else
    echo "Go not found; please build librclone.so and place it in $RCLONE_DIR" >&2
  fi
fi

gcc -O2 -fPIC -I"$LUAINC" -I"${RCLONE_DIR}" -shared \
  -o "$OUT_DIR/librclone.so" \
  "${ROOT_DIR}/c/librclone_lua.c" \
  -L"${RCLONE_DIR}" -lrclone -ldl -lpthread \
  -Wl,-rpath,"${RCLONE_DIR}"

echo "Built: $OUT_DIR/librclone.so"
