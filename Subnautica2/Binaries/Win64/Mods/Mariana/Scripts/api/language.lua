-- ============================================================
--  Mariana API — api/language.lua
--  Localization / string-table registry.
--
--  Subnautica 2 uses Unreal's FText / string tables internally.
--  This module provides a mod-side override layer:
--    1. Mods register key→string pairs here.
--    2. The lookup helper checks this table first, then falls
--       back to the game's native FText resolution.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Language = {}

-- Per-language string tables.  "en" is the default fallback.
-- _strings["en"]["SomeKey"] = "Some Value"
local _strings = { en = {} }

-- Active language (mirrors the game setting where possible).
local _active = "en"

-- ---- Public API --------------------------------------------

--- Set the active language code (e.g. "en", "de", "fr").
function Language.SetActive(lang)
    _active = lang:lower()
    Core.Log("Language set to: " .. _active)
end

--- Get the active language code.
function Language.GetActive()
    return _active
end

--- Register a localisation string for the active language.
---@param key    string  Unique string key
---@param value  string  Display string
function Language.Set(key, value)
    if not _strings[_active] then _strings[_active] = {} end
    _strings[_active][key] = value
end

--- Register a string for a specific language.
---@param lang   string
---@param key    string
---@param value  string
function Language.SetForLanguage(lang, key, value)
    lang = lang:lower()
    if not _strings[lang] then _strings[lang] = {} end
    _strings[lang][key] = value
end

--- Register multiple strings at once for the active language.
---@param tbl table  { key = value, ... }
function Language.SetMany(tbl)
    for k, v in pairs(tbl) do
        Language.Set(k, v)
    end
end

--- Look up a string.  Falls back: active → en → key itself.
---@param key string
---@return string
function Language.Get(key)
    local lang_table = _strings[_active]
    if lang_table and lang_table[key] then
        return lang_table[key]
    end
    -- English fallback
    if _strings.en and _strings.en[key] then
        return _strings.en[key]
    end
    -- Try native FText via UE (may not be available in all contexts)
    local ok, result = pcall(function()
        -- SN2: localisation tables live in DefaultGame.ini / LOCTABLE assets.
        -- UE4SS can look up FText keys via StaticFindObject on the string table.
        -- NOTE: Actual class path TBD — update once SDK headers are dumped.
        local loc = StaticFindObject(nil, nil, "/Game/Content/Localization/" .. key)
        if loc and loc:IsValid() then
            return tostring(loc.StringValue)
        end
    end)
    if ok and result then return result end
    -- Last resort: return the key so at least something is displayed.
    return key
end

--- Return all registered keys for the active language.
---@return table
function Language.AllKeys()
    local keys = {}
    local tbl = _strings[_active] or {}
    for k in pairs(tbl) do keys[#keys + 1] = k end
    return keys
end

--- Register display/tooltip strings for an item in one call.
--- Convenience used by Items.Register().
---@param classId    string
---@param name       string
---@param tooltip    string
function Language.RegisterItem(classId, name, tooltip)
    Language.Set(classId,              name)
    Language.Set(classId .. "_Tooltip", tooltip or "")
end

return Language
