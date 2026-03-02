-- Test native rcat_from_file integration (skips if native not present)

package.path = "./lua_modules/share/lua/5.3/?.lua;./lua_modules/share/lua/5.3/?/init.lua;" .. package.path
package.cpath = "./lua_modules/lib/lua/5.3/?.so;" .. package.cpath

local ok, rclone = pcall(require, "rclone")
if not ok then
  print("SKIP: rclone not available: ", rclone)
  os.exit(0)
end

if not rclone.rc.native_available() then
  print("SKIP: native librclone not available; rcat_from_file test skipped")
  os.exit(0)
end

local inited = pcall(rclone.initialize)
if not inited then
  print("SKIP: librclone initialize failed")
  os.exit(0)
end

local tmpdir = "."
local srcfile = "__rclone_lua_native_src.txt"
local dstfile = "__rclone_lua_native_dst.txt"

-- create a file
local f = io.open(srcfile, "wb")
f:write("native rcat test")
f:close()

local fs = rclone.make_fs("local", { _root = tmpdir })

-- Use API.put to upload via native path
local res, status = rclone.api.put(fs, dstfile, srcfile)
if status and status ~= 200 then
  print("FAIL: native rcat path returned status", status, res)
  rclone.finalize()
  os.exit(1)
end

-- Verify file exists via stat
local st, ss = rclone.api.stat(fs, dstfile)
if ss ~= 200 then
  print("FAIL: stat failed after native rcat", ss)
  rclone.finalize()
  os.exit(1)
end

-- cleanup
os.remove(srcfile)
os.remove(dstfile)

print("native rcat integration test passed")
