local rc = require("rclone.rc")
local fs_helpers = require("rclone.fs")
local providers = pcall(require, "rclone.providers") and require("rclone.providers") or nil

local M = {
  initialize = rc.initialize,
  finalize = rc.finalize,
  rpc = rc.rpc,
  call = rc.call,
  version = rc.version,
  list = rc.list,
  rc = rc,
  make_fs = fs_helpers.make_fs,
  providers = providers,
  api = require("rclone.api"),
  remote = require("rclone.remote"),
}

-- Convenience: copy provider helper functions to top-level if available
if providers then
  for k, v in pairs(providers) do
    if M[k] == nil then M[k] = v end
  end
end

-- Expose helper to create Remote objects conveniently
M.Remote = require("rclone.remote")

return M
