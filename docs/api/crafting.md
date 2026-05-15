# `Mariana.Crafting`

Recipe and craft-tree registry. Mirrors Nautilus's
[`CraftDataHandler`](https://github.com/SubnauticaModding/Nautilus/blob/master/Nautilus/Handlers/CraftDataHandler.cs)
+ [`CraftTreeHandler`](https://github.com/SubnauticaModding/Nautilus/blob/master/Nautilus/Handlers/CraftTreeHandler.cs)
on Subnautica 2.

**Source:** [`api/crafting.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/crafting.lua)

---

## RecipeData

A plain Lua table:

```lua
{
  ingredients = { { classId="titanium", count=2 }, ... },
  linkedItems = { "classId_variant", ... },   -- optional
  craftAmount = 1,                            -- default 1
  craftTime   = 5.0,                          -- seconds, default 5.0
  station     = "Fabricator",                 -- default "Fabricator"
}
```

### `Crafting.Recipe(ingredients, [craftAmount])`

```lua
---@param  ingredients table[]  { { classId, count }, ... }
---@param  craftAmount integer|nil  default 1
---@return table  RecipeData
function Crafting.Recipe(ingredients, craftAmount) end
```

### `Crafting.AtStation(recipe, station)`

Returns the recipe with `station` set; allows chaining.

### `Crafting.WithTime(recipe, seconds)`

Returns the recipe with `craftTime` set.

---

## Recipe registry

### `Crafting.SetRecipe(classId, recipe)`

Register or replace the recipe for `classId`.

### `Crafting.RemoveRecipe(classId)`

### `Crafting.GetRecipe(classId)` → `RecipeData | nil`

### `Crafting.ForEach(fn)`

```lua
fn(classId, recipe)  -- called for each registered recipe
```

---

## Craft tree

SN2's fabricator UI is a tree of `Tab` and `Craft` nodes. The Mariana
craft-tree API maps onto Nautilus 1:1 so existing modders feel at home.

### `Crafting.AddTab(station, tabId, label, [parentId])`

```lua
---@param  station   string  e.g. "Fabricator"
---@param  tabId     string  unique tab id
---@param  label     string  display label
---@param  parentId  string|nil  parent tab id (nil = root)
```

### `Crafting.AddCraftNode(station, classId, [tabId])`

```lua
---@param  station  string
---@param  classId  string   item classId
---@param  tabId    string|nil  parent tab (nil = root)
```

### `Crafting.RemoveNode(station, nodeId)`

### `Crafting.GetTreeNodes()` → array of nodes

---

## Internal (for contributors)

| Function | Purpose |
| --- | --- |
| `Crafting._tryInjectRecipe(classId, recipe)` | Try to inject one recipe into the live DB; returns true if successful |
| `Crafting._flushPendingInjects()` | Called on `OnGameStart` — flush every pending recipe and tree node |
| `Crafting._flushTreeNodes(DB)` | Walk `_treeNodes`, registering tabs then craft entries against `DB` |

Candidate DB classes:

```lua
local _dbCandidates = {
    "SN2Fabricator",
    "SN2CraftingStatics",
    "SN2VehicleCrafter",
    "SN2RecipeViewModel",
    "SN2RecipesListViewModel",
    "SN2CraftingMenu",
}
```

Method probing: when a DB candidate is found, the module probes for
`AddModRecipe`, `SetRecipe`, then `RegisterRecipe` in order.

---

## Examples

### Define a new recipe and surface it under a custom tab

```lua
local Crafting = Mariana.Crafting

-- 1. Recipe
Crafting.SetRecipe("glow_ore", Crafting.Recipe({
    { classId = "titanium", count = 1 },
    { classId = "quartz",   count = 1 },
}, 1))

-- 2. Custom tab
Crafting.AddTab("Fabricator", "GlowMaterials", "Glow Materials")

-- 3. Surface the item under it
Crafting.AddCraftNode("Fabricator", "glow_ore", "GlowMaterials")
```

### Adjust craft time on the fly

```lua
local r = Crafting.GetRecipe("glow_ore")
Crafting.WithTime(r, 0.5)   -- half a second to craft
```
