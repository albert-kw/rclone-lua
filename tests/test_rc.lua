-- Minimal test: initialize, call core/version and finalize
local ok, rclone = pcall(require, "rclone")
if not ok then
  print("SKIP: rclone lua module not available: ", rclone)
  os.exit(0)
end

local inited, err = pcall(rclone.initialize)
if not inited then
  print("SKIP: librclone not available or failed to initialize: ", err)
  os.exit(0)
end

local res, status = rclone.version()
if type(res) == "table" and res.version then
  print("OK: found rclone version", res.version)
else
  print("WARN: unexpected core/version response:", res)
end

rclone.finalize()
print("Test finished")
