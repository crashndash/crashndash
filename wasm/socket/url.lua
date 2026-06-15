-- socket/url.lua - Minimal URL encode/decode stub for browser WASM build.

local M = {}

-- Percent-encode a string (RFC 3986 unreserved characters are left alone)
function M.escape(s)
  s = tostring(s or "")
  return (s:gsub("([^%w%-%.%_%~ ])", function(c)
    return string.format("%%%02X", string.byte(c))
  end):gsub(" ", "+"))
end

-- Decode a percent-encoded string
function M.unescape(s)
  s = tostring(s or "")
  return (s:gsub("+", " "):gsub("%%(%x%x)", function(h)
    return string.char(tonumber(h, 16))
  end))
end

function M.build(_t)   return "" end
function M.parse(_url) return {} end
function M.absolute(_base, _rel) return _rel or "" end

return M
