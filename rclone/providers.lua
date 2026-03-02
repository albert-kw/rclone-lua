local rc = require("rclone")
local fs = require("rclone.fs")

local _M = {}

-- Safe getter for opts table
local function get(opts, k, default)
  if not opts then return default end
  return opts[k] or default
end

function _M.s3(opts)
  local cfg = {}
  cfg._root = get(opts, "bucket", "")
  cfg._name = get(opts, "name", "")
  cfg.access_key_id = get(opts, "access_key_id", "")
  cfg.secret_access_key = get(opts, "secret_access_key", "")
  if opts and opts.region then cfg.region = opts.region end
  if opts and opts.endpoint then cfg.endpoint = opts.endpoint end
  if opts and opts.env_auth ~= nil then cfg.env_auth = tostring(opts.env_auth) end
  cfg.type = "s3"
  return cfg
end

_M["local"] = function(opts)
  local cfg = {}
  cfg.type = "local"
  cfg._root = get(opts, "root", "/")
  cfg._name = get(opts, "name", "local")
  return cfg
end

function _M.sftp(opts)
  local cfg = {}
  cfg.type = "sftp"
  cfg.host = get(opts, "host", "")
  cfg.user = get(opts, "user", "")
  if opts and opts.port then cfg.port = tostring(opts.port) end
  if opts and opts.key_file then cfg.key_file = opts.key_file end
  if opts and opts.password then cfg.pass = opts.password end
  cfg._root = get(opts, "root", "/")
  cfg._name = get(opts, "name", "sftp")
  return cfg
end

function _M.webdav(opts)
  local cfg = {}
  cfg.type = "webdav"
  cfg.url = get(opts, "url", "")
  cfg.vendor = get(opts, "vendor", "other")
  cfg.user = get(opts, "user", "")
  if opts and opts.pass then cfg.pass = opts.pass end
  cfg._root = get(opts, "root", "/")
  cfg._name = get(opts, "name", "webdav")
  return cfg
end

function _M.dropbox(opts)
  local cfg = {}
  cfg.type = "dropbox"
  cfg.token = get(opts, "token", "")
  cfg._name = get(opts, "name", "dropbox")
  cfg._root = get(opts, "root", "")
  return cfg
end

function _M.drive(opts)
  local cfg = {}
  cfg.type = "drive"
  cfg.client_id = get(opts, "client_id", "")
  cfg.client_secret = get(opts, "client_secret", "")
  cfg.token = get(opts, "token", "")
  cfg._name = get(opts, "name", "gdrive")
  cfg._root = get(opts, "root", "")
  return cfg
end

function _M.box(opts)
  local cfg = {}
  cfg.type = "box"
  cfg.client_id = get(opts, "client_id", "")
  cfg.client_secret = get(opts, "client_secret", "")
  cfg.token = get(opts, "token", "")
  cfg._name = get(opts, "name", "box")
  cfg._root = get(opts, "root", "")
  return cfg
end

function _M.pcloud(opts)
  local cfg = {}
  cfg.type = "pcloud"
  cfg.token = get(opts, "token", "")
  cfg._name = get(opts, "name", "pcloud")
  cfg._root = get(opts, "root", "")
  return cfg
end

function _M.mega(opts)
  local cfg = {}
  cfg.type = "mega"
  cfg.user = get(opts, "user", "")
  cfg.pass = get(opts, "pass", "")
  cfg._name = get(opts, "name", "mega")
  cfg._root = get(opts, "root", "")
  return cfg
end

function _M.http(opts)
  local cfg = {}
  cfg.type = "http"
  cfg.url = get(opts, "url", "")
  cfg._name = get(opts, "name", "http")
  cfg._root = get(opts, "root", "")
  return cfg
end

return _M
