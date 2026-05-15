-- ============================================================
--  Mariana API — api/crafting.lua
--  Recipe and crafting-tree registry.
--
--  Mirrors Nautilus's CraftDataHandler + CraftTreeHandler for SN2.
--  Recipes are stored here and injected into the game's crafting
--  system once the relevant UObject classes are available.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Crafting = {}

-- ---- Internal stores ---------------------------------------

-- _recipes[classId] = RecipeData
local _recipes = {}

-- _treeNodes = list of CraftNode tables
local _treeNodes = {}

-- ---- RecipeData helpers ------------------------------------
-- A RecipeData is a plain table:
-- {
--   ingredients = { { classId="titanium", count=2 }, ... }
--   linkedItems = { "classId_variant", ... }     (optional)
--   craftAmount = 1
--   craftTime   = 5.0    (seconds, default 5)
--   station     = "Fabricator"  (default "Fabricator")
-- }

--- Create a new RecipeData table.
---@param ingredients table  Array of { classId, count } pairs
---@param craftAmount integer  Default 1
---@return table
function Crafting.Recipe(ingredients, craftAmount)
    return {
        ingredients = ingredients or {},
        linkedItems = {},
        craftAmount = craftAmount or 1,
        craftTime   = 5.0,
        station     = "Fabricator",
    }
end

--- Fluent: set the crafting station name on a recipe.
function Crafting.AtStation(recipe, station)
    recipe.station = station
    return recipe
end

--- Fluent: set the craft time in seconds.
function Crafting.WithTime(recipe, seconds)
    recipe.craftTime = seconds
    return recipe
end

-- ---- Recipe registry API -----------------------------------

--- Register or replace the recipe for a classId.
---@param classId string
---@param recipe  table  RecipeData
function Crafting.SetRecipe(classId, recipe)
    assert(classId and classId ~= "", "Crafting.SetRecipe: classId required")
    _recipes[classId] = recipe
    Core.Log("Recipe set for: " .. classId)
    Crafting._tryInjectRecipe(classId, recipe)
end

--- Remove a recipe.
function Crafting.RemoveRecipe(classId)
    _recipes[classId] = nil
end

--- Get a recipe by classId.
---@return table|nil
function Crafting.GetRecipe(classId)
    return _recipes[classId]
end

--- Iterate all recipes.
function Crafting.ForEach(fn)
    for id, r in pairs(_recipes) do
        Core.SafeCall(fn, id, r)
    end
end

-- ---- Craft-tree API ----------------------------------------
--
--  SN2's fabricator / craft menu is expected to be a UMG/Blueprint
--  widget driven by a data asset tree.  The tree node API mirrors
--  Nautilus.CraftTreeHandler for conceptual compatibility.
--
--  Node types:
--    "Tab"   — a folder/tab in the fabricator
--    "Craft" — a craftable item leaf node

--- Add a tab to a fabricator tree.
---@param station  string  e.g. "Fabricator"
---@param tabId    string  Unique tab identifier
---@param label    string  Display label
---@param parentId string|nil  Parent tab id (nil = root)
function Crafting.AddTab(station, tabId, label, parentId)
    _treeNodes[#_treeNodes + 1] = {
        type     = "Tab",
        station  = station,
        id       = tabId,
        label    = label,
        parentId = parentId,
    }
    Core.Log("CraftTree tab added: " .. tabId .. " in " .. station)
end

--- Add a craftable item to a fabricator tree.
---@param station  string
---@param classId  string  Item classId
---@param tabId    string|nil  Parent tab id (nil = root)
function Crafting.AddCraftNode(station, classId, tabId)
    _treeNodes[#_treeNodes + 1] = {
        type     = "Craft",
        station  = station,
        id       = classId,
        parentId = tabId,
    }
end

--- Remove a node (tab or item) from a tree.
function Crafting.RemoveNode(station, nodeId)
    for i = #_treeNodes, 1, -1 do
        local n = _treeNodes[i]
        if n.station == station and n.id == nodeId then
            table.remove(_treeNodes, i)
        end
    end
end

--- Return all pending tree nodes (used by the injector).
function Crafting.GetTreeNodes()
    return _treeNodes
end

-- ---- UE5 injection -----------------------------------------
-- Candidate class names are tried in order; the first live instance wins.
-- Replace the leading entry once GenerateUHTCompatibleHeaders() confirms the
-- real class name.

local _pendingRecipes = {}  -- classId → recipe, deferred until game DB is ready

function Crafting._tryInjectRecipe(classId, recipe)
    _pendingRecipes[classId] = recipe
end

local _dbCandidates = {
    "SN2Fabricator",
    "SN2CraftingStatics",
    "SN2VehicleCrafter",
    "SN2RecipeViewModel",
    "SN2RecipesListViewModel",
    "SN2CraftingMenu",
}

function Crafting._flushPendingInjects()
    local anyPending = next(_pendingRecipes) or #_treeNodes > 0
    if not anyPending then return end

    local DB = nil
    for _, name in ipairs(_dbCandidates) do
        DB = Core.FindFirst(name)
        if DB then
            Core.Log("Crafting: using recipe database '" .. name .. "'")
            break
        end
    end

    if not DB then
        Core.Warn("Crafting: recipe database not found — injections deferred.")
        return
    end

    for classId, recipe in pairs(_pendingRecipes) do
        local ok, err = pcall(function()
            if     DB.AddModRecipe   then DB:AddModRecipe(classId, recipe)
            elseif DB.SetRecipe      then DB:SetRecipe(classId, recipe)
            elseif DB.RegisterRecipe then DB:RegisterRecipe(classId, recipe)
            end
            Core.Log("Crafting: injected recipe for '" .. classId .. "'")
        end)
        if not ok then
            Core.Error("Crafting: recipe injection failed for '" .. classId .. "': " .. tostring(err))
        end
    end
    _pendingRecipes = {}

    Crafting._flushTreeNodes(DB)
end

function Crafting._flushTreeNodes(DB)
    if #_treeNodes == 0 then return end
    for _, node in ipairs(_treeNodes) do
        local ok, err = pcall(function()
            if node.type == "Tab" then
                if     DB.AddCraftTab  then DB:AddCraftTab(node.station, node.id, node.label, node.parentId)
                elseif DB.RegisterTab  then DB:RegisterTab(node.station, node.id, node.label, node.parentId)
                end
            elseif node.type == "Craft" then
                if     DB.AddCraftNode then DB:AddCraftNode(node.station, node.id, node.parentId)
                elseif DB.AddItem      then DB:AddItem(node.station, node.id, node.parentId)
                end
            end
        end)
        if not ok then
            Core.Error("Crafting: tree-node injection failed (" .. node.id .. "): " .. tostring(err))
        end
    end
    _treeNodes = {}
end

return Crafting
