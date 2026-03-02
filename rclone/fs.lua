local _M = {}

-- helpers for constructing FS config maps that can be passed to rc calls
-- Example: make_fs("s3", { access_key_id = "AK...", secret_access_key = "...", _root = "bucket" })

function _M.make_fs(backend_type, opts)
  assert(type(backend_type) == "string", "backend_type must be a string")
  opts = opts or {}
  local m = {}
  for k, v in pairs(opts) do m[k] = tostring(v) end
  m["type"] = backend_type
  -- if caller supplied name or _name, preserve
  if not m._name and opts._name then m._name = opts._name end
  if not m._root and opts._root then m._root = opts._root end
  return m
end

return _M
