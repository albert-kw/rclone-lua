-- Integration tests for local provider using real rc (requires librclone)

package.path = "./lua_modules/share/lua/5.3/?.lua;./lua_modules/share/lua/5.3/?/init.lua;" .. package.path
package.cpath = "./lua_modules/lib/lua/5.3/?.so;" .. package.cpath

local ok, rclone = pcall(require, "rclone")
if not ok then
  print("SKIP: rclone not available: ", rclone)
  os.exit(0)
end

local inited = pcall(rclone.initialize)
if not inited then
  print("SKIP: librclone initialize failed")
  os.exit(0)
end

local fs = rclone.make_fs("local", { _root = "." })
local tmpdir = "."
local srcfile = "__rclone_lua_integ_src.txt"
local dstfile = "__rclone_lua_integ_dst.txt"

-- create a file
local f = io.open(srcfile, "wb")
f:write("hello world")
f:close()

-- copy into remote
-- copy from local fs to local fs (use the same fs config table for both sides)
local res, status = rclone.api.copyfile(fs, srcfile, fs, dstfile)
if status ~= 200 then
  print("FAIL: copyfile returned", status, res)
  rclone.finalize()
  os.exit(1)
end

-- Also test api.put native path (if available)
if rclone.rc.native_available() then
  local put_res, put_status = rclone.api.put(fs, dstfile..".put", srcfile)
  if put_status and put_status ~= 200 then
    print("FAIL: api.put native path returned", put_status, put_res)
    rclone.finalize()
    os.exit(1)
  end
  os.remove(dstfile..".put")
end

-- stat dst
local st, ss = rclone.api.stat(fs, dstfile)
if ss ~= 200 then
  print("FAIL: stat failed", ss)
  rclone.finalize()
  os.exit(1)
end

-- cleanup
os.remove(srcfile)
os.remove(dstfile)

rclone.finalize()
print("integration local provider tests passed")
