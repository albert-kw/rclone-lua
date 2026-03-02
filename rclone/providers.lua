local fs_helpers = require("rclone.fs")

local _M = {}

-- Safe getter for opts table
local function get(opts, k, default)
  if not opts then return default end
  return opts[k] or default
end

function _M.s3(opts)
  opts = opts or {}
  local cfg = {
    _root = get(opts, "bucket", ""),
    _name = get(opts, "name", ""),
    access_key_id = get(opts, "access_key_id", ""),
    secret_access_key = get(opts, "secret_access_key", ""),
  }
  if opts.region then cfg.region = opts.region end
  if opts.endpoint then cfg.endpoint = opts.endpoint end
  if opts.env_auth ~= nil then cfg.env_auth = tostring(opts.env_auth) end
  return fs_helpers.make_fs("s3", cfg)
end

_M["local"] = function(opts)
  opts = opts or {}
  return fs_helpers.make_fs("local", { _root = get(opts, "root", "/"), _name = get(opts, "name", "local") })
end

function _M.sftp(opts)
  opts = opts or {}
  local cfg = {
    host = get(opts, "host", ""),
    user = get(opts, "user", ""),
    _root = get(opts, "root", "/"),
    _name = get(opts, "name", "sftp"),
  }
  if opts.port then cfg.port = tostring(opts.port) end
  if opts.key_file then cfg.key_file = opts.key_file end
  if opts.password then cfg.pass = opts.password end
  return fs_helpers.make_fs("sftp", cfg)
end

function _M.webdav(opts)
  opts = opts or {}
  local cfg = {
    url = get(opts, "url", ""),
    vendor = get(opts, "vendor", "other"),
    user = get(opts, "user", ""),
    _root = get(opts, "root", "/"),
    _name = get(opts, "name", "webdav"),
  }
  if opts.pass then cfg.pass = opts.pass end
  return fs_helpers.make_fs("webdav", cfg)
end

function _M.dropbox(opts)
  opts = opts or {}
  local cfg = { token = get(opts, "token", ""), _name = get(opts, "name", "dropbox"), _root = get(opts, "root", "") }
  return fs_helpers.make_fs("dropbox", cfg)
end

function _M.drive(opts)
  opts = opts or {}
  local cfg = {
    client_id = get(opts, "client_id", ""),
    client_secret = get(opts, "client_secret", ""),
    token = get(opts, "token", ""),
    _name = get(opts, "name", "gdrive"),
    _root = get(opts, "root", ""),
  }
  return fs_helpers.make_fs("drive", cfg)
end

function _M.box(opts)
  opts = opts or {}
  local cfg = { client_id = get(opts, "client_id", ""), client_secret = get(opts, "client_secret", ""), token = get(opts, "token", ""), _name = get(opts, "name", "box"), _root = get(opts, "root", "") }
  return fs_helpers.make_fs("box", cfg)
end

function _M.pcloud(opts)
  opts = opts or {}
  local cfg = { token = get(opts, "token", ""), _name = get(opts, "name", "pcloud"), _root = get(opts, "root", "") }
  return fs_helpers.make_fs("pcloud", cfg)
end

function _M.mega(opts)
  opts = opts or {}
  local cfg = { user = get(opts, "user", ""), pass = get(opts, "pass", ""), _name = get(opts, "name", "mega"), _root = get(opts, "root", "") }
  return fs_helpers.make_fs("mega", cfg)
end

function _M.http(opts)
  opts = opts or {}
  local cfg = { url = get(opts, "url", ""), _name = get(opts, "name", "http"), _root = get(opts, "root", "") }
  return fs_helpers.make_fs("http", cfg)
end

return _M
