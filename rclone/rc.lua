local _M = {}

local ok_ffi, ffi = pcall(require, "ffi")
if not ok_ffi then
  error("rclone.lua requires LuaJIT FFI (require 'ffi') to be available")
end

local ok_cjson, cjson = pcall(require, "cjson")
if not ok_cjson then
  local ok_dkjson, dkjson = pcall(require, "dkjson")
  if ok_dkjson then
    cjson = { encode = dkjson.encode, decode = dkjson.decode }
  else
    error("rclone.lua requires a JSON library: lua-cjson or dkjson")
  end
end

ffi.cdef[[
  void RcloneInitialize(void);
  void RcloneFinalize(void);
  struct RcloneRPCResult { char* Output; int Status; };
  struct RcloneRPCResult RcloneRPC(const char* method, const char* input);
  void RcloneFreeString(char* str);
]]

local lib
local function getlib()
  if lib then return lib end
  local candidates = {}
  local env = os.getenv("RCLONE_LIB_PATH") or os.getenv("LIBRCLONE_PATH")
  if env and env ~= "" then
    table.insert(candidates, env)
  else
    -- try common names; ffi.load accepts short names and searches system paths
    table.insert(candidates, "librclone")
    table.insert(candidates, "librclone.so")
    table.insert(candidates, "librclone.dylib")
    table.insert(candidates, "librclone.dll")
  end
  local last_err = ""
  for _, name in ipairs(candidates) do
    local ok, l = pcall(ffi.load, name)
    if ok then
      lib = l
      return lib
    else
      last_err = tostring(l)
    end
  end
  error("Failed to load librclone (tried: " .. table.concat(candidates, ", ") .. "): " .. last_err .. "\nPlease build librclone and set RCLONE_LIB_PATH to its path")
end

local function safe_string(cchar)
  if cchar == nil then return nil end
  local null = ffi.cast("char*", 0)
  if cchar == null then return nil end
  return ffi.string(cchar)
end

function _M.initialize()
  local l = getlib()
  l.RcloneInitialize()
  return true
end

function _M.finalize()
  local l = getlib()
  l.RcloneFinalize()
  return true
end

-- rpc(method, input) -> (decoded_output_or_raw_string, status)
function _M.rpc(method, input)
  local l = getlib()
  if type(method) ~= "string" then error("method must be a string") end
  if input == nil then input = "{}" end
  if type(input) == "table" then
    input = cjson.encode(input)
  elseif type(input) ~= "string" then
    input = tostring(input)
  end
  local res = l.RcloneRPC(method, input)
  local out_raw = safe_string(res.Output) or ""
  -- free memory allocated by librclone
  if res.Output ~= nil then
    l.RcloneFreeString(res.Output)
  end
  local status = tonumber(res.Status) or 0
  local ok, decoded = pcall(cjson.decode, out_raw)
  if ok then
    return decoded, status
  end
  return out_raw, status
end

-- Generic call wrapper: accepts table or string params and forwards to rpc
function _M.call(method, params)
  return _M.rpc(method, params)
end

function _M.version()
  return _M.rpc("core/version", "{}")
end

-- convenience: operations/list
function _M.list(fs, remote, opt)
  local params = { fs = fs or ":", remote = remote or "", opt = opt }
  return _M.rpc("operations/list", params)
end

return _M
