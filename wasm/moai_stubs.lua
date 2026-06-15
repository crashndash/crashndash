--[[
  moai_stubs.lua
  Browser-compatible stubs for all MOAI engine APIs used by Crash n Dash.

  Every MOAI class is either fully stubbed (returns sensible no-op objects)
  or explicitly set to nil where the game already guards with "if MOAIFoo then".
  The _moai_tick() global is called by the C host 60 times/sec and steps every
  live MOAIThread coroutine once.
--]]

-- ---------------------------------------------------------------------------
-- Internal helpers
-- ---------------------------------------------------------------------------

-- Known MOAI instance-method names. Only these get auto-stubbed on instances;
-- all other keys return nil so that game-side property checks (if obj.foo then)
-- behave correctly when the game hasn't explicitly set the property.
local _MOAI_METHODS = {
  -- scene graph / viewport
  insertProp=1, removeProp=1, setViewport=1, setSortMode=1,
  setCamera=1, setBuffer=1, setScissor=1,
  setSize=1, setScale=1,
  setDeck=1, setLoc=1, getLoc=1, setScl=1, setRot=1, moveLoc=1, moveRot=1,
  moveScl=1, setParent=1, setPriority=1, setFrame=1, setColor=1,
  setAttrLink=1, setVisible=1, getBounds=1, getWorldLoc=1,
  setTransform=1, setGrid=1, getGrid=1,
  -- textbox
  setFont=1, setString=1, setRect=1, setAlignment=1, setYFlip=1,
  reserveGlyphs=1, setTextSize=1, getStringBounds=1,
  -- script deck
  setDrawCallback=1,
  -- hash writer
  openMD5=1, openSHA1=1, openSHA256=1, write=1, close=1,
  processBuffer=1, getChecksum=1, getHashHex=1, getHash=1,
  -- layer / camera coordinate conversion
  wndToWorld=1, worldToWnd=1,
  -- hit-test (MOAIBox / bounds)
  inside=1, containsPoint=1,
  -- animation / tweening
  setSpan=1, setMode=1, apply=1, setKeys=1, setLink=1, reset=1,
  -- physics
  addBody=1, setGravity=1, setUnitsToMeters=1, setDebugDrawEnabled=1,
  addEdges=1, setFilter=1, setLinearVelocity=1, setAngularVelocity=1,
  setFixedRotation=1, setActive=1, getPosition=1, setPosition=1,
  applyLinearImpulse=1, setType=1, getMass=1, getBody=1,
  -- grid / tile
  initRectGrid=1, setRow=1, setTexture=1, setTile=1, getCellSize=1,
  -- texture / font
  load=1, loadFromTTF=1,
  -- http
  setBody=1, setHeader=1, setVerb=1, setCallback=1, setUrl=1,
  setTimeout=1, getString=1, getResponseHeader=1, performAsync=1, send=1,
  -- audio
  play=1, stop=1, setLooping=1, setVolume=1, setStreamChunks=1,
  pause=1, resume=1, seek=1, setCurrentTime=1,
  -- input
  setListener=1, isDown=1, down=1, up=1, getX=1, getY=1,
  getActiveTouches=1, getTouch=1, getText=1, setText=1,
  showKeyboard=1, hideKeyboard=1, showPhoneKeyboard=1,
  -- serialiser
  serialize=1, exportToString=1, serializeToString=1,
  -- misc
  run=1, pushCoroutine=1, setTraceback=1, forceGC=1,
  openWindow=1, setLogLevel=1, setPenColor=1,
  drawRect=1, pushRenderPass=1, clearRenderStack=1,
  checkFileExists=1, listFiles=1, listDirectories=1,
  getWorkingDirectory=1, setWorkingDirectory=1,
  decode=1, encode=1,
  showDialog=1, openURL=1,
  init=1, login=1, setToken=1, setExpirationDate=1, getToken=1,
  getExpirationDate=1, extendToken=1,
  authenticatePlayer=1, reportScore=1, showDefaultLeaderboard=1,
  getPlayerAlias=1, connect=1, isConnected=1, submitScore=1,
  showLeaderboard=1,
  checkInAppSupported=1, setBillingProvider=1, getPurchasedProducts=1,
  consumePurchaseSync=1, purchaseProduct=1, requestPaymentForProduct=1,
  restoreCompletedTransactions=1, canMakePayments=1,
  initialize=1, start=1, getWorkingDir=1,
  generateGUID=1,
}

local _NOOP = function() end

