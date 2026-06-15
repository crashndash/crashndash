-- socket_stub.lua
-- Minimal LuaSocket compatibility stub for the browser environment.
-- The game uses socket.gettime() for timing; everything else is no-op.

local socket = {}

function socket.gettime()
  return os.time()
end

function socket.sleep(_t)
  -- Cannot truly sleep in a cooperative WASM context
end

function socket.tcp()
  return nil, "not supported in browser"
end

function socket.udp()
  return nil, "not supported in browser"
end

function socket.select(_r, _w, _t)
  return {}, {}, "timeout"
end

socket.TIMEOUT = 0

return socket
