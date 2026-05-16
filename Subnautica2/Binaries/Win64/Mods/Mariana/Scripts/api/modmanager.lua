-- ============================================================
--  Mariana API — api/modmanager.lua
--  In-game mod manager surface.
--
--  Runtime control surface for mods installed via the Mariana
--  desktop manager (or dropped in by hand). UE4SS cannot safely
--  unload Lua state, so installation/uninstallation lives in the
--  desktop app — this subsystem provides:
--
--    • Discovery — enumerate Mods/<name>/ via the native helper
--      MarianaCPP_ListMods() and parse each manifest.json.
--    • Console commands — list, info, enable/disable, open config.
--    • In-game Options panel — toggles per mod (next-launch).
--    • Per-mod enable state persisted to mods_enabled.json.
--
--  Enable/disable toggles do NOT take effect until next launch —
--  UE4SS reads ue4ss/Mods/mods.txt once at process start. The
--  subsystem writes a sidecar file that the desktop app (or a
--  startup hook) consumes to apply the changes before the next
--  game run.
-- ============================================================

local Core    = Mariana and Mariana.Core    or require("api/core")
local Config  = Mariana and Mariana.Config  or require("api/config")
local Console = Mariana and Mariana.Console or require("api/console")
local Options = Mariana and Mariana.Options or require("api/options")

local ModManager = {}

local STATE_KEY = "mariana_modmanager"
local OPEN_APP_URL = "mariana://"

-- _mods[name] = { name, version, author, description, dependencies, path, manifest_path }
local _mods       = {}
local _modOrder   = {}            -- preserves discovery order for stable iteration
local _pendingEnable = {}         -- name -> bool (queued until restart)

-- ---- JSON ---------------------------------------------------
-- Reuse the Config subsystem's parser by piggybacking through a
-- temporary file is not viable; instead we parse manifest.json
-- inline using the same tolerant subset that StackAll uses.
-- Manifests are flat key/value JSON per the Thunderstore spec.