-- Returns a stub instance.
-- Game-set properties (buttonIcons, clickables, etc.) correctly return nil
-- when unset. Only known MOAI method names return a no-op function.
local function stub_instance(overrides)
  local t = overrides or {}
  return setmetatable(t, {
    __index = function(_, k)
      if _MOAI_METHODS[k] then return _NOOP end
      return nil
    end
  })
end

-- Returns a stub class: .new() produces proper stub instances.
-- Class-level calls (MOAIFoo.method()) use full auto-stub (they are always
-- MOAI API calls, never game-side property checks).
local function stub_class(defs)
  local cls = defs or {}
  if not cls.new then
    cls.new = function() return stub_instance() end
  end
  return setmetatable(cls, {
    __index = function(_, _k)
      return _NOOP
    end
  })
end

-- ---------------------------------------------------------------------------
-- Thread / coroutine scheduler
-- ---------------------------------------------------------------------------

local _threads = {}
local _thread_mt = {}
_thread_mt.__index = _thread_mt

function _thread_mt:run(fn, ...)
  local args = {...}
  self._co = coroutine.create(function() fn(unpack(args)) end)
  self._dead = false
  table.insert(_threads, self)
  return self
end

function _thread_mt:stop()
  self._dead = true
  for i, t in ipairs(_threads) do
    if t == self then table.remove(_threads, i); break end
  end
end

-- Called by the C host at 60 Hz
function _moai_tick()
  for i = #_threads, 1, -1 do
    local t = _threads[i]
    if t._dead or not t._co then
      table.remove(_threads, i)
    elseif coroutine.status(t._co) == 'dead' then
      table.remove(_threads, i)
    elseif coroutine.status(t._co) == 'suspended' then
      local ok, err = coroutine.resume(t._co)
      if not ok then
        io.stderr:write('[thread] ' .. tostring(err) .. '\n')
        table.remove(_threads, i)
      end
    end
  end
end

MOAIThread = {
  new = function() return setmetatable({}, _thread_mt) end
}
MOAICoroutine = MOAIThread   -- alias used by some MOAI versions

-- ---------------------------------------------------------------------------
-- Environment
-- ---------------------------------------------------------------------------

MOAIEnvironment = {
  horizontalResolution = 320,
  verticalResolution   = 480,
  osBrand              = 'OSX',   -- triggers the OSX 320×480 branch
  documentDirectory    = '.',

  generateGUID = function()
    local t = {}
    for i = 1, 32 do t[i] = string.format('%x', math.random(0, 15)) end
    return table.concat(t)
  end
}

-- ---------------------------------------------------------------------------
-- Core simulation
-- ---------------------------------------------------------------------------

local _sim_listeners = {}

MOAISim = {
  EVENT_PAUSE  = 1,
  EVENT_RESUME = 2,

  openWindow = function(title, w, h)
    io.write(string.format('[WASM] openWindow("%s", %s, %s)\n',
      tostring(title), tostring(w), tostring(h)))
  end,

  setTraceback = function(_fn) end,

  setListener = function(event, fn)
    _sim_listeners[event] = fn
  end,

  forceGC = function() collectgarbage('collect') end
}

-- ---------------------------------------------------------------------------
-- Logging
-- ---------------------------------------------------------------------------

MOAILogMgr = stub_class({ LOG_ERROR = 0, LOG_NONE = -1 })

-- ---------------------------------------------------------------------------
-- Rendering (all no-ops)
-- ---------------------------------------------------------------------------

local _render_passes = {}

MOAIRenderMgr = {
  pushRenderPass = function(layer)
    table.insert(_render_passes, layer)
  end,
  clearRenderStack = function()
    _render_passes = {}
  end
}

MOAIGfxDevice = stub_class()
MOAIDraw      = stub_class()
MOAIViewport  = stub_class()

MOAILayer2D = stub_class({ SORT_PRIORITY_DESCENDING = 1 })
MOAIProp2D  = stub_class()

MOAIGfxQuad2D  = stub_class()
MOAIScriptDeck = stub_class()
MOAITexture    = stub_class()
MOAIFont       = stub_class()

MOAITextBox = stub_class({
  CENTER_JUSTIFY = 1,
  LEFT_JUSTIFY   = 0,
  RIGHT_JUSTIFY  = 2
})

MOAIGrid       = stub_class()
MOAITileDeck2D = stub_class()
MOAIEaseType   = stub_class({ EASE_IN = 1, LINEAR = 0 })

-- ---------------------------------------------------------------------------
-- Physics (Box2D stubs)
-- ---------------------------------------------------------------------------

MOAIBox2DWorld = stub_class()

MOAIBox2DBody = stub_class({
  DYNAMIC    = 2,
  KINEMATIC  = 1,
  STATIC     = 0
})

