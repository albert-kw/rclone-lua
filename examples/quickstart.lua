
-- Ensure local luarocks tree is visible to plain lua5.3
package.path = "./lua_modules/share/lua/5.3/?.lua;./lua_modules/share/lua/5.3/?/init.lua;" .. package.path
package.cpath = "./lua_modules/lib/lua/5.3/?.so;" .. package.cpath

local ok, rclone = pcall(require, "rclone")
if not ok then
  io.stderr:write("Failed to require rclone module: " .. tostring(rclone) .. "\n")
  os.exit(1)
end

local ok2, err = pcall(rclone.initialize)
if not ok2 then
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
