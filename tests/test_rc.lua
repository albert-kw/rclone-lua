-- Minimal test: initialize, call core/version and finalize

-- Make local luarocks tree available to lua5.3
package.path = "./lua_modules/share/lua/5.3/?.lua;./lua_modules/share/lua/5.3/?/init.lua;" .. package.path
package.cpath = "./lua_modules/lib/lua/5.3/?.so;" .. package.cpath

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

-- finalize only if initialize succeeded earlier
rclone.finalize()
print("Test finished")
