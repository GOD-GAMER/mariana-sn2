-- =====================================================================
--  StackAll — sample mod for Subnautica 2
--
--  Inspired by "Increased Item Stacks" for Subnautica 1
--  (https://www.nexusmods.com/subnautica/mods/3338): bumps the slot
--  capacity of every container so it behaves as if every item stacked
--  higher. Each container's original MaxItems is remembered so the mod
--  can be turned off live and revert every container to vanilla.
--
--  Config: Mods/StackAll/config.json (auto-created on first run)
--      { "maxItems": 99, "enabled": true }
--
--  Logs: Mods/StackAll/StackAll.log (open with any text editor)
--
--  Console commands (UE4SS GUI console — the floating UE4SS window):
--    stackall_on            enable + boost everything now
--    stackall_off           disable + revert every container
--    stackall_toggle        flip enabled state
--    stackall_set <number>  change limit and re-apply
--    stackall_refresh       re-scan (does nothing while disabled)
--    stackall_status        print stats to console + log
-- =====================================================================

local MOD_DIR   = "Mods/StackAll/"
local CONFIG_FN = MOD_DIR .. "config.json"
local LOG_FN    = MOD_DIR .. "StackAll.log"

-------------------------------------------------------------------------
-- Tiny JSON read/write
-------------------------------------------------------------------------
local function json_encode(t)
    local out, first = {"{"}, true
    for k, v in pairs(t) do
        if not first then out[#out + 1] = "," end
        out[#out + 1] = ('"%s":'):format(tostring(k))
        if     type(v) == "number"  then out[#out + 1] = tostring(v)
        elseif type(v) == "boolean" then out[#out + 1] = tostring(v)
        else                              out[#out + 1] = ('"%s"'):format(tostring(v)) end
        first = false
    end
    out[#out + 1] = "}"
    return table.concat(out)
end

local function json_decode(s)
    if not s then return {} end
    local t = {}
    for k, v in s:gmatch('"([%w_]+)"%s*:%s*(true)') do t[k] = true end
    for k, v in s:gmatch('"([%w_]+)"%s*:%s*(false)') do t[k] = false end
    for k, v in s:gmatch('"([%w_]+)"%s*:%s*([%-%d%.]+)') do t[k] = tonumber(v) end
    for k, v in s:gmatch('"([%w_]+)"%s*:%s*"([^"]+)"') do t[k] = v end
    return t
end

local function read_file(path)
    local f = io.open(path, "r"); if not f then return nil end
    local s = f:read("*a"); f:close(); return s
end

local function write_file(path, content)
    local f = io.open(path, "w"); if not f then return false end
    f:write(content); f:close(); return true
end

-------------------------------------------------------------------------
-- Config
-------------------------------------------------------------------------
local DEFAULT_CFG = { maxItems = 99, enabled = true }
local cfg = json_decode(read_file(CONFIG_FN) or "")
if cfg.maxItems == nil or cfg.maxItems < 1 then cfg.maxItems = DEFAULT_CFG.maxItems end
if cfg.enabled  == nil                       then cfg.enabled  = DEFAULT_CFG.enabled  end
write_file(CONFIG_FN, json_encode(cfg))

local STACK_LIMIT = math.floor(cfg.maxItems)
local enabled     = cfg.enabled

local function save_cfg()
    cfg.maxItems = STACK_LIMIT
    cfg.enabled  = enabled
    write_file(CONFIG_FN, json_encode(cfg))
end

-------------------------------------------------------------------------
-- Logging
-------------------------------------------------------------------------
local _logFile
local function flog(msg)
    if not _logFile then _logFile = io.open(LOG_FN, "a") end
    if _logFile then
        _logFile:write(("[%s] %s\n"):format(os.date("%H:%M:%S"), tostring(msg)))
        _logFile:flush()
    end
end

local function clog(msg) print("[StackAll] " .. tostring(msg)) end

write_file(LOG_FN, ("=== StackAll loaded at %s — limit=%d enabled=%s ===\n")
    :format(os.date("%Y-%m-%d %H:%M:%S"), STACK_LIMIT, tostring(enabled)))

-------------------------------------------------------------------------
-- Per-container state: we remember each inventory's original MaxItems
-- so we can revert it when the mod is turned off.
-------------------------------------------------------------------------
-- Two layers to patch:
--   * UUWEInventoryComponent.MaxItems       — the data-layer slot cap
--   * USN2InventoryViewModel.InventorySize  — what the locker UI reads
-- We snapshot originals per (key, fieldName) so revert restores both layers.
local _originals = {}             -- "key|field" -> original value
local _stats     = { boosted = 0, reverted = 0, scans = 0, errors = 0 }
local _firstScanDone = false

local TARGETS = {
    { class = "UWEInventoryComponent",  field = "MaxItems"      },
    { class = "UUWEInventoryComponent", field = "MaxItems"      },
    { class = "SN2InventoryViewModel",  field = "InventorySize" },
    { class = "USN2InventoryViewModel", field = "InventorySize" },
}

local function safe_full_name(inv)
    local ok, key = pcall(function() return inv:GetFullName() end)
    if ok then return key end
    return nil
end

local function tryBoost(obj, field)
    if not obj then return false end
    local ok_valid, valid = pcall(function() return obj:IsValid() end)
    if not ok_valid or not valid then return false end

    local key = safe_full_name(obj)
    if not key then return false end
    local stateKey = key .. "|" .. field

    if _originals[stateKey] == nil then
        local ok_read, current = pcall(function() return obj[field] end)
        if ok_read and type(current) == "number" then
            _originals[stateKey] = current
        else
            _originals[stateKey] = -1
        end
    end

    local ok_read, cur = pcall(function() return obj[field] end)
    if ok_read and cur == STACK_LIMIT then return false end

    local ok, err = pcall(function() obj[field] = STACK_LIMIT end)
    if not ok then
        _stats.errors = _stats.errors + 1
        flog("ERR boost " .. stateKey .. ": " .. tostring(err))
        return false
    end
    _stats.boosted = _stats.boosted + 1
    flog("boost " .. stateKey .. "  (orig=" .. tostring(_originals[stateKey]) .. ")")
    return true
end

local function tryRevert(obj, key, field)
    local stateKey = key .. "|" .. field
    local orig = _originals[stateKey]
    if not obj or not orig or orig < 0 then return false end
    local ok_valid, valid = pcall(function() return obj:IsValid() end)
    if not ok_valid or not valid then return false end
    local ok, err = pcall(function() obj[field] = orig end)
    if not ok then
        flog("ERR revert " .. stateKey .. ": " .. tostring(err))
        return false
    end
    _stats.reverted = _stats.reverted + 1
    flog("revert " .. stateKey .. " -> " .. tostring(orig))
    return true
end

-- Forward decl
local scan

scan = function()
    if not enabled then
        flog("scan skipped (mod disabled)")
        return
    end
    _stats.scans = _stats.scans + 1
    local newly = 0
    for _, t in ipairs(TARGETS) do
        local ok, list = pcall(FindAllOf, t.class)
        if ok and list then
            for _, obj in ipairs(list) do
                if tryBoost(obj, t.field) then newly = newly + 1 end
            end
        end
    end
    flog(("scan #%d  newly=%d  total=%d"):format(_stats.scans, newly, _stats.boosted))
    clog(("scan #%d — boosted %d new (total %d)"):format(_stats.scans, newly, _stats.boosted))
    _firstScanDone = true
end

local function revertAll()
    local n = 0
    for _, t in ipairs(TARGETS) do
        local ok, list = pcall(FindAllOf, t.class)
        if ok and list then
            for _, obj in ipairs(list) do
                local key = safe_full_name(obj)
                if key and _originals[key .. "|" .. t.field] then
                    if tryRevert(obj, key, t.field) then n = n + 1 end
                end
            end
        end
    end
    flog(("revertAll done — reverted %d (cumulative %d)"):format(n, _stats.reverted))
    clog(("disabled — reverted %d fields"):format(n))
end

-------------------------------------------------------------------------
-- UFunction overrides — gate capacity checks regardless of field values.
-- When the mod is enabled we force every "is this full?" / "can this fit?"
-- function to claim there's space; this is what actually lets the new
-- slots accept drops.
-------------------------------------------------------------------------
local function force_false_when_enabled(path)
    pcall(function()
        RegisterHook(path,
            function() end,                      -- pre: no-op
            function(_, ret)
                if enabled and ret then
                    pcall(function() ret:set(false) end)
                end
            end)
        flog("hooked (false): " .. path)
    end)
end

local function force_true_when_enabled(path)
    pcall(function()
        RegisterHook(path,
            function() end,
            function(_, ret)
                if enabled and ret then
                    pcall(function() ret:set(true) end)
                end
            end)
        flog("hooked (true): " .. path)
    end)
end

-- Capacity gates → always say "there's room".
force_false_when_enabled("/Script/UWEInventory.UWEInventoryComponent:IsFull")
force_true_when_enabled ("/Script/UWEInventory.UWEInventoryComponent:HasSpaceForItems")
force_true_when_enabled ("/Script/UWEInventory.UWEInventoryComponent:CanPickupItemTypeWithQuantity")
force_false_when_enabled("/Script/UWEInventory.UWEInventorySubsystem:IsInventoryFull")
force_true_when_enabled ("/Script/UWEInventory.UWEInventorySubsystem:CanAddItemToInventory")

-------------------------------------------------------------------------
-- Lifecycle hooks (slot-count layer)
-------------------------------------------------------------------------
RegisterInitGameStatePostHook(function()
    flog("InitGameState fired")
    pcall(scan)
end)

RegisterLoadMapPostHook(function()
    flog("LoadMap fired")
    pcall(scan)
end)

RegisterBeginPlayPostHook(function()
    if not enabled then return end
    if _firstScanDone then return end
    pcall(scan)
end)

-------------------------------------------------------------------------
-- Console commands
-------------------------------------------------------------------------
local function cmd_on()
    if enabled then clog("already enabled"); return end
    enabled = true; save_cfg()
    clog("enabled — scanning...")
    _firstScanDone = false
    pcall(scan)
end

local function cmd_off()
    if not enabled then clog("already disabled"); return end
    enabled = false; save_cfg()
    revertAll()
end

local function cmd_toggle()
    if enabled then cmd_off() else cmd_on() end
end

local function cmd_set(args)
    local n = tonumber(args)
    if not n or n < 1 then clog("usage: stackall_set <positive number>"); return end
    STACK_LIMIT = math.floor(n); save_cfg()
    clog("limit -> " .. STACK_LIMIT)
    if enabled then pcall(scan) end
end

local function cmd_status()
    local msg = ("enabled=%s limit=%d boosted=%d reverted=%d scans=%d errors=%d")
        :format(tostring(enabled), STACK_LIMIT,
                _stats.boosted, _stats.reverted, _stats.scans, _stats.errors)
    clog(msg); flog(msg)
end

RegisterConsoleCommandHandler("stackall_on",      function()     cmd_on();      return true end)
RegisterConsoleCommandHandler("stackall_off",     function()     cmd_off();     return true end)
RegisterConsoleCommandHandler("stackall_toggle",  function()     cmd_toggle();  return true end)
RegisterConsoleCommandHandler("stackall_set",     function(_, a) cmd_set(a);    return true end)
RegisterConsoleCommandHandler("stackall_refresh", function()
    _firstScanDone = false
    if enabled then pcall(scan) else clog("disabled — use stackall_on first") end
    return true
end)
RegisterConsoleCommandHandler("stackall_status",  function()     cmd_status();  return true end)

-------------------------------------------------------------------------
-- Hotkeys (work regardless of whether the in-game console binds at all).
--   F6  toggle on/off
--   F7  print status
--   F8  refresh / re-scan
-------------------------------------------------------------------------
pcall(function()
    RegisterKeyBind(Key.F6, function() cmd_toggle() end)
    RegisterKeyBind(Key.F7, function() cmd_status() end)
    RegisterKeyBind(Key.F8, function()
        _firstScanDone = false
        if enabled then pcall(scan) else clog("disabled — press F6 first") end
    end)
    flog("hotkeys registered: F6=toggle, F7=status, F8=refresh")
end)

clog(("loaded — enabled=%s limit=%d   F6=toggle  F7=status  F8=refresh")
    :format(tostring(enabled), STACK_LIMIT))
