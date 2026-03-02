local rc = require("rclone.rc")
local fs_helpers = require("rclone.fs")

local M = {
  initialize = rc.initialize,
  finalize = rc.finalize,
  rpc = rc.rpc,
  call = rc.call,
  version = rc.version,
  list = rc.list,
  make_fs = fs_helpers.make_fs,
}

return M
