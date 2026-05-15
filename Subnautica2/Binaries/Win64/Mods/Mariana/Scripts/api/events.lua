-- ============================================================
--  Mariana API — api/events.lua
--  Type-safe publish / subscribe event bus.
--
--  Usage (subscribing):
--      Mariana.Events.On("OnGameStart", function(data)
--          print("Game started!")
--      end)
--
--  Usage (raising – internal):
--      Mariana.Events._raise("OnGameStart", { GameMode = gm })
--
--  All callbacks are wrapped in pcall so one bad handler cannot
--  crash other handlers or the mod loader.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Events = {}

-- _handlers[eventName] = { fn, ... }
local _handlers = {}

-- ---- Well-known event names --------------------------------
-- Documented here for IDE/autocomplete support.
--
--  Lifecycle:
--    OnGameStart       { GameMode }
--    OnMapPreLoad      { URL }
--    OnMapLoaded       { URL }
--    OnPlayerSpawn     { Actor }
--
--  Items / Crafting:
--    OnItemRegistered  { def }         (Mariana internal)
--    OnItemPickup      { Actor, Item }
--    OnItemCraft       { Actor, classId, recipe }
--    OnItemDrop        { Actor, Item }
--    OnItemEquip       { Actor, Item, slot }
--
--  Player / World:
--    OnPlayerDamage    { Actor, amount, source }
--    OnPlayerDeath     { Actor }
--    OnCreatureSpawn   { Actor, classId }
--    OnBiomeEnter      { Actor, biomeName }
--
--  Save system:
--    OnBeforeSave      { savePath }
--    OnAfterSave       { savePath }
--    OnAfterLoad       { savePath }

-- ---- Public API --------------------------------------------

--- Subscribe to an event.
---@param eventName string
---@param fn        function  Called with (data) when event fires
---@return integer  Handle that can be passed to Off()
function Events.On(eventName, fn)
    if not _handlers[eventName] then _handlers[eventName] = {} end
    local handle = #_handlers[eventName] + 1
    _handlers[eventName][handle] = fn
    return handle
end

--- Subscribe to an event that fires only once, then auto-removes.
function Events.Once(eventName, fn)
    local handle
    handle = Events.On(eventName, function(data)
        Events.Off(eventName, handle)
        Core.SafeCall(fn, data)
    end)
    return handle
end

--- Unsubscribe a handler.
---@param eventName string
---@param handle    integer
function Events.Off(eventName, handle)
    if _handlers[eventName] then
        _handlers[eventName][handle] = nil
    end
end

--- Remove all handlers for an event.
function Events.Clear(eventName)
    _handlers[eventName] = nil
end

--- Return the number of registered handlers for an event.
function Events.HandlerCount(eventName)
    local n = 0
    if _handlers[eventName] then
        for _ in pairs(_handlers[eventName]) do n = n + 1 end
    end
    return n
end

-- ---- Internal raise ----------------------------------------

--- Fire an event — called by main.lua hooks and subsystems.
---@param eventName string
---@param data      table   Payload passed to each handler
function Events._raise(eventName, data)
    local list = _handlers[eventName]
    if not list then return end
    for _, fn in pairs(list) do
        Core.SafeCall(fn, data)
    end
end

-- ---- UFunction hook bridge ---------------------------------
-- Register a UFunction hook and translate it into a Mariana event.
-- This is the primary bridge between UE5 runtime and mod callbacks.

--- Hook a UFunction and forward its invocation as a Mariana event.
---@param uFunctionPath string  e.g. "/Script/SN2.SN2Character.OnDamaged"
---@param eventName     string  Mariana event name to raise
---@param payloadFn     function|nil  Optional: (self, params...) → data table
function Events.HookUFunction(uFunctionPath, eventName, payloadFn)
    -- UE4SS RegisterHook returns two IDs (pre + post).
    local ok, preId, postId = pcall(RegisterHook, uFunctionPath, function(self, ...)
        local data = payloadFn and payloadFn(self, ...) or { self = self }
        Events._raise(eventName, data)
    end)
    if not ok then
        Core.Warn("Events.HookUFunction failed for '" .. uFunctionPath ..
                  "': " .. tostring(preId))
    end
    return preId, postId
end

return Events
