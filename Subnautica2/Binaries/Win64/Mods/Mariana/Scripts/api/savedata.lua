-- ============================================================
--  Mariana API — api/savedata.lua
--  Per-mod save-slot extension.
--
--  Mods register onSave / onLoad callbacks.  On save, each
--  callback returns a table which is serialised alongside the
--  game's own save slot.  On load the same table is delivered
--  back to the mod.
--
--  Data is stored as JSON sidecar files:
--    <SaveDir>/<slotName>/<modId>.json
--  via the Config subsystem's Load/Save API.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local SaveData = {}

-- _handlers[modId] = { onSave=fn|nil, onLoad=fn|nil, data={} }
local _handlers = {}

-- ---- Registration ------------------------------------------

--- Register save/load callbacks for a mod.
---@param modId  string    Unique mod identifier (used as the sidecar filename)
---@param onSave function  () → table   Return the data you want persisted
---@param onLoad function  (table)      Receive your data when a slot is loaded
function SaveData.Register(modId, onSave, onLoad)
    assert(modId, "SaveData.Register: modId required")
    _handlers[modId] = {
        modId  = modId,
        onSave = onSave,
        onLoad = onLoad,
        data   = {},
    }
    Core.Log("SaveData handler registered: " .. modId)
end

-- ---- In-memory store ---------------------------------------

--- Set a key/value pair in a mod's save data (persisted on next save).
---@param modId string
---@param key   string
---@param value any  (must be JSON-serialisable: string, number, bool, table)
function SaveData.Set(modId, key, value)
    local h = _handlers[modId]
    if not h then
        Core.Warn("SaveData.Set: no handler registered for '" .. modId .. "'")
        return
    end
    h.data[key] = value
end

--- Read a key from a mod's most-recently-loaded save data.
---@param modId   string
---@param key     string
---@return any|nil
function SaveData.Get(modId, key)
    local h = _handlers[modId]
    return h and h.data[key] or nil
end

-- ---- Save / load hooks -------------------------------------

--- Called by the save lifecycle hook.  Serialises all mod data into sidecars.
---@param slotName string
function SaveData._onSaveGame(slotName)
    for modId, h in pairs(_handlers) do
        local payload = {}

        -- Collect data from the onSave callback.
        if h.onSave then
            local ok, result = pcall(h.onSave)
            if ok and type(result) == "table" then
                payload = result
            elseif not ok then
                Core.Error("SaveData: onSave failed for '" .. modId .. "': " .. tostring(result))
            end
        end

        -- Merge any data written with SaveData.Set().
        for k, v in pairs(h.data) do
            payload[k] = v
        end

        if Mariana and Mariana.Config then
            local path = "saves/" .. slotName .. "/" .. modId
            Mariana.Config.Save(path, payload)
            Core.Log("SaveData: saved '" .. modId .. "' → slot '" .. slotName .. "'")
        end
    end

    if Mariana and Mariana.Events then
        Mariana.Events._raise("OnSaveGame", { slot = slotName })
    end
end

--- Called by the load lifecycle hook.  Deserialises mod data from sidecars.
---@param slotName string
function SaveData._onLoadGame(slotName)
    for modId, h in pairs(_handlers) do
        local payload = {}

        if Mariana and Mariana.Config then
            local path = "saves/" .. slotName .. "/" .. modId
            payload = Mariana.Config.Load(path) or {}
        end

        h.data = payload

        if h.onLoad then
            Core.SafeCall(h.onLoad, payload)
        end
        Core.Log("SaveData: loaded '" .. modId .. "' ← slot '" .. slotName .. "'")
    end

    if Mariana and Mariana.Events then
        Mariana.Events._raise("OnLoadGame", { slot = slotName })
    end
end

--- Query the current slot name from the game's save manager.
---@return string  Slot name, or "default" if it cannot be determined
function SaveData._getCurrentSlot()
    local candidates = {
        "SN2SaveManager",
        "SaveManager",
        "GameSaveSubsystem",
        "SN2SaveSubsystem",
    }
    for _, name in ipairs(candidates) do
        local Mgr = Core.FindFirst(name)
        if Mgr then
            if Mgr.GetCurrentSlotName then
                local slot = Mgr:GetCurrentSlotName()
                if slot then return tostring(slot) end
            elseif Mgr.CurrentSlot then
                local slot = Core.GetProp(Mgr, "CurrentSlot")
                if slot then return tostring(slot) end
            end
        end
    end
    return "default"
end

return SaveData