local function _parseManifest(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local raw = f:read("*a")
    f:close()
    if not raw or raw == "" then return nil end

    local m = {}
    -- string fields
    for k, v in raw:gmatch('"([%w_]+)"%s*:%s*"([^"]*)"') do m[k] = v end
    -- numeric / boolean
    for k, v in raw:gmatch('"([%w_]+)"%s*:%s*(true)')   do m[k] = true end
    for k, v in raw:gmatch('"([%w_]+)"%s*:%s*(false)')  do m[k] = false end
    -- string arrays (dependencies)
    local deps = {}
    local depBlock = raw:match('"dependencies"%s*:%s*%[(.-)%]')
    if depBlock then
        for s in depBlock:gmatch('"([^"]+)"') do deps[#deps + 1] = s end
    end
    if next(deps) then m.dependencies = deps end
    return m
end

-- ---- Discovery ----------------------------------------------

local function _discover()
    _mods     = {}
    _modOrder = {}

    local listFn = rawget(_G, "MarianaCPP_ListMods")
    if type(listFn) ~= "function" then
        Core.Warn("ModManager: MarianaCPP_ListMods() unavailable — " ..
                  "is MarianaCPP loaded? Skipping discovery.")
        return
    end

    local ok, entries = pcall(listFn)
    if not ok or type(entries) ~= "table" then
        Core.Warn("ModManager: native list returned no data: " .. tostring(entries))
        return
    end

    for _, e in ipairs(entries) do
        if e and e.name and e.name ~= "" then
            local rec = {
                name          = e.name,
                path          = e.path,
                manifest_path = e.manifest_path,
            }
            if e.manifest_path then
                local m = _parseManifest(e.manifest_path)
                if m then
                    rec.version       = m.version_number or m.version
                    rec.description   = m.description
                    rec.author        = m.author
                    rec.website       = m.website_url
                    rec.dependencies  = m.dependencies
                end
            end
            _mods[rec.name] = rec
            _modOrder[#_modOrder + 1] = rec.name
        end
    end
    table.sort(_modOrder)
    Core.Log("ModManager: discovered " .. #_modOrder .. " mod(s).")
end

-- ---- Enable state -------------------------------------------

local function _loadPending()
    local cfg = Config.Load(STATE_KEY, { pending = {} }) or {}
    _pendingEnable = cfg.pending or {}
end

local function _savePending()
    Config.Save(STATE_KEY, { pending = _pendingEnable })
end

local function _schedule(name, enabled)
    if not _mods[name] then return false, "unknown mod: " .. tostring(name) end
    _pendingEnable[name] = enabled and true or false
    _savePending()
    return true
end

-- ---- Public API ---------------------------------------------

function ModManager.List()
    local out = {}
    for _, name in ipairs(_modOrder) do out[#out + 1] = _mods[name] end
    return out
end

function ModManager.Get(name)
    return _mods[name]
end

function ModManager.Pending()
    local out = {}
    for k, v in pairs(_pendingEnable) do out[k] = v end
    return out
end

function ModManager.Refresh()
    _discover()
    return #_modOrder
end

-- ---- Console commands ---------------------------------------

local function _fmtRow(rec)
    local pending = _pendingEnable[rec.name]
    local pendStr = pending == nil and ""
        or (pending and "  (pending: enable on restart)"
                     or  "  (pending: disable on restart)")
    return ("  %-32s %s  %s%s"):format(
        rec.name,
        rec.version or "?",
        rec.author  or "",
        pendStr)
end

Console.Register("mariana_mods_list", function()
    print("=== Installed mods (" .. #_modOrder .. ") ===")
    for _, name in ipairs(_modOrder) do print(_fmtRow(_mods[name])) end
    return true
end, "List every detected mod with version + author.")

Console.Register("mariana_mods_info", function(parts)
    local name = parts and parts[2]
    if not name then print("usage: mariana_mods_info <name>"); return true end
    local rec = _mods[name]
    if not rec then print("no such mod: " .. name); return true end
    print("Name:        " .. rec.name)
    print("Version:     " .. (rec.version or "?"))
    print("Author:      " .. (rec.author or "?"))
    if rec.description then print("Description: " .. rec.description) end
    if rec.website     then print("Website:     " .. rec.website) end
    if rec.path        then print("Path:        " .. rec.path) end
    if rec.dependencies then
        print("Dependencies:")
        for _, d in ipairs(rec.dependencies) do print("  - " .. d) end
    end
    local p = _pendingEnable[rec.name]
    if p ~= nil then
        print("Pending:     " .. (p and "ENABLE on restart" or "DISABLE on restart"))
    end
    return true
end, "Show detailed info for a mod. Usage: mariana_mods_info <name>")

Console.Register("mariana_mods_enable", function(parts)
    local name = parts and parts[2]
    if not name then print("usage: mariana_mods_enable <name>"); return true end
    local ok, err = _schedule(name, true)
    print(ok and ("scheduled enable on next launch: " .. name)
             or ("error: " .. err))
    return true
end, "Schedule a mod to enable on next launch. Usage: mariana_mods_enable <name>")

Console.Register("mariana_mods_disable", function(parts)
    local name = parts and parts[2]
    if not name then print("usage: mariana_mods_disable <name>"); return true end
    local ok, err = _schedule(name, false)
    print(ok and ("scheduled disable on next launch: " .. name)
             or ("error: " .. err))
    return true
end, "Schedule a mod to disable on next launch. Usage: mariana_mods_disable <name>")

Console.Register("mariana_mods_open_config", function(parts)
    local name = parts and parts[2]
    if not name then print("usage: mariana_mods_open_config <name>"); return true end
    local rec = _mods[name]
    if not rec then print("no such mod: " .. name); return true end
    local p = (rec.path or ("Mods/" .. name)) .. "/config.json"
    print("config path: " .. p)
    return true
end, "Print a mod's config.json path. Usage: mariana_mods_open_config <name>")

Console.Register("mariana_mods_refresh", function()
    local n = ModManager.Refresh()
    print("refreshed — " .. n .. " mod(s)")
    return true
end, "Re-scan the Mods/ directory.")

Console.Register("mariana_mods_open_app", function()
    pcall(os.execute, ('start "" "' .. OPEN_APP_URL .. '"'))
    print("launched: " .. OPEN_APP_URL)
    return true
end, "Open the Mariana desktop mod manager via URL scheme.")

-- ---- In-game options panel ----------------------------------

function ModManager._flushPendingInjects()
    _loadPending()
    _discover()

    local panel = Options.GetPanel("MarianaModManager", "Mod Manager")

    -- A pseudo-button: the toggle resets itself to false inside its
    -- onChange handler, which gives us a single-shot "click" entry
    -- without extending the Options API surface.
    Options.AddToggle(panel, "_open_app",
        "Open Mariana desktop app",
        false,
        function(v)
            if v then
                pcall(os.execute, ('start "" "' .. OPEN_APP_URL .. '"'))
                Core.SafeCall(function()
                    Options._onValueChanged("MarianaModManager", "_open_app", false)
                end)
            end
        end)

    Options.AddDropdown(panel, "_channel",
        "Curated mod channel",
        "stable",
        {
            { value = "stable",   label = "Stable (recommended)" },
            { value = "beta",     label = "Beta" },
            { value = "disabled", label = "Off — Browse manually" },
        },
        function(_) end)

    for _, name in ipairs(_modOrder) do
        local rec = _mods[name]
        local label = ("%s  v%s  (next launch)"):format(
            rec.name, rec.version or "?")
        local current = _pendingEnable[name]
        if current == nil then current = true end
        Options.AddToggle(panel, "mod_" .. name, label, current,
            function(v) _schedule(name, v) end)
    end

    local pendingCount = 0
    for _ in pairs(_pendingEnable) do pendingCount = pendingCount + 1 end
    Core.Log("ModManager: options panel populated with " .. #_modOrder ..
             " mod(s); " .. pendingCount .. " pending change(s).")
end

return ModManager
