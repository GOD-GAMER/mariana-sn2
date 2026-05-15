-- ============================================================
--  Mariana API — api/items.lua
--  Custom item / TechType registry.
--
--  In Subnautica 2 (UE5) items are UObjects with a DataAsset
--  that defines their properties.  Until the full SDK is dumped
--  this module provides:
--    • A runtime registry that other subsystems can query.
--    • Hooks that trigger whenever the item system is initialised.
--    • A builder pattern (Items.Define) matching Nautilus ergonomics.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Items = {}

-- Internal registry.  Key = classId (string), value = ItemDef table.
local _registry = {}

-- ---- ItemDef structure -------------------------------------
--  {
--    classId     : string   (unique lowercase key)
--    displayName : string
--    description : string
--    stackSize   : integer  (default 1)
--    isPickupable: bool     (default true)
--    category    : string   (e.g. "Materials", "Equipment")
--    recipe      : table    (RecipeData – see Crafting module)
--    onPickup    : function (optional callback)
--    onCraft     : function (optional callback)
--    _registered : bool     (set after Register() succeeds)
--  }

-- ---- ItemDef class -----------------------------------------

local ItemDef = Core.Class()

function ItemDef:init(classId, displayName, description)
    self.classId      = Core.SanitiseClassId(classId)
    self.displayName  = displayName or Core.ToDisplayName(classId)
    self.description  = description or ""
    self.stackSize    = 1
    self.isPickupable = true
    self.category     = "Miscellaneous"
    self.recipe       = nil
    self.onPickup     = nil
    self.onCraft      = nil
    self._registered  = false
end

--- Fluent helpers (return self for chaining).
function ItemDef:WithStackSize(n)   self.stackSize   = n;     return self end
function ItemDef:NotPickupable()    self.isPickupable = false; return self end
function ItemDef:InCategory(cat)    self.category    = cat;   return self end
function ItemDef:WithRecipe(r)      self.recipe      = r;     return self end
function ItemDef:OnPickup(fn)       self.onPickup    = fn;    return self end
function ItemDef:OnCraft(fn)        self.onCraft     = fn;    return self end

--- Finalise registration.
function ItemDef:Register()
    if self._registered then
        Core.Warn("Item '" .. self.classId .. "' is already registered.")
        return self
    end
    Items._doRegister(self)
    return self
end

-- ---- Public API --------------------------------------------

--- Define a new item and return an ItemDef builder.
---@param classId     string  Unique identifier (will be sanitised)
---@param displayName string  UI display name
---@param description string  Tooltip text
---@return ItemDef
function Items.Define(classId, displayName, description)
    local def = ItemDef.new(classId, displayName, description)
    return def
end

--- Directly register a fully-specified table.
---@param def table  Must contain at least 'classId'
function Items.Register(def)
    assert(def and def.classId, "Items.Register: 'classId' is required")
    def.classId = Core.SanitiseClassId(def.classId)
    Items._doRegister(def)
end

--- Check if a classId is registered.
function Items.IsRegistered(classId)
    return _registry[classId] ~= nil
end

--- Get a registered ItemDef by classId.
---@return table|nil
function Items.Get(classId)
    return _registry[classId]
end

--- Iterate all registered items.
---@param fn function  Called with (classId, def) for each item
function Items.ForEach(fn)
    for id, def in pairs(_registry) do
        Core.SafeCall(fn, id, def)
    end
end

--- Return the count of registered items.
function Items.Count()
    local n = 0
    for _ in pairs(_registry) do n = n + 1 end
    return n
end

-- ---- Internal registration ---------------------------------

function Items._doRegister(def)
    local id = def.classId
    if _registry[id] then
        Core.Warn("Items._doRegister: overwriting existing entry '" .. id .. "'")
    end

    -- Register language strings.
    if Mariana and Mariana.Language then
        Mariana.Language.RegisterItem(id, def.displayName, def.description)
    end

    -- Register sprite if provided.
    if def.spritePath and Mariana and Mariana.Sprites then
        Mariana.Sprites.Register(id, def.spritePath)
    end

    -- Queue recipe with the Crafting subsystem.
    if def.recipe and Mariana and Mariana.Crafting then
        Mariana.Crafting.SetRecipe(id, def.recipe)
    end

    _registry[id] = def
    def._registered = true

    -- Hook: attempt to inject the item into the SN2 item DB.
    -- This requires the SN2 DataAsset registry to be accessible via UE4SS.
    -- Until we have a full SDK dump we queue for deferred injection.
    Items._tryInjectUE(def)

    Core.Log("Item registered: " .. id .. " (" .. def.displayName .. ")")

    -- Raise event.
    if Mariana and Mariana.Events then
        Mariana.Events._raise("OnItemRegistered", { def = def })
    end
end

-- ---- UE5 injection -----------------------------------------
-- Candidate class names tried in order; update the leading entry once
-- GenerateUHTCompatibleHeaders() confirms the real SN2 item registry class.

local _pendingInject = {}

local _dbCandidates = {
    "SN2InventoryActor",
    "SN2InventoryViewModel",
    "SN2InventoryScreenViewModel",
    "SN2BaseItem",
    "SN2PickupItem",
}

function Items._tryInjectUE(def)
    _pendingInject[#_pendingInject + 1] = def
end

--- Called after OnGameStart — UObjects are live, safe to call DB methods.
function Items._flushPendingInjects()
    if #_pendingInject == 0 then return end

    local DB = nil
    for _, name in ipairs(_dbCandidates) do
        DB = Core.FindFirst(name)
        if DB then
            Core.Log("Items: using item database '" .. name .. "'")
            break
        end
    end

    if not DB then
        Core.Warn("Items: game item database not found — injections deferred.")
        return
    end

    for _, def in ipairs(_pendingInject) do
        local ok, err = pcall(function()
            if     DB.RegisterCustomItem then DB:RegisterCustomItem(def.classId, def.displayName, def.description)
            elseif DB.AddItem           then DB:AddItem(def.classId, def.displayName, def.description)
            elseif DB.RegisterItem      then DB:RegisterItem(def.classId, def.displayName, def.description)
            end
            Core.Log("Items: injected '" .. def.classId .. "' into game DB.")
        end)
        if not ok then
            Core.Error("Items: injection failed for '" .. def.classId .. "': " .. tostring(err))
        end
    end
    _pendingInject = {}
end

return Items
