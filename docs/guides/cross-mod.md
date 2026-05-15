# Cross-mod communication

UE4SS gives every Lua mod its own isolated Lua state. That's a big
constraint for an API framework like Mariana — the `Mariana.X` global
lives in *Mariana's* state, not in your mod's state. This page documents
the three patterns that work in practice.

---

## Pattern 1 — Use UE4SS natives directly *(simplest)*

If your mod only needs UE4SS primitives (`FindAllOf`, `RegisterHook`,
`RegisterKeyBind`, `RegisterConsoleCommandHandler`), don't depend on
Mariana at all. Each UE4SS mod gets these globals injected automatically.

That's what the [`examples/StackAll`](../../examples/StackAll/) sample
mod does. It boosts every locker's slot count without ever touching
`Mariana.*`.

```lua
RegisterKeyBind(Key.F6, function()
    for _, inv in ipairs(FindAllOf("UWEInventoryComponent") or {}) do
        pcall(function() inv.MaxItems = 99 end)
    end
end)
```

**Use this when:** you only need engine-level access (read/write UObject
properties, hook UFunctions, react to keys). No item/recipe/biome
registry needed.

---

## Pattern 2 — Hook callback runs in Mariana's state

When you register a UE4SS hook from your mod's `main.lua`, the callback
itself runs in **whatever state hooked the function first**. If Mariana
has already registered the hook (e.g. `RegisterInitGameStatePostHook`),
your callback running through that hook sees Mariana's state — including
the `Mariana` global.

```lua
RegisterInitGameStatePostHook(function()
    -- Inside this callback, Mariana.* is visible — the host fired us.
    if Mariana then
        Mariana.Items.Define("ore", "Ore", "..."):Register()
    end
end)
```

This is the recommended pattern for **mods that consume Mariana's API**.
All registration goes through a lifecycle hook callback; mod loading
order (Mariana before yours in `mods.txt`) ensures Mariana's global is
populated by the time your callback fires.

**Use this when:** you want clean access to Mariana's API and you're
fine doing all your setup inside `RegisterInitGameStatePostHook`.

---

## Pattern 3 — Reload Mariana's modules in your state

If you really need Mariana's modules inside your own state's
**top-level chunk** (not inside a callback), `loadfile` Mariana's API
files directly:

```lua
-- In your mod's main.lua, top-level
local function load_mariana(submodule)
    local f = "Mods/Mariana/Scripts/api/" .. submodule .. ".lua"
    local chunk, err = loadfile(f)
    if not chunk then return nil end
    return chunk()
end

local Core   = load_mariana("core")
local Events = load_mariana("events")
```

Caveats:

- This **duplicates** Mariana's per-module state into your mod's Lua VM.
  Calls you make on `Core.Log` go through your copy; calls Mariana
  itself makes go through its copy. For most subsystems (`Core`,
  `Events`) this is fine because they're stateless or per-mod.
- Subsystems that **register** state into a global registry (`Items`,
  `Crafting`, `Biome`, etc.) **will not share that registry** with
  Mariana's own copy. Use pattern 2 instead.
- Don't try to load `main.lua` this way — it re-registers all the
  UE4SS lifecycle hooks and the duplication will fire callbacks twice.

**Use this when:** you only need stateless utilities (Core, Events) at
top-level for some reason.

---

## Pattern 4 — IPC via shared file

For mods that need to publish data to **any** other mod (not just
Mariana), a flat-file convention works fine:

```lua
-- Producer mod
local function publish(state)
    local f = io.open("Mods/_shared/mymod_state.json", "w")
    f:write(json.encode(state))
    f:close()
end

-- Consumer mod
local function read()
    local f = io.open("Mods/_shared/mymod_state.json", "r")
    if not f then return nil end
    local s = f:read("*a"); f:close()
    return json.decode(s)
end
```

Slow (filesystem hit per call) but simple. Use only for low-frequency
metadata exchange.

---

## Summary

| Need | Pattern |
| --- | --- |
| Just modify UObjects / hook stuff | **Pattern 1** — pure UE4SS |
| Use Mariana.Items, Mariana.Crafting, etc. | **Pattern 2** — register inside lifecycle hook |
| Use Mariana.Core helpers in top-level | **Pattern 3** — loadfile |
| Share data with another mod | **Pattern 4** — sidecar file |
