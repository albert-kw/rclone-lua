local _M = {}

-- Native Lua 5.3 binding expecting a compiled Lua C module named 'librclone'
local ok_native, native = pcall(require, "librclone")
if not ok_native then
  local hint = ""
  local env = os.getenv("RCLONE_LIB_PATH")
  if env then
    hint = hint .. " RCLONE_LIB_PATH=" .. env .. "."
  end
  error("Failed to load native librclone Lua module 'librclone'." .. hint .. "\nPlease compile the C shim and ensure it is available in package.cpath.")
end

-- JSON handling: prefer lua-cjson, fall back to dkjson (pure lua)
local cjson_ok, cjson = pcall(require, "cjson")
if not cjson_ok then
  local dk_ok, dkjson = pcall(require, "dkjson")
  if not dk_ok then
    error("rclone.lua requires a JSON library: lua-cjson or dkjson")
  end
  cjson = { encode = dkjson.encode, decode = dkjson.decode }
end

function _M.initialize()
  native.initialize()
  return true
end

function _M.finalize()
  native.finalize()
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
  local out_raw, status = native.rpc(method, input)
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

function _M.list(fs, remote, opt)
  local params = { fs = fs or ":", remote = remote or "", opt = opt }
  return _M.rpc("operations/list", params)
end

return _M
