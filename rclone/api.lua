local rc = require("rclone.rc")
local fs_helpers = require("rclone.fs")

local _M = {}

local function normalize_fs(fs)
  if type(fs) == "table" then return fs end
  if fs == nil then return ":" end
  return fs
end

function _M.list(fs, remote, opt)
  local params = { fs = normalize_fs(fs), remote = remote or "", opt = opt }
  return rc.rpc("operations/list", params)
end

function _M.stat(fs, remote, opt)
  local params = { fs = normalize_fs(fs), remote = remote or "", opt = opt }
  return rc.rpc("operations/stat", params)
end

function _M.copyfile(srcFs, srcRemote, dstFs, dstRemote)
  local params = {
    srcFs = normalize_fs(srcFs),
    srcRemote = srcRemote or "",
    dstFs = normalize_fs(dstFs),
    dstRemote = dstRemote or "",
  }
  return rc.rpc("operations/copyfile", params)
end

function _M.movefile(srcFs, srcRemote, dstFs, dstRemote)
  local params = {
    srcFs = normalize_fs(srcFs),
    srcRemote = srcRemote or "",
    dstFs = normalize_fs(dstFs),
    dstRemote = dstRemote or "",
  }
  return rc.rpc("operations/movefile", params)
end

function _M.mkdir(fs, dir)
  local params = { fs = normalize_fs(fs), dir = dir or "" }
  return rc.rpc("operations/mkdir", params)
end

function _M.delete(fs, remote)
  local params = { fs = normalize_fs(fs), remote = remote or "" }
  return rc.rpc("operations/delete", params)
end

function _M.deletefile(fs, remote)
  local params = { fs = normalize_fs(fs), remote = remote or "" }
  return rc.rpc("operations/deletefile", params)
end

function _M.rmdir(fs, remote)
  local params = { fs = normalize_fs(fs), remote = remote or "" }
  return rc.rpc("operations/rmdir", params)
end

function _M.rmdirs(fs, remote, leaveRoot)
  local params = { fs = normalize_fs(fs), remote = remote or "", leaveRoot = leaveRoot }
  return rc.rpc("operations/rmdirs", params)
end

function _M.purge(fs, remote)
  local params = { fs = normalize_fs(fs), remote = remote or "" }
  return rc.rpc("operations/purge", params)

end

function _M.size(fs)
  local params = { fs = normalize_fs(fs) }
  return rc.rpc("operations/size", params)
end

function _M.about(fs)
  local params = { fs = normalize_fs(fs) }
  return rc.rpc("operations/about", params)
end

function _M.copyurl(fs, remote, url, opt)
  local params = { fs = normalize_fs(fs), remote = remote or "", url = url, opt = opt }
  return rc.rpc("operations/copyurl", params)
end

function _M.publiclink(fs, remote, unlink, expire)
  local params = { fs = normalize_fs(fs), remote = remote or "", unlink = unlink, expire = expire }
  return rc.rpc("operations/publiclink", params)
end

function _M.hashsum(fs, hashType, opts)
  local params = { fs = normalize_fs(fs), hashType = hashType }
  if type(opts) == "table" then
    for k, v in pairs(opts) do params[k] = v end
  end
  return rc.rpc("operations/hashsum", params)
end

function _M.hashsumfile(fs, remote, hashType, opts)
  local params = { fs = normalize_fs(fs), remote = remote or "", hashType = hashType }
  if type(opts) == "table" then
    for k, v in pairs(opts) do params[k] = v end
  end
  return rc.rpc("operations/hashsumfile", params)
end

function _M.cleanup(fs)
  local params = { fs = normalize_fs(fs) }
  return rc.rpc("operations/cleanup", params)
end

function _M.check(srcFs, dstFs, opt)
  local params = { srcFs = normalize_fs(srcFs), dstFs = normalize_fs(dstFs), opt = opt }
  return rc.rpc("operations/check", params)
end

-- Sync/copy/move directory helpers (wrap sync package RC calls)
function _M.sync(srcFs, dstFs, opts)
  local params = { srcFs = normalize_fs(srcFs), dstFs = normalize_fs(dstFs), opt = opts }
  return rc.rpc("sync/sync", params)
end

function _M.copy_dir(srcFs, dstFs, opts)
  local params = { srcFs = normalize_fs(srcFs), dstFs = normalize_fs(dstFs), opt = opts }
  return rc.rpc("sync/copy", params)
end

function _M.move_dir(srcFs, dstFs, opts)
  local params = { srcFs = normalize_fs(srcFs), dstFs = normalize_fs(dstFs), opt = opts }
  return rc.rpc("sync/move", params)
end


-- Put content into a remote. `content` may be:
--  - a path to a local file (string and file exists)
--  - a Lua string containing the data (will be written to a temp file)
-- opts: { name = <filename>, tmp_dir = <dir> }
function _M.put(dstFs, dstRemote, content, opts)
  opts = opts or {}
  local is_path = false
  local src_path = nil
  if type(content) == "string" then
    -- check if file exists
    local fh = io.open(content, "rb")
    if fh then
      is_path = true
      src_path = content
      fh:close()
    else
      -- treat as data to write
      local tmp = os.tmpname()
      local out, err = io.open(tmp, "wb")
      if not out then return nil, string.format("failed to create temp file: %s", tostring(err)) end
      out:write(content)
      out:close()
      src_path = tmp
    end
  else
    return nil, "content must be a string (path or data)"
  end

  -- prepare src fs config and remote
  local dir = src_path:match("^(.*)/") or "."
  local base = src_path:match(".*/(.*)$") or src_path
  local srcFs = fs_helpers.make_fs("local", { _root = dir })

  -- Try to use native rcat_from_file if available and dstFs is a simple string
  local ok, res_or_err, status
  if rc._native and type(dstFs) ~= "table" then
    -- call native rcat_from_file(dstFs, dstRemote, src_path)
    local out_raw, st = rc._native.rcat_from_file(tostring(normalize_fs(dstFs)), dstRemote or "", src_path)
    if out_raw == nil then
      -- native reported error status
      ok, res_or_err = false, string.format("native rcat_from_file failed (status=%s)", tostring(st))
      status = st
    else
      -- try decode JSON
      local cjson = require("cjson")
      local dec_ok, decoded = pcall(cjson.decode, out_raw)
      if dec_ok then
        ok, res_or_err, status = true, decoded, st
      else
        ok, res_or_err, status = true, out_raw, st
      end
    end
  else
    -- perform copyfile src -> dst via RC (fallback)
    ok, res_or_err, status = pcall(function()
      return rc.rpc("operations/copyfile", { srcFs = srcFs, srcRemote = base, dstFs = normalize_fs(dstFs), dstRemote = dstRemote or "" })
    end)
  end

  -- cleanup temp file if we created one
  if not is_path and src_path then
    pcall(os.remove, src_path)
  end

  if not ok then
    return nil, res_or_err
  end
  return res_or_err, status
end


return _M
