-- ============================================================
--  Mariana API — api/core.lua
--  Foundational utilities used by every other subsystem.
-- ============================================================

local Core = {}

-- ---- Logging -----------------------------------------------

local PREFIX = "[Mariana] "

function Core.Log(msg)
    print(PREFIX .. tostring(msg))
end

function Core.Warn(msg)
    print(PREFIX .. "WARN  " .. tostring(msg))
end

function Core.Error(msg)
    print(PREFIX .. "ERROR " .. tostring(msg))
end

-- ---- Protected call wrapper --------------------------------
-- Prevents a single bad callback from crashing the whole mod.
function Core.SafeCall(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok then
        Core.Error("SafeCall error: " .. tostring(err))
    end
end

-- ---- Simple OOP class factory ------------------------------
-- Usage:
--   local MyClass = Core.Class()
--   function MyClass:init(x) self.x = x end
--   function MyClass:getX()  return self.x end
--   local obj = MyClass.new(42)
function Core.Class(parent)
    local cls = {}
    cls.__index = cls
    if parent then
        setmetatable(cls, { __index = parent })
    end
    function cls.new(...)
        local self = setmetatable({}, cls)
        if self.init then self:init(...) end
        return self
    end
    return cls
end

-- ---- String helpers ----------------------------------------

--- Convert "some_class_id" → "Some Class Id"
function Core.ToDisplayName(id)
    if not id then return "" end
    return (id:gsub("_", " "):gsub("(%a)([%w_']*)", function(a, b)
        return a:upper() .. b:lower()
    end))
end

--- Sanitise a class ID: lower-case, no spaces, alphanumeric + underscore only.
function Core.SanitiseClassId(id)
    if not id then return "" end
    return id:lower():gsub("%s+", "_"):gsub("[^%w_]", "")
end

-- ---- Table helpers -----------------------------------------

--- Deep-copy a table.
function Core.DeepCopy(orig)
    local copy
    if type(orig) == "table" then
        copy = {}
        for k, v in pairs(orig) do
            copy[Core.DeepCopy(k)] = Core.DeepCopy(v)
        end
        setmetatable(copy, Core.DeepCopy(getmetatable(orig)))
    else
        copy = orig
    end
    return copy
end

--- Merge src fields into dst (shallow).
function Core.Merge(dst, src)
    for k, v in pairs(src) do dst[k] = v end
    return dst
end

-- ---- UE5 object helpers ------------------------------------

--- Safely get a property from a UObject; returns nil on error.
function Core.GetProp(obj, name)
    if not obj or not obj:IsValid() then return nil end
    local ok, val = pcall(function() return obj[name] end)
    if ok then return val end
    return nil
end

--- Safely set a property on a UObject.
function Core.SetProp(obj, name, value)
    if not obj or not obj:IsValid() then return false end
    local ok, err = pcall(function() obj[name] = value end)
    if not ok then
        Core.Error("SetProp '" .. name .. "': " .. tostring(err))
    end
    return ok
end

--- Find the first live instance of a class by short name.
---@param shortName string  e.g. "PlayerController"
---@return UObject|nil
function Core.FindFirst(shortName)
    local ok, obj = pcall(FindFirstOf, shortName)
    if ok then return obj end
    return nil
end

--- Find all live instances of a class by short name.
---@param shortName string
---@return table
function Core.FindAll(shortName)
    local ok, list = pcall(FindAllOf, shortName)
    if ok and list then return list end
    return {}
end

--- Execute a function on the game thread (safe for async contexts).
function Core.RunOnGameThread(fn)
    ExecuteInGameThread(fn)
end

return Core
