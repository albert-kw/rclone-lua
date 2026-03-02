local _M = {}

-- Native Lua 5.3 binding expecting a compiled Lua C module named 'librclone'
local ok_native, native = pcall(require, "librclone")
if not ok_native then
  local hint = ""
  local env = os.getenv("RCLONE_LIB_PATH")
  if env then
    hint = hint .. " RCLONE_LIB_PATH=" .. env .. "."
  end
  -- Make it a non-fatal error for unit tests that don't need librclone. Provide a loader function.
  native = nil
  function _M._native_unavailable()
    error("native librclone module 'librclone' not available." .. hint)
  end
else
  -- native provided; expose wrappers
  _M._native = native
end

-- JSON handling: require lua-cjson (fast C module built for Lua 5.3)
local ok, cjson = pcall(require, "cjson")
if not ok then
  error("rclone.lua requires 'lua-cjson' compiled for Lua 5.3.\n" ..
    "Install it into the local luarocks tree with:\n\n  LUA_INCDIR=/usr/include/lua5.3 LUA_LIBDIR=/usr/lib/x86_64-linux-gnu \\n+    luarocks --tree=./lua_modules install lua-cjson\n\n" ..
    "Or run: ./scripts/install_cjson.sh\n")
end

function _M.initialize()
  if not _M._native then _M._native_unavailable() end
  _M._native.initialize()
  return true
end

function _M.finalize()
  if not _M._native then _M._native_unavailable() end
  _M._native.finalize()
  return true
end

function _M.rpc(method, input)
  if type(method) ~= "string" then error("method must be a string") end
  if input == nil then input = "{}" end
  if type(input) == "table" then
    input = cjson.encode(input)
  elseif type(input) ~= "string" then
    input = tostring(input)
  end
  if not _M._native then _M._native_unavailable() end
  local out_raw, status = _M._native.rpc(method, input)
  if out_raw == nil then
    return nil, status
  end
  local ok, decoded = pcall(cjson.decode, out_raw)
  if ok then return decoded, status end
  return out_raw, status
end

function _M.call(method, params)
  return _M.rpc(method, params)
end

function _M.version()
  return _M.rpc("core/version", "{}")
end

function _M.native_available()
  return _M._native ~= nil
end

function _M.list(fs, remote, opt)
  local params = { fs = fs or ":", remote = remote or "", opt = opt }
  return _M.rpc("operations/list", params)
end

return _M
