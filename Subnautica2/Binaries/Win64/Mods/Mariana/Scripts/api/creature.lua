-- ============================================================
--  Mariana API — api/creature.lua
--  Custom creature AI blueprint registration.
--
--  Creature entries associate a unique classId with a Blueprint
--  path and spawn rules (biome affinity, weight, cap).
--  Injection into SN2's creature manager is deferred until the
--  game world is live.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Creature = {}

local _creatures = {}  -- classId → CreatureDef
local _pending   = {}  -- injection queue

-- ---- CreatureDef class -------------------------------------

local CreatureDef = Core.Class()

function CreatureDef:init(classId, blueprintPath)
    self.classId       = Core.SanitiseClassId(classId)
    self.blueprintPath = blueprintPath
    self.displayName   = Core.ToDisplayName(classId)
    self.biomes        = {}    -- biomeIds where this creature can spawn
    self.spawnWeight   = 1.0   -- relative frequency (higher = more common)
    self.maxCount      = 5     -- max simultaneous instances in a region
    self.minDepth      = 0
    self.maxDepth      = 500
    self.isAggressive  = false
    self._registered   = false
end

--- Fluent builders.
function CreatureDef:WithName(name)      self.displayName  = name;  return self end
function CreatureDef:InBiome(biomeId)    self.biomes[#self.biomes + 1] = biomeId; return self end
function CreatureDef:WithSpawnWeight(w)  self.spawnWeight  = w;     return self end
function CreatureDef:WithMaxCount(n)     self.maxCount     = n;     return self end
function CreatureDef:WithDepth(min, max) self.minDepth = min; self.maxDepth = max; return self end
function CreatureDef:AsAggressive()      self.isAggressive = true;  return self end

function CreatureDef:Register()
    if self._registered then
        Core.Warn("Creature '" .. self.classId .. "' is already registered.")
        return self
    end
    Creature._doRegister(self)
    return self
end

-- ---- Public API --------------------------------------------

--- Define a new creature and return a CreatureDef builder.
---@param classId       string  Unique identifier
---@param blueprintPath string  Full UE content path to the creature Blueprint
---@return CreatureDef
function Creature.Define(classId, blueprintPath)
    return CreatureDef.new(classId, blueprintPath)
end

function Creature.Get(classId)          return _creatures[classId] end
function Creature.IsRegistered(classId) return _creatures[classId] ~= nil end

function Creature.ForEach(fn)
    for id, def in pairs(_creatures) do Core.SafeCall(fn, id, def) end
end

-- ---- Internal registration ---------------------------------

function Creature._doRegister(def)
    _creatures[def.classId] = def
    def._registered = true
    _pending[#_pending + 1] = def
    Core.Log("Creature registered: " .. def.classId)
    if Mariana and Mariana.Events then
        Mariana.Events._raise("OnCreatureRegistered", { def = def })
    end
end

-- ---- UE5 injection -----------------------------------------

local _mgrCandidates = {
    "SN2CreatureManager",
    "CreatureSpawnManager",
    "WildlifeManager",
    "SN2WildlifeRegistry",
    "CreatureRegistry",
}

function Creature._flushPendingInjects()
    if #_pending == 0 then return end

    local Mgr = nil
    for _, name in ipairs(_mgrCandidates) do
        Mgr = Core.FindFirst(name)
        if Mgr then
            Core.Log("Creature: using manager '" .. name .. "'")
            break
        end
    end

    if not Mgr then
        Core.Warn("Creature: creature manager not found — injections deferred.")
        return
    end

    for _, def in ipairs(_pending) do
        local ok, err = pcall(function()
            if     Mgr.RegisterCreature then Mgr:RegisterCreature(def.classId, def.blueprintPath, def)
            elseif Mgr.AddCreature      then Mgr:AddCreature(def.classId, def)
            end
            Core.Log("Creature: injected '" .. def.classId .. "'")
        end)
        if not ok then
            Core.Error("Creature: injection failed for '" .. def.classId .. "': " .. tostring(err))
        end
    end
    _pending = {}
end

return Creature
