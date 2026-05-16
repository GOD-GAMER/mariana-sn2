# Write your first mod

This guide walks through writing **HelloMariana** — a mod that:

1. Registers a custom item (with Mariana's API).
2. Adds a Fabricator recipe for it.
3. Logs a message every time you spawn into the world.
4. Adds a hotkey (F9) that prints your current location.

Total file count: **2** (`main.lua` + one line in `mods.txt`).

---

## 0. Prereqs

- Mariana installed — see [installation.md](../installation.md).
- The line `Mariana : 1` is present in `<game>/Binaries/Win64/ue4ss/Mods/mods.txt`.

## 1. Create the mod folder

The fastest way is to use the scaffolding CLI bundled with the
[Mariana Mod Manager](../mod-manager/index.md):

```bash
mariana new-mod HelloMariana --template basic --author "Your Name"
```

This drops a fully working mod into your `ue4ss/Mods/` folder, adds it to
`mods.txt`, and prints the path. You can stop here and skip to step 4 to
verify it loads.

<details>
<summary>Without the CLI</summary>

If you'd rather build it by hand, create:

```
<game>\Binaries\Win64\ue4ss\Mods\HelloMariana\
└─ Scripts\
   └─ main.lua          ← we'll write this in step 2
```

and continue with the manual `main.lua` below.

</details>

## 2. Write `main.lua`

```lua
-- HelloMariana / Scripts / main.lua

print("[HelloMariana] loaded - waiting for game state")

-- Wait until UObjects exist before talking to Mariana.
RegisterInitGameStatePostHook(function()
    if not Mariana then
        print("[HelloMariana] Mariana not loaded - enable it in mods.txt above this mod.")
        return
    end

    local Items    = Mariana.Items
    local Crafting = Mariana.Crafting
    local Language = Mariana.Language
    local Core     = Mariana.Core

    -- ----- Localise display strings -----
    Language.SetMany({
        glow_ore         = "Glow Ore",
        glow_ore_Tooltip = "A faintly luminescent mineral.",
    })

    -- ----- Define the item -----
    Items.Define("glow_ore",
                 Language.Get("glow_ore"),
                 Language.Get("glow_ore_Tooltip"))
        :WithStackSize(99)
        :InCategory("Raw Materials")
        :OnPickup(function(actor)
            Core.Log("Glow Ore picked up!")
        end)
        :Register()

    -- ----- Recipe -----
    Crafting.SetRecipe("glow_ore", Crafting.Recipe({
        { classId = "titanium", count = 1 },
        { classId = "quartz",   count = 1 },
    }))

    -- ----- Lifecycle log -----
    Mariana.Events.On("OnPlayerSpawn", function(ev)
        Core.Log("[HelloMariana] welcome aboard, captain.")
    end)

    Core.Log("[HelloMariana] ready")
end)

-- ----- F9 hotkey: print your position -----
pcall(function()
    RegisterKeyBind(Key.F9, function()
        local player = FindFirstOf("PlayerController")
        if not player then return end
        local pawn = player.Pawn
        if not pawn or not pawn:IsValid() then return end
        local loc = pawn:K2_GetActorLocation()
        print(("[HelloMariana] pos = %.0f, %.0f, %.0f"):format(loc.X, loc.Y, loc.Z))
    end)
end)
```

## 3. Enable in `mods.txt`

Open `<game>\Binaries\Win64\ue4ss\Mods\mods.txt` and add **below**
`Mariana : 1`:

```
HelloMariana : 1
```

Order matters — your mod must be loaded *after* Mariana so the global
exists by the time your code runs.

## 4. Launch and verify

1. Start Subnautica 2, load any save.
2. You should see in the UE4SS GUI console:
   ```
   [Lua] [HelloMariana] loaded - waiting for game state
   [Lua] [Mariana] v1.1.0 initialised for Subnautica2
   ...
   [Lua] [Mariana] [HelloMariana] ready
   [Lua] [Mariana] [HelloMariana] welcome aboard, captain.
   ```
3. Press **F9** in-game — your XYZ coordinates appear in the log.

## 5. What's next?

- Replace the print logging with `Mariana.Console.Register("hellosomething", …)`
  to expose your own dev commands.
- Add a config: `local cfg = Mariana.Config.Load("HelloMariana", { sayHello = true })`.
- Add an Options panel:
  ```lua
  local p = Mariana.Options.GetPanel("HelloMariana", "Hello Mariana")
  Mariana.Options.AddToggle(p, "sayHello", "Greet on spawn", true,
      function(v) cfg.sayHello = v; Mariana.Config.Save("HelloMariana", cfg) end)
  ```
- React to gameplay events: `Mariana.Events.On("OnPlayerDamage", …)`.

## Caveats

- The `Mariana` global only exists in **its own** UE4SS Lua state. The
  pattern in this guide works because each mod is loaded as a separate
  script *but the UE4SS hook callbacks run inside Mariana's state*
  when the host fires them. That's why `RegisterInitGameStatePostHook`'s
  callback can see `Mariana`. **Top-level code in your `main.lua` cannot.**
  For deeper cross-mod sharing see [guides/cross-mod.md](cross-mod.md).
- For purely-engine mods (StackAll-style) you don't need Mariana at
  all — you can call `FindAllOf`, `RegisterHook`, etc. directly.
