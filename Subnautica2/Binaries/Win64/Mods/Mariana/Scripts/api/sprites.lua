-- ============================================================
--  Mariana API — api/sprites.lua
--  Icon / texture registry for mod items.
--
--  In UE5 icons are typically UTexture2D or UPaperSprite assets
--  stored in the content browser.  This module provides:
--    • A path-based registry (asset path string → classId)
--    • Helpers to load textures from mod sub-folders
--    • A deferred injection pass that wires sprites into the
--      game's UI icon resolver once UObjects are available.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Sprites = {}

-- _sprites[classId] = { path=string, texture=UObject|nil }
local _sprites = {}

-- ---- Public API --------------------------------------------

--- Register an asset-path icon for a classId.
---@param classId   string  Item/entity class identifier
---@param assetPath string  UE content path, e.g. "/Game/Mods/MyMod/Icons/MyItem"
function Sprites.Register(classId, assetPath)
    _sprites[classId] = { path = assetPath, texture = nil }
    Core.Log("Sprite registered for: " .. classId .. " → " .. assetPath)
end

--- Check if a sprite is registered.
function Sprites.IsRegistered(classId)
    return _sprites[classId] ~= nil
end

--- Get the registered sprite entry for a classId.
---@return table|nil  { path, texture }
function Sprites.Get(classId)
    return _sprites[classId]
end

--- Get the resolved UTexture2D for a classId (may be nil if not yet loaded).
---@return UObject|nil
function Sprites.GetTexture(classId)
    local entry = _sprites[classId]
    if not entry then return nil end
    if entry.texture and entry.texture:IsValid() then return entry.texture end
    -- Try to load now.
    Sprites._load(classId)
    return _sprites[classId] and _sprites[classId].texture or nil
end

-- ---- Asset loading -----------------------------------------

function Sprites._load(classId)
    local entry = _sprites[classId]
    if not entry or not entry.path then return end

    local ok, tex = pcall(LoadAsset, entry.path)
    if ok and tex and tex:IsValid() then
        entry.texture = tex
        Core.Log("Sprite loaded: " .. classId)
    else
        Core.Warn("Sprite load failed for: " .. classId .. " (" .. entry.path .. ")")
    end
end

--- Force-load all registered sprites that haven't been resolved yet.
--- Call this from Events.OnGameStart where UObjects are guaranteed ready.
function Sprites.LoadAll()
    for classId, entry in pairs(_sprites) do
        if not (entry.texture and entry.texture:IsValid()) then
            Sprites._load(classId)
        end
    end
end

-- ---- Mod asset path helpers --------------------------------

--- Build a content-browser path for an asset inside a mod's folder.
---@param modName   string  e.g. "MyAwesomeMod"
---@param assetName string  e.g. "Icons/MyItem"
---@return string
function Sprites.ModAssetPath(modName, assetName)
    -- Convention: mods place their cooked assets under /Game/Mods/<ModName>/
    return "/Game/Mods/" .. modName .. "/" .. assetName
end

--- Convenience: load a Texture2D from a raw file path on disk (editor/dev use).
--- NOTE: LoadAsset works with pak-cooked paths; raw file loading requires
---       a separate UE4SS C++ mod or Blueprint.
---@param filePath string  Absolute or relative file path
---@return UObject|nil
function Sprites.LoadFromFile(filePath)
    Core.Warn("Sprites.LoadFromFile: not supported in shipped builds. " ..
              "Cook the texture into a pak or use a C++ loader mod.")
    return nil
end

return Sprites
