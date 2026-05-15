-- ============================================================
--  ExampleMarianaItem — main.lua
--
--  A fully-commented example mod that demonstrates every major
--  Mariana API feature.  Copy this folder and rename it for your
--  own mod.
--
--  Enable in mods.txt:   ExampleMarianaItem : 1
-- ============================================================

-- Mariana must be loaded before this mod (guaranteed by mods.txt order).
if not Mariana then
    print("[ExampleMarianaItem] ERROR: Mariana API not found! "
       .. "Make sure 'Mariana : 1' appears before this mod in mods.txt.")
    return
end

-- ---- Shorthand aliases -------------------------------------
local Items    = Mariana.Items
local Crafting = Mariana.Crafting
local Language = Mariana.Language
local Sprites  = Mariana.Sprites
local Events   = Mariana.Events
local Console  = Mariana.Console
local Config   = Mariana.Config

-- ---- Mod configuration -------------------------------------
-- Loads from Mods/ExampleMarianaItem/config.json (created on first run).
local cfg = Config.Load("ExampleMarianaItem", {
    debug         = false,
    itemStackSize = 5,
})

local function dbg(msg)
    if cfg.debug then print("[ExampleMarianaItem] " .. msg) end
end

-- ---- Language strings --------------------------------------
Language.SetMany({
    ex_alien_alloy         = "Alien Alloy",
    ex_alien_alloy_Tooltip = "A dense material of alien origin. Useful for crafting advanced tools.",
    ex_deep_crystal        = "Deep Crystal",
    ex_deep_crystal_Tooltip = "A bioluminescent crystal harvested from the abyssal zone.",
})

-- ---- Register sprites (cooked content paths) ---------------
-- Place your texture assets inside:
--   Mods/ExampleMarianaItem/Content/Icons/
-- and cook them into:
--   /Game/Mods/ExampleMarianaItem/Icons/<TextureName>
Sprites.Register("ex_alien_alloy",  "/Game/Mods/ExampleMarianaItem/Icons/AlienAlloy")
Sprites.Register("ex_deep_crystal", "/Game/Mods/ExampleMarianaItem/Icons/DeepCrystal")

-- ---- Register items ----------------------------------------
Items.Define("ex_alien_alloy",
    Language.Get("ex_alien_alloy"),
    Language.Get("ex_alien_alloy_Tooltip"))
    :WithStackSize(cfg.itemStackSize)
    :InCategory("Materials")
    :Register()

Items.Define("ex_deep_crystal",
    Language.Get("ex_deep_crystal"),
    Language.Get("ex_deep_crystal_Tooltip"))
    :WithStackSize(3)
    :InCategory("Materials")
    :Register()

-- ---- Crafting recipes --------------------------------------
-- Alien Alloy: requires 2 Titanium + 1 DeepCrystal
local alloyRecipe = Crafting.Recipe({
    { classId = "titanium",        count = 2 },
    { classId = "ex_deep_crystal", count = 1 },
}, 1)
alloyRecipe = Crafting.WithTime(alloyRecipe, 7.0)
Crafting.SetRecipe("ex_alien_alloy", alloyRecipe)

-- Deep Crystal: base material, no recipe (world-drop only).
-- (Leave uncrafted by not calling SetRecipe.)

-- ---- Craft tree placement ----------------------------------
-- Add both items to the Fabricator under a new "Alien Tech" tab.
Crafting.AddTab("Fabricator", "ex_alien_tech", "Alien Tech")
Crafting.AddCraftNode("Fabricator", "ex_alien_alloy",  "ex_alien_tech")
Crafting.AddCraftNode("Fabricator", "ex_deep_crystal", "ex_alien_tech")

-- ---- Event handlers ----------------------------------------

Events.On("OnGameStart", function(data)
    dbg("OnGameStart fired — flushing item injections.")
    Items._flushPendingInjects()
    Crafting._flushPendingInjects()
    Sprites.LoadAll()
end)

Events.On("OnItemPickup", function(data)
    -- data.Item is the picked-up item actor (UObject)
    -- data.Actor is the player character
    if data and data.Item then
        local name = data.Item:GetFName():ToString()
        if name:find("ex_alien_alloy") or name:find("ex_deep_crystal") then
            dbg("Player picked up a mod item: " .. name)
        end
    end
end)

-- ---- Console commands --------------------------------------

Console.Register("ex_give_alloy", function(parts)
    -- parts[2] = optional count argument
    local count = tonumber(parts and parts[2]) or 1
    print("[ExampleMarianaItem] Giving " .. count .. "x Alien Alloy (TODO: wire to inventory API)")
    return true
end, "Give yourself Alien Alloy. Usage: ex_give_alloy [count]")

Console.Register("ex_list_items", function(_)
    print("[ExampleMarianaItem] Registered items:")
    Items.ForEach(function(id, def)
        print("  • " .. id .. "  (" .. def.displayName .. ")")
    end)
    return true
end, "List all items registered by ExampleMarianaItem")

-- ---- Done --------------------------------------------------
print("[ExampleMarianaItem] loaded — " .. Items.Count() .. " item(s) registered.")
