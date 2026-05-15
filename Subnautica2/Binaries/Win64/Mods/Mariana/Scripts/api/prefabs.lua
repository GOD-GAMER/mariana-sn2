-- ============================================================
--  Mariana API — api/prefabs.lua
--  Actor / prefab spawning helpers.
--
--  UE5 "prefabs" are Blueprints (UClass derived from AActor).
--  This module provides:
--    • A Blueprint-path registry
--    • A one-call spawn helper using UE4SS StaticConstructObject /
--      UWorld::SpawnActor patterns
--    • Deferred spawn queue for use before the world is ready
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Prefabs = {}

-- _prefabs[classId] = { blueprintPath=string, class=UClass|nil }
local _prefabs = {}

-- ---- Registration ------------------------------------------

--- Register a Blueprint path under a friendly classId.
---@param classId       string  Unique identifier
---@param blueprintPath string  Full UE content path, e.g.
---                             "/Game/Mods/MyMod/BP_MyActor.BP_MyActor_C"
function Prefabs.Register(classId, blueprintPath)
    _prefabs[classId] = { blueprintPath = blueprintPath, class = nil }
    Core.Log("Prefab registered: " .. classId)
end

--- Check if a classId is registered.
function Prefabs.IsRegistered(classId)
    return _prefabs[classId] ~= nil
end

-- ---- Class resolution --------------------------------------

function Prefabs._resolveClass(classId)
    local entry = _prefabs[classId]
    if not entry then return nil end
    if entry.class and entry.class:IsValid() then return entry.class end

    local ok, cls = pcall(function()
        return StaticFindObject(nil, nil, entry.blueprintPath)
    end)
    if ok and cls and cls:IsValid() then
        entry.class = cls
        return cls
    end
    Core.Warn("Prefabs: could not resolve class for '" .. classId ..
              "' at '" .. entry.blueprintPath .. "'")
    return nil
end

-- ---- Spawning ----------------------------------------------

--- Spawn an actor by classId at the given world location.
---@param classId  string
---@param location table   { X=float, Y=float, Z=float }
---@param rotation table   { Pitch=float, Yaw=float, Roll=float } (optional)
---@return AActor|nil
function Prefabs.Spawn(classId, location, rotation)
    local cls = Prefabs._resolveClass(classId)
    if not cls then
        Core.Error("Prefabs.Spawn: unknown classId '" .. classId .. "'")
        return nil
    end

    local actor = nil
    Core.RunOnGameThread(function()
        local ok, result = pcall(function()
            -- UE4SS exposes StaticConstructObject; actual world spawning
            -- requires the World object and SpawnActor UFunction call.
            -- Pattern:
            --   local World = FindFirstOf("World")
            --   actor = World:SpawnActor(cls, location, rotation)
            --
            -- TODO: confirm SpawnActor UFunction signature via SDK dump.
            local World = Core.FindFirst("World")
            if not World or not World:IsValid() then
                Core.Warn("Prefabs.Spawn: no valid World found.")
                return
            end
            -- Fallback via SpawnActor UFunction (generic UE call):
            actor = World:SpawnActor(cls,
                { X = (location and location.X or 0),
                  Y = (location and location.Y or 0),
                  Z = (location and location.Z or 0) },
                rotation or { Pitch = 0, Yaw = 0, Roll = 0 })
        end)
        if not ok then
            Core.Error("Prefabs.Spawn error: " .. tostring(result))
        end
    end)
    return actor
end

--- Spawn an actor by its full Blueprint path directly (no prior registration needed).
---@param blueprintPath string
---@param location      table
---@param rotation      table  (optional)
---@return AActor|nil
function Prefabs.SpawnRaw(blueprintPath, location, rotation)
    local tempId = "__raw__" .. blueprintPath
    if not _prefabs[tempId] then
        Prefabs.Register(tempId, blueprintPath)
    end
    return Prefabs.Spawn(tempId, location, rotation)
end

-- ---- Component helpers -------------------------------------

--- Add a UActorComponent to an existing actor by class name.
---@param actor     AActor
---@param compClass string  Short class name, e.g. "StaticMeshComponent"
---@return UObject|nil
function Prefabs.AddComponent(actor, compClass)
    if not actor or not actor:IsValid() then return nil end
    local ok, comp = pcall(function()
        local cls = StaticFindObject(nil, nil, "/Script/Engine." .. compClass)
        return StaticConstructObject(cls, actor)
    end)
    if ok and comp then return comp end
    Core.Error("Prefabs.AddComponent: failed to add " .. compClass)
    return nil
end

--- Recursively find a child component by name.
---@param actor     AActor
---@param childName string
---@return UObject|nil
function Prefabs.FindChild(actor, childName)
    if not actor or not actor:IsValid() then return nil end
    -- UE: actor.RootComponent -> iterate AttachChildren
    -- Simplified linear search using ForEachUObject would be expensive;
    -- prefer GetComponentsByClass from the actor's BP if available.
    local ok, result = pcall(function()
        local components = actor:GetComponentsByClass(nil)
        if components then
            for i = 1, components:GetArrayNum() do
                local c = components[i]
                if c and c:IsValid() then
                    local name = c:GetFName():ToString()
                    if name == childName then return c end
                end
            end
        end
    end)
    if ok then return result end
    return nil
end

return Prefabs
