-- ============================================================
--  Mariana API — api/sound.lua
--  FMOD bank and event registration.
--
--  SN2 uses FMOD Studio for audio.  Mods can register custom
--  .bank files and play named events via this module.
--  Bank loading is attempted immediately; if the audio manager
--  is not yet available it retries on OnGameStart.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Sound = {}

-- _banks[bankId]  = { path=string, loaded=bool }
-- _events[eventId] = { fmodPath=string, bankId=string|nil }
local _banks  = {}
local _events = {}

local _mgrCandidates = {
    "SN2AudioManager",
    "FMODAudioManager",
    "FMODSystem",
    "AudioManager",
    "SN2SoundManager",
}

local function _findManager()
    for _, name in ipairs(_mgrCandidates) do
        local mgr = Core.FindFirst(name)
        if mgr then return mgr end
    end
    return nil
end

-- ---- Bank management ---------------------------------------

--- Register and immediately attempt to load an FMOD .bank file.
---@param bankId   string  Unique identifier for this bank
---@param bankPath string  Absolute or content-relative path to the .bank file
function Sound.RegisterBank(bankId, bankPath)
    assert(bankId and bankPath, "Sound.RegisterBank: bankId and bankPath required")
    _banks[bankId] = { path = bankPath, loaded = false }
    Core.Log("Sound bank registered: " .. bankId)
    Sound._tryLoadBank(bankId)
end

function Sound._tryLoadBank(bankId)
    local entry = _banks[bankId]
    if not entry or entry.loaded then return end

    local mgr = _findManager()
    if mgr and mgr.LoadBank then
        local ok, err = pcall(function() mgr:LoadBank(entry.path) end)
        if ok then
            entry.loaded = true
            Core.Log("Sound: bank loaded: " .. bankId)
        else
            Core.Warn("Sound: bank load failed for '" .. bankId .. "': " .. tostring(err))
        end
    else
        Core.Warn("Sound: audio manager not ready — bank '" .. bankId .. "' will retry on game start.")
    end
end

-- ---- Event registration ------------------------------------

--- Register an FMOD event path under a friendly eventId.
---@param eventId  string  Unique identifier (e.g. "mymod_explosion")
---@param fmodPath string  FMOD event path (e.g. "event:/Mods/MyMod/Explosion")
---@param bankId   string|nil  Parent bank identifier (optional)
function Sound.RegisterEvent(eventId, fmodPath, bankId)
    assert(eventId and fmodPath, "Sound.RegisterEvent: eventId and fmodPath required")
    _events[eventId] = { fmodPath = fmodPath, bankId = bankId }
    Core.Log("Sound event registered: " .. eventId .. " → " .. fmodPath)
end

-- ---- Playback ----------------------------------------------

--- Play a registered FMOD event, optionally at a world location.
---@param eventId  string
---@param location table|nil  { X=float, Y=float, Z=float }
function Sound.Play(eventId, location)
    local ev = _events[eventId]
    if not ev then
        Core.Warn("Sound.Play: unknown eventId '" .. eventId .. "'")
        return
    end

    Core.RunOnGameThread(function()
        local ok, err = pcall(function()
            local mgr = _findManager()
            if not mgr then
                Core.Warn("Sound.Play: audio manager not found for '" .. eventId .. "'")
                return
            end
            if location and mgr.PlayEventAtLocation then
                mgr:PlayEventAtLocation(ev.fmodPath, location)
            elseif mgr.PlayEvent then
                mgr:PlayEvent(ev.fmodPath)
            else
                Core.Warn("Sound.Play: no PlayEvent method on audio manager")
            end
        end)
        if not ok then
            Core.Error("Sound.Play error for '" .. eventId .. "': " .. tostring(err))
        end
    end)
end

--- Stop a registered FMOD event.
---@param eventId string
function Sound.Stop(eventId)
    local ev = _events[eventId]
    if not ev then return end

    Core.RunOnGameThread(function()
        local ok, err = pcall(function()
            local mgr = _findManager()
            if mgr and mgr.StopEvent then
                mgr:StopEvent(ev.fmodPath)
            end
        end)
        if not ok then
            Core.Error("Sound.Stop error for '" .. eventId .. "': " .. tostring(err))
        end
    end)
end

--- Play a raw FMOD path without prior registration.
---@param fmodPath string
---@param location table|nil
function Sound.PlayRaw(fmodPath, location)
    local tempId = "__raw__" .. fmodPath
    if not _events[tempId] then
        Sound.RegisterEvent(tempId, fmodPath)
    end
    Sound.Play(tempId, location)
end

-- ---- Flush -------------------------------------------------

--- Retry loading any banks that failed on registration (called on game start).
function Sound._flushPendingInjects()
    for bankId, entry in pairs(_banks) do
        if not entry.loaded then
            Sound._tryLoadBank(bankId)
        end
    end
end

return Sound
