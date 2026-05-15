-- ============================================================
--  Mariana API — api/biome.lua
--  Custom biome / ambient data registration.
--
--  Biomes in UE5 SN2 are expected to be DataAssets describing
--  fog, lighting, music, temperature, and creature spawn rules.
--  This module provides a builder API and defers UE injection
--  until the game's biome registry is accessible.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Biome = {}

local _biomes  = {}  -- biomeId → BiomeDef
local _pending = {}  -- pending injection queue

-- ---- BiomeDef class ----------------------------------------

local BiomeDef = Core.Class()

function BiomeDef:init(biomeId, displayName)
    self.biomeId       = biomeId
    self.displayName   = displayName or Core.ToDisplayName(biomeId)
    self.depth         = { min = 0,    max = 500 }
    self.fogColor      = { R = 0.02,   G = 0.08, B = 0.15, A = 1.0 }
    self.fogDensity    = 0.05
    self.ambientLight  = 0.3
    self.temperature   = 4.0    -- Celsius
    self.musicEvent    = nil    -- FMOD event path for biome music
    self.ambientEvents = {}     -- FMOD ambient loop paths
    self.creatures     = {}     -- classIds of creatures that spawn here
    self._registered   = false
end

--- Fluent builders.
function BiomeDef:WithDepth(min, max)
    self.depth = { min = min, max = max }; return self
end

function BiomeDef:WithFog(r, g, b, density)
    self.fogColor   = { R = r, G = g, B = b, A = 1.0 }
    self.fogDensity = density
    return self
end

function BiomeDef:WithAmbientLight(v)  self.ambientLight = v; return self end
function BiomeDef:WithTemperature(c)   self.temperature  = c; return self end
function BiomeDef:WithMusic(fmodPath)  self.musicEvent   = fmodPath; return self end

function BiomeDef:AddAmbient(fmodPath)
    self.ambientEvents[#self.ambientEvents + 1] = fmodPath; return self
end

function BiomeDef:AddCreature(classId)
    self.creatures[#self.creatures + 1] = classId; return self
end

function BiomeDef:Register()
    if self._registered then
        Core.Warn("Biome '" .. self.biomeId .. "' is already registered.")
        return self
    end
    Biome._doRegister(self)
    return self
end

-- ---- Public API --------------------------------------------

--- Define a new biome and return a BiomeDef builder.
---@param biomeId     string  Unique identifier
---@param displayName string  UI display name
---@return BiomeDef
function Biome.Define(biomeId, displayName)
    return BiomeDef.new(biomeId, displayName)
end

function Biome.Get(biomeId)          return _biomes[biomeId] end
function Biome.IsRegistered(biomeId) return _biomes[biomeId] ~= nil end

function Biome.ForEach(fn)
    for id, def in pairs(_biomes) do Core.SafeCall(fn, id, def) end
end

-- ---- Internal registration ---------------------------------

function Biome._doRegister(def)
    _biomes[def.biomeId] = def
    def._registered = true
    _pending[#_pending + 1] = def
    Core.Log("Biome registered: " .. def.biomeId)
    if Mariana and Mariana.Events then
        Mariana.Events._raise("OnBiomeRegistered", { def = def })
    end
end

-- ---- UE5 injection -----------------------------------------

local _dbCandidates = {
    "UWEWorldBiomeDataAsset",
    "BiomeDataRegistry",
    "OceanBiomeManager",
    "WorldBiomeHandler",
    "SN2WorldSettingsManager",
}

function Biome._flushPendingInjects()
    if #_pending == 0 then return end

    local DB = nil
    for _, name in ipairs(_dbCandidates) do
        DB = Core.FindFirst(name)
        if DB then
            Core.Log("Biome: using registry '" .. name .. "'")
            break
        end
    end

    if not DB then
        Core.Warn("Biome: biome registry not found — injections deferred.")
        return
    end

    for _, def in ipairs(_pending) do
        local ok, err = pcall(function()
            if     DB.RegisterBiome then DB:RegisterBiome(def.biomeId, def)
            elseif DB.AddBiome     then DB:AddBiome(def.biomeId, def)
            end
            Core.Log("Biome: injected '" .. def.biomeId .. "'")
        end)
        if not ok then
            Core.Error("Biome: injection failed for '" .. def.biomeId .. "': " .. tostring(err))
        end
    end
    _pending = {}
end

return Biome
