-- ============================================================
--  Mariana API — api/config.lua
--  JSON-backed persistent configuration for mods.
--
--  Usage:
--      local cfg = Mariana.Config.Load("MyMod", {
--          debug   = false,
--          maxItems = 10,
--      })
--      print(cfg.maxItems)   -- 10 (or saved value)
--      cfg.maxItems = 20
--      Mariana.Config.Save("MyMod", cfg)
--
--  Config files are stored at:
--      <Win64>/Mods/<ModName>/config.json
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Config = {}

-- ---- Helpers -----------------------------------------------

local function _configPath(modName)
    -- UE4SS: IterateGameDirectories().Game gives the game content dir,
    -- but we want Win64/Mods/<ModName>/ which is relative to the exe.
    -- Use a relative path that works when Win64 is the working dir.
    return "Mods/" .. modName .. "/config.json"
end

-- Basic JSON serialiser/deserialiser implemented in pure Lua.
-- For production use consider shipping a small C++ UE4SS mod with
-- the Newtonsoft.Json or RapidJSON binding, but this handles the
-- common case of flat tables with string/number/boolean values.

local function _encode(val, indent)
    indent = indent or ""
    local t = type(val)
    if t == "nil"     then return "null"
    elseif t == "boolean" then return tostring(val)
    elseif t == "number"  then return tostring(val)
    elseif t == "string"  then
        -- Escape special characters.
        return '"' .. val:gsub('\\','\\\\'):gsub('"','\\"')
                         :gsub('\n','\\n'):gsub('\r','\\r')
                         :gsub('\t','\\t') .. '"'
    elseif t == "table" then
        -- Array?
        local isArray = (#val > 0)
        if isArray then
            local items = {}
            for _, v in ipairs(val) do
                items[#items + 1] = _encode(v, indent .. "  ")
            end
            return "[\n" .. indent .. "  " ..
                   table.concat(items, ",\n" .. indent .. "  ") ..
                   "\n" .. indent .. "]"
        else
            local items = {}
            for k, v in pairs(val) do
                items[#items + 1] = '"' .. tostring(k) .. '": ' ..
                                    _encode(v, indent .. "  ")
            end
            if #items == 0 then return "{}" end
            return "{\n" .. indent .. "  " ..
                   table.concat(items, ",\n" .. indent .. "  ") ..
                   "\n" .. indent .. "}"
        end
    end
    return "null"
end

-- Minimal JSON parser — handles the output of _encode.
local function _decode(str)
    -- Strip whitespace, then parse.
    local pos = 1

    local function skip()
        while pos <= #str and str:sub(pos,pos):match("%s") do pos = pos + 1 end
    end

    local parseValue  -- forward declaration

    local function parseString()
        pos = pos + 1  -- skip opening "
        local s = ""
        while pos <= #str do
            local c = str:sub(pos,pos)
            if c == '"' then pos = pos + 1; return s end
            if c == '\\' then
                pos = pos + 1
                local e = str:sub(pos,pos)
                if     e == 'n'  then s = s .. "\n"
                elseif e == 'r'  then s = s .. "\r"
                elseif e == 't'  then s = s .. "\t"
                elseif e == '"'  then s = s .. '"'
                elseif e == '\\' then s = s .. '\\'
                else                  s = s .. e end
            else
                s = s .. c
            end
            pos = pos + 1
        end
        return s
    end

    local function parseObject()
        pos = pos + 1  -- skip {
        local obj = {}
        skip()
        if str:sub(pos,pos) == '}' then pos = pos + 1; return obj end
        while pos <= #str do
            skip()
            local k = parseString()
            skip()
            pos = pos + 1  -- skip :
            skip()
            obj[k] = parseValue()
            skip()
            local c = str:sub(pos,pos)
            if c == '}' then pos = pos + 1; return obj end
            if c == ',' then pos = pos + 1 end
        end
        return obj
    end

    local function parseArray()
        pos = pos + 1  -- skip [
        local arr = {}
        skip()
        if str:sub(pos,pos) == ']' then pos = pos + 1; return arr end
        while pos <= #str do
            skip()
            arr[#arr + 1] = parseValue()
            skip()
            local c = str:sub(pos,pos)
            if c == ']' then pos = pos + 1; return arr end
            if c == ',' then pos = pos + 1 end
        end
        return arr
    end

    parseValue = function()
        skip()
        local c = str:sub(pos,pos)
        if c == '"' then return parseString()
        elseif c == '{' then return parseObject()
        elseif c == '[' then return parseArray()
        elseif str:sub(pos, pos+3) == 'true'  then pos = pos+4; return true
        elseif str:sub(pos, pos+4) == 'false' then pos = pos+5; return false
        elseif str:sub(pos, pos+3) == 'null'  then pos = pos+4; return nil
        else
            -- number
            local numStr = str:match("^-?%d+%.?%d*[eE]?[+-]?%d*", pos)
            if numStr then pos = pos + #numStr; return tonumber(numStr) end
        end
        return nil
    end

    return parseValue()
end

-- ---- Public API --------------------------------------------

--- Load a config file.  If the file doesn't exist or is unreadable,
--- returns (a copy of) the defaults table.
---@param modName  string
---@param defaults table   Default values; merged with saved values.
---@return table
function Config.Load(modName, defaults)
    defaults = defaults or {}
    local path = _configPath(modName)
    local file = io.open(path, "r")
    if not file then
        Core.Log("Config: no file at '" .. path .. "', using defaults.")
        return Core.DeepCopy(defaults)
    end
    local raw = file:read("*a")
    file:close()

    local ok, data = pcall(_decode, raw)
    if not ok or type(data) ~= "table" then
        Core.Warn("Config: failed to parse '" .. path .. "', using defaults.")
        return Core.DeepCopy(defaults)
    end

    -- Merge: keep saved values but add any new defaults.
    for k, v in pairs(defaults) do
        if data[k] == nil then data[k] = v end
    end
    Core.Log("Config loaded: " .. modName)
    return data
end

--- Save a config table to disk as JSON.
---@param modName string
---@param data    table
---@return bool
function Config.Save(modName, data)
    local path = _configPath(modName)

    -- Ensure directory exists (Lua io doesn't create dirs; use os.execute).
    local dir = path:match("^(.*)/")
    if dir then
        os.execute('if not exist "' .. dir:gsub("/", "\\") .. '" mkdir "' ..
                   dir:gsub("/", "\\") .. '"')
    end

    local file = io.open(path, "w")
    if not file then
        Core.Error("Config.Save: could not open '" .. path .. "' for writing.")
        return false
    end
    file:write(_encode(data))
    file:close()
    Core.Log("Config saved: " .. modName)
    return true
end

--- Reset config to defaults and save.
function Config.Reset(modName, defaults)
    return Config.Save(modName, Core.DeepCopy(defaults or {}))
end

return Config
