-- Unit tests for rclone.api (pure Lua)

package.path = "./lua_modules/share/lua/5.3/?.lua;./lua_modules/share/lua/5.3/?/init.lua;" .. package.path
package.cpath = "./lua_modules/lib/lua/5.3/?.so;" .. package.cpath

-- Unit tests for rclone.api using a mocked rc module
package.preload["rclone.rc"] = function()
  return {
    rpc = function(method, input)
      if method == "operations/list" then
        return { list = { { Path = "a.txt" } } }, 200
      elseif method == "operations/stat" then
        return { item = { Path = input.remote or "" } }, 200
      elseif method == "operations/copyfile" or method == "operations/movefile" then
        return {}, 200
      else
        return {}, 200
      end
    end,
    version = function() return { version = "mock" } end,
  }
end

local api = require("rclone.api")

local function assert_ok(cond, msg)
  if not cond then error(msg or "assertion failed") end
end

-- basic calls should not error
local l, s = api.list(":", "")
assert_ok(type(l) == "table" and s == 200, "list failed")

local st, ss = api.stat(":", "a.txt")
assert_ok(type(st) == "table" and ss == 200, "stat failed")

print("api unit tests passed")
