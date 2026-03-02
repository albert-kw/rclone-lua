-- Unit tests for rclone.remote (pure Lua)

package.path = "./lua_modules/share/lua/5.3/?.lua;./lua_modules/share/lua/5.3/?/init.lua;" .. package.path
package.cpath = "./lua_modules/lib/lua/5.3/?.so;" .. package.cpath

-- Mock rclone.api to avoid native calls
package.preload["rclone.api"] = function()
  return {
    list = function(fs, remote, opt) return { list = { { Path = remote or "" } } }, 200 end,
    stat = function(fs, remote, opt) return { item = { Path = remote or "" } }, 200 end,
    copyfile = function(...) return {}, 200 end,
    movefile = function(...) return {}, 200 end,
    mkdir = function(...) return {}, 200 end,
    delete = function(...) return {}, 200 end,
  }
end

local RemoteFactory = require("rclone.remote")
local r = RemoteFactory(":local")

local l, s = r:list("subdir")
assert(type(l) == "table" and s == 200, "remote:list failed")

local st, ss = r:stat("file.txt")
assert(type(st) == "table" and ss == 200, "remote:stat failed")

local ok1, ok2 = r:copy("file.txt", ":local", "file2.txt")
assert(ok1 ~= nil, "remote:copy failed")

print("remote unit tests passed")
