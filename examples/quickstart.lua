local ok, rclone = pcall(require, "rclone")
if not ok then
  io.stderr:write("Failed to require rclone module: " .. tostring(rclone) .. "\n")
  os.exit(1)
end

local success, err = pcall(rclone.initialize)
if not success then
  io.stderr:write("rclone initialize failed: " .. tostring(err) .. "\n")
  os.exit(1)
end

local res, status = rclone.version()
if type(res) == "table" then
  print("rclone version:", res.version)
else
  print("version output:", res)
end

rclone.finalize()