MOAIBox2DArbiter = stub_class({ BEGIN = 0 })

-- ---------------------------------------------------------------------------
-- Input
-- ---------------------------------------------------------------------------

local function _touch_device()
  return stub_instance({
    getActiveTouches = function(_self) return 0 end,
    getTouch         = function(_self, _i) return 0, 0, 0, false end
  })
end

local _input_device = stub_instance({
  pointer   = stub_instance({ getX = function() return 0 end, getY = function() return 0 end }),
  keyboard  = stub_instance(),
  mouseLeft = stub_instance({ isDown = function() return false end, down = function() return false end }),
  touch     = _touch_device(),
  level     = stub_instance()
})

MOAIInputMgr = setmetatable({ device = _input_device }, {
  __index = function(_t, _k) return function() end end
})

MOAIKeyboard        = stub_class({ EVENT_INPUT = 1, EVENT_RETURN = 2 })
MOAIKeyboardIOS     = stub_class({ KEYBOARD_NUMERIC = 1 })
MOAIKeyboardAndroid = stub_class()
MOAITouchSensor     = stub_class({ TOUCH_MOVE = 1 })

-- ---------------------------------------------------------------------------
-- Audio (stubs that keep volume/mute state so the game doesn't loop-crash)
-- ---------------------------------------------------------------------------

MOAIUntzSystem = stub_class()
MOAIUntzSound  = stub_class()

-- ---------------------------------------------------------------------------
-- File system
-- ---------------------------------------------------------------------------

MOAIFileSystem = stub_class()

-- ---------------------------------------------------------------------------
-- Data / serialisation
-- ---------------------------------------------------------------------------

MOAIJsonParser = stub_class()
MOAIHashWriter = stub_class()

-- Lua table → Lua source serialiser (loadable back with dofile/loadstring)
local function _serialize(val, depth)
  depth = depth or 0
  local vtype = type(val)
  if vtype == 'string' then
    return string.format('%q', val)
  elseif vtype == 'number' or vtype == 'boolean' then
    return tostring(val)
  elseif vtype == 'nil' then
    return 'nil'
  elseif vtype == 'table' then
    local parts = {}
    local pad = string.rep('  ', depth + 1)
    for k, v in pairs(val) do
      local key
      if type(k) == 'string' then
        key = '[' .. string.format('%q', k) .. ']'
      else
        key = '[' .. tostring(k) .. ']'
      end
      table.insert(parts, pad .. key .. ' = ' .. _serialize(v, depth + 1))
    end
    local close = string.rep('  ', depth) .. '}'
    return '{\n' .. table.concat(parts, ',\n') .. '\n' .. close
  else
    return string.format('%q', tostring(val))
  end
end

local _ser_mt = {}
_ser_mt.__index = {
  serialize = function(self, data)
    self._data = data
  end,
  exportToString = function(self)
    return 'return ' .. _serialize(self._data or {})
  end
}

MOAISerializer = {
  new = function()
    return setmetatable({}, _ser_mt)
  end,
  serializeToString = function(data)
    return 'return ' .. _serialize(data or {})
  end
}

-- ---------------------------------------------------------------------------
-- HTTP
-- ---------------------------------------------------------------------------

MOAIHttpTask = stub_class({ HTTP_POST = 1 })

-- ---------------------------------------------------------------------------
-- UI / dialogs
-- ---------------------------------------------------------------------------

MOAIDialog        = stub_class({ DIALOG_RESULT_POSITIVE = 1 })
MOAIDialogAndroid = stub_class()

-- ---------------------------------------------------------------------------
-- Social / platform SDKs
-- The game guards every call with "if MOAIFoo then", so nil is correct here.
-- ---------------------------------------------------------------------------

MOAIFacebook                  = nil
MOAIFacebookAndroid           = nil
MOAIGameCenterIOS             = nil
MOAIGooglePlayServicesAndroid = nil

MOAIBilling = stub_class({
  BILLING_PROVIDER_GOOGLE    = 1,
  BILLING_RESULT_SUCCESS     = 0,
  BILLING_RESULT_USER_CANCELED = 1,
  CHECK_BILLING_SUPPORTED    = 1,
  PAYMENT_QUEUE_TRANSACTION  = 1,
  PURCHASE_RESPONSE_RECEIVED = 1
})
MOAIBillingAndroid = nil
MOAIBillingIOS     = nil

MOAISafariIOS     = nil
MOAIBrowserAndroid = nil

MOAIApp        = nil
MOAIAppAndroid = nil
MOAIAppIOS     = nil
