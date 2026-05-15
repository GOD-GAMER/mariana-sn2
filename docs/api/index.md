# API reference

All 14 modules of the Mariana Lua API, in load order. Click a module to
jump to its full reference page.

| # | Module | Page |
| - | --- | --- |
| 1 | `Mariana.Core` | [core.md](core.md) |
| 2 | `Mariana.Language` | [language.md](language.md) |
| 3 | `Mariana.Items` | [items.md](items.md) |
| 4 | `Mariana.Crafting` | [crafting.md](crafting.md) |
| 5 | `Mariana.Sprites` | [sprites.md](sprites.md) |
| 6 | `Mariana.Prefabs` | [prefabs.md](prefabs.md) |
| 7 | `Mariana.Events` | [events.md](events.md) |
| 8 | `Mariana.Console` | [console.md](console.md) |
| 9 | `Mariana.Config` | [config.md](config.md) |
| 10 | `Mariana.Biome` | [biome.md](biome.md) |
| 11 | `Mariana.Sound` | [sound.md](sound.md) |
| 12 | `Mariana.Creature` | [creature.md](creature.md) |
| 13 | `Mariana.Options` | [options.md](options.md) |
| 14 | `Mariana.SaveData` | [savedata.md](savedata.md) |

---

## Conventions used in these pages

- Function signatures are written in Lua-LS / EmmyLua format:
  ```lua
  ---@param  name  string
  ---@return integer|nil
  function Module.Foo(name) end
  ```
- The **Notes** section under each function calls out:
  - When it can be called safely (`OnGameStart` and later vs. main-chunk).
  - Whether it touches the game world or is pure Lua.
  - Performance pitfalls (high-frequency hooks, asset loads).
- Underscore-prefixed functions (`_doRegister`, `_flushPendingInjects`) are
  framework-internal. Mods should not call them — they're documented for
  contributors.

---

## Quick cheat-sheet

```lua
-- Logging
Mariana.Core.Log("msg")             ; Mariana.Core.Warn / Error
Mariana.Core.SafeCall(fn, ...)

-- UObject access
local obj  = Mariana.Core.FindFirst("PlayerController")
local list = Mariana.Core.FindAll("UWEInventoryComponent")

-- Localised strings
Mariana.Language.Set("my_item", "Display Name")
Mariana.Language.Get("my_item")

-- Items
Mariana.Items.Define("ore", "Ore", "Tooltip")
       :WithStackSize(99):InCategory("Materials"):Register()

-- Crafting
Mariana.Crafting.SetRecipe("ore",
    Mariana.Crafting.Recipe({ { classId="titanium", count=2 } }))
Mariana.Crafting.AddTab("Fabricator", "myTab", "My Tab")
Mariana.Crafting.AddCraftNode("Fabricator", "ore", "myTab")

-- Events
Mariana.Events.On("OnPlayerSpawn", function(ev) ... end)

-- Console
Mariana.Console.Register("mycmd", function(parts) ... return true end, "help")

-- Config
local cfg = Mariana.Config.Load("MyMod", { default = true })
Mariana.Config.Save("MyMod", cfg)

-- Biome / Sound / Creature
Mariana.Biome.Define("kelp_deep", "Deep Kelp"):WithDepth(40, 80):Register()
Mariana.Sound.RegisterEvent("boom", "event:/Mods/MyMod/Boom")
Mariana.Sound.Play("boom", { X=0, Y=0, Z=0 })
Mariana.Creature.Define("glow_eel", "/Game/Mods/MyMod/BP_GlowEel.BP_GlowEel_C")
       :InBiome("kelp_deep"):WithSpawnWeight(0.3):Register()

-- Options panel
local p = Mariana.Options.GetPanel("MyMod", "My Mod")
Mariana.Options.AddToggle(p, "enabled", "Enabled", true, function(v) ... end)

-- Per-save data
Mariana.SaveData.Register("MyMod",
    function() return { score = 42 } end,
    function(data) print(data.score) end)
```
