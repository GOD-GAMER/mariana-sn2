-- ============================================================
--  Mariana API — main.lua
--  Entry point loaded by UE4SS for the Mariana mod.
--
--  This file bootstraps the full Mariana API and exposes it
--  globally so that every other mod can simply do:
--
--      local Items   = Mariana.Items
--      local Events  = Mariana.Events
--      local Biome   = Mariana.Biome
--
--  Load order:  core → language → items → crafting → sprites
--               → prefabs → events → console → config
--               → biome → sound → creature → options → savedata
-- ============================================================

local ScriptDir = (function()
    -- Resolve the directory this script lives in.
    -- UE4SS sets the working directory to Win64; scripts live under
    -- Mods/<ModName>/Scripts/
    return "Mods/Mariana/Scripts/"
end)()

-- Helper: load a module relative to this mod's Scripts folder.
local function require_local(path)
    local full = ScriptDir .. path .. ".lua"
    local chunk, err = loadfile(full)
    if not chunk then
        print("[Mariana] ERROR loading module '" .. path .. "': " .. tostring(err))
        return nil
    end
    return chunk()
end

-- ---- Bootstrap all subsystems ----
local Core     = require_local("api/core")
local Language = require_local("api/language")
local Items    = require_local("api/items")
local Crafting = require_local("api/crafting")
local Sprites  = require_local("api/sprites")
local Prefabs  = require_local("api/prefabs")
local Events   = require_local("api/events")
local Console  = require_local("api/console")
local Config   = require_local("api/config")
-- Phase 4
local Biome    = require_local("api/biome")
local Sound    = require_local("api/sound")
local Creature = require_local("api/creature")
local Options  = require_local("api/options")
local SaveData = require_local("api/savedata")
-- Phase 5 — mod manager
local ModManager = require_local("api/modmanager")

-- ---- Expose the global Mariana table ----
---@class MarianaAPI
Mariana = {
    Version  = "1.1.0",
    GameName = "Subnautica2",

    -- Core subsystems
    Core     = Core,
    Language = Language,
    Items    = Items,
    Crafting = Crafting,
    Sprites  = Sprites,
    Prefabs  = Prefabs,
    Events   = Events,
    Console  = Console,
    Config   = Config,
    -- Extended API (Phase 4)
    Biome    = Biome,
    Sound    = Sound,
    Creature = Creature,
    Options  = Options,
    SaveData = SaveData,
    ModManager = ModManager,
}

Core.Log("[Mariana] v" .. Mariana.Version .. " initialised for " .. Mariana.GameName)

-- ---- Wire UE4SS lifecycle hooks into the event bus ----

-- Fired once UE objects are ready.  Flush all deferred injections here.
RegisterInitGameStatePostHook(function(GameMode)
    Events._raise("OnGameStart", { GameMode = GameMode })

    -- Flush all subsystem deferred injections now that UObjects are live.
    Items._flushPendingInjects()
    Crafting._flushPendingInjects()
    Biome._flushPendingInjects()
    Sound._flushPendingInjects()
    Creature._flushPendingInjects()
    Options._flushPendingInjects()
    ModManager._flushPendingInjects()
end)

-- Fired before/after every map load.
RegisterLoadMapPreHook(function(Engine, WorldContext, URL)
    Events._raise("OnMapPreLoad", { URL = URL })
end)

RegisterLoadMapPostHook(function(Engine, WorldContext, URL)
    Events._raise("OnMapLoaded", { URL = URL })
end)

-- Fired when any Actor's BeginPlay runs; used to catch player spawn.
RegisterBeginPlayPostHook(function(ActorParam)
    Core.SafeCall(function()
        -- Newer UE4SS wraps hook args in RemoteUnrealParam; older builds pass the UObject directly.
        local Actor = (type(ActorParam) == "userdata" and ActorParam.get) and ActorParam:get() or ActorParam
        if not Actor or not Actor.GetClass then return end
        local cls = Actor:GetClass():GetFName():ToString()
        if cls:find("PlayerCharacter") or cls:find("SurvivalCharacter")
           or cls:find("SN2Player") or cls:find("SN2Survival") then
            Events._raise("OnPlayerSpawn", { Actor = Actor })
        end
    end)
end)

-- Wire console command dispatch into our Console subsystem.
RegisterProcessConsoleExecPreHook(function(Context, Cmd, Parts)
    local cmd = Parts and Parts[1] and tostring(Parts[1]) or ""
    if Console._dispatch(cmd:lower(), Parts) then
        return true   -- consumed; skip original handler
    end
end)

-- ---- Wire save / load hooks via Lua UFunction hooks ----
-- UFunction paths are guesses; SafeCall prevents crashes if they don't exist.
-- Replace with confirmed paths after running GenerateUHTCompatibleHeaders().

local _savePaths = {
    "/Script/Subnautica2.SN2SaveManager.SaveGame",
    "/Script/Engine.GameplayStatics.SaveGameToSlot",
}
local _loadPaths = {
    "/Script/Subnautica2.SN2SaveManager.LoadGame",
    "/Script/Engine.GameplayStatics.LoadGameFromSlot",
}

for _, path in ipairs(_savePaths) do
    Core.SafeCall(function()
        Events.HookUFunction(path,
            nil,
            function()
                local slot = SaveData._getCurrentSlot()
                SaveData._onSaveGame(slot)
            end)
    end)
end

for _, path in ipairs(_loadPaths) do
    Core.SafeCall(function()
        Events.HookUFunction(path,
            nil,
            function()
                local slot = SaveData._getCurrentSlot()
                SaveData._onLoadGame(slot)
            end)
    end)
end

Core.Log("[Mariana] Lifecycle hooks registered.")

-- ---- One-shot SDK dump (developer tool) --------------------
-- Enable by running in the UE4SS console:
--   mariana_dump_enable
-- Or by setting dumpOnStartup = true in mariana_devtools.json and relaunching.
-- The flag auto-clears after one successful dump.

Console.Register("mariana_dump_enable", function()
    local cfg = Config.Load("mariana_devtools") or {}
    cfg.dumpOnStartup = true
    Config.Save("mariana_devtools", cfg)
    Core.Log("[Mariana] SDK dump scheduled for next game-start hook.")
end)

local _devCfg = Config.Load("mariana_devtools") or {}
if _devCfg.dumpOnStartup then
    -- Register a second InitGameState hook just for the dump so it runs
    -- after all subsystem flushes are complete.
    RegisterInitGameStatePostHook(function()
        Core.RunOnGameThread(function()
            Core.Log("[Mariana] GenerateUHTCompatibleHeaders() starting — may take ~30 s.")
            local ok, err = pcall(GenerateUHTCompatibleHeaders)
            if ok then
                Core.Log("[Mariana] Header dump complete → UE4SS_Output/CXXHeaderDump/")
            else
                Core.Error("[Mariana] Header dump failed: " .. tostring(err))
            end
        end)
        _devCfg.dumpOnStartup = false
        Config.Save("mariana_devtools", _devCfg)
    end)
end
