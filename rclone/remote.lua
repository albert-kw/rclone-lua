local api = require("rclone.api")

local _M = {}

local mt = { __index = _M }

-- Create a Remote object. fs may be a string (remote name) or a config table.
function _M.new(fs)
  return setmetatable({ fs = fs }, mt)
end

local function is_remote_obj(obj)
  return type(obj) == "table" and obj.fs ~= nil
end

function _M:list(path, opt)
  return api.list(self.fs, path, opt)
end

function _M:stat(path, opt)
  return api.stat(self.fs, path, opt)
end

-- Copy a path on this remote to another remote
-- dst may be a Remote object or a string fs name. dst_path is destination path.
function _M:copy(src_path, dst, dst_path)
  local dstFs
  if is_remote_obj(dst) then
    dstFs = dst.fs
  else
    dstFs = dst
  end
  return api.copyfile(self.fs, src_path or "", dstFs, dst_path or "")
end

function _M:move(src_path, dst, dst_path)
  local dstFs
  if is_remote_obj(dst) then
    dstFs = dst.fs
  else
    dstFs = dst
  end
  return api.movefile(self.fs, src_path or "", dstFs, dst_path or "")
end

function _M:mkdir(path)
  return api.mkdir(self.fs, path)
end

function _M:delete(path)
  return api.delete(self.fs, path)
end

-- Convenience: return a function-style constructor
return setmetatable({}, { __call = function(_, ...) return _M.new(...) end })
