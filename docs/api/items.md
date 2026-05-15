# `Mariana.Items`

Custom item / TechType registry with a builder pattern modelled on
Nautilus's [`PrefabHandler`](https://github.com/SubnauticaModding/Nautilus/blob/master/Nautilus/Handlers/PrefabHandler.cs).

**Source:** [`api/items.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/items.lua)

---

## The builder pattern

```lua
local item = Mariana.Items
    .Define("exotic_mineral", "Exotic Mineral", "Glows faintly in the dark.")
    :WithStackSize(99)
    :InCategory("Materials")
    :OnPickup(function(actor) print("picked up!") end)
    :Register()
```

`Define` returns an `ItemDef` builder. Chain fluent helpers, then call
`:Register()` to enqueue it for game injection.

---

## `ItemDef`

| Field | Type | Default |
| --- | --- | --- |
| `classId` | string | (required) |
| `displayName` | string | (required) |
| `description` | string | (required) |
| `stackSize` | int | `1` |
| `isPickupable` | bool | `true` |
| `category` | string | `"Materials"` |
| `recipe` | table | `nil` |
| `onPickup` | function | `nil` |
| `onCraft` | function | `nil` |
| `_registered` | bool | `false` |

### Fluent helpers

| Method | Description |
| --- | --- |
| `:WithStackSize(n)` | Set max stack |
| `:NotPickupable()` | Make the item world-only |
| `:InCategory(name)` | Group under a UI category |
| `:WithRecipe(recipe)` | Attach a `Crafting.Recipe(...)` table |
| `:OnPickup(fn)` | Callback called with the picking-up actor |
| `:OnCraft(fn)` | Callback called when the item is crafted |
| `:Register()` | Finalise — enqueues this def for UE5 injection |

---

## Module functions

### `Items.Define(classId, displayName, description)`

```lua
---@param  classId     string
---@param  displayName string
---@param  description string
---@return ItemDef
```

Returns a new `ItemDef` builder. `classId` is sanitised (lowercase,
alphanumeric + underscore).

### `Items.Register(def)`

```lua
---@param def table  Must contain at least 'classId'
```

Skip the builder and register a fully-specified table directly.

### `Items.IsRegistered(classId)` → `boolean`

### `Items.Get(classId)` → `ItemDef | nil`

### `Items.ForEach(fn)`

```lua
---@param fn function  Called with (classId, def) for each item
```

### `Items.Count()` → `integer`

---

## Internal (for contributors)

| Function | Purpose |
| --- | --- |
| `Items._doRegister(def)` | Finalise registration, raise `OnItemRegistered`, hand off to `_tryInjectUE` |
| `Items._tryInjectUE(def)` | Best-effort injection into a live SN2 inventory/registry class |
| `Items._flushPendingInjects()` | Called on `OnGameStart` — flushes everything queued before UObjects existed |

### Multi-candidate class lookup

`_flushPendingInjects()` probes these class names in order; the first one
that returns a live instance wins. The leading entry is what Phase-2 of
the SDK dump confirmed to exist in Subnautica 2 build CL-113109:

```lua
local _dbCandidates = {
    "SN2InventoryActor",
    "SN2InventoryViewModel",
    "SN2InventoryScreenViewModel",
    "SN2BaseItem",
    "SN2PickupItem",
}
```

This list is what [`tools/Watch-AndPatch.ps1`](../../tools/Watch-AndPatch.ps1)
auto-rewrites when you run a fresh UHT dump.

---

## Worked example

```lua
local Items    = Mariana.Items
local Crafting = Mariana.Crafting
local Language = Mariana.Language

Language.Set("glow_ore",         "Glow Ore")
Language.Set("glow_ore_Tooltip", "A faintly luminescent mineral.")

local def = Items.Define(
        "glow_ore",
        Language.Get("glow_ore"),
        Language.Get("glow_ore_Tooltip"))
    :WithStackSize(99)
    :InCategory("Raw Materials")
    :Register()

-- Add a Fabricator recipe
Crafting.SetRecipe("glow_ore", Crafting.Recipe({
    { classId = "titanium", count = 1 },
    { classId = "quartz",   count = 1 },
}))

Crafting.AddCraftNode("Fabricator", "glow_ore", "RawMaterialsTab")

-- React on pickup
Mariana.Events.On("OnItemPickup", function(ev)
    if ev.Item and ev.Item.classId == "glow_ore" then
        print("Glow Ore picked up!")
    end
end)
```

---

## Caveats

- Until the SDK dump confirms the real `AddItem` UFunction path, the
  module performs registration into the **best-guess** database class.
  Items appear in mod-side code immediately but may not be visible in
  the game UI until the C++ hook's UFunction path is also confirmed.
- `stackSize` is forwarded to the inventory layer, which in SN2 doesn't
  have a per-item stack cap (see the [StackAll example](../../examples/StackAll/)
  for the SN1-style "raise the slot count" workaround).
